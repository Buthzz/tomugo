-- Data awal (seed) transaksi POS kasir dan pesanan Ecommerce daring TOMUGO (Toko Muttoyah Go)

-- 1. Transaksi POS Kasir (Offline In-Store POS Transaction)
INSERT INTO transactions (id, code, cashier_id, total_amount, paid_amount, change_amount, payment_method, status, created_at, updated_at)
VALUES (
    '55555555-5555-5555-5555-555555555551',
    'TRX-20261113-POS001',
    '22222222-2222-2222-2222-222222222222',
    10500,
    15000,
    4500,
    'cash',
    'completed',
    NOW() - INTERVAL '1 hour',
    NOW() - INTERVAL '1 hour'
)
ON CONFLICT (code) DO NOTHING;

-- Item Transaksi POS
INSERT INTO transaction_items (id, transaction_id, product_id, quantity, unit_price, subtotal)
VALUES (
    '66666666-6666-6666-6666-666666666661',
    '55555555-5555-5555-5555-555555555551',
    '00000000-0000-0000-0000-000000000006',
    2,
    3200,
    6400
),
(
    '66666666-6666-6666-6666-666666666662',
    '55555555-5555-5555-5555-555555555551',
    '00000000-0000-0000-0000-000000000018',
    1,
    4100,
    4100
)
ON CONFLICT (id) DO NOTHING;

-- 2. Pesanan Ecommerce Online (Pembeli Belanja Daring)
INSERT INTO orders (id, order_number, buyer_id, status, delivery_type, shipping_address, subtotal, shipping_cost, total_amount, payment_method, payment_ref, notes, created_at, updated_at)
VALUES (
    '77777777-7777-7777-7777-777777777771',
    'ORD-20261114-ECO001',
    '33333333-3333-3333-3333-333333333333',
    'paid',
    'store_delivery',
    'Perumahan Telang Indah Blok B No. 4, Kamal, Bangkalan, Madura',
    23000,
    0,
    23000,
    'qris',
    'DS-DUITKU-ECOMMERCE-REF001',
    'Tolong ditaruh di teras depan jika belum ada orang di rumah',
    NOW() - INTERVAL '2 hours',
    NOW() - INTERVAL '2 hours'
)
ON CONFLICT (order_number) DO NOTHING;

-- Item Pesanan Ecommerce
INSERT INTO order_items (id, order_id, product_id, quantity, unit_price, subtotal)
VALUES (
    '88888888-8888-8888-8888-888888888881',
    '77777777-7777-7777-7777-777777777771',
    '00000000-0000-0000-0000-000000000016',
    1,
    16500,
    16500
),
(
    '88888888-8888-8888-8888-888888888882',
    '77777777-7777-7777-7777-777777777771',
    '00000000-0000-0000-0000-000000000019',
    1,
    6500,
    6500
)
ON CONFLICT (id) DO NOTHING;
