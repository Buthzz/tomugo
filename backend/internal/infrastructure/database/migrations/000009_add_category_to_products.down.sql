-- Migrasi turun: hapus kolom category dari tabel products
DROP INDEX IF EXISTS idx_products_category;
ALTER TABLE products DROP COLUMN IF EXISTS category;
