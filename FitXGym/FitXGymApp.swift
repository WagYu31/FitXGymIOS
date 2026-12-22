import SwiftUI
import UIKit

enum AppStage {
    case splash
    case login
    case main
}

enum LoginTransitionPhase: Equatable {
    case idle
    case authenticating
    case granted
    case revealing
}

@MainActor
final class FitXSession: ObservableObject {
    @Published var stage: AppStage = .splash
    @Published var loginTransition: LoginTransitionPhase = .idle
    @Published var accessToken: String?
    @Published var isLiveAPI: Bool = false

    @Published var memberName: String = "Rizky Pratama"
    @Published var memberEmail: String = "xsquad@fitxgym.id"
    @Published var memberPhone: String = "+6281298765432"
    @Published var memberID: String = "FITX-ID-240798"
    @Published var userRole: String = "MEMBER" // MEMBER | COACH
    @Published var assignedClubID: String = ""
    @Published var coachDashboard: CoachDashboardPayload = .demo
    @Published var homeClubID: String = "bintaro"
    @Published var emergencyContactName: String = "Dina Pratama (Istri)"
    @Published var emergencyContactPhone: String = "+6281299887766"
    @Published var healthWaiverSigned: Bool = true
    @Published var referralCode: String = "FITX-RIZKY24"
    @Published var avatarImage: UIImage? = nil
    @Published var membershipTier: String = "ALL-CLUB 24/7"
    @Published var membershipStatus: String = "ACTIVE"
    @Published var frozenUntil: String = ""
    @Published var membershipExpiresAt: String = "11 Jan 2027"
    @Published var pilatexCredits: Int = 3
    @Published var ptSessionsBalance: Int = 2
    @Published var lateCancelStrikes: Int = 0

    @Published var clubs: [FitXClub] = FitXData.clubs
    @Published var selectedClub: FitXClub = FitXData.clubs[0]
    @Published var classes: [FeaturedWorkout] = FitXData.featured
    @Published var trainers: [PersonalTrainer] = FitXData.trainers
    @Published var ptSessions: [PTSessionBooking] = []
    @Published var activeWorkouts: [ActiveWorkout] = FitXData.activeWorkouts
    @Published var plans: [MembershipPlan] = FitXData.plans
    @Published var payments: [PaymentRecord] = []
    @Published var notifications: [AppNotification] = FitXData.notifications
    @Published var summary: SummaryPayload = .initial
    @Published var healthKitConnected: Bool = true
    @Published var simulatorWearableChoice: String = "Apple Watch"
    @Published var wearableSourceLabel: String = "Apple Watch • Health"
    @Published var wearableStatusNote: String = "Siap sinkronisasi Apple Watch, Garmin Connect, & sensor iPhone."
    @Published var heartRateBPM: Int? = nil
    @Published var lastCheckIn: CheckInRecord?

