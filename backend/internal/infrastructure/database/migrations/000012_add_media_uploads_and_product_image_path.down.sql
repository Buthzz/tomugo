-- Migrasi turun: hapus tabel media_uploads & kolom image_path produk (TMG-134)
ALTER TABLE products
    DROP COLUMN IF EXISTS image_path;

DROP TRIGGER IF EXISTS set_timestamp_media_uploads ON media_uploads;
DROP INDEX IF EXISTS idx_media_uploads_uploaded_by;
DROP INDEX IF EXISTS idx_media_uploads_status_created_at;
DROP TABLE IF EXISTS media_uploads;
