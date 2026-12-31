import Foundation

/// Deterministic, trend-aware predictive heart-rate coaching engine.
///
/// Features:
/// - Exponential moving average (EMA) smoothing to suppress isolated optical HR spikes.
/// - Rate-of-rise (BPM/sec) linear slope over recent sample window for predictive warnings.
/// - Configurable hysteresis so readings bouncing on a boundary don't chatter.
/// - Per-stage cooldown timers to avoid repetitive nagging.
/// - Zone budget awareness so allowed zones (e.g. Tempo Z3) don't trigger false errors.
public final class PredictiveCoachingEngine: @unchecked Sendable {
    public var zoneCalculator: ZoneCalculator
    public var coachingConfig: CoachingConfiguration
    public var targetProfile: WorkoutProfile

    private struct Sample {
        let timestamp: Date
        let rawBPM: Double
        let smoothedBPM: Double
    }

    private var history: [Sample] = []
    private let maxHistoryWindow: TimeInterval = 45.0
    private let emaAlpha: Double = 0.35

    private(set) public var currentStage: CoachingStage = .inZone
    private(set) public var currentSmoothedBPM: Double?
    private(set) public var currentSlopeBPMPerSec: Double = 0

    private var overshootStartTime: Date?
    private var wasAboveTargetZone: Bool = false
    private var lastAlertTimeByStage: [CoachingStage: Date] = [:]

    public init(
        zoneCalculator: ZoneCalculator = ZoneCalculator(),
        coachingConfig: CoachingConfiguration = CoachingConfiguration(),
        targetProfile: WorkoutProfile = WorkoutProfile.presets[0]
    ) {
        self.zoneCalculator = zoneCalculator
        self.coachingConfig = coachingConfig
        self.targetProfile = targetProfile
    }

    public func reset() {
        history.removeAll()
        currentStage = .inZone
        currentSmoothedBPM = nil
        currentSlopeBPMPerSec = 0
        overshootStartTime = nil
        wasAboveTargetZone = false
        lastAlertTimeByStage.removeAll()
    }

