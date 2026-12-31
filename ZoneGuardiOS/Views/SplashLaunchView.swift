import SwiftUI

/// Animated Liquid Glass launch splash revealed smoothly when ZoneGuard opens.
struct SplashLaunchView: View {
    @State private var ringScale: CGFloat = 0.72
    @State private var ringOpacity: Double = 0.0
    @State private var pulseProgress: CGFloat = 0.0
    @State private var glowIntensity: Double = 0.12

    var body: some View {
        ZStack {
            AmbientMeshBackdrop(accentColor: ZoneGuardTheme.accent, intensity: glowIntensity)

            VStack(spacing: 22) {
                ZStack {
                    // Soft ambient pulse halo
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [ZoneGuardTheme.accent.opacity(0.32), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 110
                            )
                        )
                        .frame(width: 220, height: 220)
                        .scaleEffect(ringScale)

                    // Outer glass ring
                    Circle()
                        .fill(.clear)
                        .frame(width: 116, height: 116)
                        .glassEffect(.regular.tint(ZoneGuardTheme.accent.opacity(0.14)), in: .circle)
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [ZoneGuardTheme.accent, .white.opacity(0.55), ZoneGuardTheme.accent.opacity(0.25)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 2
                                )
                        )
                        .scaleEffect(ringScale)

                    // Animated pulse glyph
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(ZoneGuardTheme.accent)
                        .symbolEffect(.pulse.byLayer, options: .repeating)
                        .scaleEffect(0.85 + 0.15 * pulseProgress)
                }

                VStack(spacing: 6) {
                    Text("ZoneGuard")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .tracking(0.4)
                        .foregroundStyle(.white)

                    Text("PREDICTIVE HEART-RATE COACHING")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2.0)
                        .foregroundStyle(ZoneGuardTheme.accent.opacity(0.85))
                }
                .opacity(ringOpacity)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.72)) {
                ringScale = 1.0
                ringOpacity = 1.0
                pulseProgress = 1.0
                glowIntensity = 0.34
            }
        }
    }
}
