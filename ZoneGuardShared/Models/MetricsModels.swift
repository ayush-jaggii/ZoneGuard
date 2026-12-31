import Foundation

/// Measurement unit system preference.
public enum UnitSystem: String, Codable, Sendable, CaseIterable, Identifiable {
    case metric
    case imperial

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .metric: return "Kilometres (km)"
        case .imperial: return "Miles (mi)"
        }
    }
}

/// Describes whether a hardware-dependent running metric is live, derived, or unavailable.
public enum MetricAvailability: String, Codable, Sendable {
    case liveHealthKit
    case calculatedFromMotion
    case unavailable
}

/// Real-time workout metrics snapshot updated during an active run.
public struct LiveMetricsSnapshot: Codable, Sendable, Equatable {
    public var elapsedSeconds: TimeInterval
    public var distanceMeters: Double
    /// Current pace in seconds per kilometre.
    public var currentPaceSecPerKm: Double?
    /// Average pace in seconds per kilometre.
    public var averagePaceSecPerKm: Double?
    public var heartRateBPM: Double?
    public var averageHeartRateBPM: Double?
    public var maxHeartRateBPM: Double?
    public var activeCalories: Double
    public var totalCalories: Double?
    public var elevationGainMeters: Double
    public var currentSplitNumber: Int
    public var currentSplitDistanceMeters: Double
    public var currentSplitPaceSecPerKm: Double?
    /// Cadence in steps per minute (SPM).
    public var cadenceSPM: Double?
    public var cadenceAvailability: MetricAvailability
    /// Running power in Watts.
    public var runningPowerWatts: Double?
    public var powerAvailability: MetricAvailability
    /// Stride length in meters.
    public var strideLengthMeters: Double?
    public var strideAvailability: MetricAvailability
    /// Vertical oscillation in centimeters.
    public var verticalOscillationCM: Double?
    public var verticalOscillationAvailability: MetricAvailability
    /// Ground contact time in milliseconds.
    public var groundContactTimeMS: Double?
    public var groundContactTimeAvailability: MetricAvailability

    public init(
        elapsedSeconds: TimeInterval = 0,
        distanceMeters: Double = 0,
        currentPaceSecPerKm: Double? = nil,
        averagePaceSecPerKm: Double? = nil,
        heartRateBPM: Double? = nil,
        averageHeartRateBPM: Double? = nil,
        maxHeartRateBPM: Double? = nil,
        activeCalories: Double = 0,
        totalCalories: Double? = nil,
        elevationGainMeters: Double = 0,
        currentSplitNumber: Int = 1,
        currentSplitDistanceMeters: Double = 0,
        currentSplitPaceSecPerKm: Double? = nil,
        cadenceSPM: Double? = nil,
        cadenceAvailability: MetricAvailability = .unavailable,
        runningPowerWatts: Double? = nil,
        powerAvailability: MetricAvailability = .unavailable,
        strideLengthMeters: Double? = nil,
        strideAvailability: MetricAvailability = .unavailable,
        verticalOscillationCM: Double? = nil,
        verticalOscillationAvailability: MetricAvailability = .unavailable,
        groundContactTimeMS: Double? = nil,
        groundContactTimeAvailability: MetricAvailability = .unavailable
    ) {
        self.elapsedSeconds = elapsedSeconds
        self.distanceMeters = distanceMeters
        self.currentPaceSecPerKm = currentPaceSecPerKm
        self.averagePaceSecPerKm = averagePaceSecPerKm
        self.heartRateBPM = heartRateBPM
        self.averageHeartRateBPM = averageHeartRateBPM
        self.maxHeartRateBPM = maxHeartRateBPM
        self.activeCalories = activeCalories
        self.totalCalories = totalCalories
        self.elevationGainMeters = elevationGainMeters
        self.currentSplitNumber = currentSplitNumber
        self.currentSplitDistanceMeters = currentSplitDistanceMeters
        self.currentSplitPaceSecPerKm = currentSplitPaceSecPerKm
        self.cadenceSPM = cadenceSPM
        self.cadenceAvailability = cadenceAvailability
        self.runningPowerWatts = runningPowerWatts
        self.powerAvailability = powerAvailability
        self.strideLengthMeters = strideLengthMeters
        self.strideAvailability = strideAvailability
        self.verticalOscillationCM = verticalOscillationCM
        self.verticalOscillationAvailability = verticalOscillationAvailability
        self.groundContactTimeMS = groundContactTimeMS
        self.groundContactTimeAvailability = groundContactTimeAvailability
    }
}

