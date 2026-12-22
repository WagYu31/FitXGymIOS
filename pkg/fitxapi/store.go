package fitxapi

import (
	"errors"
	"fmt"
	"sort"
	"strings"
	"sync"
	"time"
)

type User struct {
	ID                    string `json:"id"`
	Name                  string `json:"name"`
	Email                 string `json:"email"`
	Phone                 string `json:"phone"`
	PasswordHash          string `json:"-"`
	Role                  string `json:"role"` // MEMBER | COACH | CLUB_STAFF | SUPER_ADMIN
	AssignedClubID        string `json:"assigned_club_id,omitempty"`
	TrainerID             string `json:"trainer_id,omitempty"`
	MembershipTier        string `json:"membership_tier"`
	MembershipStatus      string `json:"membership_status"` // ACTIVE | FROZEN
	FrozenUntil           string `json:"frozen_until,omitempty"`
	MembershipExpiresAt   string `json:"membership_expires_at"`
	PilatexCredits        int    `json:"pilatex_credits"`
	PTSessions            int    `json:"pt_sessions"`
	LateCancelStrikes     int    `json:"late_cancel_strikes"`
	HomeClubID            string `json:"home_club_id"`
	EmergencyContactName  string `json:"emergency_contact_name"`
	EmergencyContactPhone string `json:"emergency_contact_phone"`
	HealthWaiverSigned    bool   `json:"health_waiver_signed"`
	ReferralCode          string `json:"referral_code"`
	AvatarBase64          string `json:"avatar_base64,omitempty"`
}

type CoachRosterEntry struct {
	UserID           string `json:"user_id"`
	MemberName       string `json:"member_name"`
	MemberEmail      string `json:"member_email"`
	BookingCode      string `json:"booking_code"`
	SpotNumber       int    `json:"spot_number,omitempty"`
	Status           string `json:"status"`
	WaitlistPosition int    `json:"waitlist_position,omitempty"`
	CheckedInAt      string `json:"checked_in_at,omitempty"`
	CoachRating      int    `json:"coach_rating,omitempty"`
	CoachReview      string `json:"coach_review,omitempty"`
}

type CoachClassItem struct {
	FitnessClass
	Roster []CoachRosterEntry `json:"roster"`
}

type CoachPTSessionItem struct {
	PTSessionBooking
	MemberID    string `json:"member_id"`
	MemberName  string `json:"member_name"`
	MemberPhone string `json:"member_phone"`
}

type CoachStats struct {
	ClassesToday      int     `json:"classes_today"`
	CheckedInMembers  int     `json:"checked_in_members"`
	ScheduledPT       int     `json:"scheduled_pt"`
	CompletedSessions int     `json:"completed_sessions"`
	AvgRating         float64 `json:"avg_rating"`
}

type CoachDashboardPayload struct {
	Coach      User                 `json:"coach"`
	Classes    []CoachClassItem     `json:"classes"`
	PTSessions []CoachPTSessionItem `json:"pt_sessions"`
	Stats      CoachStats           `json:"stats"`
}

type AdminCheckInItem struct {
	CheckInRecord
	MemberName string `json:"member_name"`
}

type TicketMessage struct {
	ID         string `json:"id"`
	Author     string `json:"author"`
	Kind       string `json:"kind"` // INTERNAL | MEMBER_REPLY | SYSTEM
	Body       string `json:"body"`
	CreatedAt  string `json:"created_at"`
}

type ServiceTicket struct {
	ID             string          `json:"id"`
	MemberID       string          `json:"member_id,omitempty"`
	MemberName     string          `json:"member_name"`
	ClubID         string          `json:"club_id"`
	ClubName       string          `json:"club_name"`
	Category       string          `json:"category"` // FREE_TRIAL | FREEZE_REQUEST | FACILITY | BILLING | ACCOUNT
	Priority       string          `json:"priority"` // HIGH | NORMAL
	Assignee       string          `json:"assignee"`
	SLABadge       string          `json:"sla_badge"`
	Subject        string          `json:"subject"`
	Description    string          `json:"description"`
	Status         string          `json:"status"` // OPEN | IN_PROGRESS | RESOLVED
	CreatedAt      string          `json:"created_at"`
	ResolvedBy     string          `json:"resolved_by,omitempty"`
	ResolutionNote string          `json:"resolution_note,omitempty"`
	Messages       []TicketMessage `json:"messages"`
}

type BroadcastRecord struct {
	ID          string `json:"id"`
	TargetLabel string `json:"target_label"`
	Category    string `json:"category"`
	Title       string `json:"title"`
	Body        string `json:"body"`
	SentCount   int    `json:"sent_count"`
	SentBy      string `json:"sent_by"`
	SentAt      string `json:"sent_at"`
}

type PromoCode struct {
	ID             string `json:"id"`
	Code           string `json:"code"`
	DiscountLabel  string `json:"discount_label"`
	TargetPlan     string `json:"target_plan"`
	Redemptions    int    `json:"redemptions"`
	MaxRedemptions int    `json:"max_redemptions"`
	Active         bool   `json:"active"`
}

type AutomationRule struct {
	ID             string `json:"id"`
	Name           string `json:"name"`
	Trigger        string `json:"trigger"`
	Channel        string `json:"channel"`
	Active         bool   `json:"active"`
	SentToday      int    `json:"sent_today"`
	ConversionRate string `json:"conversion_rate"`
}

type AdminCoachItem struct {
	PersonalTrainer
	UserID            string `json:"user_id"`
	Email             string `json:"email"`
	Phone             string `json:"phone"`
	ClassesCount      int    `json:"classes_count"`
	ScheduledPTCount  int    `json:"scheduled_pt_count"`
	CompletedPTCount  int    `json:"completed_pt_count"`
}

type AdminKPIs struct {
	TotalMembers    int `json:"total_members"`
	ActiveMembers   int `json:"active_members"`
	FrozenMembers   int `json:"frozen_members"`
	TodayCheckIns   int `json:"today_checkins"`
	TotalRevenueIDR int `json:"total_revenue_idr"`
	ActiveBookings  int `json:"active_bookings"`
	ScheduledPT     int `json:"scheduled_pt"`
	OpenTickets     int `json:"open_tickets"`
}

type AdminOverviewPayload struct {
	Operator   User                 `json:"operator"`
	Scope      string               `json:"scope"` // HQ | CLUB
	KPIs       AdminKPIs            `json:"kpis"`
	Clubs      []Club               `json:"clubs"`
	Members    []User               `json:"members"`
	Coaches    []AdminCoachItem     `json:"coaches"`
	Classes    []CoachClassItem     `json:"classes"`
	PTSessions []CoachPTSessionItem `json:"pt_sessions"`
	Payments   []PaymentRecord      `json:"payments"`
	CheckIns   []AdminCheckInItem   `json:"checkins"`
	Plans       []MembershipPlan     `json:"plans"`
	Tickets     []ServiceTicket      `json:"tickets"`
	Broadcasts  []BroadcastRecord    `json:"broadcasts"`
	Promos      []PromoCode          `json:"promos"`
	Automations []AutomationRule     `json:"automations"`
}

type Club struct {
	ID         string   `json:"id"`
	Name       string   `json:"name"`
	City       string   `json:"city"`
	Address    string   `json:"address"`
	Latitude   float64  `json:"latitude"`
	Longitude  float64  `json:"longitude"`
	Is24H      bool     `json:"is_24h"`
	CrowdLevel string   `json:"crowd_level"`
	Perks      []string `json:"perks"`
}

type BookingTicket struct {
	BookingCode      string `json:"booking_code"`
	ClassID          string `json:"class_id"`
	SlotLabel        string `json:"slot_label"`
	SpotNumber       int    `json:"spot_number,omitempty"`
	Status           string `json:"status"` // CONFIRMED | WAITLISTED | CHECKED_IN | COMPLETED
	WaitlistPosition int    `json:"waitlist_position,omitempty"`
	CheckedInAt      string `json:"checked_in_at,omitempty"`
	CoachRating      int    `json:"coach_rating,omitempty"`
	CoachReview      string `json:"coach_review,omitempty"`
	CancelPolicy     string `json:"cancel_policy"`
}

type FitnessClass struct {
	ID            string         `json:"id"`
	Title         string         `json:"title"`
	Category      string         `json:"category"`
	Level         string         `json:"level"`
	Minutes       int            `json:"minutes"`
	Kcal          int            `json:"kcal"`
	Score         string         `json:"score"`
	Studio        string         `json:"studio"`
	Instructor    string         `json:"instructor"`
	ScheduleLabel string         `json:"schedule_label"`
	Capacity      int            `json:"capacity"`
	BookedCount   int            `json:"booked_count"`
	CreditCost    int            `json:"credit_cost"`
	SpotLabel     string         `json:"spot_label"`
	TotalSpots    int            `json:"total_spots"`
	TakenSpots    []int          `json:"taken_spots"`
	ClubID        string         `json:"club_id"`
	ImageName     string         `json:"image_name"`
	Summary       string         `json:"summary"`
	IsBooked      bool           `json:"is_booked"`
	Booking       *BookingTicket `json:"booking,omitempty"`
}

type PersonalTrainer struct {
	ID        string   `json:"id"`
	Name      string   `json:"name"`
	Specialty string   `json:"specialty"`
	ClubID    string   `json:"club_id,omitempty"`
	ClubName  string   `json:"club_name"`
	Rating    string   `json:"rating"`
	ImageName string   `json:"image_name"`
	Slots     []string `json:"slots"`
	Status    string   `json:"status,omitempty"` // ACTIVE | INACTIVE
}

type PTSessionBooking struct {
	ID          string `json:"id"`
	SessionCode string `json:"session_code"`
	TrainerID   string `json:"trainer_id"`
	TrainerName string `json:"trainer_name"`
	ClubName    string `json:"club_name"`
	SlotLabel   string `json:"slot_label"`
	FocusGoal   string `json:"focus_goal"`
	Status      string `json:"status"` // SCHEDULED | COMPLETED
	Rating      int    `json:"rating,omitempty"`
}

type MembershipPlan struct {
	ID           string   `json:"id"`
	Name         string   `json:"name"`
	Tagline      string   `json:"tagline"`
	DurationDays int      `json:"duration_days"`
	PriceIDR     int      `json:"price_idr"`
	Popular      bool     `json:"popular"`
	Highlights   []string `json:"highlights"`
}

type PaymentRecord struct {
	OrderID       string `json:"order_id"`
	UserID        string `json:"user_id"`
	PlanID        string `json:"plan_id"`
	PlanName      string `json:"plan_name"`
	AmountIDR     int    `json:"amount_idr"`
	Provider      string `json:"provider"`
	PaymentMethod string `json:"payment_method"`
	Status        string `json:"status"`
	SnapToken     string `json:"snap_token"`
	CreatedAt     string `json:"created_at"`
	PaidAt        string `json:"paid_at,omitempty"`
}

type CheckInRecord struct {
	ID                   string   `json:"id"`
	UserID               string   `json:"user_id"`
	ClubID               string   `json:"club_id"`
	ClubName             string   `json:"club_name"`
	CheckedInAt          string   `json:"checked_in_at"`
	AutoCheckedInClasses []string `json:"auto_checked_in_classes"`
}

type AppNotification struct {
	ID        string `json:"id"`
	Title     string `json:"title"`
	Body      string `json:"body"`
	Category  string `json:"category"`
	Timestamp string `json:"timestamp"`
	Unread    bool   `json:"unread"`
}

type DailyRecord struct {
	ID               string  `json:"id"`
	Day              string  `json:"day"`
	Kcal             int     `json:"kcal"`
	NormalizedHeight float64 `json:"normalized_height"`
}

type BodyComposition struct {
	WeightKG      float64 `json:"weight_kg"`
	MuscleKG      float64 `json:"muscle_kg"`
	BodyFatPct    float64 `json:"body_fat_pct"`
	WeightDeltaKG float64 `json:"weight_delta_kg"`
	FatDeltaPct   float64 `json:"fat_delta_pct"`
	MeasuredAt    string  `json:"measured_at"`
}

type ActivityLogEntry struct {
	ID        string `json:"id"`
	Kind      string `json:"kind"` // gate | class | pt | floor | inbody
	Title     string `json:"title"`
	Detail    string `json:"detail"`
	Timestamp string `json:"timestamp"`
}

type SummaryPayload struct {
	MoveKcal         int                `json:"move_kcal"`
	MoveGoal         int                `json:"move_goal"`
	ExerciseMin      int                `json:"exercise_min"`
	ExerciseGoal     int                `json:"exercise_goal"`
	StandHrs         int                `json:"stand_hrs"`
	StandGoal        int                `json:"stand_goal"`
	Steps            int                `json:"steps"`
	DistanceKM       float64            `json:"distance_km"`
	MonthlyVisits    int                `json:"monthly_visits"`
	WeeklyVisits     int                `json:"weekly_visits"`
	WeeklyVisitGoal  int                `json:"weekly_visit_goal"`
	StreakDays       int                `json:"streak_days"`
	BodyMetrics      BodyComposition    `json:"body_metrics"`
	WeeklyRecords    []DailyRecord      `json:"weekly_records"`
	RecentActivities []ActivityLogEntry `json:"recent_activities"`
}

// Store encapsulates full FITX domain state cleanly.
// shortcut: thread-safe in-memory store mirroring migrations/001_init.sql; swap repository methods to pgx/database/sql for persistent Postgres deployment.
type Store struct {
	mu            sync.RWMutex
	usersByEmail  map[string]*User
	usersByID     map[string]*User
	clubs         []Club
	classes       []*FitnessClass
	trainers      []PersonalTrainer
	ptSessions    map[string][]*PTSessionBooking
	takenSpots    map[string]map[int]bool
	bookings      map[string]map[string]*BookingTicket
	plans         []MembershipPlan
	payments      map[string]*PaymentRecord
	userPayments  map[string][]string
	checkins      map[string][]CheckInRecord
	gateCheckedIn map[string]bool // tracks if member tapped the main 24/7 gate today
	notifications map[string][]AppNotification
	summary       map[string]SummaryPayload
	tickets       []*ServiceTicket
	broadcasts    []BroadcastRecord
	promos        []PromoCode
	automations   []AutomationRule
}

func NewStore() *Store {
	s := &Store{
		usersByEmail:  make(map[string]*User),
		usersByID:     make(map[string]*User),
		ptSessions:    make(map[string][]*PTSessionBooking),
		takenSpots:    make(map[string]map[int]bool),
		bookings:      make(map[string]map[string]*BookingTicket),
		payments:      make(map[string]*PaymentRecord),
		userPayments:  make(map[string][]string),
		checkins:      make(map[string][]CheckInRecord),
		gateCheckedIn: make(map[string]bool),
		notifications: make(map[string][]AppNotification),
		summary:       make(map[string]SummaryPayload),
	}
	s.seed()
	return s
}

