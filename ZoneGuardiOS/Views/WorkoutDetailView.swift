import SwiftUI
import Charts

struct WorkoutDetailView: View {
    let workout: CompletedWorkoutRecord
    let unit: UnitSystem

    var body: some View {
        ZStack {
            AmbientMeshBackdrop(accentColor: ZoneGuardTheme.color(for: workout.profileTargetZone), intensity: 0.25)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Route map framed with specular glass rim
                    RouteMapView(route: workout.route, splits: workout.splits)
                        .frame(height: 250)
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.75)
                                .allowsHitTesting(false)
                        )

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        metricTile("Distance", UnitsAndFormatting.distanceString(meters: workout.distanceMeters, unit: unit))
                        metricTile("Duration", UnitsAndFormatting.durationString(seconds: workout.durationSeconds))
                        metricTile("Avg Pace", UnitsAndFormatting.paceString(secondsPerKm: workout.averagePaceSecPerKm, unit: unit, includeUnit: true))
                        metricTile("Avg / Max HR", "\(UnitsAndFormatting.bpmString(workout.averageHeartRateBPM)) / \(UnitsAndFormatting.bpmString(workout.maxHeartRateBPM))")
                        metricTile("Active Energy", String(format: "%.0f kcal", workout.activeCalories))
                        metricTile("Elevation Gain", UnitsAndFormatting.elevationString(meters: workout.elevationGainMeters, unit: unit))
                    }

                    if !workout.heartRateSeries.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Heart Rate")
                                .font(.title3.weight(.bold))
                            Chart(workout.heartRateSeries) { point in
                                LineMark(
                                    x: .value("Minutes", point.elapsedSeconds / 60.0),
                                    y: .value("BPM", point.bpm)
                                )
                                .foregroundStyle(.red)
                                .lineStyle(StrokeStyle(lineWidth: 2))
                            }
                            .chartYScale(domain: .automatic(includesZero: false))
                            .frame(height: 180)
                        }
                        .padding(18)
                        .zoneGuardGlassCard(cornerRadius: 24)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Zone Adherence")
                                .font(.title3.weight(.bold))
                            Spacer()
                            Text(String(format: "%.0f%%", workout.adherenceScorePercent))
                                .font(.headline.weight(.bold))
                                .foregroundStyle(ZoneGuardTheme.accent)
                        }

                        ForEach(HeartRateZone.allCases) { zone in
                            let planned = workout.plannedAllocations[zone.rawValue] ?? 0
                            let actual = workout.zoneDistribution.percentage(in: zone)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("\(zone.shortLabel) · \(zone.name)")
                                        .font(.caption.weight(.semibold))
                                    Spacer()
                                    Text(String(format: "%.0f%% actual / %.0f%% plan", actual, planned))
                                        .font(.caption2)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.white.opacity(0.10))
                                        Capsule()
                                            .fill(ZoneGuardTheme.color(for: zone))
                                            .frame(width: max(2, geo.size.width * min(1, actual / 100.0)))
                                    }
                                }
                                .frame(height: 8)
                            }
                        }
                    }
                    .padding(18)
                    .zoneGuardGlassCard(cornerRadius: 24)

                    if let recovery = workout.recovery, !recovery.curveSamples.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Heart-Rate Recovery")
                                .font(.title3.weight(.bold))
                            HStack(spacing: 12) {
                                metricTile("1 min drop", recovery.oneMinuteRecoveryBPM.map { String(format: "-%.0f BPM", $0) } ?? "--")
                                metricTile("2 min drop", recovery.twoMinuteRecoveryBPM.map { String(format: "-%.0f BPM", $0) } ?? "--")
                            }
                            Chart(recovery.curveSamples) { pt in
                                LineMark(
                                    x: .value("Seconds", pt.elapsedSeconds),
                                    y: .value("BPM", pt.bpm)
                                )
                                .foregroundStyle(ZoneGuardTheme.accent)
                            }
                            .chartYScale(domain: .automatic(includesZero: false))
                            .frame(height: 140)
                        }
                        .padding(18)
                        .zoneGuardGlassCard(cornerRadius: 24)
                    }

                    if !workout.splits.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Splits")
                                .font(.title3.weight(.bold))
                            ForEach(workout.splits) { split in
                                HStack {
                                    Text(split.isManualLap ? "Lap \(split.index)" : "KM \(split.index)")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(width: 64, alignment: .leading)
                                    Text(UnitsAndFormatting.paceString(secondsPerKm: split.averagePaceSecPerKm, unit: unit))
                                        .font(.subheadline.weight(.bold))
                                        .monospacedDigit()
                                    Spacer()
                                    Text("\(UnitsAndFormatting.bpmString(split.averageHeartRateBPM)) BPM")
                                        .font(.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                                Divider().opacity(0.2)
                            }
                        }
                        .padding(18)
                        .zoneGuardGlassCard(cornerRadius: 24)
                    }
                }
                .padding()
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .scrollEdgeEffectStyle(.soft, for: .bottom)
        }
        .navigationTitle(workout.profileName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func metricTile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.weight(.bold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .zoneGuardGlassCard(cornerRadius: 18)
    }
}
