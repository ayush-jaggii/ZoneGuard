import Foundation

/// Identifies the five standard training heart-rate zones.
public enum HeartRateZone: Int, CaseIterable, Codable, Sendable, Identifiable, Comparable {
    case zone1 = 1
    case zone2 = 2
    case zone3 = 3
    case zone4 = 4
    case zone5 = 5

    public var id: Int { rawValue }

    public var shortLabel: String { "Z\(rawValue)" }

    public var title: String { "Zone \(rawValue)" }

    public var name: String {
        switch self {
        case .zone1: return "Recovery"
        case .zone2: return "Aerobic Base"
        case .zone3: return "Tempo"
        case .zone4: return "Threshold"
        case .zone5: return "VO2 Max"
        }
    }

    public var next: HeartRateZone? {
        HeartRateZone(rawValue: rawValue + 1)
    }

    public var previous: HeartRateZone? {
        HeartRateZone(rawValue: rawValue - 1)
    }

    public static func < (lhs: HeartRateZone, rhs: HeartRateZone) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Method used to derive heart-rate zone boundaries.
public enum ZoneCalculationMethod: String, CaseIterable, Codable, Sendable, Identifiable {
    case percentageOfMaxHR
    case heartRateReserve
    case customBPM

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .percentageOfMaxHR: return "% of Max HR"
        case .heartRateReserve: return "Heart-Rate Reserve (Karvonen)"
        case .customBPM: return "Custom BPM"
        }
    }
}

/// Closed-lower, open-upper (except Zone 5) BPM range for a single zone.
public struct HeartRateZoneRange: Codable, Sendable, Equatable, Identifiable {
    public let zone: HeartRateZone
    public var lowerBPM: Double
    public var upperBPM: Double

    public var id: Int { zone.rawValue }

    public init(zone: HeartRateZone, lowerBPM: Double, upperBPM: Double) {
        self.zone = zone
        self.lowerBPM = lowerBPM
        self.upperBPM = upperBPM
    }

    public func contains(_ bpm: Double) -> Bool {
        if zone == .zone5 {
            return bpm >= lowerBPM
        } else if zone == .zone1 {
            return bpm < upperBPM
        }
        return bpm >= lowerBPM && bpm < upperBPM
    }

    public var spanBPM: Double {
        max(1, upperBPM - lowerBPM)
    }
}

/// Complete heart-rate zone configuration owned by the user.
public struct HeartRateZoneConfiguration: Codable, Sendable, Equatable {
    public var method: ZoneCalculationMethod
    public var maxHeartRate: Double
    public var restingHeartRate: Double
    /// Ordered Z1...Z5 boundaries used when `method == .customBPM`.
    public var customRanges: [HeartRateZoneRange]

    public init(
        method: ZoneCalculationMethod = .percentageOfMaxHR,
        maxHeartRate: Double = 190,
        restingHeartRate: Double = 58,
        customRanges: [HeartRateZoneRange]? = nil
    ) {
        self.method = method
        self.maxHeartRate = maxHeartRate
        self.restingHeartRate = restingHeartRate
        self.customRanges = customRanges ?? Self.defaultRanges(maxHR: maxHeartRate)
    }

    public static func defaultRanges(maxHR: Double) -> [HeartRateZoneRange] {
        [
            HeartRateZoneRange(zone: .zone1, lowerBPM: round(maxHR * 0.50), upperBPM: round(maxHR * 0.60)),
            HeartRateZoneRange(zone: .zone2, lowerBPM: round(maxHR * 0.60), upperBPM: round(maxHR * 0.70)),
            HeartRateZoneRange(zone: .zone3, lowerBPM: round(maxHR * 0.70), upperBPM: round(maxHR * 0.80)),
            HeartRateZoneRange(zone: .zone4, lowerBPM: round(maxHR * 0.80), upperBPM: round(maxHR * 0.90)),
            HeartRateZoneRange(zone: .zone5, lowerBPM: round(maxHR * 0.90), upperBPM: round(maxHR * 1.00))
        ]
    }