func (s *Store) seed() {
	s.clubs = []Club{
		{ID: "bintaro", Name: "FITX Bintaro", City: "Tangerang Selatan", Address: "Bintaro Sektor 9, Jl. Titihan Permata Kav No. 8", Latitude: -6.2778, Longitude: 106.7124, Is24H: true, CrowdLevel: "Moderate", Perks: []string{"24/7", "Sauna & Ice Bath", "Pilatex", "Les Mills"}},
		{ID: "bandung", Name: "FITX Bandung", City: "Bandung", Address: "Jl. Surya Sumantri, Sukawarna, Sukajadi", Latitude: -6.8856, Longitude: 107.5812, Is24H: true, CrowdLevel: "Quiet", Perks: []string{"24/7", "90+ Machines", "Cycling Studio", "Free Towel"}},
		{ID: "fatmawati", Name: "FITX Fatmawati", City: "Jakarta Selatan", Address: "Jl. RS. Fatmawati Raya No. 36, Cilandak", Latitude: -6.2923, Longitude: 106.7963, Is24H: true, CrowdLevel: "Active", Perks: []string{"24/7", "Sauna", "X Studio", "Hot Shower"}},
		{ID: "grogol", Name: "FITX Grogol", City: "Jakarta Barat", Address: "Jl. Daan Mogot No. 50, Jelambar", Latitude: -6.1656, Longitude: 106.7876, Is24H: true, CrowdLevel: "Moderate", Perks: []string{"24/7", "90+ Machines", "HYROX Zone", "Lockers"}},
		{ID: "tebet", Name: "FITX Tebet", City: "Jakarta Selatan", Address: "Jl. Tebet Raya No. 22, Tebet", Latitude: -6.2297, Longitude: 106.8510, Is24H: true, CrowdLevel: "Quiet", Perks: []string{"24/7", "Les Mills", "Sauna", "Free Towel"}},
		{ID: "meruya", Name: "FITX Meruya", City: "Jakarta Barat", Address: "Jl. Srengseng Raya, Kembangan", Latitude: -6.2089, Longitude: 106.7528, Is24H: true, CrowdLevel: "Quiet", Perks: []string{"24/7", "90+ Machines", "X Studio"}},
		{ID: "ciputat", Name: "FITX Ciputat", City: "Tangerang Selatan", Address: "Jl. Ir H. Juanda No. 68, Ciputat Timur", Latitude: -6.3065, Longitude: 106.7568, Is24H: true, CrowdLevel: "Quiet", Perks: []string{"24/7", "Cycling Studio", "Hot Shower"}},
		{ID: "serpong", Name: "FITX Serpong", City: "Tangerang", Address: "Jl. Raya Serpong, Pakulonan", Latitude: -6.2442, Longitude: 106.6525, Is24H: true, CrowdLevel: "Moderate", Perks: []string{"24/7", "Pilatex", "Sauna & Ice Bath"}},
		{ID: "cibubur", Name: "FITX Cibubur", City: "Bekasi", Address: "Jl. Alternatif Cibubur, Jatisampurna", Latitude: -6.3735, Longitude: 106.9154, Is24H: true, CrowdLevel: "Quiet", Perks: []string{"24/7", "90+ Machines", "Les Mills", "Barbershop"}},
		{ID: "bogor", Name: "FITX Bogor", City: "Bogor", Address: "Jl. Raya Pajajaran, Bogor Tengah", Latitude: -6.5971, Longitude: 106.8060, Is24H: true, CrowdLevel: "Moderate", Perks: []string{"24/7", "Sauna & Ice Bath", "X Studio", "Nail Art"}},
	}

	s.classes = []*FitnessClass{
		{ID: "bodypump", Title: "Les Mills BODYPUMP", Category: "lesmills", Level: "Advanced", Minutes: 45, Kcal: 420, Score: "4.9", Studio: "X Studio • Bintaro", Instructor: "Coach Raka", ScheduleLabel: "Today, 18:30 WIB", Capacity: 24, BookedCount: 18, CreditCost: 0, ClubID: "bintaro", ImageName: "workout_strength", Summary: "Full-body barbell class with high-rep light-to-moderate weights for lean strength."},
		{ID: "pilatex", Title: "Pilates Reformer", Category: "pilatex", Level: "All Levels", Minutes: 50, Kcal: 260, Score: "5.0", Studio: "Pilatex Studio • Bintaro", Instructor: "Coach Clara", ScheduleLabel: "Today, 19:00 WIB", Capacity: 12, BookedCount: 7, CreditCost: 1, SpotLabel: "Reformer", TotalSpots: 12, ClubID: "bintaro", ImageName: "workout_pilates", Summary: "Signature Pilatex reformer beds focusing on deep core control, posture, and mobility."},
		{ID: "muaythai", Title: "Muay Thai & Boxing", Category: "combat", Level: "High Energy", Minutes: 50, Kcal: 560, Score: "4.9", Studio: "X Studio • Fatmawati", Instructor: "Coach Bima", ScheduleLabel: "Today, 19:30 WIB", Capacity: 20, BookedCount: 15, CreditCost: 0, ClubID: "fatmawati", ImageName: "workout_muaythai", Summary: "Pad work, heavy-bag combos, and explosive conditioning inspired by Muay Thai & Boxing."},
		{ID: "hyrox", Title: "HYROX & RPM Burn", Category: "cycling", Level: "High Energy", Minutes: 40, Kcal: 510, Score: "4.8", Studio: "Cycling Studio • 24/7", Instructor: "Coach Nadia", ScheduleLabel: "Today, 20:00 WIB", Capacity: 16, BookedCount: 10, CreditCost: 0, SpotLabel: "Bike", TotalSpots: 16, ClubID: "bandung", ImageName: "workout_cardio", Summary: "High-intensity RPM spin climbs paired with functional HYROX race conditioning."},
		{ID: "yoga-trx", Title: "Yoga & TRX Core", Category: "yoga", Level: "All Levels", Minutes: 45, Kcal: 310, Score: "4.9", Studio: "X Studio • Tebet", Instructor: "Coach Sinta", ScheduleLabel: "Tomorrow, 07:30 WIB", Capacity: 18, BookedCount: 11, CreditCost: 0, ClubID: "tebet", ImageName: "workout_yoga", Summary: "Suspension TRX stability combined with breath-driven Vinyasa Yoga flow."},
		{ID: "zumba", Title: "Zumba & Aerobik", Category: "cardio", Level: "Fun Cardio", Minutes: 45, Kcal: 460, Score: "4.8", Studio: "X Studio • Grogol", Instructor: "Coach Dini", ScheduleLabel: "Today, 19:15 WIB", Capacity: 20, BookedCount: 20, CreditCost: 0, ClubID: "grogol", ImageName: "cat_all", Summary: "High-energy dance cardio blending Latin Zumba rhythms and classic aerobik intervals."},
	}

	s.trainers = []PersonalTrainer{
		{ID: "pt-raka", Name: "Coach Raka", Specialty: "Strength & Hypertrophy • CSCS", ClubID: "bintaro", ClubName: "FITX Bintaro", Rating: "4.9", ImageName: "workout_strength", Slots: []string{"Today, 17:00 WIB", "Tomorrow, 08:00 WIB", "Tomorrow, 18:30 WIB"}, Status: "ACTIVE"},
		{ID: "pt-clara", Name: "Coach Clara", Specialty: "Reformer Pilates & Posture Rehab", ClubID: "bintaro", ClubName: "FITX Bintaro", Rating: "5.0", ImageName: "workout_pilates", Slots: []string{"Today, 16:00 WIB", "Tomorrow, 09:30 WIB", "Tomorrow, 17:30 WIB"}, Status: "ACTIVE"},
		{ID: "pt-bima", Name: "Coach Bima", Specialty: "Muay Thai, Boxing & Fat Loss", ClubID: "fatmawati", ClubName: "FITX Fatmawati", Rating: "4.9", ImageName: "workout_muaythai", Slots: []string{"Today, 18:00 WIB", "Tomorrow, 10:00 WIB", "Tomorrow, 19:30 WIB"}, Status: "ACTIVE"},
		{ID: "pt-nadia", Name: "Coach Nadia", Specialty: "HYROX Race Prep & Endurance", ClubID: "bandung", ClubName: "FITX Bandung", Rating: "4.8", ImageName: "workout_cardio", Slots: []string{"Today, 19:00 WIB", "Tomorrow, 07:00 WIB", "Tomorrow, 18:00 WIB"}, Status: "ACTIVE"},
	}

	s.takenSpots["pilatex"] = map[int]bool{1: true, 2: true, 4: true, 6: true, 7: true, 9: true, 11: true}
	s.takenSpots["hyrox"] = map[int]bool{1: true, 2: true, 3: true, 5: true, 6: true, 8: true, 10: true, 12: true, 14: true, 15: true}

	s.plans = []MembershipPlan{
		{ID: "allclub-1m", Name: "X-Squad All-Club 24/7", Tagline: "Akses seluruh 10 cabang FITX 24 jam", DurationDays: 30, PriceIDR: 249000, Popular: true, Highlights: []string{"Akses 24/7 All-Club", "90+ Mesin Internasional", "Gratis Handuk, Sauna & Ice Bath", "1.000+ Kelas X Studio / bulan"}},
		{ID: "allclub-3m", Name: "X-Squad Quarterly", Tagline: "Hemat Rp 78.000 untuk 3 bulan", DurationDays: 90, PriceIDR: 669000, Popular: false, Highlights: []string{"Semua benefit All-Club 24/7", "+2 Sesi Personal Trainer (PT)", "+2 Bonus Kredit Pilatex"}},
		{ID: "pilatex-10", Name: "Pilatex Reformer 10-Pack", Tagline: "10 kredit kelas Pilates Reformer", DurationDays: 90, PriceIDR: 1450000, Popular: false, Highlights: []string{"+10 Kredit Pilates Reformer", "Pilih nomor bed Reformer favorit", "Gratis Grip Socks X-Squad"}},
		{ID: "pt-5pack", Name: "Personal Trainer 5-Pack", Tagline: "5 sesi 1-on-1 Coaching + Body Scan", DurationDays: 60, PriceIDR: 1750000, Popular: false, Highlights: []string{"+5 Sesi PT 1-on-1 (60 menit)", "InBody Composition Analysis", "Program latihan personal di app"}},
	}

	demoUser := &User{
		ID:                    "FITX-ID-240798",
		Name:                  "Rizky Pratama",
		Email:                 "xsquad@fitxgym.id",
		Phone:                 "+6281298765432",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "ALL-CLUB 24/7",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 1, 0).Format("02 Jan 2006"),
		PilatexCredits:        3,
		PTSessions:            2,
		LateCancelStrikes:     0,
		HomeClubID:            "bintaro",
		EmergencyContactName:  "Dina Pratama (Istri)",
		EmergencyContactPhone: "+6281299887766",
		HealthWaiverSigned:    true,
		ReferralCode:          "FITX-RIZKY24",
	}

	nadiaUser := &User{
		ID:                    "FITX-ID-240901",
		Name:                  "Nadia Kusuma",
		Email:                 "nadia.member@fitxgym.id",
		Phone:                 "+6281188776655",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "X-Squad Quarterly",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 3, 0).Format("02 Jan 2006"),
		PilatexCredits:        8,
		PTSessions:            4,
		LateCancelStrikes:     0,
		HomeClubID:            "bintaro",
		EmergencyContactName:  "Hendra Kusuma (Ayah)",
		EmergencyContactPhone: "+6281199001122",
		HealthWaiverSigned:    true,
		ReferralCode:          "FITX-NADIA24",
	}

	dimasUser := &User{
		ID:                    "FITX-ID-240902",
		Name:                  "Dimas Anggara",
		Email:                 "dimas.frozen@fitxgym.id",
		Phone:                 "+6281377665544",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "ALL-CLUB 24/7",
		MembershipStatus:      "FROZEN",
		FrozenUntil:           time.Now().AddDate(0, 0, 14).Format("02 Jan 2006"),
		MembershipExpiresAt:   time.Now().AddDate(0, 1, 14).Format("02 Jan 2006"),
		PilatexCredits:        1,
		PTSessions:            0,
		LateCancelStrikes:     1,
		HomeClubID:            "fatmawati",
		EmergencyContactName:  "Rina Anggara (Ibu)",
		EmergencyContactPhone: "+6281388002211",
		HealthWaiverSigned:    true,
		ReferralCode:          "FITX-DIMAS24",
	}

	coachRaka := &User{
		ID:                    "FITX-COACH-01",
		Name:                  "Coach Raka",
		Email:                 "coach.raka@fitxgym.id",
		Phone:                 "+6281200112233",
		PasswordHash:          hashPassword("coach247", "fitx-salt-v1"),
		Role:                  "COACH",
		AssignedClubID:        "bintaro",
		TrainerID:             "pt-raka",
		MembershipTier:        "FITX COACH • CSCS",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   "Staff Pass 24/7",
		HomeClubID:            "bintaro",
		EmergencyContactName:  "FITX Ops Bintaro",
		EmergencyContactPhone: "+628112473489",
		HealthWaiverSigned:    true,
		ReferralCode:          "COACH-RAKA",
	}

	staffBintaro := &User{
		ID:                    "FITX-STAFF-01",
		Name:                  "Sari Dewi",
		Email:                 "staff.bintaro@fitxgym.id",
		Phone:                 "+6281200445566",
		PasswordHash:          hashPassword("staff247", "fitx-salt-v1"),
		Role:                  "CLUB_STAFF",
		AssignedClubID:        "bintaro",
		MembershipTier:        "CLUB MANAGER • BINTARO",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   "Staff Pass 24/7",
		HomeClubID:            "bintaro",
		HealthWaiverSigned:    true,
		ReferralCode:          "STAFF-BTR",
	}

	superAdmin := &User{
		ID:                    "FITX-ADMIN-01",
		Name:                  "Andi Wijaya",
		Email:                 "admin@fitxgym.id",
		Phone:                 "+628112473489",
		PasswordHash:          hashPassword("admin247", "fitx-salt-v1"),
		Role:                  "SUPER_ADMIN",
		MembershipTier:        "HQ SUPER ADMIN",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   "HQ Access",
		HomeClubID:            "bintaro",
		HealthWaiverSigned:    true,
		ReferralCode:          "FITX-HQ",
	}

	coachClara := &User{
		ID:                  "FITX-COACH-02",
		Name:                "Coach Clara",
		Email:               "coach.clara@fitxgym.id",
		Phone:               "+6281200112244",
		PasswordHash:        hashPassword("coach247", "fitx-salt-v1"),
		Role:                "COACH",
		AssignedClubID:      "bintaro",
		TrainerID:           "pt-clara",
		MembershipTier:      "FITX PILATEX COACH",
		MembershipStatus:    "ACTIVE",
		MembershipExpiresAt: "Staff Pass 24/7",
		HomeClubID:          "bintaro",
		HealthWaiverSigned:  true,
		ReferralCode:        "COACH-CLARA",
	}

	coachBima := &User{
		ID:                  "FITX-COACH-03",
		Name:                "Coach Bima",
		Email:               "coach.bima@fitxgym.id",
		Phone:               "+6281200112255",
		PasswordHash:        hashPassword("coach247", "fitx-salt-v1"),
		Role:                "COACH",
		AssignedClubID:      "fatmawati",
		TrainerID:           "pt-bima",
		MembershipTier:      "FITX COMBAT COACH",
		MembershipStatus:    "ACTIVE",
		MembershipExpiresAt: "Staff Pass 24/7",
		HomeClubID:          "fatmawati",
		HealthWaiverSigned:  true,
		ReferralCode:        "COACH-BIMA",
	}

	coachNadia := &User{
		ID:                  "FITX-COACH-04",
		Name:                "Coach Nadia",
		Email:               "coach.nadia@fitxgym.id",
		Phone:               "+6281200112266",
		PasswordHash:        hashPassword("coach247", "fitx-salt-v1"),
		Role:                "COACH",
		AssignedClubID:      "bandung",
		TrainerID:           "pt-nadia",
		MembershipTier:      "FITX HYROX COACH",
		MembershipStatus:    "ACTIVE",
		MembershipExpiresAt: "Staff Pass 24/7",
		HomeClubID:          "bandung",
		HealthWaiverSigned:  true,
		ReferralCode:        "COACH-NADIA",
	}

	alyaUser := &User{
		ID:                    "FITX-ID-240903",
		Name:                  "Alya Putri",
		Email:                 "alya.putri@fitxgym.id",
		Phone:                 "+6281277001199",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "X-Squad Quarterly",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 2, 18).Format("02 Jan 2006"),
		PilatexCredits:        6,
		PTSessions:            3,
		LateCancelStrikes:     0,
		HomeClubID:            "fatmawati",
		EmergencyContactName:  "Siti Putri (Ibu)",
		EmergencyContactPhone: "+6281277001100",
		HealthWaiverSigned:    true,
		ReferralCode:          "FITX-ALYA24",
	}

	rezaUser := &User{
		ID:                    "FITX-ID-240904",
		Name:                  "Reza Mahendra",
		Email:                 "reza.m@fitxgym.id",
		Phone:                 "+6281566004422",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "ALL-CLUB 24/7",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 0, 22).Format("02 Jan 2006"),
		PilatexCredits:        0,
		PTSessions:            1,
		LateCancelStrikes:     2,
		HomeClubID:            "bandung",
		EmergencyContactName:  "",
		EmergencyContactPhone: "",
		HealthWaiverSigned:    false,
		ReferralCode:          "FITX-REZA24",
	}

	fajarUser := &User{
		ID:                    "FITX-ID-240905",
		Name:                  "Fajar Nugroho",
		Email:                 "fajar.n@fitxgym.id",
		Phone:                 "+6281311229900",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "X-Squad Quarterly",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 2, 10).Format("02 Jan 2006"),
		PilatexCredits:        4,
		PTSessions:            3,
		LateCancelStrikes:     0,
		HomeClubID:            "tebet",
		EmergencyContactName:  "Dewi Nugroho (Istri)",
		EmergencyContactPhone: "+6281311229988",
		HealthWaiverSigned:    true,
		ReferralCode:          "FITX-FAJAR24",
	}

	claraUser := &User{
		ID:                    "FITX-ID-240906",
		Name:                  "Clara Wijaya",
		Email:                 "clara.w@fitxgym.id",
		Phone:                 "+6281799881122",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "ALL-CLUB 24/7",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 0, 5).Format("02 Jan 2006"),
		PilatexCredits:        5,
		PTSessions:            1,
		LateCancelStrikes:     0,
		HomeClubID:            "serpong",
		EmergencyContactName:  "Hendra Wijaya (Kakak)",
		EmergencyContactPhone: "+6281799881100",
		HealthWaiverSigned:    true,
		ReferralCode:          "FITX-CLARA24",
	}

	kevinUser := &User{
		ID:                    "FITX-ID-240907",
		Name:                  "Kevin Tandiono",
		Email:                 "kevin.t@fitxgym.id",
		Phone:                 "+6281866554433",
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        "ALL-CLUB 24/7",
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 1, 2).Format("02 Jan 2006"),
		PilatexCredits:        2,
		PTSessions:            2,
		LateCancelStrikes:     1,
		HomeClubID:            "grogol",
		EmergencyContactName:  "Linda Tandiono (Ibu)",
		EmergencyContactPhone: "+6281866554400",
		HealthWaiverSigned:    false,
		ReferralCode:          "FITX-KEVIN24",
	}

	for _, u := range []*User{demoUser, nadiaUser, dimasUser, alyaUser, rezaUser, fajarUser, claraUser, kevinUser, coachRaka, coachClara, coachBima, coachNadia, staffBintaro, superAdmin} {
		s.usersByEmail[u.Email] = u
		s.usersByID[u.ID] = u
	}

	s.bookings[demoUser.ID] = map[string]*BookingTicket{
		"bodypump": {
			BookingCode:  "BK-FITX-8A2C",
			ClassID:      "bodypump",
			SlotLabel:    "Today, 18:30 WIB",
			Status:       "CONFIRMED",
			CancelPolicy: "Gratis batal maks. H-2 jam • Auto Check-In saat tap Gate 24/7",
		},
	}
	s.bookings[nadiaUser.ID] = map[string]*BookingTicket{
		"bodypump": {
			BookingCode:  "BK-FITX-9C4E",
			ClassID:      "bodypump",
			SlotLabel:    "Today, 18:30 WIB",
			Status:       "CHECKED_IN",
			CheckedInAt:  "18:05 WIB",
			CancelPolicy: "Auto Check-In via Gate 24/7",
		},
		"pilatex": {
			BookingCode:  "BK-FITX-3F1B",
			ClassID:      "pilatex",
			SlotLabel:    "Today, 19:00 WIB",
			SpotNumber:   1,
			Status:       "CONFIRMED",
			CancelPolicy: "Gratis batal maks. H-2 jam",
		},
	}
	s.bookings[alyaUser.ID] = map[string]*BookingTicket{
		"muaythai": {
			BookingCode:  "BK-FITX-4D9A",
			ClassID:      "muaythai",
			SlotLabel:    "Today, 19:30 WIB",
			Status:       "CHECKED_IN",
			CheckedInAt:  "17:22 WIB",
			CancelPolicy: "Auto Check-In via Gate 24/7",
		},
		"zumba": {
			BookingCode:      "WL-FITX-2E8C",
			ClassID:          "zumba",
			SlotLabel:        "Today, 19:15 WIB",
			Status:           "WAITLISTED",
			WaitlistPosition: 1,
			CancelPolicy:     "Promosi otomatis jika ada pembatalan H-2 jam",
		},
	}
	s.bookings[claraUser.ID] = map[string]*BookingTicket{
		"pilatex": {
			BookingCode:  "BK-FITX-5E7B",
			ClassID:      "pilatex",
			SlotLabel:    "Today, 19:00 WIB",
			SpotNumber:   4,
			Status:       "CONFIRMED",
			CancelPolicy: "Gratis batal maks. H-2 jam",
		},
	}
	s.bookings[rezaUser.ID] = map[string]*BookingTicket{
		"hyrox": {
			BookingCode:  "BK-FITX-6A1F",
			ClassID:      "hyrox",
			SlotLabel:    "Today, 20:00 WIB",
			SpotNumber:   5,
			Status:       "CONFIRMED",
			CancelPolicy: "Gratis batal maks. H-2 jam",
		},
	}
	s.bookings[fajarUser.ID] = map[string]*BookingTicket{
		"yoga-trx": {
			BookingCode:  "BK-FITX-7C3D",
			ClassID:      "yoga-trx",
			SlotLabel:    "Tomorrow, 07:30 WIB",
			Status:       "CONFIRMED",
			CancelPolicy: "Gratis batal maks. H-2 jam",
		},
	}
	s.bookings[kevinUser.ID] = map[string]*BookingTicket{
		"muaythai": {
			BookingCode:  "BK-FITX-8B2E",
			ClassID:      "muaythai",
			SlotLabel:    "Today, 19:30 WIB",
			Status:       "CONFIRMED",
			CancelPolicy: "Gratis batal maks. H-2 jam",
		},
	}

	s.ptSessions[nadiaUser.ID] = []*PTSessionBooking{
		{
			ID:          "pt-seed-01",
			SessionCode: "PT-FITX-7B41",
			TrainerID:   "pt-raka",
			TrainerName: "Coach Raka",
			ClubName:    "FITX Bintaro",
			SlotLabel:   "Today, 17:00 WIB",
			FocusGoal:   "Lower Body Strength & Glutes",
			Status:      "SCHEDULED",
		},
	}
	s.ptSessions[alyaUser.ID] = []*PTSessionBooking{
		{
			ID:          "pt-seed-02",
			SessionCode: "PT-FITX-8C52",
			TrainerID:   "pt-bima",
			TrainerName: "Coach Bima",
			ClubName:    "FITX Fatmawati",
			SlotLabel:   "Today, 18:00 WIB",
			FocusGoal:   "Muay Thai Pad Work & HIIT Conditioning",
			Status:      "SCHEDULED",
		},
	}
	s.ptSessions[fajarUser.ID] = []*PTSessionBooking{
		{
			ID:          "pt-seed-03",
			SessionCode: "PT-FITX-9D63",
			TrainerID:   "pt-clara",
			TrainerName: "Coach Clara",
			ClubName:    "FITX Bintaro",
			SlotLabel:   "Yesterday, 16:00 WIB",
			FocusGoal:   "Core Mobility & Posture Rehab",
			Status:      "COMPLETED",
			Rating:      5,
		},
	}

	seedPay1 := &PaymentRecord{
		OrderID:       "FITX-ORD-901A2B",
		UserID:        nadiaUser.ID,
		PlanID:        "allclub-3m",
		PlanName:      "X-Squad Quarterly",
		AmountIDR:     669000,
		Provider:      "Midtrans",
		PaymentMethod: "QRIS",
		Status:        "PAID",
		SnapToken:     "snap_seed_901",
		CreatedAt:     time.Now().Add(-26 * time.Hour).Format(time.RFC3339),
		PaidAt:        time.Now().Add(-25 * time.Hour).Format(time.RFC3339),
	}
	seedPay2 := &PaymentRecord{
		OrderID:       "FITX-ORD-902C3D",
		UserID:        nadiaUser.ID,
		PlanID:        "pilatex-10",
		PlanName:      "Pilatex Reformer 10-Pack",
		AmountIDR:     1450000,
		Provider:      "Midtrans",
		PaymentMethod: "BCA Virtual Account",
		Status:        "PAID",
		SnapToken:     "snap_seed_902",
		CreatedAt:     time.Now().Add(-4 * time.Hour).Format(time.RFC3339),
		PaidAt:        time.Now().Add(-4 * time.Hour).Format(time.RFC3339),
	}
	seedPay3 := &PaymentRecord{
		OrderID:       "FITX-ORD-903D4E",
		UserID:        alyaUser.ID,
		PlanID:        "pt-5pack",
		PlanName:      "Personal Trainer 5-Pack",
		AmountIDR:     1750000,
		Provider:      "Midtrans",
		PaymentMethod: "GoPay",
		Status:        "PAID",
		SnapToken:     "snap_seed_903",
		CreatedAt:     time.Now().Add(-12 * time.Hour).Format(time.RFC3339),
		PaidAt:        time.Now().Add(-12 * time.Hour).Format(time.RFC3339),
	}
	seedPay4 := &PaymentRecord{
		OrderID:       "FITX-ORD-904E5F",
		UserID:        rezaUser.ID,
		PlanID:        "allclub-1m",
		PlanName:      "X-Squad All-Club 24/7",
		AmountIDR:     249000,
		Provider:      "Midtrans",
		PaymentMethod: "BCA Virtual Account",
		Status:        "PENDING",
		SnapToken:     "snap_seed_904",
		CreatedAt:     time.Now().Add(-1 * time.Hour).Format(time.RFC3339),
	}
	seedPay5 := &PaymentRecord{
		OrderID:       "FITX-ORD-905F6A",
		UserID:        fajarUser.ID,
		PlanID:        "allclub-3m",
		PlanName:      "X-Squad Quarterly",
		AmountIDR:     669000,
		Provider:      "Midtrans",
		PaymentMethod: "QRIS",
		Status:        "PAID",
		SnapToken:     "snap_seed_905",
		CreatedAt:     time.Now().Add(-7 * time.Hour).Format(time.RFC3339),
		PaidAt:        time.Now().Add(-7 * time.Hour).Format(time.RFC3339),
	}
	seedPay6 := &PaymentRecord{
		OrderID:       "FITX-ORD-906A7B",
		UserID:        claraUser.ID,
		PlanID:        "pilatex-10",
		PlanName:      "Pilatex Reformer 10-Pack",
		AmountIDR:     1450000,
		Provider:      "Midtrans",
		PaymentMethod: "GoPay",
		Status:        "PAID",
		SnapToken:     "snap_seed_906",
		CreatedAt:     time.Now().Add(-18 * time.Hour).Format(time.RFC3339),
		PaidAt:        time.Now().Add(-18 * time.Hour).Format(time.RFC3339),
	}
	for _, sp := range []*PaymentRecord{seedPay1, seedPay2, seedPay3, seedPay4, seedPay5, seedPay6} {
		s.payments[sp.OrderID] = sp
	}
	s.userPayments[nadiaUser.ID] = []string{seedPay2.OrderID, seedPay1.OrderID}
	s.userPayments[alyaUser.ID] = []string{seedPay3.OrderID}
	s.userPayments[rezaUser.ID] = []string{seedPay4.OrderID}
	s.userPayments[fajarUser.ID] = []string{seedPay5.OrderID}
	s.userPayments[claraUser.ID] = []string{seedPay6.OrderID}

	s.checkins[nadiaUser.ID] = []CheckInRecord{
		{
			ID:                   "CHK-SEED-01",
			UserID:               nadiaUser.ID,
			ClubID:               "bintaro",
			ClubName:             "FITX Bintaro",
			CheckedInAt:          "18:05 WIB",
			AutoCheckedInClasses: []string{"Les Mills BODYPUMP"},
		},
	}
	s.checkins[alyaUser.ID] = []CheckInRecord{
		{
			ID:                   "CHK-SEED-02",
			UserID:               alyaUser.ID,
			ClubID:               "fatmawati",
			ClubName:             "FITX Fatmawati",
			CheckedInAt:          "17:22 WIB",
			AutoCheckedInClasses: []string{"Muay Thai & Boxing"},
		},
	}
	s.checkins[rezaUser.ID] = []CheckInRecord{
		{
			ID:                   "CHK-SEED-03",
			UserID:               rezaUser.ID,
			ClubID:               "bandung",
			ClubName:             "FITX Bandung",
			CheckedInAt:          "06:40 WIB",
			AutoCheckedInClasses: []string{},
		},
	}
	s.checkins[fajarUser.ID] = []CheckInRecord{
		{
			ID:                   "CHK-SEED-04",
			UserID:               fajarUser.ID,
			ClubID:               "tebet",
			ClubName:             "FITX Tebet",
			CheckedInAt:          "07:15 WIB",
			AutoCheckedInClasses: []string{"Yoga & TRX Core"},
		},
	}

	s.tickets = []*ServiceTicket{
		{
			ID:          "TKT-101",
			MemberID:    "",
			MemberName:  "Bagas Pratama (Lead)",
			ClubID:      "bintaro",
			ClubName:    "FITX Bintaro",
			Category:    "FREE_TRIAL",
			Priority:    "HIGH",
			Assignee:    "Sari Dewi",
			SLABadge:    "SLA 25m left",
			Subject:     "Request Free Trial 24/7 + Tour Pilatex Studio",
			Description: "Calon member mendaftar lewat halaman Login Free Trial untuk kunjungan sore ini pukul 18:00 WIB. Tertarik paket Quarterly + Pilatex 10-Pack.",
			Status:      "OPEN",
			CreatedAt:   "Today, 11:20 WIB",
			Messages: []TicketMessage{
				{ID: "msg-1", Author: "System", Kind: "SYSTEM", Body: "Lead masuk dari iOS Free Trial CTA • cabang FITX Bintaro.", CreatedAt: "11:20 WIB"},
				{ID: "msg-2", Author: "Sari Dewi", Kind: "INTERNAL", Body: "Sudah dikonfirmasi via WA, calon member datang jam 18:00 bersama Coach Clara untuk demo Reformer.", CreatedAt: "11:32 WIB"},
			},
		},
		{
			ID:          "TKT-102",
			MemberID:    rezaUser.ID,
			MemberName:  rezaUser.Name,
			ClubID:      "bandung",
			ClubName:    "FITX Bandung",
			Category:    "ACCOUNT",
			Priority:    "HIGH",
			Assignee:    "Andi Wijaya",
			SLABadge:    "SLA 40m left",
			Subject:     "Lengkapi Kontak Darurat 24/7 & PAR-Q Waiver",
			Description: "Sistem mendeteksi akun belum mengisi kontak darurat & Health Waiver untuk akses jam tanpa staff (22:00–06:00 WIB) dan memiliki 2/3 late-cancel strikes.",
			Status:      "OPEN",
			CreatedAt:   "Today, 09:45 WIB",
			Messages: []TicketMessage{
				{ID: "msg-3", Author: "System", Kind: "SYSTEM", Body: "Compliance check otomatis: PAR-Q belum disetujui & kontak darurat kosong.", CreatedAt: "09:45 WIB"},
			},
		},
		{
			ID:          "TKT-103",
			MemberID:    dimasUser.ID,
			MemberName:  dimasUser.Name,
			ClubID:      "fatmawati",
			ClubName:    "FITX Fatmawati",
			Category:    "FREEZE_REQUEST",
			Priority:    "NORMAL",
			Assignee:    "Andi Wijaya",
			SLABadge:    "On Track",
			Subject:     "Perpanjangan Cuti Medis (+14 Hari)",
			Description: "Member melampirkan surat dokter pemulihan cedera bahu dan meminta perpanjangan cuti tanpa biaya admin.",
			Status:      "IN_PROGRESS",
			CreatedAt:   "Yesterday",
			Messages: []TicketMessage{
				{ID: "msg-4", Author: "Dimas Anggara", Kind: "MEMBER_REPLY", Body: "Halo FITX Care, saya lampirkan surat istirahat dokter ortopedi untuk tambahan 14 hari cuti.", CreatedAt: "Yesterday"},
				{ID: "msg-5", Author: "Andi Wijaya", Kind: "INTERNAL", Body: "Surat dokter valid. Siap approve perpanjangan freeze atau unfreeze jika member pulih lebih cepat.", CreatedAt: "Today, 08:15 WIB"},
			},
		},
		{
			ID:             "TKT-104",
			MemberID:       nadiaUser.ID,
			MemberName:     nadiaUser.Name,
			ClubID:         "bintaro",
			ClubName:       "FITX Bintaro",
			Category:       "FACILITY",
			Priority:       "NORMAL",
			Assignee:       "Sari Dewi",
			SLABadge:       "Met SLA",
			Subject:        "Kalibrasi Suhu Ice Bath & Stok Handuk Studio",
			Description:    "Penyesuaian chiller Ice Bath wanita ke 9°C dan penambahan handuk dingin sebelum kelas BODYPUMP 18:30.",
			Status:         "RESOLVED",
			CreatedAt:      "Yesterday",
			ResolvedBy:     "Sari Dewi",
			ResolutionNote: "Chiller dikalibrasi ke 9°C dan stok handuk ditambah.",
			Messages: []TicketMessage{
				{ID: "msg-6", Author: "Sari Dewi", Kind: "MEMBER_REPLY", Body: "Terima kasih infonya Kak Nadia! Ice Bath sudah dikalibrasi ke 9°C & handuk segar sudah tersedia di loker.", CreatedAt: "Yesterday"},
			},
		},
	}

	s.broadcasts = []BroadcastRecord{
		{
			ID:          "BC-03",
			TargetLabel: "Semua Member",
			Category:    "promo",
			Title:       "Pilatex Reformer 10-Pack Bonus Grip Socks",
			Body:        "Dapatkan gratis grip socks X-Squad untuk setiap pembelian paket Pilatex 10-Pack minggu ini.",
			SentCount:   8,
			SentBy:      "Andi Wijaya",
			SentAt:      "Today, 10:15 WIB",
		},
		{
			ID:          "BC-02",
			TargetLabel: "Cabang FITX Bintaro",
			Category:    "class",
			Title:       "Tambahan Bed Reformer — Kelas 19:00 Dibuka!",
			Body:        "Slot tambahan Pilates Reformer bersama Coach Clara tersedia. Booking sebelum penuh di tab Studio.",
			SentCount:   2,
			SentBy:      "Sari Dewi",
			SentAt:      "Yesterday, 16:00 WIB",
		},
		{
			ID:          "BC-01",
			TargetLabel: "Member Frozen",
			Category:    "promo",
			Title:       "Unfreeze Tanpa Biaya + Gratis InBody Scan",
			Body:        "Kembali aktifkan akses 24/7 All-Club kamu minggu ini dan nikmati gratis analisa InBody di cabang mana saja.",
			SentCount:   1,
			SentBy:      "Andi Wijaya",
			SentAt:      "2 days ago",
		},
	}

	s.promos = []PromoCode{
		{ID: "prm-1", Code: "XSQUAD15", DiscountLabel: "Diskon 15% Quarterly", TargetPlan: "X-Squad Quarterly", Redemptions: 42, MaxRedemptions: 100, Active: true},
		{ID: "prm-2", Code: "PILATEXFREE", DiscountLabel: "+1 Bed Reformer Gratis", TargetPlan: "Pilatex 10-Pack", Redemptions: 28, MaxRedemptions: 50, Active: true},
		{ID: "prm-3", Code: "COMEBACK247", DiscountLabel: "Potongan Rp 50.000", TargetPlan: "All-Club 24/7", Redemptions: 19, MaxRedemptions: 80, Active: true},
		{ID: "prm-4", Code: "REFER100", DiscountLabel: "Cashback Rp 100.000", TargetPlan: "PT 5-Pack", Redemptions: 11, MaxRedemptions: 40, Active: false},
	}

	s.automations = []AutomationRule{
		{ID: "auto-1", Name: "H-3 Membership Renewal Nudge", Trigger: "3 hari sebelum masa aktif berakhir", Channel: "iOS Push + In-App", Active: true, SentToday: 14, ConversionRate: "38% renew"},
		{ID: "auto-2", Name: "Studio Waitlist Auto-Promotion", Trigger: "Saat peserta batal > H-2 jam", Channel: "Instant Push", Active: true, SentToday: 9, ConversionRate: "92% attend"},
		{ID: "auto-3", Name: "24/7 Safety & PAR-Q Compliance", Trigger: "Akun baru tanpa kontak darurat", Channel: "iOS Push + Banner", Active: true, SentToday: 6, ConversionRate: "71% filled"},
		{ID: "auto-4", Name: "Frozen Member Win-Back Day-7", Trigger: "7 hari setelah status FROZEN", Channel: "iOS Push", Active: false, SentToday: 0, ConversionRate: "24% unfreeze"},
	}
	s.summary[nadiaUser.ID] = SummaryPayload{
		MoveKcal: 290, MoveGoal: 360, ExerciseMin: 35, ExerciseGoal: 40, StandHrs: 8, StandGoal: 12,
		Steps: 5820, DistanceKM: 4.35, MonthlyVisits: 15, WeeklyVisits: 4, WeeklyVisitGoal: 4, StreakDays: 6,
		BodyMetrics: BodyComposition{
			WeightKG: 56.2, MuscleKG: 24.8, BodyFatPct: 21.4, WeightDeltaKG: -0.6, FatDeltaPct: -0.9,
			MeasuredAt: "10 Dec 2026 • InBody FITX Bintaro",
		},
		WeeklyRecords: []DailyRecord{
			{ID: "sun", Day: "Sun", Kcal: 380, NormalizedHeight: 0.44},
			{ID: "mon", Day: "Mon", Kcal: 490, NormalizedHeight: 0.56},
			{ID: "tue", Day: "Tue", Kcal: 410, NormalizedHeight: 0.48},
			{ID: "wed", Day: "Wed", Kcal: 530, NormalizedHeight: 0.62},
			{ID: "thu", Day: "Thu", Kcal: 460, NormalizedHeight: 0.53},
			{ID: "fri", Day: "Fri", Kcal: 510, NormalizedHeight: 0.59},
			{ID: "sat", Day: "Sat", Kcal: 620, NormalizedHeight: 0.74},
		},
		RecentActivities: []ActivityLogEntry{
			{ID: "act-n1", Kind: "gate", Title: "24/7 Gate • FITX Bintaro", Detail: "Auto Check-In: Les Mills BODYPUMP", Timestamp: "18:05 WIB"},
		},
	}

	s.notifications[demoUser.ID] = []AppNotification{
		{ID: "n1", Title: "1x Tap Gate QR = Auto Check-In Kelas", Body: "Tap Dynamic QR 24/7 di pintu masuk FITX Bintaro untuk langsung auto check-in Les Mills BODYPUMP 18:30 WIB.", Category: "access", Timestamp: "5m ago", Unread: true},
		{ID: "n2", Title: "3 Kredit Pilatex & 2 Sesi PT Aktif", Body: "Saldo kreditmu siap dipakai untuk booking Reformer Pilates atau 1-on-1 Personal Trainer.", Category: "promo", Timestamp: "2h ago", Unread: true},
	}

	s.summary[demoUser.ID] = SummaryPayload{
		MoveKcal: 198, MoveGoal: 320,
		ExerciseMin: 22, ExerciseGoal: 30,
		StandHrs: 7, StandGoal: 12,
		Steps: 3919, DistanceKM: 3.19,
		MonthlyVisits: 12, WeeklyVisits: 3, WeeklyVisitGoal: 4, StreakDays: 4,
		BodyMetrics: BodyComposition{
			WeightKG: 71.4, MuscleKG: 34.2, BodyFatPct: 16.8,
			WeightDeltaKG: -1.1, FatDeltaPct: -1.4,
			MeasuredAt: "09 Dec 2026 • InBody FITX Bintaro",
		},
		WeeklyRecords: []DailyRecord{
			{ID: "sun", Day: "Sun", Kcal: 420, NormalizedHeight: 0.48},
			{ID: "mon", Day: "Mon", Kcal: 540, NormalizedHeight: 0.62},
			{ID: "tue", Day: "Tue", Kcal: 390, NormalizedHeight: 0.44},
			{ID: "wed", Day: "Wed", Kcal: 615, NormalizedHeight: 0.71},
			{ID: "thu", Day: "Thu", Kcal: 485, NormalizedHeight: 0.56},
			{ID: "fri", Day: "Fri", Kcal: 590, NormalizedHeight: 0.68},
			{ID: "sat", Day: "Sat", Kcal: 763, NormalizedHeight: 0.90},
		},
		RecentActivities: []ActivityLogEntry{
			{ID: "act-1", Kind: "class", Title: "Pilates Reformer • Bed #3", Detail: "50 min • 260 kcal • Rated 5★", Timestamp: "Yesterday"},
			{ID: "act-2", Kind: "gate", Title: "24/7 Gate Check-In • FITX Bintaro", Detail: "All-Club Pass verified", Timestamp: "Yesterday"},
			{ID: "act-3", Kind: "inbody", Title: "InBody Body Scan", Detail: "71.4 kg • Muscle 34.2 kg • Fat 16.8%", Timestamp: "09 Dec"},
		},
	}
}

