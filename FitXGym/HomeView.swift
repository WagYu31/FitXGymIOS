import SwiftUI

struct HomeView: View {
    @ObservedObject var session: FitXSession
    let onOpenQR: () -> Void
    let onOpenProfile: () -> Void

    @State private var selectedCategoryID = "all"
    @State private var selectedWorkoutID: String?
    @State private var activeGymFloorWorkout: ActiveWorkout?
    @State private var showAllClasses = false
    @State private var showMySchedule = false
    @State private var showPTSheet = false
    @State private var showClubPicker = false
    @State private var showNotifications = false

    private var filteredFeatured: [FeaturedWorkout] {
        if selectedCategoryID == "all" {
            return session.classes
        }
        let matches = session.classes.filter { $0.category == selectedCategoryID }
        return matches.isEmpty ? session.classes : matches
    }

    private var activeDetailWorkout: FeaturedWorkout? {
        guard let id = selectedWorkoutID else { return nil }
        return session.classes.first(where: { $0.id == id })
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                heroBanner

                if session.isFrozen {
                    HStack(spacing: 10) {
                        Image(systemName: "snowflake")
                            .font(.headline)
                        Text("Membership FROZEN s/d \(session.frozenUntil) • Unfreeze di tab Clubs untuk booking & gate QR.")
                            .font(.caption.weight(.bold))
                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(14)
                    .background(Color.cyan, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal, 20)
                }

                // Quick Business Hubs: My Schedule & Personal Trainer (PT) 1-on-1
                HStack(spacing: 12) {
                    Button {
                        showMySchedule = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "calendar.badge.checkmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(FitXTheme.ink)
                                .frame(width: 34, height: 34)
                                .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("My Schedule")
                                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(FitXTheme.ink)
                                Text("\(session.activeBookingsCount) aktif")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(FitXTheme.muted)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)

                    Button {
                        showPTSheet = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "figure.strengthtraining.traditional")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(FitXTheme.primary)
                                .frame(width: 34, height: 34)
                                .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Book PT 1-on-1")
                                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(FitXTheme.ink)
                                Text("\(session.ptSessionsBalance) sesi tersisa")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)

                // Workout Category (All FITX disciplines from JD)
                VStack(alignment: .leading, spacing: 14) {
                    sectionHeader(title: "Workout Category", actionTitle: "Reset") {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            selectedCategoryID = "all"
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(FitXData.categories) { category in
                                let isSelected = selectedCategoryID == category.id
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                                        selectedCategoryID = category.id
                                    }
                                } label: {
                                    VStack(spacing: 7) {
                                        ZStack {
                                            FitXTheme.brandDark
                                            Image(category.imageName)
                                                .resizable()
                                                .scaledToFit()
                                        }
                                        .aspectRatio(1, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(
                                                    isSelected ? FitXTheme.primary : .black.opacity(0.08),
                                                    lineWidth: isSelected ? 2.5 : 1
                                                )
                                        }
                                        .shadow(color: isSelected ? FitXTheme.primary.opacity(0.28) : .black.opacity(0.06), radius: 6, y: 3)

                                        Text(category.name)
                                            .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                                            .foregroundStyle(isSelected ? FitXTheme.primaryTextOnLight : FitXTheme.ink)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.85)
                                    }
                                    // Gap == horizontal contentMargin (16pt) so item #6 starts at exact screen width W (zero peeking)
                                    .containerRelativeFrame(.horizontal, count: 5, spacing: 16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .scrollTargetBehavior(.viewAligned)
                }

                // Featured Classes with real-time slot capacity
                VStack(alignment: .leading, spacing: 14) {
                    sectionHeader(title: "FITX Classes", actionTitle: "View All") {
                        showAllClasses = true
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(filteredFeatured) { workout in
                                FeaturedWorkoutCard(workout: workout)
                                    .onTapGesture {
                                        selectedWorkoutID = workout.id
                                    }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }

                // Active Workouts (Self-Guided Gym Floor Sessions)
                VStack(alignment: .leading, spacing: 14) {
                    sectionHeader(title: "Gym Floor Workouts", actionTitle: "Start Timer") {
                        activeGymFloorWorkout = session.activeWorkouts.first
                    }

                    VStack(spacing: 12) {
                        ForEach(session.activeWorkouts) { item in
                            ActiveWorkoutRow(item: item)
                                .onTapGesture {
                                    activeGymFloorWorkout = item
                                }
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.bottom, 120)
        }
        .background(FitXTheme.surface)
        .ignoresSafeArea(edges: .top)
        .sheet(isPresented: Binding(
            get: { activeDetailWorkout != nil },
            set: { if !$0 { selectedWorkoutID = nil } }
        )) {
            if let workout = activeDetailWorkout {
                WorkoutDetailSheet(workout: workout, session: session)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
        .fullScreenCover(item: $activeGymFloorWorkout) { item in
            GuidedWorkoutSessionView(activeWorkout: item, session: session)
        }
        .sheet(isPresented: $showAllClasses) {
            AllClassesScheduleSheet(session: session) { id in
                selectedWorkoutID = id
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showMySchedule) {
            MyScheduleSheet(
                session: session,
                onSelectClass: { id in selectedWorkoutID = id },
                onOpenPT: { showPTSheet = true }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPTSheet) {
            PersonalTrainerSheet(session: session)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showClubPicker) {
            ClubPickerSheet(clubs: session.clubs, selectedClub: $session.selectedClub)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationsSheet(session: session)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var heroBanner: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .frame(height: 274)
                .overlay {
                    FitXArtwork(name: "hero_home")
                }
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [.black.opacity(0.45), .black.opacity(0.10), .black.opacity(0.80)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Button {
                        showClubPicker = true
                    } label: {
                        HStack(spacing: 7) {
                            Image("fitx_mark")
                                .resizable()
                                .scaledToFit()
                                .frame(height: 15)
                            Text(session.selectedClub.name)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            if session.isLiveAPI {
                                Circle()
                                    .fill(FitXTheme.primary)
                                    .frame(width: 6, height: 6)
                            }
                            Image(systemName: "chevron.down")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.52), in: Capsule())
                        .overlay(Capsule().stroke(FitXTheme.primary.opacity(0.45), lineWidth: 1))
                    }

                    Spacer()

                    // Push Notifications inbox button
                    Button {
                        showNotifications = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.black.opacity(0.48), in: Circle())
                                .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))

                            if session.unreadNotificationsCount > 0 {
                                Text("\(session.unreadNotificationsCount)")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(FitXTheme.ink)
                                    .frame(width: 16, height: 16)
                                    .background(FitXTheme.primary, in: Circle())
                                    .offset(x: 3, y: -3)
                            }
                        }
                    }

                    Button(action: onOpenQR) {
                        HStack(spacing: 5) {
                            Image(systemName: "qrcode")
                                .font(.system(size: 12, weight: .bold))
                            Text("24/7")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                        }
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(FitXTheme.electricLime, in: Capsule())
                    }

                    ProfileAvatarButton(avatarImage: session.avatarImage, size: 36, showBadge: false, action: onOpenProfile)
                }
                .padding(.top, 64)

                Spacer()

                VStack(alignment: .leading, spacing: 5) {
                    Text(session.isLiveAPI ? "X-SQUAD  •  GO API LIVE" : "X-SQUAD  •  #XTENDYOURLIMIT")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(FitXTheme.electricLime)
                    Text("Push Beyond 24/7")
                        .font(.system(size: 27, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Pilates Reformer • Les Mills • Muay Thai • Yoga & TRX")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.84))
                }
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 20)
        }
        .frame(height: 274)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 28, bottomTrailingRadius: 28))
    }

    private func sectionHeader(title: String, actionTitle: String, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(FitXTheme.ink)
            Spacer()
            Button(actionTitle, action: action)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(FitXTheme.primaryTextOnLight)
        }
        .padding(.horizontal, 20)
    }
}

private struct FeaturedWorkoutCard: View {
    let workout: FeaturedWorkout

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            FitXArtwork(name: workout.imageName)
                .frame(width: 190, height: 234)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [.black.opacity(0.18), .black.opacity(0.10), .black.opacity(0.88)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(workout.isFull ? "WAITLIST" : (workout.creditCost > 0 ? "\(workout.creditCost) CREDIT" : workout.level))
                        .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                        .foregroundStyle(workout.creditCost > 0 && !workout.isFull ? FitXTheme.ink : .white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            workout.isFull ? Color.orange : (workout.creditCost > 0 ? FitXTheme.primary : workout.levelColor),
                            in: Capsule()
                        )

                    Spacer()

                    if let status = workout.booking?.status {
                        Image(systemName: status == "WAITLISTED" ? "hourglass.circle.fill" : (status == "CHECKED_IN" ? "checkmark.seal.fill" : "checkmark.circle.fill"))
                            .font(.system(size: 18))
                            .foregroundStyle(status == "WAITLISTED" ? .orange : FitXTheme.electricLime)
                            .shadow(radius: 4)
                    }
                }

                Spacer()

                VStack(alignment: .leading, spacing: 7) {
                    Text(workout.isFull ? "Full (20/20) • \(workout.scheduleLabel)" : "\(workout.spotsLeft) spots left • \(workout.scheduleLabel)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(workout.isFull ? .orange : FitXTheme.primary)
                        .lineLimit(1)

                    Text(workout.title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)

                    HStack(spacing: 12) {
                        statItem(value: "\(workout.minutes)", label: "Min", icon: "clock.fill")
                        statItem(value: "\(workout.kcal)", label: "Kcal", icon: "flame.fill")
                        statItem(value: workout.score, label: "Score", icon: "star.fill")
                    }
                }
            }
            .padding(14)
        }
        .frame(width: 190, height: 234)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
    }

