import Foundation

struct APIUser: Codable {
    let id: String
    let name: String
    let email: String
    let phone: String
    let role: String?
    let assignedClubID: String?
    let trainerID: String?
    let membershipTier: String
    let membershipStatus: String?
    let frozenUntil: String?
    let membershipExpiresAt: String
    let pilatexCredits: Int
    let ptSessions: Int?
    let lateCancelStrikes: Int
    let homeClubID: String
    let emergencyContactName: String?
    let emergencyContactPhone: String?
    let healthWaiverSigned: Bool?
    let referralCode: String?
    let avatarBase64: String?

    enum CodingKeys: String, CodingKey {
        case id, name, email, phone, role
        case assignedClubID = "assigned_club_id"
        case trainerID = "trainer_id"
        case membershipTier = "membership_tier"
        case membershipStatus = "membership_status"
        case frozenUntil = "frozen_until"
        case membershipExpiresAt = "membership_expires_at"
        case pilatexCredits = "pilatex_credits"
        case ptSessions = "pt_sessions"
        case lateCancelStrikes = "late_cancel_strikes"
        case homeClubID = "home_club_id"
        case emergencyContactName = "emergency_contact_name"
        case emergencyContactPhone = "emergency_contact_phone"
        case healthWaiverSigned = "health_waiver_signed"
        case referralCode = "referral_code"
        case avatarBase64 = "avatar_base64"
    }
}

struct CoachRosterEntry: Identifiable, Codable {
    var id: String { "\(userID)-\(bookingCode)" }
    let userID: String
    let memberName: String
    let memberEmail: String
    let bookingCode: String
    let spotNumber: Int?
    var status: String
    let waitlistPosition: Int?
    var checkedInAt: String?
    let coachRating: Int?
    let coachReview: String?

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case memberName = "member_name"
        case memberEmail = "member_email"
        case bookingCode = "booking_code"
        case spotNumber = "spot_number"
        case status
        case waitlistPosition = "waitlist_position"
        case checkedInAt = "checked_in_at"
        case coachRating = "coach_rating"
        case coachReview = "coach_review"
    }
}

struct CoachClassItem: Identifiable, Codable {
    let id: String
    let title: String
    let category: String
    let level: String
    let minutes: Int
    let kcal: Int
    let studio: String
    let instructor: String
    let scheduleLabel: String
    let capacity: Int
    var bookedCount: Int
    let creditCost: Int
    let clubID: String
    let imageName: String
    var roster: [CoachRosterEntry]

    enum CodingKeys: String, CodingKey {
        case id, title, category, level, minutes, kcal, studio, instructor, capacity, roster
        case scheduleLabel = "schedule_label"
        case bookedCount = "booked_count"
        case creditCost = "credit_cost"
        case clubID = "club_id"
        case imageName = "image_name"
    }
}

struct CoachPTSessionItem: Identifiable, Codable {
    let id: String
    let sessionCode: String
    let trainerID: String
    let trainerName: String
    let clubName: String
    let slotLabel: String
    let focusGoal: String
    var status: String
    let rating: Int?
    let memberID: String
    let memberName: String
    let memberPhone: String

    enum CodingKeys: String, CodingKey {
        case id, status, rating
        case sessionCode = "session_code"
        case trainerID = "trainer_id"
        case trainerName = "trainer_name"
        case clubName = "club_name"
        case slotLabel = "slot_label"
        case focusGoal = "focus_goal"
        case memberID = "member_id"
        case memberName = "member_name"
        case memberPhone = "member_phone"
    }
}

struct CoachStats: Codable {
    var classesToday: Int
    var checkedInMembers: Int
    var scheduledPT: Int
    var completedSessions: Int
    var avgRating: Double

    enum CodingKeys: String, CodingKey {
        case classesToday = "classes_today"
        case checkedInMembers = "checked_in_members"
        case scheduledPT = "scheduled_pt"
        case completedSessions = "completed_sessions"
        case avgRating = "avg_rating"
    }
}