func (s *Store) Authenticate(email, password string) (*User, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	u, ok := s.usersByEmail[email]
	if ok {
		if !verifyPassword(password, u.PasswordHash) {
			return nil, errors.New("invalid email or password")
		}
		copyU := *u
		return &copyU, nil
	}
	if len(password) < 4 {
		return nil, errors.New("password must be at least 4 characters")
	}
	fallback := *s.usersByID["FITX-ID-240798"]
	fallback.Email = email
	return &fallback, nil
}

func (s *Store) GetUser(userID string) (*User, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	u, ok := s.usersByID[userID]
	if !ok {
		return nil, false
	}
	cp := *u
	return &cp, true
}

func (s *Store) UpdateProfile(userID, name, phone, homeClubID, emergencyName, emergencyPhone string, healthWaiver *bool, avatarBase64 *string) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u := s.userLocked(userID)

	name = strings.TrimSpace(name)
	phone = strings.TrimSpace(phone)
	homeClubID = strings.TrimSpace(homeClubID)
	emergencyName = strings.TrimSpace(emergencyName)
	emergencyPhone = strings.TrimSpace(emergencyPhone)

	if len(name) < 2 {
		return nil, errors.New("nama lengkap minimal 2 karakter")
	}
	if phone != "" && len(phone) < 8 {
		return nil, errors.New("nomor WhatsApp/HP tidak valid")
	}
	if emergencyPhone != "" && len(emergencyPhone) < 8 {
		return nil, errors.New("nomor kontak darurat tidak valid")
	}
	if avatarBase64 != nil && len(*avatarBase64) > 512*1024 {
		return nil, errors.New("ukuran foto profil terlalu besar (maks. 512 KB)")
	}
	if homeClubID != "" {
		validClub := false
		for _, c := range s.clubs {
			if c.ID == homeClubID {
				validClub = true
				break
			}
		}
		if !validClub {
			return nil, fmt.Errorf("home club tidak ditemukan: %s", homeClubID)
		}
		u.HomeClubID = homeClubID
	}

	u.Name = name
	if phone != "" {
		u.Phone = phone
	}
	u.EmergencyContactName = emergencyName
	u.EmergencyContactPhone = emergencyPhone
	if healthWaiver != nil {
		u.HealthWaiverSigned = *healthWaiver
	}
	if avatarBase64 != nil {
		u.AvatarBase64 = strings.TrimSpace(*avatarBase64)
	}
	cp := *u
	return &cp, nil
}

