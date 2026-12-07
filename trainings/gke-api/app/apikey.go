package main

import (
	"crypto/subtle"
	"errors"
	"net/http"
	"os"
	"strings"
)

// APIKeyHeader carries the shared API key on every request except health checks.
const APIKeyHeader = "X-API-Key"

// KeySource returns the current API key.
type KeySource func() (string, error)

// FileKeySource reads the key from a file on every call, so a rotated key
// (re-mounted by the GKE Secret Manager add-on) takes effect without a restart.
func FileKeySource(path string) KeySource {
	return func() (string, error) {
		b, err := os.ReadFile(path)
		if err != nil {
			return "", err
		}
		return strings.TrimSpace(string(b)), nil
	}
}

// StaticKeySource returns a fixed key (local development).
func StaticKeySource(key string) KeySource {
	return func() (string, error) { return key, nil }
}

// KeySourceFromEnv uses API_KEY_FILE (GKE) or API_KEY (local development).
func KeySourceFromEnv() (KeySource, error) {
	if path := os.Getenv("API_KEY_FILE"); path != "" {
		return FileKeySource(path), nil
	}
	if key := os.Getenv("API_KEY"); key != "" {
		return StaticKeySource(key), nil
	}
	return nil, errors.New("API_KEY_FILE or API_KEY is required")
}

// RequireAPIKey rejects requests without the correct key. Health checks are
// exempt: load balancer and kubelet probes do not send it.
func RequireAPIKey(keys KeySource, next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/healthz" || r.URL.Path == "/readyz" {
			next.ServeHTTP(w, r)
			return
		}
		want, err := keys()
		if err != nil || want == "" {
			internalError(w, errors.Join(errors.New("reading API key"), err))
			return
		}
		got := r.Header.Get(APIKeyHeader)
		if subtle.ConstantTimeCompare([]byte(got), []byte(want)) != 1 {
			writeError(w, http.StatusUnauthorized, "invalid or missing API key")
			return
		}
		next.ServeHTTP(w, r)
	})
}
