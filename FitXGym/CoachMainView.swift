import SwiftUI

enum CoachTab: Int, CaseIterable {
    case classes
    case ptClients
    case profile

    var icon: String {
        switch self {
        case .classes: return "calendar.badge.clock"
        case .ptClients: return "figure.strengthtraining.traditional"
        case .profile: return "person.crop.circle.fill"
        }
    }

    var label: String {
        switch self {
        case .classes: return "Classes"
        case .ptClients: return "PT Clients"
        case .profile: return "Coach"
        }
    }
}

/// Role-based Coach / Personal Trainer workspace inside the single FitXGym iOS app.
struct CoachMainView: View {
    @ObservedObject var session: FitXSession

    @State private var selectedTab: CoachTab = .classes
    @State private var showStaffQR = false
    @State private var toastBanner: String?
    @State private var inBodyTarget: CoachPTSessionItem?
    @State private var showSettingsSheet = false
    @Namespace private var coachTabNamespace

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .classes:
                    classesWorkspace
                case .ptClients:
                    ptClientsWorkspace
                case .profile:
                    coachProfileWorkspace
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Floating Liquid Glass Coach Tab Bar + Staff 24/7 Gate QR FAB
            HStack(spacing: 14) {
                HStack(spacing: 6) {
                    ForEach(CoachTab.allCases, id: \.self) { tab in
                        let isSelected = selectedTab == tab
                        Button {
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                                selectedTab = tab
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: tab.icon)
                                    .font(.system(size: 18, weight: .semibold))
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
                                        .matchedGeometryEffect(id: "ACTIVE_COACH_TAB", in: coachTabNamespace)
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
                    showStaffQR = true
                } label: {
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(width: 60, height: 60)
                        .background(FitXTheme.electricLime, in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.65), lineWidth: 1.5))
                        .shadow(color: FitXTheme.electricLime.opacity(0.45), radius: 14, y: 6)
                }
                .accessibilityLabel("Open FITX Coach Staff 24/7 QR Pass")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
        .overlay(alignment: .top) {
            if let toastBanner {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                    Text(toastBanner)
                        .font(.caption.weight(.bold))
                }
                .foregroundStyle(FitXTheme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(FitXTheme.primary, in: Capsule())
                .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                .padding(.top, 58)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .task {
            await session.refreshCoachDashboard()
        }
        .sheet(isPresented: $showStaffQR) {
            QRCheckInSheet(session: session)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $inBodyTarget) { client in
            CoachLogInBodySheet(session: session, memberID: client.memberID, memberName: client.memberName) {
                showToast("InBody \(client.memberName) tersimpan ke #SUMMARY!")
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSettingsSheet) {
            SummaryGoalsAndHealthSheet(session: session)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Tab 1: Classes & Roster Verification

    private var classesWorkspace: some View {
        let stats = session.coachDashboard.stats
        return ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                // Carbon-black #COACH header
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.isLiveAPI ? "COACH OPS • GO API LIVE" : "FITX COACH WORKSPACE")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .tracking(1.4)
                                .foregroundStyle(FitXTheme.primary)
                            HStack(spacing: 0) {
                                Text("#").foregroundStyle(FitXTheme.primary)
                                Text("COACH").foregroundStyle(.white)
                            }
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            Text("\(session.memberName) • \(session.homeClubName)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.74))
                        }
                        Spacer()
                        Button {
                            Task {
                                await session.refreshCoachDashboard()
                                showToast("Jadwal & roster diperbarui")
                            }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(FitXTheme.primary)
                                .frame(width: 40, height: 40)
                                .background(.white.opacity(0.1), in: Circle())
                        }
                        .accessibilityLabel("Refresh Coach Schedule")
                    }

                    HStack(spacing: 10) {
                        coachKPITile(title: "Classes", value: "\(stats.classesToday)")
                        coachKPITile(title: "Checked-In", value: "\(stats.checkedInMembers)")
                        coachKPITile(title: "PT Today", value: "\(stats.scheduledPT)")
                        coachKPITile(title: "Rating", value: String(format: "%.1f★", stats.avgRating), limeAccent: true)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 64)
                .padding(.bottom, 22)
                .background(
                    LinearGradient(
                        colors: [FitXTheme.brandDark, FitXTheme.brandDarkElevated],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

                VStack(spacing: 14) {
                    ForEach(session.coachDashboard.classes) { cls in
                        coachClassCard(cls)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 120)
            }
        }
        .background(FitXTheme.surface)
        .ignoresSafeArea(edges: .top)
        .refreshable {
            await session.refreshCoachDashboard()
        }
    }

    private func coachKPITile(title: String, value: String, limeAccent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))
            Text(value)
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundStyle(limeAccent ? FitXTheme.primary : .white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func coachClassCard(_ cls: CoachClassItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(cls.title)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                    Text("\(cls.scheduleLabel) • \(cls.studio)")
                        .font(.caption)
                        .foregroundStyle(FitXTheme.muted)
                    Text("Instructor: \(cls.instructor)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                }
                Spacer()
                Text("\(cls.bookedCount)/\(cls.capacity)")
                    .font(.caption.weight(.heavy).monospacedDigit())
                    .foregroundStyle(FitXTheme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(FitXTheme.primary.opacity(0.28), in: Capsule())
            }

            Divider()

            if cls.roster.isEmpty {
                Text("Belum ada member yang booking kelas ini.")
                    .font(.caption)
                    .foregroundStyle(FitXTheme.muted)
            } else {
                VStack(spacing: 9) {
                    ForEach(cls.roster) { entry in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(entry.memberName)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(FitXTheme.ink)
                                    if let spot = entry.spotNumber, spot > 0 {
                                        Text("#\(spot)")
                                            .font(.caption2.weight(.heavy))
                                            .foregroundStyle(FitXTheme.ink)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(FitXTheme.primary, in: Capsule())
                                    }
                                }
                                Text("\(entry.bookingCode) • \(entry.status)\(entry.checkedInAt.map { " (\($0))" } ?? "")")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(FitXTheme.muted)
                            }
                            Spacer()

                            if entry.status == "CONFIRMED" {
                                Button {
                                    Task {
                                        if let err = await session.coachCheckIn(classID: cls.id, memberID: entry.userID) {
                                            showToast(err)
                                        } else {
                                            showToast("\(entry.memberName) checked-in!")
                                        }
                                    }
                                } label: {
                                    Text("Check-In")
                                        .font(.caption.weight(.heavy))
                                        .foregroundStyle(FitXTheme.ink)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(FitXTheme.primary, in: Capsule())
                                }
                            } else if entry.status == "WAITLISTED" {
                                Button {
                                    Task {
                                        if let err = await session.coachPromote(classID: cls.id, memberID: entry.userID) {
                                            showToast(err)
                                        } else {
                                            showToast("\(entry.memberName) dipromosikan!")
                                        }
                                    }
                                } label: {
                                    Text("Promote")
                                        .font(.caption.weight(.heavy))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(Color.orange, in: Capsule())
                                }
                            } else {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                            }
                        }
                        .padding(10)
                        .background(FitXTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
        }
        .padding(16)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }

    // MARK: - Tab 2: PT 1-on-1 Clients & InBody Logging

    private var ptClientsWorkspace: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("PERSONAL TRAINING 1-ON-1")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(FitXTheme.primaryTextOnLight)
                        Text("PT Clients")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(FitXTheme.ink)
                    }
                    Spacer()
                    Text("\(session.coachDashboard.stats.scheduledPT) terjadwal")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(FitXTheme.primary, in: Capsule())
                }
                .padding(.top, 14)

                if session.coachDashboard.ptSessions.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.largeTitle)
                            .foregroundStyle(FitXTheme.muted)
                        Text("Belum ada sesi PT terjadwal.")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(FitXTheme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(32)
                    .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                } else {
                    ForEach(session.coachDashboard.ptSessions) { item in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.memberName)
                                        .font(.system(size: 17, weight: .bold, design: .rounded))
                                        .foregroundStyle(FitXTheme.ink)
                                    Text("\(item.slotLabel) • \(item.clubName)")
                                        .font(.caption)
                                        .foregroundStyle(FitXTheme.muted)
                                }
                                Spacer()
                                Text(item.status)
                                    .font(.caption2.weight(.heavy))
                                    .foregroundStyle(item.status == "COMPLETED" ? FitXTheme.primaryTextOnLight : FitXTheme.ink)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(
                                        item.status == "COMPLETED" ? FitXTheme.primary.opacity(0.25) : FitXTheme.primary,
                                        in: Capsule()
                                    )
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Label("Focus: \(item.focusGoal)", systemImage: "target")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(FitXTheme.ink)
                                Label("\(item.memberPhone) • \(item.sessionCode)", systemImage: "phone.fill")
                                    .font(.caption2)
                                    .foregroundStyle(FitXTheme.muted)
                            }

