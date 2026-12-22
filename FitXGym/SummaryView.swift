import SwiftUI

struct SummaryView: View {
    @ObservedObject var session: FitXSession
    let onOpenProfile: () -> Void

    @State private var animateRings = false
    @State private var selectedDayID = "sat"
    @State private var showInBodySheet = false
    @State private var showGoalsSheet = false

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMM"
        return formatter.string(from: Date()).uppercased()
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                // Signature FITX carbon-black + electric-lime #SUMMARY header
                ZStack(alignment: .bottom) {
                    LinearGradient(
                        colors: [FitXTheme.brandDark, FitXTheme.brandDarkElevated],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea(edges: .top)

                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(formattedDate)
                                .font(.system(size: 12, weight: .heavy, design: .rounded))
                                .tracking(1.3)
                                .foregroundStyle(FitXTheme.primary)
                            HStack(spacing: 0) {
                                Text("#")
                                    .foregroundStyle(FitXTheme.primary)
                                Text("SUMMARY")
                                    .foregroundStyle(.white)
                            }
                            .font(.system(size: 34, weight: .black, design: .rounded))
                        }

                        Spacer()

                        // Tapping avatar opens Member Profile & Account Hub
                        ProfileAvatarButton(avatarImage: session.avatarImage, size: 46, showBadge: true, action: onOpenProfile)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 64)
                    .padding(.bottom, 22)
                }

                VStack(spacing: 16) {
                    // FITX-Owned Attendance & Streak Cards (auto-incremented by 24/7 Gate QR)
                    visitsAndStreakRow

                    // Apple HealthKit-Synced Activity Rings
                    activityRingsCard

                    // FITX InBody Body Composition Card (Weight, Skeletal Muscle, Body Fat %)
                    inBodyCard

                    // Apple HealthKit Step Count & Distance
                    stepMetricsRow

                    // 7-Day Workout Record (fixed single-line tooltip)
                    workoutRecordCard

                    // Live FITX Activity History (Gate Check-Ins, Completed Classes, PT, InBody)
                    recentActivityCard

                    xtendPromoBanner
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 120)
            }
        }
        .background(FitXTheme.surface)
        .ignoresSafeArea(edges: .top)
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.8)) {
                animateRings = true
            }
        }
        .task {
            await session.syncWearablesNow()
        }
        .sheet(isPresented: $showInBodySheet) {
            InBodyLogSheet(session: session)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showGoalsSheet) {
            SummaryGoalsAndHealthSheet(session: session)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var visitsAndStreakRow: some View {
        let s = session.summary
        let visitProgress = min(1.0, Double(s.weeklyVisits) / Double(max(1, s.weeklyVisitGoal)))
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Gym Visits", systemImage: "figure.walk.motion")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.muted)
                    Spacer()
                    Text("\(s.weeklyVisits)/\(s.weeklyVisitGoal) wk")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(s.monthlyVisits)")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                    Text("this month")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(FitXTheme.muted)
                }
                ProgressView(value: visitProgress)
                    .tint(FitXTheme.primaryDeep)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.04), radius: 10, y: 4)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Streak", systemImage: "flame.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.primary)
                    Spacer()
                    Text("24/7 QR")
                        .font(.system(size: 9.5, weight: .heavy))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(FitXTheme.primary, in: Capsule())
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(s.streakDays)")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("days")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.primary)
                }
                Text("Naik otomatis tiap tap Gate")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.68))
                    .lineLimit(1)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.10), radius: 10, y: 4)
        }
    }

    private var activityRingsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Activity Rings")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                Spacer()
                if let bpm = session.heartRateBPM {
                    HStack(spacing: 3) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(FitXTheme.ringMove)
                        Text("\(bpm) BPM")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(FitXTheme.ink)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(FitXTheme.ringMove.opacity(0.12), in: Capsule())
                }
                Button {
                    showGoalsSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: session.healthKitConnected ? "applewatch.radiowaves.left.and.right" : "heart.slash")
                            .font(.system(size: 10))
                            .foregroundStyle(session.healthKitConnected ? FitXTheme.primaryTextOnLight : FitXTheme.muted)
                        Text(session.wearableSourceLabel)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(FitXTheme.muted)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(FitXTheme.surface, in: Capsule())
                }
            }

            HStack(spacing: 24) {
                let s = session.summary
                ZStack {
                    ringTrack(diameter: 122, color: FitXTheme.ringMove, progress: animateRings ? min(1.0, CGFloat(s.moveKcal) / CGFloat(max(1, s.moveGoal))) : 0.02)
                    ringTrack(diameter: 90, color: FitXTheme.ringExercise, progress: animateRings ? min(1.0, CGFloat(s.exerciseMin) / CGFloat(max(1, s.exerciseGoal))) : 0.02)
                    ringTrack(diameter: 58, color: FitXTheme.ringStand, progress: animateRings ? min(1.0, CGFloat(s.standHrs) / CGFloat(max(1, s.standGoal))) : 0.02)
                }
                .frame(width: 132, height: 132)

                VStack(alignment: .leading, spacing: 12) {
                    ringMetric(title: "Move", value: "\(s.moveKcal)", goal: "/\(s.moveGoal)", unit: "KCAL", color: FitXTheme.ringMove)
                    ringMetric(title: "Exercise", value: "\(s.exerciseMin)", goal: "/\(s.exerciseGoal)", unit: "MIN", color: Color(red: 0.48, green: 0.78, blue: 0.06))
                    ringMetric(title: "Stand", value: "\(s.standHrs)", goal: "/\(s.standGoal)", unit: "HRS", color: FitXTheme.ringStand)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(18)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.045), radius: 12, y: 5)
    }

    private var inBodyCard: some View {
        let bm = session.summary.bodyMetrics
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("InBody Body Composition")
                        .font(.system(size: 16.5, weight: .bold, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                    Text(bm.measuredAt)
                        .font(.caption2)
                        .foregroundStyle(FitXTheme.muted)
                }
                Spacer()
                Button {
                    showInBodySheet = true
                } label: {
                    Label("Log Scan", systemImage: "plus")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(FitXTheme.primary, in: Capsule())
                }
            }

            HStack(spacing: 10) {
                bodyMetricTile(
                    label: "Weight",
                    value: String(format: "%.1f", bm.weightKG),
                    unit: "kg",
                    delta: String(format: "%+.1f kg", bm.weightDeltaKG),
                    goodDelta: bm.weightDeltaKG <= 0
                )
                bodyMetricTile(
                    label: "Muscle Mass",
                    value: String(format: "%.1f", bm.muscleKG),
                    unit: "kg",
                    delta: "Lean",
                    goodDelta: true
                )
                bodyMetricTile(
                    label: "Body Fat",
                    value: String(format: "%.1f", bm.bodyFatPct),
                    unit: "%",
                    delta: String(format: "%+.1f%%", bm.fatDeltaPct),
                    goodDelta: bm.fatDeltaPct <= 0
                )
            }
        }
        .padding(18)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.045), radius: 12, y: 5)
    }

    private func bodyMetricTile(label: String, value: String, unit: String, delta: String, goodDelta: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(FitXTheme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                Text(unit)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(FitXTheme.muted)
            }
            Text(delta)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(goodDelta ? FitXTheme.primaryTextOnLight : .orange)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FitXTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func ringTrack(diameter: CGFloat, color: Color, progress: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.16), lineWidth: 13)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 13, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: diameter, height: diameter)
    }

    private func ringMetric(title: String, value: String, goal: String, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(FitXTheme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(color)
                Text(goal)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(color.opacity(0.75))
                Text(unit)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(color.opacity(0.85))
            }
        }
    }

    private var stepMetricsRow: some View {
        let s = session.summary
        return HStack(spacing: 14) {
            MiniBarMetricCard(
                title: "Step Count",
                value: NumberFormatter.localizedString(from: NSNumber(value: s.steps), number: .decimal),
                unit: "",
                accent: FitXTheme.primaryDeep,
                bars: FitXData.stepCountBars
            )
            MiniBarMetricCard(
                title: "Step Distance",
                value: String(format: "%.2f", s.distanceKM),
                unit: "KM",
                accent: FitXTheme.ringStand,
                bars: FitXData.stepDistanceBars
            )
        }
    }

    private var workoutRecordCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Workout Record")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                Spacer()
                Text("Last 7 days")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(FitXTheme.muted)
            }

            HStack(alignment: .bottom, spacing: 0) {
                ForEach(session.summary.weeklyRecords) { record in
                    let isSelected = record.id == selectedDayID
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                            selectedDayID = record.id
                        }
                    } label: {
                        VStack(spacing: 8) {
                            // Single-line crisp kcal pill (fixedSize prevents wrapping to 2 lines)
                            Text("\(record.kcal) kcal")
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundStyle(FitXTheme.primary)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(FitXTheme.ink, in: Capsule())
                                .opacity(isSelected ? 1 : 0)
                                .scaleEffect(isSelected ? 1 : 0.75)

                            ZStack(alignment: .top) {
                                Capsule()
                                    .fill(
                                        isSelected
                                            ? LinearGradient(colors: [FitXTheme.primaryDeep, FitXTheme.primary.opacity(0.24)], startPoint: .top, endPoint: .bottom)
                                            : LinearGradient(colors: [FitXTheme.primaryDeep.opacity(0.20), FitXTheme.primaryDeep.opacity(0.06)], startPoint: .top, endPoint: .bottom)
                                    )
                                    .frame(width: 22, height: max(36, 98 * record.normalizedHeight))

                                Circle()
                                    .fill(isSelected ? FitXTheme.ink : FitXTheme.primaryDeep.opacity(0.55))
                                    .frame(width: 8, height: 8)
                                    .padding(.top, 5)
                            }
                            .frame(height: 102, alignment: .bottom)

                            Text(record.day)
                                .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? FitXTheme.ink : FitXTheme.muted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.045), radius: 12, y: 5)
    }

    private var recentActivityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("FITX Activity Log")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                Spacer()
                Text("Live Backend")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(FitXTheme.primaryTextOnLight)
            }

            VStack(spacing: 10) {
                ForEach(session.summary.recentActivities.prefix(5)) { item in
                    HStack(spacing: 12) {
                        Image(systemName: activityIcon(item.kind))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(FitXTheme.ink)
                            .frame(width: 34, height: 34)
                            .background(FitXTheme.primary.opacity(0.9), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(FitXTheme.ink)
                                .lineLimit(1)
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(FitXTheme.muted)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(item.timestamp)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(FitXTheme.muted)
                    }
                    .padding(10)
                    .background(FitXTheme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
        .padding(18)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.045), radius: 12, y: 5)
    }

    private func activityIcon(_ kind: String) -> String {
        switch kind {
        case "gate": return "qrcode"
        case "pt": return "figure.strengthtraining.traditional"
        case "inbody": return "scalemass.fill"
        case "floor": return "dumbbell.fill"
        default: return "figure.run"
        }
    }

    private var xtendPromoBanner: some View {
        ZStack(alignment: .leading) {
            Color.clear
                .frame(height: 116)
                .overlay {
                    FitXArtwork(name: "hero_login")
                }
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [.black.opacity(0.82), .black.opacity(0.45), FitXTheme.primary.opacity(0.35)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }

            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("#XTENDYOURLIMIT")
                        .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                        .tracking(1.6)
                        .foregroundStyle(FitXTheme.electricLime)
                    Text("TRAIN LIKE X-SQUAD")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .italic()
                        .foregroundStyle(.white)
                    Text("24/7 All-Club Access • Sauna & Ice Bath")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.82))
                }
                Spacer()
                Image("fitx_mark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54)
                    .opacity(0.92)
            }
            .padding(.horizontal, 20)
        }
        .frame(height: 116)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
    }
}

