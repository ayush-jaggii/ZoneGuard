import SwiftUI

@main
struct ZoneGuardiOSApp: App {
    @State private var store = iOSAppStore()
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                MainTabView(store: store)
                    .environment(store)
                    .tint(ZoneGuardTheme.accent)
                    .preferredColorScheme(.dark)

                if showSplash {
                    SplashLaunchView()
                        .transition(.opacity.combined(with: .scale(scale: 1.04)))
                        .zIndex(10)
                }
            }
            .animation(.easeOut(duration: 0.45), value: showSplash)
            .task {
                async let syncTask: Void = store.requestHealthAccessAndSync()
                try? await Task.sleep(for: .milliseconds(1250))
                withAnimation {
                    showSplash = false
                }
                await syncTask
            }
        }
    }
}
