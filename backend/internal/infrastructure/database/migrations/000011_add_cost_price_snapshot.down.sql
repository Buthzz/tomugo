-- Migrasi turun: hapus kolom cost_price_snapshot & indeks laporan (TMG-80)
DROP INDEX IF EXISTS idx_orders_status_created_at;
DROP INDEX IF EXISTS idx_transactions_status_created_at;

ALTER TABLE order_items
    DROP COLUMN IF EXISTS cost_price_snapshot;

ALTER TABLE transaction_items
    DROP COLUMN IF EXISTS cost_price_snapshot;
