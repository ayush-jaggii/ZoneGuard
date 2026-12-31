import SwiftUI

struct WorkoutPlannerView: View {
    @Bindable var store: iOSAppStore
    @State private var selectedProfileID: UUID?

    private var selectedIndex: Int? {
        guard let id = selectedProfileID ?? store.profiles.first?.id else { return nil }
        return store.profiles.firstIndex { $0.id == id }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Workout Profiles") {
                    ForEach(store.profiles) { profile in
                        Button {
                            selectedProfileID = profile.id
                        } label: {
                            HStack {
                                Image(systemName: profile.iconName)
                                    .font(.title3)
                                    .foregroundStyle(ZoneGuardTheme.color(for: profile.primaryTargetZone))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(profile.name)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(profile.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if (selectedProfileID ?? store.profiles.first?.id) == profile.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(ZoneGuardTheme.accent)
                                }
                            }
                        }
                    }
                }

                if let idx = selectedIndex {
                    Section("Target & Duration") {
                        Picker("Goal Type", selection: $store.profiles[idx].targetType) {
                            ForEach(WorkoutTargetType.allCases) { type in
                                Text(type.displayName).tag(type)
                            }
                        }

                        if store.profiles[idx].targetType == .duration {
                            let mins = Binding(
                                get: { store.profiles[idx].targetDurationSeconds / 60.0 },
                                set: { store.profiles[idx].targetDurationSeconds = $0 * 60.0 }
                            )
                            Stepper(value: mins, in: 10...180, step: 5) {
                                HStack {
                                    Text("Duration")
                                    Spacer()
                                    Text("\(Int(mins.wrappedValue)) min")
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                            }
                        } else if store.profiles[idx].targetType == .distance {
                            let km = Binding(
                                get: { store.profiles[idx].targetDistanceMeters / 1000.0 },
                                set: { store.profiles[idx].targetDistanceMeters = $0 * 1000.0 }
                            )
                            Stepper(value: km, in: 1...42, step: 1) {
                                HStack {
                                    Text("Distance")
                                    Spacer()
                                    Text(String(format: "%.0f km", km.wrappedValue))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }

                        Picker("Primary Zone", selection: $store.profiles[idx].primaryTargetZone) {
                            ForEach(HeartRateZone.allCases) { zone in
                                Text("\(zone.title) · \(zone.name)").tag(zone)
                            }
                        }
                    }

                    Section {
                        ForEach(HeartRateZone.allCases) { zone in
                            let value = Binding<Double>(
                                get: { store.profiles[idx].zoneAllocations[zone.rawValue] ?? 0 },
                                set: { store.profiles[idx].zoneAllocations[zone.rawValue] = $0 }
                            )
                            let targetSec = store.profiles[idx].targetSeconds(for: zone)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Circle()
                                        .fill(ZoneGuardTheme.color(for: zone))
                                        .frame(width: 10, height: 10)
                                    Text("\(zone.shortLabel) · \(zone.name)")
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Text("\(Int(value.wrappedValue))% (\(UnitsAndFormatting.durationString(seconds: targetSec)))")
                                        .font(.caption.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                                Slider(value: value, in: 0...100, step: 5)
                                    .tint(ZoneGuardTheme.color(for: zone))
                            }
                        }

                        HStack {
                            Text("Total Allocation")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            let total = store.profiles[idx].totalAllocationPercentage
                            Text("\(Int(total))%")
                                .font(.subheadline.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(store.profiles[idx].isAllocationValid ? ZoneGuardTheme.accent : .red)
                        }

                        if !store.profiles[idx].isAllocationValid {
                            Button("Normalize to 100%") {
                                store.profiles[idx].zoneAllocations = store.profiles[idx].normalizedAllocations()
                                store.saveAndPushProfiles()
                            }
                            .buttonStyle(.glass)
                        }
                    } header: {
                        Text("Zone Time Allocation")
                    } footer: {
                        Text("Allocations should sum to 100%. ZoneGuard warns when you exceed your planned zone budget rather than penalizing allowed tempo intervals.")
                    }

                    Section {
                        Button {
                            store.saveAndPushProfiles()
                        } label: {
                            Label("Sync Profiles to Apple Watch", systemImage: "applewatch.and.arrow.forward")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(ZoneGuardTheme.accent)
                        .foregroundStyle(.black)
                        .disabled(!store.profiles[idx].isAllocationValid)
                    }
                }
            }
            .navigationTitle("Run Planner")
        }
    }
}
