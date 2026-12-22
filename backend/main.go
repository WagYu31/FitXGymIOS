package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"
)

type Server struct {
	store         *Store
	cache         Cache
	jwtSecret     string
	webhookSecret string
}

type ctxKey string

const userCtxKey ctxKey = "jwtClaims"

func NewServer(store *Store, cache Cache, jwtSecret, webhookSecret string) *Server {
	return &Server{
		store:         store,
		cache:         cache,
		jwtSecret:     jwtSecret,
		webhookSecret: webhookSecret,
	}
}

func (s *Server) Routes() http.Handler {
	mux := http.NewServeMux()

	mux.HandleFunc("GET /health", s.handleHealth)
	mux.HandleFunc("POST /api/v1/auth/login", s.handleLogin)
	mux.HandleFunc("POST /api/v1/auth/otp/request", s.handleRequestOTP)
	mux.HandleFunc("POST /api/v1/auth/otp/verify", s.handleVerifyOTP)

	mux.HandleFunc("GET /api/v1/clubs", s.handleListClubs)
	mux.HandleFunc("GET /api/v1/membership/plans", s.handleListPlans)
	mux.HandleFunc("POST /api/v1/payments/webhook", s.handlePaymentWebhook)

	// Authenticated member endpoints
	mux.Handle("GET /api/v1/profile", s.requireAuth(http.HandlerFunc(s.handleGetProfile)))
	mux.Handle("PUT /api/v1/profile", s.requireAuth(http.HandlerFunc(s.handleUpdateProfile)))
	mux.Handle("DELETE /api/v1/profile", s.requireAuth(http.HandlerFunc(s.handleDeleteProfile)))
	mux.Handle("GET /api/v1/classes", s.requireAuth(http.HandlerFunc(s.handleListClasses)))
	mux.Handle("POST /api/v1/bookings", s.requireAuth(http.HandlerFunc(s.handleBookClass)))
	mux.Handle("DELETE /api/v1/bookings/{classID}", s.requireAuth(http.HandlerFunc(s.handleCancelBooking)))
	mux.Handle("POST /api/v1/bookings/{classID}/promote", s.requireAuth(http.HandlerFunc(s.handlePromoteWaitlist)))
	mux.Handle("POST /api/v1/bookings/{classID}/checkin", s.requireAuth(http.HandlerFunc(s.handleClassCheckIn)))
	mux.Handle("POST /api/v1/bookings/{classID}/review", s.requireAuth(http.HandlerFunc(s.handleClassReview)))
	mux.Handle("POST /api/v1/membership/freeze", s.requireAuth(http.HandlerFunc(s.handleFreezeMembership)))
	mux.Handle("POST /api/v1/membership/unfreeze", s.requireAuth(http.HandlerFunc(s.handleUnfreezeMembership)))
	mux.Handle("GET /api/v1/pt/trainers", s.requireAuth(http.HandlerFunc(s.handleListTrainers)))
	mux.Handle("GET /api/v1/pt/sessions", s.requireAuth(http.HandlerFunc(s.handleListPTSessions)))
	mux.Handle("POST /api/v1/pt/sessions", s.requireAuth(http.HandlerFunc(s.handleBookPTSession)))
	mux.Handle("POST /api/v1/pt/sessions/{sessionID}/complete", s.requireAuth(http.HandlerFunc(s.handleCompletePTSession)))
	mux.Handle("DELETE /api/v1/pt/sessions/{sessionID}", s.requireAuth(http.HandlerFunc(s.handleCancelPTSession)))
	mux.Handle("POST /api/v1/checkin/qr", s.requireAuth(http.HandlerFunc(s.handleGenerateQR)))
	mux.Handle("POST /api/v1/checkin/verify", s.requireAuth(http.HandlerFunc(s.handleVerifyQR)))
	mux.Handle("POST /api/v1/payments/checkout", s.requireAuth(http.HandlerFunc(s.handleCheckout)))
	mux.Handle("GET /api/v1/payments", s.requireAuth(http.HandlerFunc(s.handleListPayments)))
	mux.Handle("GET /api/v1/summary", s.requireAuth(http.HandlerFunc(s.handleSummary)))
	mux.Handle("POST /api/v1/summary/inbody", s.requireAuth(http.HandlerFunc(s.handleLogInBody)))
	mux.Handle("PUT /api/v1/summary/goals", s.requireAuth(http.HandlerFunc(s.handleUpdateGoals)))
	mux.Handle("POST /api/v1/workouts/complete", s.requireAuth(http.HandlerFunc(s.handleCompleteWorkout)))
	mux.Handle("GET /api/v1/notifications", s.requireAuth(http.HandlerFunc(s.handleNotifications)))

	// Coach / Personal Trainer endpoints (server-side JWT RBAC)
	coachGuard := func(h http.HandlerFunc) http.Handler {
		return s.requireAuth(s.requireRole(h, "COACH", "CLUB_STAFF", "SUPER_ADMIN"))
	}
	mux.Handle("GET /api/v1/coach/dashboard", coachGuard(s.handleCoachDashboard))
	mux.Handle("POST /api/v1/coach/classes/{classID}/roster/{memberID}/checkin", coachGuard(s.handleCoachCheckInMember))
	mux.Handle("POST /api/v1/coach/classes/{classID}/roster/{memberID}/promote", coachGuard(s.handleCoachPromoteMember))
	mux.Handle("POST /api/v1/coach/pt/{sessionID}/complete", coachGuard(s.handleCoachCompletePT))
	mux.Handle("POST /api/v1/coach/members/{memberID}/inbody", coachGuard(s.handleCoachLogInBody))

	// Web Admin Portal endpoints (CLUB_STAFF & SUPER_ADMIN)
	adminGuard := func(h http.HandlerFunc) http.Handler {
		return s.requireAuth(s.requireRole(h, "CLUB_STAFF", "SUPER_ADMIN"))
	}
	hqGuard := func(h http.HandlerFunc) http.Handler {
		return s.requireAuth(s.requireRole(h, "SUPER_ADMIN"))
	}
	mux.Handle("GET /api/v1/admin/overview", adminGuard(s.handleAdminOverview))
	mux.Handle("PUT /api/v1/admin/clubs/{clubID}/crowd", adminGuard(s.handleAdminUpdateCrowd))
	mux.Handle("POST /api/v1/admin/clubs/crowd/bulk", adminGuard(s.handleAdminBulkCrowd))
	mux.Handle("POST /api/v1/admin/members", adminGuard(s.handleAdminCreateMember))
	mux.Handle("PUT /api/v1/admin/members/{memberID}", adminGuard(s.handleAdminUpdateMember))
	mux.Handle("POST /api/v1/admin/members/{memberID}/freeze", adminGuard(s.handleAdminFreezeMember))
	mux.Handle("POST /api/v1/admin/members/{memberID}/unfreeze", adminGuard(s.handleAdminUnfreezeMember))
	mux.Handle("POST /api/v1/admin/members/{memberID}/reset-strikes", adminGuard(s.handleAdminResetStrikes))
	mux.Handle("POST /api/v1/admin/members/{memberID}/credits", hqGuard(s.handleAdminAdjustCredits))
	mux.Handle("POST /api/v1/admin/checkins/manual", adminGuard(s.handleAdminManualCheckIn))
	mux.Handle("POST /api/v1/admin/classes", adminGuard(s.handleAdminCreateClass))
	mux.Handle("PUT /api/v1/admin/classes/{classID}", adminGuard(s.handleAdminUpdateClass))
	mux.Handle("DELETE /api/v1/admin/classes/{classID}", adminGuard(s.handleAdminDeleteClass))
	mux.Handle("POST /api/v1/admin/classes/{classID}/enroll", adminGuard(s.handleAdminEnrollClass))
	mux.Handle("POST /api/v1/admin/coaches", adminGuard(s.handleAdminCreateCoach))
	mux.Handle("PUT /api/v1/admin/coaches/{trainerID}", adminGuard(s.handleAdminUpdateCoach))
	mux.Handle("POST /api/v1/admin/pt/book", adminGuard(s.handleAdminBookPT))
	mux.Handle("PUT /api/v1/admin/plans/{planID}", hqGuard(s.handleAdminUpdatePlan))
	mux.Handle("POST /api/v1/admin/payments/manual", adminGuard(s.handleAdminManualPayment))
	mux.Handle("POST /api/v1/admin/payments/{orderID}/settle", hqGuard(s.handleAdminSettlePayment))
	mux.Handle("POST /api/v1/admin/payments/{orderID}/refund", hqGuard(s.handleAdminRefundPayment))
	mux.Handle("POST /api/v1/admin/promos", hqGuard(s.handleAdminCreatePromo))
	mux.Handle("PUT /api/v1/admin/promos/{promoID}/toggle", hqGuard(s.handleAdminTogglePromo))
	mux.Handle("PUT /api/v1/admin/automations/{ruleID}/toggle", adminGuard(s.handleAdminToggleAutomation))
	mux.Handle("POST /api/v1/admin/tickets", adminGuard(s.handleAdminCreateTicket))
	mux.Handle("PUT /api/v1/admin/tickets/{ticketID}", adminGuard(s.handleAdminUpdateTicket))
	mux.Handle("POST /api/v1/admin/tickets/{ticketID}/messages", adminGuard(s.handleAdminTicketMessage))
	mux.Handle("POST /api/v1/admin/broadcast", adminGuard(s.handleAdminBroadcast))

	// Serve FITX Web Admin Portal statically from ../web (or WEB_DIR) with no-store so UI edits show immediately
	webDir := resolveWebDir()
	if webDir != "" {
		fs := http.StripPrefix("/admin/", http.FileServer(http.Dir(webDir)))
		mux.Handle("GET /admin/", http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.Header().Set("Cache-Control", "no-store")
			fs.ServeHTTP(w, r)
		}))
		mux.HandleFunc("GET /admin", func(w http.ResponseWriter, r *http.Request) {
			http.Redirect(w, r, "/admin/", http.StatusTemporaryRedirect)
		})
		mux.HandleFunc("GET /{$}", func(w http.ResponseWriter, r *http.Request) {
			http.Redirect(w, r, "/admin/", http.StatusTemporaryRedirect)
		})
	}

	return s.corsMiddleware(mux)
}

