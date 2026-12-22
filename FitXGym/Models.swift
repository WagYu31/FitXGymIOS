import SwiftUI
import CoreLocation

struct WorkoutCategory: Identifiable, Hashable {
    let id: String
    let name: String
    let imageName: String
    let subtitle: String
}

struct BookingTicket: Hashable, Codable {
    let bookingCode: String
    let classID: String
    let slotLabel: String
    let spotNumber: Int?
    let status: String // CONFIRMED | WAITLISTED | CHECKED_IN | COMPLETED
    let waitlistPosition: Int?
    let checkedInAt: String?
    let coachRating: Int?
    let coachReview: String?
    let cancelPolicy: String

    enum CodingKeys: String, CodingKey {
        case bookingCode = "booking_code"
        case classID = "class_id"
        case slotLabel = "slot_label"
        case spotNumber = "spot_number"
        case status
        case waitlistPosition = "waitlist_position"
        case checkedInAt = "checked_in_at"
        case coachRating = "coach_rating"
        case coachReview = "coach_review"
        case cancelPolicy = "cancel_policy"
    }
}

struct FeaturedWorkout: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let category: String
    let level: String
    let minutes: Int
    let kcal: Int
    let score: String
    let studio: String
    let instructor: String
    let scheduleLabel: String
    let capacity: Int
    var bookedCount: Int
    let creditCost: Int
    let spotLabel: String
    let totalSpots: Int
    var takenSpots: [Int]
    let clubID: String
    let imageName: String
    let summary: String
    var isBooked: Bool
    var booking: BookingTicket?

    var spotsLeft: Int { max(0, capacity - bookedCount) }
    var isFull: Bool { bookedCount >= capacity }
    var bookingStatus: String { booking?.status ?? "NONE" }

    var levelColor: Color {
        switch level {
        case "All Levels": return Color(red: 0.14, green: 0.68, blue: 0.92)
        case "Fun Cardio": return Color(red: 0.95, green: 0.56, blue: 0.12)
        default: return FitXTheme.badgeGreen
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, title, category, level, minutes, kcal, score, studio, instructor
        case scheduleLabel = "schedule_label"
        case capacity
        case bookedCount = "booked_count"
        case creditCost = "credit_cost"
        case spotLabel = "spot_label"
        case totalSpots = "total_spots"
        case takenSpots = "taken_spots"
        case clubID = "club_id"
        case imageName = "image_name"
        case summary
        case isBooked = "is_booked"
        case booking
    }
}

struct ActiveWorkout: Identifiable {
    let id: String
    let tag: String
    let title: String
    let minutes: Int
    let sets: Int
    var progress: Double
    let imageName: String
}

struct DailyRecord: Identifiable, Codable {
    let id: String
    let day: String
    let kcal: Int
    let normalizedHeight: Double

    enum CodingKeys: String, CodingKey {
        case id, day, kcal
        case normalizedHeight = "normalized_height"
    }
}

struct FitXClub: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let city: String
    let address: String
    let latitude: Double
    let longitude: Double
    let is24H: Bool
    let crowdLevel: String
    let perks: [String]

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    enum CodingKeys: String, CodingKey {
        case id, name, city, address, latitude, longitude, perks
        case is24H = "is_24h"
        case crowdLevel = "crowd_level"
    }
}

struct MembershipPlan: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let tagline: String
    let durationDays: Int
    let priceIDR: Int
    let popular: Bool
    let highlights: [String]

    var formattedPrice: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        let num = formatter.string(from: NSNumber(value: priceIDR)) ?? "\(priceIDR)"
        return "Rp \(num)"
    }

    enum CodingKeys: String, CodingKey {
        case id, name, tagline, popular, highlights
        case durationDays = "duration_days"
        case priceIDR = "price_idr"
    }
}

struct PaymentRecord: Identifiable, Codable {
    var id: String { orderID }
    let orderID: String
    let planID: String
    let planName: String
    let amountIDR: Int
    let provider: String
    let paymentMethod: String
    let status: String
    let snapToken: String
    let createdAt: String
    let paidAt: String?

