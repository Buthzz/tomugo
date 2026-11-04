.PHONY: run build test test-coverage migrate-up migrate-down seed tidy lint clean

# Menjalankan backend secara lokal
run:
	go run cmd/server/main.go

# Membangun binary produksi
build:
	CGO_ENABLED=0 go build -ldflags="-w -s" -o bin/server cmd/server/main.go

# Menjalankan seluruh pengujian unit & integrasi
test:
	go test -v -race ./...

# Menjalankan pengujian dengan coverage
test-coverage:
	go test -v -coverprofile=coverage.out ./...
	go tool cover -html=coverage.out -o coverage.html

# Merapikan dependensi go.mod
tidy:
	go mod tidy

# Menghapus artifact build
clean:
	rm -rf bin/ coverage.out coverage.html
