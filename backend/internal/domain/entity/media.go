// Entitas domain media upload Cloudflare R2, validasi MIME/ukuran, dan siklus orphan cleanup (TMG-134)
package entity

import (
	"fmt"
	"net/url"
	"strings"
	"time"

	"github.com/google/uuid"
)

// Konstanta tipe aset & status siklus hidup media_uploads.
const (
	MediaAssetProduct    = "product"
	MediaAssetStoreLogo  = "store_logo"
	MediaAssetAvatar     = "avatar"
	MediaAssetPrivateDoc = "private_doc"

	MediaVisibilityPublic  = "public"
	MediaVisibilityPrivate = "private"

	MediaStatusPending  = "PENDING"
	MediaStatusAttached = "ATTACHED"
	MediaStatusDeleted  = "DELETED"

	MaxAvatarUploadBytes  int64 = 2 * 1024 * 1024 // 2 MB
	MaxProductUploadBytes int64 = 5 * 1024 * 1024 // 5 MB

	PresignPutTTL = 10 * time.Minute // TTL presigned PUT upload (10 menit)
	PresignGetTTL = 5 * time.Minute  // TTL presigned GET download dokumen privat (5 menit)
)

// MediaUpload merepresentasikan catatan unggahan R2 untuk mencegah file yatim (orphan cleanup).
type MediaUpload struct {
	ID          uuid.UUID  `json:"id"`
	ObjectKey   string     `json:"object_key"`
	Bucket      string     `json:"bucket"`
	AssetType   string     `json:"asset_type"`
	Visibility  string     `json:"visibility"`
	ContentType string     `json:"content_type"`
	SizeBytes   int64      `json:"size_bytes"`
	Status      string     `json:"status"`
	UploadedBy  *uuid.UUID `json:"uploaded_by,omitempty"`
	CreatedAt   time.Time  `json:"created_at"`
	UpdatedAt   time.Time  `json:"updated_at"`
}

// ValidateMediaUpload memvalidasi tipe aset, MIME Content-Type, dan batas ukuran maksimal berkas.
func ValidateMediaUpload(assetType, contentType string, sizeBytes int64) (visibility string, ext string, maxBytes int64, err error) {
	cleanAsset := strings.ToLower(strings.TrimSpace(assetType))
	cleanMIME := strings.ToLower(strings.TrimSpace(contentType))

	switch cleanMIME {
	case "image/jpeg", "image/jpg":
		ext = "jpg"
	case "image/png":
		ext = "png"
	case "image/webp":
		ext = "webp"
	case "application/pdf":
		if cleanAsset != MediaAssetPrivateDoc {
			return "", "", 0, fmt.Errorf("berkas PDF hanya diizinkan untuk asset_type private_doc")
		}
		ext = "pdf"
	default:
		return "", "", 0, fmt.Errorf("Content-Type '%s' tidak didukung (izinkan: image/jpeg, image/png, image/webp)", contentType)
	}

	switch cleanAsset {
	case MediaAssetAvatar:
		visibility = MediaVisibilityPublic
		maxBytes = MaxAvatarUploadBytes
	case MediaAssetProduct, MediaAssetStoreLogo:
		visibility = MediaVisibilityPublic
		maxBytes = MaxProductUploadBytes
	case MediaAssetPrivateDoc:
		visibility = MediaVisibilityPrivate
		maxBytes = MaxProductUploadBytes
	default:
		return "", "", 0, fmt.Errorf("asset_type '%s' tidak valid (gunakan: product, store_logo, avatar, private_doc)", assetType)
	}

	if sizeBytes <= 0 {
		return "", "", 0, fmt.Errorf("ukuran berkas harus lebih besar dari 0 byte")
	}
	if sizeBytes > maxBytes {
		return "", "", 0, fmt.Errorf("ukuran berkas %d byte melebihi batas maksimal %d MB untuk %s", sizeBytes, maxBytes/(1024*1024), cleanAsset)
	}

	return visibility, ext, maxBytes, nil
}

// GenerateMediaObjectKey menghasilkan path relatif object_key unik berbasis UUID tanpa menyimpan domain penuh r2.dev.
func GenerateMediaObjectKey(assetType, ext string, now time.Time) string {
	prefix := "products"
	switch strings.ToLower(strings.TrimSpace(assetType)) {
	case MediaAssetAvatar:
		prefix = "avatars"
	case MediaAssetStoreLogo:
		prefix = "store"
	case MediaAssetPrivateDoc:
		prefix = "private-docs"
	}
	return fmt.Sprintf("%s/%04d/%s.%s", prefix, now.Year(), uuid.NewString(), strings.TrimPrefix(ext, "."))
}

// NormalizeObjectKey menghapus skema & domain CDN/R2 agar database hanya menyimpan path relatif object_key.
func NormalizeObjectKey(rawPathOrURL, cdnBaseURL string) string {
	trimmed := strings.TrimSpace(rawPathOrURL)
	if trimmed == "" {
		return ""
	}
	base := strings.TrimRight(strings.TrimSpace(cdnBaseURL), "/")
	if base != "" && strings.HasPrefix(trimmed, base+"/") {
		return strings.TrimPrefix(trimmed, base+"/")
	}
	if strings.HasPrefix(trimmed, "http://") || strings.HasPrefix(trimmed, "https://") {
		if parsed, err := url.Parse(trimmed); err == nil && parsed.Path != "" {
			return strings.TrimLeft(parsed.Path, "/")
		}
	}
	return strings.TrimLeft(trimmed, "/")
}
