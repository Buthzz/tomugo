// Inisialisasi structured logger
package logger

import (
	"log/slog"
	"os"
)

var defaultLogger *slog.Logger

// Init menginisialisasi logger global berdasarkan environment.
// mode: "production" → JSON handler; lainnya → Text handler berwarna.
func Init(mode string) {
	var handler slog.Handler

	opts := &slog.HandlerOptions{
		Level:     slog.LevelDebug,
		AddSource: mode == "production",
	}

	if mode == "production" {
		handler = slog.NewJSONHandler(os.Stdout, opts)
	} else {
		handler = slog.NewTextHandler(os.Stdout, opts)
	}

	defaultLogger = slog.New(handler)
	slog.SetDefault(defaultLogger)
}

// Get mengembalikan logger yang sudah diinisialisasi.
// Jika belum diinisialisasi, kembalikan logger default.
func Get() *slog.Logger {
	if defaultLogger == nil {
		return slog.Default()
	}
	return defaultLogger
}

// Info log level info.
func Info(msg string, args ...any) {
	Get().Info(msg, args...)
}

// Error log level error.
func Error(msg string, args ...any) {
	Get().Error(msg, args...)
}

// Debug log level debug.
func Debug(msg string, args ...any) {
	Get().Debug(msg, args...)
}

// Warn log level warn.
func Warn(msg string, args ...any) {
	Get().Warn(msg, args...)
}
