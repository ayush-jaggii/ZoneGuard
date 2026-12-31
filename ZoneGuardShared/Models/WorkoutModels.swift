import Foundation

/// Coordinate record for a GPS route point.
public struct RouteCoordinate: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var latitude: Double
    public var longitude: Double
    public var altitudeMeters: Double
    public var horizontalAccuracyMeters: Double
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        latitude: Double,
        longitude: Double,
        altitudeMeters: Double = 0,
        horizontalAccuracyMeters: Double = 0,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
        self.altitudeMeters = altitudeMeters
        self.horizontalAccuracyMeters = horizontalAccuracyMeters
        self.timestamp = timestamp
    }
}

/// Predictive coaching alert stage.
public enum CoachingStage: String, Codable, Sendable, Equatable {
    case inZone
    case approaching
    case entering
    case sustainedOvershoot
    case recovered
    case zoneBudgetExceeded
}

/// Event emitted by the predictive coaching engine.
public struct CoachingAlert: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var stage: CoachingStage
    public var currentBPM: Double
    public var currentZone: HeartRateZone
    public var targetZone: HeartRateZone
    public var boundaryBPM: Double
    public var message: String
    public var spokenPrompt: String
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        stage: CoachingStage,
        currentBPM: Double,
        currentZone: HeartRateZone,
        targetZone: HeartRateZone,
        boundaryBPM: Double,
        message: String,
        spokenPrompt: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.stage = stage
        self.currentBPM = currentBPM
        self.currentZone = currentZone
        self.targetZone = targetZone
        self.boundaryBPM = boundaryBPM
        self.message = message
        self.spokenPrompt = spokenPrompt
        self.timestamp = timestamp
    }
}

/// Workout event saved alongside the session.
public struct WorkoutEventRecord: Codable, Sendable, Equatable, Identifiable {
    public enum Kind: String, Codable, Sendable {
        case pause
        case resume
        case lap
        case segment
        case zoneAlert
    }

    public var id: UUID
    public var kind: Kind
    public var timestamp: Date
    public var note: String?

    public init(id: UUID = UUID(), kind: Kind, timestamp: Date = Date(), note: String? = nil) {
        self.id = id
        self.kind = kind
        self.timestamp = timestamp
        self.note = note
    }
}

/// Complete record of a finished workout synced between Watch and iPhone.
/// HealthKit remains the authoritative source of truth for saved workouts;
/// this record carries ZoneGuard-specific coaching, adherence, and recovery metadata.
public struct CompletedWorkoutRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    /// Linked `HKWorkout.uuid` when saved to Apple Health.
    public var healthKitWorkoutUUID: UUID?
    public var startDate: Date
    public var endDate: Date
    public var durationSeconds: TimeInterval
    public var distanceMeters: Double
    public var averagePaceSecPerKm: Double?
    public var bestPaceSecPerKm: Double?
    public var averageHeartRateBPM: Double?
    public var maxHeartRateBPM: Double?
    public var activeCalories: Double
    public var totalCalories: Double?
    public var elevationGainMeters: Double
    public var profileName: String
    public var profileTargetZone: HeartRateZone
    public var plannedAllocations: [Int: Double]
    public var zoneDistribution: ZoneDistribution
    public var splits: [SplitRecord]
    public var route: [RouteCoordinate]
    public var heartRateSeries: [HeartRateSamplePoint]
    public var cadenceSeries: [DynamicsSamplePoint]
    public var powerSeries: [DynamicsSamplePoint]
    public var strideLengthSeries: [DynamicsSamplePoint]
    public var verticalOscillationSeries: [DynamicsSamplePoint]
    public var groundContactTimeSeries: [DynamicsSamplePoint]
    public var recovery: HeartRateRecoveryData?
    public var coachingAlertCount: Int
    public var savedToHealthKit: Bool

    public init(
        id: UUID = UUID(),
        healthKitWorkoutUUID: UUID? = nil,
        startDate: Date,
        endDate: Date,
        durationSeconds: TimeInterval,
        distanceMeters: Double,
        averagePaceSecPerKm: Double? = nil,
        bestPaceSecPerKm: Double? = nil,
        averageHeartRateBPM: Double? = nil,
        maxHeartRateBPM: Double? = nil,
        activeCalories: Double = 0,
        totalCalories: Double? = nil,
        elevationGainMeters: Double = 0,
        profileName: String = "Outdoor Run",
        profileTargetZone: HeartRateZone = .zone2,
        plannedAllocations: [Int: Double] = [1: 10, 2: 85, 3: 5, 4: 0, 5: 0],
        zoneDistribution: ZoneDistribution = ZoneDistribution(),
        splits: [SplitRecord] = [],
        route: [RouteCoordinate] = [],
        heartRateSeries: [HeartRateSamplePoint] = [],
        cadenceSeries: [DynamicsSamplePoint] = [],
        powerSeries: [DynamicsSamplePoint] = [],
        strideLengthSeries: [DynamicsSamplePoint] = [],
        verticalOscillationSeries: [DynamicsSamplePoint] = [],
        groundContactTimeSeries: [DynamicsSamplePoint] = [],
        recovery: HeartRateRecoveryData? = nil,
        coachingAlertCount: Int = 0,
        savedToHealthKit: Bool = false
    ) {
        self.id = id
        self.healthKitWorkoutUUID = healthKitWorkoutUUID
        self.startDate = startDate
        self.endDate = endDate
        self.durationSeconds = durationSeconds
        self.distanceMeters = distanceMeters
        self.averagePaceSecPerKm = averagePaceSecPerKm
        self.bestPaceSecPerKm = bestPaceSecPerKm
        self.averageHeartRateBPM = averageHeartRateBPM
        self.maxHeartRateBPM = maxHeartRateBPM
        self.activeCalories = activeCalories
        self.totalCalories = totalCalories
        self.elevationGainMeters = elevationGainMeters
        self.profileName = profileName
        self.profileTargetZone = profileTargetZone
        self.plannedAllocations = plannedAllocations
        self.zoneDistribution = zoneDistribution
        self.splits = splits
        self.route = route
        self.heartRateSeries = heartRateSeries
        self.cadenceSeries = cadenceSeries
        self.powerSeries = powerSeries
        self.strideLengthSeries = strideLengthSeries
        self.verticalOscillationSeries = verticalOscillationSeries
        self.groundContactTimeSeries = groundContactTimeSeries
        self.recovery = recovery
        self.coachingAlertCount = coachingAlertCount
        self.savedToHealthKit = savedToHealthKit
    }

    /// Adherence score (0...100%) comparing actual vs. planned zone distribution.
    public var adherenceScorePercent: Double {
        let totalAbsError = HeartRateZone.allCases.reduce(0.0) { partial, zone in
            let planned = plannedAllocations[zone.rawValue] ?? 0
            let actual = zoneDistribution.percentage(in: zone)
            return partial + abs(planned - actual)
        }
        return max(0, min(100, 100.0 - (totalAbsError / 2.0)))
    }
}

/// User-facing settings shared across iPhone and Watch.
public struct ZoneGuardSettings: Codable, Sendable, Equatable {
    public var zoneConfig: HeartRateZoneConfiguration
    public var coachingConfig: CoachingConfiguration
    public var unitSystem: UnitSystem

    public init(
        zoneConfig: HeartRateZoneConfiguration = HeartRateZoneConfiguration(),
        coachingConfig: CoachingConfiguration = CoachingConfiguration(),
        unitSystem: UnitSystem = .metric
    ) {
        self.zoneConfig = zoneConfig
        self.coachingConfig = coachingConfig
        self.unitSystem = unitSystem
    }
}
