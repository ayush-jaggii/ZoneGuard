import Foundation
import CoreLocation
import HealthKit

/// Manages outdoor GPS tracking, location accuracy validation, elevation gain,
/// and feeding clean locations into `HKWorkoutRouteBuilder`.
@MainActor
final class LocationManager: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var routeBuilder: HKWorkoutRouteBuilder?

    private(set) var recordedCoordinates: [RouteCoordinate] = []
    private(set) var totalGPSDistanceMeters: Double = 0
    private(set) var totalElevationGainMeters: Double = 0
    private(set) var currentSpeedMetersPerSec: Double?
    private(set) var currentAltitudeMeters: Double?
    private(set) var isTracking: Bool = false

    private var lastAcceptedLocation: CLLocation?
    private var lastElevationForGain: Double?

    var onLocationUpdate: ((RouteCoordinate, Double, Double, Double?) -> Void)?
    var onError: ((String) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 4.0
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func startTracking(with routeBuilder: HKWorkoutRouteBuilder?) {
        self.routeBuilder = routeBuilder
        recordedCoordinates.removeAll()
        totalGPSDistanceMeters = 0
        totalElevationGainMeters = 0
        currentSpeedMetersPerSec = nil
        currentAltitudeMeters = nil
        lastAcceptedLocation = nil
        lastElevationForGain = nil
        isTracking = true
        manager.startUpdatingLocation()
    }

    func pauseTracking() {
        isTracking = false
    }

    func resumeTracking() {
        isTracking = true
        lastAcceptedLocation = nil
    }

    func stopTracking() {
        isTracking = false
        manager.stopUpdatingLocation()
    }

    func finishRoute(for workout: HKWorkout) async {
        guard let routeBuilder else { return }
        self.routeBuilder = nil
        do {
            try await routeBuilder.finishRoute(with: workout, metadata: nil)
        } catch {
            onError?("Route save failed: \(error.localizedDescription)")
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            self.handleLocations(locations)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.onError?(error.localizedDescription)
        }
    }

    private func handleLocations(_ locations: [CLLocation]) {
        guard isTracking else { return }

        let validLocations = locations.filter { location in
            DataValidation.isValidLocationAccuracy(location.horizontalAccuracy)
        }
        guard !validLocations.isEmpty else { return }

        if let routeBuilder {
            routeBuilder.insertRouteData(validLocations) { _, _ in }
        }

        for location in validLocations {
            if let prev = lastAcceptedLocation {
                let delta = location.distance(from: prev)
                // Ignore tiny jitter (<1m) and implausible GPS jumps (>15m/s * dt).
                let dt = max(0.5, location.timestamp.timeIntervalSince(prev.timestamp))
                if delta >= 1.0 && (delta / dt) <= 12.0 {
                    totalGPSDistanceMeters += delta
                }
            }
            lastAcceptedLocation = location

            if location.verticalAccuracy >= 0 && location.verticalAccuracy <= 30 {
                currentAltitudeMeters = location.altitude
                if let prevAlt = lastElevationForGain {
                    let gain = location.altitude - prevAlt
                    if gain >= 1.5 && gain <= 40 {
                        totalElevationGainMeters += gain
                        lastElevationForGain = location.altitude
                    } else if gain <= -1.5 {
                        lastElevationForGain = location.altitude
                    }
                } else {
                    lastElevationForGain = location.altitude
                }
            }

            if location.speed >= 0 {
                currentSpeedMetersPerSec = location.speed
            }

            let coord = RouteCoordinate(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                altitudeMeters: location.altitude,
                horizontalAccuracyMeters: location.horizontalAccuracy,
                timestamp: location.timestamp
            )
            recordedCoordinates.append(coord)
            onLocationUpdate?(coord, totalGPSDistanceMeters, totalElevationGainMeters, currentAltitudeMeters)
        }
    }
}
