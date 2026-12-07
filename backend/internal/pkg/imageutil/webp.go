// Package imageutil mengelola optimasi dan konversi berkas gambar ke format WebP untuk efisiensi penyimpanan Cloudflare R2
package imageutil

import (
	"bytes"
	"fmt"
	"os"
	"os/exec"
)

// ConvertToWebP mengonversi payload gambar (PNG, JPEG, dsb) menjadi WebP menggunakan cwebp jika tersedia.
// Jika berkas sudah berformat WebP atau konverter eksternal belum tersedia, data dikembalikan secara aman.
func ConvertToWebP(input []byte) ([]byte, error) {
	if len(input) >= 12 && string(input[:4]) == "RIFF" && string(input[8:12]) == "WEBP" {
		return input, nil
	}

	// Periksa ketersediaan cwebp pada sistem
	if _, err := exec.LookPath("cwebp"); err != nil {
		return input, nil
	}

	tmpIn, err := os.CreateTemp("", "tomugo-img-in-*")
	if err != nil {
		return input, fmt.Errorf("gagal membuat berkas sementara: %w", err)
	}
	defer os.Remove(tmpIn.Name())
	defer tmpIn.Close()

	if _, err := tmpIn.Write(input); err != nil {
		return input, fmt.Errorf("gagal menulis data gambar: %w", err)
	}
	tmpIn.Close()

	tmpOut, err := os.CreateTemp("", "tomugo-img-out-*.webp")
	if err != nil {
		return input, fmt.Errorf("gagal membuat berkas keluaran WebP: %w", err)
	}
	tmpOutName := tmpOut.Name()
	tmpOut.Close()
	defer os.Remove(tmpOutName)

	cmd := exec.Command("cwebp", "-q", "80", "-m", "4", "-mt", tmpIn.Name(), "-o", tmpOutName)
	var stderr bytes.Buffer
	cmd.Stderr = &stderr

	if err := cmd.Run(); err != nil {
		return input, nil
	}

	converted, err := os.ReadFile(tmpOutName)
	if err != nil || len(converted) == 0 {
		return input, nil
	}

	return converted, nil
}
