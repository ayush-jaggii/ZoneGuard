import SwiftUI

struct TodayDashboardView: View {
    @Bindable var store: iOSAppStore

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientMeshBackdrop(
                    accentColor: ZoneGuardTheme.color(for: store.profiles.first?.primaryTargetZone ?? .zone2),
                    intensity: 0.28
                )

                ScrollView {
                    VStack(spacing: 18) {
                        // Hero Weekly Summary Glass Card
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Label("ZONEGUARD", systemImage: "waveform.path.ecg")
                                    .font(.caption.weight(.bold))
                                    .tracking(1.4)
                                    .foregroundStyle(ZoneGuardTheme.accent)
                                Spacer()
                                if store.isSyncingHealthKit {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(store.isHealthAuthorized ? ZoneGuardTheme.accent : .orange)
                                            .frame(width: 6, height: 6)
                                        Text(store.isHealthAuthorized ? "HEALTH LIVE" : "SYNC")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .glassEffect(.clear, in: .capsule)
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("This Week")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.secondary)
                                Text(UnitsAndFormatting.distanceString(meters: store.weeklyDistanceMeters, unit: store.settings.unitSystem))
                                    .font(.system(size: 46, weight: .heavy, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                            }

                            GlassEffectContainer(spacing: 10) {
                                HStack(spacing: 10) {
                                    glassStatChip("Runs", "\(store.weeklyWorkouts.count)")
                                    glassStatChip("Time", UnitsAndFormatting.durationString(seconds: store.weeklyDurationSeconds))
                                    glassStatChip("Target", store.profiles.first?.primaryTargetZone.shortLabel ?? "Z2")
                                }
                            }
                        }
                        .padding(22)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .zoneGuardGlassCard(cornerRadius: 28, tint: ZoneGuardTheme.accent.opacity(0.08))

                        // Start on Watch interactive glass banner
                        HStack(spacing: 14) {
                            Image(systemName: "applewatch.radiowaves.left.and.right")
                                .font(.title2)
                                .foregroundStyle(ZoneGuardTheme.accent)
                                .frame(width: 48, height: 48)
                                .glassEffect(.regular.interactive().tint(ZoneGuardTheme.accent.opacity(0.16)), in: .circle)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Ready on Apple Watch")
                                    .font(.headline.weight(.semibold))
                                Text("Start Outdoor Run on your SE 2. Routes, splits, and coaching sync here automatically.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(16)
                        .zoneGuardGlassCard(cornerRadius: 22, interactive: true)

                        // Most Recent Run
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Recent Run")
                                .font(.title3.weight(.bold))

                            if let latest = store.workouts.first {
                                NavigationLink {
                                    WorkoutDetailView(workout: latest, unit: store.settings.unitSystem)
                                } label: {
                                    WorkoutRowCard(workout: latest, unit: store.settings.unitSystem)
                                }
                                .buttonStyle(.plain)
                            } else {
                                ContentUnavailableView(
                                    "No Runs Yet",
                                    systemImage: "figure.run",
                                    description: Text("Complete an outdoor run on Apple Watch with ZoneGuard, or pull to refresh from Apple Health.")
                                )
                                .padding(.vertical, 24)
                                .frame(maxWidth: .infinity)
                                .zoneGuardGlassCard(cornerRadius: 24)
                            }
                        }

                        // Active Zone Thresholds Glass Card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Your Heart-Rate Zones")
                                    .font(.title3.weight(.bold))
                                Spacer()
                                NavigationLink("Edit") {
                                    HeartRateZoneSettingsView(store: store)
                                }
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .glassEffect(.regular.interactive(), in: .capsule)
                            }

                            VStack(spacing: 8) {
                                ForEach(store.settings.zoneConfig.resolvedRanges()) { range in
                                    HStack {
                                        Circle()
                                            .fill(ZoneGuardTheme.color(for: range.zone))
                                            .frame(width: 10, height: 10)
                                            .shadow(color: ZoneGuardTheme.color(for: range.zone).opacity(0.8), radius: 5)
                                        Text("\(range.zone.shortLabel) · \(range.zone.name)")
                                            .font(.subheadline.weight(.medium))
                                        Spacer()
                                        Text("\(Int(range.lowerBPM))–\(Int(range.upperBPM)) BPM")
                                            .font(.subheadline.weight(.semibold))
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 3)
                                }
                            }
                            .padding(18)
                            .zoneGuardGlassCard(cornerRadius: 24)
                        }
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
                .scrollEdgeEffectStyle(.soft, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .bottom)

                // Progressive optical blur overlays on top & bottom edges
                VStack {
                    ProgressiveBlurEdge(edge: .top, height: 84)
                    Spacer()
                    ProgressiveBlurEdge(edge: .bottom, height: 76)
                }
                .allowsHitTesting(false)
            }
            .navigationTitle("Today")
            .refreshable {
                await store.requestHealthAccessAndSync()
            }
        }
    }

    private func glassStatChip(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.weight(.bold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .glassEffect(.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct WorkoutRowCard: View {
    let workout: CompletedWorkoutRecord
    let unit: UnitSystem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(workout.profileName)
                        .font(.headline.weight(.semibold))
                    Text(workout.startDate.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(String(format: "%.0f%% match", workout.adherenceScorePercent))
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .glassEffect(.regular.tint(ZoneGuardTheme.accent.opacity(0.22)), in: .capsule)
                    .foregroundStyle(ZoneGuardTheme.accent)
            }

            HStack(spacing: 18) {
                metric("DIST", UnitsAndFormatting.distanceString(meters: workout.distanceMeters, unit: unit))
                metric("TIME", UnitsAndFormatting.durationString(seconds: workout.durationSeconds))
                metric("PACE", UnitsAndFormatting.paceString(secondsPerKm: workout.averagePaceSecPerKm, unit: unit))
                metric("AVG HR", UnitsAndFormatting.bpmString(workout.averageHeartRateBPM))
            }

            ZoneDistributionBar(distribution: workout.zoneDistribution)
                .frame(height: 8)
        }
        .padding(18)
        .zoneGuardGlassCard(cornerRadius: 22, interactive: true)
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
        }
    }
}

struct ZoneDistributionBar: View {
    let distribution: ZoneDistribution

    var body: some View {
        GeometryReader { geo in
            let total = max(1, distribution.totalMeasuredSeconds)
            HStack(spacing: 2) {
                ForEach(HeartRateZone.allCases) { zone in
                    let fraction = distribution.seconds(in: zone) / total
                    if fraction > 0.01 {
                        Capsule()
                            .fill(ZoneGuardTheme.color(for: zone))
                            .frame(width: max(4, (geo.size.width - 8) * fraction))
                    }
                }
            }
        }
    }
}