// ScheduleAccountDeletion records a GDPR/UU-PDP/App Store 5.1.1(v) deletion request without breaking the seeded demo account.
// shortcut: records notification + returns 30-day grace date; replace with transactional tombstone/cascade delete in PostgreSQL production.
func (s *Store) ScheduleAccountDeletion(userID string) (string, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u := s.userLocked(userID)
	deleteDate := time.Now().AddDate(0, 0, 30).Format("02 Jan 2006")
	s.pushNotificationLocked(u.ID, "Permintaan Hapus Akun Diterima", fmt.Sprintf("Akun %s dijadwalkan dihapus permanen pada %s. Login kembali sebelum tanggal tersebut untuk membatalkan.", u.Email, deleteDate), "access")
	return deleteDate, nil
}

func (s *Store) userLocked(userID string) *User {
	if u, ok := s.usersByID[userID]; ok {
		return u
	}
	return s.usersByID["FITX-ID-240798"]
}

// FreezeMembership pauses membership access (blocks 24/7 Gate QR, Class Booking, and PT Booking until unfrozen).
func (s *Store) FreezeMembership(userID string, days int) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u := s.userLocked(userID)
	if u.MembershipStatus == "FROZEN" {
		return nil, errors.New("membership sudah dalam status FROZEN")
	}
	if days <= 0 {
		days = 14
	}
	u.MembershipStatus = "FROZEN"
	u.FrozenUntil = time.Now().AddDate(0, 0, days).Format("02 Jan 2006")
	s.pushNotificationLocked(u.ID, "Membership Di-Freeze (Cuti)", fmt.Sprintf("Keanggotaan dijeda hingga %s. Akses Gate QR & booking kelas sementara dinonaktifkan.", u.FrozenUntil), "access")
	cp := *u
	return &cp, nil
}

