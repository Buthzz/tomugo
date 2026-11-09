-- Migrasi naik: tambahkan peran bahasa Indonesia ('pemilik', 'pembeli') ke enum user_role jika belum ada, dan set default ke 'pembeli'
ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pemilik';
ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pembeli';
ALTER TABLE users ALTER COLUMN role SET DEFAULT 'pembeli'::user_role;

-- Migrasi data pengguna lama ke peran bahasa Indonesia baku
UPDATE users SET role = 'pemilik'::user_role WHERE role::text = 'owner';
UPDATE users SET role = 'pembeli'::user_role WHERE role::text = 'buyer';