struct CoachDashboardPayload: Codable {
    let coach: APIUser?
    var classes: [CoachClassItem]
    var ptSessions: [CoachPTSessionItem]
    var stats: CoachStats

    enum CodingKeys: String, CodingKey {
        case coach, classes, stats
        case ptSessions = "pt_sessions"
    }

    static let demo = CoachDashboardPayload(
        coach: nil,
        classes: [
            CoachClassItem(
                id: "bodypump", title: "Les Mills BODYPUMP", category: "lesmills", level: "Advanced",
                minutes: 45, kcal: 420, studio: "X Studio • Bintaro", instructor: "Coach Raka",
                scheduleLabel: "Today, 18:30 WIB", capacity: 24, bookedCount: 18, creditCost: 0,
                clubID: "bintaro", imageName: "workout_strength",
                roster: [
                    CoachRosterEntry(userID: "FITX-ID-240798", memberName: "Rizky Pratama", memberEmail: "xsquad@fitxgym.id", bookingCode: "BK-FITX-8A2C", spotNumber: nil, status: "CONFIRMED", waitlistPosition: nil, checkedInAt: nil, coachRating: nil, coachReview: nil),
                    CoachRosterEntry(userID: "FITX-ID-240901", memberName: "Nadia Kusuma", memberEmail: "nadia.member@fitxgym.id", bookingCode: "BK-FITX-9C4E", spotNumber: nil, status: "CHECKED_IN", waitlistPosition: nil, checkedInAt: "18:05 WIB", coachRating: nil, coachReview: nil)
                ]
            ),
            CoachClassItem(
                id: "pilatex", title: "Pilates Reformer", category: "pilatex", level: "All Levels",
                minutes: 50, kcal: 260, studio: "Pilatex Studio • Bintaro", instructor: "Coach Clara",
                scheduleLabel: "Today, 19:00 WIB", capacity: 12, bookedCount: 7, creditCost: 1,
                clubID: "bintaro", imageName: "workout_pilates",
                roster: [
                    CoachRosterEntry(userID: "FITX-ID-240901", memberName: "Nadia Kusuma", memberEmail: "nadia.member@fitxgym.id", bookingCode: "BK-FITX-3F1B", spotNumber: 1, status: "CONFIRMED", waitlistPosition: nil, checkedInAt: nil, coachRating: nil, coachReview: nil)
                ]
            )
        ],
        ptSessions: [
            CoachPTSessionItem(
                id: "pt-seed-01", sessionCode: "PT-FITX-7B41", trainerID: "pt-raka", trainerName: "Coach Raka",
                clubName: "FITX Bintaro", slotLabel: "Today, 17:00 WIB", focusGoal: "Lower Body Strength & Glutes",
                status: "SCHEDULED", rating: nil, memberID: "FITX-ID-240901", memberName: "Nadia Kusuma", memberPhone: "+6281188776655"
            )
        ],
        stats: CoachStats(classesToday: 2, checkedInMembers: 1, scheduledPT: 1, completedSessions: 14, avgRating: 4.9)
    )
}

struct DeleteProfileResponse: Codable {
    let status: String
    let scheduledDate: String
    let message: String

    enum CodingKeys: String, CodingKey {
        case status, message
        case scheduledDate = "scheduled_date"
    }
}

struct PTBookResponse: Codable {
    let session: PTSessionBooking
    let user: APIUser?
}

struct PTCompleteResponse: Codable {
    let session: PTSessionBooking
    let summary: SummaryPayload
}

struct BookingActionResponse: Codable {
    let fitnessClass: FeaturedWorkout
    let user: APIUser?

    enum CodingKeys: String, CodingKey {
        case fitnessClass = "class"
        case user
    }
}

struct ReviewClassResponse: Codable {
    let fitnessClass: FeaturedWorkout
    let summary: SummaryPayload

    enum CodingKeys: String, CodingKey {
        case fitnessClass = "class"
        case summary
    }
}