func (s *Server) handleHealth(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, http.StatusOK, map[string]any{
		"status": "ok",
		"service": "fitxgym-api",
		"cache": s.cache.BackendName(),
		"timestamp": time.Now().Format(time.RFC3339),
	})
}

func (s *Server) handleLogin(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Email    string `json:"email"`
		Password string `json:"password"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || !strings.Contains(req.Email, "@") {
		writeError(w, http.StatusBadRequest, "Valid email and password are required")
		return
	}
	user, err := s.store.Authenticate(strings.TrimSpace(req.Email), req.Password)
	if err != nil {
		writeError(w, http.StatusUnauthorized, err.Error())
		return
	}
	token, err := signJWT(JWTClaims{
		Sub:            user.ID,
		Email:          user.Email,
		Name:           user.Name,
		Role:           user.Role,
		AssignedClubID: user.AssignedClubID,
		Iat:            time.Now().Unix(),
		Exp:            time.Now().Add(24 * time.Hour).Unix(),
	}, s.jwtSecret)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "failed to issue token")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"access_token": token,
		"token_type":   "Bearer",
		"expires_in":   86400,
		"user":         user,
	})
}

func (s *Server) handleRequestOTP(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Phone string `json:"phone"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || len(strings.TrimSpace(req.Phone)) < 8 {
		writeError(w, http.StatusBadRequest, "Valid WhatsApp/SMS phone number required")
		return
	}
	phone := strings.TrimSpace(req.Phone)
	code := randomOTP()
	_ = s.cache.SetEX("otp:"+phone, code, 5*time.Minute)
	writeJSON(w, http.StatusOK, map[string]any{
		"message":    "OTP sent via WhatsApp/SMS Gateway",
		"phone":      phone,
		"ttl_sec":    300,
		"demo_code":  code, // shortcut: exposed for local/interview testing; remove in prod SMS gateway integration
	})
}