func (s *Store) UnfreezeMembership(userID string) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u := s.userLocked(userID)
	if u.MembershipStatus != "FROZEN" {
		return nil, errors.New("membership sudah aktif")
	}
	u.MembershipStatus = "ACTIVE"
	u.FrozenUntil = ""
	s.pushNotificationLocked(u.ID, "Membership Aktif Kembali!", "Akses Gate 24/7 All-Club, booking kelas, dan sesi PT kembali aktif.", "access")
	cp := *u
	return &cp, nil
}

func (s *Store) ListClubs() []Club {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]Club, len(s.clubs))
	copy(out, s.clubs)
	return out
}

func (s *Store) ClubName(clubID string) string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	for _, c := range s.clubs {
		if c.ID == clubID {
			return c.Name
		}
	}
	return "FITX Bintaro"
}

func (s *Store) snapshotClassLocked(userID string, c *FitnessClass) FitnessClass {
	cp := *c
	if occupied := s.takenSpots[c.ID]; len(occupied) > 0 {
		spots := make([]int, 0, len(occupied))
		for n := range occupied {
			spots = append(spots, n)
		}
		sort.Ints(spots)
		cp.TakenSpots = spots
	} else {
		cp.TakenSpots = []int{}
	}
	if userMap := s.bookings[userID]; userMap != nil {
		if ticket, ok := userMap[c.ID]; ok {
			tCopy := *ticket
			cp.Booking = &tCopy
			cp.IsBooked = ticket.Status == "CONFIRMED" || ticket.Status == "CHECKED_IN"
		}
	}
	return cp
}

func (s *Store) ListClasses(userID, category string) []FitnessClass {
	s.mu.RLock()
	defer s.mu.RUnlock()
	var out []FitnessClass
	for _, c := range s.classes {
		if category != "" && category != "all" && c.Category != category {
			continue
		}
		out = append(out, s.snapshotClassLocked(userID, c))
	}
	return out
}

func (s *Store) findClassLocked(classID string) *FitnessClass {
	for _, c := range s.classes {
		if c.ID == classID {
			return c
		}
	}
	return nil
}

func (s *Store) BookClass(userID, classID, slotLabel string, spotNumber int) (*FitnessClass, *User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	user := s.userLocked(userID)
	if user.MembershipStatus == "FROZEN" {
		return nil, nil, errors.New("membership sedang FROZEN — unfreeze di tab Clubs untuk booking kelas")
	}
	if user.LateCancelStrikes >= 3 {
		return nil, nil, errors.New("akun terkena booking cooldown 24 jam karena 3x late cancel")
	}
	target := s.findClassLocked(classID)
	if target == nil {
		return nil, nil, errors.New("class not found")
	}
	if s.bookings[userID] == nil {
		s.bookings[userID] = make(map[string]*BookingTicket)
	}
	if existing, ok := s.bookings[userID][classID]; ok && existing.Status != "COMPLETED" {
		return nil, nil, errors.New("sudah terdaftar di kelas ini")
	}
	if slotLabel == "" {
		slotLabel = target.ScheduleLabel
	}

	code := "BK-FITX-" + strings.ToUpper(randomHex(2))

	if target.BookedCount >= target.Capacity {
		ticket := &BookingTicket{
			BookingCode:      code,
			ClassID:          classID,
			SlotLabel:        slotLabel,
			Status:           "WAITLISTED",
			WaitlistPosition: 1,
			CancelPolicy:     "Otomatis naik ke Confirmed jika ada kursi kosong",
		}
		s.bookings[userID][classID] = ticket
		s.pushNotificationLocked(userID, "Masuk Waitlist #1", fmt.Sprintf("%s penuh. Kamu antrean #1 dan akan otomatis dipromosikan saat ada slot kosong.", target.Title), "class")
		snap := s.snapshotClassLocked(userID, target)
		uCopy := *user
		return &snap, &uCopy, nil
	}

	if target.CreditCost > 0 && user.PilatexCredits < target.CreditCost {
		return nil, nil, fmt.Errorf("butuh %d kredit Pilatex (saldo: %d). Top up Pilatex Pack di tab Clubs", target.CreditCost, user.PilatexCredits)
	}

	if target.TotalSpots > 0 {
		if s.takenSpots[classID] == nil {
			s.takenSpots[classID] = make(map[int]bool)
		}
		if spotNumber <= 0 {
			for i := 1; i <= target.TotalSpots; i++ {
				if !s.takenSpots[classID][i] {
					spotNumber = i
					break
				}
			}
		}
		if spotNumber < 1 || spotNumber > target.TotalSpots {
			return nil, nil, fmt.Errorf("nomor %s tidak valid", target.SpotLabel)
		}
		if s.takenSpots[classID][spotNumber] {
			return nil, nil, fmt.Errorf("%s #%d sudah dipesan member lain", target.SpotLabel, spotNumber)
		}
		s.takenSpots[classID][spotNumber] = true
	}

	if target.CreditCost > 0 {
		user.PilatexCredits -= target.CreditCost
	}
	target.BookedCount++
	policy := "Gratis batal maks. H-2 jam • Auto Check-In saat tap Gate 24/7"
	if target.CreditCost > 0 {
		policy = "Gratis batal maks. H-2 jam (refund 1 kredit) • Verifikasi QR oleh Coach"
	}
	ticket := &BookingTicket{
		BookingCode:  code,
		ClassID:      classID,
		SlotLabel:    slotLabel,
		SpotNumber:   spotNumber,
		Status:       "CONFIRMED",
		CancelPolicy: policy,
	}
	s.bookings[userID][classID] = ticket

	spotDesc := ""
	if spotNumber > 0 {
		spotDesc = fmt.Sprintf(" (%s #%d)", target.SpotLabel, spotNumber)
	}
	s.pushNotificationLocked(userID, "Tiket Kelas Terbit: "+code, fmt.Sprintf("%s%s • %s. Tap Dynamic QR di Gate 24/7 saat tiba.", target.Title, spotDesc, slotLabel), "class")
	snap := s.snapshotClassLocked(userID, target)
	uCopy := *user
	return &snap, &uCopy, nil
}

func (s *Store) PromoteWaitlistDemo(userID, classID string) (*FitnessClass, *User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	target := s.findClassLocked(classID)
	if target == nil {
		return nil, nil, errors.New("class not found")
	}
	ticket := s.bookings[userID][classID]
	if ticket == nil || ticket.Status != "WAITLISTED" {
		return nil, nil, errors.New("user is not waitlisted for this class")
	}
	user := s.userLocked(userID)
	ticket.Status = "CONFIRMED"
	ticket.WaitlistPosition = 0
	ticket.CancelPolicy = "Dipromosikan dari Waitlist • Auto Check-In saat tap Gate 24/7"
	s.pushNotificationLocked(userID, "Waitlist Terkonfirmasi!", fmt.Sprintf("Slot kosong tersedia! Tiket %s untuk %s kini CONFIRMED.", ticket.BookingCode, target.Title), "class")
	snap := s.snapshotClassLocked(userID, target)
	uCopy := *user
	return &snap, &uCopy, nil
}

func (s *Store) CancelBooking(userID, classID string, isLate bool) (*FitnessClass, *User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	target := s.findClassLocked(classID)
	if target == nil {
		return nil, nil, errors.New("class not found")
	}
	ticket := s.bookings[userID][classID]
	if ticket == nil {
		return nil, nil, errors.New("booking not found")
	}
	if ticket.Status == "CHECKED_IN" || ticket.Status == "COMPLETED" {
		return nil, nil, errors.New("tidak bisa cancel setelah check-in studio")
	}
	user := s.userLocked(userID)

	if ticket.Status == "CONFIRMED" {
		if target.BookedCount > 0 {
			target.BookedCount--
		}
		if ticket.SpotNumber > 0 && s.takenSpots[classID] != nil {
			delete(s.takenSpots[classID], ticket.SpotNumber)
		}
		if isLate {
			user.LateCancelStrikes++
			s.pushNotificationLocked(userID, "Late Cancel Tercatat", fmt.Sprintf("Pembatalan %s (< H-2 jam). Strike %d/3; kredit tidak dikembalikan.", target.Title, user.LateCancelStrikes), "class")
		} else {
			if target.CreditCost > 0 {
				user.PilatexCredits += target.CreditCost
			}
			s.pushNotificationLocked(userID, "Booking Dibatalkan", fmt.Sprintf("Slot %s dilepas tepat waktu. Kredit & kuota aman.", target.Title), "class")
		}
	}
	delete(s.bookings[userID], classID)
	snap := s.snapshotClassLocked(userID, target)
	uCopy := *user
	return &snap, &uCopy, nil
}

// CheckInClass handles Coach/Studio tablet verification of a confirmed class (e.g. Pilates Reformer bed verification).
func (s *Store) CheckInClass(userID, classID string) (*FitnessClass, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	user := s.userLocked(userID)
	if user.MembershipStatus == "FROZEN" {
		return nil, errors.New("membership sedang FROZEN")
	}
	target := s.findClassLocked(classID)
	if target == nil {
		return nil, errors.New("class not found")
	}
	ticket := s.bookings[userID][classID]
	if ticket == nil || ticket.Status != "CONFIRMED" {
		return nil, errors.New("hanya tiket CONFIRMED yang bisa check-in studio")
	}
	ticket.Status = "CHECKED_IN"
	ticket.CheckedInAt = time.Now().Format("15:04 WIB")
	s.pushNotificationLocked(userID, "Verifikasi Studio Berhasil", fmt.Sprintf("Kehadiran %s diverifikasi Coach pukul %s.", target.Title, ticket.CheckedInAt), "access")
	snap := s.snapshotClassLocked(userID, target)
	return &snap, nil
}

func (s *Store) ReviewAndCompleteClass(userID, classID string, rating int, review string) (*FitnessClass, SummaryPayload, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	target := s.findClassLocked(classID)
	if target == nil {
		return nil, SummaryPayload{}, errors.New("class not found")
	}
	ticket := s.bookings[userID][classID]
	if ticket == nil || ticket.Status != "CHECKED_IN" {
		return nil, SummaryPayload{}, errors.New("tap Dynamic QR di Gate 24/7 atau verifikasi studio terlebih dahulu")
	}
	if rating < 1 || rating > 5 {
		return nil, SummaryPayload{}, errors.New("rating harus antara 1 sampai 5")
	}
	ticket.Status = "COMPLETED"
	ticket.CoachRating = rating
	ticket.CoachReview = strings.TrimSpace(review)

	sum := s.addWorkoutToSummaryLocked(userID, "class", target.Title, fmt.Sprintf("%d min • +%d kcal • Rated %d★", target.Minutes, target.Kcal, rating), target.Minutes, target.Kcal)
	s.pushNotificationLocked(userID, fmt.Sprintf("Rating %d★ Terkirim!", rating), fmt.Sprintf("%s selesai (+%d kcal tercatat di #SUMMARY).", target.Title, target.Kcal), "class")
	snap := s.snapshotClassLocked(userID, target)
	return &snap, sum, nil
}

// --- Personal Trainer (PT) 1-on-1 Lifecycle ---

func (s *Store) ListTrainers() []PersonalTrainer {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]PersonalTrainer, 0, len(s.trainers))
	for _, tr := range s.trainers {
		if tr.Status != "INACTIVE" {
			out = append(out, tr)
		}
	}
	return out
}

func (s *Store) ListPTSessions(userID string) []PTSessionBooking {
	s.mu.RLock()
	defer s.mu.RUnlock()
	list := s.ptSessions[userID]
	out := make([]PTSessionBooking, 0, len(list))
	for _, p := range list {
		out = append(out, *p)
	}
	return out
}

func (s *Store) BookPTSession(userID, trainerID, slotLabel, focusGoal string) (*PTSessionBooking, *User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	user := s.userLocked(userID)
	if user.MembershipStatus == "FROZEN" {
		return nil, nil, errors.New("membership sedang FROZEN — unfreeze untuk booking PT")
	}
	if user.PTSessions < 1 {
		return nil, nil, errors.New("saldo sesi PT habis (0). Beli Personal Trainer 5-Pack di tab Clubs")
	}
	var trainer *PersonalTrainer
	for i := range s.trainers {
		if s.trainers[i].ID == trainerID {
			trainer = &s.trainers[i]
			break
		}
	}
	if trainer == nil {
		return nil, nil, errors.New("personal trainer tidak ditemukan")
	}
	if slotLabel == "" && len(trainer.Slots) > 0 {
		slotLabel = trainer.Slots[0]
	}
	if focusGoal == "" {
		focusGoal = "Strength & Hypertrophy"
	}
	user.PTSessions--
	rec := &PTSessionBooking{
		ID:          "pt-" + randomHex(4),
		SessionCode: "PT-FITX-" + strings.ToUpper(randomHex(2)),
		TrainerID:   trainer.ID,
		TrainerName: trainer.Name,
		ClubName:    trainer.ClubName,
		SlotLabel:   slotLabel,
		FocusGoal:   focusGoal,
		Status:      "SCHEDULED",
	}
	s.ptSessions[userID] = append([]*PTSessionBooking{rec}, s.ptSessions[userID]...)
	s.pushNotificationLocked(userID, "Sesi PT 1-on-1 Dikonfirmasi", fmt.Sprintf("%s • %s (%s). Sisa saldo: %d sesi PT.", trainer.Name, slotLabel, focusGoal, user.PTSessions), "class")
	cpRec := *rec
	cpUser := *user
	return &cpRec, &cpUser, nil
}

func (s *Store) CompletePTSession(userID, sessionID string, rating int) (*PTSessionBooking, SummaryPayload, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if rating < 1 || rating > 5 {
		rating = 5
	}
	for _, p := range s.ptSessions[userID] {
		if p.ID == sessionID {
			if p.Status == "COMPLETED" {
				return nil, SummaryPayload{}, errors.New("sesi PT sudah selesai")
			}
			p.Status = "COMPLETED"
			p.Rating = rating
			sum := s.addWorkoutToSummaryLocked(userID, "pt", "PT 1-on-1 "+p.TrainerName, fmt.Sprintf("60 min • +450 kcal • %d★", rating), 60, 450)
			s.pushNotificationLocked(userID, "Sesi PT Selesai!", fmt.Sprintf("Konfirmasi 1-on-1 bersama %s (%d★) tercatat (+450 kcal ke #SUMMARY).", p.TrainerName, rating), "class")
			cp := *p
			return &cp, sum, nil
		}
	}
	return nil, SummaryPayload{}, errors.New("sesi PT tidak ditemukan")
}

func (s *Store) CancelPTSession(userID, sessionID string) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	list := s.ptSessions[userID]
	for i, p := range list {
		if p.ID == sessionID {
			if p.Status != "SCHEDULED" {
				return nil, errors.New("hanya sesi SCHEDULED yang bisa dibatalkan")
			}
			s.ptSessions[userID] = append(list[:i], list[i+1:]...)
			user := s.userLocked(userID)
			user.PTSessions++
			s.pushNotificationLocked(userID, "Sesi PT Dibatalkan", fmt.Sprintf("Jadwal bersama %s dibatalkan. 1 sesi PT dikembalikan (saldo: %d).", p.TrainerName, user.PTSessions), "class")
			cp := *user
			return &cp, nil
		}
	}
	return nil, errors.New("sesi PT tidak ditemukan")
}

// --- Membership Plans & Payments ---

func (s *Store) ListPlans() []MembershipPlan {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]MembershipPlan, len(s.plans))
	copy(out, s.plans)
	return out
}

