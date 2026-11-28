// Store kuotasi ongkos kirim berbasis TTL di memori/cache untuk verifikasi zero-trust saat checkout (TMG-74)
package cache

import (
	"sync"
	"time"

	"tomugo/backend/internal/domain/entity"
)

// RateQuoteStore mendefinisikan kontrak penyimpanan kuotasi ongkos kirim dengan TTL.
type RateQuoteStore interface {
	SaveQuote(quote entity.RateQuote)
	GetQuote(quoteID string) (*entity.RateQuote, bool)
	DeleteQuote(quoteID string)
}

type inMemoryRateQuoteStore struct {
	mu     sync.RWMutex
	quotes map[string]entity.RateQuote
}

// NewRateQuoteStore membuat instance RateQuoteStore dengan TTL di memori proses backend.
func NewRateQuoteStore() RateQuoteStore {
	return &inMemoryRateQuoteStore{
		quotes: make(map[string]entity.RateQuote),
	}
}

func (s *inMemoryRateQuoteStore) SaveQuote(quote entity.RateQuote) {
	if quote.QuoteID == "" {
		return
	}
	s.mu.Lock()
	defer s.mu.Unlock()

	now := time.Now()
	for id, q := range s.quotes {
		if now.After(q.ExpiresAt) {
			delete(s.quotes, id)
		}
	}
	if quote.ExpiresAt.IsZero() {
		quote.ExpiresAt = now.Add(15 * time.Minute)
	}
	s.quotes[quote.QuoteID] = quote
}

func (s *inMemoryRateQuoteStore) GetQuote(quoteID string) (*entity.RateQuote, bool) {
	if quoteID == "" {
		return nil, false
	}
	s.mu.RLock()
	quote, ok := s.quotes[quoteID]
	s.mu.RUnlock()
	if !ok {
		return nil, false
	}
	if time.Now().After(quote.ExpiresAt) {
		s.DeleteQuote(quoteID)
		return nil, false
	}
	copyQuote := quote
	return &copyQuote, true
}

func (s *inMemoryRateQuoteStore) DeleteQuote(quoteID string) {
	if quoteID == "" {
		return
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	delete(s.quotes, quoteID)
}