    var formattedAmount: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        let num = formatter.string(from: NSNumber(value: amountIDR)) ?? "\(amountIDR)"
        return "Rp \(num)"
    }

    enum CodingKeys: String, CodingKey {
        case orderID = "order_id"
        case planID = "plan_id"
        case planName = "plan_name"
        case amountIDR = "amount_idr"
        case provider
        case paymentMethod = "payment_method"
        case status
        case snapToken = "snap_token"
        case createdAt = "created_at"
        case paidAt = "paid_at"
    }
}

struct DynamicQRResponse: Codable {
    let qrToken: String
    let jti: String
    let clubID: String
    let clubName: String
    let expiresAt: TimeInterval
    let ttlSec: Int

    enum CodingKeys: String, CodingKey {
        case qrToken = "qr_token"
        case jti
        case clubID = "club_id"
        case clubName = "club_name"
        case expiresAt = "expires_at"
        case ttlSec = "ttl_sec"
    }
}

struct PersonalTrainer: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let specialty: String
    let clubName: String
    let rating: String
    let imageName: String
    let slots: [String]

    enum CodingKeys: String, CodingKey {
        case id, name, specialty, rating, slots
        case clubName = "club_name"
        case imageName = "image_name"
    }
}

struct PTSessionBooking: Identifiable, Hashable, Codable {
    let id: String
    let sessionCode: String
    let trainerID: String
    let trainerName: String
    let clubName: String
    let slotLabel: String
    let focusGoal: String
    var status: String // SCHEDULED | COMPLETED
    var rating: Int?

    enum CodingKeys: String, CodingKey {
        case id, status, rating
        case sessionCode = "session_code"
        case trainerID = "trainer_id"
        case trainerName = "trainer_name"
        case clubName = "club_name"
        case slotLabel = "slot_label"
        case focusGoal = "focus_goal"
    }
}

struct CheckInRecord: Identifiable, Codable {
    let id: String
    let clubID: String
    let clubName: String
    let checkedInAt: String
    let autoCheckedInClasses: [String]?

    enum CodingKeys: String, CodingKey {
        case id
        case clubID = "club_id"
        case clubName = "club_name"
        case checkedInAt = "checked_in_at"
        case autoCheckedInClasses = "auto_checked_in_classes"
    }
}

struct AppNotification: Identifiable, Codable {
    let id: String
    let title: String
    let body: String
    let category: String
    let timestamp: String
    var unread: Bool
}

enum FitXData {
    static let categories: [WorkoutCategory] = [
        .init(id: "all", name: "All Class", imageName: "cat_all", subtitle: "All 24/7 Programs"),
        .init(id: "pilatex", name: "Pilatex", imageName: "workout_pilates", subtitle: "Pilates Reformer"),
        .init(id: "lesmills", name: "Les Mills", imageName: "workout_strength", subtitle: "BODYPUMP & RPM"),
        .init(id: "combat", name: "Muay Thai", imageName: "workout_muaythai", subtitle: "Muay Thai & Boxing"),
        .init(id: "cycling", name: "HYROX", imageName: "workout_cardio", subtitle: "RPM & Conditioning"),
        .init(id: "yoga", name: "Yoga & TRX", imageName: "workout_yoga", subtitle: "Core & Mobility"),
        .init(id: "cardio", name: "Zumba", imageName: "cat_all", subtitle: "Zumba & Aerobik")
    ]