/// Represents a single 1 km automatic split or manual lap.
public struct SplitRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var index: Int
    public var isManualLap: Bool
    public var distanceMeters: Double
    public var durationSeconds: TimeInterval
    public var averagePaceSecPerKm: Double?
    public var averageHeartRateBPM: Double?
    public var maxHeartRateBPM: Double?
    public var averageCadenceSPM: Double?
    public var elevationChangeMeters: Double?
    public var endTimestamp: Date

    public init(
        id: UUID = UUID(),
        index: Int,
        isManualLap: Bool = false,
        distanceMeters: Double,
        durationSeconds: TimeInterval,
        averagePaceSecPerKm: Double? = nil,
        averageHeartRateBPM: Double? = nil,
        maxHeartRateBPM: Double? = nil,
        averageCadenceSPM: Double? = nil,
        elevationChangeMeters: Double? = nil,
        endTimestamp: Date = Date()
    ) {
        self.id = id
        self.index = index
        self.isManualLap = isManualLap
        self.distanceMeters = distanceMeters
        self.durationSeconds = durationSeconds
        self.averagePaceSecPerKm = averagePaceSecPerKm
        self.averageHeartRateBPM = averageHeartRateBPM
        self.maxHeartRateBPM = maxHeartRateBPM
        self.averageCadenceSPM = averageCadenceSPM
        self.elevationChangeMeters = elevationChangeMeters
        self.endTimestamp = endTimestamp
    }
}

/// Timestamped heart-rate sample captured during a workout or recovery window.
public struct HeartRateSamplePoint: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var timestamp: Date
    public var elapsedSeconds: TimeInterval
    public var bpm: Double

    public init(id: UUID = UUID(), timestamp: Date, elapsedSeconds: TimeInterval, bpm: Double) {
        self.id = id
        self.timestamp = timestamp
        self.elapsedSeconds = elapsedSeconds
        self.bpm = bpm
    }
}

/// Time-series point for running dynamics graphs.
public struct DynamicsSamplePoint: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var elapsedSeconds: TimeInterval
    public var value: Double

    public init(id: UUID = UUID(), elapsedSeconds: TimeInterval, value: Double) {
        self.id = id
        self.elapsedSeconds = elapsedSeconds
        self.value = value
    }
}

/// Post-workout heart-rate recovery summary (0s, 30s, 60s, 120s, 180s).
public struct HeartRateRecoveryData: Codable, Sendable, Equatable {
    public var bpmAtCompletion: Double?
    public var bpmAfter30s: Double?
    public var bpmAfter60s: Double?
    public var bpmAfter120s: Double?
    public var bpmAfter180s: Double?
    public var curveSamples: [HeartRateSamplePoint]

    public init(
        bpmAtCompletion: Double? = nil,
        bpmAfter30s: Double? = nil,
        bpmAfter60s: Double? = nil,
        bpmAfter120s: Double? = nil,
        bpmAfter180s: Double? = nil,
        curveSamples: [HeartRateSamplePoint] = []
    ) {
        self.bpmAtCompletion = bpmAtCompletion
        self.bpmAfter30s = bpmAfter30s
        self.bpmAfter60s = bpmAfter60s
        self.bpmAfter120s = bpmAfter120s
        self.bpmAfter180s = bpmAfter180s
        self.curveSamples = curveSamples
    }

    /// 1-minute heart-rate recovery drop (BPM).
    public var oneMinuteRecoveryBPM: Double? {
        guard let start = bpmAtCompletion, let after = bpmAfter60s else { return nil }
        return start - after
    }

    /// 2-minute heart-rate recovery drop (BPM).
    public var twoMinuteRecoveryBPM: Double? {
        guard let start = bpmAtCompletion, let after = bpmAfter120s else { return nil }
        return start - after
    }
}
