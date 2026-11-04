-- Migrasi turun: hapus tabel pesanan online dan itemnya
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TYPE IF EXISTS delivery_type;
DROP TYPE IF EXISTS order_status;
