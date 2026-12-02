-- Migrasi naik: tabel pelacakan media_uploads (orphan cleanup) & kolom relatif image_path produk (TMG-134)
CREATE TABLE IF NOT EXISTS media_uploads (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    object_key   VARCHAR(500) NOT NULL UNIQUE,
    bucket       VARCHAR(100) NOT NULL,
    asset_type   VARCHAR(50)  NOT NULL,
    visibility   VARCHAR(20)  NOT NULL DEFAULT 'public',
    content_type VARCHAR(100) NOT NULL,
    size_bytes   BIGINT       NOT NULL DEFAULT 0,
    status       VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
    uploaded_by  UUID         REFERENCES users(id) ON DELETE SET NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_media_uploads_status_created_at ON media_uploads (status, created_at);
CREATE INDEX IF NOT EXISTS idx_media_uploads_uploaded_by       ON media_uploads (uploaded_by);

DROP TRIGGER IF EXISTS set_timestamp_media_uploads ON media_uploads;
CREATE TRIGGER set_timestamp_media_uploads
BEFORE UPDATE ON media_uploads
FOR EACH ROW
EXECUTE FUNCTION trigger_set_timestamp();

ALTER TABLE products
    ADD COLUMN IF NOT EXISTS image_path VARCHAR(500);
