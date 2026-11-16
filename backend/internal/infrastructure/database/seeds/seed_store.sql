-- Data awal (seed) pengaturan toko TOMUGO (Toko Muttoyah Go)
INSERT INTO store_settings (id, name, address, phone, operating_hours, description, logo_url, updated_at)
VALUES (
    'default',
    'TOMUGO (Toko Muttoyah Go)',
    'Jl. Raya Telang No. 12, Kamal, Bangkalan, Madura 69162',
    '081234567890',
    '07:00 - 21:00 WIB',
    'Toko Kelontong Modern Mitra Resmi TOMUGO (Toko Muttoyah Go) - Melayani Belanja Offline Kasir POS & Belanja Online Desa',
    'https://r2-tomugo.zenx.my.id/store/logo.png',
    NOW()
)
ON CONFLICT (id) DO UPDATE
SET
    name = EXCLUDED.name,
    address = EXCLUDED.address,
    phone = EXCLUDED.phone,
    operating_hours = EXCLUDED.operating_hours,
    description = EXCLUDED.description,
    logo_url = EXCLUDED.logo_url,
    updated_at = NOW();