    static let featured: [FeaturedWorkout] = [
        .init(
            id: "bodypump", title: "Les Mills BODYPUMP", category: "lesmills", level: "Advanced",
            minutes: 45, kcal: 420, score: "4.9", studio: "X Studio • Bintaro",
            instructor: "Coach Raka", scheduleLabel: "Today, 18:30 WIB", capacity: 24, bookedCount: 18,
            creditCost: 0, spotLabel: "", totalSpots: 0, takenSpots: [],
            clubID: "bintaro", imageName: "workout_strength",
            summary: "Full-body barbell class with high-rep light-to-moderate weights for lean strength.",
            isBooked: true,
            booking: BookingTicket(
                bookingCode: "BK-FITX-8A2C", classID: "bodypump", slotLabel: "Today, 18:30 WIB",
                spotNumber: nil, status: "CONFIRMED", waitlistPosition: nil, checkedInAt: nil,
                coachRating: nil, coachReview: nil, cancelPolicy: "Gratis batal maks. H-2 jam sebelum kelas"
            )
        ),
        .init(
            id: "pilatex", title: "Pilates Reformer", category: "pilatex", level: "All Levels",
            minutes: 50, kcal: 260, score: "5.0", studio: "Pilatex Studio • Bintaro",
            instructor: "Coach Clara", scheduleLabel: "Today, 19:00 WIB", capacity: 12, bookedCount: 7,
            creditCost: 1, spotLabel: "Reformer", totalSpots: 12, takenSpots: [1, 2, 4, 6, 7, 9, 11],
            clubID: "bintaro", imageName: "workout_pilates",
            summary: "Signature Pilatex reformer beds focusing on deep core control, posture, and mobility.",
            isBooked: false, booking: nil
        ),
        .init(
            id: "muaythai", title: "Muay Thai & Boxing", category: "combat", level: "High Energy",
            minutes: 50, kcal: 560, score: "4.9", studio: "X Studio • Fatmawati",
            instructor: "Coach Bima", scheduleLabel: "Today, 19:30 WIB", capacity: 20, bookedCount: 15,
            creditCost: 0, spotLabel: "", totalSpots: 0, takenSpots: [],
            clubID: "fatmawati", imageName: "workout_muaythai",
            summary: "Pad work, heavy-bag combos, and explosive conditioning inspired by Muay Thai & Boxing.",
            isBooked: false, booking: nil
        ),
        .init(
            id: "hyrox", title: "HYROX & RPM Burn", category: "cycling", level: "High Energy",
            minutes: 40, kcal: 510, score: "4.8", studio: "Cycling Studio • 24/7",
            instructor: "Coach Nadia", scheduleLabel: "Today, 20:00 WIB", capacity: 16, bookedCount: 10,
            creditCost: 0, spotLabel: "Bike", totalSpots: 16, takenSpots: [1, 2, 3, 5, 6, 8, 10, 12, 14, 15],
            clubID: "bandung", imageName: "workout_cardio",
            summary: "High-intensity RPM spin climbs paired with functional HYROX race conditioning.",
            isBooked: false, booking: nil
        ),
        .init(
            id: "yoga-trx", title: "Yoga & TRX Core", category: "yoga", level: "All Levels",
            minutes: 45, kcal: 310, score: "4.9", studio: "X Studio • Tebet",
            instructor: "Coach Sinta", scheduleLabel: "Tomorrow, 07:30 WIB", capacity: 18, bookedCount: 11,
            creditCost: 0, spotLabel: "", totalSpots: 0, takenSpots: [],
            clubID: "tebet", imageName: "workout_yoga",
            summary: "Suspension TRX stability combined with breath-driven Vinyasa Yoga flow.",
            isBooked: false, booking: nil
        ),
        .init(
            id: "zumba", title: "Zumba & Aerobik", category: "cardio", level: "Fun Cardio",
            minutes: 45, kcal: 460, score: "4.8", studio: "X Studio • Grogol",
            instructor: "Coach Dini", scheduleLabel: "Today, 19:15 WIB", capacity: 20, bookedCount: 20,
            creditCost: 0, spotLabel: "", totalSpots: 0, takenSpots: [],
            clubID: "grogol", imageName: "cat_all",
            summary: "High-energy dance cardio blending Latin Zumba rhythms and classic aerobik intervals.",
            isBooked: false, booking: nil
        )
    ]

    static let activeWorkouts: [ActiveWorkout] = [
        .init(id: "upper", tag: "Gym Floor • 90+ Machines", title: "Shoulder & Back", minutes: 34, sets: 12, progress: 0.80, imageName: "workout_strength"),
        .init(id: "chest", tag: "Gym Floor • Heavy Bag", title: "Muay Thai Pad Drill", minutes: 28, sets: 10, progress: 0.60, imageName: "workout_muaythai"),
        .init(id: "legs", tag: "Gym Floor • Squat Rack", title: "Leg Day Power", minutes: 42, sets: 14, progress: 0.15, imageName: "workout_cardio"),
        .init(id: "core", tag: "Recovery • Mat & Sauna", title: "Core & Sauna Reset", minutes: 25, sets: 8, progress: 0.45, imageName: "workout_yoga")
    ]