    /// Processes a new timestamped heart-rate sample and optionally emits a coaching alert.
    public func ingest(
        bpm: Double,
        at timestamp: Date,
        distribution: ZoneDistribution
    ) -> CoachingAlert? {
        guard DataValidation.isValidHeartRate(bpm) else { return nil }

        // Smooth isolated spikes with EMA.
        let smoothed: Double
        if let last = history.last {
            // Reset EMA after long sensor gaps.
            if timestamp.timeIntervalSince(last.timestamp) > 20 {
                smoothed = bpm
                history.removeAll()
            } else {
                smoothed = emaAlpha * bpm + (1.0 - emaAlpha) * last.smoothedBPM
            }
        } else {
            smoothed = bpm
        }

        history.append(Sample(timestamp: timestamp, rawBPM: bpm, smoothedBPM: smoothed))
        history.removeAll { timestamp.timeIntervalSince($0.timestamp) > maxHistoryWindow }

        currentSmoothedBPM = smoothed
        currentSlopeBPMPerSec = computeSlopeBPMPerSecond()

        // Guard against single-sample cold start.
        guard history.count >= 2 else { return nil }

        let targetZone = targetProfile.primaryTargetZone
        let targetRange = zoneCalculator.configuration.range(for: targetZone)
        let upperBoundary = targetRange.upperBPM
        let currentZone = zoneCalculator.zone(for: smoothed)
        let buffer = max(2.0, coachingConfig.approachingBufferBPM)
        let hysteresis = max(1.0, coachingConfig.hysteresisBPM)

        // Check if profile allows significant time in the current higher zone (zone-budget awareness).
        let isAboveTarget = smoothed >= upperBoundary
        let isWellBelowBoundary = smoothed <= (upperBoundary - hysteresis)

        // Projected BPM using short-horizon trend when HR is rising.
        let positiveSlope = max(0, currentSlopeBPMPerSec)
        let projectedBPM = smoothed + positiveSlope * coachingConfig.trendLeadTimeSeconds

        // Stage 4 — Recovery back into target zone.
        if wasAboveTargetZone && isWellBelowBoundary {
            wasAboveTargetZone = false
            overshootStartTime = nil
            currentStage = .recovered
            if canEmit(.recovered, at: timestamp) {
                lastAlertTimeByStage[.recovered] = timestamp
                return CoachingAlert(
                    stage: .recovered,
                    currentBPM: smoothed,
                    currentZone: currentZone,
                    targetZone: targetZone,
                    boundaryBPM: upperBoundary,
                    message: "Back in \(targetZone.title)",
                    spokenPrompt: "You're back in \(targetZone.title).",
                    timestamp: timestamp
                )
            }
            return nil
        }

        // Above target zone handling (Stages 2 & 3).
        if isAboveTarget {
            let allowTemporary = isZonePermittedByBudget(zone: currentZone, distribution: distribution)

            if !wasAboveTargetZone {
                wasAboveTargetZone = true
                overshootStartTime = timestamp
                currentStage = .entering

                if allowTemporary {
                    return nil
                }

                if canEmit(.entering, at: timestamp) {
                    lastAlertTimeByStage[.entering] = timestamp
                    let nextZoneLabel = currentZone.title
                    return CoachingAlert(
                        stage: .entering,
                        currentBPM: smoothed,
                        currentZone: currentZone,
                        targetZone: targetZone,
                        boundaryBPM: upperBoundary,
                        message: "Entered \(nextZoneLabel) — ease pace",
                        spokenPrompt: "You've entered \(nextZoneLabel). Slow down.",
                        timestamp: timestamp
                    )
                }
                return nil
            } else {
                // Already above target: check sustained overshoot duration.
                let elapsedOver = timestamp.timeIntervalSince(overshootStartTime ?? timestamp)
                if elapsedOver >= coachingConfig.sustainedOvershootSeconds {
                    currentStage = allowTemporary ? .zoneBudgetExceeded : .sustainedOvershoot
                    let stageToEmit: CoachingStage = allowTemporary ? .zoneBudgetExceeded : .sustainedOvershoot
                    if canEmit(stageToEmit, at: timestamp) {
                        lastAlertTimeByStage[stageToEmit] = timestamp
                        let nextZoneLabel = currentZone.title
                        return CoachingAlert(
                            stage: stageToEmit,
                            currentBPM: smoothed,
                            currentZone: currentZone,
                            targetZone: targetZone,
                            boundaryBPM: upperBoundary,
                            message: "Still in \(nextZoneLabel) — drop effort",
                            spokenPrompt: "Still above \(targetZone.title). Ease your pace to recover.",
                            timestamp: timestamp
                        )
                    }
                }
                return nil
            }
        }

        // Stage 1 — Approaching boundary (either by direct buffer OR rising trend projection).
        let nextZone = targetZone.next
        let withinStaticBuffer = (upperBoundary - smoothed) <= buffer
        let trendWillCross = positiveSlope >= 0.15 && projectedBPM >= upperBoundary && (upperBoundary - smoothed) <= (buffer + 6.0)

        if targetZone != .zone5, let nextZone, (withinStaticBuffer || trendWillCross) {
            // Do not warn about approaching a higher zone that is explicitly permitted by the workout budget.
            if isZonePermittedByBudget(zone: nextZone, distribution: distribution) {
                currentStage = .inZone
                return nil
            }
            currentStage = .approaching
            if canEmit(.approaching, at: timestamp) {
                lastAlertTimeByStage[.approaching] = timestamp
                return CoachingAlert(
                    stage: .approaching,
                    currentBPM: smoothed,
                    currentZone: currentZone,
                    targetZone: targetZone,
                    boundaryBPM: upperBoundary,
                    message: "Approaching \(nextZone.title)",
                    spokenPrompt: "Approaching \(nextZone.title). Ease your pace.",
                    timestamp: timestamp
                )
            }
            return nil
        }

        currentStage = .inZone
        return nil
    }

    private func isZonePermittedByBudget(zone: HeartRateZone, distribution: ZoneDistribution) -> Bool {
        let plannedPct = targetProfile.allocationPercentage(for: zone)
        guard plannedPct >= 10.0 else { return false }
        let targetSeconds = targetProfile.targetSeconds(for: zone)
        return distribution.seconds(in: zone) < targetSeconds
    }

    private func canEmit(_ stage: CoachingStage, at timestamp: Date) -> Bool {
        guard let last = lastAlertTimeByStage[stage] else { return true }
        return timestamp.timeIntervalSince(last) >= coachingConfig.alertCooldownSeconds
    }

    /// Least-squares linear slope (BPM/second) over recent smoothed samples.
    private func computeSlopeBPMPerSecond() -> Double {
        let recent = history.suffix(12)
        guard recent.count >= 3, let t0 = recent.first?.timestamp else { return 0 }

        var sumX = 0.0
        var sumY = 0.0
        var sumXY = 0.0
        var sumXX = 0.0
        let n = Double(recent.count)

        for sample in recent {
            let x = sample.timestamp.timeIntervalSince(t0)
            let y = sample.smoothedBPM
            sumX += x
            sumY += y
            sumXY += x * y
            sumXX += x * x
        }

        let denom = n * sumXX - sumX * sumX
        guard abs(denom) > 0.0001 else { return 0 }
        return (n * sumXY - sumX * sumY) / denom
    }
}
