package main

import (
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestRequireAPIKey(t *testing.T) {
	h := RequireAPIKey(StaticKeySource("secret"), NewHandler(newMemStore()))
	tests := []struct {
		name, method, path, key string
		want                    int
	}{
		{"health check without key", "GET", "/healthz", "", http.StatusOK},
		{"missing key", "GET", "/items", "", http.StatusUnauthorized},
		{"wrong key", "GET", "/items", "wrong", http.StatusUnauthorized},
		{"correct key", "GET", "/items", "secret", http.StatusOK},
		{"correct key, write", "POST", "/items", "secret", http.StatusCreated},
		{"missing key, write", "DELETE", "/items/1", "", http.StatusUnauthorized},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			body := ""
			if tt.method == "POST" {
				body = `{"name":"x"}`
			}
			req := httptest.NewRequest(tt.method, tt.path, strings.NewReader(body))
			if tt.key != "" {
				req.Header.Set(APIKeyHeader, tt.key)
			}
			rec := httptest.NewRecorder()
			h.ServeHTTP(rec, req)
			if rec.Code != tt.want {
				t.Errorf("status %d, want %d", rec.Code, tt.want)
			}
		})
	}
}

func TestRequireAPIKeyFailsClosed(t *testing.T) {
	broken := KeySource(func() (string, error) { return "", errors.New("unreadable") })
	h := RequireAPIKey(broken, NewHandler(newMemStore()))
	req := httptest.NewRequest("GET", "/items", nil)
	req.Header.Set(APIKeyHeader, "")
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	if rec.Code != http.StatusInternalServerError {
		t.Fatalf("status %d, want %d", rec.Code, http.StatusInternalServerError)
	}
}

func TestFileKeySourceRereadsRotatedKey(t *testing.T) {
	path := filepath.Join(t.TempDir(), "api-key")
	if err := os.WriteFile(path, []byte("old\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	keys := FileKeySource(path)
	if got, _ := keys(); got != "old" {
		t.Fatalf("got %q, want %q", got, "old")
	}
	if err := os.WriteFile(path, []byte("new"), 0o600); err != nil {
		t.Fatal(err)
	}
	if got, _ := keys(); got != "new" {
		t.Fatalf("got %q after rotation, want %q", got, "new")
	}
}
