-- Migrasi naik: tambahkan peran 'buyer' pada enum user_role dan set default ke 'buyer'
ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'buyer';
ALTER TABLE users ALTER COLUMN role SET DEFAULT 'buyer'::user_role;
