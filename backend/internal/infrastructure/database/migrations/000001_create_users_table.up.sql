-- Migrasi naik: buat fungsi trigger updated_at dan tabel pengguna (Only Google OAuth)
CREATE OR REPLACE FUNCTION trigger_set_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$ BEGIN
    CREATE TYPE user_role AS ENUM ('pemilik', 'kasir', 'pembeli', 'owner', 'buyer');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

CREATE TABLE IF NOT EXISTS users (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    google_id    VARCHAR(255)        NOT NULL UNIQUE,
    email        VARCHAR(255)        NOT NULL UNIQUE,
    name         VARCHAR(255)        NOT NULL,
    avatar_url   TEXT,
    phone        VARCHAR(25),
    role         user_role           NOT NULL DEFAULT 'pembeli',
    is_active    BOOLEAN             NOT NULL DEFAULT TRUE,
    created_at   TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ         NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_google_id ON users (google_id);
CREATE INDEX IF NOT EXISTS idx_users_email     ON users (email);
CREATE INDEX IF NOT EXISTS idx_users_role      ON users (role);
CREATE INDEX IF NOT EXISTS idx_users_is_active ON users (is_active);

DROP TRIGGER IF EXISTS set_timestamp_users ON users;
CREATE TRIGGER set_timestamp_users
BEFORE UPDATE ON users
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();
