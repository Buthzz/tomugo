-- Migrasi naik: tambah kolom category ke tabel products (PPL-12 / TMG-45)
ALTER TABLE products ADD COLUMN IF NOT EXISTS category VARCHAR(100) NOT NULL DEFAULT 'Sembako';
CREATE INDEX IF NOT EXISTS idx_products_category ON products (category);
