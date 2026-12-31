import Foundation

public enum UnitsAndFormatting {
    public static func distanceString(meters: Double, unit: UnitSystem, decimals: Int = 2) -> String {
        let value = unit == .metric ? meters / 1000.0 : meters / 1609.344
        let suffix = unit == .metric ? "km" : "mi"
        return String(format: "%.\(decimals)f %@", value, suffix)
    }

    public static func distanceValue(meters: Double, unit: UnitSystem, decimals: Int = 2) -> String {
        let value = unit == .metric ? meters / 1000.0 : meters / 1609.344
        return String(format: "%.\(decimals)f", value)
    }

    public static func distanceUnitLabel(unit: UnitSystem) -> String {
        unit == .metric ? "KM" : "MI"
    }

    public static func paceString(secondsPerKm: Double?, unit: UnitSystem, includeUnit: Bool = false) -> String {
        guard let secPerKm = secondsPerKm, secPerKm.isFinite, secPerKm > 120, secPerKm < 1800 else {
            return "--:--"
        }
        let secPerUnit = unit == .metric ? secPerKm : secPerKm * 1.609344
        let total = Int(secPerUnit.rounded())
        let mins = total / 60
        let secs = total % 60
        let formatted = String(format: "%d:%02d", mins, secs)
        if includeUnit {
            return formatted + (unit == .metric ? " /km" : " /mi")
        }
        return formatted
    }

    public static func durationString(seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let hours = total / 3600
        let mins = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, mins, secs)
        }
        return String(format: "%02d:%02d", mins, secs)
    }

    public static func bpmString(_ bpm: Double?) -> String {
        guard let bpm, bpm.isFinite, bpm > 0 else { return "--" }
        return String(format: "%.0f", bpm.rounded())
    }

    public static func elevationString(meters: Double, unit: UnitSystem) -> String {
        if unit == .metric {
            return String(format: "%.0f m", meters.rounded())
        } else {
            return String(format: "%.0f ft", (meters * 3.28084).rounded())
        }
    }

    public static func wattsString(_ watts: Double?) -> String {
        guard let watts, watts.isFinite, watts > 0 else { return "--" }
        return String(format: "%.0f W", watts.rounded())
    }

    public static func cadenceString(_ spm: Double?) -> String {
        guard let spm, spm.isFinite, spm > 0 else { return "--" }
        return String(format: "%.0f spm", spm.rounded())
    }

    public static func strideString(_ meters: Double?) -> String {
        guard let meters, meters.isFinite, meters > 0 else { return "--" }
        return String(format: "%.2f m", meters)
    }

    public static func oscillationString(_ cm: Double?) -> String {
        guard let cm, cm.isFinite, cm > 0 else { return "--" }
        return String(format: "%.1f cm", cm)
    }

    public static func groundContactString(_ ms: Double?) -> String {
        guard let ms, ms.isFinite, ms > 0 else { return "--" }
        return String(format: "%.0f ms", ms.rounded())
    }
}

public enum DataValidation {
    public static let minPlausibleBPM: Double = 35
    public static let maxPlausibleBPM: Double = 230
    public static let maxAcceptableHorizontalAccuracyMeters: Double = 45

    public static func isValidHeartRate(_ bpm: Double) -> Bool {
        bpm.isFinite && bpm >= minPlausibleBPM && bpm <= maxPlausibleBPM
    }

    public static func isValidLocationAccuracy(_ horizontalAccuracyMeters: Double) -> Bool {
        horizontalAccuracyMeters >= 0 && horizontalAccuracyMeters <= maxAcceptableHorizontalAccuracyMeters
    }

    public static func isValidAllocationSum(_ allocations: [Int: Double]) -> Bool {
        let sum = HeartRateZone.allCases.reduce(0.0) { $0 + (allocations[$1.rawValue] ?? 0) }
        return abs(sum - 100.0) < 0.01
    }
}