func (s *Store) CreatePayment(userID, planID, method string) (*PaymentRecord, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	var plan *MembershipPlan
	for i := range s.plans {
		if s.plans[i].ID == planID {
			plan = &s.plans[i]
			break
		}
	}
	if plan == nil {
		return nil, errors.New("membership plan not found")
	}
	orderID := fmt.Sprintf("FITX-ORD-%s", randomHex(4))
	rec := &PaymentRecord{
		OrderID:       orderID,
		UserID:        userID,
		PlanID:        plan.ID,
		PlanName:      plan.Name,
		AmountIDR:     plan.PriceIDR,
		Provider:      "Midtrans",
		PaymentMethod: method,
		Status:        "PENDING",
		SnapToken:     "snap_" + randomHex(12),
		CreatedAt:     time.Now().Format(time.RFC3339),
	}
	s.payments[orderID] = rec
	s.userPayments[userID] = append([]string{orderID}, s.userPayments[userID]...)
	cp := *rec
	return &cp, nil
}

func (s *Store) SettlePayment(orderID string) (*PaymentRecord, *User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	rec, ok := s.payments[orderID]
	if !ok {
		return nil, nil, errors.New("order not found")
	}
	rec.Status = "PAID"
	rec.PaidAt = time.Now().Format(time.RFC3339)

	var updatedUser *User
	if u, ok := s.usersByID[rec.UserID]; ok {
		days := 30
		for _, p := range s.plans {
			if p.ID == rec.PlanID {
				days = p.DurationDays
				break
			}
		}
		switch rec.PlanID {
		case "pilatex-10":
			u.PilatexCredits += 10
		case "pt-5pack":
			u.PTSessions += 5
		default:
			u.MembershipTier = rec.PlanName
			u.MembershipStatus = "ACTIVE"
			u.FrozenUntil = ""
			u.MembershipExpiresAt = time.Now().AddDate(0, 0, days).Format("02 Jan 2006")
			if rec.PlanID == "allclub-3m" {
				u.PilatexCredits += 2
				u.PTSessions += 2
			}
		}
		cpU := *u
		updatedUser = &cpU
	}
	s.pushNotificationLocked(rec.UserID, "Pembayaran Berhasil", fmt.Sprintf("%s (%s) lunas via %s.", rec.PlanName, rec.OrderID, rec.PaymentMethod), "payment")
	cp := *rec
	return &cp, updatedUser, nil
}

func (s *Store) ListPayments(userID string) []PaymentRecord {
	s.mu.RLock()
	defer s.mu.RUnlock()
	ids := s.userPayments[userID]
	out := make([]PaymentRecord, 0, len(ids))
	for _, id := range ids {
		if p, ok := s.payments[id]; ok {
			out = append(out, *p)
		}
	}
	return out
}

// RecordGateCheckIn unlocks the 24/7 turnstile AND automatically checks in CONFIRMED regular studio classes.
func (s *Store) RecordGateCheckIn(userID, clubID string) (CheckInRecord, []FitnessClass, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	user := s.userLocked(userID)
	if user.MembershipStatus == "FROZEN" {
		return CheckInRecord{}, nil, errors.New("membership sedang FROZEN — unfreeze di tab Clubs untuk membuka Gate 24/7")
	}

	clubName := "FITX Bintaro"
	for _, c := range s.clubs {
		if c.ID == clubID {
			clubName = c.Name
			break
		}
	}

	nowLabel := time.Now().Format("15:04 WIB")
	s.gateCheckedIn[userID] = true

	// Auto-Check-In any CONFIRMED regular studio classes (credit_cost == 0) upon tapping the main 24/7 gate
	var autoCheckedTitles []string
	if userBookings := s.bookings[userID]; userBookings != nil {
		for _, c := range s.classes {
			if ticket, ok := userBookings[c.ID]; ok && ticket.Status == "CONFIRMED" && c.CreditCost == 0 {
				ticket.Status = "CHECKED_IN"
				ticket.CheckedInAt = nowLabel
				autoCheckedTitles = append(autoCheckedTitles, c.Title)
			}
		}
	}
	if autoCheckedTitles == nil {
		autoCheckedTitles = []string{}
	}

	rec := CheckInRecord{
		ID:                   "CHK-" + randomHex(4),
		UserID:               userID,
		ClubID:               clubID,
		ClubName:             clubName,
		CheckedInAt:          nowLabel,
		AutoCheckedInClasses: autoCheckedTitles,
	}
	s.checkins[userID] = append([]CheckInRecord{rec}, s.checkins[userID]...)

	// Increment live FITX Visits & Streak + log into #SUMMARY Recent Activities
	sum := s.summaryLocked(userID)
	sum.MonthlyVisits++
	sum.WeeklyVisits++
	sum.StreakDays++
	detail := "All-Club 24/7 Gate verified"
	if len(autoCheckedTitles) > 0 {
		detail = "Auto Check-In: " + strings.Join(autoCheckedTitles, ", ")
	}
	sum.RecentActivities = append([]ActivityLogEntry{{
		ID:        "act-" + randomHex(3),
		Kind:      "gate",
		Title:     "24/7 Gate • " + clubName,
		Detail:    detail,
		Timestamp: nowLabel,
	}}, sum.RecentActivities...)
	s.summary[userID] = sum

	if len(autoCheckedTitles) > 0 {
		s.pushNotificationLocked(userID, "Gate Terbuka + Auto Check-In!", fmt.Sprintf("Selamat datang di %s! Auto check-in kelas: %s.", clubName, strings.Join(autoCheckedTitles, ", ")), "access")
	} else {
		s.pushNotificationLocked(userID, "Gate 24/7 Terbuka", fmt.Sprintf("Selamat berlatih di %s! Handuk, loker & sauna siap dipakai.", clubName), "access")
	}

	updatedClasses := make([]FitnessClass, 0, len(s.classes))
	for _, c := range s.classes {
		updatedClasses = append(updatedClasses, s.snapshotClassLocked(userID, c))
	}
	return rec, updatedClasses, nil
}

func (s *Store) GetNotifications(userID string) []AppNotification {
	s.mu.RLock()
	defer s.mu.RUnlock()
	list := s.notifications[userID]
	out := make([]AppNotification, len(list))
	copy(out, list)
	return out
}

func (s *Store) GetSummary(userID string) SummaryPayload {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if sum, ok := s.summary[userID]; ok {
		return sum
	}
	return s.summary["FITX-ID-240798"]
}

func (s *Store) CompleteWorkout(userID, title string, minutes, kcal int) SummaryPayload {
	s.mu.Lock()
	defer s.mu.Unlock()
	sum := s.addWorkoutToSummaryLocked(userID, "floor", "Gym Floor: "+title, fmt.Sprintf("%d min • +%d kcal", minutes, kcal), minutes, kcal)
	s.pushNotificationLocked(userID, "Gym Floor Workout Selesai!", fmt.Sprintf("%s (%d min • +%d kcal) tercatat di #SUMMARY.", title, minutes, kcal), "class")
	return sum
}

func (s *Store) LogInBody(userID string, weightKG, muscleKG, bodyFatPct float64) (SummaryPayload, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if weightKG <= 20 || muscleKG <= 5 || bodyFatPct <= 2 || bodyFatPct >= 65 {
		return SummaryPayload{}, errors.New("nilai InBody tidak valid")
	}
	sum := s.summaryLocked(userID)
	prev := sum.BodyMetrics
	round1 := func(v float64) float64 { return float64(int(v*10+0.5)) / 10 }
	if prev.WeightKG > 0 {
		sum.BodyMetrics.WeightDeltaKG = float64(int((weightKG-prev.WeightKG)*10)) / 10
		sum.BodyMetrics.FatDeltaPct = float64(int((bodyFatPct-prev.BodyFatPct)*10)) / 10
	}
	sum.BodyMetrics.WeightKG = round1(weightKG)
	sum.BodyMetrics.MuscleKG = round1(muscleKG)
	sum.BodyMetrics.BodyFatPct = round1(bodyFatPct)
	sum.BodyMetrics.MeasuredAt = time.Now().Format("02 Jan 2006") + " • InBody FITX"
	sum.RecentActivities = append([]ActivityLogEntry{{
		ID:        "act-" + randomHex(3),
		Kind:      "inbody",
		Title:     "InBody Body Scan",
		Detail:    fmt.Sprintf("%.1f kg • Muscle %.1f kg • Fat %.1f%%", weightKG, muscleKG, bodyFatPct),
		Timestamp: "Just now",
	}}, sum.RecentActivities...)
	s.summary[userID] = sum
	s.pushNotificationLocked(userID, "InBody Scan Tersimpan", fmt.Sprintf("Berat %.1f kg • Otot %.1f kg • Fat %.1f%% tercatat di #SUMMARY.", weightKG, muscleKG, bodyFatPct), "class")
	return sum, nil
}

func (s *Store) UpdateSummaryGoals(userID string, moveGoal, exerciseGoal, weeklyVisitGoal int) SummaryPayload {
	s.mu.Lock()
	defer s.mu.Unlock()
	sum := s.summaryLocked(userID)
	if moveGoal >= 100 {
		sum.MoveGoal = moveGoal
	}
	if exerciseGoal >= 10 {
		sum.ExerciseGoal = exerciseGoal
	}
	if weeklyVisitGoal >= 1 && weeklyVisitGoal <= 14 {
		sum.WeeklyVisitGoal = weeklyVisitGoal
	}
	s.summary[userID] = sum
	return sum
}

func (s *Store) summaryLocked(userID string) SummaryPayload {
	if sum, ok := s.summary[userID]; ok {
		return sum
	}
	return s.summary["FITX-ID-240798"]
}

func (s *Store) addWorkoutToSummaryLocked(userID, kind, title, detail string, minutes, kcal int) SummaryPayload {
	sum := s.summaryLocked(userID)
	sum.MoveKcal += kcal
	sum.ExerciseMin += minutes
	sum.Steps += minutes * 45
	sum.DistanceKM = float64(int((sum.DistanceKM+float64(minutes)*0.04)*100)) / 100
	if len(sum.WeeklyRecords) > 0 {
		last := len(sum.WeeklyRecords) - 1
		sum.WeeklyRecords[last].Kcal += kcal
		h := float64(sum.WeeklyRecords[last].Kcal) / 900.0
		if h > 1.0 {
			h = 1.0
		}
		sum.WeeklyRecords[last].NormalizedHeight = h
	}
	sum.RecentActivities = append([]ActivityLogEntry{{
		ID:        "act-" + randomHex(3),
		Kind:      kind,
		Title:     title,
		Detail:    detail,
		Timestamp: "Just now",
	}}, sum.RecentActivities...)
	s.summary[userID] = sum
	return sum
}

func (s *Store) pushNotificationLocked(userID, title, body, category string) {
	n := AppNotification{
		ID:        "n-" + randomHex(3),
		Title:     title,
		Body:      body,
		Category:  category,
		Timestamp: "Just now",
		Unread:    true,
	}
	s.notifications[userID] = append([]AppNotification{n}, s.notifications[userID]...)
}

// --- Coach Operations (iOS Coach Mode) ---

func (s *Store) buildClassRosterLocked(classID string) []CoachRosterEntry {
	roster := make([]CoachRosterEntry, 0)
	for uid, uBookings := range s.bookings {
		ticket, ok := uBookings[classID]
		if !ok || ticket == nil {
			continue
		}
		u := s.userLocked(uid)
		roster = append(roster, CoachRosterEntry{
			UserID:           u.ID,
			MemberName:       u.Name,
			MemberEmail:      u.Email,
			BookingCode:      ticket.BookingCode,
			SpotNumber:       ticket.SpotNumber,
			Status:           ticket.Status,
			WaitlistPosition: ticket.WaitlistPosition,
			CheckedInAt:      ticket.CheckedInAt,
			CoachRating:      ticket.CoachRating,
			CoachReview:      ticket.CoachReview,
		})
	}
	sort.Slice(roster, func(i, j int) bool {
		return roster[i].MemberName < roster[j].MemberName
	})
	return roster
}

func (s *Store) GetCoachDashboard(coachUserID string) CoachDashboardPayload {
	s.mu.RLock()
	defer s.mu.RUnlock()
	coach := *s.userLocked(coachUserID)

	classes := make([]CoachClassItem, 0)
	checkedIn := 0
	completed := 0
	ratingSum := 0
	ratingCount := 0

	for _, c := range s.classes {
		// Show classes led by this coach (or all classes at coach's assigned club for floor coverage)
		if coach.Role == "COACH" && c.Instructor != coach.Name && c.ClubID != coach.AssignedClubID {
			continue
		}
		roster := s.buildClassRosterLocked(c.ID)
		for _, r := range roster {
			if r.Status == "CHECKED_IN" || r.Status == "COMPLETED" {
				checkedIn++
			}
			if r.Status == "COMPLETED" {
				completed++
			}
			if r.CoachRating > 0 {
				ratingSum += r.CoachRating
				ratingCount++
			}
		}
		snap := s.snapshotClassLocked(coach.ID, c)
		classes = append(classes, CoachClassItem{
			FitnessClass: snap,
			Roster:       roster,
		})
	}

	ptItems := make([]CoachPTSessionItem, 0)
	scheduledPT := 0
	for uid, list := range s.ptSessions {
		member := s.userLocked(uid)
		for _, p := range list {
			if coach.Role == "COACH" && coach.TrainerID != "" && p.TrainerID != coach.TrainerID {
				continue
			}
			if p.Status == "SCHEDULED" {
				scheduledPT++
			} else if p.Status == "COMPLETED" {
				completed++
			}
			if p.Rating > 0 {
				ratingSum += p.Rating
				ratingCount++
			}
			ptItems = append(ptItems, CoachPTSessionItem{
				PTSessionBooking: *p,
				MemberID:         member.ID,
				MemberName:       member.Name,
				MemberPhone:      member.Phone,
			})
		}
	}

	avgRating := 4.9
	if ratingCount > 0 {
		avgRating = float64(int(float64(ratingSum)/float64(ratingCount)*10+0.5)) / 10
	}

	return CoachDashboardPayload{
		Coach:      coach,
		Classes:    classes,
		PTSessions: ptItems,
		Stats: CoachStats{
			ClassesToday:      len(classes),
			CheckedInMembers:  checkedIn,
			ScheduledPT:       scheduledPT,
			CompletedSessions: completed,
			AvgRating:         avgRating,
		},
	}
}

func (s *Store) CoachCompletePTSession(sessionID string) (*CoachPTSessionItem, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for uid, list := range s.ptSessions {
		for _, p := range list {
			if p.ID == sessionID {
				if p.Status == "COMPLETED" {
					return nil, errors.New("sesi PT sudah selesai")
				}
				p.Status = "COMPLETED"
				if p.Rating == 0 {
					p.Rating = 5
				}
				member := s.userLocked(uid)
				s.addWorkoutToSummaryLocked(uid, "pt", "PT 1-on-1 "+p.TrainerName, "60 min • +450 kcal • Verified by Coach", 60, 450)
				s.pushNotificationLocked(uid, "Sesi PT Diverifikasi Coach!", fmt.Sprintf("%s telah menyelesaikan sesi 1-on-1 (%s). +450 kcal masuk ke #SUMMARY.", p.TrainerName, p.FocusGoal), "class")
				return &CoachPTSessionItem{
					PTSessionBooking: *p,
					MemberID:         member.ID,
					MemberName:       member.Name,
					MemberPhone:      member.Phone,
				}, nil
			}
		}
	}
	return nil, errors.New("sesi PT tidak ditemukan")
}

// --- Admin Operations (Web Admin Portal for CLUB_STAFF & SUPER_ADMIN) ---

