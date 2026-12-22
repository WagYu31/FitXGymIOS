-- FITX GYM (PT FitX Sehat Bersama) Production Relational Schema
-- PostgreSQL 16+

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TABLE IF NOT EXISTS clubs (
    id          TEXT PRIMARY KEY,
    name        TEXT NOT NULL,
    city        TEXT NOT NULL,
    address     TEXT NOT NULL,
    latitude    DOUBLE PRECISION NOT NULL,
    longitude   DOUBLE PRECISION NOT NULL,
    is_24h      BOOLEAN NOT NULL DEFAULT TRUE,
    crowd_level TEXT NOT NULL DEFAULT 'Moderate',
    perks       JSONB NOT NULL DEFAULT '[]'::jsonb
);

CREATE TABLE IF NOT EXISTS users (
    id                    TEXT PRIMARY KEY,
    name                  TEXT NOT NULL,
    email                 TEXT NOT NULL UNIQUE,
    phone                 TEXT NOT NULL,
    password_hash           TEXT NOT NULL,
    role                    TEXT NOT NULL DEFAULT 'MEMBER', -- MEMBER | COACH | CLUB_STAFF | SUPER_ADMIN
    assigned_club_id        TEXT REFERENCES clubs(id),
    trainer_id              TEXT,
    membership_tier         TEXT NOT NULL DEFAULT 'ALL-CLUB 24/7',
    membership_status     TEXT NOT NULL DEFAULT 'ACTIVE', -- ACTIVE | FROZEN
    frozen_until          TIMESTAMPTZ,
    membership_expires_at TIMESTAMPTZ NOT NULL,
    pilatex_credits       INT NOT NULL DEFAULT 3 CHECK (pilatex_credits >= 0),
    pt_sessions           INT NOT NULL DEFAULT 2 CHECK (pt_sessions >= 0),
    late_cancel_strikes     INT NOT NULL DEFAULT 0 CHECK (late_cancel_strikes >= 0),
    home_club_id            TEXT NOT NULL REFERENCES clubs(id),
    emergency_contact_name  TEXT NOT NULL DEFAULT '',
    emergency_contact_phone TEXT NOT NULL DEFAULT '',
    health_waiver_signed    BOOLEAN NOT NULL DEFAULT FALSE,
    referral_code           TEXT UNIQUE,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS fitness_classes (
    id             TEXT PRIMARY KEY,
    title          TEXT NOT NULL,
    category       TEXT NOT NULL,
    level          TEXT NOT NULL,
    minutes        INT NOT NULL CHECK (minutes > 0),
    kcal           INT NOT NULL CHECK (kcal > 0),
    score          TEXT NOT NULL,
    studio         TEXT NOT NULL,
    instructor     TEXT NOT NULL,
    schedule_label TEXT NOT NULL,
    capacity       INT NOT NULL CHECK (capacity > 0),
    booked_count   INT NOT NULL DEFAULT 0 CHECK (booked_count >= 0 AND booked_count <= capacity),
    credit_cost    INT NOT NULL DEFAULT 0 CHECK (credit_cost >= 0),
    spot_label     TEXT NOT NULL DEFAULT '',
    club_id        TEXT NOT NULL REFERENCES clubs(id),
    image_name     TEXT NOT NULL,
    summary        TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS bookings (
    id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_code       TEXT NOT NULL UNIQUE,
    user_id            TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    class_id           TEXT NOT NULL REFERENCES fitness_classes(id) ON DELETE CASCADE,
    slot_label         TEXT NOT NULL,
    spot_number        INT,
    status             TEXT NOT NULL DEFAULT 'CONFIRMED', -- CONFIRMED | WAITLISTED | CHECKED_IN | COMPLETED | CANCELLED
    waitlist_position  INT NOT NULL DEFAULT 0,
    checked_in_at      TIMESTAMPTZ,
    coach_rating       INT CHECK (coach_rating BETWEEN 1 AND 5),
    coach_review       TEXT,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, class_id)
);

CREATE TABLE IF NOT EXISTS payments (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id       TEXT NOT NULL UNIQUE,
    user_id        TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    plan_id        TEXT NOT NULL,
    plan_name      TEXT NOT NULL,
    amount_idr     INT NOT NULL CHECK (amount_idr > 0),
    provider       TEXT NOT NULL DEFAULT 'Midtrans',
    payment_method TEXT NOT NULL,
    status         TEXT NOT NULL DEFAULT 'PENDING',
    snap_token     TEXT NOT NULL,
    paid_at        TIMESTAMPTZ,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS checkins (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    club_id       TEXT NOT NULL REFERENCES clubs(id),
    qr_jti        TEXT NOT NULL UNIQUE,
    checked_in_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS pt_sessions (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_code TEXT NOT NULL UNIQUE,
    user_id      TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    trainer_id   TEXT NOT NULL,
    trainer_name TEXT NOT NULL,
    club_id      TEXT NOT NULL REFERENCES clubs(id),
    slot_label   TEXT NOT NULL,
    focus_goal   TEXT NOT NULL,
    status       TEXT NOT NULL DEFAULT 'SCHEDULED', -- SCHEDULED | COMPLETED | CANCELLED
    rating       INT CHECK (rating BETWEEN 1 AND 5),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS inbody_logs (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    weight_kg    DOUBLE PRECISION NOT NULL CHECK (weight_kg > 0),
    muscle_kg    DOUBLE PRECISION NOT NULL CHECK (muscle_kg > 0),
    body_fat_pct DOUBLE PRECISION NOT NULL CHECK (body_fat_pct > 0 AND body_fat_pct < 70),
    club_id      TEXT NOT NULL REFERENCES clubs(id),
    measured_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_bookings_user ON bookings(user_id);
CREATE INDEX IF NOT EXISTS idx_payments_user ON payments(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_checkins_user ON checkins(user_id, checked_in_at DESC);
CREATE INDEX IF NOT EXISTS idx_pt_sessions_user ON pt_sessions(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_inbody_user ON inbody_logs(user_id, measured_at DESC);

-- Seed 10 official FITX GYM Indonesia branches
INSERT INTO clubs (id, name, city, address, latitude, longitude, crowd_level, perks) VALUES
('bintaro',   'FITX Bintaro',   'Tangerang Selatan', 'Bintaro Sektor 9, Jl. Titihan Permata Kav No. 8', -6.2778, 106.7124, 'Moderate', '["24/7","Sauna & Ice Bath","Pilatex","Les Mills"]'),
('bandung',   'FITX Bandung',   'Bandung',           'Jl. Surya Sumantri, Sukawarna, Sukajadi',         -6.8856, 107.5812, 'Quiet',    '["24/7","90+ Machines","Cycling Studio","Free Towel"]'),
('fatmawati', 'FITX Fatmawati', 'Jakarta Selatan',   'Jl. RS. Fatmawati Raya No. 36, Cilandak',         -6.2923, 106.7963, 'Active',   '["24/7","Sauna","X Studio","Hot Shower"]'),
('grogol',    'FITX Grogol',    'Jakarta Barat',     'Jl. Daan Mogot No. 50, Jelambar',                 -6.1656, 106.7876, 'Moderate', '["24/7","90+ Machines","HYROX Zone","Lockers"]'),
('tebet',     'FITX Tebet',     'Jakarta Selatan',   'Jl. Tebet Raya No. 22, Tebet',                    -6.2297, 106.8510, 'Quiet',    '["24/7","Les Mills","Sauna","Free Towel"]'),
('meruya',    'FITX Meruya',    'Jakarta Barat',     'Jl. Srengseng Raya, Kembangan',                   -6.2089, 106.7528, 'Quiet',    '["24/7","90+ Machines","X Studio"]'),
('ciputat',   'FITX Ciputat',   'Tangerang Selatan', 'Jl. Ir H. Juanda No. 68, Ciputat Timur',          -6.3065, 106.7568, 'Quiet',    '["24/7","Cycling Studio","Hot Shower"]'),
('serpong',   'FITX Serpong',   'Tangerang',         'Jl. Raya Serpong, Pakulonan',                     -6.2442, 106.6525, 'Moderate', '["24/7","Pilatex","Sauna & Ice Bath"]'),
('cibubur',   'FITX Cibubur',   'Bekasi',            'Jl. Alternatif Cibubur, Jatisampurna',            -6.3735, 106.9154, 'Quiet',    '["24/7","90+ Machines","Les Mills","Barbershop"]'),
('bogor',     'FITX Bogor',     'Bogor',             'Jl. Raya Pajajaran, Bogor Tengah',                -6.5971, 106.8060, 'Moderate', '["24/7","Sauna & Ice Bath","X Studio","Nail Art"]')
ON CONFLICT (id) DO NOTHING;
