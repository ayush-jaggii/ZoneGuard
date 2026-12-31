import Foundation
import HealthKit
import CoreLocation

/// Reads saved outdoor running workouts, heart-rate samples, running dynamics,
/// and GPS routes from Apple Health.
@MainActor
final class iOSHealthKitService {
    let healthStore = HKHealthStore()

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKSeriesType.workoutRoute()
        ]
        let identifiers: [HKQuantityTypeIdentifier] = [
            .heartRate,
            .restingHeartRate,
            .activeEnergyBurned,
            .basalEnergyBurned,
            .distanceWalkingRunning,
            .runningPower,
            .runningSpeed,
            .runningStrideLength,
            .runningVerticalOscillation,
            .runningGroundContactTime
        ]
        for id in identifiers {
            if let qType = HKQuantityType.quantityType(forIdentifier: id) {
                types.insert(qType)
            }
        }
        return types
    }

    func requestAuthorization() async throws {
        guard isAvailable else { return }
        try await healthStore.requestAuthorization(toShare: [], read: readTypes)
    }

    func fetchRunningWorkouts(limit: Int = 40, zoneConfig: HeartRateZoneConfiguration) async -> [CompletedWorkoutRecord] {
        guard isAvailable else { return [] }
        let predicate = HKQuery.predicateForWorkouts(with: .running)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        let workouts: [HKWorkout] = await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: limit,
                sortDescriptors: [sort]
            ) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
            }
            healthStore.execute(query)
        }

        let calc = ZoneCalculator(configuration: zoneConfig)
        var records: [CompletedWorkoutRecord] = []

        for workout in workouts {
            let distance = workout.totalDistance?.doubleValue(for: .meter()) ?? 0
            let calories = workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()) ?? 0
            let duration = workout.duration
            let avgPace: Double? = distance >= 50 ? duration / (distance / 1000.0) : nil

            let hrSamples = await fetchHeartRateSeries(for: workout)
            let route = await fetchRoute(for: workout)
            let avgHR = hrSamples.isEmpty ? nil : hrSamples.reduce(0) { $0 + $1.bpm } / Double(hrSamples.count)
            let maxHR = hrSamples.map(\.bpm).max()
            let dist = calc.distribution(from: hrSamples)

            records.append(CompletedWorkoutRecord(
                id: workout.uuid,
                healthKitWorkoutUUID: workout.uuid,
                startDate: workout.startDate,
                endDate: workout.endDate,
                durationSeconds: duration,
                distanceMeters: distance,
                averagePaceSecPerKm: avgPace,
                bestPaceSecPerKm: nil,
                averageHeartRateBPM: avgHR,
                maxHeartRateBPM: maxHR,
                activeCalories: calories,
                elevationGainMeters: 0,
                profileName: "Outdoor Run",
                profileTargetZone: .zone2,
                plannedAllocations: WorkoutProfile.presets[0].zoneAllocations,
                zoneDistribution: dist,
                splits: [],
                route: route,
                heartRateSeries: hrSamples,
                savedToHealthKit: true
            ))
        }
        return records
    }

    private func fetchHeartRateSeries(for workout: HKWorkout) async -> [HeartRateSamplePoint] {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else { return [] }
        let predicate = HKQuery.predicateForSamples(withStart: workout.startDate, end: workout.endDate, options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: hrType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, _ in
                let unit = HKUnit.count().unitDivided(by: .minute())
                let points = (samples as? [HKQuantitySample] ?? []).map { s in
                    HeartRateSamplePoint(
                        timestamp: s.startDate,
                        elapsedSeconds: s.startDate.timeIntervalSince(workout.startDate),
                        bpm: s.quantity.doubleValue(for: unit)
                    )
                }
                continuation.resume(returning: points)
            }
            healthStore.execute(query)
        }
    }

    private func fetchRoute(for workout: HKWorkout) async -> [RouteCoordinate] {
        let routeType = HKSeriesType.workoutRoute()
        let predicate = HKQuery.predicateForObjects(from: workout)

        let routes: [HKWorkoutRoute] = await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: routeType, predicate: predicate, limit: 1, sortDescriptors: nil) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKWorkoutRoute]) ?? [])
            }
            healthStore.execute(query)
        }

        guard let route = routes.first else { return [] }

        return await withCheckedContinuation { continuation in
            var collected: [RouteCoordinate] = []
            let routeQuery = HKWorkoutRouteQuery(route: route) { _, locationsOrNil, done, _ in
                if let locations = locationsOrNil {
                    for loc in locations {
                        collected.append(RouteCoordinate(
                            latitude: loc.coordinate.latitude,
                            longitude: loc.coordinate.longitude,
                            altitudeMeters: loc.altitude,
                            horizontalAccuracyMeters: loc.horizontalAccuracy,
                            timestamp: loc.timestamp
                        ))
                    }
                }
                if done {
                    continuation.resume(returning: collected)
                }
            }
            healthStore.execute(routeQuery)
        }
    }
}
