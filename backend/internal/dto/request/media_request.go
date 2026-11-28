// Request DTO endpoint presigned upload/download media Cloudflare R2 (TMG-134)
package request

// PresignUploadRequest mendefinisikan permintaan URL upload langsung ke R2.
type PresignUploadRequest struct {
	AssetType   string `json:"asset_type" binding:"required"`   // product | store_logo | avatar | private_doc
	ContentType string `json:"content_type" binding:"required"` // image/jpeg | image/png | image/webp | application/pdf
	SizeBytes   int64  `json:"size_bytes" binding:"required,gt=0"`
}

// AttachMediaRequest menandai media berstatus PENDING telah tertaut ke entitas di basis data.
type AttachMediaRequest struct {
	ObjectKey string `json:"object_key" binding:"required"`
}

// CleanupOrphansRequest mendefinisikan batas usia minimum media yatim yang akan dibersihkan (default 24 jam).
type CleanupOrphansRequest struct {
	MaxAgeHours int `json:"max_age_hours"`
}
