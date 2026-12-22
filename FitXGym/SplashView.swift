import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    @State private var strikeProgress: CGFloat = 0
    @State private var boltIntensity: Double = 0
    @State private var impactFlash: Double = 0
    @State private var shockwaveScale: CGFloat = 0.25
    @State private var shockwaveOpacity: Double = 0
    @State private var showLogo = false
    @State private var pulseGlow = false
    @State private var showTagline = false
    @State private var liftSheet = false

    var body: some View {
        GeometryReader { geo in
            let strikeY = geo.size.height * 0.455

            ZStack {
                // Official FITX carbon black backdrop
                LinearGradient(
                    colors: [FitXTheme.brandDark, Color(red: 0.065, green: 0.075, blue: 0.068)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                // Atmospheric sky flash when the bolt strikes
                RadialGradient(
                    colors: [
                        FitXTheme.primary.opacity(0.32 * impactFlash),
                        FitXTheme.primary.opacity(0.08 * impactFlash),
                        .clear
                    ],
                    center: UnitPoint(x: 0.5, y: 0.44),
                    startRadius: 10,
                    endRadius: geo.size.height * 0.62
                )
                .blendMode(.plusLighter)
                .ignoresSafeArea()

                // Ambient neon-lime aura behind FITX logo
                Circle()
                    .fill(FitXTheme.primary.opacity(pulseGlow ? 0.24 : 0.06))
                    .frame(width: 280, height: 280)
                    .blur(radius: 72)
                    .position(x: geo.size.width / 2, y: strikeY)
                    .blendMode(.plusLighter)

                // Realistic multi-branch electric lightning strike from top edge into logo
                ElectricLightningStrike(progress: strikeProgress)
                    .frame(width: min(geo.size.width * 0.78, 320), height: strikeY + 12)
                    .position(x: geo.size.width / 2, y: (strikeY + 12) / 2)
                    .opacity(boltIntensity)
                    .blendMode(.plusLighter)

                // Impact core flare + expanding shockwave ring at strike point
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    .white.opacity(0.95),
                                    FitXTheme.primary.opacity(0.75),
                                    FitXTheme.primary.opacity(0.0)
                                ],
                                center: .center,
                                startRadius: 2,
                                endRadius: 95
                            )
                        )
                        .frame(width: 190, height: 190)
                        .scaleEffect(0.65 + impactFlash * 0.55)
                        .opacity(impactFlash)

                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.9), FitXTheme.primary],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 2.2
                        )
                        .frame(width: 120, height: 120)
                        .scaleEffect(shockwaveScale)
                        .opacity(shockwaveOpacity)
                        .blur(radius: 0.8)
                }
                .position(x: geo.size.width / 2, y: strikeY)
                .blendMode(.plusLighter)

                // Official FITX GYM emblem + wordmark + tagline
                VStack(spacing: 20) {
                    Image("fitx_logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 245)
                        .shadow(color: FitXTheme.primary.opacity(pulseGlow ? 0.45 : 0.15), radius: 26, y: 6)
                        .scaleEffect(showLogo ? 1.0 : 0.72)
                        .opacity(showLogo ? 1 : 0)

                    Text("#XTENDYOURLIMIT  •  24/7 GYM")
                        .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                        .tracking(2.6)
                        .foregroundStyle(FitXTheme.primary)
                        .opacity(showTagline ? 1 : 0)
                        .offset(y: showTagline ? 0 : 10)
                }
                .position(x: geo.size.width / 2, y: strikeY + 18)
                .offset(y: liftSheet ? -88 : 0)

                // Smooth curved white sheet sweep transitioning into LoginView
                VStack {
                    Spacer()
                    UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34)
                        .fill(.white)
                        .frame(height: liftSheet ? 470 : 0)
                        .ignoresSafeArea(edges: .bottom)
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .task {
            // 1. High-speed strike from top of screen straight into FITX emblem
            boltIntensity = 1.0
            withAnimation(.easeIn(duration: 0.16)) {
                strikeProgress = 1.0
            }
            try? await Task.sleep(for: .milliseconds(145))

            // 2. Impact detonation + logo snap + shockwave ring
            impactFlash = 1.0
            shockwaveOpacity = 0.9
            withAnimation(.easeOut(duration: 0.45)) {
                shockwaveScale = 2.4
                shockwaveOpacity = 0
            }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) {
                showLogo = true
                pulseGlow = true
            }

            // 3. Natural electric double-flicker before dissipating
            try? await Task.sleep(for: .milliseconds(75))
            withAnimation(.linear(duration: 0.045)) {
                boltIntensity = 0.22
                impactFlash = 0.35
            }
            try? await Task.sleep(for: .milliseconds(50))
            withAnimation(.linear(duration: 0.045)) {
                boltIntensity = 0.95
                impactFlash = 0.75
            }
            try? await Task.sleep(for: .milliseconds(80))
            withAnimation(.easeOut(duration: 0.24)) {
                boltIntensity = 0
                impactFlash = 0
            }

            // 4. Tagline reveal + sheet transition to LoginView
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.easeOut(duration: 0.32)) {
                showTagline = true
            }
            try? await Task.sleep(for: .milliseconds(760))
            withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                liftSheet = true
            }
            try? await Task.sleep(for: .milliseconds(360))
            onFinish()
        }
    }
}

// MARK: - Multi-branch additive plasma lightning bolt

private struct ElectricLightningStrike: View {
    var progress: CGFloat

