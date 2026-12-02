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

// NewReportServiceWithClock membuat ReportUsecase dengan fungsi waktu kustom (mempermudah uji unit zona Asia/Jakarta).
func NewReportServiceWithClock(reportRepo repository.ReportRepository, nowFunc func() time.Time) usecase.ReportUsecase {
	if nowFunc == nil {
		nowFunc = time.Now
	}
	return &reportService{
		reportRepo: reportRepo,
		nowFunc:    nowFunc,
	}
}

func jakartaLocation() *time.Location {
	loc, err := time.LoadLocation("Asia/Jakarta")
	if err != nil {
		return time.FixedZone("WIB", 7*3600)
	}
	return loc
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

// GetSalesReport menghitung batas waktu dalam zona Asia/Jakarta dan mengembalikan laporan penjualan & laba (TMG-80).
func (s *reportService) GetSalesReport(ctx context.Context, period, startDateStr, endDateStr string) (*response.SalesReportResponse, error) {
	loc := jakartaLocation()
	nowWIB := s.nowFunc().In(loc)

	normalizedPeriod := strings.ToLower(strings.TrimSpace(period))
	if startDateStr != "" || endDateStr != "" {
		normalizedPeriod = entity.ReportPeriodCustom
	} else if normalizedPeriod == "" {
		normalizedPeriod = entity.ReportPeriodDaily
	}

	var startTime, endTime time.Time
	todayStart := time.Date(nowWIB.Year(), nowWIB.Month(), nowWIB.Day(), 0, 0, 0, 0, loc)
	todayEnd := time.Date(nowWIB.Year(), nowWIB.Month(), nowWIB.Day(), 23, 59, 59, int(time.Second-time.Nanosecond), loc)

	switch normalizedPeriod {
	case entity.ReportPeriodToday, entity.ReportPeriodDaily:
		normalizedPeriod = entity.ReportPeriodDaily
		startTime = todayStart
		endTime = todayEnd
	case entity.ReportPeriodWeek, entity.ReportPeriodWeekly:
		normalizedPeriod = entity.ReportPeriodWeekly
		startTime = todayStart.AddDate(0, 0, -6)
		endTime = todayEnd
	case entity.ReportPeriodMonth, entity.ReportPeriodMonthly:
		normalizedPeriod = entity.ReportPeriodMonthly
		startTime = time.Date(nowWIB.Year(), nowWIB.Month(), 1, 0, 0, 0, 0, loc)
		endTime = todayEnd
	case entity.ReportPeriodCustom:
		if strings.TrimSpace(startDateStr) == "" || strings.TrimSpace(endDateStr) == "" {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "start_date dan end_date wajib diisi bersama (YYYY-MM-DD)")
		}
		parsedStart, err := time.ParseInLocation("2006-01-02", strings.TrimSpace(startDateStr), loc)
		if err != nil {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "format start_date harus YYYY-MM-DD")
		}
		parsedEnd, err := time.ParseInLocation("2006-01-02", strings.TrimSpace(endDateStr), loc)
		if err != nil {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "format end_date harus YYYY-MM-DD")
		}
		if parsedEnd.Before(parsedStart) {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "end_date tidak boleh lebih awal dari start_date")
		}
		startTime = parsedStart
		endTime = time.Date(parsedEnd.Year(), parsedEnd.Month(), parsedEnd.Day(), 23, 59, 59, int(time.Second-time.Nanosecond), loc)
	default:
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "periode laporan harus 'daily', 'weekly', 'monthly', atau rentang tanggal custom")
	}

	report, err := s.reportRepo.GetSalesReport(ctx, startTime, endTime)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyusun laporan penjualan toko", err)
	}

	return response.ToSalesReportResponse(normalizedPeriod, startTime, endTime, report), nil
}
