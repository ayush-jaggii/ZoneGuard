import SwiftUI

struct RunHistoryView: View {
    @Bindable var store: iOSAppStore

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientMeshBackdrop(accentColor: ZoneGuardTheme.accent, intensity: 0.20)

                Group {
                    if store.workouts.isEmpty {
                        ContentUnavailableView(
                            "No Workouts Recorded",
                            systemImage: "figure.run",
                            description: Text("Your completed ZoneGuard runs and Apple Health outdoor runs will appear here.")
                        )
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 14) {
                                ForEach(store.workouts) { workout in
                                    NavigationLink {
                                        WorkoutDetailView(workout: workout, unit: store.settings.unitSystem)
                                    } label: {
                                        WorkoutRowCard(workout: workout, unit: store.settings.unitSystem)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding()
                            .padding(.bottom, 24)
                        }
                        .scrollEdgeEffectStyle(.soft, for: .top)
                        .scrollEdgeEffectStyle(.soft, for: .bottom)
                    }
                }

                VStack {
                    ProgressiveBlurEdge(edge: .top, height: 80)
                    Spacer()
                    ProgressiveBlurEdge(edge: .bottom, height: 72)
                }
                .allowsHitTesting(false)
            }
            .navigationTitle("History")
            .refreshable {
                await store.requestHealthAccessAndSync()
            }
        }
    }
}
