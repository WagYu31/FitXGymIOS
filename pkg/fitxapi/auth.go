package fitxapi

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"crypto/sha512"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"time"
)

type JWTClaims struct {
	Sub            string `json:"sub"`
	Email          string `json:"email"`
	Name           string `json:"name"`
	Role           string `json:"role"`
	AssignedClubID string `json:"assigned_club_id,omitempty"`
	Exp            int64  `json:"exp"`
	Iat            int64  `json:"iat"`
}

func hashPassword(password, salt string) string {
	mac := hmac.New(sha256.New, []byte(salt))
	mac.Write([]byte(password))
	return salt + ":" + hex.EncodeToString(mac.Sum(nil))
}

func verifyPassword(password, stored string) bool {
	parts := strings.SplitN(stored, ":", 2)
	if len(parts) != 2 {
		return false
	}
	expected := hashPassword(password, parts[0])
	return hmac.Equal([]byte(expected), []byte(stored))
}

func signJWT(claims JWTClaims, secret string) (string, error) {
	header, _ := json.Marshal(map[string]string{"alg": "HS256", "typ": "JWT"})
	payload, err := json.Marshal(claims)
	if err != nil {
		return "", err
	}
	h := base64.RawURLEncoding.EncodeToString(header)
	p := base64.RawURLEncoding.EncodeToString(payload)
	signingInput := h + "." + p
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(signingInput))
	sig := base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
	return signingInput + "." + sig, nil
}

func parseJWT(token, secret string) (*JWTClaims, error) {
	parts := strings.Split(token, ".")
	if len(parts) != 3 {
		return nil, errors.New("invalid token format")
	}
	signingInput := parts[0] + "." + parts[1]
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(signingInput))
	expectedSig := base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
	if !hmac.Equal([]byte(expectedSig), []byte(parts[2])) {
		return nil, errors.New("invalid token signature")
	}
	raw, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return nil, err
	}
	var claims JWTClaims
	if err := json.Unmarshal(raw, &claims); err != nil {
		return nil, err
	}
	if time.Now().Unix() > claims.Exp {
		return nil, errors.New("token expired")
	}
	return &claims, nil
}

// signQRPayload creates a tamper-proof short-lived turnstile payload: FITX.v1.<jti>.<userID>.<clubID>.<exp>.<sig>
func signQRPayload(jti, userID, clubID string, exp int64, secret string) string {
	body := fmt.Sprintf("FITX.v1.%s.%s.%s.%d", jti, userID, clubID, exp)
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(body))
	sig := hex.EncodeToString(mac.Sum(nil))[:16]
	return body + "." + sig
}

func verifyQRSignature(token, secret string) (jti, userID, clubID string, exp int64, err error) {
	parts := strings.Split(token, ".")
	if len(parts) != 7 || parts[0] != "FITX" || parts[1] != "v1" {
		return "", "", "", 0, errors.New("malformed QR token")
	}
	body := strings.Join(parts[:6], ".")
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(body))
	expected := hex.EncodeToString(mac.Sum(nil))[:16]
	if !hmac.Equal([]byte(expected), []byte(parts[6])) {
		return "", "", "", 0, errors.New("invalid QR signature")
	}
	var parsedExp int64
	if _, err := fmt.Sscanf(parts[5], "%d", &parsedExp); err != nil {
		return "", "", "", 0, errors.New("invalid QR expiry")
	}
	if time.Now().Unix() > parsedExp {
		return "", "", "", 0, errors.New("QR token expired")
	}
	return parts[2], parts[3], parts[4], parsedExp, nil
}

// midtransWebhookSignature matches Midtrans SHA512(order_id + status_code + gross_amount + server_key)
func midtransWebhookSignature(orderID, statusCode string, grossAmount int, serverKey string) string {
	sum := sha512.Sum512([]byte(fmt.Sprintf("%s%s%d%s", orderID, statusCode, grossAmount, serverKey)))
	return hex.EncodeToString(sum[:])
}

func randomHex(nBytes int) string {
	b := make([]byte, nBytes)
	_, _ = rand.Read(b)
	return hex.EncodeToString(b)
}

func randomOTP() string {
	b := make([]byte, 3)
	_, _ = rand.Read(b)
	n := (int(b[0])<<16 | int(b[1])<<8 | int(b[2])) % 900000
	return fmt.Sprintf("%06d", 100000+n)
}
