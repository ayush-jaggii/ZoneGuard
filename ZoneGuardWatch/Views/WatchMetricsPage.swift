import SwiftUI

struct WatchMetricsPage: View {
    @Bindable var manager: WorkoutManager

    private var currentZone: HeartRateZone {
        manager.zoneStatus?.currentZone ?? manager.selectedProfile.primaryTargetZone
    }

    var body: some View {
        ZStack {
            AmbientMeshBackdrop(
                accentColor: ZoneGuardTheme.color(for: currentZone),
                intensity: 0.24
            )

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(UnitsAndFormatting.durationString(seconds: manager.metrics.elapsedSeconds))
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(manager.phase == .paused ? .orange : ZoneGuardTheme.accent)
                    Spacer()
                    if manager.phase == .paused {
                        Text("PAUSED")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .glassEffect(.regular.tint(.orange.opacity(0.3)), in: .capsule)
                            .foregroundStyle(.orange)
                    }
                }

                Divider().opacity(0.2)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(UnitsAndFormatting.bpmString(manager.metrics.heartRateBPM))
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("BPM")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text(currentZone.shortLabel)
                            .font(.system(size: 12, weight: .bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .glassEffect(.regular.tint(ZoneGuardTheme.color(for: currentZone).opacity(0.38)), in: .capsule)
                            .foregroundStyle(.white)
                    }
                    Spacer()
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("DIST (\(UnitsAndFormatting.distanceUnitLabel(unit: manager.settings.unitSystem)))")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text(UnitsAndFormatting.distanceValue(meters: manager.metrics.distanceMeters, unit: manager.settings.unitSystem))
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("PACE")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text(UnitsAndFormatting.paceString(secondsPerKm: manager.metrics.currentPaceSecPerKm ?? manager.metrics.averagePaceSecPerKm, unit: manager.settings.unitSystem))
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                }

                HStack {
                    Text("K\(manager.metrics.currentSplitNumber) · \(UnitsAndFormatting.paceString(secondsPerKm: manager.metrics.currentSplitPaceSecPerKm, unit: manager.settings.unitSystem))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(String(format: "%.0f kcal", manager.metrics.activeCalories))
                        .font(.system(size: 11, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}
