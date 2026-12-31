import SwiftUI

/// ZoneGuard Liquid Glass design primitives:
/// - AmbientMeshBackdrop gives native SwiftUI glass surfaces real luminance & depth to refract.
/// - ProgressiveBlurEdge creates silky variable-blur fade zones at scroll boundaries.
/// - ZoneGuardGlassCard pairs native `glassEffect` with crisp hairline specular lighting.
public struct AmbientMeshBackdrop: View {
    public var accentColor: Color
    public var intensity: Double

    public init(accentColor: Color = ZoneGuardTheme.accent, intensity: Double = 0.24) {
        self.accentColor = accentColor
        self.intensity = intensity
    }

    public var body: some View {
        ZStack {
            ZoneGuardTheme.graphite
                .ignoresSafeArea()

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                // Primary electric-lime / zone-reactive orb
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [accentColor.opacity(intensity), accentColor.opacity(0.0)],
                            center: .center,
                            startRadius: 10,
                            endRadius: max(w, h) * 0.55
                        )
                    )
                    .frame(width: w * 1.1, height: w * 1.1)
                    .position(x: w * 0.85, y: h * 0.08)

                // Cool steel-blue counter-orb for depth
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(red: 0.20, green: 0.48, blue: 0.96).opacity(intensity * 0.65), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: max(w, h) * 0.5
                        )
                    )
                    .frame(width: w * 0.95, height: w * 0.95)
                    .position(x: w * 0.08, y: h * 0.42)

                // Soft lower emerald/lime bloom for floating tab bar refraction
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [accentColor.opacity(intensity * 0.38), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: max(w, h) * 0.45
                        )
                    )
                    .frame(width: w * 0.85, height: w * 0.85)
                    .position(x: w * 0.5, y: h * 0.98)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

/// Variable progressive blur overlay for top/bottom scroll edges.
/// Uses stepped material layers with directional opacity masks for smooth optical falloff.
public struct ProgressiveBlurEdge: View {
    public enum Edge {
        case top
        case bottom
    }

    public let edge: Edge
    public var height: CGFloat

    public init(edge: Edge, height: CGFloat = 110) {
        self.edge = edge
        self.height = height
    }

    private var startPoint: UnitPoint { edge == .top ? .top : .bottom }
    private var endPoint: UnitPoint { edge == .top ? .bottom : .top }

    public var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.95), location: 0.0),
                            .init(color: .black.opacity(0.55), location: 0.45),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: startPoint,
                        endPoint: endPoint
                    )
                )

            LinearGradient(
                stops: [
                    .init(color: ZoneGuardTheme.graphite.opacity(0.72), location: 0.0),
                    .init(color: ZoneGuardTheme.graphite.opacity(0.28), location: 0.5),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: startPoint,
                endPoint: endPoint
            )
        }
        .frame(height: height)
        .ignoresSafeArea(edges: edge == .top ? .top : .bottom)
        .allowsHitTesting(false)
    }
}

/// Elevated Liquid Glass container card using native `glassEffect` + specular hairline edge.
public struct GlassSurfaceModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var interactive: Bool
    public var tint: Color?

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let style: Glass = {
            var base: Glass = .regular
            if let tint {
                base = base.tint(tint)
            }
            if interactive {
                base = base.interactive()
            }
            return base
        }()

        content
            .glassEffect(style, in: shape)
            .overlay(
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.26),
                                Color.white.opacity(0.06),
                                Color.white.opacity(0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
                    .allowsHitTesting(false)
            )
    }
}

public extension View {
    func zoneGuardGlassCard(cornerRadius: CGFloat = 24, interactive: Bool = false, tint: Color? = nil) -> some View {
        modifier(GlassSurfaceModifier(cornerRadius: cornerRadius, interactive: interactive, tint: tint))
    }

    func zoneGuardBackground(accent: Color = ZoneGuardTheme.accent, intensity: Double = 0.24) -> some View {
        background(AmbientMeshBackdrop(accentColor: accent, intensity: intensity))
    }
}
