import SwiftUI

struct HeartRateZoneSettingsView: View {
    @Bindable var store: iOSAppStore

    var body: some View {
        Form {
            Section("Calculation Method") {
                Picker("Method", selection: $store.settings.zoneConfig.method) {
                    ForEach(ZoneCalculationMethod.allCases) { method in
                        Text(method.displayName).tag(method)
                    }
                }

                if store.settings.zoneConfig.method != .customBPM {
                    Stepper(value: $store.settings.zoneConfig.maxHeartRate, in: 130...225, step: 1) {
                        HStack {
                            Text("Max Heart Rate")
                            Spacer()
                            Text("\(Int(store.settings.zoneConfig.maxHeartRate)) BPM")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if store.settings.zoneConfig.method == .heartRateReserve {
                    Stepper(value: $store.settings.zoneConfig.restingHeartRate, in: 35...100, step: 1) {
                        HStack {
                            Text("Resting Heart Rate")
                            Spacer()
                            Text("\(Int(store.settings.zoneConfig.restingHeartRate)) BPM")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Resolved Zone Boundaries") {
                ForEach(store.settings.zoneConfig.resolvedRanges()) { range in
                    HStack {
                        Circle()
                            .fill(ZoneGuardTheme.color(for: range.zone))
                            .frame(width: 10, height: 10)
                        Text("\(range.zone.shortLabel) · \(range.zone.name)")
                        Spacer()
                        Text("\(Int(range.lowerBPM))–\(Int(range.upperBPM)) BPM")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                Button {
                    store.saveAndPushSettings()
                } label: {
                    Label("Save & Sync to Watch", systemImage: "applewatch.and.arrow.forward")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(ZoneGuardTheme.accent)
                .foregroundStyle(.black)
            }
        }
        .navigationTitle("Heart-Rate Zones")
    }
}