private struct InBodyLogSheet: View {
    @ObservedObject var session: FitXSession
    @Environment(\.dismiss) private var dismiss

    @State private var weightKG: Double = 70.8
    @State private var muscleKG: Double = 34.6
    @State private var bodyFatPct: Double = 16.2
    @State private var errorMsg: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 14) {
                    stepperRow(title: "Berat Badan", value: String(format: "%.1f kg", weightKG), onMinus: { weightKG = max(35, weightKG - 0.2) }, onPlus: { weightKG += 0.2 })
                    Divider()
                    stepperRow(title: "Skeletal Muscle Mass", value: String(format: "%.1f kg", muscleKG), onMinus: { muscleKG = max(15, muscleKG - 0.2) }, onPlus: { muscleKG += 0.2 })
                    Divider()
                    stepperRow(title: "Body Fat Percentage", value: String(format: "%.1f%%", bodyFatPct), onMinus: { bodyFatPct = max(5, bodyFatPct - 0.2) }, onPlus: { bodyFatPct = min(50, bodyFatPct + 0.2) })
                }
                .padding(18)
                .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                if let errorMsg {
                    Text(errorMsg).font(.caption).foregroundStyle(.red)
                }

                Spacer()

                Button {
                    Task {
                        let err = await session.logInBody(weightKG: weightKG, muscleKG: muscleKG, bodyFatPct: bodyFatPct)
                        if let err { errorMsg = err } else { dismiss() }
                    }
                } label: {
                    Label("Simpan Hasil InBody Scan", systemImage: "scalemass.fill")
                        .font(.system(size: 15.5, weight: .heavy, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }
            }
            .padding(22)
            .background(FitXTheme.surface)
            .navigationTitle("Log InBody FITX")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                weightKG = session.summary.bodyMetrics.weightKG
                muscleKG = session.summary.bodyMetrics.muscleKG
                bodyFatPct = session.summary.bodyMetrics.bodyFatPct
            }
        }
    }

    private func stepperRow(title: String, value: String, onMinus: @escaping () -> Void, onPlus: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(FitXTheme.ink)
            Spacer()
            HStack(spacing: 12) {
                Button(action: onMinus) {
                    Image(systemName: "minus.circle.fill").font(.title3).foregroundStyle(FitXTheme.muted)
                }
                Text(value)
                    .font(.subheadline.weight(.heavy).monospacedDigit())
                    .frame(width: 74)
                Button(action: onPlus) {
                    Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(FitXTheme.primaryDeep)
                }
            }
        }
    }
}

