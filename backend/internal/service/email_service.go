// Layanan pengiriman email (placeholder)
package service

import (
	"context"

	"tomugo/backend/internal/pkg/logger"
)

// EmailService menyediakan fungsi pengiriman notifikasi email.
type EmailService struct{}

// NewEmailService membuat instance EmailService baru.
func NewEmailService() *EmailService {
	return &EmailService{}
}

// SendEmail mencatat pengiriman email simulasi.
func (s *EmailService) SendEmail(ctx context.Context, to, subject, body string) error {
	logger.Info("simulasi pengiriman email", "to", to, "subject", subject)
	return nil
}