                            HStack(spacing: 10) {
                                if item.status == "SCHEDULED" {
                                    Button {
                                        Task {
                                            if let err = await session.coachCompletePT(sessionID: item.id) {
                                                showToast(err)
                                            } else {
                                                showToast("Sesi PT \(item.memberName) selesai (+450 kcal)")
                                            }
                                        }
                                    } label: {
                                        Label("Complete Sign-Off", systemImage: "checkmark.seal.fill")
                                            .font(.caption.weight(.heavy))
                                            .foregroundStyle(FitXTheme.ink)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                }

                                Button {
                                    inBodyTarget = item
                                } label: {
                                    Label("Log InBody", systemImage: "scalemass.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                        .padding(16)
                        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .background(FitXTheme.surface)
        .refreshable {
            await session.refreshCoachDashboard()
        }
    }

    // MARK: - Tab 3: Coach Profile & Sign Out

    private var coachProfileWorkspace: some View {
        let stats = session.coachDashboard.stats
        return ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        MemberAvatarImage(image: session.avatarImage, size: 64)
                            .overlay(Circle().stroke(FitXTheme.primary, lineWidth: 2.5))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.memberName)
                                .font(.system(size: 21, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text(session.memberEmail)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                            HStack(spacing: 6) {
                                Text("COACH MODE")
                                    .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                                    .foregroundStyle(FitXTheme.ink)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(FitXTheme.primary, in: Capsule())
                                Text(session.memberID)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.white.opacity(0.65))
                            }
                        }
                        Spacer()
                    }

                    HStack(spacing: 10) {
                        coachKPITile(title: "Home Club", value: session.homeClubName.replacingOccurrences(of: "FITX ", with: ""))
                        coachKPITile(title: "Completed", value: "\(stats.completedSessions)")
                        coachKPITile(title: "Rating", value: String(format: "%.1f★", stats.avgRating), limeAccent: true)
                    }
                }
                .padding(18)
                .background(
                    LinearGradient(colors: [FitXTheme.brandDark, Color(red: 0.12, green: 0.15, blue: 0.10)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
                .padding(.top, 14)

                VStack(spacing: 10) {
                    Button {
                        showStaffQR = true
                    } label: {
                        HStack {
                            Label("Staff Gate QR 24/7", systemImage: "qrcode.viewfinder")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(FitXTheme.ink)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(FitXTheme.muted)
                        }
                        .padding(16)
                        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        showSettingsSheet = true
                    } label: {
                        HStack {
                            Label("Backend Go API URL & Settings", systemImage: "server.rack")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(FitXTheme.ink)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(FitXTheme.muted)
                        }
                        .padding(16)
                        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        session.signOut()
                    } label: {
                        Label("Sign Out (Ganti Akun Member / Coach)", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 120)
        }
        .background(FitXTheme.surface)
    }

    private func showToast(_ text: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            toastBanner = text
        }
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            withAnimation { toastBanner = nil }
        }
    }
}

private struct CoachLogInBodySheet: View {
    @ObservedObject var session: FitXSession
    let memberID: String
    let memberName: String
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var weightKG: Double = 64.0
    @State private var muscleKG: Double = 30.2
    @State private var bodyFatPct: Double = 18.5
    @State private var errorMsg: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Member: \(memberName)") {
                    Stepper("Berat: \(String(format: "%.1f kg", weightKG))", value: $weightKG, in: 35...180, step: 0.2)
                    Stepper("Otot: \(String(format: "%.1f kg", muscleKG))", value: $muscleKG, in: 15...80, step: 0.2)
                    Stepper("Body Fat: \(String(format: "%.1f%%", bodyFatPct))", value: $bodyFatPct, in: 5...55, step: 0.2)
                }
                if let errorMsg {
                    Text(errorMsg).font(.caption).foregroundStyle(.red)
                }
            }
            .navigationTitle("Input InBody Member")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Simpan") {
                        Task {
                            if let err = await session.coachLogInBody(memberID: memberID, weightKG: weightKG, muscleKG: muscleKG, bodyFatPct: bodyFatPct) {
                                errorMsg = err
                            } else {
                                onSaved()
                                dismiss()
                            }
                        }
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
