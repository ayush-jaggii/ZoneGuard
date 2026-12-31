import SwiftUI

@main
struct ZoneGuardWatchApp: App {
    @State private var workoutManager = WorkoutManager()

    var body: some Scene {
        WindowGroup {
            Group {
                switch workoutManager.phase {
                case .idle, .starting:
                    WatchHomeView(manager: workoutManager)
                case .running, .paused, .saving:
                    ActiveWorkoutView(manager: workoutManager)
                case .recovery, .summary:
                    WatchSummaryView(manager: workoutManager)
                }
            }
            .environment(workoutManager)
            .task {
                await workoutManager.requestPermissions()
            }
        }
    }
}