func (s *Server) handleVerifyOTP(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Phone string `json:"phone"`
		Code  string `json:"code"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "Invalid request")
		return
	}
	phone := strings.TrimSpace(req.Phone)
	stored, ok := s.cache.Get("otp:" + phone)
	if !ok || stored != strings.TrimSpace(req.Code) {
		writeError(w, http.StatusUnauthorized, "Invalid or expired OTP code")
		return
	}
	_ = s.cache.Del("otp:" + phone)

	user, _ := s.store.GetUser("FITX-ID-240798")
	user.Phone = phone
	token, _ := signJWT(JWTClaims{
		Sub:            user.ID,
		Email:          user.Email,
		Name:           user.Name,
		Role:           user.Role,
		AssignedClubID: user.AssignedClubID,
		Iat:            time.Now().Unix(),
		Exp:            time.Now().Add(24 * time.Hour).Unix(),
	}, s.jwtSecret)

	writeJSON(w, http.StatusOK, map[string]any{
		"access_token": token,
		"token_type":   "Bearer",
		"user":         user,
	})
}

func (s *Server) handleListClubs(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, http.StatusOK, map[string]any{
		"clubs": s.store.ListClubs(),
	})
}

func (s *Server) handleListClasses(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	category := r.URL.Query().Get("category")
	writeJSON(w, http.StatusOK, map[string]any{
		"classes": s.store.ListClasses(claims.Sub, category),
	})
}

func (s *Server) handleBookClass(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		ClassID    string `json:"class_id"`
		SlotLabel  string `json:"slot_label"`
		SpotNumber int    `json:"spot_number"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.ClassID == "" {
		writeError(w, http.StatusBadRequest, "class_id is required")
		return
	}
	updated, user, err := s.store.BookClass(claims.Sub, req.ClassID, req.SlotLabel, req.SpotNumber)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"class": updated, "user": user})
}

func (s *Server) handleCancelBooking(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	classID := r.PathValue("classID")
	isLate := r.URL.Query().Get("late") == "true"
	updated, user, err := s.store.CancelBooking(claims.Sub, classID, isLate)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"class": updated, "user": user})
}

func (s *Server) handlePromoteWaitlist(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	classID := r.PathValue("classID")
	updated, user, err := s.store.PromoteWaitlistDemo(claims.Sub, classID)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"class": updated, "user": user})
}

func (s *Server) handleClassCheckIn(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	classID := r.PathValue("classID")
	updated, err := s.store.CheckInClass(claims.Sub, classID)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"class": updated})
}

