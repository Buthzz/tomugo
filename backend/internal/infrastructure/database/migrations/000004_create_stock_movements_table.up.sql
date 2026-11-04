-- Migrasi naik: buat tabel mutasi stok
DO $$ BEGIN
    CREATE TYPE stock_movement_type AS ENUM ('in', 'out', 'adjustment');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

CREATE TABLE IF NOT EXISTS stock_movements (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id     UUID                NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    type           stock_movement_type NOT NULL,
    quantity       INTEGER             NOT NULL,
    reference_type VARCHAR(50),
    reference_id   UUID,
    notes          TEXT,
    created_by     UUID                NOT NULL REFERENCES users(id),
    created_at     TIMESTAMPTZ         NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_stock_movements_product_id   ON stock_movements (product_id);
CREATE INDEX IF NOT EXISTS idx_stock_movements_created_at   ON stock_movements (created_at);
CREATE INDEX IF NOT EXISTS idx_stock_movements_reference    ON stock_movements (reference_type, reference_id);
