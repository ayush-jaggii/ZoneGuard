import Foundation

/// Goal target mode for a workout profile.
public enum WorkoutTargetType: String, Codable, Sendable, CaseIterable, Identifiable {
    case open
    case duration
    case distance

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .open: return "Open Run"
        case .duration: return "Time Goal"
        case .distance: return "Distance Goal"
        }
    }
}

/// User-configurable workout profile defining target HR zone allocations (must sum to 100%).
public struct WorkoutProfile: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var name: String
    public var subtitle: String
    public var iconName: String
    public var primaryTargetZone: HeartRateZone
    public var targetType: WorkoutTargetType
    /// Target duration in seconds when `targetType == .duration`.
    public var targetDurationSeconds: TimeInterval
    /// Target distance in meters when `targetType == .distance`.
    public var targetDistanceMeters: Double
    /// Zone allocation percentages keyed by `HeartRateZone.rawValue` (1...5). Should sum to 100.
    public var zoneAllocations: [Int: Double]

    public init(
        id: UUID = UUID(),
        name: String,
        subtitle: String,
        iconName: String = "figure.run",
        primaryTargetZone: HeartRateZone = .zone2,
        targetType: WorkoutTargetType = .duration,
        targetDurationSeconds: TimeInterval = 40 * 60,
        targetDistanceMeters: Double = 5000,
        zoneAllocations: [Int: Double]
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.iconName = iconName
        self.primaryTargetZone = primaryTargetZone
        self.targetType = targetType
        self.targetDurationSeconds = targetDurationSeconds
        self.targetDistanceMeters = targetDistanceMeters
        self.zoneAllocations = zoneAllocations
    }

    public func allocationPercentage(for zone: HeartRateZone) -> Double {
        zoneAllocations[zone.rawValue] ?? 0
    }

    public var totalAllocationPercentage: Double {
        HeartRateZone.allCases.reduce(0) { $0 + allocationPercentage(for: $1) }
    }

    public var isAllocationValid: Bool {
        abs(totalAllocationPercentage - 100.0) < 0.01
    }

    public func targetSeconds(for zone: HeartRateZone, totalDuration: TimeInterval? = nil) -> TimeInterval {
        let baseDuration = totalDuration ?? (targetType == .duration ? targetDurationSeconds : 40 * 60)
        return baseDuration * (allocationPercentage(for: zone) / 100.0)
    }

    public func normalizedAllocations() -> [Int: Double] {
        let total = totalAllocationPercentage
        guard total > 0 else {
            return [1: 0, 2: 100, 3: 0, 4: 0, 5: 0]
        }
        var result: [Int: Double] = [:]
        var running = 0.0
        let zones = HeartRateZone.allCases
        for (idx, zone) in zones.enumerated() {
            if idx == zones.count - 1 {
                result[zone.rawValue] = max(0, 100.0 - running)
            } else {
                let value = (allocationPercentage(for: zone) / total * 100.0).rounded()
                result[zone.rawValue] = value
                running += value
            }
        }
        return result
    }

    /// Sensible preset profiles covering core running workouts.
    public static let presets: [WorkoutProfile] = [
        WorkoutProfile(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            name: "Easy Aerobic",
            subtitle: "Stay smooth in Zone 2",
            iconName: "heart.circle",
            primaryTargetZone: .zone2,
            targetType: .duration,
            targetDurationSeconds: 40 * 60,
            targetDistanceMeters: 5000,
            zoneAllocations: [1: 10, 2: 85, 3: 5, 4: 0, 5: 0]
        ),
        WorkoutProfile(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            name: "Recovery Run",
            subtitle: "Very light effort",
            iconName: "leaf.circle",
            primaryTargetZone: .zone1,
            targetType: .duration,
            targetDurationSeconds: 25 * 60,
            targetDistanceMeters: 3000,
            zoneAllocations: [1: 70, 2: 30, 3: 0, 4: 0, 5: 0]
        ),
        WorkoutProfile(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
            name: "Tempo Run",
            subtitle: "Controlled threshold build",
            iconName: "flame.circle",
            primaryTargetZone: .zone3,
            targetType: .duration,
            targetDurationSeconds: 35 * 60,
            targetDistanceMeters: 6000,
            zoneAllocations: [1: 10, 2: 20, 3: 50, 4: 20, 5: 0]
        ),
        WorkoutProfile(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
            name: "Intervals",
            subtitle: "High-intensity efforts",
            iconName: "bolt.circle",
            primaryTargetZone: .zone4,
            targetType: .duration,
            targetDurationSeconds: 30 * 60,
            targetDistanceMeters: 5000,
            zoneAllocations: [1: 15, 2: 25, 3: 15, 4: 30, 5: 15]
        ),
        WorkoutProfile(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000005")!,
            name: "Long Run",
            subtitle: "Endurance & aerobic drift",
            iconName: "figure.run.circle",
            primaryTargetZone: .zone2,
            targetType: .distance,
            targetDurationSeconds: 75 * 60,
            targetDistanceMeters: 10000,
            zoneAllocations: [1: 10, 2: 75, 3: 15, 4: 0, 5: 0]
        )
    ]
}

/// Coaching feedback delivery mode.
public enum CoachingAlertMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case combined
    case hapticOnly
    case voiceOnly
    case silent

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .combined: return "Haptics + Voice"
        case .hapticOnly: return "Haptic Only"
        case .voiceOnly: return "Voice Only"
        case .silent: return "Visual Only"
        }
    }
}

/// Configurable parameters for the predictive heart-rate coaching engine.
public struct CoachingConfiguration: Codable, Sendable, Equatable {
    public var alertMode: CoachingAlertMode
    /// BPM buffer before the upper boundary to trigger Stage 1 (Approaching).
    public var approachingBufferBPM: Double
    /// Hysteresis BPM required below the boundary to clear an entry alert.
    public var hysteresisBPM: Double
    /// Seconds above the target zone before triggering Stage 3 (Sustained overshoot).
    public var sustainedOvershootSeconds: TimeInterval
    /// Minimum seconds between repeated alerts of the same stage.
    public var alertCooldownSeconds: TimeInterval
    /// Enable automatic pause when stationary.
    public var autoPauseEnabled: Bool
    /// Announce kilometre splits via voice.
    public var announceKilometreSplits: Bool
    /// Enable predictive trend-based lead time (seconds ahead at current HR slope).
    public var trendLeadTimeSeconds: TimeInterval

    public init(
        alertMode: CoachingAlertMode = .combined,
        approachingBufferBPM: Double = 5.0,
        hysteresisBPM: Double = 3.0,
        sustainedOvershootSeconds: TimeInterval = 25.0,
        alertCooldownSeconds: TimeInterval = 30.0,
        autoPauseEnabled: Bool = false,
        announceKilometreSplits: Bool = true,
        trendLeadTimeSeconds: TimeInterval = 12.0
    ) {
        self.alertMode = alertMode
        self.approachingBufferBPM = approachingBufferBPM
        self.hysteresisBPM = hysteresisBPM
        self.sustainedOvershootSeconds = sustainedOvershootSeconds
        self.alertCooldownSeconds = alertCooldownSeconds
        self.autoPauseEnabled = autoPauseEnabled
        self.announceKilometreSplits = announceKilometreSplits
        self.trendLeadTimeSeconds = trendLeadTimeSeconds
    }
}