    private static var avatarFileURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("fitx_member_avatar.jpg")
    }

    init() {
        if let url = Self.avatarFileURL,
           let data = try? Data(contentsOf: url),
           let img = UIImage(data: data) {
            avatarImage = img
        }
    }

    var isFrozen: Bool { membershipStatus == "FROZEN" }
    var isCoach: Bool { userRole == "COACH" }
    var homeClubName: String {
        clubs.first(where: { $0.id == homeClubID })?.name ?? selectedClub.name
    }
    var activeBookingsCount: Int {
        let classCount = classes.filter { $0.booking != nil && $0.bookingStatus != "COMPLETED" }.count
        let ptCount = ptSessions.filter { $0.status == "SCHEDULED" }.count
        return classCount + ptCount
    }

    var unreadNotificationsCount: Int {
        notifications.filter(\.unread).count
    }

    func authenticate(email: String, password: String) async -> String? {
        let lower = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        do {
            let res = try await FitXAPIClient.shared.login(email: lower, password: password)
            let role = res.user.role ?? "MEMBER"
            if role == "CLUB_STAFF" || role == "SUPER_ADMIN" {
                return "Akun \(role) dikelola melalui FITX Web Admin Portal (http://127.0.0.1:8080/admin)."
            }
            applyAuth(res)
            await syncAllFromAPI()
            return nil
        } catch let apiErr as FitXAPIError {
            return apiErr.localizedDescription
        } catch {
            // Seamless offline demo fallback if Go backend isn't running locally
            isLiveAPI = false
            if lower.hasPrefix("admin@") || lower.hasPrefix("staff.") {
                return "Akun Staff/Admin menggunakan FITX Web Admin Portal di browser."
            }
            if lower.hasPrefix("coach.") {
                userRole = "COACH"
                memberID = "FITX-COACH-01"
                memberName = "Coach Raka"
                memberEmail = lower
                memberPhone = "+6281200112233"
                assignedClubID = "bintaro"
                homeClubID = "bintaro"
                membershipTier = "FITX COACH • CSCS"
                membershipStatus = "ACTIVE"
                membershipExpiresAt = "Staff Pass 24/7"
                coachDashboard = .demo
            } else {
                userRole = "MEMBER"
                memberID = "FITX-ID-240798"
                memberName = "Rizky Pratama"
                memberEmail = lower
            }
            return nil
        }
    }

    func requestOTP(phone: String) async -> (code: String, live: Bool) {
        do {
            let res = try await FitXAPIClient.shared.requestOTP(phone: phone)
            isLiveAPI = true
            return (res.demoCode, true)
        } catch {
            isLiveAPI = false
            return ("247918", false)
        }
    }

    func verifyOTP(phone: String, code: String) async -> String? {
        do {
            let res = try await FitXAPIClient.shared.verifyOTP(phone: phone, code: code)
            applyAuth(res)
            await syncAllFromAPI()
            return nil
        } catch let apiErr as FitXAPIError {
            return apiErr.localizedDescription
        } catch {
            isLiveAPI = false
            return nil
        }
    }

    private func applyAuth(_ res: LoginResponse) {
        accessToken = res.accessToken
        isLiveAPI = true
        applyUser(res.user)
        if let match = clubs.first(where: { $0.id == res.user.homeClubID }) {
            selectedClub = match
        }
    }

    private func applyUser(_ user: APIUser) {
        memberID = user.id
        memberName = user.name
        memberEmail = user.email
        memberPhone = user.phone
        userRole = user.role ?? "MEMBER"
        assignedClubID = user.assignedClubID ?? ""
        homeClubID = user.homeClubID
        if let ecName = user.emergencyContactName { emergencyContactName = ecName }
        if let ecPhone = user.emergencyContactPhone { emergencyContactPhone = ecPhone }
        if let waiver = user.healthWaiverSigned { healthWaiverSigned = waiver }
        if let ref = user.referralCode, !ref.isEmpty { referralCode = ref }
        if let b64 = user.avatarBase64, !b64.isEmpty,
           let data = Data(base64Encoded: b64),
           let img = UIImage(data: data) {
            avatarImage = img
            if let url = Self.avatarFileURL {
                try? data.write(to: url, options: .atomic)
            }
        }
        membershipTier = user.membershipTier
        membershipStatus = user.membershipStatus ?? "ACTIVE"
        frozenUntil = user.frozenUntil ?? ""
        membershipExpiresAt = user.membershipExpiresAt
        pilatexCredits = user.pilatexCredits
        ptSessionsBalance = user.ptSessions ?? ptSessionsBalance
        lateCancelStrikes = user.lateCancelStrikes
    }

    func syncAllFromAPI() async {
        guard let token = accessToken else { return }
        if let liveProfile = try? await FitXAPIClient.shared.fetchProfile(token: token) {
            applyUser(liveProfile)
        }
        if let liveClubs = try? await FitXAPIClient.shared.fetchClubs(), !liveClubs.isEmpty {
            clubs = liveClubs
            if let match = liveClubs.first(where: { $0.id == selectedClub.id }) {
                selectedClub = match
            }
        }
        if isCoach {
            if let dash = try? await FitXAPIClient.shared.fetchCoachDashboard(token: token) {
                coachDashboard = dash
            }
            return
        }
        if let liveClasses = try? await FitXAPIClient.shared.fetchClasses(token: token) {
            classes = liveClasses
        }
        if let livePlans = try? await FitXAPIClient.shared.fetchPlans(), !livePlans.isEmpty {
            plans = livePlans
        }
        if let livePayments = try? await FitXAPIClient.shared.fetchPayments(token: token) {
            payments = livePayments
        }
        if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
            notifications = liveNotifs
        }
        if let liveSummary = try? await FitXAPIClient.shared.fetchSummary(token: token) {
            summary = liveSummary
        }
        if let liveTrainers = try? await FitXAPIClient.shared.fetchTrainers(token: token), !liveTrainers.isEmpty {
            trainers = liveTrainers
        }
        if let livePT = try? await FitXAPIClient.shared.fetchPTSessions(token: token) {
            ptSessions = livePT
        }
    }

    func bookClass(classID: String, slotLabel: String, spotNumber: Int) async -> String? {
        guard let idx = classes.firstIndex(where: { $0.id == classID }) else { return "Class not found" }
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.bookClass(token: token, classID: classID, slotLabel: slotLabel, spotNumber: spotNumber)
                classes[idx] = res.fitnessClass
                if let u = res.user { applyUser(u) }
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {
                // Offline fallback below
            }
        }

        // Offline fallback matching Go API state machine
        let target = classes[idx]
        let code = "BK-FITX-\(Int.random(in: 1000...9999))"
        if target.isFull {
            classes[idx].booking = BookingTicket(
                bookingCode: code, classID: classID, slotLabel: slotLabel, spotNumber: nil,
                status: "WAITLISTED", waitlistPosition: 1, checkedInAt: nil,
                coachRating: nil, coachReview: nil, cancelPolicy: "Otomatis naik ke Confirmed jika ada kursi kosong"
            )
            return nil
        }
        if target.creditCost > 0 && pilatexCredits < target.creditCost {
            return "Butuh \(target.creditCost) kredit Pilatex (saldo: \(pilatexCredits))."
        }
        if target.creditCost > 0 { pilatexCredits -= target.creditCost }
        classes[idx].bookedCount += 1
        classes[idx].isBooked = true
        if spotNumber > 0 { classes[idx].takenSpots.append(spotNumber) }
        classes[idx].booking = BookingTicket(
            bookingCode: code, classID: classID, slotLabel: slotLabel, spotNumber: spotNumber > 0 ? spotNumber : nil,
            status: "CONFIRMED", waitlistPosition: nil, checkedInAt: nil,
            coachRating: nil, coachReview: nil, cancelPolicy: "Gratis batal maks. H-2 jam sebelum kelas"
        )
        return nil
    }

    func cancelClassBooking(classID: String, isLate: Bool) async -> String? {
        guard let idx = classes.firstIndex(where: { $0.id == classID }) else { return "Class not found" }
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.cancelBooking(token: token, classID: classID, isLate: isLate)
                classes[idx] = res.fitnessClass
                if let u = res.user { applyUser(u) }
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }

        let wasConfirmed = classes[idx].booking?.status == "CONFIRMED"
        if wasConfirmed {
            classes[idx].bookedCount = max(0, classes[idx].bookedCount - 1)
            if let spot = classes[idx].booking?.spotNumber {
                classes[idx].takenSpots.removeAll { $0 == spot }
            }
            if isLate {
                lateCancelStrikes += 1
            } else if classes[idx].creditCost > 0 {
                pilatexCredits += classes[idx].creditCost
            }
        }
        classes[idx].isBooked = false
        classes[idx].booking = nil
        return nil
    }

    func promoteWaitlist(classID: String) async -> String? {
        guard let idx = classes.firstIndex(where: { $0.id == classID }) else { return nil }
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.promoteWaitlist(token: token, classID: classID)
                classes[idx] = res.fitnessClass
                if let u = res.user { applyUser(u) }
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if let old = classes[idx].booking {
            classes[idx].isBooked = true
            classes[idx].booking = BookingTicket(
                bookingCode: old.bookingCode, classID: classID, slotLabel: old.slotLabel, spotNumber: old.spotNumber,
                status: "CONFIRMED", waitlistPosition: nil, checkedInAt: nil,
                coachRating: nil, coachReview: nil, cancelPolicy: "Dipromosikan dari Waitlist • Check-in H-30m"
            )
        }
        return nil
    }

    func checkInStudioClass(classID: String) async -> String? {
        guard let idx = classes.firstIndex(where: { $0.id == classID }) else { return nil }
        if let token = accessToken, isLiveAPI {
            do {
                let updated = try await FitXAPIClient.shared.checkInStudioClass(token: token, classID: classID)
                classes[idx] = updated
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if let old = classes[idx].booking {
            classes[idx].booking = BookingTicket(
                bookingCode: old.bookingCode, classID: classID, slotLabel: old.slotLabel, spotNumber: old.spotNumber,
                status: "CHECKED_IN", waitlistPosition: nil, checkedInAt: "Just now",
                coachRating: nil, coachReview: nil, cancelPolicy: old.cancelPolicy
            )
        }
        return nil
    }

    func submitClassReview(classID: String, rating: Int, review: String) async -> String? {
        guard let idx = classes.firstIndex(where: { $0.id == classID }) else { return nil }
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.submitClassReview(token: token, classID: classID, rating: rating, review: review)
                classes[idx] = res.fitnessClass
                summary = res.summary
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        await completeGuidedWorkout(title: classes[idx].title, minutes: classes[idx].minutes, kcal: classes[idx].kcal)
        if let old = classes[idx].booking {
            classes[idx].isBooked = false
            classes[idx].booking = BookingTicket(
                bookingCode: old.bookingCode, classID: classID, slotLabel: old.slotLabel, spotNumber: old.spotNumber,
                status: "COMPLETED", waitlistPosition: nil, checkedInAt: old.checkedInAt,
                coachRating: rating, coachReview: review, cancelPolicy: old.cancelPolicy
            )
        }
        return nil
    }

    func generateDynamicQR() async -> DynamicQRResponse {
        if let token = accessToken, isLiveAPI,
           let res = try? await FitXAPIClient.shared.generateQR(token: token, clubID: selectedClub.id) {
            return res
        }
        let exp = Date().addingTimeInterval(60).timeIntervalSince1970
        let jti = String(UUID().uuidString.prefix(8)).lowercased()
        return DynamicQRResponse(
            qrToken: "FITX.v1.\(jti).\(memberID).\(selectedClub.id).\(Int(exp)).local",
            jti: jti,
            clubID: selectedClub.id,
            clubName: selectedClub.name,
            expiresAt: exp,
            ttlSec: 60
        )
    }

    func verifyGateQR(_ qrToken: String) async -> Result<CheckInRecord, Error> {
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.verifyQR(token: token, qrToken: qrToken)
                lastCheckIn = res.checkin
                if let updatedClasses = res.classes {
                    classes = updatedClasses
                }
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                if let liveSummary = try? await FitXAPIClient.shared.fetchSummary(token: token) {
                    summary = liveSummary
                }
                return .success(res.checkin)
            } catch {
                return .failure(error)
            }
        }
        if isFrozen {
            return .failure(FitXAPIError.badStatus(403, "Membership sedang FROZEN — unfreeze di tab Clubs."))
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let nowStr = "\(formatter.string(from: Date())) WIB"
        var autoChecked: [String] = []
        for idx in classes.indices where classes[idx].booking?.status == "CONFIRMED" && classes[idx].creditCost == 0 {
            if let old = classes[idx].booking {
                classes[idx].booking = BookingTicket(
                    bookingCode: old.bookingCode, classID: old.classID, slotLabel: old.slotLabel, spotNumber: old.spotNumber,
                    status: "CHECKED_IN", waitlistPosition: nil, checkedInAt: nowStr,
                    coachRating: nil, coachReview: nil, cancelPolicy: old.cancelPolicy
                )
                autoChecked.append(classes[idx].title)
            }
        }
        let rec = CheckInRecord(
            id: "CHK-\(Int.random(in: 1000...9999))",
            clubID: selectedClub.id,
            clubName: selectedClub.name,
            checkedInAt: nowStr,
            autoCheckedInClasses: autoChecked
        )
        lastCheckIn = rec
        summary.monthlyVisits += 1
        summary.weeklyVisits += 1
        summary.streakDays += 1
        summary.recentActivities.insert(
            ActivityLogEntry(id: UUID().uuidString, kind: "gate", title: "24/7 Gate • \(selectedClub.name)", detail: "All-Club Pass verified", timestamp: nowStr),
            at: 0
        )
        return .success(rec)
    }

    func logInBody(weightKG: Double, muscleKG: Double, bodyFatPct: Double) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                summary = try await FitXAPIClient.shared.logInBody(token: token, weightKG: weightKG, muscleKG: muscleKG, bodyFatPct: bodyFatPct)
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        let prev = summary.bodyMetrics
        summary.bodyMetrics = BodyComposition(
            weightKG: weightKG, muscleKG: muscleKG, bodyFatPct: bodyFatPct,
            weightDeltaKG: ((weightKG - prev.weightKG) * 10).rounded() / 10,
            fatDeltaPct: ((bodyFatPct - prev.bodyFatPct) * 10).rounded() / 10,
            measuredAt: "Today • InBody FITX"
        )
        summary.recentActivities.insert(
            ActivityLogEntry(id: UUID().uuidString, kind: "inbody", title: "InBody Body Scan", detail: String(format: "%.1f kg • Muscle %.1f kg • Fat %.1f%%", weightKG, muscleKG, bodyFatPct), timestamp: "Just now"),
            at: 0
        )
        return nil
    }

    func updateGoals(moveGoal: Int, exerciseGoal: Int, weeklyVisitGoal: Int) async {
        if let token = accessToken, isLiveAPI,
           let updated = try? await FitXAPIClient.shared.updateSummaryGoals(token: token, moveGoal: moveGoal, exerciseGoal: exerciseGoal, weeklyVisitGoal: weeklyVisitGoal) {
            summary = updated
            return
        }
        summary.moveGoal = moveGoal
        summary.exerciseGoal = exerciseGoal
        summary.weeklyVisitGoal = weeklyVisitGoal
    }

    /// Reads real fitness data from Apple Watch / Garmin (via Apple HealthKit) or iPhone CoreMotion CMPedometer.
    func syncWearablesNow() async {
        guard healthKitConnected else {
            wearableSourceLabel = "Sync Off"
            wearableStatusNote = "Aktifkan Sync Wearables untuk membaca Apple Watch, Garmin, atau sensor iPhone."
            HealthAndMotionManager.shared.stopLivePedometerUpdates()
            return
        }
        let snap = await HealthAndMotionManager.shared.syncToday(simulatorDevice: simulatorWearableChoice)
        wearableSourceLabel = snap.sourceLabel
        wearableStatusNote = snap.statusMessage
        if let steps = snap.steps, steps > 0 { summary.steps = steps }
        if let km = snap.distanceKM, km > 0 { summary.distanceKM = km }
        if let move = snap.moveKcal, move > 0 { summary.moveKcal = max(summary.moveKcal, move) }
        if let ex = snap.exerciseMin, ex > 0 { summary.exerciseMin = max(summary.exerciseMin, ex) }
        if let stand = snap.standHrs, stand > 0 { summary.standHrs = stand }
        if let bpm = snap.heartRateBPM { heartRateBPM = bpm }

        HealthAndMotionManager.shared.startLivePedometerUpdates { [weak self] liveSteps, liveKM in
            guard let self, self.healthKitConnected else { return }
            if liveSteps > self.summary.steps { self.summary.steps = liveSteps }
            if liveKM > self.summary.distanceKM { self.summary.distanceKM = (liveKM * 100).rounded() / 100 }
        }
    }

    func toggleFreezeMembership(days: Int = 14) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                let updated = isFrozen
                    ? try await FitXAPIClient.shared.unfreezeMembership(token: token)
                    : try await FitXAPIClient.shared.freezeMembership(token: token, days: days)
                applyUser(updated)
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if isFrozen {
            membershipStatus = "ACTIVE"
            frozenUntil = ""
        } else {
            membershipStatus = "FROZEN"
            frozenUntil = "25 Dec 2026"
        }
        return nil
    }

    func bookPTSession(trainer: PersonalTrainer, slotLabel: String, focusGoal: String) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.bookPTSession(token: token, trainerID: trainer.id, slotLabel: slotLabel, focusGoal: focusGoal)
                ptSessions.insert(res.session, at: 0)
                if let u = res.user { applyUser(u) }
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if isFrozen { return "Membership sedang FROZEN." }
        if ptSessionsBalance < 1 { return "Saldo sesi PT habis." }
        ptSessionsBalance -= 1
        ptSessions.insert(
            PTSessionBooking(
                id: UUID().uuidString, sessionCode: "PT-FITX-\(Int.random(in: 1000...9999))",
                trainerID: trainer.id, trainerName: trainer.name, clubName: trainer.clubName,
                slotLabel: slotLabel, focusGoal: focusGoal, status: "SCHEDULED", rating: nil
            ),
            at: 0
        )
        return nil
    }

    func completePTSession(sessionID: String, rating: Int) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.completePTSession(token: token, sessionID: sessionID, rating: rating)
                if let idx = ptSessions.firstIndex(where: { $0.id == sessionID }) {
                    ptSessions[idx] = res.session
                }
                summary = res.summary
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if let idx = ptSessions.firstIndex(where: { $0.id == sessionID }) {
            ptSessions[idx].status = "COMPLETED"
            ptSessions[idx].rating = rating
            await completeGuidedWorkout(title: "PT 1-on-1 \(ptSessions[idx].trainerName)", minutes: 60, kcal: 450)
        }
        return nil
    }

    func cancelPTSession(sessionID: String) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                let user = try await FitXAPIClient.shared.cancelPTSession(token: token, sessionID: sessionID)
                applyUser(user)
                ptSessions.removeAll { $0.id == sessionID }
                if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                    notifications = liveNotifs
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        ptSessions.removeAll { $0.id == sessionID }
        ptSessionsBalance += 1
        return nil
    }

    func checkoutAndPay(plan: MembershipPlan, method: String) async -> PaymentRecord {
        if let token = accessToken, isLiveAPI {
            do {
                let order = try await FitXAPIClient.shared.checkout(token: token, planID: plan.id, method: method)
                let settled = try await FitXAPIClient.shared.settleSandboxWebhook(
                    orderID: order.payment.orderID,
                    grossAmount: order.payment.amountIDR,
                    signature: order.demoWebhookSig
                )
                if let user = settled.user {
                    applyUser(user)
                }
                await syncAllFromAPI()
                return settled.payment
            } catch {
                // Fallback below if backend stopped
            }
        }

        let rec = PaymentRecord(
            orderID: "FITX-ORD-\(Int.random(in: 10000...99999))",
            planID: plan.id,
            planName: plan.name,
            amountIDR: plan.priceIDR,
            provider: "Midtrans",
            paymentMethod: method,
            status: "PAID",
            snapToken: "snap_demo_\(Int.random(in: 1000...9999))",
            createdAt: ISO8601DateFormatter().string(from: Date()),
            paidAt: ISO8601DateFormatter().string(from: Date())
        )
        payments.insert(rec, at: 0)
        membershipTier = plan.name
        notifications.insert(
            AppNotification(
                id: UUID().uuidString,
                title: "Pembayaran Berhasil",
                body: "\(plan.name) (\(rec.orderID)) lunas via \(method).",
                category: "payment",
                timestamp: "Just now",
                unread: true
            ),
            at: 0
        )
        return rec
    }

    static func prepareAvatarJPEG(from rawData: Data) -> (image: UIImage, jpegData: Data)? {
        guard let source = UIImage(data: rawData) else { return nil }
        let maxSide: CGFloat = 320
        let longest = max(source.size.width, source.size.height)
        let scale = longest > maxSide ? (maxSide / longest) : 1.0
        let targetSize = CGSize(width: max(1, source.size.width * scale), height: max(1, source.size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
            source.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        guard let jpeg = resized.jpegData(compressionQuality: 0.8) else { return nil }
        return (resized, jpeg)
    }

    func saveAvatar(jpegData: Data?) async {
        if let jpegData, let img = UIImage(data: jpegData) {
            avatarImage = img
            if let url = Self.avatarFileURL {
                try? jpegData.write(to: url, options: .atomic)
            }
        } else {
            avatarImage = nil
            if let url = Self.avatarFileURL {
                try? FileManager.default.removeItem(at: url)
            }
        }

        if let token = accessToken, isLiveAPI {
            let b64 = jpegData?.base64EncodedString() ?? ""
            if let updated = try? await FitXAPIClient.shared.updateProfile(
                token: token,
                name: memberName,
                phone: memberPhone,
                homeClubID: homeClubID,
                emergencyContactName: emergencyContactName,
                emergencyContactPhone: emergencyContactPhone,
                healthWaiverSigned: healthWaiverSigned,
                avatarBase64: b64
            ) {
                applyUser(updated)
            }
        }
    }

    func updateProfile(
        name: String,
        phone: String,
        homeClubID: String,
        emergencyContactName: String,
        emergencyContactPhone: String,
        healthWaiverSigned: Bool,
        avatarJPEGUpdate: Data?? = nil
    ) async -> String? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedECName = emergencyContactName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedECPhone = emergencyContactPhone.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedName.count < 2 {
            return "Nama lengkap minimal 2 karakter."
        }
        if !trimmedPhone.isEmpty && trimmedPhone.count < 8 {
            return "Nomor WhatsApp/HP tidak valid."
        }
        if !trimmedECPhone.isEmpty && trimmedECPhone.count < 8 {
            return "Nomor kontak darurat tidak valid."
        }

        var avatarBase64Param: String? = nil
        if let avatarChange = avatarJPEGUpdate {
            if let jpegData = avatarChange, let img = UIImage(data: jpegData) {
                avatarImage = img
                if let url = Self.avatarFileURL {
                    try? jpegData.write(to: url, options: .atomic)
                }
                avatarBase64Param = jpegData.base64EncodedString()
            } else {
                avatarImage = nil
                if let url = Self.avatarFileURL {
                    try? FileManager.default.removeItem(at: url)
                }
                avatarBase64Param = ""
            }
        }

        if let token = accessToken, isLiveAPI {
            do {
                let updated = try await FitXAPIClient.shared.updateProfile(
                    token: token,
                    name: trimmedName,
                    phone: trimmedPhone,
                    homeClubID: homeClubID,
                    emergencyContactName: trimmedECName,
                    emergencyContactPhone: trimmedECPhone,
                    healthWaiverSigned: healthWaiverSigned,
                    avatarBase64: avatarBase64Param
                )
                applyUser(updated)
                if let match = clubs.first(where: { $0.id == updated.homeClubID }) {
                    selectedClub = match
                }
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }

        memberName = trimmedName
        if !trimmedPhone.isEmpty { memberPhone = trimmedPhone }
        self.homeClubID = homeClubID
        self.emergencyContactName = trimmedECName
        self.emergencyContactPhone = trimmedECPhone
        self.healthWaiverSigned = healthWaiverSigned
        if let match = clubs.first(where: { $0.id == homeClubID }) {
            selectedClub = match
        }
        return nil
    }

    /// Runs auth behind the root kinetic logo curtain, then seamlessly flies into MainTabView.
    func runLoginTransition(_ action: @escaping () async -> String?) async -> String? {
        guard loginTransition == .idle else { return nil }
        let start = ContinuousClock.now
        loginTransition = .authenticating

        let err = await action()
        if let err {
            withAnimation(.easeInOut(duration: 0.25)) {
                loginTransition = .idle
            }
            return err
        }

        let elapsed = ContinuousClock.now - start
        let minShow: Duration = .milliseconds(1150)
        if elapsed < minShow {
            try? await Task.sleep(for: minShow - elapsed)
        }

        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
            loginTransition = .granted
        }
        // Swap underlying screen while the carbon curtain is opaque so MainTabView is ready underneath
        stage = .main
        try? await Task.sleep(for: .milliseconds(320))

        withAnimation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.52)) {
            loginTransition = .revealing
        }
        try? await Task.sleep(for: .milliseconds(540))
        loginTransition = .idle
        return nil
    }

    // MARK: - Coach Operations

    func refreshCoachDashboard() async {
        guard let token = accessToken, isLiveAPI else { return }
        if let dash = try? await FitXAPIClient.shared.fetchCoachDashboard(token: token) {
            coachDashboard = dash
        }
    }

    func coachCheckIn(classID: String, memberID: String) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                try await FitXAPIClient.shared.coachCheckInMember(token: token, classID: classID, memberID: memberID)
                await refreshCoachDashboard()
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if let cIdx = coachDashboard.classes.firstIndex(where: { $0.id == classID }),
           let rIdx = coachDashboard.classes[cIdx].roster.firstIndex(where: { $0.userID == memberID }) {
            coachDashboard.classes[cIdx].roster[rIdx].status = "CHECKED_IN"
            coachDashboard.classes[cIdx].roster[rIdx].checkedInAt = "Just now"
            coachDashboard.stats.checkedInMembers += 1
        }
        return nil
    }

    func coachPromote(classID: String, memberID: String) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                try await FitXAPIClient.shared.coachPromoteMember(token: token, classID: classID, memberID: memberID)
                await refreshCoachDashboard()
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if let cIdx = coachDashboard.classes.firstIndex(where: { $0.id == classID }),
           let rIdx = coachDashboard.classes[cIdx].roster.firstIndex(where: { $0.userID == memberID }) {
            coachDashboard.classes[cIdx].roster[rIdx].status = "CONFIRMED"
        }
        return nil
    }

    func coachCompletePT(sessionID: String) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                _ = try await FitXAPIClient.shared.coachCompletePTSession(token: token, sessionID: sessionID)
                await refreshCoachDashboard()
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        if let idx = coachDashboard.ptSessions.firstIndex(where: { $0.id == sessionID }) {
            coachDashboard.ptSessions[idx].status = "COMPLETED"
            coachDashboard.stats.scheduledPT = max(0, coachDashboard.stats.scheduledPT - 1)
            coachDashboard.stats.completedSessions += 1
        }
        return nil
    }

    func coachLogInBody(memberID: String, weightKG: Double, muscleKG: Double, bodyFatPct: Double) async -> String? {
        if let token = accessToken, isLiveAPI {
            do {
                try await FitXAPIClient.shared.coachLogMemberInBody(token: token, memberID: memberID, weightKG: weightKG, muscleKG: muscleKG, bodyFatPct: bodyFatPct)
                return nil
            } catch let apiErr as FitXAPIError {
                return apiErr.localizedDescription
            } catch {}
        }
        return nil
    }

    func signOut() {
        accessToken = nil
        userRole = "MEMBER"
        assignedClubID = ""
        loginTransition = .idle
        HealthAndMotionManager.shared.stopLivePedometerUpdates()
        withAnimation(.spring(response: 0.48, dampingFraction: 0.88)) {
            stage = .login
        }
    }

    func requestAccountDeletion() async -> Result<String, Error> {
        if let token = accessToken, isLiveAPI {
            do {
                let res = try await FitXAPIClient.shared.deleteProfile(token: token)
                return .success(res.message)
            } catch {
                return .failure(error)
            }
        }
        return .success("Permintaan hapus akun diterima (mode lokal). Data dijadwalkan dihapus dalam 30 hari.")
    }

    func markAllNotificationsRead() {
        for idx in notifications.indices {
            notifications[idx].unread = false
        }
    }

    func completeGuidedWorkout(title: String, minutes: Int, kcal: Int) async {
        if let token = accessToken, isLiveAPI,
           let updated = try? await FitXAPIClient.shared.completeWorkout(token: token, title: title, minutes: minutes, kcal: kcal) {
            summary = updated
            if let liveNotifs = try? await FitXAPIClient.shared.fetchNotifications(token: token) {
                notifications = liveNotifs
            }
            return
        }
        summary.moveKcal += kcal
        summary.exerciseMin += minutes
        summary.steps += minutes * 45
        summary.distanceKM += Double(minutes) * 0.04
        if !summary.weeklyRecords.isEmpty {
            let last = summary.weeklyRecords.count - 1
            let newKcal = summary.weeklyRecords[last].kcal + kcal
            summary.weeklyRecords[last] = DailyRecord(
                id: summary.weeklyRecords[last].id,
                day: summary.weeklyRecords[last].day,
                kcal: newKcal,
                normalizedHeight: min(1.0, Double(newKcal) / 900.0)
            )
        }
    }

    func incrementProgress(for workoutID: String) {
        guard let idx = activeWorkouts.firstIndex(where: { $0.id == workoutID }) else { return }
        let next = activeWorkouts[idx].progress + 0.10
        activeWorkouts[idx].progress = next > 1.0 ? 0.15 : next
    }
}