    static let stepCountBars: [CGFloat] = [
        0.04, 0.03, 0.03, 0.02, 0.04, 0.08, 0.25, 0.52,
        0.38, 0.62, 0.78, 0.44, 0.30, 0.68, 0.95, 0.72,
        0.55, 0.85, 0.60, 0.40, 0.22, 0.12, 0.06, 0.04
    ]

    static let stepDistanceBars: [CGFloat] = [
        0.03, 0.02, 0.02, 0.03, 0.05, 0.10, 0.28, 0.45,
        0.35, 0.58, 0.82, 0.40, 0.26, 0.64, 0.90, 0.66,
        0.50, 0.78, 0.52, 0.34, 0.18, 0.10, 0.05, 0.03
    ]

    static let weeklyRecords: [DailyRecord] = [
        .init(id: "sun", day: "Sun", kcal: 420, normalizedHeight: 0.48),
        .init(id: "mon", day: "Mon", kcal: 540, normalizedHeight: 0.62),
        .init(id: "tue", day: "Tue", kcal: 390, normalizedHeight: 0.44),
        .init(id: "wed", day: "Wed", kcal: 615, normalizedHeight: 0.71),
        .init(id: "thu", day: "Thu", kcal: 485, normalizedHeight: 0.56),
        .init(id: "fri", day: "Fri", kcal: 590, normalizedHeight: 0.68),
        .init(id: "sat", day: "Sat", kcal: 763, normalizedHeight: 0.90)
    ]

    static let clubs: [FitXClub] = [
        .init(id: "bintaro", name: "FITX Bintaro", city: "Tangerang Selatan", address: "Bintaro Sektor 9, Jl. Titihan Permata Kav No. 8", latitude: -6.2778, longitude: 106.7124, is24H: true, crowdLevel: "Moderate", perks: ["24/7", "Sauna & Ice Bath", "Pilatex", "Les Mills"]),
        .init(id: "bandung", name: "FITX Bandung", city: "Bandung", address: "Jl. Surya Sumantri, Sukawarna, Sukajadi", latitude: -6.8856, longitude: 107.5812, is24H: true, crowdLevel: "Quiet", perks: ["24/7", "90+ Machines", "Cycling Studio", "Free Towel"]),
        .init(id: "fatmawati", name: "FITX Fatmawati", city: "Jakarta Selatan", address: "Jl. RS. Fatmawati Raya No. 36, Cilandak", latitude: -6.2923, longitude: 106.7963, is24H: true, crowdLevel: "Active", perks: ["24/7", "Sauna", "X Studio", "Hot Shower"]),
        .init(id: "grogol", name: "FITX Grogol", city: "Jakarta Barat", address: "Jl. Daan Mogot No. 50, Jelambar", latitude: -6.1656, longitude: 106.7876, is24H: true, crowdLevel: "Moderate", perks: ["24/7", "90+ Machines", "HYROX Zone", "Lockers"]),
        .init(id: "tebet", name: "FITX Tebet", city: "Jakarta Selatan", address: "Jl. Tebet Raya No. 22, Tebet", latitude: -6.2297, longitude: 106.8510, is24H: true, crowdLevel: "Quiet", perks: ["24/7", "Les Mills", "Sauna", "Free Towel"]),
        .init(id: "meruya", name: "FITX Meruya", city: "Jakarta Barat", address: "Jl. Srengseng Raya, Kembangan", latitude: -6.2089, longitude: 106.7528, is24H: true, crowdLevel: "Quiet", perks: ["24/7", "90+ Machines", "X Studio"]),
        .init(id: "ciputat", name: "FITX Ciputat", city: "Tangerang Selatan", address: "Jl. Ir H. Juanda No. 68, Ciputat Timur", latitude: -6.3065, longitude: 106.7568, is24H: true, crowdLevel: "Quiet", perks: ["24/7", "Cycling Studio", "Hot Shower"]),
        .init(id: "serpong", name: "FITX Serpong", city: "Tangerang", address: "Jl. Raya Serpong, Pakulonan", latitude: -6.2442, longitude: 106.6525, is24H: true, crowdLevel: "Moderate", perks: ["24/7", "Pilatex", "Sauna & Ice Bath"]),
        .init(id: "cibubur", name: "FITX Cibubur", city: "Bekasi", address: "Jl. Alternatif Cibubur, Jatisampurna", latitude: -6.3735, longitude: 106.9154, is24H: true, crowdLevel: "Quiet", perks: ["24/7", "90+ Machines", "Les Mills", "Barbershop"]),
        .init(id: "bogor", name: "FITX Bogor", city: "Bogor", address: "Jl. Raya Pajajaran, Bogor Tengah", latitude: -6.5971, longitude: 106.8060, is24H: true, crowdLevel: "Moderate", perks: ["24/7", "Sauna & Ice Bath", "X Studio", "Nail Art"])
    ]

