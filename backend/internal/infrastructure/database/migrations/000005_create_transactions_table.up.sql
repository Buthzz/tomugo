-- Migrasi naik: buat tabel transaksi kasir (POS) dan item transaksi
DO $$ BEGIN
    CREATE TYPE payment_method AS ENUM ('cash', 'online', 'qris', 'transfer');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE transaction_status AS ENUM ('pending', 'completed', 'cancelled');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

CREATE TABLE IF NOT EXISTS transactions (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code           VARCHAR(50)        NOT NULL UNIQUE,
    cashier_id     UUID               NOT NULL REFERENCES users(id),
    total_amount   NUMERIC(15, 2)     NOT NULL DEFAULT 0,
    paid_amount    NUMERIC(15, 2)     NOT NULL DEFAULT 0,
    change_amount  NUMERIC(15, 2)     NOT NULL DEFAULT 0,
    payment_method payment_method     NOT NULL DEFAULT 'cash',
    status         transaction_status NOT NULL DEFAULT 'completed',
    created_at     TIMESTAMPTZ        NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ        NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_transactions_code       ON transactions (code);
CREATE INDEX IF NOT EXISTS idx_transactions_cashier_id ON transactions (cashier_id);
CREATE INDEX IF NOT EXISTS idx_transactions_created_at ON transactions (created_at);

DROP TRIGGER IF EXISTS set_timestamp_transactions ON transactions;
CREATE TRIGGER set_timestamp_transactions
BEFORE UPDATE ON transactions
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

CREATE TABLE IF NOT EXISTS transaction_items (
    id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_id UUID           NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
    product_id     UUID           NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    quantity       INTEGER        NOT NULL CHECK (quantity > 0),
    unit_price     NUMERIC(15, 2) NOT NULL DEFAULT 0,
    subtotal       NUMERIC(15, 2) NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_transaction_items_tx_id      ON transaction_items (transaction_id);
CREATE INDEX IF NOT EXISTS idx_transaction_items_product_id ON transaction_items (product_id);