struct LoginResponse: Codable {
    let accessToken: String
    let user: APIUser

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case user
    }
}

struct OTPRequestResponse: Codable {
    let message: String
    let phone: String
    let ttlSec: Int
    let demoCode: String

    enum CodingKeys: String, CodingKey {
        case message, phone
        case ttlSec = "ttl_sec"
        case demoCode = "demo_code"
    }
}

struct CheckoutResponse: Codable {
    let payment: PaymentRecord
    let checkoutURL: String
    let demoWebhookSig: String

    enum CodingKeys: String, CodingKey {
        case payment
        case checkoutURL = "checkout_url"
        case demoWebhookSig = "demo_webhook_sig"
    }
}

struct WebhookSettleResponse: Codable {
    let payment: PaymentRecord
    let user: APIUser?
}

struct VerifyQRResponse: Codable {
    let verified: Bool
    let checkin: CheckInRecord
    let classes: [FeaturedWorkout]?
}

struct BodyComposition: Codable {
    var weightKG: Double
    var muscleKG: Double
    var bodyFatPct: Double
    var weightDeltaKG: Double
    var fatDeltaPct: Double
    var measuredAt: String

    enum CodingKeys: String, CodingKey {
        case weightKG = "weight_kg"
        case muscleKG = "muscle_kg"
        case bodyFatPct = "body_fat_pct"
        case weightDeltaKG = "weight_delta_kg"
        case fatDeltaPct = "fat_delta_pct"
        case measuredAt = "measured_at"
    }
}

struct ActivityLogEntry: Identifiable, Codable {
    let id: String
    let kind: String // gate | class | pt | floor | inbody
    let title: String
    let detail: String
    let timestamp: String
}

struct SummaryPayload: Codable {
    var moveKcal: Int
    var moveGoal: Int
    var exerciseMin: Int
    var exerciseGoal: Int
    var standHrs: Int
    var standGoal: Int
    var steps: Int
    var distanceKM: Double
    var monthlyVisits: Int
    var weeklyVisits: Int
    var weeklyVisitGoal: Int
    var streakDays: Int
    var bodyMetrics: BodyComposition
    var weeklyRecords: [DailyRecord]
    var recentActivities: [ActivityLogEntry]

    enum CodingKeys: String, CodingKey {
        case moveKcal = "move_kcal"
        case moveGoal = "move_goal"
        case exerciseMin = "exercise_min"
        case exerciseGoal = "exercise_goal"
        case standHrs = "stand_hrs"
        case standGoal = "stand_goal"
        case steps
        case distanceKM = "distance_km"
        case monthlyVisits = "monthly_visits"
        case weeklyVisits = "weekly_visits"
        case weeklyVisitGoal = "weekly_visit_goal"
        case streakDays = "streak_days"
        case bodyMetrics = "body_metrics"
        case weeklyRecords = "weekly_records"
        case recentActivities = "recent_activities"
    }

    static let initial = SummaryPayload(
        moveKcal: 198, moveGoal: 320,
        exerciseMin: 22, exerciseGoal: 30,
        standHrs: 7, standGoal: 12,
        steps: 3919, distanceKM: 3.19,
        monthlyVisits: 12, weeklyVisits: 3, weeklyVisitGoal: 4, streakDays: 4,
        bodyMetrics: BodyComposition(
            weightKG: 71.4, muscleKG: 34.2, bodyFatPct: 16.8,
            weightDeltaKG: -1.1, fatDeltaPct: -1.4,
            measuredAt: "09 Dec 2026 • InBody FITX Bintaro"
        ),
        weeklyRecords: FitXData.weeklyRecords,
        recentActivities: [
            ActivityLogEntry(id: "act-1", kind: "class", title: "Pilates Reformer • Bed #3", detail: "50 min • 260 kcal • Rated 5★", timestamp: "Yesterday"),
            ActivityLogEntry(id: "act-2", kind: "gate", title: "24/7 Gate Check-In • FITX Bintaro", detail: "All-Club Pass verified", timestamp: "Yesterday"),
            ActivityLogEntry(id: "act-3", kind: "inbody", title: "InBody Body Scan", detail: "71.4 kg • Muscle 34.2 kg • Fat 16.8%", timestamp: "09 Dec")
        ]
    )
}

