package main

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"
)

// memStore is an in-memory Store for handler tests.
type memStore struct {
	mu     sync.Mutex
	nextID int64
	items  map[int64]Item
}

func newMemStore() *memStore {
	return &memStore{nextID: 1, items: map[int64]Item{}}
}

func (s *memStore) Ping(ctx context.Context) error { return nil }

func (s *memStore) List(ctx context.Context) ([]Item, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	items := []Item{}
	for id := int64(1); id < s.nextID; id++ {
		if item, ok := s.items[id]; ok {
			items = append(items, item)
		}
	}
	return items, nil
}

func (s *memStore) Get(ctx context.Context, id int64) (Item, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	item, ok := s.items[id]
	if !ok {
		return Item{}, ErrNotFound
	}
	return item, nil
}

func (s *memStore) Create(ctx context.Context, name string) (Item, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now()
	item := Item{ID: s.nextID, Name: name, CreatedAt: now, UpdatedAt: now}
	s.items[item.ID] = item
	s.nextID++
	return item, nil
}

func (s *memStore) Update(ctx context.Context, id int64, name string) (Item, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	item, ok := s.items[id]
	if !ok {
		return Item{}, ErrNotFound
	}
	item.Name = name
	item.UpdatedAt = time.Now()
	s.items[id] = item
	return item, nil
}

func (s *memStore) Delete(ctx context.Context, id int64) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, ok := s.items[id]; !ok {
		return ErrNotFound
	}
	delete(s.items, id)
	return nil
}

func do(t *testing.T, h http.Handler, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest(method, path, strings.NewReader(body))
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

func decode[T any](t *testing.T, rec *httptest.ResponseRecorder) T {
	t.Helper()
	var v T
	if err := json.NewDecoder(rec.Body).Decode(&v); err != nil {
		t.Fatalf("decoding response: %v", err)
	}
	return v
}

func TestCRUD(t *testing.T) {
	h := NewHandler(newMemStore())

	rec := do(t, h, "POST", "/items", `{"name":"first"}`)
	if rec.Code != http.StatusCreated {
		t.Fatalf("create: status %d", rec.Code)
	}
	created := decode[Item](t, rec)
	if created.ID != 1 || created.Name != "first" {
		t.Fatalf("create: got %+v", created)
	}

	rec = do(t, h, "GET", "/items/1", "")
	if got := decode[Item](t, rec); rec.Code != http.StatusOK || got.Name != "first" {
		t.Fatalf("get: status %d, item %+v", rec.Code, got)
	}

	rec = do(t, h, "PUT", "/items/1", `{"name":"renamed"}`)
	if got := decode[Item](t, rec); rec.Code != http.StatusOK || got.Name != "renamed" {
		t.Fatalf("update: status %d, item %+v", rec.Code, got)
	}

	rec = do(t, h, "GET", "/items", "")
	if got := decode[[]Item](t, rec); rec.Code != http.StatusOK || len(got) != 1 || got[0].Name != "renamed" {
		t.Fatalf("list: status %d, items %+v", rec.Code, got)
	}

	if rec = do(t, h, "DELETE", "/items/1", ""); rec.Code != http.StatusNoContent {
		t.Fatalf("delete: status %d", rec.Code)
	}
	if rec = do(t, h, "GET", "/items/1", ""); rec.Code != http.StatusNotFound {
		t.Fatalf("get after delete: status %d", rec.Code)
	}
}

func TestErrors(t *testing.T) {
	h := NewHandler(newMemStore())
	tests := []struct {
		name, method, path, body string
		want                     int
	}{
		{"healthz", "GET", "/healthz", "", http.StatusOK},
		{"empty list", "GET", "/items", "", http.StatusOK},
		{"not found", "GET", "/items/42", "", http.StatusNotFound},
		{"update missing", "PUT", "/items/42", `{"name":"x"}`, http.StatusNotFound},
		{"delete missing", "DELETE", "/items/42", "", http.StatusNotFound},
		{"invalid id", "GET", "/items/abc", "", http.StatusBadRequest},
		{"zero id", "GET", "/items/0", "", http.StatusBadRequest},
		{"invalid JSON", "POST", "/items", `{`, http.StatusBadRequest},
		{"unknown field", "POST", "/items", `{"name":"x","extra":1}`, http.StatusBadRequest},
		{"blank name", "POST", "/items", `{"name":"  "}`, http.StatusBadRequest},
		{"long name", "POST", "/items", `{"name":"` + strings.Repeat("a", 256) + `"}`, http.StatusBadRequest},
		{"method not allowed", "PATCH", "/items/1", `{}`, http.StatusMethodNotAllowed},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if rec := do(t, h, tt.method, tt.path, tt.body); rec.Code != tt.want {
				t.Errorf("status %d, want %d", rec.Code, tt.want)
			}
		})
	}
}