func (s *Server) handleClassReview(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	classID := r.PathValue("classID")
	var req struct {
		Rating int    `json:"rating"`
		Review string `json:"review"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid review payload")
		return
	}
	updated, sum, err := s.store.ReviewAndCompleteClass(claims.Sub, classID, req.Rating, req.Review)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"class": updated, "summary": sum})
}

// handleGenerateQR mints a 60-second signed QR turnstile token tracked in Redis to prevent screenshot replay.
func (s *Server) handleGenerateQR(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		ClubID string `json:"club_id"`
	}
	_ = json.NewDecoder(r.Body).Decode(&req)
	if req.ClubID == "" {
		req.ClubID = "bintaro"
	}
	jti := randomHex(6)
	ttl := 60 * time.Second
	exp := time.Now().Add(ttl).Unix()
	qrToken := signQRPayload(jti, claims.Sub, req.ClubID, exp, s.jwtSecret)
	_ = s.cache.SetEX("qr:"+jti, claims.Sub, ttl)

	writeJSON(w, http.StatusOK, map[string]any{
		"qr_token":   qrToken,
		"jti":        jti,
		"club_id":    req.ClubID,
		"club_name":  s.store.ClubName(req.ClubID),
		"expires_at": exp,
		"ttl_sec":    60,
	})
}

// handleVerifyQR validates signature + expiry + single-use Redis JTI + active membership,
// unlocks the 24/7 turnstile, AND auto-checks in CONFIRMED regular studio classes.
func (s *Server) handleVerifyQR(w http.ResponseWriter, r *http.Request) {
	var req struct {
		QRToken string `json:"qr_token"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.QRToken == "" {
		writeError(w, http.StatusBadRequest, "qr_token is required")
		return
	}
	jti, userID, clubID, _, err := verifyQRSignature(req.QRToken, s.jwtSecret)
	if err != nil {
		writeError(w, http.StatusUnauthorized, err.Error())
		return
	}
	if _, ok := s.cache.Get("qr:" + jti); !ok {
		writeError(w, http.StatusConflict, "QR token already used or expired (anti-replay triggered)")
		return
	}
	rec, classes, err := s.store.RecordGateCheckIn(userID, clubID)
	if err != nil {
		writeError(w, http.StatusForbidden, err.Error())
		return
	}
	_ = s.cache.Del("qr:" + jti)
	writeJSON(w, http.StatusOK, map[string]any{
		"verified": true,
		"checkin":  rec,
		"classes":  classes,
	})
}

func (s *Server) handleGetProfile(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	user, ok := s.store.GetUser(claims.Sub)
	if !ok {
		writeError(w, http.StatusNotFound, "member profile not found")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleUpdateProfile(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		Name                  string  `json:"name"`
		Phone                 string  `json:"phone"`
		HomeClubID            string  `json:"home_club_id"`
		EmergencyContactName  string  `json:"emergency_contact_name"`
		EmergencyContactPhone string  `json:"emergency_contact_phone"`
		HealthWaiverSigned    *bool   `json:"health_waiver_signed"`
		AvatarBase64          *string `json:"avatar_base64"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid profile payload")
		return
	}
	user, err := s.store.UpdateProfile(
		claims.Sub,
		req.Name,
		req.Phone,
		req.HomeClubID,
		req.EmergencyContactName,
		req.EmergencyContactPhone,
		req.HealthWaiverSigned,
		req.AvatarBase64,
	)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleDeleteProfile(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	scheduledDate, err := s.store.ScheduleAccountDeletion(claims.Sub)
	if err != nil {
		writeError(w, http.StatusInternalServerError, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"status":         "scheduled_for_deletion",
		"scheduled_date": scheduledDate,
		"message":        fmt.Sprintf("Permintaan hapus akun diterima. Data dihapus permanen pada %s.", scheduledDate),
	})
}

func (s *Server) handleFreezeMembership(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		Days int `json:"days"`
	}
	_ = json.NewDecoder(r.Body).Decode(&req)
	user, err := s.store.FreezeMembership(claims.Sub, req.Days)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleUnfreezeMembership(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	user, err := s.store.UnfreezeMembership(claims.Sub)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleListTrainers(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, http.StatusOK, map[string]any{"trainers": s.store.ListTrainers()})
}

func (s *Server) handleListPTSessions(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	writeJSON(w, http.StatusOK, map[string]any{"sessions": s.store.ListPTSessions(claims.Sub)})
}

func (s *Server) handleBookPTSession(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		TrainerID string `json:"trainer_id"`
		SlotLabel string `json:"slot_label"`
		FocusGoal string `json:"focus_goal"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.TrainerID == "" {
		writeError(w, http.StatusBadRequest, "trainer_id is required")
		return
	}
	rec, user, err := s.store.BookPTSession(claims.Sub, req.TrainerID, req.SlotLabel, req.FocusGoal)
	if err != nil {
		status := http.StatusConflict
		if strings.Contains(err.Error(), "FROZEN") {
			status = http.StatusForbidden
		}
		writeError(w, status, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"session": rec, "user": user})
}

func (s *Server) handleCompletePTSession(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	sessionID := r.PathValue("sessionID")
	var req struct {
		Rating int `json:"rating"`
	}
	_ = json.NewDecoder(r.Body).Decode(&req)
	rec, sum, err := s.store.CompletePTSession(claims.Sub, sessionID, req.Rating)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"session": rec, "summary": sum})
}

func (s *Server) handleCancelPTSession(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	sessionID := r.PathValue("sessionID")
	user, err := s.store.CancelPTSession(claims.Sub, sessionID)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleListPlans(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, http.StatusOK, map[string]any{
		"plans": s.store.ListPlans(),
	})
}

func (s *Server) handleCheckout(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		PlanID        string `json:"plan_id"`
		PaymentMethod string `json:"payment_method"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.PlanID == "" {
		writeError(w, http.StatusBadRequest, "plan_id is required")
		return
	}
	if req.PaymentMethod == "" {
		req.PaymentMethod = "QRIS"
	}
	rec, err := s.store.CreatePayment(claims.Sub, req.PlanID, req.PaymentMethod)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	sig := midtransWebhookSignature(rec.OrderID, "200", rec.AmountIDR, s.webhookSecret)
	writeJSON(w, http.StatusCreated, map[string]any{
		"payment":            rec,
		"checkout_url":       fmt.Sprintf("https://app.sandbox.midtrans.com/snap/v2/vtweb/%s", rec.SnapToken),
		"demo_webhook_sig":   sig, // shortcut: enables one-tap sandbox settlement from iOS demo
	})
}

func (s *Server) handlePaymentWebhook(w http.ResponseWriter, r *http.Request) {
	var req struct {
		OrderID      string `json:"order_id"`
		StatusCode   string `json:"status_code"`
		GrossAmount  int    `json:"gross_amount"`
		SignatureKey string `json:"signature_key"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.OrderID == "" {
		writeError(w, http.StatusBadRequest, "invalid webhook payload")
		return
	}
	expected := midtransWebhookSignature(req.OrderID, req.StatusCode, req.GrossAmount, s.webhookSecret)
	if req.SignatureKey != expected {
		writeError(w, http.StatusForbidden, "invalid payment webhook signature")
		return
	}
	rec, user, err := s.store.SettlePayment(req.OrderID)
	if err != nil {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"payment": rec,
		"user":    user,
	})
}