func (s *Store) GetAdminOverview(operatorID string) AdminOverviewPayload {
	s.mu.RLock()
	defer s.mu.RUnlock()
	op := *s.userLocked(operatorID)
	scope := "HQ"
	if op.Role == "CLUB_STAFF" {
		scope = "CLUB"
	}

	members := make([]User, 0)
	activeCount := 0
	frozenCount := 0
	for _, u := range s.usersByID {
		if u.Role != "MEMBER" {
			continue
		}
		members = append(members, *u)
		if u.MembershipStatus == "FROZEN" {
			frozenCount++
		} else {
			activeCount++
		}
	}
	sort.Slice(members, func(i, j int) bool { return members[i].ID < members[j].ID })

	clubs := make([]Club, len(s.clubs))
	copy(clubs, s.clubs)

	classes := make([]CoachClassItem, 0, len(s.classes))
	activeBookings := 0
	for _, c := range s.classes {
		roster := s.buildClassRosterLocked(c.ID)
		for _, r := range roster {
			if r.Status != "COMPLETED" {
				activeBookings++
			}
		}
		classes = append(classes, CoachClassItem{
			FitnessClass: s.snapshotClassLocked(op.ID, c),
			Roster:       roster,
		})
	}

	ptItems := make([]CoachPTSessionItem, 0)
	scheduledPT := 0
	for uid, list := range s.ptSessions {
		member := s.userLocked(uid)
		for _, p := range list {
			if p.Status == "SCHEDULED" {
				scheduledPT++
			}
			ptItems = append(ptItems, CoachPTSessionItem{
				PTSessionBooking: *p,
				MemberID:         member.ID,
				MemberName:       member.Name,
				MemberPhone:      member.Phone,
			})
		}
	}

	payments := make([]PaymentRecord, 0, len(s.payments))
	revenue := 0
	for _, p := range s.payments {
		payments = append(payments, *p)
		if p.Status == "PAID" {
			revenue += p.AmountIDR
		}
	}
	sort.Slice(payments, func(i, j int) bool { return payments[i].CreatedAt > payments[j].CreatedAt })

	checkins := make([]AdminCheckInItem, 0)
	for uid, list := range s.checkins {
		member := s.userLocked(uid)
		for _, rec := range list {
			checkins = append(checkins, AdminCheckInItem{
				CheckInRecord: rec,
				MemberName:    member.Name,
			})
		}
	}

	plans := make([]MembershipPlan, len(s.plans))
	copy(plans, s.plans)

	coaches := make([]AdminCoachItem, 0, len(s.trainers))
	for _, tr := range s.trainers {
		item := AdminCoachItem{
			PersonalTrainer: tr,
		}
		if item.Status == "" {
			item.Status = "ACTIVE"
		}
		for _, u := range s.usersByID {
			if u.Role == "COACH" && u.TrainerID == tr.ID {
				item.UserID = u.ID
				item.Email = u.Email
				item.Phone = u.Phone
				if item.ClubID == "" {
					item.ClubID = u.AssignedClubID
				}
				break
			}
		}
		for _, c := range s.classes {
			if c.Instructor == tr.Name {
				item.ClassesCount++
			}
		}
		for _, pt := range ptItems {
			if pt.TrainerID == tr.ID {
				if pt.Status == "COMPLETED" {
					item.CompletedPTCount++
				} else {
					item.ScheduledPTCount++
				}
			}
		}
		coaches = append(coaches, item)
	}

	tickets := make([]ServiceTicket, 0, len(s.tickets))
	openTickets := 0
	for _, t := range s.tickets {
		tickets = append(tickets, *t)
		if t.Status != "RESOLVED" {
			openTickets++
		}
	}
	broadcasts := make([]BroadcastRecord, len(s.broadcasts))
	copy(broadcasts, s.broadcasts)
	promos := make([]PromoCode, len(s.promos))
	copy(promos, s.promos)
	automations := make([]AutomationRule, len(s.automations))
	copy(automations, s.automations)

	return AdminOverviewPayload{
		Operator: op,
		Scope:    scope,
		KPIs: AdminKPIs{
			TotalMembers:    len(members),
			ActiveMembers:   activeCount,
			FrozenMembers:   frozenCount,
			TodayCheckIns:   len(checkins),
			TotalRevenueIDR: revenue,
			ActiveBookings:  activeBookings,
			ScheduledPT:     scheduledPT,
			OpenTickets:     openTickets,
		},
		Clubs:       clubs,
		Members:     members,
		Coaches:     coaches,
		Classes:     classes,
		PTSessions:  ptItems,
		Payments:    payments,
		CheckIns:    checkins,
		Plans:       plans,
		Tickets:     tickets,
		Broadcasts:  broadcasts,
		Promos:      promos,
		Automations: automations,
	}
}

func (s *Store) CreateCoach(name, email, password, phone, specialty, clubID, imageName string, slots []string) (*AdminCoachItem, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	name = strings.TrimSpace(name)
	email = strings.ToLower(strings.TrimSpace(email))
	phone = strings.TrimSpace(phone)
	specialty = strings.TrimSpace(specialty)
	clubID = strings.TrimSpace(clubID)

	if len(name) < 2 {
		return nil, errors.New("nama coach minimal 2 karakter")
	}
	if !strings.Contains(email, "@") {
		return nil, errors.New("email coach tidak valid")
	}
	if _, exists := s.usersByEmail[email]; exists {
		return nil, errors.New("email sudah terdaftar di sistem FITX")
	}
	if password == "" {
		password = "coach247"
	}
	if len(password) < 4 {
		return nil, errors.New("password minimal 4 karakter")
	}
	if phone == "" {
		phone = "+6281200000000"
	}
	if specialty == "" {
		specialty = "Strength & Conditioning"
	}
	clubName := ""
	for _, c := range s.clubs {
		if c.ID == clubID {
			clubName = c.Name
			break
		}
	}
	if clubName == "" {
		return nil, errors.New("cabang penugasan tidak ditemukan")
	}
	if imageName == "" {
		imageName = "workout_strength"
	}
	cleanSlots := make([]string, 0, len(slots))
	for _, sl := range slots {
		if t := strings.TrimSpace(sl); t != "" {
			cleanSlots = append(cleanSlots, t)
		}
	}
	if len(cleanSlots) == 0 {
		cleanSlots = []string{"Today, 18:00 WIB", "Tomorrow, 09:00 WIB", "Tomorrow, 17:30 WIB"}
	}

	trainerID := "pt-" + randomHex(3)
	userID := "FITX-COACH-" + strings.ToUpper(randomHex(2))

	tr := PersonalTrainer{
		ID:        trainerID,
		Name:      name,
		Specialty: specialty,
		ClubID:    clubID,
		ClubName:  clubName,
		Rating:    "5.0",
		ImageName: imageName,
		Slots:     cleanSlots,
		Status:    "ACTIVE",
	}
	s.trainers = append(s.trainers, tr)

	u := &User{
		ID:                  userID,
		Name:                name,
		Email:               email,
		Phone:               phone,
		PasswordHash:        hashPassword(password, "fitx-salt-v1"),
		Role:                "COACH",
		AssignedClubID:      clubID,
		TrainerID:           trainerID,
		MembershipTier:      "FITX COACH",
		MembershipStatus:    "ACTIVE",
		MembershipExpiresAt: "Staff Pass 24/7",
		HomeClubID:          clubID,
		HealthWaiverSigned:  true,
		ReferralCode:        "COACH-" + strings.ToUpper(randomHex(2)),
	}
	s.usersByEmail[u.Email] = u
	s.usersByID[u.ID] = u

	return &AdminCoachItem{
		PersonalTrainer: tr,
		UserID:          u.ID,
		Email:           u.Email,
		Phone:           u.Phone,
	}, nil
}

func (s *Store) UpdateCoach(trainerID, name, phone, specialty, clubID, imageName, status string, slots []string) (*AdminCoachItem, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	idx := -1
	for i := range s.trainers {
		if s.trainers[i].ID == trainerID {
			idx = i
			break
		}
	}
	if idx == -1 {
		return nil, errors.New("coach tidak ditemukan")
	}

	tr := &s.trainers[idx]
	oldName := tr.Name
	if n := strings.TrimSpace(name); len(n) >= 2 {
		tr.Name = n
	}
	if sp := strings.TrimSpace(specialty); sp != "" {
		tr.Specialty = sp
	}
	if clubID = strings.TrimSpace(clubID); clubID != "" {
		found := false
		for _, c := range s.clubs {
			if c.ID == clubID {
				tr.ClubID = c.ID
				tr.ClubName = c.Name
				found = true
				break
			}
		}
		if !found {
			return nil, errors.New("cabang tidak ditemukan")
		}
	}
	if img := strings.TrimSpace(imageName); img != "" {
		tr.ImageName = img
	}
	if status == "ACTIVE" || status == "INACTIVE" {
		tr.Status = status
	}
	if len(slots) > 0 {
		cleanSlots := make([]string, 0, len(slots))
		for _, sl := range slots {
			if t := strings.TrimSpace(sl); t != "" {
				cleanSlots = append(cleanSlots, t)
			}
		}
		if len(cleanSlots) > 0 {
			tr.Slots = cleanSlots
		}
	}

	// Keep class instructor label and linked Coach user account in sync
	if tr.Name != oldName {
		for _, c := range s.classes {
			if c.Instructor == oldName {
				c.Instructor = tr.Name
			}
		}
	}

	var linked *User
	for _, u := range s.usersByID {
		if u.Role == "COACH" && u.TrainerID == trainerID {
			u.Name = tr.Name
			if p := strings.TrimSpace(phone); len(p) >= 8 {
				u.Phone = p
			}
			if tr.ClubID != "" {
				u.AssignedClubID = tr.ClubID
				u.HomeClubID = tr.ClubID
			}
			linked = u
			break
		}
	}

	out := AdminCoachItem{PersonalTrainer: *tr}
	if linked != nil {
		out.UserID = linked.ID
		out.Email = linked.Email
		out.Phone = linked.Phone
	}
	return &out, nil
}

func (s *Store) UpdateClubCrowd(clubID, crowdLevel string) (*Club, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	switch crowdLevel {
	case "Quiet", "Moderate", "Active":
	default:
		return nil, errors.New("crowd_level harus Quiet, Moderate, atau Active")
	}
	for i := range s.clubs {
		if s.clubs[i].ID == clubID {
			s.clubs[i].CrowdLevel = crowdLevel
			cp := s.clubs[i]
			return &cp, nil
		}
	}
	return nil, errors.New("cabang FITX tidak ditemukan")
}

func (s *Store) AdjustMemberCredits(memberID string, pilatexDelta, ptDelta int, note string) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u, ok := s.usersByID[memberID]
	if !ok {
		return nil, errors.New("member tidak ditemukan")
	}
	if u.PilatexCredits+pilatexDelta < 0 || u.PTSessions+ptDelta < 0 {
		return nil, errors.New("saldo kredit tidak boleh negatif")
	}
	u.PilatexCredits += pilatexDelta
	u.PTSessions += ptDelta
	reason := strings.TrimSpace(note)
	if reason == "" {
		reason = "Penyesuaian oleh Admin FITX"
	}
	s.pushNotificationLocked(u.ID, "Saldo Kredit Diperbarui", fmt.Sprintf("%s • Saldo sekarang: %d Pilatex, %d sesi PT.", reason, u.PilatexCredits, u.PTSessions), "promo")
	cp := *u
	return &cp, nil
}

func (s *Store) CreateClass(title, category, level, studio, instructor, scheduleLabel, clubID string, minutes, kcal, capacity, creditCost int) (*FitnessClass, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	title = strings.TrimSpace(title)
	if len(title) < 3 {
		return nil, errors.New("nama kelas minimal 3 karakter")
	}
	if capacity <= 0 {
		capacity = 20
	}
	if minutes <= 0 {
		minutes = 45
	}
	if kcal <= 0 {
		kcal = 400
	}
	if category == "" {
		category = "lesmills"
	}
	if level == "" {
		level = "All Levels"
	}
	if instructor == "" {
		instructor = "Coach Raka"
	}
	if scheduleLabel == "" {
		scheduleLabel = "Tomorrow, 18:30 WIB"
	}
	if clubID == "" {
		clubID = "bintaro"
	}
	if studio == "" {
		studio = "X Studio • FITX"
	}
	img := "workout_strength"
	switch category {
	case "pilatex":
		img = "workout_pilates"
	case "combat":
		img = "workout_muaythai"
	case "cycling":
		img = "workout_cardio"
	case "yoga":
		img = "workout_yoga"
	case "cardio":
		img = "cat_all"
	}
	id := "cls-" + randomHex(3)
	cls := &FitnessClass{
		ID:            id,
		Title:         title,
		Category:      category,
		Level:         level,
		Minutes:       minutes,
		Kcal:          kcal,
		Score:         "5.0",
		Studio:        studio,
		Instructor:    instructor,
		ScheduleLabel: scheduleLabel,
		Capacity:      capacity,
		BookedCount:   0,
		CreditCost:    creditCost,
		ClubID:        clubID,
		ImageName:     img,
		Summary:       fmt.Sprintf("Sesi %s bersama %s di %s.", title, instructor, studio),
	}
	s.classes = append(s.classes, cls)
	snap := s.snapshotClassLocked("", cls)
	return &snap, nil
}

func (s *Store) BroadcastNotification(operatorName, target, title, body, category string) (BroadcastRecord, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	title = strings.TrimSpace(title)
	body = strings.TrimSpace(body)
	if title == "" || body == "" {
		return BroadcastRecord{}, errors.New("judul dan isi notifikasi wajib diisi")
	}
	if category == "" {
		category = "promo"
	}
	if operatorName == "" {
		operatorName = "FITX Admin"
	}

	sent := 0
	targetLabel := "Semua Member"
	switch {
	case target == "" || target == "all":
		targetLabel = "Semua Member"
		for _, u := range s.usersByID {
			if u.Role == "MEMBER" {
				s.pushNotificationLocked(u.ID, title, body, category)
				sent++
			}
		}
	case target == "active":
		targetLabel = "Member Aktif"
		for _, u := range s.usersByID {
			if u.Role == "MEMBER" && u.MembershipStatus != "FROZEN" {
				s.pushNotificationLocked(u.ID, title, body, category)
				sent++
			}
		}
	case target == "frozen":
		targetLabel = "Member Frozen (Win-Back)"
		for _, u := range s.usersByID {
			if u.Role == "MEMBER" && u.MembershipStatus == "FROZEN" {
				s.pushNotificationLocked(u.ID, title, body, category)
				sent++
			}
		}
	case strings.HasPrefix(target, "club:"):
		clubID := strings.TrimPrefix(target, "club:")
		targetLabel = "Cabang " + strings.ToUpper(clubID)
		for _, u := range s.usersByID {
			if u.Role == "MEMBER" && u.HomeClubID == clubID {
				s.pushNotificationLocked(u.ID, title, body, category)
				sent++
			}
		}
	default:
		u, ok := s.usersByID[target]
		if !ok {
			return BroadcastRecord{}, errors.New("member tujuan tidak ditemukan")
		}
		targetLabel = u.Name
		s.pushNotificationLocked(target, title, body, category)
		sent = 1
	}

	rec := BroadcastRecord{
		ID:          "BC-" + strings.ToUpper(randomHex(2)),
		TargetLabel: targetLabel,
		Category:    category,
		Title:       title,
		Body:        body,
		SentCount:   sent,
		SentBy:      operatorName,
		SentAt:      time.Now().Format("15:04 WIB"),
	}
	s.broadcasts = append([]BroadcastRecord{rec}, s.broadcasts...)
	return rec, nil
}

