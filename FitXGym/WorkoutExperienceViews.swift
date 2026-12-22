import SwiftUI
import CoreImage.CIFilterBuiltins

struct WorkoutPhase: Identifiable {
    let id = UUID()
    let title: String
    let cue: String
    let minutes: Int
    let kcal: Int
}

extension FeaturedWorkout {
    var timeSlots: [String] {
        [scheduleLabel, "Today, 20:30 WIB", "Tomorrow, 07:30 WIB", "Tomorrow, 18:00 WIB"]
    }

    var coachBio: String {
        switch category {
        case "combat": return "Certified Muay Thai & Boxing Coach • 6 yrs exp"
        case "pilatex": return "STOTT Pilates Reformer Specialist • 5 yrs exp"
        case "lesmills": return "Les Mills National Presenter • 7 yrs exp"
        case "cycling": return "HYROX & RPM Endurance Coach • 5 yrs exp"
        case "yoga": return "RYT-500 Vinyasa & TRX Trainer • 6 yrs exp"
        default: return "Certified FITX Group Fitness Coach • 4 yrs exp"
        }
    }

    var equipmentProvided: [String] {
        switch category {
        case "combat": return ["Boxing Gloves", "Free Towel", "Hand Wraps Rental", "Sauna & Ice Bath"]
        case "pilatex": return ["Reformer Bed", "Free Towel", "Grip Socks", "Hot Shower"]
        case "lesmills": return ["SmartBar & Plates", "Free Towel", "Locker", "Sauna"]
        case "cycling": return ["Stages Spin Bike", "Free Towel", "Water Refill", "Hot Shower"]
        case "yoga": return ["Premium Mat", "TRX Straps", "Free Towel", "Sauna"]
        default: return ["Free Towel", "Smart Locker", "Hot Shower", "Sauna"]
        }
    }

    var workoutPhases: [WorkoutPhase] {
        switch category {
        case "combat":
            return [
                .init(title: "Warm-up & Shadow Boxing", cue: "Footwork, jab-cross rhythm, shoulder mobility", minutes: 10, kcal: 95),
                .init(title: "Heavy Bag Combos", cue: "3-min rounds: jab-cross-hook-low kick", minutes: 15, kcal: 195),
                .init(title: "Pad Work & Conditioning", cue: "Explosive knee strikes, teep & burpee finishers", minutes: 15, kcal: 190),
                .init(title: "Core & Cool-Down", cue: "Plank hold, hip openers, deep recovery breath", minutes: 10, kcal: 80)
            ]
        case "pilatex":
            return [
                .init(title: "Breath & Footwork", cue: "Neutral spine alignment on light spring tension", minutes: 12, kcal: 55),
                .init(title: "Core & Hundreds", cue: "Controlled carriage glide with deep transverse engagement", minutes: 14, kcal: 75),
                .init(title: "Glutes & Lower Limb", cue: "Single-leg press & reformer lunge stability", minutes: 14, kcal: 80),
                .init(title: "Spine Articulation Stretch", cue: "Mermaid stretch and thoracic decompression", minutes: 10, kcal: 50)
            ]
        case "cycling":
            return [
                .init(title: "RPM Cadence Warm-up", cue: "85–95 RPM progressive spin to elevate HR", minutes: 8, kcal: 85),
                .init(title: "Hill Climb Resistance", cue: "Out-of-saddle heavy resistance power climbs", minutes: 12, kcal: 165),
                .init(title: "HYROX Sprint Intervals", cue: "40s all-out sprint / 20s active flush x 10", minutes: 12, kcal: 190),
                .init(title: "Flush Spin & Mobility", cue: "Easy cadence recovery & quad stretch", minutes: 8, kcal: 70)
            ]
        default:
            return [
                .init(title: "Dynamic Warm-up", cue: "Joint prep, light mobility, heart-rate ramp", minutes: 8, kcal: 65),
                .init(title: "Primary Strength / Skill", cue: "Controlled tempo compound movements", minutes: 16, kcal: 165),
                .init(title: "Metabolic Finisher", cue: "High-intensity intervals to push your limit", minutes: 13, kcal: 145),
                .init(title: "Recovery & Cool-Down", cue: "Guided breathing & full-body stretch", minutes: 8, kcal: 45)
            ]
        }
    }
}

/// Real FITX Studio Class Lifecycle Screen:
/// 1. Book (Membership Active + Pilatex Credit + Reformer/Bike Spot Picker or Waitlist)
/// 2. Check-In (Unified Dynamic QR: 1x Gate tap auto-checks in regular classes; Coach verifies Pilatex Dynamic QR)
/// 3. Attend & Rate Coach -> logs burned kcal & minutes to #SUMMARY
struct WorkoutDetailSheet: View {
    let workout: FeaturedWorkout
    @ObservedObject var session: FitXSession

