-- Migrasi naik: tambah snapshot HPP historis pada transaction_items & order_items serta indeks laporan (TMG-80)
ALTER TABLE transaction_items
    ADD COLUMN IF NOT EXISTS cost_price_snapshot BIGINT NOT NULL DEFAULT 0;

ALTER TABLE order_items
    ADD COLUMN IF NOT EXISTS cost_price_snapshot BIGINT NOT NULL DEFAULT 0;

-- Backfill historis aman untuk baris transaksi/pesanan sebelum migrasi
UPDATE transaction_items ti
SET cost_price_snapshot = COALESCE(ROUND(p.buy_price)::BIGINT, 0)
FROM products p
WHERE ti.product_id = p.id
  AND ti.cost_price_snapshot = 0;

UPDATE order_items oi
SET cost_price_snapshot = COALESCE(ROUND(p.buy_price)::BIGINT, 0)
FROM products p
WHERE oi.product_id = p.id
  AND oi.cost_price_snapshot = 0;

CREATE INDEX IF NOT EXISTS idx_transactions_status_created_at ON transactions (status, created_at);
CREATE INDEX IF NOT EXISTS idx_orders_status_created_at       ON orders (status, created_at);