struct SummaryGoalsAndHealthSheet: View {
    @ObservedObject var session: FitXSession
    @Environment(\.dismiss) private var dismiss

    @State private var moveGoal = 320
    @State private var exerciseGoal = 30
    @State private var weeklyVisitGoal = 4
    @State private var apiURL = FitXAPIClient.shared.baseURLString
    @State private var isSyncing = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Apple Watch, Garmin & iPhone Sensor") {
                    Toggle(isOn: $session.healthKitConnected) {
                        Label("Sync Wearables & Sensor", systemImage: "applewatch.radiowaves.left.and.right")
                    }
                    .tint(FitXTheme.primaryDeep)
                    .onChange(of: session.healthKitConnected) { _, _ in
                        Task { await session.syncWearablesNow() }
                    }

                    #if targetEnvironment(simulator)
                    Picker("Simulator Device", selection: $session.simulatorWearableChoice) {
                        Text("Apple Watch").tag("Apple Watch")
                        Text("Garmin").tag("Garmin")
                    }
                    .pickerStyle(.segmented)
                    #endif

                    HStack {
                        Text("Active Source")
                            .foregroundStyle(FitXTheme.muted)
                        Spacer()
                        Text(session.wearableSourceLabel)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(FitXTheme.primaryTextOnLight)
                    }

