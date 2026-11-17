-- Data awal (seed) pengguna untuk development (Google OAuth accounts)
INSERT INTO users (id, google_id, email, name, avatar_url, phone, role, is_active, created_at, updated_at)
VALUES
    (
        '11111111-1111-1111-1111-111111111111',
        'google-dev-owner-001',
        'owner@tomugo.id',
        'Ibu Muttoyah (Pemilik Toko Muttoyah Go)',
        'https://r2-tomugo.zenx.my.id/avatars/owner.webp',
        '081234567890',
        'pemilik',
        TRUE,
        NOW(),
        NOW()
    ),
    (
        '22222222-2222-2222-2222-222222222222',
        'google-dev-kasir-001',
        'kasir@tomugo.id',
        'Kasir Utama (Toko Muttoyah Go)',
        'https://r2-tomugo.zenx.my.id/avatars/kasir.webp',
        '081234567891',
        'kasir',
        TRUE,
        NOW(),
        NOW()
    ),
    (
        '33333333-3333-3333-3333-333333333333',
        'google-dev-pembeli-001',
        'pembeli@tomugo.id',
        'Pelanggan Setia (Toko Muttoyah Go)',
        'https://r2-tomugo.zenx.my.id/avatars/pembeli.webp',
        '081234567892',
        'pembeli',
        TRUE,
        NOW(),
        NOW()
    ),
    (
        '44444444-4444-4444-4444-444444444444',
        'google-dev-kasir-zakaria',
        'kasir.zakaria@tomugo.id',
        'Zakaria Mujur Prasetyo (Kasir)',
        'https://r2-tomugo.zenx.my.id/avatars/zakaria.webp',
        '081311112222',
        'kasir',
        TRUE,
        NOW(),
        NOW()
    )
ON CONFLICT (email) DO UPDATE
SET
    role = EXCLUDED.role,
    is_active = EXCLUDED.is_active,
    name = EXCLUDED.name,
    avatar_url = EXCLUDED.avatar_url;
