import SwiftUI

struct MainTabView: View {
    @Bindable var store: iOSAppStore

    var body: some View {
        TabView {
            TodayDashboardView(store: store)
                .tabItem {
                    Label("Today", systemImage: "figure.run.circle.fill")
                }

            WorkoutPlannerView(store: store)
                .tabItem {
                    Label("Run", systemImage: "slider.horizontal.3")
                }

            RunHistoryView(store: store)
                .tabItem {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }

            AnalyticsView(store: store)
                .tabItem {
                    Label("Analytics", systemImage: "chart.xyaxis.line")
                }

            AppSettingsView(store: store)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}
