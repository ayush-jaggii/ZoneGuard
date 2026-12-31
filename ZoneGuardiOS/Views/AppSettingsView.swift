import SwiftUI

struct AppSettingsView: View {
    @Bindable var store: iOSAppStore

    var body: some View {
        NavigationStack {
            Form {
                Section("Heart-Rate Coaching") {
                    NavigationLink("Heart-Rate Zones") {
                        HeartRateZoneSettingsView(store: store)
                    }

                    Picker("Alert Mode", selection: $store.settings.coachingConfig.alertMode) {
                        ForEach(CoachingAlertMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }

                    Stepper(value: $store.settings.coachingConfig.approachingBufferBPM, in: 2...12, step: 1) {
                        HStack {
                            Text("Early Warning Buffer")
                            Spacer()
                            Text("\(Int(store.settings.coachingConfig.approachingBufferBPM)) BPM")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }

                    Stepper(value: $store.settings.coachingConfig.alertCooldownSeconds, in: 10...90, step: 5) {
                        HStack {
                            Text("Alert Cooldown")
                            Spacer()
                            Text("\(Int(store.settings.coachingConfig.alertCooldownSeconds)) s")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }

                    Toggle("Voice Split Announcements", isOn: $store.settings.coachingConfig.announceKilometreSplits)
                    Toggle("Auto Pause", isOn: $store.settings.coachingConfig.autoPauseEnabled)
                }

                Section("Preferences") {
                    Picker("Measurement Units", selection: $store.settings.unitSystem) {
                        ForEach(UnitSystem.allCases) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                }

                Section("Apple Health & Watch") {
                    HStack {
                        Text("HealthKit Access")
                        Spacer()
                        Text(store.isHealthAuthorized ? "Connected" : "Not Connected")
                            .foregroundStyle(store.isHealthAuthorized ? ZoneGuardTheme.accent : .orange)
                    }

                    Button("Refresh HealthKit Workouts") {
                        Task { await store.requestHealthAccessAndSync() }
                    }

                    Button("Sync Settings to Apple Watch") {
                        store.saveAndPushSettings()
                    }
                }

                Section("Privacy") {
                    Text("All workout data, GPS routes, and heart-rate coaching stay on-device and in Apple Health. ZoneGuard uses zero third-party analytics or external servers.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .onChange(of: store.settings) { _, _ in
                store.saveAndPushSettings()
            }
        }
    }
}
