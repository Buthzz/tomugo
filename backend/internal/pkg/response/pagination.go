// Struktur dan helper paginasi
package response

// MetaPagination menyimpan informasi metadata paginasi data.
type MetaPagination struct {
	Page       int   `json:"page"`
	Limit      int   `json:"limit"`
	TotalItems int64 `json:"total_items"`
	TotalPages int   `json:"total_pages"`
}

// CalculatePagination menghitung metadata paginasi berdasarkan page, limit, dan total items.
func CalculatePagination(page, limit int, totalItems int64) MetaPagination {
	if page <= 0 {
		page = 1
	}
	if limit <= 0 {
		limit = 10
	}

	totalPages := int((totalItems + int64(limit) - 1) / int64(limit))
	if totalPages == 0 {
		totalPages = 1
	}

	return MetaPagination{
		Page:       page,
		Limit:      limit,
		TotalItems: totalItems,
		TotalPages: totalPages,
	}
}

// PaginatedData adalah wadah data berpaginasi beserta metadata-nya.
type PaginatedData struct {
	Items      any            `json:"items"`
	Pagination MetaPagination `json:"pagination"`
}