enum FitXAPIError: LocalizedError {
    case badStatus(Int, String)

    var errorDescription: String? {
        switch self {
        case .badStatus(_, let msg): return msg
        }
    }
}

/// Typed async/await REST client communicating with the local/cloud Go backend (PostgreSQL + Redis).
final class FitXAPIClient {
    static let shared = FitXAPIClient()

    private static let baseURLKey = "fitx_api_base_url"

    /// Configurable backend URL: defaults to 127.0.0.1:8080 for Simulator; update in Goals & Settings to Mac Wi-Fi IP or HTTPS URL on physical iPhone.
    var baseURLString: String {
        get { UserDefaults.standard.string(forKey: Self.baseURLKey) ?? "http://127.0.0.1:8080" }
        set {
            let cleaned = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty {
                UserDefaults.standard.set(cleaned, forKey: Self.baseURLKey)
            }
        }
    }

    var baseURL: URL {
        URL(string: baseURLString) ?? URL(string: "http://127.0.0.1:8080")!
    }

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 3.0
        cfg.timeoutIntervalForResource = 5.0
        return URLSession(configuration: cfg)
    }()

    private func send<T: Decodable>(
        _ method: String,
        path: String,
        token: String? = nil,
        body: [String: Any]? = nil
    ) async throws -> T {
        let fullURL = URL(string: path, relativeTo: baseURL) ?? baseURL.appendingPathComponent(path)
        var req = URLRequest(url: fullURL)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token, !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, resp) = try await session.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let errObj = (try? JSONSerialization.jsonObject(with: data) as? [String: String])
            throw FitXAPIError.badStatus(status, errObj?["error"] ?? "HTTP \(status)")
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    func login(email: String, password: String) async throws -> LoginResponse {
        try await send("POST", path: "/api/v1/auth/login", body: ["email": email, "password": password])
    }

    func requestOTP(phone: String) async throws -> OTPRequestResponse {
        try await send("POST", path: "/api/v1/auth/otp/request", body: ["phone": phone])
    }

    func verifyOTP(phone: String, code: String) async throws -> LoginResponse {
        try await send("POST", path: "/api/v1/auth/otp/verify", body: ["phone": phone, "code": code])
    }

    func fetchClubs() async throws -> [FitXClub] {
        struct Wrapper: Decodable { let clubs: [FitXClub] }
        let res: Wrapper = try await send("GET", path: "/api/v1/clubs")
        return res.clubs
    }

    func fetchClasses(token: String) async throws -> [FeaturedWorkout] {
        struct Wrapper: Decodable { let classes: [FeaturedWorkout] }
        let res: Wrapper = try await send("GET", path: "/api/v1/classes", token: token)
        return res.classes
    }

    func bookClass(token: String, classID: String, slotLabel: String, spotNumber: Int) async throws -> BookingActionResponse {
        try await send("POST", path: "/api/v1/bookings", token: token, body: [
            "class_id": classID,
            "slot_label": slotLabel,
            "spot_number": spotNumber
        ])
    }

    func cancelBooking(token: String, classID: String, isLate: Bool) async throws -> BookingActionResponse {
        let path = isLate ? "/api/v1/bookings/\(classID)?late=true" : "/api/v1/bookings/\(classID)"
        return try await send("DELETE", path: path, token: token)
    }

    func promoteWaitlist(token: String, classID: String) async throws -> BookingActionResponse {
        try await send("POST", path: "/api/v1/bookings/\(classID)/promote", token: token)
    }

    func checkInStudioClass(token: String, classID: String) async throws -> FeaturedWorkout {
        struct Wrapper: Decodable { let `class`: FeaturedWorkout }
        let res: Wrapper = try await send("POST", path: "/api/v1/bookings/\(classID)/checkin", token: token)
        return res.class
    }

    func submitClassReview(token: String, classID: String, rating: Int, review: String) async throws -> ReviewClassResponse {
        try await send("POST", path: "/api/v1/bookings/\(classID)/review", token: token, body: [
            "rating": rating,
            "review": review
        ])
    }

    func generateQR(token: String, clubID: String) async throws -> DynamicQRResponse {
        try await send("POST", path: "/api/v1/checkin/qr", token: token, body: ["club_id": clubID])
    }

    func verifyQR(token: String, qrToken: String) async throws -> VerifyQRResponse {
        try await send("POST", path: "/api/v1/checkin/verify", token: token, body: ["qr_token": qrToken])
    }

    func fetchPlans() async throws -> [MembershipPlan] {
        struct Wrapper: Decodable { let plans: [MembershipPlan] }
        let res: Wrapper = try await send("GET", path: "/api/v1/membership/plans")
        return res.plans
    }

    func checkout(token: String, planID: String, method: String) async throws -> CheckoutResponse {
        try await send("POST", path: "/api/v1/payments/checkout", token: token, body: ["plan_id": planID, "payment_method": method])
    }

    func settleSandboxWebhook(orderID: String, grossAmount: Int, signature: String) async throws -> WebhookSettleResponse {
        try await send("POST", path: "/api/v1/payments/webhook", body: [
            "order_id": orderID,
            "status_code": "200",
            "gross_amount": grossAmount,
            "signature_key": signature
        ])
    }

    func fetchPayments(token: String) async throws -> [PaymentRecord] {
        struct Wrapper: Decodable { let payments: [PaymentRecord] }
        let res: Wrapper = try await send("GET", path: "/api/v1/payments", token: token)
        return res.payments
    }

    func fetchNotifications(token: String) async throws -> [AppNotification] {
        struct Wrapper: Decodable { let notifications: [AppNotification] }
        let res: Wrapper = try await send("GET", path: "/api/v1/notifications", token: token)
        return res.notifications
    }

    func fetchSummary(token: String) async throws -> SummaryPayload {
        try await send("GET", path: "/api/v1/summary", token: token)
    }

    func logInBody(token: String, weightKG: Double, muscleKG: Double, bodyFatPct: Double) async throws -> SummaryPayload {
        try await send("POST", path: "/api/v1/summary/inbody", token: token, body: [
            "weight_kg": weightKG,
            "muscle_kg": muscleKG,
            "body_fat_pct": bodyFatPct
        ])
    }

    func updateSummaryGoals(token: String, moveGoal: Int, exerciseGoal: Int, weeklyVisitGoal: Int) async throws -> SummaryPayload {
        try await send("PUT", path: "/api/v1/summary/goals", token: token, body: [
            "move_goal": moveGoal,
            "exercise_goal": exerciseGoal,
            "weekly_visit_goal": weeklyVisitGoal
        ])
    }

    func completeWorkout(token: String, title: String, minutes: Int, kcal: Int) async throws -> SummaryPayload {
        try await send("POST", path: "/api/v1/workouts/complete", token: token, body: [
            "title": title,
            "minutes": minutes,
            "kcal": kcal
        ])
    }

    func freezeMembership(token: String, days: Int) async throws -> APIUser {
        struct Wrapper: Decodable { let user: APIUser }
        let res: Wrapper = try await send("POST", path: "/api/v1/membership/freeze", token: token, body: ["days": days])
        return res.user
    }

    func unfreezeMembership(token: String) async throws -> APIUser {
        struct Wrapper: Decodable { let user: APIUser }
        let res: Wrapper = try await send("POST", path: "/api/v1/membership/unfreeze", token: token)
        return res.user
    }

    func fetchTrainers(token: String) async throws -> [PersonalTrainer] {
        struct Wrapper: Decodable { let trainers: [PersonalTrainer] }
        let res: Wrapper = try await send("GET", path: "/api/v1/pt/trainers", token: token)
        return res.trainers
    }

    func fetchPTSessions(token: String) async throws -> [PTSessionBooking] {
        struct Wrapper: Decodable { let sessions: [PTSessionBooking] }
        let res: Wrapper = try await send("GET", path: "/api/v1/pt/sessions", token: token)
        return res.sessions
    }

    func bookPTSession(token: String, trainerID: String, slotLabel: String, focusGoal: String) async throws -> PTBookResponse {
        try await send("POST", path: "/api/v1/pt/sessions", token: token, body: [
            "trainer_id": trainerID,
            "slot_label": slotLabel,
            "focus_goal": focusGoal
        ])
    }

    func completePTSession(token: String, sessionID: String, rating: Int) async throws -> PTCompleteResponse {
        try await send("POST", path: "/api/v1/pt/sessions/\(sessionID)/complete", token: token, body: ["rating": rating])
    }

    func cancelPTSession(token: String, sessionID: String) async throws -> APIUser {
        struct Wrapper: Decodable { let user: APIUser }
        let res: Wrapper = try await send("DELETE", path: "/api/v1/pt/sessions/\(sessionID)", token: token)
        return res.user
    }

    func fetchProfile(token: String) async throws -> APIUser {
        struct Wrapper: Decodable { let user: APIUser }
        let res: Wrapper = try await send("GET", path: "/api/v1/profile", token: token)
        return res.user
    }

    func updateProfile(
        token: String,
        name: String,
        phone: String,
        homeClubID: String,
        emergencyContactName: String,
        emergencyContactPhone: String,
        healthWaiverSigned: Bool,
        avatarBase64: String? = nil
    ) async throws -> APIUser {
        struct Wrapper: Decodable { let user: APIUser }
        var body: [String: Any] = [
            "name": name,
            "phone": phone,
            "home_club_id": homeClubID,
            "emergency_contact_name": emergencyContactName,
            "emergency_contact_phone": emergencyContactPhone,
            "health_waiver_signed": healthWaiverSigned
        ]
        if let avatarBase64 {
            body["avatar_base64"] = avatarBase64
        }
        let res: Wrapper = try await send("PUT", path: "/api/v1/profile", token: token, body: body)
        return res.user
    }

    func deleteProfile(token: String) async throws -> DeleteProfileResponse {
        try await send("DELETE", path: "/api/v1/profile", token: token)
    }

    // MARK: - Coach / Personal Trainer Endpoints

    func fetchCoachDashboard(token: String) async throws -> CoachDashboardPayload {
        try await send("GET", path: "/api/v1/coach/dashboard", token: token)
    }

    func coachCheckInMember(token: String, classID: String, memberID: String) async throws {
        struct EmptyResp: Decodable {}
        let _: EmptyResp = try await send("POST", path: "/api/v1/coach/classes/\(classID)/roster/\(memberID)/checkin", token: token)
    }

    func coachPromoteMember(token: String, classID: String, memberID: String) async throws {
        struct EmptyResp: Decodable {}
        let _: EmptyResp = try await send("POST", path: "/api/v1/coach/classes/\(classID)/roster/\(memberID)/promote", token: token)
    }

    func coachCompletePTSession(token: String, sessionID: String) async throws -> CoachPTSessionItem {
        struct Wrapper: Decodable { let session: CoachPTSessionItem }
        let res: Wrapper = try await send("POST", path: "/api/v1/coach/pt/\(sessionID)/complete", token: token)
        return res.session
    }

    func coachLogMemberInBody(token: String, memberID: String, weightKG: Double, muscleKG: Double, bodyFatPct: Double) async throws {
        struct EmptyResp: Decodable {}
        let _: EmptyResp = try await send("POST", path: "/api/v1/coach/members/\(memberID)/inbody", token: token, body: [
            "weight_kg": weightKG,
            "muscle_kg": muscleKG,
            "body_fat_pct": bodyFatPct
        ])
    }
}
