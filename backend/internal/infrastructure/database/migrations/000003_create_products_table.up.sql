-- Migrasi naik: buat tabel produk
CREATE TABLE IF NOT EXISTS products (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name        VARCHAR(255)        NOT NULL,
    description TEXT,
    image_url   TEXT,
    sell_price  NUMERIC(15, 2)      NOT NULL DEFAULT 0,
    buy_price   NUMERIC(15, 2)      NOT NULL DEFAULT 0,
    stock       INTEGER             NOT NULL DEFAULT 0,
    min_stock   INTEGER             NOT NULL DEFAULT 5,
    unit        VARCHAR(50)         NOT NULL DEFAULT 'pcs',
    is_active   BOOLEAN             NOT NULL DEFAULT TRUE,
    created_by  UUID                NOT NULL REFERENCES users(id),
    created_at  TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ         NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_products_created_by ON products (created_by);
CREATE INDEX IF NOT EXISTS idx_products_is_active  ON products (is_active);
CREATE INDEX IF NOT EXISTS idx_products_name       ON products (name);

DROP TRIGGER IF EXISTS set_timestamp_products ON products;
CREATE TRIGGER set_timestamp_products
BEFORE UPDATE ON products
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();