    private func statItem(value: String, label: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 8.5))
                    .foregroundStyle(FitXTheme.primary)
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
    }
}

private struct ActiveWorkoutRow: View {
    let item: ActiveWorkout

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                FitXTheme.brandDark
                Image(item.imageName)
                    .resizable()
                    .scaledToFit()
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.tag)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(FitXTheme.muted)

                Text(item.title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)

                HStack(spacing: 12) {
                    Label("\(item.minutes) Min", systemImage: "clock")
                    Label("\(item.sets) Set", systemImage: "dumbbell.fill")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(FitXTheme.muted)
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(FitXTheme.primaryDeep.opacity(0.18), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: item.progress)
                    .stroke(FitXTheme.primaryDeep, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(item.progress * 100))%")
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
            }
            .frame(width: 50, height: 50)
        }
        .padding(12)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }
}

private struct NotificationsSheet: View {
    @ObservedObject var session: FitXSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(session.notifications) { item in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: iconFor(item.category))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(width: 36, height: 36)
                        .background(FitXTheme.primary.opacity(item.unread ? 1 : 0.25), in: Circle())

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(FitXTheme.ink)
                            Spacer()
                            Text(item.timestamp)
                                .font(.caption2)
                                .foregroundStyle(FitXTheme.muted)
                        }
                        Text(item.body)
                            .font(.caption)
                            .foregroundStyle(FitXTheme.muted)
                    }
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("FITX Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        session.markAllNotificationsRead()
                        dismiss()
                    }
                }
            }
        }
    }

    private func iconFor(_ category: String) -> String {
        switch category {
        case "payment": return "creditcard.fill"
        case "access": return "qrcode"
        case "promo": return "sparkles"
        default: return "figure.run"
        }
    }
}

private struct ClubPickerSheet: View {
    let clubs: [FitXClub]
    @Binding var selectedClub: FitXClub
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(clubs) { club in
                Button {
                    selectedClub = club
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(club.name)
                                .font(.headline)
                                .foregroundStyle(FitXTheme.ink)
                            Text(club.address)
                                .font(.caption)
                                .foregroundStyle(FitXTheme.muted)
                        }
                        Spacer()
                        if club.id == selectedClub.id {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(FitXTheme.primaryDeep)
                        }
                    }
                }
            }
            .navigationTitle("Select FITX Club (\(clubs.count))")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