func (s *Server) handleListPayments(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	writeJSON(w, http.StatusOK, map[string]any{
		"payments": s.store.ListPayments(claims.Sub),
	})
}

func (s *Server) handleSummary(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	writeJSON(w, http.StatusOK, s.store.GetSummary(claims.Sub))
}

func (s *Server) handleLogInBody(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		WeightKG   float64 `json:"weight_kg"`
		MuscleKG   float64 `json:"muscle_kg"`
		BodyFatPct float64 `json:"body_fat_pct"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid InBody payload")
		return
	}
	updated, err := s.store.LogInBody(claims.Sub, req.WeightKG, req.MuscleKG, req.BodyFatPct)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, updated)
}

func (s *Server) handleUpdateGoals(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		MoveGoal        int `json:"move_goal"`
		ExerciseGoal    int `json:"exercise_goal"`
		WeeklyVisitGoal int `json:"weekly_visit_goal"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid goals payload")
		return
	}
	updated := s.store.UpdateSummaryGoals(claims.Sub, req.MoveGoal, req.ExerciseGoal, req.WeeklyVisitGoal)
	writeJSON(w, http.StatusOK, updated)
}

func (s *Server) handleCompleteWorkout(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		Title   string `json:"title"`
		Minutes int    `json:"minutes"`
		Kcal    int    `json:"kcal"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.Minutes <= 0 || req.Kcal <= 0 {
		writeError(w, http.StatusBadRequest, "valid title, minutes, and kcal required")
		return
	}
	if req.Title == "" {
		req.Title = "FITX Session"
	}
	updated := s.store.CompleteWorkout(claims.Sub, req.Title, req.Minutes, req.Kcal)
	writeJSON(w, http.StatusOK, updated)
}

func (s *Server) handleNotifications(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	writeJSON(w, http.StatusOK, map[string]any{
		"notifications": s.store.GetNotifications(claims.Sub),
	})
}

// --- Coach Handlers ---

func (s *Server) handleCoachDashboard(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	writeJSON(w, http.StatusOK, s.store.GetCoachDashboard(claims.Sub))
}

func (s *Server) handleCoachCheckInMember(w http.ResponseWriter, r *http.Request) {
	classID := r.PathValue("classID")
	memberID := r.PathValue("memberID")
	cls, err := s.store.CheckInClass(memberID, classID)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"class": cls})
}

func (s *Server) handleCoachPromoteMember(w http.ResponseWriter, r *http.Request) {
	classID := r.PathValue("classID")
	memberID := r.PathValue("memberID")
	cls, user, err := s.store.PromoteWaitlistDemo(memberID, classID)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"class": cls, "user": user})
}

func (s *Server) handleCoachCompletePT(w http.ResponseWriter, r *http.Request) {
	sessionID := r.PathValue("sessionID")
	rec, err := s.store.CoachCompletePTSession(sessionID)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"session": rec})
}

func (s *Server) handleCoachLogInBody(w http.ResponseWriter, r *http.Request) {
	memberID := r.PathValue("memberID")
	var req struct {
		WeightKG   float64 `json:"weight_kg"`
		MuscleKG   float64 `json:"muscle_kg"`
		BodyFatPct float64 `json:"body_fat_pct"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid InBody payload")
		return
	}
	updated, err := s.store.LogInBody(memberID, req.WeightKG, req.MuscleKG, req.BodyFatPct)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"summary": updated})
}

// --- Admin Handlers ---

func (s *Server) handleAdminOverview(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	writeJSON(w, http.StatusOK, s.store.GetAdminOverview(claims.Sub))
}

func (s *Server) handleAdminUpdateCrowd(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	clubID := r.PathValue("clubID")
	if claims.Role == "CLUB_STAFF" && claims.AssignedClubID != "" && claims.AssignedClubID != clubID {
		writeError(w, http.StatusForbidden, "CLUB_STAFF hanya dapat mengubah cabang yang ditugaskan ("+claims.AssignedClubID+")")
		return
	}
	var req struct {
		CrowdLevel string `json:"crowd_level"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid payload")
		return
	}
	club, err := s.store.UpdateClubCrowd(clubID, req.CrowdLevel)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"club": club})
}

func (s *Server) handleAdminFreezeMember(w http.ResponseWriter, r *http.Request) {
	memberID := r.PathValue("memberID")
	var req struct {
		Days int `json:"days"`
	}
	_ = json.NewDecoder(r.Body).Decode(&req)
	user, err := s.store.FreezeMembership(memberID, req.Days)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleAdminUnfreezeMember(w http.ResponseWriter, r *http.Request) {
	memberID := r.PathValue("memberID")
	user, err := s.store.UnfreezeMembership(memberID)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleAdminAdjustCredits(w http.ResponseWriter, r *http.Request) {
	memberID := r.PathValue("memberID")
	var req struct {
		PilatexDelta int    `json:"pilatex_delta"`
		PTDelta      int    `json:"pt_delta"`
		Note         string `json:"note"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid credit payload")
		return
	}
	user, err := s.store.AdjustMemberCredits(memberID, req.PilatexDelta, req.PTDelta, req.Note)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": user})
}