    static let trainers: [PersonalTrainer] = [
        .init(id: "pt-raka", name: "Coach Raka", specialty: "Strength & Hypertrophy • CSCS", clubName: "FITX Bintaro", rating: "4.9", imageName: "workout_strength", slots: ["Today, 17:00 WIB", "Tomorrow, 08:00 WIB", "Tomorrow, 18:30 WIB"]),
        .init(id: "pt-clara", name: "Coach Clara", specialty: "Reformer Pilates & Posture Rehab", clubName: "FITX Bintaro", rating: "5.0", imageName: "workout_pilates", slots: ["Today, 16:00 WIB", "Tomorrow, 09:30 WIB", "Tomorrow, 17:30 WIB"]),
        .init(id: "pt-bima", name: "Coach Bima", specialty: "Muay Thai, Boxing & Fat Loss", clubName: "FITX Fatmawati", rating: "4.9", imageName: "workout_muaythai", slots: ["Today, 18:00 WIB", "Tomorrow, 10:00 WIB", "Tomorrow, 19:30 WIB"]),
        .init(id: "pt-nadia", name: "Coach Nadia", specialty: "HYROX Race Prep & Endurance", clubName: "FITX Bandung", rating: "4.8", imageName: "workout_cardio", slots: ["Today, 19:00 WIB", "Tomorrow, 07:00 WIB", "Tomorrow, 18:00 WIB"])
    ]

    static let plans: [MembershipPlan] = [
        .init(id: "allclub-1m", name: "X-Squad All-Club 24/7", tagline: "Akses seluruh 10 cabang FITX 24 jam", durationDays: 30, priceIDR: 249000, popular: true, highlights: ["Akses 24/7 All-Club", "90+ Mesin Internasional", "Gratis Handuk, Sauna & Ice Bath", "1.000+ Kelas X Studio / bulan"]),
        .init(id: "allclub-3m", name: "X-Squad Quarterly", tagline: "Hemat Rp 78.000 untuk 3 bulan", durationDays: 90, priceIDR: 669000, popular: false, highlights: ["Semua benefit All-Club 24/7", "+2 Sesi Personal Trainer (PT)", "+2 Bonus Kredit Pilatex"]),
        .init(id: "pilatex-10", name: "Pilatex Reformer 10-Pack", tagline: "10 kredit kelas Pilates Reformer", durationDays: 90, priceIDR: 1450000, popular: false, highlights: ["+10 Kredit Pilates Reformer", "Pilih nomor bed Reformer favorit", "Gratis Grip Socks X-Squad"]),
        .init(id: "pt-5pack", name: "Personal Trainer 5-Pack", tagline: "5 sesi 1-on-1 Coaching + Body Scan", durationDays: 60, priceIDR: 1750000, popular: false, highlights: ["+5 Sesi PT 1-on-1 (60 menit)", "InBody Composition Analysis", "Program latihan personal di app"])
    ]

    static let notifications: [AppNotification] = [
        .init(id: "n1", title: "Check-In Kelas Dibuka (H-30m)", body: "Les Mills BODYPUMP pukul 18:30 WIB di X Studio Bintaro. Check-in sebelum H+5m agar kursi tidak dilepas.", category: "class", timestamp: "10m ago", unread: true),
        .init(id: "n2", title: "3 Kredit Pilatex Reformer Aktif", body: "Pilih nomor bed Reformer favoritmu langsung saat booking kelas Pilatex.", category: "promo", timestamp: "2h ago", unread: true),
        .init(id: "n3", title: "24/7 All-Club Pass Aktif", body: "Tunjukkan QR Dinamis 60 detik di turnstile cabang FITX mana pun.", category: "access", timestamp: "Yesterday", unread: false)
    ]
}
