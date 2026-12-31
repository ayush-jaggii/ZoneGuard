import SwiftUI

struct ActiveWorkoutView: View {
    @Bindable var manager: WorkoutManager
    @State private var selectedPage: Int = 1 // Start directly on Metrics page

    var body: some View {
        TabView(selection: $selectedPage) {
            WatchControlsPage(manager: manager)
                .tag(0)

            WatchMetricsPage(manager: manager)
                .tag(1)

            WatchCoachingPage(manager: manager)
                .tag(2)

            WatchPerformancePage(manager: manager)
                .tag(3)
        }
        .tabViewStyle(.page)
        .overlay(alignment: .top) {
            if let alert = manager.activeAlert, alert.stage != .inZone {
                coachingBanner(alert)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.35), value: manager.activeAlert?.id)
    }

    @ViewBuilder
    private func coachingBanner(_ alert: CoachingAlert) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(ZoneGuardTheme.color(for: alert.stage, fallbackZone: alert.currentZone))
                .frame(width: 6, height: 6)
            Text(alert.message)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .glassEffect(.regular, in: .capsule)
        .padding(.top, 2)
    }
}
