import SwiftUI

struct WatchCoachingPage: View {
    @Bindable var manager: WorkoutManager

    private var targetZone: HeartRateZone { manager.selectedProfile.primaryTargetZone }
    private var currentZone: HeartRateZone { manager.zoneStatus?.currentZone ?? targetZone }
    private var targetRange: HeartRateZoneRange { manager.settings.zoneConfig.range(for: targetZone) }

    private var statusColor: Color {
        ZoneGuardTheme.color(for: manager.coachingStage, fallbackZone: currentZone)
    }

    private var statusHeadline: String {
        switch manager.coachingStage {
        case .inZone: return "ON TARGET"
        case .approaching: return "APPROACHING"
        case .entering: return "EASE PACE"
        case .sustainedOvershoot: return "OVERSHOOT"
        case .zoneBudgetExceeded: return "OVER BUDGET"
        case .recovered: return "RECOVERED"
        }
    }

    private var bpmRemainingText: String {
        guard let bpm = manager.metrics.heartRateBPM else { return "Waiting for HR" }
        let delta = targetRange.upperBPM - bpm
        if delta >= 0 {
            return String(format: "%.0f BPM below cap", delta)
        } else {
            return String(format: "+%.0f BPM over cap", abs(delta))
        }
    }

    var body: some View {
        ZStack {
            AmbientMeshBackdrop(accentColor: statusColor, intensity: 0.34)

            VStack(spacing: 8) {
                Text(statusHeadline)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.8)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .glassEffect(.regular.tint(statusColor.opacity(0.30)), in: .capsule)
                    .foregroundStyle(.white)

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(UnitsAndFormatting.bpmString(manager.metrics.heartRateBPM))
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("BPM")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                GeometryReader { geo in
                    let progress = manager.zoneStatus?.progressInZone ?? 0.5
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.14))
                            .frame(height: 10)
                        Capsule()
                            .fill(statusColor)
                            .frame(width: max(8, geo.size.width * progress), height: 10)
                            .shadow(color: statusColor.opacity(0.75), radius: 6)
                    }
                }
                .frame(height: 10)
                .padding(.horizontal, 6)

                HStack {
                    Text("\(Int(targetRange.lowerBPM))")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Target \(targetZone.shortLabel)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ZoneGuardTheme.color(for: targetZone))
                    Spacer()
                    Text("\(Int(targetRange.upperBPM))")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 6)

                Text(bpmRemainingText)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(statusColor)
            }
            .padding(.horizontal, 6)
        }
    }
}
