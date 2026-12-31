import SwiftUI

struct WatchSettingsView: View {
    @Bindable var manager: WorkoutManager

    var body: some View {
        Form {
            Picker("Coaching Mode", selection: Binding(
                get: { manager.settings.coachingConfig.alertMode },
                set: { mode in
                    var updated = manager.settings
                    updated.coachingConfig.alertMode = mode
                    manager.applySettings(updated)
                }
            )) {
                ForEach(CoachingAlertMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }

            Picker("Units", selection: Binding(
                get: { manager.settings.unitSystem },
                set: { unit in
                    var updated = manager.settings
                    updated.unitSystem = unit
                    manager.applySettings(updated)
                }
            )) {
                ForEach(UnitSystem.allCases) { unit in
                    Text(unit.displayName).tag(unit)
                }
            }

            Toggle("Auto Pause", isOn: Binding(
                get: { manager.settings.coachingConfig.autoPauseEnabled },
                set: { val in
                    var updated = manager.settings
                    updated.coachingConfig.autoPauseEnabled = val
                    manager.applySettings(updated)
                }
            ))

            Toggle("Split Voice Alerts", isOn: Binding(
                get: { manager.settings.coachingConfig.announceKilometreSplits },
                set: { val in
                    var updated = manager.settings
                    updated.coachingConfig.announceKilometreSplits = val
                    manager.applySettings(updated)
                }
            ))
        }
        .navigationTitle("Settings")
    }
}