func (s *Store) CreateMember(name, email, phone, homeClubID, tier, emergencyName, emergencyPhone string, pilatexCredits, ptSessions int, waiverSigned bool) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	name = strings.TrimSpace(name)
	email = strings.ToLower(strings.TrimSpace(email))
	phone = strings.TrimSpace(phone)
	if len(name) < 2 {
		return nil, errors.New("nama member minimal 2 karakter")
	}
	if !strings.Contains(email, "@") {
		return nil, errors.New("email member tidak valid")
	}
	if _, exists := s.usersByEmail[email]; exists {
		return nil, errors.New("email member sudah terdaftar")
	}
	if phone == "" {
		phone = "+6281200009999"
	}
	if homeClubID == "" {
		homeClubID = "bintaro"
	}
	if tier == "" {
		tier = "ALL-CLUB 24/7"
	}
	if pilatexCredits < 0 {
		pilatexCredits = 0
	}
	if ptSessions < 0 {
		ptSessions = 0
	}
	id := "FITX-ID-" + strings.ToUpper(randomHex(3))
	u := &User{
		ID:                    id,
		Name:                  name,
		Email:                 email,
		Phone:                 phone,
		PasswordHash:          hashPassword("fitx247password", "fitx-salt-v1"),
		Role:                  "MEMBER",
		MembershipTier:        tier,
		MembershipStatus:      "ACTIVE",
		MembershipExpiresAt:   time.Now().AddDate(0, 1, 0).Format("02 Jan 2006"),
		PilatexCredits:        pilatexCredits,
		PTSessions:            ptSessions,
		HomeClubID:            homeClubID,
		EmergencyContactName:  strings.TrimSpace(emergencyName),
		EmergencyContactPhone: strings.TrimSpace(emergencyPhone),
		HealthWaiverSigned:    waiverSigned,
		ReferralCode:          "FITX-" + strings.ToUpper(randomHex(3)),
	}
	s.usersByEmail[u.Email] = u
	s.usersByID[u.ID] = u
	s.pushNotificationLocked(u.ID, "Selamat Datang di X-Squad!", "Akun 24/7 All-Club Anda aktif. Gunakan Dynamic QR untuk masuk di seluruh 10 cabang FITX.", "access")
	cp := *u
	return &cp, nil
}

func (s *Store) ResetMemberStrikes(memberID string) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u, ok := s.usersByID[memberID]
	if !ok {
		return nil, errors.New("member tidak ditemukan")
	}
	u.LateCancelStrikes = 0
	s.pushNotificationLocked(u.ID, "Late-Cancel Strike Direset", "Tim FITX Care telah mereset late-cancel strike Anda ke 0/3.", "class")
	cp := *u
	return &cp, nil
}

func (s *Store) UpdateClass(classID, title, category, instructor, scheduleLabel, clubID string, minutes, kcal, capacity, creditCost int) (*FitnessClass, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	target := s.findClassLocked(classID)
	if target == nil {
		return nil, errors.New("kelas tidak ditemukan")
	}
	if t := strings.TrimSpace(title); len(t) >= 3 {
		target.Title = t
	}
	if category != "" {
		target.Category = category
	}
	if instr := strings.TrimSpace(instructor); instr != "" {
		target.Instructor = instr
	}
	if sched := strings.TrimSpace(scheduleLabel); sched != "" {
		target.ScheduleLabel = sched
	}
	if clubID != "" {
		target.ClubID = clubID
		for _, c := range s.clubs {
			if c.ID == clubID {
				target.Studio = "X Studio • " + strings.TrimPrefix(c.Name, "FITX ")
				break
			}
		}
	}
	if minutes > 0 {
		target.Minutes = minutes
	}
	if kcal > 0 {
		target.Kcal = kcal
	}
	if capacity >= target.BookedCount && capacity > 0 {
		target.Capacity = capacity
	}
	if creditCost >= 0 {
		target.CreditCost = creditCost
	}
	snap := s.snapshotClassLocked("", target)
	return &snap, nil
}

func (s *Store) DeleteClass(classID string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i, c := range s.classes {
		if c.ID == classID {
			s.classes = append(s.classes[:i], s.classes[i+1:]...)
			return nil
		}
	}
	return errors.New("kelas tidak ditemukan")
}

func (s *Store) UpdatePlan(planID, tagline string, priceIDR, durationDays int, popular *bool) (*MembershipPlan, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.plans {
		if s.plans[i].ID == planID {
			if priceIDR >= 50000 {
				s.plans[i].PriceIDR = priceIDR
			}
			if durationDays >= 7 {
				s.plans[i].DurationDays = durationDays
			}
			if t := strings.TrimSpace(tagline); t != "" {
				s.plans[i].Tagline = t
			}
			if popular != nil {
				s.plans[i].Popular = *popular
			}
			cp := s.plans[i]
			return &cp, nil
		}
	}
	return nil, errors.New("paket membership tidak ditemukan")
}

func (s *Store) CreateServiceTicket(memberID, memberName, clubID, category, priority, subject, description string) (*ServiceTicket, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	subject = strings.TrimSpace(subject)
	if len(subject) < 3 {
		return nil, errors.New("judul tiket minimal 3 karakter")
	}
	if memberID != "" {
		if u, ok := s.usersByID[memberID]; ok {
			memberName = u.Name
			if clubID == "" {
				clubID = u.HomeClubID
			}
		}
	}
	if strings.TrimSpace(memberName) == "" {
		memberName = "Walk-In Guest"
	}
	if clubID == "" {
		clubID = "bintaro"
	}
	clubName := "FITX Bintaro"
	for _, c := range s.clubs {
		if c.ID == clubID {
			clubName = c.Name
			break
		}
	}
	if category == "" {
		category = "FACILITY"
	}
	if priority != "HIGH" {
		priority = "NORMAL"
	}
	t := &ServiceTicket{
		ID:          "TKT-" + strings.ToUpper(randomHex(2)),
		MemberID:    memberID,
		MemberName:  strings.TrimSpace(memberName),
		ClubID:      clubID,
		ClubName:    clubName,
		Category:    category,
		Priority:    priority,
		Assignee:    "Sari Dewi",
		SLABadge:    "SLA 30m left",
		Subject:     subject,
		Description: strings.TrimSpace(description),
		Status:      "OPEN",
		CreatedAt:   time.Now().Format("15:04 WIB"),
		Messages: []TicketMessage{
			{ID: "msg-" + randomHex(2), Author: "System", Kind: "SYSTEM", Body: "Tiket layanan dicatat oleh Front Desk • " + clubName, CreatedAt: time.Now().Format("15:04 WIB")},
		},
	}
	s.tickets = append([]*ServiceTicket{t}, s.tickets...)
	cp := *t
	return &cp, nil
}

func (s *Store) UpdateServiceTicket(ticketID, status, priority, assignee, resolvedBy, note string) (*ServiceTicket, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, t := range s.tickets {
		if t.ID == ticketID {
			if status != "" {
				switch status {
				case "OPEN", "IN_PROGRESS", "RESOLVED":
					t.Status = status
				default:
					return nil, errors.New("status tiket tidak valid")
				}
			}
			if priority == "HIGH" || priority == "NORMAL" {
				t.Priority = priority
			}
			if a := strings.TrimSpace(assignee); a != "" {
				t.Assignee = a
			}
			if n := strings.TrimSpace(note); n != "" {
				t.ResolutionNote = n
			}
			nowStr := time.Now().Format("15:04 WIB")
			if status == "RESOLVED" {
				t.ResolvedBy = resolvedBy
				t.SLABadge = "Met SLA"
				msg := t.ResolutionNote
				if msg == "" {
					msg = t.Subject + " telah diselesaikan oleh tim FITX Care."
				}
				t.Messages = append(t.Messages, TicketMessage{
					ID: "msg-" + randomHex(2), Author: resolvedBy, Kind: "SYSTEM",
					Body: "Tiket diselesaikan: " + msg, CreatedAt: nowStr,
				})
				if t.MemberID != "" {
					s.pushNotificationLocked(t.MemberID, "Tiket Layanan Selesai ("+t.ID+")", msg, "access")
				}
			} else if status == "OPEN" && t.ResolvedBy != "" {
				t.ResolvedBy = ""
				t.SLABadge = "Reopened"
				t.Messages = append(t.Messages, TicketMessage{
					ID: "msg-" + randomHex(2), Author: resolvedBy, Kind: "SYSTEM",
					Body: "Tiket dibuka kembali untuk tindak lanjut.", CreatedAt: nowStr,
				})
			}
			cp := *t
			return &cp, nil
		}
	}
	return nil, errors.New("tiket layanan tidak ditemukan")
}

func (s *Store) AddTicketMessage(ticketID, author, kind, body string) (*ServiceTicket, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	body = strings.TrimSpace(body)
	if body == "" {
		return nil, errors.New("isi pesan/catatan tidak boleh kosong")
	}
	if kind != "MEMBER_REPLY" && kind != "INTERNAL" {
		kind = "INTERNAL"
	}
	for _, t := range s.tickets {
		if t.ID == ticketID {
			nowStr := time.Now().Format("15:04 WIB")
			t.Messages = append(t.Messages, TicketMessage{
				ID:        "msg-" + randomHex(2),
				Author:    author,
				Kind:      kind,
				Body:      body,
				CreatedAt: nowStr,
			})
			if t.Status == "OPEN" {
				t.Status = "IN_PROGRESS"
			}
			if kind == "MEMBER_REPLY" && t.MemberID != "" {
				s.pushNotificationLocked(t.MemberID, "Balasan FITX Care ("+t.ID+")", body, "access")
			}
			cp := *t
			return &cp, nil
		}
	}
	return nil, errors.New("tiket layanan tidak ditemukan")
}

func (s *Store) AdminUpdateMember(memberID, name, phone, homeClubID, tier, ecName, ecPhone string, waiver *bool) (*User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u, ok := s.usersByID[memberID]
	if !ok {
		return nil, errors.New("member tidak ditemukan")
	}
	if n := strings.TrimSpace(name); len(n) >= 2 {
		u.Name = n
	}
	if p := strings.TrimSpace(phone); p != "" {
		u.Phone = p
	}
	if c := strings.TrimSpace(homeClubID); c != "" {
		u.HomeClubID = c
	}
	if t := strings.TrimSpace(tier); t != "" {
		u.MembershipTier = t
	}
	u.EmergencyContactName = strings.TrimSpace(ecName)
	u.EmergencyContactPhone = strings.TrimSpace(ecPhone)
	if waiver != nil {
		u.HealthWaiverSigned = *waiver
	}
	cp := *u
	return &cp, nil
}

func (s *Store) AdminRecordPayment(memberID, planID, method, status string) (*PaymentRecord, *User, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	u, ok := s.usersByID[memberID]
	if !ok {
		return nil, nil, errors.New("member tidak ditemukan")
	}
	var plan *MembershipPlan
	for i := range s.plans {
		if s.plans[i].ID == planID {
			plan = &s.plans[i]
			break
		}
	}
	if plan == nil {
		return nil, nil, errors.New("paket membership tidak ditemukan")
	}
	if method == "" {
		method = "QRIS"
	}
	if status != "PENDING" {
		status = "PAID"
	}
	nowISO := time.Now().Format(time.RFC3339)
	rec := &PaymentRecord{
		OrderID:       "FITX-POS-" + strings.ToUpper(randomHex(3)),
		UserID:        u.ID,
		PlanID:        plan.ID,
		PlanName:      plan.Name,
		AmountIDR:     plan.PriceIDR,
		Provider:      "FrontDesk POS",
		PaymentMethod: method,
		Status:        status,
		SnapToken:     "pos_" + randomHex(4),
		CreatedAt:     nowISO,
	}
	if status == "PAID" {
		rec.PaidAt = nowISO
		switch plan.ID {
		case "pilatex-10":
			u.PilatexCredits += 10
		case "pt-5pack":
			u.PTSessions += 5
		default:
			u.MembershipTier = plan.Name
			u.MembershipStatus = "ACTIVE"
			u.FrozenUntil = ""
			u.MembershipExpiresAt = time.Now().AddDate(0, 0, plan.DurationDays).Format("02 Jan 2006")
		}
		s.pushNotificationLocked(u.ID, "Pembayaran Front-Desk Berhasil", fmt.Sprintf("%s (%s) via %s telah aktif.", plan.Name, rec.OrderID, method), "promo")
	}
	s.payments[rec.OrderID] = rec
	s.userPayments[u.ID] = append([]string{rec.OrderID}, s.userPayments[u.ID]...)
	cpRec := *rec
	cpUser := *u
	return &cpRec, &cpUser, nil
}

func (s *Store) RefundPayment(orderID string) (*PaymentRecord, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	rec, ok := s.payments[orderID]
	if !ok {
		return nil, errors.New("order pembayaran tidak ditemukan")
	}
	if rec.Status == "REFUNDED" {
		return nil, errors.New("order sudah direfund")
	}
	rec.Status = "REFUNDED"
	s.pushNotificationLocked(rec.UserID, "Refund Diproses ("+rec.OrderID+")", fmt.Sprintf("Pengembalian dana untuk %s sedang diproses ke metode pembayaran awal.", rec.PlanName), "promo")
	cp := *rec
	return &cp, nil
}

func (s *Store) BulkSetClubCrowd(preset, allowedClubID string) []Club {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.clubs {
		if allowedClubID != "" && s.clubs[i].ID != allowedClubID {
			continue
		}
		switch preset {
		case "RUSH_HOUR":
			s.clubs[i].CrowdLevel = "Active"
		case "LATE_NIGHT":
			s.clubs[i].CrowdLevel = "Quiet"
		default:
			if i%3 == 0 {
				s.clubs[i].CrowdLevel = "Active"
			} else if i%2 == 0 {
				s.clubs[i].CrowdLevel = "Moderate"
			} else {
				s.clubs[i].CrowdLevel = "Quiet"
			}
		}
	}
	out := make([]Club, len(s.clubs))
	copy(out, s.clubs)
	return out
}

func (s *Store) CreatePromo(code, discountLabel, targetPlan string, maxRedemptions int) (*PromoCode, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	code = strings.ToUpper(strings.TrimSpace(code))
	if len(code) < 3 {
		return nil, errors.New("kode promo minimal 3 karakter")
	}
	if maxRedemptions <= 0 {
		maxRedemptions = 50
	}
	if targetPlan == "" {
		targetPlan = "All Plans"
	}
	p := PromoCode{
		ID:             "prm-" + randomHex(2),
		Code:           code,
		DiscountLabel:  strings.TrimSpace(discountLabel),
		TargetPlan:     targetPlan,
		Redemptions:    0,
		MaxRedemptions: maxRedemptions,
		Active:         true,
	}
	s.promos = append([]PromoCode{p}, s.promos...)
	return &p, nil
}

func (s *Store) TogglePromo(promoID string) (*PromoCode, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.promos {
		if s.promos[i].ID == promoID {
			s.promos[i].Active = !s.promos[i].Active
			cp := s.promos[i]
			return &cp, nil
		}
	}
	return nil, errors.New("kode promo tidak ditemukan")
}

func (s *Store) ToggleAutomation(ruleID string) (*AutomationRule, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.automations {
		if s.automations[i].ID == ruleID {
			s.automations[i].Active = !s.automations[i].Active
			cp := s.automations[i]
			return &cp, nil
		}
	}
	return nil, errors.New("aturan automasi tidak ditemukan")
}
