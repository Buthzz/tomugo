-- Data awal (seed) pengguna untuk development (Google OAuth accounts)
INSERT INTO users (id, google_id, email, name, avatar_url, phone, role, is_active, created_at, updated_at)
VALUES
    (
        '11111111-1111-1111-1111-111111111111',
        'google-dev-owner-001',
        'owner@tomugo.id',
        'Owner Tomugo',
        'https://ui-avatars.com/api/?name=Owner+Tomugo&background=0D8ABC&color=fff',
        '081234567890',
        'owner',
        TRUE,
        NOW(),
        NOW()
    ),
    (
        '22222222-2222-2222-2222-222222222222',
        'google-dev-kasir-001',
        'kasir@tomugo.id',
        'Kasir Tomugo',
        'https://ui-avatars.com/api/?name=Kasir+Tomugo&background=28a745&color=fff',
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
        'Pembeli Tomugo',
        'https://ui-avatars.com/api/?name=Pembeli+Tomugo&background=6c757d&color=fff',
        '081234567892',
        'pembeli',
        TRUE,
        NOW(),
        NOW()
    ),
    (
        '44444444-4444-4444-4444-444444444444',
        'google-dev-kasir-zakaria',
        'zakariamujur6@gmail.com',
        'Zakaria Mujur Prasetyo',
        'https://ui-avatars.com/api/?name=Zakaria+Mujur&background=28a745&color=fff',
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
    name = EXCLUDED.name;
