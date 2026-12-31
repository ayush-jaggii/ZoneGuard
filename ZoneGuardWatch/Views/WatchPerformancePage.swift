import SwiftUI

struct WatchPerformancePage: View {
    @Bindable var manager: WorkoutManager

    var body: some View {
        ZStack {
            AmbientMeshBackdrop(accentColor: ZoneGuardTheme.accent, intensity: 0.18)

            ScrollView {
                VStack(spacing: 6) {
                    Text("RUNNING DYNAMICS")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    metricRow(
                        label: "Cadence",
                        value: UnitsAndFormatting.cadenceString(manager.metrics.cadenceSPM),
                        source: manager.metrics.cadenceAvailability
                    )
                    metricRow(
                        label: "Power",
                        value: UnitsAndFormatting.wattsString(manager.metrics.runningPowerWatts),
                        source: manager.metrics.powerAvailability
                    )
                    metricRow(
                        label: "Stride",
                        value: UnitsAndFormatting.strideString(manager.metrics.strideLengthMeters),
                        source: manager.metrics.strideAvailability
                    )
                    metricRow(
                        label: "Vert Osc",
                        value: UnitsAndFormatting.oscillationString(manager.metrics.verticalOscillationCM),
                        source: manager.metrics.verticalOscillationAvailability
                    )
                    metricRow(
                        label: "GCT",
                        value: UnitsAndFormatting.groundContactString(manager.metrics.groundContactTimeMS),
                        source: manager.metrics.groundContactTimeAvailability
                    )
                    metricRow(
                        label: "Elev Gain",
                        value: UnitsAndFormatting.elevationString(meters: manager.metrics.elevationGainMeters, unit: manager.settings.unitSystem),
                        source: .liveHealthKit
                    )
                }
                .padding(.horizontal, 4)
            }
        }
    }

    private func metricRow(label: String, value: String, source: MetricAvailability) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                if source == .calculatedFromMotion {
                    Text("Motion")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(ZoneGuardTheme.accent.opacity(0.8))
                } else if source == .unavailable {
                    Text("Unavailable")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(.secondary.opacity(0.6))
                }
            }
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(source == .unavailable ? Color.secondary : Color.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .glassEffect(.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
