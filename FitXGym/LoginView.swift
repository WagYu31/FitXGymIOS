import SwiftUI
import UIKit

struct LoginView: View {
    @ObservedObject var session: FitXSession

    enum AuthMode: String, CaseIterable {
        case email = "Email"
        case otp = "WhatsApp OTP"
    }

    @State private var authMode: AuthMode = .email
    @State private var email = "xsquad@fitxgym.id"
    @State private var password = "fitx247password"
    @State private var phone = "+6281298765432"
    @State private var otpCode = ""
    @State private var otpSentHint: String?
    @State private var showPassword = false
    @State private var rememberMe = true
    @State private var showFreeTrial = false
    @State private var validationMessage: String?

    var body: some View {
        ZStack {
            GeometryReader { geo in
                ZStack(alignment: .top) {
                    // Dramatic FITX 24/7 gym hero artwork behind status bar
                    Image("hero_login")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height * 0.44, alignment: .top)
                        .clipped()
                        .overlay {
                            LinearGradient(
                                colors: [.black.opacity(0.42), .clear, .black.opacity(0.62)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                        .overlay(alignment: .topLeading) {
                            HStack(spacing: 8) {
                                Image("fitx_mark")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 18)
                                Text("FITX GYM  •  24/7")
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .tracking(1.4)
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.black.opacity(0.55), in: Capsule())
                            .overlay(Capsule().stroke(FitXTheme.primary.opacity(0.45), lineWidth: 1))
                            .padding(.top, 64)
                            .padding(.leading, 20)
                        }
                        .ignoresSafeArea(edges: .top)

                    // Rounded white login card overlapping the hero
                    VStack(spacing: 0) {
                        Spacer(minLength: geo.size.height * 0.34)

                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 16) {
                                VStack(spacing: 6) {
                                    Text("Welcome back")
                                        .font(.system(size: 28, weight: .bold, design: .rounded))
                                        .foregroundStyle(FitXTheme.ink)
                                    Text("Your X-Squad workouts & 24/7 access await")
                                        .font(.system(size: 14, weight: .regular))
                                        .foregroundStyle(FitXTheme.muted)
                                }
                                .padding(.top, 6)

                                // Compact Email / WhatsApp OTP switcher
                                Picker("Login Method", selection: $authMode) {
                                    ForEach(AuthMode.allCases, id: \.self) { mode in
                                        Text(mode.rawValue).tag(mode)
                                    }
                                }
                                .pickerStyle(.segmented)

                                if authMode == .email {
                                    emailFields
                                } else {
                                    otpFields
                                }

                                if let validationMessage {
                                    Text(validationMessage)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(Color(red: 0.85, green: 0.18, blue: 0.14))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }

                                // Primary Login button (FITX #ABF900 electric lime + carbon ink)
                                Button {
                                    if authMode == .email {
                                        triggerEmailLogin(requireValidation: true)
                                    } else {
                                        triggerOTPLogin()
                                    }
                                } label: {
                                    Text(authMode == .email ? "Login" : "Verify OTP & Masuk")
                                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                                        .foregroundStyle(FitXTheme.ink)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 52)
                                        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .shadow(color: FitXTheme.primary.opacity(0.38), radius: 12, y: 6)
                                }

                                // Divider
                                HStack(spacing: 12) {
                                    Rectangle().fill(FitXTheme.fieldBorder).frame(height: 1)
                                    Text("Or continue with")
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(FitXTheme.muted)
                                    Rectangle().fill(FitXTheme.fieldBorder).frame(height: 1)
                                }

                                // Social buttons
                                HStack(spacing: 14) {
                                    SocialAuthButton(title: "Google", symbol: "g.circle.fill", accent: Color(red: 0.92, green: 0.26, blue: 0.21)) {
                                        triggerEmailLogin(requireValidation: false)
                                    }
                                    SocialAuthButton(title: "Apple", symbol: "apple.logo", accent: FitXTheme.ink) {
                                        triggerEmailLogin(requireValidation: false)
                                    }
                                }

                                // Free Trial CTA
                                HStack(spacing: 5) {
                                    Text("New to FITX Gym?")
                                        .font(.system(size: 13.5))
                                        .foregroundStyle(FitXTheme.muted)
                                    Button("Claim Free Trial") {
                                        showFreeTrial = true
                                    }
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                                }
                                .padding(.top, 2)
                                .padding(.bottom, 24)
                            }
                            .padding(.horizontal, 24)
                            .padding(.top, 22)
                        }
                        .background(
                            UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                                .fill(.white)
                                .ignoresSafeArea(edges: .bottom)
                        )
                    }
                }
            }
        }
        .sheet(isPresented: $showFreeTrial) {
            FreeTrialSheet(selectedClub: session.selectedClub) {
                showFreeTrial = false
                triggerEmailLogin(requireValidation: false)
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }

    private var emailFields: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "envelope")
                    .foregroundStyle(FitXTheme.muted)
                    .frame(width: 20)
                TextField("Enter your email", text: $email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                    .font(.system(size: 15))
            }
            .padding(.horizontal, 16)
            .frame(height: 50)
            .background(FitXTheme.fieldBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FitXTheme.fieldBorder, lineWidth: 1))

            HStack(spacing: 12) {
                Image(systemName: "lock")
                    .foregroundStyle(FitXTheme.muted)
                    .frame(width: 20)
                Group {
                    if showPassword {
                        TextField("Enter your password", text: $password)
                    } else {
                        SecureField("Enter your password", text: $password)
                    }
                }
                .font(.system(size: 15))
                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .foregroundStyle(FitXTheme.muted)
                }
                .accessibilityLabel(showPassword ? "Hide password" : "Show password")
            }
            .padding(.horizontal, 16)
            .frame(height: 50)
            .background(FitXTheme.fieldBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FitXTheme.fieldBorder, lineWidth: 1))

            HStack {
                Button {
                    rememberMe.toggle()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: rememberMe ? "checkmark.square.fill" : "square")
                            .font(.system(size: 18))
                            .foregroundStyle(rememberMe ? FitXTheme.ink : FitXTheme.muted)
                        Text("Remember me")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(FitXTheme.ink)
                    }
                }
                Spacer()
                Button("Forgot password?") {
                    validationMessage = "Reset link dikirim ke \(email.isEmpty ? "email member FITX" : email)."
                }
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(FitXTheme.primaryTextOnLight)
            }
        }
    }

    private var otpFields: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "phone.fill")
                    .foregroundStyle(FitXTheme.muted)
                    .frame(width: 20)
                TextField("+62812...", text: $phone)
                    .keyboardType(.phonePad)
                    .font(.system(size: 15))
                Button("Kirim OTP") {
                    Task {
                        let res = await session.requestOTP(phone: phone)
                        otpCode = res.code
                        otpSentHint = res.live
                            ? "OTP Redis TTL 5m terkirim (Demo: \(res.code))"
                            : "Demo OTP: \(res.code)"
                        validationMessage = nil
                    }
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(FitXTheme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(FitXTheme.primary, in: Capsule())
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background(FitXTheme.fieldBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FitXTheme.fieldBorder, lineWidth: 1))

            HStack(spacing: 12) {
                Image(systemName: "key.fill")
                    .foregroundStyle(FitXTheme.muted)
                    .frame(width: 20)
                TextField("6-digit OTP code", text: $otpCode)
                    .keyboardType(.numberPad)
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
            }
            .padding(.horizontal, 16)
            .frame(height: 50)
            .background(FitXTheme.fieldBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FitXTheme.fieldBorder, lineWidth: 1))

            if let otpSentHint {
                Text(otpSentHint)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func triggerEmailLogin(requireValidation: Bool) {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if requireValidation && (!trimmed.contains("@") || password.count < 4) {
            validationMessage = "Masukkan email FITX yang valid dan password minimal 4 karakter."
            return
        }
        validationMessage = nil
        let targetEmail = trimmed.isEmpty ? "xsquad@fitxgym.id" : trimmed
        let targetPassword = password
        Task {
            let err = await session.runLoginTransition {
                await session.authenticate(email: targetEmail, password: targetPassword)
            }
            if let err {
                validationMessage = err
            }
        }
    }

    private func triggerOTPLogin() {
        guard otpCode.count == 6 else {
            validationMessage = "Klik 'Kirim OTP' lalu masukkan 6 digit kode OTP."
            return
        }
        validationMessage = nil
        let targetPhone = phone
        let targetCode = otpCode
        Task {
            let err = await session.runLoginTransition {
                await session.verifyOTP(phone: targetPhone, code: targetCode)
            }
            if let err {
                validationMessage = err
            }
        }
    }
}

