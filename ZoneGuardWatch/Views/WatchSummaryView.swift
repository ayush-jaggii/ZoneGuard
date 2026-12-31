import SwiftUI

struct WatchSummaryView: View {
    @Bindable var manager: WorkoutManager

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(ZoneGuardTheme.accent)

                Text(manager.phase == .recovery ? "Saving & Recovery" : "Run Saved")
                    .font(.headline.weight(.bold))

                if let w = manager.lastCompletedWorkout {
                    VStack(spacing: 6) {
                        summaryRow("Distance", UnitsAndFormatting.distanceString(meters: w.distanceMeters, unit: manager.settings.unitSystem))
                        summaryRow("Time", UnitsAndFormatting.durationString(seconds: w.durationSeconds))
                        summaryRow("Avg Pace", UnitsAndFormatting.paceString(secondsPerKm: w.averagePaceSecPerKm, unit: manager.settings.unitSystem, includeUnit: true))
                        summaryRow("Avg HR", "\(UnitsAndFormatting.bpmString(w.averageHeartRateBPM)) BPM")
                        summaryRow("Adherence", String(format: "%.0f%%", w.adherenceScorePercent))
                    }
                    .padding(10)
                    .background(ZoneGuardTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                if let rec = manager.recoveryData {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("HR RECOVERY")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.secondary)
                        HStack {
                            recoveryPill("1m", rec.oneMinuteRecoveryBPM)
                            recoveryPill("2m", rec.twoMinuteRecoveryBPM)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(ZoneGuardTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                Text("Full route & charts on iPhone")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)

                Button(manager.phase == .recovery ? "Finish Recovery" : "Done") {
                    if manager.phase == .recovery {
                        manager.finalizeRecovery()
                    } else {
                        manager.dismissSummary()
                    }
                }
                .buttonStyle(.glassProminent)
                .tint(ZoneGuardTheme.accent)
                .foregroundStyle(.black)
            }
            .padding(.horizontal, 4)
        }
    }

    private func summaryRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.bold))
                .monospacedDigit()
        }
    }

    private func recoveryPill(_ label: String, _ drop: Double?) -> some View {
        VStack(alignment: .leading) {
            Text(label).font(.system(size: 9)).foregroundStyle(.secondary)
            Text(drop.map { String(format: "-%.0f BPM", $0) } ?? "--")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(ZoneGuardTheme.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
