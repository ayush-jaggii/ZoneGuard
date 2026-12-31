import Foundation

/// Tracks automatic 1 km splits and manual laps during a run.
public final class SplitTracker: @unchecked Sendable {
    public let splitDistanceMeters: Double

    private(set) public var completedSplits: [SplitRecord] = []
    private var currentSplitStartDistance: Double = 0
    private var currentSplitStartElapsed: TimeInterval = 0
    private var currentSplitStartElevation: Double?
    private var lastElevation: Double?

    private var hrSum: Double = 0
    private var hrCount: Int = 0
    private var hrMax: Double?
    private var cadenceSum: Double = 0
    private var cadenceCount: Int = 0

    public init(splitDistanceMeters: Double = 1000.0) {
        self.splitDistanceMeters = splitDistanceMeters
    }

    public func reset() {
        completedSplits.removeAll()
        currentSplitStartDistance = 0
        currentSplitStartElapsed = 0
        currentSplitStartElevation = nil
        lastElevation = nil
        resetAccumulators()
    }

    public var currentSplitNumber: Int {
        completedSplits.count + 1
    }

    public func currentSplitDistance(totalDistance: Double) -> Double {
        max(0, totalDistance - currentSplitStartDistance)
    }

    public func currentSplitPace(totalDistance: Double, totalElapsed: TimeInterval) -> Double? {
        let dist = totalDistance - currentSplitStartDistance
        let dt = totalElapsed - currentSplitStartElapsed
        guard dist >= 25, dt > 0 else { return nil }
        return dt / (dist / 1000.0)
    }

    public func recordSample(heartRate: Double?, cadenceSPM: Double?, elevationMeters: Double?) {
        if let hr = heartRate, DataValidation.isValidHeartRate(hr) {
            hrSum += hr
            hrCount += 1
            hrMax = max(hrMax ?? hr, hr)
        }
        if let cadence = cadenceSPM, cadence > 60 && cadence < 260 {
            cadenceSum += cadence
            cadenceCount += 1
        }
        if let elev = elevationMeters {
            if currentSplitStartElevation == nil {
                currentSplitStartElevation = elev
            }
            lastElevation = elev
        }
    }

    /// Checks whether one or more automatic 1 km splits completed.
    /// Returns any newly completed split records.
    public func updateDistance(
        totalDistance: Double,
        totalElapsed: TimeInterval,
        timestamp: Date = Date()
    ) -> [SplitRecord] {
        var newSplits: [SplitRecord] = []
        while (totalDistance - currentSplitStartDistance) >= splitDistanceMeters {
            let splitEndDist = currentSplitStartDistance + splitDistanceMeters
            let duration = max(0.1, totalElapsed - currentSplitStartElapsed)
            let split = makeSplit(
                distance: splitDistanceMeters,
                duration: duration,
                isManualLap: false,
                timestamp: timestamp
            )
            completedSplits.append(split)
            newSplits.append(split)

            currentSplitStartDistance = splitEndDist
            currentSplitStartElapsed = totalElapsed
            currentSplitStartElevation = lastElevation
            resetAccumulators()
        }
        return newSplits
    }

    /// Records a manual lap at the current workout position.
    @discardableResult
    public func recordManualLap(
        totalDistance: Double,
        totalElapsed: TimeInterval,
        timestamp: Date = Date()
    ) -> SplitRecord {
        let distance = max(0, totalDistance - currentSplitStartDistance)
        let duration = max(0.1, totalElapsed - currentSplitStartElapsed)
        let split = makeSplit(
            distance: distance,
            duration: duration,
            isManualLap: true,
            timestamp: timestamp
        )
        completedSplits.append(split)
        currentSplitStartDistance = totalDistance
        currentSplitStartElapsed = totalElapsed
        currentSplitStartElevation = lastElevation
        resetAccumulators()
        return split
    }

    /// Finalizes the trailing partial split at workout end if meaningful (> 50 m).
    @discardableResult
    public func finalizeTrailingSplit(
        totalDistance: Double,
        totalElapsed: TimeInterval,
        timestamp: Date = Date()
    ) -> SplitRecord? {
        let distance = totalDistance - currentSplitStartDistance
        let duration = totalElapsed - currentSplitStartElapsed
        guard distance >= 50, duration >= 5 else { return nil }
        let split = makeSplit(
            distance: distance,
            duration: duration,
            isManualLap: false,
            timestamp: timestamp
        )
        completedSplits.append(split)
        currentSplitStartDistance = totalDistance
        currentSplitStartElapsed = totalElapsed
        resetAccumulators()
        return split
    }

    private func makeSplit(
        distance: Double,
        duration: TimeInterval,
        isManualLap: Bool,
        timestamp: Date
    ) -> SplitRecord {
        let pace = distance >= 10 ? duration / (distance / 1000.0) : nil
        let avgHR = hrCount > 0 ? hrSum / Double(hrCount) : nil
        let avgCadence = cadenceCount > 0 ? cadenceSum / Double(cadenceCount) : nil
        let elevChange: Double? = {
            guard let start = currentSplitStartElevation, let end = lastElevation else { return nil }
            return end - start
        }()

        return SplitRecord(
            index: completedSplits.count + 1,
            isManualLap: isManualLap,
            distanceMeters: distance,
            durationSeconds: duration,
            averagePaceSecPerKm: pace,
            averageHeartRateBPM: avgHR,
            maxHeartRateBPM: hrMax,
            averageCadenceSPM: avgCadence,
            elevationChangeMeters: elevChange,
            endTimestamp: timestamp
        )
    }

    private func resetAccumulators() {
        hrSum = 0
        hrCount = 0
        hrMax = nil
        cadenceSum = 0
        cadenceCount = 0
    }
}