private struct SocialAuthButton: View {
    let title: String
    let symbol: String
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(FitXTheme.ink)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(FitXTheme.fieldBorder, lineWidth: 1)
            )
        }
    }
}

/// Full-screen obsidian kinetic FITX logo assembly + fly-through portal reveal into MainTabView.
struct FitXLoginTransitionOverlay: View {
    let phase: LoginTransitionPhase

    @State private var curtainVisible = false
    @State private var armsLocked = false
    @State private var coreIgnited = false
    @State private var burstExpanded = false
    @State private var progressFill: CGFloat = 0.06

    private var isGranted: Bool { phase == .granted || phase == .revealing }
    private var isRevealing: Bool { phase == .revealing }

    var body: some View {
        ZStack {
            // Obsidian studio backdrop with subtle diagonal architectural lines
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.035, green: 0.042, blue: 0.055),
                        Color(red: 0.060, green: 0.070, blue: 0.072),
                        Color(red: 0.030, green: 0.036, blue: 0.048)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Subtle slanted speed-lines matching FITX emblem angle
                HStack(spacing: 42) {
                    ForEach(0..<8, id: \.self) { _ in
                        Rectangle()
                            .fill(.white.opacity(0.028))
                            .frame(width: 1)
                    }
                }
                .rotationEffect(.degrees(16))
                .scaleEffect(1.4)

                // Tight radial studio highlight behind the locked emblem (no muddy green blob)
                RadialGradient(
                    colors: [
                        FitXTheme.primary.opacity(isGranted ? 0.22 : (coreIgnited ? 0.13 : 0.03)),
                        .clear
                    ],
                    center: .center,
                    startRadius: 6,
                    endRadius: isGranted ? 230 : 165
                )
            }
            .clipped()
            .ignoresSafeArea()
            .opacity(curtainVisible && !isRevealing ? 1 : 0)
            .animation(.easeOut(duration: 0.24), value: curtainVisible)
            .animation(.easeInOut(duration: 0.46), value: isRevealing)