    @Environment(\.dismiss) private var dismiss
    @State private var selectedSlotIndex = 0
    @State private var selectedSpot: Int = 0
    @State private var actionError: String?
    @State private var isBusy = false
    @State private var showCancelDialog = false
    @State private var showDynamicQRPass = false
    @State private var showCoachVerifyQR = false
    @State private var coachRating = 5
    @State private var coachReview = ""

    private var fillRatio: Double {
        guard workout.capacity > 0 else { return 0 }
        return min(1.0, Double(workout.bookedCount) / Double(workout.capacity))
    }

    private var firstAvailableSpot: Int {
        guard workout.totalSpots > 0 else { return 0 }
        let taken = Set(workout.takenSpots)
        return (1...workout.totalSpots).first(where: { !taken.contains($0) }) ?? 0
    }

    private var currentStep: Int {
        switch workout.bookingStatus {
        case "CONFIRMED", "WAITLISTED": return 2
        case "CHECKED_IN": return 3
        case "COMPLETED": return 4
        default: return 1
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    heroHeader
                    lifecycleStepper

                    if let actionError {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text(actionError)
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 0.85, green: 0.18, blue: 0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    if let ticket = workout.booking {
                        bookingStateCard(ticket)
                    }

                    if workout.creditCost > 0 {
                        HStack(spacing: 12) {
                            Image(systemName: "ticket.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(FitXTheme.ink)
                                .frame(width: 38, height: 38)
                                .background(FitXTheme.primary, in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Kelas Premium • \(workout.creditCost) Kredit Pilatex")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(FitXTheme.ink)
                                Text("Saldo kamu: \(session.pilatexCredits) kredit • Refund otomatis jika batal > H-2 jam")
                                    .font(.caption)
                                    .foregroundStyle(FitXTheme.muted)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            statCard(icon: "clock.fill", value: "\(workout.minutes) Min", label: "Duration")
                            statCard(icon: "flame.fill", value: "\(workout.kcal) Kcal", label: "Est. Burn")
                            statCard(
                                icon: "person.2.fill",
                                value: workout.isFull ? "FULL" : "\(workout.spotsLeft) Left",
                                label: "\(workout.bookedCount)/\(workout.capacity) Booked"
                            )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Studio Slot Capacity")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(FitXTheme.muted)
                                Spacer()
                                Text(workout.isFull ? "Penuh • Antrean Waitlist aktif" : "\(workout.bookedCount) of \(workout.capacity) X-Squad joined")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(workout.isFull ? .orange : FitXTheme.ink)
                            }
                            ProgressView(value: fillRatio)
                                .tint(workout.isFull ? .orange : FitXTheme.primaryDeep)
                        }
                        .padding(14)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    if workout.booking == nil || workout.bookingStatus == "COMPLETED" {
                        slotPickerSection
                        if workout.totalSpots > 0 && !workout.isFull {
                            studioSpotPicker
                        }
                    }

                    HStack(spacing: 14) {
                        ZStack {
                            FitXTheme.brandDark
                            Image("fitx_mark")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 26)
                        }
                        .frame(width: 50, height: 50)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(FitXTheme.primary, lineWidth: 2))

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(workout.instructor)
                                    .font(.system(size: 15.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(FitXTheme.ink)
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.caption)
                                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                            }
                            Text(workout.coachBio)
                                .font(.caption)
                                .foregroundStyle(FitXTheme.muted)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Session Rundown")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(FitXTheme.ink)
                        Text(workout.summary)
                            .font(.subheadline)
                            .foregroundStyle(FitXTheme.muted)

                        ForEach(Array(workout.workoutPhases.enumerated()), id: \.element.id) { idx, phase in
                            HStack(spacing: 12) {
                                Text("\(idx + 1)")
                                    .font(.caption.weight(.black))
                                    .foregroundStyle(FitXTheme.ink)
                                    .frame(width: 26, height: 26)
                                    .background(FitXTheme.primary, in: Circle())

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(phase.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(FitXTheme.ink)
                                    Text(phase.cue)
                                        .font(.caption)
                                        .foregroundStyle(FitXTheme.muted)
                                }
                                Spacer()
                                Text("\(phase.minutes)m")
                                    .font(.caption.weight(.heavy))
                                    .foregroundStyle(FitXTheme.primaryTextOnLight)
                            }
                            .padding(12)
                            .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Disediakan oleh FITX GYM")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(FitXTheme.ink)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(workout.equipmentProvided, id: \.self) { item in
                                Label(item, systemImage: "checkmark.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(FitXTheme.ink)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 12)
            }

            stickyActionBar
        }
        .background(FitXTheme.surface)
        .presentationBackground(FitXTheme.surface)
        .onAppear {
            if selectedSpot == 0 {
                selectedSpot = firstAvailableSpot
            }
        }
        .confirmationDialog(
            "Kebijakan Pembatalan FITX (H-2 Jam)",
            isPresented: $showCancelDialog,
            titleVisibility: .visible
        ) {
            Button("Batalkan Tepat Waktu (> H-2 Jam • Refund Kredit)") {
                runAction { await session.cancelClassBooking(classID: workout.id, isLate: false) }
            }
            Button("Simulasi Late Cancel (< H-2 Jam • +1 Strike)", role: .destructive) {
                runAction { await session.cancelClassBooking(classID: workout.id, isLate: true) }
            }
            Button("Tetap Ikut Kelas", role: .cancel) {}
        } message: {
            Text("Pembatalan < 2 jam sebelum kelas dicatat sebagai Late Cancel (3x strike = cooldown 24 jam). Strike saat ini: \(session.lateCancelStrikes)/3.")
        }
        .sheet(isPresented: $showDynamicQRPass) {
            QRCheckInSheet(session: session)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCoachVerifyQR) {
            if let ticket = workout.booking {
                PremiumCoachQRVerifySheet(workout: workout, ticket: ticket, session: session) {
                    showCoachVerifyQR = false
                    runAction { await session.checkInStudioClass(classID: workout.id) }
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
    }

    private var heroHeader: some View {
        ZStack(alignment: .top) {
            Color.clear
                .frame(height: 236)
                .overlay {
                    Image(workout.imageName)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity, maxHeight: 236, alignment: .top)
                }
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [.black.opacity(0.35), .clear, .black.opacity(0.88)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(workout.level)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(workout.levelColor, in: Capsule())

                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(FitXTheme.primary)
                        Text(workout.score)
                            .foregroundStyle(.white)
                    }
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.55), in: Capsule())

                    Spacer()

                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(.black.opacity(0.55), in: Circle())
                    }
                }
                .padding(16)

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.studio.uppercased())
                        .font(.caption2.weight(.heavy))
                        .tracking(1.4)
                        .foregroundStyle(FitXTheme.primary)
                    Text(workout.title)
                        .font(.system(size: 25, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(18)
            }
        }
        .frame(height: 236)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var lifecycleStepper: some View {
        HStack(spacing: 8) {
            stepBadge(num: 1, title: "Book", done: currentStep > 1, active: currentStep == 1)
            stepConnector(active: currentStep > 1)
            stepBadge(num: 2, title: "Check-In", done: currentStep > 2, active: currentStep == 2)
            stepConnector(active: currentStep > 2)
            stepBadge(num: 3, title: "Rate", done: currentStep > 3, active: currentStep == 3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func stepBadge(num: Int, title: String, done: Bool, active: Bool) -> some View {
        HStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(done || active ? FitXTheme.primary : FitXTheme.surface)
                    .frame(width: 22, height: 22)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(FitXTheme.ink)
                } else {
                    Text("\(num)")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(active ? FitXTheme.ink : FitXTheme.muted)
                }
            }
            Text(title)
                .font(.caption.weight(active || done ? .bold : .medium))
                .foregroundStyle(active || done ? FitXTheme.ink : FitXTheme.muted)
                .fixedSize(horizontal: true, vertical: false)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func stepConnector(active: Bool) -> some View {
        Rectangle()
            .fill(active ? FitXTheme.primaryDeep : FitXTheme.fieldBorder)
            .frame(height: 2)
            .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func bookingStateCard(_ ticket: BookingTicket) -> some View {
        switch ticket.status {
        case "WAITLISTED":
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("WAITLIST #\(ticket.waitlistPosition ?? 1)", systemImage: "hourglass.tophalf.filled")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.orange, in: Capsule())
                    Spacer()
                    Text(ticket.bookingCode)
                        .font(.caption.weight(.bold).monospaced())
                        .foregroundStyle(FitXTheme.muted)
                }
                Text("Kelas penuh. Kamu antrean #1—jika ada member yang membatalkan, tiketmu otomatis naik ke CONFIRMED.")
                    .font(.caption)
                    .foregroundStyle(FitXTheme.ink)
            }
            .padding(16)
            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.orange.opacity(0.4), lineWidth: 1))

        case "CONFIRMED":
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("CLASS PASS CONFIRMED", systemImage: "ticket.fill")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(FitXTheme.primary, in: Capsule())
                    Spacer()
                    Text(ticket.bookingCode)
                        .font(.caption.weight(.bold).monospaced())
                        .foregroundStyle(.white)
                }

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("JADWAL")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white.opacity(0.55))
                        Text(ticket.slotLabel)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                    }
                    if let spot = ticket.spotNumber, !workout.spotLabel.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SPOT ALAT")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white.opacity(0.55))
                            Text("\(workout.spotLabel) #\(spot)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(FitXTheme.primary)
                        }
                    }
                }

                Divider().overlay(.white.opacity(0.15))

                Label(
                    workout.creditCost > 0
                        ? "Kelas Premium: Tunjukkan Dynamic QR ke tablet Coach saat masuk Pilatex Studio."
                        : "Auto Check-In: Cukup 1x tap Dynamic QR di Gate 24/7 untuk otomatis hadir!",
                    systemImage: "qrcode"
                )
                .font(.caption2.weight(.semibold))
                .foregroundStyle(FitXTheme.primary)
            }
            .padding(16)
            .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

        case "CHECKED_IN":
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("CHECKED IN • \(ticket.checkedInAt ?? "STUDIO")", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(FitXTheme.primary, in: Capsule())
                    Spacer()
                    Text(ticket.bookingCode)
                        .font(.caption.monospaced())
                        .foregroundStyle(FitXTheme.muted)
                }

                Text("Kehadiran terverifikasi! Setelah selesai kelas bersama \(workout.instructor), beri rating untuk mencatat +\(workout.kcal) kcal ke #SUMMARY.")
                    .font(.caption)
                    .foregroundStyle(FitXTheme.muted)

                HStack(spacing: 10) {
                    ForEach(1...5, id: \.self) { star in
                        Button { coachRating = star } label: {
                            Image(systemName: star <= coachRating ? "star.fill" : "star")
                                .font(.system(size: 26))
                                .foregroundStyle(star <= coachRating ? FitXTheme.primaryDeep : FitXTheme.fieldBorder)
                        }
                    }
                    Spacer()
                    Text("\(coachRating)/5")
                        .font(.headline.weight(.black))
                        .foregroundStyle(FitXTheme.ink)
                }

                TextField("Catatan singkat untuk \(workout.instructor) (opsional)...", text: $coachReview)
                    .font(.subheadline)
                    .padding(12)
                    .background(FitXTheme.fieldBg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .padding(16)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(FitXTheme.primaryDeep, lineWidth: 1.5))

        case "COMPLETED":
            HStack(spacing: 12) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(FitXTheme.ink)
                    .frame(width: 44, height: 44)
                    .background(FitXTheme.primary, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text("Kelas Selesai • Rating \(ticket.coachRating ?? 5)★ Terkirim")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(FitXTheme.ink)
                    Text("+\(workout.kcal) kcal & \(workout.minutes) min sudah tercatat di #SUMMARY.")
                        .font(.caption)
                        .foregroundStyle(FitXTheme.muted)
                }
                Spacer()
            }
            .padding(14)
            .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

        default:
            EmptyView()
        }
    }

    private var slotPickerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pilih Jadwal Sesi")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(FitXTheme.ink)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(workout.timeSlots.enumerated()), id: \.offset) { idx, slot in
                        let active = selectedSlotIndex == idx
                        Button { selectedSlotIndex = idx } label: {
                            Text(slot)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(active ? FitXTheme.ink : FitXTheme.muted)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(active ? FitXTheme.primary : .white, in: Capsule())
                                .overlay(Capsule().stroke(active ? FitXTheme.primaryDeep : FitXTheme.fieldBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var studioSpotPicker: some View {
        let takenSet = Set(workout.takenSpots)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pilih Nomor \(workout.spotLabel)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                Spacer()
                if selectedSpot > 0 {
                    Text("\(workout.spotLabel) #\(selectedSpot)")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                }
            }

            VStack(spacing: 12) {
                Text("FRONT  •  COACH STAGE")
                    .font(.caption2.weight(.heavy))
                    .tracking(1.6)
                    .foregroundStyle(FitXTheme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(FitXTheme.surface, in: Capsule())

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(1...workout.totalSpots, id: \.self) { num in
                        let isTaken = takenSet.contains(num)
                        let isChosen = selectedSpot == num
                        Button {
                            guard !isTaken else { return }
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                selectedSpot = num
                            }
                        } label: {
                            VStack(spacing: 2) {
                                Text("#\(num)")
                                    .font(.caption.weight(.heavy))
                                Text(isTaken ? "Full" : (isChosen ? "Yours" : "Free"))
                                    .font(.system(size: 9, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .foregroundStyle(isTaken ? FitXTheme.muted.opacity(0.6) : FitXTheme.ink)
                            .background(
                                isTaken ? FitXTheme.surface : (isChosen ? FitXTheme.primary : .white),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(isChosen ? FitXTheme.primaryDeep : FitXTheme.fieldBorder, lineWidth: isChosen ? 2 : 1)
                            )
                        }
                        .disabled(isTaken)
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(14)
            .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    @ViewBuilder
    private var stickyActionBar: some View {
        HStack(spacing: 12) {
            switch workout.bookingStatus {
            case "CONFIRMED":
                Button { showCancelDialog = true } label: {
                    Text("Cancel")
                        .font(.system(size: 14.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 102, height: 52)
                        .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }

                Button {
                    if workout.creditCost > 0 {
                        showCoachVerifyQR = true
                    } else {
                        showDynamicQRPass = true
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "qrcode")
                        Text(workout.creditCost > 0 ? "QR Verifikasi Coach" : "Tap Gate QR (Auto Check-In)")
                    }
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }

            case "WAITLISTED":
                Button {
                    runAction { await session.cancelClassBooking(classID: workout.id, isLate: false) }
                } label: {
                    Text("Leave")
                        .font(.system(size: 14.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 96, height: 52)
                        .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }

                Button {
                    runAction { await session.promoteWaitlist(classID: workout.id) }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.badge.checkmark.fill")
                        Text("Simulasi Slot Kosong (Promote)")
                    }
                    .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }

            case "CHECKED_IN":
                Button {
                    runAction { await session.submitClassReview(classID: workout.id, rating: coachRating, review: coachReview) }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "star.fill")
                        Text("Selesai Kelas & Kirim Rating (\(coachRating)★)")
                    }
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(FitXTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }

            default:
                Button {
                    let chosenSlot = workout.timeSlots[min(selectedSlotIndex, workout.timeSlots.count - 1)]
                    runAction { await session.bookClass(classID: workout.id, slotLabel: chosenSlot, spotNumber: selectedSpot) }
                } label: {
                    HStack(spacing: 8) {
                        if isBusy {
                            ProgressView().tint(FitXTheme.ink)
                        } else {
                            Image(systemName: workout.isFull ? "hourglass.badge.plus" : "calendar.badge.plus")
                        }
                        Text(primaryBookLabel)
                    }
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(workout.isFull ? .white : FitXTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(workout.isFull ? Color.orange : FitXTheme.primary, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }
            }
        }
        .disabled(isBusy)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(.white.shadow(.drop(color: .black.opacity(0.08), radius: 10, y: -4)))
    }

    private var primaryBookLabel: String {
        if workout.isFull { return "Kelas Penuh • Masuk Waitlist" }
        var label = "Book Kelas"
        if workout.totalSpots > 0 && selectedSpot > 0 {
            label = "Book \(workout.spotLabel) #\(selectedSpot)"
        }
        if workout.creditCost > 0 {
            label += " • \(workout.creditCost) Kredit"
        }
        return label
    }

    private func runAction(_ block: @escaping () async -> String?) {
        isBusy = true
        actionError = nil
        Task {
            let err = await block()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                actionError = err
                isBusy = false
            }
        }
    }

    private func statCard(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(FitXTheme.primaryTextOnLight)
            Text(value)
                .font(.system(size: 14, weight: .heavy, design: .rounded))
                .foregroundStyle(FitXTheme.ink)
            Text(label)
                .font(.caption2)
                .foregroundStyle(FitXTheme.muted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Dynamic QR Pass presented to Coach/Tablet for credit-based premium classes (e.g., Pilates Reformer beds).
private struct PremiumCoachQRVerifySheet: View {
    let workout: FeaturedWorkout
    let ticket: BookingTicket
    @ObservedObject var session: FitXSession
    let onCoachVerified: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var qrToken: String = ""
    @State private var remainingSec = 60
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(workout.title)
                                .font(.headline.weight(.bold))
                            Text("\(workout.studio) • \(ticket.slotLabel)")
                                .font(.caption)
                                .foregroundStyle(FitXTheme.muted)
                        }
                        Spacer()
                        if let spot = ticket.spotNumber {
                            Text("\(workout.spotLabel) #\(spot)")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(FitXTheme.ink)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(FitXTheme.primary, in: Capsule())
                        }
                    }

                    if let qr = makeQR(qrToken.isEmpty ? ticket.bookingCode : qrToken) {
                        Image(uiImage: qr)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 204, height: 204)
                    }

                    ProgressView(value: Double(remainingSec), total: 60)
                        .tint(FitXTheme.primaryDeep)
                        .frame(width: 204)

                    Text("Dynamic Pass (\(remainingSec)s) • \(ticket.bookingCode)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(FitXTheme.muted)
                }
                .padding(20)
                .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                Text("Tunjukkan Dynamic QR ini ke tablet \(workout.instructor) saat memasuki \(workout.studio) untuk verifikasi bed & kredit.")
                    .font(.caption)
                    .foregroundStyle(FitXTheme.muted)
                    .multilineTextAlignment(.center)

                Spacer()

                Button(action: onCoachVerified) {
                    Label("Simulasi Coach Verifikasi QR di Studio", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(22)
            .background(FitXTheme.surface)
            .navigationTitle("Verifikasi Kelas Premium")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                let res = await session.generateDynamicQR()
                qrToken = res.qrToken
                remainingSec = res.ttlSec
            }
            .onReceive(ticker) { _ in
                if remainingSec > 1 { remainingSec -= 1 } else { remainingSec = 60 }
            }
        }
    }

    private func makeQR(_ text: String) -> UIImage? {
        let ctx = CIContext()
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8)
        f.correctionLevel = "M"
        guard let out = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 9, y: 9)),
              let cg = ctx.createCGImage(out, from: out.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

/// Interactive Personal Trainer (PT) 1-on-1 Booking & Completion Sheet.
struct PersonalTrainerSheet: View {
    @ObservedObject var session: FitXSession
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTrainerID: String = "pt-raka"
    @State private var selectedSlotIndex: Int = 0
    @State private var focusGoal: String = "Strength & Hypertrophy"
    @State private var feedbackMsg: String?
    @State private var isError = false

    private let goals = ["Strength & Hypertrophy", "Fat Loss & Conditioning", "Posture & Rehab", "HYROX Prep"]

    private var selectedTrainer: PersonalTrainer {
        session.trainers.first(where: { $0.id == selectedTrainerID }) ?? session.trainers[0]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // PT Balance Header
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("SALDO PERSONAL TRAINER")
                                .font(.caption2.weight(.heavy))
                                .tracking(1.3)
                                .foregroundStyle(FitXTheme.primary)
                            Text("\(session.ptSessionsBalance) Sesi 1-on-1 Tersedia")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Image("fitx_mark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 34)
                    }
                    .padding(18)
                    .background(FitXTheme.brandDark, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    if let feedbackMsg {
                        Text(feedbackMsg)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(isError ? .white : FitXTheme.ink)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                isError ? Color(red: 0.85, green: 0.18, blue: 0.14) : FitXTheme.primary,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                    }

                    // Scheduled PT Sessions
                    if !session.ptSessions.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Jadwal PT Kamu")
                                .font(.headline)
                                .foregroundStyle(FitXTheme.ink)
                            ForEach(session.ptSessions) { pt in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(pt.trainerName) • \(pt.slotLabel)")
                                                .font(.subheadline.weight(.bold))
                                            Text("\(pt.focusGoal) • \(pt.clubName) • \(pt.sessionCode)")
                                                .font(.caption)
                                                .foregroundStyle(FitXTheme.muted)
                                        }
                                        Spacer()
                                        Text(pt.status)
                                            .font(.caption2.weight(.heavy))
                                            .foregroundStyle(FitXTheme.ink)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(pt.status == "COMPLETED" ? FitXTheme.surface : FitXTheme.primary, in: Capsule())
                                    }

                                    if pt.status == "SCHEDULED" {
                                        HStack(spacing: 10) {
                                            Button("Cancel (Refund)") {
                                                Task {
                                                    let err = await session.cancelPTSession(sessionID: pt.id)
                                                    isError = err != nil
                                                    feedbackMsg = err ?? "Sesi PT dibatalkan, saldo +1 dikembalikan."
                                                }
                                            }
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(FitXTheme.brandDark, in: Capsule())

                                            Button("Selesai & Sign-Off (+450 kcal)") {
                                                Task {
                                                    let err = await session.completePTSession(sessionID: pt.id, rating: 5)
                                                    isError = err != nil
                                                    feedbackMsg = err ?? "Sesi PT selesai! +450 kcal masuk ke #SUMMARY."
                                                }
                                            }
                                            .font(.caption.weight(.heavy))
                                            .foregroundStyle(FitXTheme.ink)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(FitXTheme.primary, in: Capsule())
                                        }
                                    }
                                }
                                .padding(14)
                                .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                    }

                    Text("Pilih Certified FITX Coach")
                        .font(.headline)
                        .foregroundStyle(FitXTheme.ink)

                    ForEach(session.trainers) { trainer in
                        let selected = trainer.id == selectedTrainerID
                        Button {
                            selectedTrainerID = trainer.id
                            selectedSlotIndex = 0
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    FitXTheme.brandDark
                                    Image(trainer.imageName).resizable().scaledToFit()
                                }
                                .frame(width: 56, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(trainer.name)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(FitXTheme.ink)
                                        Text("★ \(trainer.rating)")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(FitXTheme.primaryTextOnLight)
                                    }
                                    Text(trainer.specialty)
                                        .font(.caption)
                                        .foregroundStyle(FitXTheme.muted)
                                    Text(trainer.clubName)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(FitXTheme.ink.opacity(0.7))
                                }
                                Spacer()
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selected ? FitXTheme.primaryDeep : FitXTheme.fieldBorder)
                            }
                            .padding(12)
                            .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(selected ? FitXTheme.primaryDeep : .clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Text("Pilih Jadwal & Target Latihan")
                        .font(.headline)
                        .foregroundStyle(FitXTheme.ink)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(selectedTrainer.slots.enumerated()), id: \.offset) { idx, slot in
                                Button { selectedSlotIndex = idx } label: {
                                    Text(slot)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(selectedSlotIndex == idx ? FitXTheme.ink : FitXTheme.muted)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(selectedSlotIndex == idx ? FitXTheme.primary : .white, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(goals, id: \.self) { g in
                                Button { focusGoal = g } label: {
                                    Text(g)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(focusGoal == g ? .white : FitXTheme.ink)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(focusGoal == g ? FitXTheme.brandDark : .white, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        let slot = selectedTrainer.slots[min(selectedSlotIndex, selectedTrainer.slots.count - 1)]
                        Task {
                            let err = await session.bookPTSession(trainer: selectedTrainer, slotLabel: slot, focusGoal: focusGoal)
                            withAnimation {
                                isError = err != nil
                                feedbackMsg = err ?? "Sesi 1-on-1 bersama \(selectedTrainer.name) (\(slot)) dikonfirmasi!"
                            }
                        }
                    } label: {
                        Label("Book 1-on-1 PT (1 Sesi)", systemImage: "figure.strengthtraining.traditional")
                            .font(.system(size: 15.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(FitXTheme.ink)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(20)
            }
            .background(FitXTheme.surface)
            .navigationTitle("Personal Trainer (PT)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Unified Member Schedule showing Booked Classes, Waitlist, and 1-on-1 PT Sessions.
struct MyScheduleSheet: View {
    @ObservedObject var session: FitXSession
    let onSelectClass: (String) -> Void
    let onOpenPT: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var activeClasses: [FeaturedWorkout] {
        session.classes.filter { $0.booking != nil }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Studio Classes & Waitlist") {
                    if activeClasses.isEmpty {
                        Text("Belum ada kelas yang dipesan.")
                            .foregroundStyle(FitXTheme.muted)
                    } else {
                        ForEach(activeClasses) { cls in
                            Button {
                                dismiss()
                                onSelectClass(cls.id)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(cls.title)
                                            .font(.headline)
                                            .foregroundStyle(FitXTheme.ink)
                                        Text("\(cls.booking?.slotLabel ?? cls.scheduleLabel) • \(cls.booking?.bookingCode ?? "")")
                                            .font(.caption)
                                            .foregroundStyle(FitXTheme.muted)
                                    }
                                    Spacer()
                                    if let st = cls.booking?.status {
                                        Text(st)
                                            .font(.caption2.weight(.heavy))
                                            .foregroundStyle(st == "WAITLISTED" ? .white : FitXTheme.ink)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(st == "WAITLISTED" ? Color.orange : FitXTheme.primary, in: Capsule())
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Personal Trainer 1-on-1") {
                    if session.ptSessions.isEmpty {
                        Button("Belum ada sesi PT • Book Coach sekarang →") {
                            dismiss()
                            onOpenPT()
                        }
                        .foregroundStyle(FitXTheme.primaryTextOnLight)
                    } else {
                        ForEach(session.ptSessions) { pt in
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pt.trainerName)
                                        .font(.headline)
                                    Text("\(pt.slotLabel) • \(pt.focusGoal)")
                                        .font(.caption)
                                        .foregroundStyle(FitXTheme.muted)
                                }
                                Spacer()
                                Text(pt.status)
                                    .font(.caption2.weight(.heavy))
                                    .foregroundStyle(FitXTheme.ink)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(FitXTheme.primary, in: Capsule())
                            }
                        }
                    }
                }
            }
            .navigationTitle("My FITX Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

/// Interactive Gym Floor Self-Guided Workout Timer + Set/Weight (kg) Logger.
struct GuidedWorkoutSessionView: View {
    let activeWorkout: ActiveWorkout
    @ObservedObject var session: FitXSession
    @Environment(\.dismiss) private var dismiss

    @State private var elapsedSeconds = 0
    @State private var isRunning = true
    @State private var weightKG: Double = 40.0
    @State private var reps: Int = 10
    @State private var completedSets: [(setNum: Int, kg: Double, reps: Int)] = []
    @State private var isSaving = false
    @State private var finishedSummaryText: String?

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var burnedKcal: Int {
        max(20, completedSets.count * 24 + elapsedSeconds / 6)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [FitXTheme.brandDark, Color(red: 0.08, green: 0.10, blue: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("GYM FLOOR • SET & WEIGHT LOGGER")
                            .font(.caption2.weight(.heavy))
                            .tracking(1.5)
                            .foregroundStyle(FitXTheme.primary)
                        Text(activeWorkout.title)
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(.white.opacity(0.14), in: Circle())
                    }
                }

                // Live Clock + Burned Kcal
                HStack(spacing: 14) {
                    VStack(spacing: 4) {
                        Text("ELAPSED")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(String(format: "%02d:%02d", elapsedSeconds / 60, elapsedSeconds % 60))
                            .font(.system(size: 32, weight: .black, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(spacing: 4) {
                        Text("EST. BURN")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text("\(burnedKcal) kcal")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(FitXTheme.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                // Weight & Reps Stepper Card
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("BEBAN (KG)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white.opacity(0.6))
                            HStack(spacing: 12) {
                                Button { weightKG = max(5, weightKG - 2.5) } label: {
                                    Image(systemName: "minus.circle.fill").font(.title2).foregroundStyle(.white.opacity(0.8))
                                }
                                Text(String(format: "%.1f kg", weightKG))
                                    .font(.headline.weight(.black).monospacedDigit())
                                    .foregroundStyle(.white)
                                Button { weightKG += 2.5 } label: {
                                    Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(FitXTheme.primary)
                                }
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("REPS")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white.opacity(0.6))
                            HStack(spacing: 12) {
                                Button { reps = max(1, reps - 1) } label: {
                                    Image(systemName: "minus.circle.fill").font(.title2).foregroundStyle(.white.opacity(0.8))
                                }
                                Text("\(reps)x")
                                    .font(.headline.weight(.black).monospacedDigit())
                                    .foregroundStyle(.white)
                                Button { reps += 1 } label: {
                                    Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(FitXTheme.primary)
                                }
                            }
                        }
                    }

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            completedSets.append((completedSets.count + 1, weightKG, reps))
                        }
                    } label: {
                        Label("Log Set #\(completedSets.count + 1) (\(String(format: "%.1f", weightKG)) kg × \(reps))", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.heavy))
                            .foregroundStyle(FitXTheme.ink)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(FitXTheme.primary, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                }
                .padding(16)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Logged Sets List
                ScrollView {
                    VStack(spacing: 8) {
                        if completedSets.isEmpty {
                            Text("Tap 'Log Set #1' setiap selesai set di alat FITX.")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.55))
                                .padding(.top, 16)
                        } else {
                            ForEach(completedSets.reversed(), id: \.setNum) { s in
                                HStack {
                                    Text("SET #\(s.setNum)")
                                        .font(.caption.weight(.black))
                                        .foregroundStyle(FitXTheme.primary)
                                    Spacer()
                                    Text(String(format: "%.1f kg × %d reps", s.kg, s.reps))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.white)
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(FitXTheme.primary)
                                }
                                .padding(12)
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                    }
                }

                if let doneMsg = finishedSummaryText {
                    Label(doneMsg, systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FitXTheme.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(FitXTheme.primary, in: Capsule())
                }

                HStack(spacing: 14) {
                    Button { isRunning.toggle() } label: {
                        Image(systemName: isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 58, height: 58)
                            .background(.white.opacity(0.14), in: Circle())
                    }

                    Button {
                        isRunning = false
                        isSaving = true
                        let mins = max(10, elapsedSeconds / 60 + completedSets.count * 3)
                        Task {
                            await session.completeGuidedWorkout(title: activeWorkout.title, minutes: mins, kcal: burnedKcal)
                            session.incrementProgress(for: activeWorkout.id)
                            isSaving = false
                            finishedSummaryText = "Tersimpan ke #SUMMARY (+\(burnedKcal) kcal • \(completedSets.count) set)"
                            try? await Task.sleep(for: .milliseconds(1000))
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                            Text(isSaving ? "Saving..." : "Finish & Save to #SUMMARY")
                        }
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(FitXTheme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(FitXTheme.primary, in: Capsule())
                    }
                    .disabled(isSaving)
                }
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
        .onReceive(timer) { _ in
            if isRunning { elapsedSeconds += 1 }
        }
    }
}

/// Full searchable FITX Classes schedule opened from Home's "View All" button.
struct AllClassesScheduleSheet: View {
    @ObservedObject var session: FitXSession
    let onSelectClass: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var matchingClasses: [FeaturedWorkout] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return session.classes }
        let q = query.lowercased()
        return session.classes.filter {
            $0.title.lowercased().contains(q)
                || $0.studio.lowercased().contains(q)
                || $0.instructor.lowercased().contains(q)
                || $0.category.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List(matchingClasses) { item in
                Button {
                    dismiss()
                    onSelectClass(item.id)
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            FitXTheme.brandDark
                            Image(item.imageName).resizable().scaledToFit()
                        }
                        .frame(width: 60, height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title)
                                .font(.headline)
                                .foregroundStyle(FitXTheme.ink)
                            Text("\(item.scheduleLabel) • \(item.instructor)")
                                .font(.caption)
                                .foregroundStyle(FitXTheme.muted)
                            Text(item.isFull ? "\(item.studio) • FULL (Waitlist)" : "\(item.studio) • \(item.spotsLeft) spots left")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(item.isFull ? .orange : FitXTheme.primaryTextOnLight)
                        }
                        Spacer()
                        if let status = item.booking?.status {
                            Text(status)
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundStyle(status == "WAITLISTED" ? .white : FitXTheme.ink)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(status == "WAITLISTED" ? Color.orange : FitXTheme.primary, in: Capsule())
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .searchable(text: $query, prompt: "Cari Pilates, Muay Thai, Zumba...")
            .navigationTitle("FITX Class Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
