// Layanan bisnis laporan penjualan dan produk terlaris (TMG-83, TMG-84)
package service

import (
	"context"
	"strings"
	"time"

	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
)

type reportService struct {
	reportRepo repository.ReportRepository
	nowFunc    func() time.Time
}

// NewReportService membuat instance ReportUsecase baru.
func NewReportService(reportRepo repository.ReportRepository) usecase.ReportUsecase {
	return &reportService{
		reportRepo: reportRepo,
		nowFunc:    time.Now,
	}
}

// GetTopProducts menghitung rentang waktu (Asia/Jakarta) dan mengambil daftar produk terlaris (maksimal 5).
func (s *reportService) GetTopProducts(ctx context.Context, period string, limit int) (*response.TopProductsResponse, error) {
	normalizedPeriod := strings.ToLower(strings.TrimSpace(period))
	if normalizedPeriod == "" {
		normalizedPeriod = entity.ReportPeriodWeek
	}

	if normalizedPeriod != entity.ReportPeriodWeek && normalizedPeriod != entity.ReportPeriodMonth {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "periode laporan harus 'week' atau 'month'")
	}

	if limit <= 0 || limit > 5 {
		limit = 5
	}

	loc, err := time.LoadLocation("Asia/Jakarta")
	if err != nil {
		loc = time.FixedZone("WIB", 7*3600)
	}

	endTime := s.nowFunc().In(loc)
	var startTime time.Time
	switch normalizedPeriod {
	case entity.ReportPeriodWeek:
		startTime = endTime.AddDate(0, 0, -7)
	case entity.ReportPeriodMonth:
		startTime = endTime.AddDate(0, -1, 0)
	}

	products, err := s.reportRepo.GetTopProducts(ctx, startTime, endTime, limit)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar produk terlaris", err)
	}

	return response.ToTopProductsResponse(normalizedPeriod, startTime, endTime, products), nil
}