func (s *Server) handleAdminCreateClass(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		Title         string `json:"title"`
		Category      string `json:"category"`
		Level         string `json:"level"`
		Studio        string `json:"studio"`
		Instructor    string `json:"instructor"`
		ScheduleLabel string `json:"schedule_label"`
		ClubID        string `json:"club_id"`
		Minutes       int    `json:"minutes"`
		Kcal          int    `json:"kcal"`
		Capacity      int    `json:"capacity"`
		CreditCost    int    `json:"credit_cost"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid class payload")
		return
	}
	if claims.Role == "CLUB_STAFF" && claims.AssignedClubID != "" {
		req.ClubID = claims.AssignedClubID
	}
	cls, err := s.store.CreateClass(req.Title, req.Category, req.Level, req.Studio, req.Instructor, req.ScheduleLabel, req.ClubID, req.Minutes, req.Kcal, req.Capacity, req.CreditCost)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"class": cls})
}

func (s *Server) handleAdminCreateCoach(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		Name      string   `json:"name"`
		Email     string   `json:"email"`
		Password  string   `json:"password"`
		Phone     string   `json:"phone"`
		Specialty string   `json:"specialty"`
		ClubID    string   `json:"club_id"`
		ImageName string   `json:"image_name"`
		Slots     []string `json:"slots"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid coach payload")
		return
	}
	if claims.Role == "CLUB_STAFF" && claims.AssignedClubID != "" {
		req.ClubID = claims.AssignedClubID
	}
	coach, err := s.store.CreateCoach(req.Name, req.Email, req.Password, req.Phone, req.Specialty, req.ClubID, req.ImageName, req.Slots)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"coach": coach})
}

func (s *Server) handleAdminUpdateCoach(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	trainerID := r.PathValue("trainerID")
	var req struct {
		Name      string   `json:"name"`
		Phone     string   `json:"phone"`
		Specialty string   `json:"specialty"`
		ClubID    string   `json:"club_id"`
		ImageName string   `json:"image_name"`
		Status    string   `json:"status"`
		Slots     []string `json:"slots"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid coach update payload")
		return
	}
	if claims.Role == "CLUB_STAFF" && claims.AssignedClubID != "" && req.ClubID != "" && req.ClubID != claims.AssignedClubID {
		writeError(w, http.StatusForbidden, "CLUB_STAFF hanya dapat mengelola coach di cabangnya ("+claims.AssignedClubID+")")
		return
	}
	coach, err := s.store.UpdateCoach(trainerID, req.Name, req.Phone, req.Specialty, req.ClubID, req.ImageName, req.Status, req.Slots)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"coach": coach})
}

func (s *Server) handleAdminCreateMember(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		Name                  string `json:"name"`
		Email                 string `json:"email"`
		Phone                 string `json:"phone"`
		HomeClubID            string `json:"home_club_id"`
		Tier                  string `json:"membership_tier"`
		EmergencyContactName  string `json:"emergency_contact_name"`
		EmergencyContactPhone string `json:"emergency_contact_phone"`
		PilatexCredits        int    `json:"pilatex_credits"`
		PTSessions            int    `json:"pt_sessions"`
		HealthWaiverSigned    bool   `json:"health_waiver_signed"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid member payload")
		return
	}
	if claims.Role == "CLUB_STAFF" && claims.AssignedClubID != "" {
		req.HomeClubID = claims.AssignedClubID
	}
	u, err := s.store.CreateMember(req.Name, req.Email, req.Phone, req.HomeClubID, req.Tier, req.EmergencyContactName, req.EmergencyContactPhone, req.PilatexCredits, req.PTSessions, req.HealthWaiverSigned)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"user": u})
}

func (s *Server) handleAdminResetStrikes(w http.ResponseWriter, r *http.Request) {
	memberID := r.PathValue("memberID")
	u, err := s.store.ResetMemberStrikes(memberID)
	if err != nil {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"user": u})
}

func (s *Server) handleAdminManualCheckIn(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		MemberID string `json:"member_id"`
		ClubID   string `json:"club_id"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.MemberID == "" {
		writeError(w, http.StatusBadRequest, "member_id wajib diisi")
		return
	}
	if claims.Role == "CLUB_STAFF" && claims.AssignedClubID != "" {
		req.ClubID = claims.AssignedClubID
	}
	if req.ClubID == "" {
		req.ClubID = "bintaro"
	}
	rec, _, err := s.store.RecordGateCheckIn(req.MemberID, req.ClubID)
	if err != nil {
		writeError(w, http.StatusForbidden, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"checkin": rec})
}

func (s *Server) handleAdminUpdateClass(w http.ResponseWriter, r *http.Request) {
	classID := r.PathValue("classID")
	var req struct {
		Title         string `json:"title"`
		Category      string `json:"category"`
		Instructor    string `json:"instructor"`
		ScheduleLabel string `json:"schedule_label"`
		ClubID        string `json:"club_id"`
		Minutes       int    `json:"minutes"`
		Kcal          int    `json:"kcal"`
		Capacity      int    `json:"capacity"`
		CreditCost    int    `json:"credit_cost"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid class update payload")
		return
	}
	cls, err := s.store.UpdateClass(classID, req.Title, req.Category, req.Instructor, req.ScheduleLabel, req.ClubID, req.Minutes, req.Kcal, req.Capacity, req.CreditCost)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"class": cls})
}

