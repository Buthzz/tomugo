-- Migrasi naik: tambah dimensi produk & metadata kurir Biteship / webhook pengiriman (TMG-74)
ALTER TABLE products
    ADD COLUMN IF NOT EXISTS weight_gram INTEGER NOT NULL DEFAULT 500,
    ADD COLUMN IF NOT EXISTS length_cm   INTEGER NOT NULL DEFAULT 15,
    ADD COLUMN IF NOT EXISTS width_cm    INTEGER NOT NULL DEFAULT 12,
    ADD COLUMN IF NOT EXISTS height_cm   INTEGER NOT NULL DEFAULT 8;

ALTER TABLE orders
    ADD COLUMN IF NOT EXISTS destination_postal_code VARCHAR(10),
    ADD COLUMN IF NOT EXISTS destination_district    VARCHAR(120),
    ADD COLUMN IF NOT EXISTS destination_latitude    DOUBLE PRECISION NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS destination_longitude   DOUBLE PRECISION NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS courier_code            VARCHAR(50),
    ADD COLUMN IF NOT EXISTS courier_service_code    VARCHAR(50),
    ADD COLUMN IF NOT EXISTS courier_name            VARCHAR(100),
    ADD COLUMN IF NOT EXISTS rate_quote_id           VARCHAR(100),
    ADD COLUMN IF NOT EXISTS waybill_number          VARCHAR(100),
    ADD COLUMN IF NOT EXISTS biteship_order_id       VARCHAR(100),
    ADD COLUMN IF NOT EXISTS shipping_status         VARCHAR(50),
    ADD COLUMN IF NOT EXISTS shipping_status_weight  INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS actual_shipping_cost    NUMERIC(15, 2) NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS shipping_cost_diff      NUMERIC(15, 2) NOT NULL DEFAULT 0;

CREATE INDEX IF NOT EXISTS idx_orders_biteship_order_id ON orders (biteship_order_id);
CREATE INDEX IF NOT EXISTS idx_orders_waybill_number    ON orders (waybill_number);
CREATE INDEX IF NOT EXISTS idx_orders_rate_quote_id     ON orders (rate_quote_id);
