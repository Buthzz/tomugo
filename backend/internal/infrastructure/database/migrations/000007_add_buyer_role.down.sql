-- Migrasi turun: kembalikan default role ke pembeli
ALTER TABLE users ALTER COLUMN role SET DEFAULT 'pembeli'::user_role;
