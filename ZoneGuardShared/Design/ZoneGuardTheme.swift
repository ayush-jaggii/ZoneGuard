import SwiftUI

/// ZoneGuard visual identity: deep graphite, frosted white, electric lime accent,
/// and distinct semantic zone colors (Z1 Blue, Z2 Green, Z3 Amber/Orange, Z4 Red, Z5 Purple).
public enum ZoneGuardTheme {
    public static let accent = Color(red: 0.78, green: 1.00, blue: 0.22) // Electric lime
    public static let graphite = Color(red: 0.08, green: 0.09, blue: 0.11)
    public static let surface = Color(red: 0.13, green: 0.14, blue: 0.17)
    public static let elevatedSurface = Color(red: 0.18, green: 0.19, blue: 0.23)

    public static func color(for zone: HeartRateZone) -> Color {
        switch zone {
        case .zone1: return Color(red: 0.24, green: 0.62, blue: 1.00) // Blue
        case .zone2: return Color(red: 0.20, green: 0.86, blue: 0.45) // Green
        case .zone3: return Color(red: 1.00, green: 0.70, blue: 0.16) // Yellow/Orange
        case .zone4: return Color(red: 1.00, green: 0.29, blue: 0.27) // Red
        case .zone5: return Color(red: 0.74, green: 0.36, blue: 1.00) // Purple
        }
    }

    public static func color(for stage: CoachingStage, fallbackZone: HeartRateZone) -> Color {
        switch stage {
        case .inZone, .recovered: return color(for: fallbackZone)
        case .approaching: return Color(red: 1.00, green: 0.76, blue: 0.18)
        case .entering: return Color(red: 1.00, green: 0.42, blue: 0.20)
        case .sustainedOvershoot, .zoneBudgetExceeded: return Color(red: 1.00, green: 0.23, blue: 0.23)
        }
    }
}