@main
struct FitXGymApp: App {
    @StateObject private var session = FitXSession()

    var body: some Scene {
        WindowGroup {
            ZStack {
                switch session.stage {
                case .splash:
                    SplashView {
                        withAnimation(.spring(response: 0.55, dampingFraction: 0.88)) {
                            session.stage = .login
                        }
                    }
                    .transition(.opacity)

                case .login:
                    LoginView(session: session)
                        .preferredColorScheme(.light)
                        .scaleEffect(session.loginTransition == .idle ? 1.0 : 0.94)
                        .animation(.easeOut(duration: 0.34), value: session.loginTransition)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .identity
                        ))

                case .main:
                    Group {
                        if session.isCoach {
                            CoachMainView(session: session)
                        } else {
                            MainTabView(session: session)
                        }
                    }
                    .preferredColorScheme(.light)
                    .scaleEffect(session.loginTransition == .granted ? 0.92 : 1.0)
                    .offset(y: session.loginTransition == .granted ? 20 : 0)
                    .opacity(session.loginTransition == .granted ? 0.0 : 1.0)
                    .animation(.spring(response: 0.56, dampingFraction: 0.84), value: session.loginTransition)
                    .transition(.identity)
                }

                if session.loginTransition != .idle {
                    FitXLoginTransitionOverlay(phase: session.loginTransition)
                        .zIndex(99)
                        .allowsHitTesting(session.loginTransition != .revealing)
                }
            }
        }
    }
}
