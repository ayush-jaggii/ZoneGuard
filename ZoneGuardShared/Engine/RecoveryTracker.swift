import Foundation

/// Tracks post-workout heart-rate recovery at 0s, 30s, 60s, 120s, and 180s
/// WITHOUT extending the recorded workout duration.
public final class RecoveryTracker: @unchecked Sendable {
    public private(set) var startTime: Date?
    public private(set) var data = HeartRateRecoveryData()
    public let windowDurationSeconds: TimeInterval = 180.0

    public init() {}

    public func start(at completionDate: Date, initialBPM: Double?) {
        startTime = completionDate
        data = HeartRateRecoveryData(bpmAtCompletion: initialBPM)
        if let initialBPM, DataValidation.isValidHeartRate(initialBPM) {
            data.curveSamples.append(
                HeartRateSamplePoint(timestamp: completionDate, elapsedSeconds: 0, bpm: initialBPM)
            )
        }
    }

    public func ingest(bpm: Double, at timestamp: Date) {
        guard let startTime, DataValidation.isValidHeartRate(bpm) else { return }
        let elapsed = timestamp.timeIntervalSince(startTime)
        guard elapsed >= 0 && elapsed <= windowDurationSeconds + 15 else { return }

        data.curveSamples.append(
            HeartRateSamplePoint(timestamp: timestamp, elapsedSeconds: elapsed, bpm: bpm)
        )

        if data.bpmAtCompletion == nil && elapsed <= 10 {
            data.bpmAtCompletion = bpm
        }
        if abs(elapsed - 30) <= 10 {
            data.bpmAfter30s = closestBPM(to: 30)
        }
        if abs(elapsed - 60) <= 12 {
            data.bpmAfter60s = closestBPM(to: 60)
        }
        if abs(elapsed - 120) <= 15 {
            data.bpmAfter120s = closestBPM(to: 120)
        }
        if abs(elapsed - 180) <= 15 {
            data.bpmAfter180s = closestBPM(to: 180)
        }
    }

    public var isComplete: Bool {
        guard let startTime else { return false }
        return Date().timeIntervalSince(startTime) >= windowDurationSeconds
    }

    private func closestBPM(to targetSeconds: TimeInterval) -> Double? {
        data.curveSamples.min { abs($0.elapsedSeconds - targetSeconds) < abs($1.elapsedSeconds - targetSeconds) }?.bpm
    }
}