            // Kinetic 3-piece vector FITX logo + editorial typography
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let traceHead = t.truncatingRemainder(dividingBy: 1.05) / 1.05
                let sheen = t.truncatingRemainder(dividingBy: 1.35) / 1.35
                let corePulse = 1.0 + 0.06 * sin(t * 7.0)

                VStack(spacing: 28) {
                    ZStack {
                        // Crisp geometric slanted shockframe (expands once on magnetic lock-in)
                        FitXCoreShape()
                            .stroke(
                                FitXTheme.primary.opacity(burstExpanded ? 0 : (coreIgnited ? 0.95 : 0)),
                                style: StrokeStyle(lineWidth: 1.6, lineJoin: .miter)
                            )
                            .frame(width: 142, height: 114)
                            .scaleEffect(burstExpanded ? 3.2 : (coreIgnited ? 1.05 : 0.4))
                            .animation(.easeOut(duration: 0.56), value: burstExpanded)

                        // Piece 1: Top-Left metallic F-arm sliding in along italic axis
                        metallicArm(shape: FitXTopArmShape(), sheen: sheen, traceHead: traceHead, reverseTrace: false)
                            .offset(x: armsLocked ? 0 : -74, y: armsLocked ? 0 : -26)
                            .opacity(armsLocked ? 1 : 0)
                            .animation(.spring(response: 0.44, dampingFraction: 0.74), value: armsLocked)

                        // Piece 2: Bottom-Right metallic G-hook locking symmetrically from opposite diagonal
                        metallicArm(shape: FitXBottomHookShape(), sheen: sheen, traceHead: traceHead, reverseTrace: true)
                            .offset(x: armsLocked ? 0 : 74, y: armsLocked ? 0 : 26)
                            .opacity(armsLocked ? 1 : 0)
                            .animation(.spring(response: 0.44, dampingFraction: 0.74), value: armsLocked)

                        // Piece 3: Electric-lime ignition core snapping into center lock
                        FitXCoreShape()
                            .fill(
                                LinearGradient(
                                    colors: isGranted
                                        ? [.white, FitXTheme.primary]
                                        : [Color(red: 0.78, green: 1.0, blue: 0.25), FitXTheme.primary],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 142, height: 114)
                            .shadow(color: FitXTheme.primary.opacity(isGranted ? 0.95 : 0.65), radius: isGranted ? 18 : 10)
                            .scaleEffect(coreIgnited ? (isGranted ? 1.14 : corePulse) : 0.05)
                            .rotationEffect(.degrees(coreIgnited ? 0 : -14))
                            .opacity(coreIgnited ? 1 : 0)
                            .animation(.spring(response: 0.34, dampingFraction: 0.62), value: coreIgnited)
                    }
                    .frame(width: 170, height: 132)
                    // Fly-through portal zoom into MainTabView on reveal
                    .scaleEffect(isRevealing ? 4.8 : (isGranted ? 1.08 : 1.0))
                    .opacity(isRevealing ? 0 : 1)
                    .animation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.52), value: phase)

