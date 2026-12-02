// Response DTO endpoint presigned upload/download media Cloudflare R2 (TMG-134)
package response

// PresignUploadResponse mengembalikan URL PUT bertanda tangan singkat (10 menit) serta object_key relatif.
type PresignUploadResponse struct {
	PresignedURL string `json:"presigned_url"`
	ObjectKey    string `json:"object_key"`
	PublicURL    string `json:"public_url,omitempty"`
	Bucket       string `json:"bucket"`
	Visibility   string `json:"visibility"`
	ContentType  string `json:"content_type"`
	ExpiresIn    int64  `json:"expires_in"`
}

// PresignDownloadResponse mengembalikan URL GET bertanda tangan singkat (5 menit) untuk dokumen privat.
type PresignDownloadResponse struct {
	PresignedURL string `json:"presigned_url"`
	ObjectKey    string `json:"object_key"`
	Bucket       string `json:"bucket"`
	ExpiresIn    int64  `json:"expires_in"`
}

// AttachMediaResponse mengonfirmasi media telah berstatus ATTACHED dengan object_key relatif.
type AttachMediaResponse struct {
	ObjectKey string `json:"object_key"`
	PublicURL string `json:"public_url,omitempty"`
	Status    string `json:"status"`
}

// CleanupOrphansResponse melaporkan jumlah berkas PENDING >24 jam yang berhasil dibersihkan dari R2.
type CleanupOrphansResponse struct {
	ScannedCount int      `json:"scanned_count"`
	DeletedCount int      `json:"deleted_count"`
	FailedKeys   []string `json:"failed_keys"`
}
