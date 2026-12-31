import SwiftUI

struct WatchHomeView: View {
    @Bindable var manager: WorkoutManager
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientMeshBackdrop(
                    accentColor: ZoneGuardTheme.color(for: manager.selectedProfile.primaryTargetZone),
                    intensity: 0.30
                )

                ScrollView {
                    VStack(spacing: 12) {
                        HStack(spacing: 6) {
                            Image(systemName: "waveform.path.ecg")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(ZoneGuardTheme.accent)
                            Text("ZoneGuard")
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                showingSettings = true
                            } label: {
                                Image(systemName: "gearshape.fill")
                                    .font(.caption)
                            }
                            .buttonStyle(.glass)
                            .buttonBorderShape(.circle)
                        }
                        .padding(.horizontal, 4)

                        Button {
                            Task { await manager.startOutdoorRun() }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "figure.run")
                                    .font(.title3.weight(.bold))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(manager.phase == .starting ? "Starting..." : "Start Run")
                                        .font(.headline.weight(.bold))
                                    Text(manager.selectedProfile.name)
                                        .font(.caption2)
                                        .opacity(0.85)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.bold))
                                    .opacity(0.75)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(ZoneGuardTheme.accent)
                        .foregroundStyle(.black)
                        .disabled(manager.phase == .starting)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("PROFILES")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)

                            ForEach(manager.profiles) { profile in
                                let isSelected = profile.id == manager.selectedProfile.id
                                Button {
                                    manager.selectProfile(profile)
                                } label: {
                                    HStack(spacing: 8) {
                                        Circle()
                                            .fill(ZoneGuardTheme.color(for: profile.primaryTargetZone))
                                            .frame(width: 8, height: 8)
                                            .shadow(color: ZoneGuardTheme.color(for: profile.primaryTargetZone).opacity(0.9), radius: 4)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(profile.name)
                                                .font(.footnote.weight(.semibold))
                                                .foregroundStyle(.white)
                                            Text("Target \(profile.primaryTargetZone.shortLabel) · \(profile.subtitle)")
                                                .font(.system(size: 10))
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        if isSelected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.footnote)
                                                .foregroundStyle(ZoneGuardTheme.accent)
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .glassEffect(
                                        isSelected ? .regular.tint(ZoneGuardTheme.color(for: profile.primaryTargetZone).opacity(0.18)) : .clear,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if let error = manager.errorMessage {
                            Text(error)
                                .font(.caption2)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
            .sheet(isPresented: $showingSettings) {
                WatchSettingsView(manager: manager)
            }
        }
    }
}