                    // Editorial brand lockup + hairline progress + crisp status morph
                    VStack(spacing: 14) {
                        HStack(spacing: 6) {
                            Text("FITX")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .tracking(4.5)
                                .foregroundStyle(.white)
                            Text("24/7")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .tracking(1.2)
                                .foregroundStyle(FitXTheme.ink)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(FitXTheme.primary, in: Capsule())
                        }

                        // Sleek 2.5pt hairline charge bar
                        GeometryReader { barGeo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(.white.opacity(0.12))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [FitXTheme.primaryDeep, FitXTheme.primary, .white],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(8, barGeo.size.width * progressFill))
                                    .shadow(color: FitXTheme.primary.opacity(0.7), radius: 6)
                                    .animation(.easeInOut(duration: 0.45), value: progressFill)
                            }
                        }
                        .frame(width: 152, height: 2.5)

                        HStack(spacing: 6) {
                            if isGranted {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(FitXTheme.primary)
                                    .transition(.scale.combined(with: .opacity))
                            }
                            Text(isGranted ? "ACCESS GRANTED" : "VERIFYING X-SQUAD PASS")
                                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                                .tracking(2.2)
                                .foregroundStyle(isGranted ? FitXTheme.primary : .white.opacity(0.62))
                        }
                        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isGranted)
                    }
                    .opacity(armsLocked && !isRevealing ? 1 : 0)
                    .offset(y: isRevealing ? 24 : (armsLocked ? 0 : 14))
                    .animation(.easeOut(duration: 0.35), value: armsLocked)
                    .animation(.easeInOut(duration: 0.32), value: isRevealing)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.easeOut(duration: 0.24)) {
                curtainVisible = true
            }
            try? await Task.sleep(for: .milliseconds(45))
            withAnimation(.spring(response: 0.44, dampingFraction: 0.74)) {
                armsLocked = true
            }
            withAnimation(.easeInOut(duration: 0.92)) {
                progressFill = 0.84
            }
            try? await Task.sleep(for: .milliseconds(250))
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.62)) {
                coreIgnited = true
            }
            withAnimation(.easeOut(duration: 0.56)) {
                burstExpanded = true
            }
        }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .granted {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                    progressFill = 1.0
                }
            }
        }
    }

    private func metallicArm<S: Shape>(shape: S, sheen: Double, traceHead: Double, reverseTrace: Bool) -> some View {
        let start = reverseTrace ? max(0, 1.0 - traceHead - 0.28) : traceHead
        let end = reverseTrace ? max(0, 1.0 - traceHead) : min(1.0, traceHead + 0.28)
        return ZStack {
            // Brushed titanium-silver fill
            shape
                .fill(
                    LinearGradient(
                        colors: [
                            Color(white: 0.78),
                            Color(white: 0.98),
                            Color(white: 0.82)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    // Crisp diagonal specular metallic sheen
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.95), FitXTheme.primary.opacity(0.45), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: 56, height: 150)
                    .rotationEffect(.degrees(18))
                    .offset(x: -115 + sheen * 230)
                    .mask(shape)
                }

            // Razor-sharp electric-lime laser trace skimming along the emblem edge
            shape
                .trim(from: start, to: end)
                .stroke(
                    isGranted ? FitXTheme.primary : FitXTheme.primary.opacity(0.92),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .miter)
                )
                .shadow(color: FitXTheme.primary.opacity(0.85), radius: 5)
        }
        .frame(width: 142, height: 114)
    }
}

