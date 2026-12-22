package fitxapi

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
)

func setupTestHandler() http.Handler {
	srv := NewServer(NewStore(), NewMemoryCache(), "test-jwt-secret", "test-webhook-secret")
	return srv.Routes()
}

func doJSON(h http.Handler, method, path, token, body string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(method, path, bytes.NewBufferString(body))
	req.Header.Set("Content-Type", "application/json")
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

func loginForToken(t *testing.T, h http.Handler) string {
	t.Helper()
	rec := doJSON(h, http.MethodPost, "/api/v1/auth/login", "", `{"email":"xsquad@fitxgym.id","password":"fitx247password"}`)
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200 login, got %d: %s", rec.Code, rec.Body.String())
	}
	var out struct {
		AccessToken string `json:"access_token"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &out)
	if out.AccessToken == "" {
		t.Fatal("empty JWT access token")
	}
	return out.AccessToken
}

func TestAuthGuardAndOTPLogin(t *testing.T) {
	h := setupTestHandler()

	// Unauthenticated request must return 401
	unauth := doJSON(h, http.MethodGet, "/api/v1/classes", "", "")
	if unauth.Code != http.StatusUnauthorized {
		t.Fatalf("expected 401 for unauthenticated /classes, got %d", unauth.Code)
	}

	// Request OTP -> Verify OTP
	otpRec := doJSON(h, http.MethodPost, "/api/v1/auth/otp/request", "", `{"phone":"+6281234567890"}`)
	if otpRec.Code != http.StatusOK {
		t.Fatalf("expected 200 OTP request, got %d", otpRec.Code)
	}
	var otpOut struct {
		DemoCode string `json:"demo_code"`
	}
	_ = json.Unmarshal(otpRec.Body.Bytes(), &otpOut)
	if len(otpOut.DemoCode) != 6 {
		t.Fatalf("expected 6-digit OTP, got %q", otpOut.DemoCode)
	}

	verifyPayload, _ := json.Marshal(map[string]string{"phone": "+6281234567890", "code": otpOut.DemoCode})
	verifyRec := doJSON(h, http.MethodPost, "/api/v1/auth/otp/verify", "", string(verifyPayload))
	if verifyRec.Code != http.StatusOK {
		t.Fatalf("expected 200 OTP verify, got %d: %s", verifyRec.Code, verifyRec.Body.String())
	}
}

func TestClassBookingAndCancellation(t *testing.T) {
	h := setupTestHandler()
	token := loginForToken(t, h)

	// 1. Attempting to book an already-taken Reformer bed (#1) must fail with 409 Conflict
	conflictSpot := doJSON(h, http.MethodPost, "/api/v1/bookings", token, `{"class_id":"pilatex","spot_number":1}`)
	if conflictSpot.Code != http.StatusConflict {
		t.Fatalf("expected 409 for occupied Reformer #1, got %d", conflictSpot.Code)
	}

	// 2. Book available Reformer bed (#3) -> deducts 1 Pilatex credit (3 -> 2)
	b1 := doJSON(h, http.MethodPost, "/api/v1/bookings", token, `{"class_id":"pilatex","slot_label":"Today, 19:00 WIB","spot_number":3}`)
	if b1.Code != http.StatusCreated {
		t.Fatalf("expected 201 booking, got %d: %s", b1.Code, b1.Body.String())
	}
	var bookOut struct {
		Class FitnessClass `json:"class"`
		User  User         `json:"user"`
	}
	_ = json.Unmarshal(b1.Body.Bytes(), &bookOut)
	if bookOut.User.PilatexCredits != 2 || bookOut.Class.Booking == nil || bookOut.Class.Booking.SpotNumber != 3 {
		t.Fatalf("expected credit=2 and spot=3, got credits=%d booking=%+v", bookOut.User.PilatexCredits, bookOut.Class.Booking)
	}

	// 3. On-time cancel refunds Pilatex credit (2 -> 3)
	del := doJSON(h, http.MethodDelete, "/api/v1/bookings/pilatex", token, "")
	if del.Code != http.StatusOK {
		t.Fatalf("expected 200 cancel booking, got %d", del.Code)
	}
	var cancelOut struct {
		User User `json:"user"`
	}
	_ = json.Unmarshal(del.Body.Bytes(), &cancelOut)
	if cancelOut.User.PilatexCredits != 3 {
		t.Fatalf("expected refunded Pilatex credit=3, got %d", cancelOut.User.PilatexCredits)
	}

	// 4. Full class (Zumba 20/20) places member into Waitlist -> Promote -> Studio Check-In -> Coach Review
	wl := doJSON(h, http.MethodPost, "/api/v1/bookings", token, `{"class_id":"zumba"}`)
	if wl.Code != http.StatusCreated {
		t.Fatalf("expected 201 waitlist, got %d: %s", wl.Code, wl.Body.String())
	}
	var wlOut struct {
		Class FitnessClass `json:"class"`
	}
	_ = json.Unmarshal(wl.Body.Bytes(), &wlOut)
	if wlOut.Class.Booking == nil || wlOut.Class.Booking.Status != "WAITLISTED" {
		t.Fatalf("expected WAITLISTED status for full Zumba class, got %+v", wlOut.Class.Booking)
	}

	promo := doJSON(h, http.MethodPost, "/api/v1/bookings/zumba/promote", token, "")
	if promo.Code != http.StatusOK {
		t.Fatalf("expected 200 waitlist promotion, got %d", promo.Code)
	}
	ci := doJSON(h, http.MethodPost, "/api/v1/bookings/zumba/checkin", token, "")
	if ci.Code != http.StatusOK {
		t.Fatalf("expected 200 studio check-in, got %d: %s", ci.Code, ci.Body.String())
	}
	rev := doJSON(h, http.MethodPost, "/api/v1/bookings/zumba/review", token, `{"rating":5,"review":"Energi Coach Dini mantap!"}`)
	if rev.Code != http.StatusOK {
		t.Fatalf("expected 200 coach review completion, got %d: %s", rev.Code, rev.Body.String())
	}
}

func TestDynamicQRCheckInAntiReplay(t *testing.T) {
	h := setupTestHandler()
	token := loginForToken(t, h)

	qrRec := doJSON(h, http.MethodPost, "/api/v1/checkin/qr", token, `{"club_id":"bintaro"}`)
	if qrRec.Code != http.StatusOK {
		t.Fatalf("expected 200 QR generation, got %d", qrRec.Code)
	}
	var qrOut struct {
		QRToken string `json:"qr_token"`
	}
	_ = json.Unmarshal(qrRec.Body.Bytes(), &qrOut)
	if qrOut.QRToken == "" {
		t.Fatal("expected signed QR token")
	}

	// First turnstile scan succeeds AND auto-checks in CONFIRMED BODYPUMP class
	payload, _ := json.Marshal(map[string]string{"qr_token": qrOut.QRToken})
	v1 := doJSON(h, http.MethodPost, "/api/v1/checkin/verify", token, string(payload))
	if v1.Code != http.StatusOK {
		t.Fatalf("expected 200 first QR check-in, got %d: %s", v1.Code, v1.Body.String())
	}
	var v1Out struct {
		Checkin CheckInRecord `json:"checkin"`
	}
	_ = json.Unmarshal(v1.Body.Bytes(), &v1Out)
	if len(v1Out.Checkin.AutoCheckedInClasses) == 0 {
		t.Fatalf("expected BODYPUMP to be auto-checked in upon gate QR scan, got %+v", v1Out.Checkin)
	}

	// Replaying the same QR screenshot must be blocked with 409 Conflict
	v2 := doJSON(h, http.MethodPost, "/api/v1/checkin/verify", token, string(payload))
	if v2.Code != http.StatusConflict {
		t.Fatalf("expected 409 anti-replay rejection, got %d", v2.Code)
	}
}

func TestMembershipFreezeAndPTSessionLifecycle(t *testing.T) {
	h := setupTestHandler()
	token := loginForToken(t, h)

	// Freeze membership -> must block QR Gate (403) and PT Booking (403)
	frz := doJSON(h, http.MethodPost, "/api/v1/membership/freeze", token, `{"days":14}`)
	if frz.Code != http.StatusOK {
		t.Fatalf("expected 200 freeze, got %d", frz.Code)
	}
	qrRec := doJSON(h, http.MethodPost, "/api/v1/checkin/qr", token, `{"club_id":"bintaro"}`)
	var qrOut struct{ QRToken string `json:"qr_token"` }
	_ = json.Unmarshal(qrRec.Body.Bytes(), &qrOut)
	payload, _ := json.Marshal(map[string]string{"qr_token": qrOut.QRToken})
	blockedGate := doJSON(h, http.MethodPost, "/api/v1/checkin/verify", token, string(payload))
	if blockedGate.Code != http.StatusForbidden {
		t.Fatalf("expected 403 gate check-in while FROZEN, got %d", blockedGate.Code)
	}
	blockedPT := doJSON(h, http.MethodPost, "/api/v1/pt/sessions", token, `{"trainer_id":"pt-raka"}`)
	if blockedPT.Code != http.StatusForbidden {
		t.Fatalf("expected 403 PT booking while FROZEN, got %d", blockedPT.Code)
	}

	// Unfreeze -> book PT (2 -> 1) -> complete PT (+450 kcal)
	unfrz := doJSON(h, http.MethodPost, "/api/v1/membership/unfreeze", token, "")
	if unfrz.Code != http.StatusOK {
		t.Fatalf("expected 200 unfreeze, got %d", unfrz.Code)
	}
	ptBook := doJSON(h, http.MethodPost, "/api/v1/pt/sessions", token, `{"trainer_id":"pt-raka","focus_goal":"Hypertrophy"}`)
	if ptBook.Code != http.StatusCreated {
		t.Fatalf("expected 201 PT booking, got %d: %s", ptBook.Code, ptBook.Body.String())
	}
	var ptOut struct {
		Session PTSessionBooking `json:"session"`
		User    User             `json:"user"`
	}
	_ = json.Unmarshal(ptBook.Body.Bytes(), &ptOut)
	if ptOut.User.PTSessions != 1 {
		t.Fatalf("expected PT sessions 2 -> 1, got %d", ptOut.User.PTSessions)
	}
	ptDone := doJSON(h, http.MethodPost, "/api/v1/pt/sessions/"+ptOut.Session.ID+"/complete", token, `{"rating":5}`)
	if ptDone.Code != http.StatusOK {
		t.Fatalf("expected 200 PT completion, got %d: %s", ptDone.Code, ptDone.Body.String())
	}
}

func TestPaymentCheckoutAndWebhookSignature(t *testing.T) {
	h := setupTestHandler()
	token := loginForToken(t, h)

	chk := doJSON(h, http.MethodPost, "/api/v1/payments/checkout", token, `{"plan_id":"allclub-3m","payment_method":"QRIS"}`)
	if chk.Code != http.StatusCreated {
		t.Fatalf("expected 201 checkout, got %d", chk.Code)
	}
	var out struct {
		Payment struct {
			OrderID   string `json:"order_id"`
			AmountIDR int    `json:"amount_idr"`
		} `json:"payment"`
		DemoWebhookSig string `json:"demo_webhook_sig"`
	}
	_ = json.Unmarshal(chk.Body.Bytes(), &out)

	// Invalid webhook signature must fail with 403 Forbidden
	badHook, _ := json.Marshal(map[string]any{
		"order_id": out.Payment.OrderID, "status_code": "200", "gross_amount": out.Payment.AmountIDR, "signature_key": "tampered",
	})
	badRec := doJSON(h, http.MethodPost, "/api/v1/payments/webhook", "", string(badHook))
	if badRec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 on tampered webhook, got %d", badRec.Code)
	}

	// Valid Midtrans SHA512 webhook settles payment & upgrades membership
	goodHook, _ := json.Marshal(map[string]any{
		"order_id": out.Payment.OrderID, "status_code": "200", "gross_amount": out.Payment.AmountIDR, "signature_key": out.DemoWebhookSig,
	})
	goodRec := doJSON(h, http.MethodPost, "/api/v1/payments/webhook", "", string(goodHook))
	if goodRec.Code != http.StatusOK {
		t.Fatalf("expected 200 on valid webhook, got %d: %s", goodRec.Code, goodRec.Body.String())
	}
}

func TestCompleteWorkoutUpdatesSummary(t *testing.T) {
	h := setupTestHandler()
	token := loginForToken(t, h)

	before := doJSON(h, http.MethodGet, "/api/v1/summary", token, "")
	var s1 SummaryPayload
	_ = json.Unmarshal(before.Body.Bytes(), &s1)

	done := doJSON(h, http.MethodPost, "/api/v1/workouts/complete", token, `{"title":"Muay Thai & Boxing","minutes":20,"kcal":210}`)
	if done.Code != http.StatusOK {
		t.Fatalf("expected 200 complete workout, got %d", done.Code)
	}
	var s2 SummaryPayload
	_ = json.Unmarshal(done.Body.Bytes(), &s2)
	if s2.MoveKcal != s1.MoveKcal+210 || s2.ExerciseMin != s1.ExerciseMin+20 {
		t.Fatalf("expected summary increment +210 kcal/+20 min, got %+v -> %+v", s1, s2)
	}

	// Log new InBody measurement and verify delta + activity entry
	inbody := doJSON(h, http.MethodPost, "/api/v1/summary/inbody", token, `{"weight_kg":70.5,"muscle_kg":34.8,"body_fat_pct":15.9}`)
	if inbody.Code != http.StatusOK {
		t.Fatalf("expected 200 log InBody, got %d: %s", inbody.Code, inbody.Body.String())
	}
	var s3 SummaryPayload
	_ = json.Unmarshal(inbody.Body.Bytes(), &s3)
	if s3.BodyMetrics.WeightKG != 70.5 || len(s3.RecentActivities) <= len(s2.RecentActivities) {
		t.Fatalf("expected updated InBody & activity log, got %+v", s3.BodyMetrics)
	}

	// Update custom goals
	goals := doJSON(h, http.MethodPut, "/api/v1/summary/goals", token, `{"move_goal":500,"exercise_goal":45,"weekly_visit_goal":5}`)
	if goals.Code != http.StatusOK {
		t.Fatalf("expected 200 update goals, got %d", goals.Code)
	}
	var s4 SummaryPayload
	_ = json.Unmarshal(goals.Body.Bytes(), &s4)
	if s4.MoveGoal != 500 || s4.WeeklyVisitGoal != 5 {
		t.Fatalf("expected updated goals 500/5, got %+v", s4)
	}
}

func TestProfileGetUpdateAndDelete(t *testing.T) {
	h := setupTestHandler()

	// Unauthenticated profile request must fail with 401
	unauth := doJSON(h, http.MethodGet, "/api/v1/profile", "", "")
	if unauth.Code != http.StatusUnauthorized {
		t.Fatalf("expected 401 for unauthenticated /profile, got %d", unauth.Code)
	}

	token := loginForToken(t, h)

	// GET seeded profile
	getRec := doJSON(h, http.MethodGet, "/api/v1/profile", token, "")
	if getRec.Code != http.StatusOK {
		t.Fatalf("expected 200 get profile, got %d: %s", getRec.Code, getRec.Body.String())
	}
	var getOut struct {
		User User `json:"user"`
	}
	_ = json.Unmarshal(getRec.Body.Bytes(), &getOut)
	if getOut.User.ReferralCode == "" || getOut.User.EmergencyContactPhone == "" || !getOut.User.HealthWaiverSigned {
		t.Fatalf("expected seeded profile metadata, got %+v", getOut.User)
	}

	// Validation: invalid club & empty name must return 400
	badClub := doJSON(h, http.MethodPut, "/api/v1/profile", token, `{"name":"Rizky","home_club_id":"unknown-club"}`)
	if badClub.Code != http.StatusBadRequest {
		t.Fatalf("expected 400 for invalid home_club_id, got %d", badClub.Code)
	}
	badName := doJSON(h, http.MethodPut, "/api/v1/profile", token, `{"name":"A"}`)
	if badName.Code != http.StatusBadRequest {
		t.Fatalf("expected 400 for short name, got %d", badName.Code)
	}

	// Valid PUT updates member profile (including avatar) and persists on subsequent GET
	upd := doJSON(h, http.MethodPut, "/api/v1/profile", token, `{"name":"Rizky X-Squad","phone":"+6281122334455","home_club_id":"fatmawati","emergency_contact_name":"Budi (Kakak)","emergency_contact_phone":"+6281355667788","health_waiver_signed":true,"avatar_base64":"dGVzdC1hdmF0YXI="}`)
	if upd.Code != http.StatusOK {
		t.Fatalf("expected 200 update profile, got %d: %s", upd.Code, upd.Body.String())
	}
	var updOut struct {
		User User `json:"user"`
	}
	_ = json.Unmarshal(upd.Body.Bytes(), &updOut)
	if updOut.User.Name != "Rizky X-Squad" || updOut.User.HomeClubID != "fatmawati" || updOut.User.EmergencyContactName != "Budi (Kakak)" || updOut.User.AvatarBase64 != "dGVzdC1hdmF0YXI=" {
		t.Fatalf("expected updated profile fields, got %+v", updOut.User)
	}

	// DELETE schedules account deletion cleanly (App Store 5.1.1(v))
	del := doJSON(h, http.MethodDelete, "/api/v1/profile", token, "")
	if del.Code != http.StatusOK {
		t.Fatalf("expected 200 delete profile request, got %d: %s", del.Code, del.Body.String())
	}
}

func loginAs(t *testing.T, h http.Handler, email, password string) string {
	t.Helper()
	payload, _ := json.Marshal(map[string]string{"email": email, "password": password})
	rec := doJSON(h, http.MethodPost, "/api/v1/auth/login", "", string(payload))
	if rec.Code != http.StatusOK {
		t.Fatalf("expected 200 login for %s, got %d: %s", email, rec.Code, rec.Body.String())
	}
	var out struct {
		AccessToken string `json:"access_token"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &out)
	return out.AccessToken
}