                    if let bpm = session.heartRateBPM {
                        HStack {
                            Text("Latest Heart Rate")
                                .foregroundStyle(FitXTheme.muted)
                            Spacer()
                            Label("\(bpm) BPM", systemImage: "waveform.path.ecg")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(FitXTheme.ringMove)
                        }
                    }

                    Text(session.wearableStatusNote)
                        .font(.caption)
                        .foregroundStyle(FitXTheme.muted)

                    Button {
                        guard !isSyncing else { return }
                        if !session.healthKitConnected {
                            session.healthKitConnected = true
                        }
                        isSyncing = true
                        Task {
                            await session.syncWearablesNow()
                            isSyncing = false
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if isSyncing {
                                ProgressView()
                                    .tint(FitXTheme.primaryTextOnLight)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                            }
                            Text(isSyncing ? "Syncing..." : "Sync Apple Watch / Garmin / iPhone Now")
                                .fontWeight(.bold)
                        }
                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                    }
                }

                Section("Cara Hubungkan Garmin ke FITX") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("1. Buka aplikasi Garmin Connect di iPhone")
                        Text("2. Masuk More → Settings → Connected Apps → Apple Health")
                        Text("3. Aktifkan Steps, Active Energy, Heart Rate & Workouts")
                        Text("4. Kembali ke FITX lalu tekan Sync Now — data Garmin otomatis terdeteksi & masuk ke #SUMMARY.")
                    }
                    .font(.caption)
                    .foregroundStyle(FitXTheme.muted)
                }

                Section("Custom Fitness Goals") {
                    Stepper("Move Goal: \(moveGoal) kcal", value: $moveGoal, in: 150...1500, step: 20)
                    Stepper("Exercise Goal: \(exerciseGoal) min", value: $exerciseGoal, in: 15...120, step: 5)
                    Stepper("Target Visit: \(weeklyVisitGoal)x / minggu", value: $weeklyVisitGoal, in: 1...10)
                }

                Section("Backend Go API URL (Untuk iPhone Fisik)") {
                    TextField("http://192.168.1.x:8080", text: $apiURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .font(.subheadline.monospaced())
                    Text("Di Simulator pakai http://127.0.0.1:8080. Di iPhone fisik ganti ke IP Wi-Fi Mac (ipconfig getifaddr en0) atau URL HTTPS server cloud.")
                        .font(.caption2)
                        .foregroundStyle(FitXTheme.muted)
                }
            }
            .navigationTitle("Wearables, Goals & API")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        FitXAPIClient.shared.baseURLString = apiURL
                        Task {
                            await session.updateGoals(moveGoal: moveGoal, exerciseGoal: exerciseGoal, weeklyVisitGoal: weeklyVisitGoal)
                            await session.syncAllFromAPI()
                            await session.syncWearablesNow()
                            dismiss()
                        }
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                moveGoal = session.summary.moveGoal
                exerciseGoal = session.summary.exerciseGoal
                weeklyVisitGoal = session.summary.weeklyVisitGoal
                apiURL = FitXAPIClient.shared.baseURLString
            }
        }
    }
}

private struct MiniBarMetricCard: View {
    let title: String
    let value: String
    let unit: String
    let accent: Color
    let bars: [CGFloat]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14.5, weight: .bold, design: .rounded))
                .foregroundStyle(FitXTheme.ink)

            VStack(alignment: .leading, spacing: 2) {
                Text("Today • HealthKit")
                    .font(.system(size: 10.5))
                    .foregroundStyle(FitXTheme.muted)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(value)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(accent)
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(accent.opacity(0.85))
                    }
                }
            }

            HStack(alignment: .bottom, spacing: 2.5) {
                ForEach(Array(bars.enumerated()), id: \.offset) { _, h in
                    Capsule()
                        .fill(accent.opacity(h > 0.5 ? 0.95 : 0.45))
                        .frame(maxWidth: .infinity)
                        .frame(height: max(3, 46 * h))
                }
            }
            .frame(height: 48, alignment: .bottom)

            HStack {
                Text("12 AM")
                Spacer()
                Text("6 AM")
                Spacer()
                Text("12 PM")
                Spacer()
                Text("6 PM")
            }
            .font(.system(size: 8.5, weight: .medium))
            .foregroundStyle(FitXTheme.muted)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FitXTheme.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }
}
