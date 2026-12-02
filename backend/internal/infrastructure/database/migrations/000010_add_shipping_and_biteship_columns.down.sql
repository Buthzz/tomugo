-- Migrasi turun: hapus kolom dimensi produk & metadata kurir Biteship (TMG-74)
DROP INDEX IF EXISTS idx_orders_rate_quote_id;
DROP INDEX IF EXISTS idx_orders_waybill_number;
DROP INDEX IF EXISTS idx_orders_biteship_order_id;

ALTER TABLE orders
    DROP COLUMN IF EXISTS shipping_cost_diff,
    DROP COLUMN IF EXISTS actual_shipping_cost,
    DROP COLUMN IF EXISTS shipping_status_weight,
    DROP COLUMN IF EXISTS shipping_status,
    DROP COLUMN IF EXISTS biteship_order_id,
    DROP COLUMN IF EXISTS waybill_number,
    DROP COLUMN IF EXISTS rate_quote_id,
    DROP COLUMN IF EXISTS courier_name,
    DROP COLUMN IF EXISTS courier_service_code,
    DROP COLUMN IF EXISTS courier_code,
    DROP COLUMN IF EXISTS destination_longitude,
    DROP COLUMN IF EXISTS destination_latitude,
    DROP COLUMN IF EXISTS destination_district,
    DROP COLUMN IF EXISTS destination_postal_code;

ALTER TABLE products
    DROP COLUMN IF EXISTS height_cm,
    DROP COLUMN IF EXISTS width_cm,
    DROP COLUMN IF EXISTS length_cm,
    DROP COLUMN IF EXISTS weight_gram;