func TestRBACCoachAndAdminFlows(t *testing.T) {
	h := setupTestHandler()

	memberToken := loginAs(t, h, "xsquad@fitxgym.id", "fitx247password")
	coachToken := loginAs(t, h, "coach.raka@fitxgym.id", "coach247")
	staffToken := loginAs(t, h, "staff.bintaro@fitxgym.id", "staff247")
	adminToken := loginAs(t, h, "admin@fitxgym.id", "admin247")

	// 1. Server-side RBAC enforcement: MEMBER blocked from Coach & Admin endpoints (403)
	if rec := doJSON(h, http.MethodGet, "/api/v1/coach/dashboard", memberToken, ""); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for MEMBER on /coach/dashboard, got %d", rec.Code)
	}
	if rec := doJSON(h, http.MethodGet, "/api/v1/admin/overview", memberToken, ""); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for MEMBER on /admin/overview, got %d", rec.Code)
	}
	// COACH blocked from Admin overview (403)
	if rec := doJSON(h, http.MethodGet, "/api/v1/admin/overview", coachToken, ""); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for COACH on /admin/overview, got %d", rec.Code)
	}

	// 2. COACH workflow: view roster, check-in member, complete PT session, log member InBody
	dash := doJSON(h, http.MethodGet, "/api/v1/coach/dashboard", coachToken, "")
	if dash.Code != http.StatusOK {
		t.Fatalf("expected 200 coach dashboard, got %d: %s", dash.Code, dash.Body.String())
	}
	var coachOut CoachDashboardPayload
	_ = json.Unmarshal(dash.Body.Bytes(), &coachOut)
	if len(coachOut.Classes) == 0 || len(coachOut.PTSessions) == 0 {
		t.Fatalf("expected seeded coach classes & PT sessions, got %+v", coachOut.Stats)
	}

	if rec := doJSON(h, http.MethodPost, "/api/v1/coach/classes/bodypump/roster/FITX-ID-240798/checkin", coachToken, ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 coach studio check-in, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/coach/pt/pt-seed-01/complete", coachToken, ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 coach PT completion, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/coach/members/FITX-ID-240798/inbody", coachToken, `{"weight_kg":70.2,"muscle_kg":35.1,"body_fat_pct":15.5}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 coach InBody log, got %d: %s", rec.Code, rec.Body.String())
	}

	// 3. CLUB_STAFF branch scope enforcement: allowed on bintaro, 403 on bandung & HQ credits
	if rec := doJSON(h, http.MethodPut, "/api/v1/admin/clubs/bintaro/crowd", staffToken, `{"crowd_level":"Quiet"}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 staff updating assigned club bintaro, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPut, "/api/v1/admin/clubs/bandung/crowd", staffToken, `{"crowd_level":"Active"}`); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 staff updating unassigned club bandung, got %d", rec.Code)
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/members/FITX-ID-240798/credits", staffToken, `{"pilatex_delta":2}`); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 staff adjusting credits (HQ only), got %d", rec.Code)
	}

	// 4. SUPER_ADMIN workflow: adjust credits, create class, broadcast notification -> visible to member
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/members/FITX-ID-240798/credits", adminToken, `{"pilatex_delta":2,"pt_delta":1,"note":"Loyalty Bonus"}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 HQ adjust credits, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/classes", adminToken, `{"title":"Core Power Express","category":"yoga","club_id":"bintaro","capacity":16,"minutes":30,"kcal":280}`); rec.Code != http.StatusCreated {
		t.Fatalf("expected 201 HQ create class, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/broadcast", adminToken, `{"target_member_id":"all","title":"Promo Akhir Tahun","body":"Diskon 20% paket Quarterly!","category":"promo"}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 HQ broadcast, got %d: %s", rec.Code, rec.Body.String())
	}
	notifsRec := doJSON(h, http.MethodGet, "/api/v1/notifications", memberToken, "")
	if notifsRec.Code != http.StatusOK || !bytes.Contains(notifsRec.Body.Bytes(), []byte("Promo Akhir Tahun")) {
		t.Fatalf("expected broadcast notification in member inbox, got %s", notifsRec.Body.String())
	}

	// 5. Web Admin Coach Management: create new coach -> appears in PT list & can log in to iOS Coach Mode
	newCoach := doJSON(h, http.MethodPost, "/api/v1/admin/coaches", adminToken, `{"name":"Coach Kevin","email":"coach.kevin@fitxgym.id","password":"coach247","phone":"+6281234560000","specialty":"Olympic Lifting","club_id":"bintaro","slots":["Tomorrow, 09:00 WIB"]}`)
	if newCoach.Code != http.StatusCreated {
		t.Fatalf("expected 201 create coach, got %d: %s", newCoach.Code, newCoach.Body.String())
	}
	var coachCreated struct {
		Coach AdminCoachItem `json:"coach"`
	}
	_ = json.Unmarshal(newCoach.Body.Bytes(), &coachCreated)
	kevinToken := loginAs(t, h, "coach.kevin@fitxgym.id", "coach247")
	if rec := doJSON(h, http.MethodGet, "/api/v1/coach/dashboard", kevinToken, ""); rec.Code != http.StatusOK {
		t.Fatalf("expected newly created coach to access /coach/dashboard, got %d", rec.Code)
	}
	updCoach := doJSON(h, http.MethodPut, "/api/v1/admin/coaches/"+coachCreated.Coach.ID, adminToken, `{"specialty":"Olympic Lifting & Mobility","status":"ACTIVE"}`)
	if updCoach.Code != http.StatusOK {
		t.Fatalf("expected 200 update coach, got %d: %s", updCoach.Code, updCoach.Body.String())
	}

	// 6. Complete Admin Ops: register member, reset strikes, manual check-in, edit class, settle payment, service ticket lifecycle
	regMem := doJSON(h, http.MethodPost, "/api/v1/admin/members", adminToken, `{"name":"Citra Dewi","email":"citra.dewi@fitxgym.id","home_club_id":"bintaro","pilatex_credits":4,"pt_sessions":2,"health_waiver_signed":true}`)
	if regMem.Code != http.StatusCreated {
		t.Fatalf("expected 201 register member, got %d: %s", regMem.Code, regMem.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/members/FITX-ID-240904/reset-strikes", adminToken, ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 reset strikes, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/checkins/manual", staffToken, `{"member_id":"FITX-ID-240798"}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 manual check-in, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/payments/FITX-ORD-904E5F/settle", adminToken, ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 manual settle pending payment, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPut, "/api/v1/admin/plans/allclub-1m", adminToken, `{"price_idr":259000,"duration_days":30}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 update membership plan, got %d: %s", rec.Code, rec.Body.String())
	}
	tkt := doJSON(h, http.MethodPost, "/api/v1/admin/tickets", staffToken, `{"member_id":"FITX-ID-240798","category":"FACILITY","priority":"HIGH","subject":"AC Studio Bintaro","description":"Suhu kurang dingin"}`)
	if tkt.Code != http.StatusCreated {
		t.Fatalf("expected 201 create service ticket, got %d: %s", tkt.Code, tkt.Body.String())
	}
	var tktOut struct {
		Ticket ServiceTicket `json:"ticket"`
	}
	_ = json.Unmarshal(tkt.Body.Bytes(), &tktOut)
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/tickets/"+tktOut.Ticket.ID+"/messages", staffToken, `{"kind":"MEMBER_REPLY","body":"Teknisi sedang menuju X Studio Bintaro."}`); rec.Code != http.StatusCreated {
		t.Fatalf("expected 201 ticket reply, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPut, "/api/v1/admin/tickets/"+tktOut.Ticket.ID, staffToken, `{"status":"RESOLVED","resolution_note":"AC sudah dibersihkan & dingin."}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 resolve service ticket, got %d: %s", rec.Code, rec.Body.String())
	}
	// 6B. Extended admin ops: edit member, front-desk POS payment, promo, bulk crowd, automation toggle
	if rec := doJSON(h, http.MethodPut, "/api/v1/admin/members/FITX-ID-240904", adminToken, `{"name":"Reza Mahendra","emergency_contact_name":"Andi (Kakak)","emergency_contact_phone":"+6281500001111","health_waiver_signed":true}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 update member, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/payments/manual", adminToken, `{"member_id":"FITX-ID-240798","plan_id":"pilatex-10","payment_method":"EDC BCA","status":"PAID"}`); rec.Code != http.StatusCreated {
		t.Fatalf("expected 201 manual payment, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/promos", adminToken, `{"code":"FITXNEW","discount_label":"Diskon 20%","target_plan":"All Plans","max_redemptions":30}`); rec.Code != http.StatusCreated {
		t.Fatalf("expected 201 create promo, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPost, "/api/v1/admin/clubs/crowd/bulk", adminToken, `{"preset":"LATE_NIGHT"}`); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 bulk crowd update, got %d: %s", rec.Code, rec.Body.String())
	}
	if rec := doJSON(h, http.MethodPut, "/api/v1/admin/automations/auto-1/toggle", adminToken, ""); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 toggle automation, got %d: %s", rec.Code, rec.Body.String())
	}

	// 7. Web Admin Portal is served statically at /admin/
	webRec := doJSON(h, http.MethodGet, "/admin/", "", "")
	if webRec.Code != http.StatusOK || !bytes.Contains(webRec.Body.Bytes(), []byte("FITX GYM")) {
		t.Fatalf("expected 200 Web Admin Portal HTML at /admin/, got %d", webRec.Code)
	}
}

func TestHandlerFromEnvHealthAndLogin(t *testing.T) {
	h, _ := NewHandlerFromEnv()
	healthRec := doJSON(h, http.MethodGet, "/health", "", "")
	if healthRec.Code != http.StatusOK || !bytes.Contains(healthRec.Body.Bytes(), []byte(`"status":"ok"`)) {
		t.Fatalf("expected 200 /health, got %d: %s", healthRec.Code, healthRec.Body.String())
	}
	loginRec := doJSON(h, http.MethodPost, "/api/v1/auth/login", "", `{"email":"admin@fitxgym.id","password":"admin247"}`)
	if loginRec.Code != http.StatusOK || !bytes.Contains(loginRec.Body.Bytes(), []byte(`"access_token"`)) {
		t.Fatalf("expected 200 admin login, got %d: %s", loginRec.Code, loginRec.Body.String())
	}
}
