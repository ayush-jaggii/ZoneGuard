import SwiftUI
import Charts

struct AnalyticsView: View {
    @Bindable var store: iOSAppStore

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientMeshBackdrop(accentColor: Color(red: 0.24, green: 0.62, blue: 1.0), intensity: 0.22)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if store.workouts.isEmpty {
                            ContentUnavailableView(
                                "Not Enough Data Yet",
                                systemImage: "chart.bar.xaxis",
                                description: Text("Complete a few runs on Apple Watch to unlock distance, pace, and zone-distribution trends.")
                            )
                            .padding(.vertical, 36)
                            .frame(maxWidth: .infinity)
                            .zoneGuardGlassCard(cornerRadius: 24)
                        } else {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Distance Trend")
                                    .font(.title3.weight(.bold))
                                Chart(store.workouts.prefix(12).reversed()) { w in
                                    BarMark(
                                        x: .value("Date", w.startDate, unit: .day),
                                        y: .value("Distance", store.settings.unitSystem == .metric ? w.distanceMeters / 1000.0 : w.distanceMeters / 1609.344)
                                    )
                                    .foregroundStyle(ZoneGuardTheme.accent)
                                    .cornerRadius(6)
                                }
                                .frame(height: 190)
                            }
                            .padding(18)
                            .zoneGuardGlassCard(cornerRadius: 24)

                            let totalDist = store.aggregateZoneDistribution
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Overall Time in Zone")
                                    .font(.title3.weight(.bold))
                                Chart(HeartRateZone.allCases) { zone in
                                    BarMark(
                                        x: .value("Zone", zone.shortLabel),
                                        y: .value("Minutes", totalDist.seconds(in: zone) / 60.0)
                                    )
                                    .foregroundStyle(ZoneGuardTheme.color(for: zone))
                                    .cornerRadius(6)
                                }
                                .frame(height: 190)
                            }
                            .padding(18)
                            .zoneGuardGlassCard(cornerRadius: 24)

                            let hrWorkouts = store.workouts.prefix(12).reversed().filter { $0.averageHeartRateBPM != nil }
                            if !hrWorkouts.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("Average Heart Rate Trend")
                                        .font(.title3.weight(.bold))
                                    Chart(hrWorkouts) { w in
                                        LineMark(
                                            x: .value("Date", w.startDate),
                                            y: .value("BPM", w.averageHeartRateBPM ?? 0)
                                        )
                                        .foregroundStyle(.red)
                                        PointMark(
                                            x: .value("Date", w.startDate),
                                            y: .value("BPM", w.averageHeartRateBPM ?? 0)
                                        )
                                        .foregroundStyle(.red)
                                    }
                                    .chartYScale(domain: .automatic(includesZero: false))
                                    .frame(height: 170)
                                }
                                .padding(18)
                                .zoneGuardGlassCard(cornerRadius: 24)
                            }
                        }
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
                .scrollEdgeEffectStyle(.soft, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .bottom)

                VStack {
                    ProgressiveBlurEdge(edge: .top, height: 80)
                    Spacer()
                    ProgressiveBlurEdge(edge: .bottom, height: 72)
                }
                .allowsHitTesting(false)
            }
            .navigationTitle("Analytics")
        }
    }
}
