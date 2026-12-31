import Foundation
import HealthKit

/// Manages HealthKit authorization and supported quantity types on watchOS.
@MainActor
final class HealthKitManager {
    let healthStore = HKHealthStore()

    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var shareTypes: Set<HKSampleType> {
        var types: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKSeriesType.workoutRoute()
        ]
        let identifiers: [HKQuantityTypeIdentifier] = [
            .heartRate,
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
        guard isHealthDataAvailable else { return }
        try await healthStore.requestAuthorization(toShare: shareTypes, read: readTypes)
    }

    /// Queries the user's most recent resting heart rate from HealthKit if available.
    func fetchLatestRestingHeartRate() async -> Double? {
        guard isHealthDataAvailable,
              let type = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else {
            return nil
        }
        return await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                let bpm = (samples?.first as? HKQuantitySample)?
                    .quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: bpm)
            }
            healthStore.execute(query)
        }
    }
}