    /// Resolves the active Z1...Z5 ranges based on the selected calculation method.
    public func resolvedRanges() -> [HeartRateZoneRange] {
        let safeMax = max(120, min(230, maxHeartRate))
        let safeRest = max(30, min(safeMax - 40, restingHeartRate))

        switch method {
        case .percentageOfMaxHR:
            return Self.defaultRanges(maxHR: safeMax)
        case .heartRateReserve:
            let reserve = safeMax - safeRest
            let percents: [(HeartRateZone, Double, Double)] = [
                (.zone1, 0.50, 0.60),
                (.zone2, 0.60, 0.70),
                (.zone3, 0.70, 0.80),
                (.zone4, 0.80, 0.90),
                (.zone5, 0.90, 1.00)
            ]
            return percents.map { zone, low, high in
                HeartRateZoneRange(
                    zone: zone,
                    lowerBPM: round(safeRest + reserve * low),
                    upperBPM: round(safeRest + reserve * high)
                )
            }
        case .customBPM:
            let sorted = customRanges.sorted { $0.zone < $1.zone }
            guard sorted.count == 5 else { return Self.defaultRanges(maxHR: safeMax) }
            return sorted
        }
    }

    public func range(for zone: HeartRateZone) -> HeartRateZoneRange {
        let ranges = resolvedRanges()
        return ranges.first { $0.zone == zone } ?? HeartRateZoneRange(zone: zone, lowerBPM: 120, upperBPM: 140)
    }
}

/// Real-time snapshot of the user's heart-rate position relative to their zones.
public struct ZoneStatusSnapshot: Codable, Sendable, Equatable {
    public let currentBPM: Double
    public let currentZone: HeartRateZone
    public let lowerBoundaryBPM: Double
    public let upperBoundaryBPM: Double
    public let bpmToUpperBoundary: Double
    public let bpmAboveLowerBoundary: Double
    public let progressInZone: Double // 0...1

    public init(
        currentBPM: Double,
        currentZone: HeartRateZone,
        lowerBoundaryBPM: Double,
        upperBoundaryBPM: Double,
        bpmToUpperBoundary: Double,
        bpmAboveLowerBoundary: Double,
        progressInZone: Double
    ) {
        self.currentBPM = currentBPM
        self.currentZone = currentZone
        self.lowerBoundaryBPM = lowerBoundaryBPM
        self.upperBoundaryBPM = upperBoundaryBPM
        self.bpmToUpperBoundary = bpmToUpperBoundary
        self.bpmAboveLowerBoundary = bpmAboveLowerBoundary
        self.progressInZone = progressInZone
    }
}

/// Accumulated duration and percentage spent in each zone.
public struct ZoneDistribution: Codable, Sendable, Equatable {
    /// Seconds spent in each zone keyed by `HeartRateZone.rawValue` (1...5).
    public var secondsByZone: [Int: TimeInterval]
    /// Seconds where no valid heart-rate data was available (gap exceeding timeout).
    public var missingDataSeconds: TimeInterval

    public init(secondsByZone: [Int: TimeInterval] = [:], missingDataSeconds: TimeInterval = 0) {
        var base: [Int: TimeInterval] = [:]
        for z in HeartRateZone.allCases {
            base[z.rawValue] = secondsByZone[z.rawValue] ?? 0
        }
        self.secondsByZone = base
        self.missingDataSeconds = missingDataSeconds
    }

    public var totalMeasuredSeconds: TimeInterval {
        HeartRateZone.allCases.reduce(0) { $0 + (secondsByZone[$1.rawValue] ?? 0) }
    }

    public func seconds(in zone: HeartRateZone) -> TimeInterval {
        secondsByZone[zone.rawValue] ?? 0
    }

    public func percentage(in zone: HeartRateZone) -> Double {
        let total = totalMeasuredSeconds
        guard total > 0 else { return 0 }
        return (seconds(in: zone) / total) * 100.0
    }

    public mutating func add(_ duration: TimeInterval, to zone: HeartRateZone) {
        guard duration > 0 else { return }
        secondsByZone[zone.rawValue, default: 0] += duration
    }
}

/// Tracks planned vs. actual zone allocation during or after a workout.
public struct ZoneBudgetItem: Identifiable, Sendable, Equatable {
    public let zone: HeartRateZone
    public let targetPercentage: Double
    public let targetSeconds: TimeInterval
    public let actualSeconds: TimeInterval
    public let actualPercentage: Double

    public var id: Int { zone.rawValue }

    public var remainingSeconds: TimeInterval {
        targetSeconds - actualSeconds
    }

    public var isOverBudget: Bool {
        actualSeconds > targetSeconds + 15 // 15s grace
    }

    public var completionFraction: Double {
        guard targetSeconds > 0 else { return actualSeconds > 0 ? 1.5 : 0 }
        return actualSeconds / targetSeconds
    }
}