// MARK: - Exact Vector Geometry of the Official FITX Emblem (360×290 aspect)

private struct FitXTopArmShape: Shape {
    func path(in rect: CGRect) -> Path {
        let pts: [(CGFloat, CGFloat)] = [
            (0.322, 0.155),
            (0.912, 0.036),
            (0.870, 0.180),
            (0.406, 0.278),
            (0.294, 0.672),
            (0.178, 0.697)
        ]
        return polygonPath(pts, in: rect)
    }
}

private struct FitXBottomHookShape: Shape {
    func path(in rect: CGRect) -> Path {
        let pts: [(CGFloat, CGFloat)] = [
            (0.629, 0.365),
            (0.872, 0.310),
            (0.742, 0.779),
            (0.064, 0.945),
            (0.106, 0.793),
            (0.632, 0.669),
            (0.699, 0.489),
            (0.588, 0.517)
        ]
        return polygonPath(pts, in: rect)
    }
}

private struct FitXCoreShape: Shape {
    func path(in rect: CGRect) -> Path {
        let pts: [(CGFloat, CGFloat)] = [
            (0.442, 0.410),
            (0.567, 0.383),
            (0.528, 0.531),
            (0.397, 0.562)
        ]
        return polygonPath(pts, in: rect)
    }
}

private func polygonPath(_ pts: [(CGFloat, CGFloat)], in rect: CGRect) -> Path {
    var p = Path()
    guard let first = pts.first else { return p }
    p.move(to: CGPoint(x: rect.minX + first.0 * rect.width, y: rect.minY + first.1 * rect.height))
    for pt in pts.dropFirst() {
        p.addLine(to: CGPoint(x: rect.minX + pt.0 * rect.width, y: rect.minY + pt.1 * rect.height))
    }
    p.closeSubpath()
    return p
}

private struct FreeTrialSheet: View {
    let selectedClub: FitXClub
    let onClaim: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("FITX Free Trial Pass")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Spacer()
                Text("24/7")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(FitXTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(FitXTheme.electricLime, in: Capsule())
            }
            Text("Coba langsung 90+ alat standar internasional, kelas Pilates Reformer, Les Mills, Muay Thai, sauna & ice bath di \(selectedClub.name).")
                .font(.subheadline)
                .foregroundStyle(FitXTheme.muted)

            VStack(alignment: .leading, spacing: 10) {
                Label("Akses penuh gym floor 24 jam", systemImage: "clock.badge.checkmark")
                Label("Gratis handuk, loker & hot shower", systemImage: "sparkles")
                Label("1x sesi kelas X Studio / Pilates Reformer", systemImage: "figure.highintensity.intervaltraining")
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(FitXTheme.ink)

            Spacer()

            Button(action: onClaim) {
                Text("Aktifkan Free Trial & Masuk")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(24)
    }
}
