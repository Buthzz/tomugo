// Konfigurasi server HTTP
package config

import (
	"os"
	"strconv"
)

// ServerConfig menyimpan parameter server HTTP.
type ServerConfig struct {
	Port           string
	Mode           string // "release", "debug"
	ReadTimeout    int    // detik
	WriteTimeout   int    // detik
	AllowedOrigins []string
}

func loadServerConfig() ServerConfig {
	port := os.Getenv("APP_PORT")
	if port == "" {
		port = "8080"
	}

	mode := os.Getenv("GIN_MODE")
	if mode == "" {
		if os.Getenv("APP_ENV") == "production" {
			mode = "release"
		} else {
			mode = "debug"
		}
	}

	readTimeout, _ := strconv.Atoi(os.Getenv("HTTP_READ_TIMEOUT_SECONDS"))
	if readTimeout == 0 {
		readTimeout = 60
	}

	writeTimeout, _ := strconv.Atoi(os.Getenv("HTTP_WRITE_TIMEOUT_SECONDS"))
	if writeTimeout == 0 {
		writeTimeout = 60
	}

	return ServerConfig{
		Port:           port,
		Mode:           mode,
		ReadTimeout:    readTimeout,
		WriteTimeout:   writeTimeout,
		AllowedOrigins: []string{"*"},
	}
}
