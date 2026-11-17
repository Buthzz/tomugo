// Struktur request produk
package request

// CreateProductRequest adalah payload untuk membuat produk baru (TMG-23).
type CreateProductRequest struct {
	Name        string  `json:"name" binding:"required,min=2,max=255"`
	Description string  `json:"description" binding:"omitempty"`
	ImageURL    string  `json:"image_url" binding:"omitempty,url"`
	Category    string  `json:"category" binding:"omitempty"`
	SellPrice   float64 `json:"sell_price" binding:"required,gte=0"`
	BuyPrice    float64 `json:"buy_price" binding:"required,gte=0"`
	Stock       int     `json:"stock" binding:"gte=0"`
	MinStock    int     `json:"min_stock" binding:"gte=0"`
	Unit        string  `json:"unit" binding:"required,min=1,max=50"`
}

// UpdateProductRequest adalah payload untuk memperbarui produk yang sudah ada.
type UpdateProductRequest struct {
	Name        string  `json:"name" binding:"required,min=2,max=255"`
	Description string  `json:"description" binding:"omitempty"`
	ImageURL    string  `json:"image_url" binding:"omitempty,url"`
	Category    string  `json:"category" binding:"omitempty"`
	SellPrice   float64 `json:"sell_price" binding:"required,gte=0"`
	BuyPrice    float64 `json:"buy_price" binding:"required,gte=0"`
	Stock       int     `json:"stock" binding:"gte=0"`
	MinStock    int     `json:"min_stock" binding:"gte=0"`
	Unit        string  `json:"unit" binding:"required,min=1,max=50"`
	IsActive    *bool   `json:"is_active" binding:"required"`
}