    private static let trunk: [CGPoint] = [
        CGPoint(x: 0.58, y: 0.00),
        CGPoint(x: 0.55, y: 0.05),
        CGPoint(x: 0.60, y: 0.10),
        CGPoint(x: 0.52, y: 0.17),
        CGPoint(x: 0.54, y: 0.22),
        CGPoint(x: 0.46, y: 0.31),
        CGPoint(x: 0.51, y: 0.36),
        CGPoint(x: 0.42, y: 0.46),
        CGPoint(x: 0.48, y: 0.51),
        CGPoint(x: 0.44, y: 0.60),
        CGPoint(x: 0.53, y: 0.68),
        CGPoint(x: 0.47, y: 0.76),
        CGPoint(x: 0.52, y: 0.83),
        CGPoint(x: 0.48, y: 0.91),
        CGPoint(x: 0.50, y: 0.99)
    ]

    private static let branches: [[CGPoint]] = [
        // Upper-left fork
        [
            CGPoint(x: 0.52, y: 0.17),
            CGPoint(x: 0.43, y: 0.22),
            CGPoint(x: 0.39, y: 0.28),
            CGPoint(x: 0.30, y: 0.34),
            CGPoint(x: 0.26, y: 0.41)
        ],
        // Upper-right fork
        [
            CGPoint(x: 0.54, y: 0.22),
            CGPoint(x: 0.64, y: 0.28),
            CGPoint(x: 0.69, y: 0.35),
            CGPoint(x: 0.78, y: 0.42)
        ],
        // Mid-left major fork
        [
            CGPoint(x: 0.42, y: 0.46),
            CGPoint(x: 0.32, y: 0.53),
            CGPoint(x: 0.28, y: 0.61),
            CGPoint(x: 0.19, y: 0.68)
        ],
        // Lower-right fork
        [
            CGPoint(x: 0.53, y: 0.68),
            CGPoint(x: 0.63, y: 0.73),
            CGPoint(x: 0.68, y: 0.80),
            CGPoint(x: 0.76, y: 0.86)
        ],
        // Lower-left spark
        [
            CGPoint(x: 0.47, y: 0.76),
            CGPoint(x: 0.38, y: 0.81),
            CGPoint(x: 0.34, y: 0.88)
        ]
    ]

    private static let twigs: [[CGPoint]] = [
        [CGPoint(x: 0.39, y: 0.28), CGPoint(x: 0.41, y: 0.35), CGPoint(x: 0.37, y: 0.40)],
        [CGPoint(x: 0.64, y: 0.28), CGPoint(x: 0.63, y: 0.36), CGPoint(x: 0.67, y: 0.43)],
        [CGPoint(x: 0.32, y: 0.53), CGPoint(x: 0.35, y: 0.61), CGPoint(x: 0.31, y: 0.67)],
        [CGPoint(x: 0.63, y: 0.73), CGPoint(x: 0.60, y: 0.80), CGPoint(x: 0.63, y: 0.86)]
    ]

    var body: some View {
        let hotLime = Color(red: 0.84, green: 1.0, blue: 0.48)
        let roundStroke: (CGFloat) -> StrokeStyle = { width in
            StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .miter)
        }

        ZStack {
            // Layer 1: Wide atmospheric neon-lime corona
            BoltPolyline(points: Self.trunk)
                .stroke(FitXTheme.primary.opacity(0.45), style: roundStroke(24))
                .blur(radius: 18)

            // Layer 2: Intense inner lime glow (trunk + forks)
            BoltPolyline(points: Self.trunk)
                .stroke(FitXTheme.primary.opacity(0.92), style: roundStroke(9))
                .blur(radius: 5)

            ForEach(Self.branches.indices, id: \.self) { idx in
                BoltPolyline(points: Self.branches[idx])
                    .stroke(FitXTheme.primary.opacity(0.65), style: roundStroke(6))
                    .blur(radius: 4.5)
            }

            // Layer 3: Razor-sharp hot lime jacket + fine twigs
            BoltPolyline(points: Self.trunk)
                .stroke(hotLime, style: roundStroke(3.6))
                .blur(radius: 0.9)

            ForEach(Self.branches.indices, id: \.self) { idx in
                BoltPolyline(points: Self.branches[idx])
                    .stroke(hotLime.opacity(0.9), style: roundStroke(1.8))
            }

            ForEach(Self.twigs.indices, id: \.self) { idx in
                BoltPolyline(points: Self.twigs[idx])
                    .stroke(FitXTheme.primary.opacity(0.75), style: roundStroke(1.0))
                    .blur(radius: 0.4)
            }

            // Layer 4: White-hot plasma core
            BoltPolyline(points: Self.trunk)
                .stroke(.white, style: roundStroke(1.8))

            ForEach(Self.branches.indices, id: \.self) { idx in
                BoltPolyline(points: Self.branches[idx])
                    .stroke(.white.opacity(0.92), style: roundStroke(0.85))
            }

            ForEach(Self.twigs.indices, id: \.self) { idx in
                BoltPolyline(points: Self.twigs[idx])
                    .stroke(.white.opacity(0.65), style: roundStroke(0.55))
            }
        }
        // Top-to-bottom strike wipe mask so branches ignite naturally as the trunk passes them
        .mask {
            Rectangle()
                .scaleEffect(y: max(0.001, progress), anchor: .top)
        }
    }
}

private struct BoltPolyline: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: first.x * rect.width, y: first.y * rect.height))
        for pt in points.dropFirst() {
            path.addLine(to: CGPoint(x: pt.x * rect.width, y: pt.y * rect.height))
        }
        return path
    }
}
