import Foundation

/// Pure, deterministic engine for mapping BPM to heart-rate zones,
/// integrating time-in-zone from timestamped samples, and computing zone budgets.
public struct ZoneCalculator: Sendable {
    public var configuration: HeartRateZoneConfiguration
    /// Gaps longer than this duration are classified as missing data rather than attributed to a zone.
    public var maxSampleGapSeconds: TimeInterval

    public init(
        configuration: HeartRateZoneConfiguration = HeartRateZoneConfiguration(),
        maxSampleGapSeconds: TimeInterval = 20.0
    ) {
        self.configuration = configuration
        self.maxSampleGapSeconds = maxSampleGapSeconds
    }

    public func ranges() -> [HeartRateZoneRange] {
        configuration.resolvedRanges()
    }

    public func zone(for bpm: Double) -> HeartRateZone {
        let resolved = ranges()
        for range in resolved {
            if range.contains(bpm) {
                return range.zone
            }
        }
        if let first = resolved.first, bpm < first.upperBPM {
            return .zone1
        }
        return .zone5
    }

    public func status(for bpm: Double) -> ZoneStatusSnapshot {
        let currentZone = zone(for: bpm)
        let range = configuration.range(for: currentZone)
        let bpmToUpper = max(0, range.upperBPM - bpm)
        let bpmAboveLower = max(0, bpm - range.lowerBPM)
        let progress = max(0, min(1, (bpm - range.lowerBPM) / range.spanBPM))

        return ZoneStatusSnapshot(
            currentBPM: bpm,
            currentZone: currentZone,
            lowerBoundaryBPM: range.lowerBPM,
            upperBoundaryBPM: range.upperBPM,
            bpmToUpperBoundary: bpmToUpper,
            bpmAboveLowerBoundary: bpmAboveLower,
            progressInZone: progress
        )
    }

    /// Integrates time spent in each zone from chronological samples, accounting for missing data gaps.
    public func distribution(from samples: [HeartRateSamplePoint]) -> ZoneDistribution {
        let sorted = samples.sorted { $0.timestamp < $1.timestamp }
        var dist = ZoneDistribution()
        guard sorted.count >= 2 else { return dist }

        for i in 1..<sorted.count {
            let prev = sorted[i - 1]
            let curr = sorted[i]
            let dt = curr.timestamp.timeIntervalSince(prev.timestamp)
            guard dt > 0 else { continue }
            guard DataValidation.isValidHeartRate(prev.bpm) else {
                dist.missingDataSeconds += dt
                continue
            }
            if dt > maxSampleGapSeconds {
                dist.missingDataSeconds += dt
            } else {
                dist.add(dt, to: zone(for: prev.bpm))
            }
        }
        return dist
    }

    /// Computes live zone budget vs. target allocations for a workout profile.
    public func budget(
        for profile: WorkoutProfile,
        distribution: ZoneDistribution,
        referenceDuration: TimeInterval? = nil
    ) -> [ZoneBudgetItem] {
        let duration = max(60, referenceDuration ?? profile.targetDurationSeconds)
        return HeartRateZone.allCases.map { z in
            let targetPct = profile.allocationPercentage(for: z)
            let targetSec = duration * (targetPct / 100.0)
            let actualSec = distribution.seconds(in: z)
            let actualPct = distribution.percentage(in: z)
            return ZoneBudgetItem(
                zone: z,
                targetPercentage: targetPct,
                targetSeconds: targetSec,
                actualSeconds: actualSec,
                actualPercentage: actualPct
            )
        }
    }
}