func (s *Server) handleAdminDeleteClass(w http.ResponseWriter, r *http.Request) {
	classID := r.PathValue("classID")
	if err := s.store.DeleteClass(classID); err != nil {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"deleted": classID})
}

func (s *Server) handleAdminUpdatePlan(w http.ResponseWriter, r *http.Request) {
	planID := r.PathValue("planID")
	var req struct {
		Tagline      string `json:"tagline"`
		PriceIDR     int    `json:"price_idr"`
		DurationDays int    `json:"duration_days"`
		Popular      *bool  `json:"popular"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid plan payload")
		return
	}
	plan, err := s.store.UpdatePlan(planID, req.Tagline, req.PriceIDR, req.DurationDays, req.Popular)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"plan": plan})
}

func (s *Server) handleAdminSettlePayment(w http.ResponseWriter, r *http.Request) {
	orderID := r.PathValue("orderID")
	rec, user, err := s.store.SettlePayment(orderID)
	if err != nil {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"payment": rec, "user": user})
}

func (s *Server) handleAdminCreateTicket(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		MemberID    string `json:"member_id"`
		MemberName  string `json:"member_name"`
		ClubID      string `json:"club_id"`
		Category    string `json:"category"`
		Priority    string `json:"priority"`
		Subject     string `json:"subject"`
		Description string `json:"description"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid ticket payload")
		return
	}
	if claims.Role == "CLUB_STAFF" && claims.AssignedClubID != "" {
		req.ClubID = claims.AssignedClubID
	}
	t, err := s.store.CreateServiceTicket(req.MemberID, req.MemberName, req.ClubID, req.Category, req.Priority, req.Subject, req.Description)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"ticket": t})
}

func (s *Server) handleAdminUpdateTicket(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	ticketID := r.PathValue("ticketID")
	var req struct {
		Status         string `json:"status"`
		Priority       string `json:"priority"`
		Assignee       string `json:"assignee"`
		ResolutionNote string `json:"resolution_note"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid ticket update payload")
		return
	}
	t, err := s.store.UpdateServiceTicket(ticketID, req.Status, req.Priority, req.Assignee, claims.Name, req.ResolutionNote)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"ticket": t})
}

func (s *Server) handleAdminTicketMessage(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	ticketID := r.PathValue("ticketID")
	var req struct {
		Kind string `json:"kind"`
		Body string `json:"body"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid ticket message payload")
		return
	}
	t, err := s.store.AddTicketMessage(ticketID, claims.Name, req.Kind, req.Body)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"ticket": t})
}

func (s *Server) handleAdminBroadcast(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		TargetMemberID string `json:"target_member_id"`
		Title          string `json:"title"`
		Body           string `json:"body"`
		Category       string `json:"category"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid broadcast payload")
		return
	}
	rec, err := s.store.BroadcastNotification(claims.Name, req.TargetMemberID, req.Title, req.Body, req.Category)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"sent_count": rec.SentCount, "broadcast": rec})
}

func (s *Server) handleAdminUpdateMember(w http.ResponseWriter, r *http.Request) {
	memberID := r.PathValue("memberID")
	var req struct {
		Name                  string `json:"name"`
		Phone                 string `json:"phone"`
		HomeClubID            string `json:"home_club_id"`
		MembershipTier        string `json:"membership_tier"`
		EmergencyContactName  string `json:"emergency_contact_name"`
		EmergencyContactPhone string `json:"emergency_contact_phone"`
		HealthWaiverSigned    *bool  `json:"health_waiver_signed"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid member update payload")
		return
	}
	u, err := s.store.AdminUpdateMember(memberID, req.Name, req.Phone, req.HomeClubID, req.MembershipTier, req.EmergencyContactName, req.EmergencyContactPhone, req.HealthWaiverSigned)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"member": u})
}

func (s *Server) handleAdminEnrollClass(w http.ResponseWriter, r *http.Request) {
	classID := r.PathValue("classID")
	var req struct {
		MemberID   string `json:"member_id"`
		SlotLabel  string `json:"slot_label"`
		SpotNumber int    `json:"spot_number"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.MemberID == "" {
		writeError(w, http.StatusBadRequest, "member_id wajib dipilih")
		return
	}
	cls, user, err := s.store.BookClass(req.MemberID, classID, req.SlotLabel, req.SpotNumber)
	if err != nil {
		writeError(w, http.StatusConflict, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"class": cls, "user": user})
}

func (s *Server) handleAdminBookPT(w http.ResponseWriter, r *http.Request) {
	var req struct {
		MemberID  string `json:"member_id"`
		TrainerID string `json:"trainer_id"`
		SlotLabel string `json:"slot_label"`
		FocusGoal string `json:"focus_goal"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.MemberID == "" || req.TrainerID == "" {
		writeError(w, http.StatusBadRequest, "member_id dan trainer_id wajib dipilih")
		return
	}
	sess, user, err := s.store.BookPTSession(req.MemberID, req.TrainerID, req.SlotLabel, req.FocusGoal)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"session": sess, "user": user})
}

