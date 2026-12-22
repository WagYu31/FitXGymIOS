import SwiftUI
import CoreImage.CIFilterBuiltins

enum FitXTab: Int, CaseIterable {
    case home
    case summary
    case clubs

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .summary: return "figure.run"
        case .clubs: return "building.2.fill"
        }
    }

    var label: String {
        switch self {
        case .home: return "Home"
        case .summary: return "Summary"
        case .clubs: return "Clubs"
        }
    }
}

struct MainTabView: View {
    @ObservedObject var session: FitXSession
    @State private var selectedTab: FitXTab = .home
    @State private var showQRPass = false
    @State private var showProfile = false
    @State private var pendingOpenQR = false
    @Namespace private var tabNamespace

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    HomeView(
                        session: session,
                        onOpenQR: { showQRPass = true },
                        onOpenProfile: { showProfile = true }
                    )
                case .summary:
                    SummaryView(
                        session: session,
                        onOpenProfile: { showProfile = true }
                    )
                case .clubs:
                    ClubsView(
                        session: session,
                        onOpenQR: { showQRPass = true },
                        onOpenProfile: { showProfile = true }
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Floating Liquid Glass bottom pill + lime circular 24/7 Dynamic QR FAB
            HStack(spacing: 14) {
                HStack(spacing: 6) {
                    ForEach(FitXTab.allCases, id: \.self) { tab in
                        let isSelected = selectedTab == tab
                        Button {
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                                selectedTab = tab
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 19, weight: .semibold))
                                if isSelected {
                                    Text(tab.label)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                }
                            }
                            .foregroundStyle(isSelected ? FitXTheme.primary : FitXTheme.ink.opacity(0.7))
                            .padding(.horizontal, isSelected ? 18 : 16)
                            .frame(height: 46)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(FitXTheme.brandDark)
                                        .shadow(color: .black.opacity(0.16), radius: 8, y: 3)
                                        .matchedGeometryEffect(id: "ACTIVE_TAB_PILL", in: tabNamespace)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tab.label)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .fitXLiquidGlass(in: Capsule())

                Button {
                    showQRPass = true
                } label: {
                    Image(systemName: session.isFrozen ? "snowflake" : "qrcode.viewfinder")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(session.isFrozen ? .white : FitXTheme.ink)
                        .frame(width: 60, height: 60)
                        .background(session.isFrozen ? Color.cyan : FitXTheme.electricLime, in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.65), lineWidth: 1.5))
                        .shadow(color: (session.isFrozen ? Color.cyan : FitXTheme.electricLime).opacity(0.45), radius: 14, y: 6)
                }
                .accessibilityLabel("Open FITX 24/7 Dynamic QR Pass")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
        .sheet(isPresented: $showQRPass) {
            QRCheckInSheet(session: session)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showProfile, onDismiss: {
            if pendingOpenQR {
                pendingOpenQR = false
                showQRPass = true
            }
        }) {
            ProfileView(
                session: session,
                onOpenQR: {
                    pendingOpenQR = true
                    showProfile = false
                },
                onSignOut: {
                    showProfile = false
                    session.signOut()
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }
}

/// Unified 1-Key 60-Second Dynamic QR Pass:
/// 1) Unlocks 24/7 Turnstile Gate (Redis anti-replay)
/// 2) Automatically checks in CONFIRMED regular studio classes on tap
/// 3) Blocks entry if membership is FROZEN
struct QRCheckInSheet: View {
    @ObservedObject var session: FitXSession
    @State private var qrData: DynamicQRResponse?
    @State private var remainingSec: Int = 60
    @State private var pulse = false
    @State private var scanBanner: (text: String, isError: Bool)?

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var pendingAutoCheckInClasses: [FeaturedWorkout] {
        session.classes.filter { $0.booking?.status == "CONFIRMED" && $0.creditCost == 0 }
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                HStack(spacing: 7) {
                    Circle()
                        .fill(session.isFrozen ? Color.cyan : FitXTheme.badgeGreen)
                        .frame(width: 9, height: 9)
                        .scaleEffect(pulse ? 1.25 : 0.85)
                    Text(session.isFrozen ? "MEMBERSHIP FROZEN" : (session.isLiveAPI ? "DYNAMIC QR • REDIS TTL" : "24/7 GATE ACCESS"))
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.1)
                        .foregroundStyle(session.isFrozen ? .cyan : FitXTheme.primaryTextOnLight)
                }
                Spacer()
                Text(session.selectedClub.name)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(FitXTheme.ink)
            }

            if session.isFrozen {
                HStack(spacing: 10) {
                    Image(systemName: "snowflake")
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Akses Gate 24/7 Dijeda hingga \(session.frozenUntil)")
                            .font(.caption.weight(.bold))
                        Text("Tap Unfreeze di tab Clubs jika ingin kembali berlatih hari ini.")
                            .font(.caption2)
                    }
                    Spacer()
                }
                .foregroundStyle(.white)
                .padding(14)
                .background(Color.cyan.opacity(0.9), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            if let banner = scanBanner {
                HStack(spacing: 8) {
                    Image(systemName: banner.isError ? "shield.slash.fill" : "checkmark.seal.fill")
                    Text(banner.text)
                        .font(.caption.weight(.bold))
                        .multilineTextAlignment(.leading)
                }
                .foregroundStyle(banner.isError ? .white : FitXTheme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    banner.isError ? Color(red: 0.85, green: 0.18, blue: 0.14) : FitXTheme.primary,
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            }

            VStack(spacing: 12) {
                ZStack {
                    if let token = qrData?.qrToken, let qrImage = generateQRCode(from: token) {
                        Image(uiImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 196, height: 196)
                            .blur(radius: session.isFrozen ? 6 : 0)
                    } else {
                        ProgressView()
                            .frame(width: 196, height: 196)
                    }

                    if session.isFrozen {
                        VStack(spacing: 6) {
                            Image(systemName: "lock.fill")
                                .font(.title)
                            Text("FROZEN")
                                .font(.caption.weight(.black))
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(FitXTheme.brandDark.opacity(0.88), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(16)
                .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.08), radius: 14, y: 6)

                VStack(spacing: 6) {
                    ProgressView(value: Double(remainingSec), total: 60)
                        .tint(remainingSec < 12 ? .orange : FitXTheme.primaryDeep)
                        .frame(width: 220)

                    HStack(spacing: 8) {
                        Text("Dynamic token expires in \(remainingSec)s • Anti-screenshot")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(FitXTheme.muted)
                        Button {
                            Task { await refreshQR() }
                        } label: {
                            Image(systemName: "arrow.clockwise.circle.fill")
                                .foregroundStyle(FitXTheme.ink)
                        }
                    }
                }

                VStack(spacing: 3) {
                    Text(session.memberName)
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                    Text("\(session.membershipTier)  •  ID \(session.memberID)")
                        .font(.caption)
                        .foregroundStyle(FitXTheme.muted)
                }
            }

            // Shows which booked studio classes will auto-check-in on this single Gate QR tap!
            if !pendingAutoCheckInClasses.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Auto Check-In Kelas saat Tap Gate:", systemImage: "bolt.badge.checkmark.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                    ForEach(pendingAutoCheckInClasses) { cls in
                        Text("• \(cls.title) (\(cls.booking?.slotLabel ?? cls.scheduleLabel))")
                            .font(.caption)
                            .foregroundStyle(FitXTheme.ink)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            Spacer()

            Button {
                guard let token = qrData?.qrToken else { return }
                Task {
                    let result = await session.verifyGateQR(token)
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        switch result {
                        case .success(let rec):
                            let autoList = rec.autoCheckedInClasses ?? []
                            if !autoList.isEmpty {
                                scanBanner = ("Gate \(rec.clubName) Terbuka (\(rec.checkedInAt)) + Auto Check-In: \(autoList.joined(separator: ", "))!", false)
                            } else {
                                scanBanner = ("Gate \(rec.clubName) Terbuka (\(rec.checkedInAt)) • Tap lagi untuk tes anti-replay!", false)
                            }
                        case .failure(let err):
                            scanBanner = (err.localizedDescription, true)
                        }
                    }
                }
            } label: {
                Label("Simulasi Tap Turnstile 24/7 (+ Auto Check-In)", systemImage: "sensor.tag.radiowaves.forward.fill")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(24)
        .background(FitXTheme.surface)
        .task {
            await refreshQR()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .onReceive(ticker) { _ in
            guard qrData != nil else { return }
            if remainingSec > 1 {
                remainingSec -= 1
            } else {
                Task { await refreshQR() }
            }
        }
    }

    private func refreshQR() async {
        let fresh = await session.generateDynamicQR()
        qrData = fresh
        remainingSec = fresh.ttlSec
        scanBanner = nil
    }

    private func generateQRCode(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
