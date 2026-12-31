import SwiftUI

struct WatchControlsPage: View {
    @Bindable var manager: WorkoutManager
    @State private var confirmFinish = false
    @State private var confirmDiscard = false

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    if manager.phase == .paused {
                        manager.resume()
                    } else {
                        manager.pause()
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: manager.phase == .paused ? "play.fill" : "pause.fill")
                            .font(.title3)
                        Text(manager.phase == .paused ? "Resume" : "Pause")
                            .font(.caption2.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.glassProminent)
                .tint(manager.phase == .paused ? ZoneGuardTheme.accent : .orange)
                .foregroundStyle(.black)

                Button {
                    manager.recordManualLap()
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "flag.fill")
                            .font(.title3)
                        Text("Lap")
                            .font(.caption2.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.glass)
            }

            Button {
                confirmFinish = true
            } label: {
                Label("Finish Run", systemImage: "stop.fill")
                    .font(.footnote.weight(.bold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(.red)
            .confirmationDialog("Finish this workout?", isPresented: $confirmFinish, titleVisibility: .visible) {
                Button("Save Workout") {
                    Task { await manager.finishAndSaveWorkout() }
                }
                Button("Discard", role: .destructive) {
                    confirmDiscard = true
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Discard workout without saving?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Discard Workout", role: .destructive) {
                    Task { await manager.discardWorkout() }
                }
                Button("Keep Running", role: .cancel) {}
            }
        }
        .padding(.horizontal, 6)
    }
}