func (s *Server) handleAdminManualPayment(w http.ResponseWriter, r *http.Request) {
	var req struct {
		MemberID      string `json:"member_id"`
		PlanID        string `json:"plan_id"`
		PaymentMethod string `json:"payment_method"`
		Status        string `json:"status"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.MemberID == "" || req.PlanID == "" {
		writeError(w, http.StatusBadRequest, "member_id dan plan_id wajib diisi")
		return
	}
	rec, user, err := s.store.AdminRecordPayment(req.MemberID, req.PlanID, req.PaymentMethod, req.Status)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"payment": rec, "user": user})
}

func (s *Server) handleAdminRefundPayment(w http.ResponseWriter, r *http.Request) {
	rec, err := s.store.RefundPayment(r.PathValue("orderID"))
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"payment": rec})
}

func (s *Server) handleAdminBulkCrowd(w http.ResponseWriter, r *http.Request) {
	claims := claimsFromCtx(r.Context())
	var req struct {
		Preset string `json:"preset"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid crowd preset payload")
		return
	}
	scopeClub := ""
	if claims.Role == "CLUB_STAFF" {
		scopeClub = claims.AssignedClubID
	}
	clubs := s.store.BulkSetClubCrowd(req.Preset, scopeClub)
	writeJSON(w, http.StatusOK, map[string]any{"clubs": clubs})
}

func (s *Server) handleAdminCreatePromo(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Code           string `json:"code"`
		DiscountLabel  string `json:"discount_label"`
		TargetPlan     string `json:"target_plan"`
		MaxRedemptions int    `json:"max_redemptions"`
	}
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid promo payload")
		return
	}
	p, err := s.store.CreatePromo(req.Code, req.DiscountLabel, req.TargetPlan, req.MaxRedemptions)
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusCreated, map[string]any{"promo": p})
}

func (s *Server) handleAdminTogglePromo(w http.ResponseWriter, r *http.Request) {
	p, err := s.store.TogglePromo(r.PathValue("promoID"))
	if err != nil {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"promo": p})
}

func (s *Server) handleAdminToggleAutomation(w http.ResponseWriter, r *http.Request) {
	rule, err := s.store.ToggleAutomation(r.PathValue("ruleID"))
	if err != nil {
		writeError(w, http.StatusNotFound, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"automation": rule})
}

func (s *Server) requireRole(next http.Handler, allowed ...string) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		claims := claimsFromCtx(r.Context())
		if claims == nil {
			writeError(w, http.StatusUnauthorized, "Unauthorized")
			return
		}
		for _, role := range allowed {
			if claims.Role == role {
				next.ServeHTTP(w, r)
				return
			}
		}
		writeError(w, http.StatusForbidden, "Forbidden: role "+claims.Role+" tidak memiliki akses ke endpoint ini")
	})
}

func resolveWebDir() string {
	candidates := []string{
		os.Getenv("WEB_DIR"),
		"../web",
		"./web",
	}
	for _, dir := range candidates {
		if dir == "" {
			continue
		}
		abs, err := filepath.Abs(dir)
		if err != nil {
			continue
		}
		if info, err := os.Stat(filepath.Join(abs, "index.html")); err == nil && !info.IsDir() {
			return abs
		}
	}
	return ""
}

func (s *Server) requireAuth(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		auth := r.Header.Get("Authorization")
		if !strings.HasPrefix(auth, "Bearer ") {
			writeError(w, http.StatusUnauthorized, "Missing Bearer token")
			return
		}
		claims, err := parseJWT(strings.TrimPrefix(auth, "Bearer "), s.jwtSecret)
		if err != nil {
			writeError(w, http.StatusUnauthorized, err.Error())
			return
		}
		ctx := context.WithValue(r.Context(), userCtxKey, claims)
		next.ServeHTTP(w, r.WithContext(ctx))
	})
}

func claimsFromCtx(ctx context.Context) *JWTClaims {
	c, _ := ctx.Value(userCtxKey).(*JWTClaims)
	return c
}

func (s *Server) corsMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

func writeJSON(w http.ResponseWriter, status int, payload any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(payload)
}

func writeError(w http.ResponseWriter, status int, msg string) {
	writeJSON(w, status, map[string]string{"error": msg})
}

func envOr(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func main() {
	port := envOr("PORT", "8080")
	jwtSecret := envOr("JWT_SECRET", "fitx-gym-dev-jwt-secret")
	webhookSecret := envOr("PAYMENT_WEBHOOK_SECRET", "fitx-midtrans-dev-secret")
	redisAddr := envOr("REDIS_ADDR", "127.0.0.1:6379")

	store := NewStore()
	cache := NewCache(redisAddr)
	srv := NewServer(store, cache, jwtSecret, webhookSecret)

	log.Printf("FITX GYM Go API listening on :%s (cache=%s)", port, cache.BackendName())
	if err := http.ListenAndServe(":"+port, srv.Routes()); err != nil {
		log.Fatal(err)
	}
}
