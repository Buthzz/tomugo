-- Migrasi turun: kembalikan default role ke 'buyer'
ALTER TABLE users ALTER COLUMN role SET DEFAULT 'buyer'::user_role;
