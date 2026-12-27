package transport

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func get(t *testing.T, method, path string, check Check) *httptest.ResponseRecorder {
	t.Helper()
	handler := NewHandler(slog.New(slog.DiscardHandler), 50*time.Millisecond, check)
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, httptest.NewRequestWithContext(t.Context(), method, path, nil))
	return response
}

func healthy(context.Context) error { return nil }

func broken(context.Context) error { return errors.New("dial tcp secret-host:5432: refused") }

func hanging(ctx context.Context) error {
	<-ctx.Done()
	return ctx.Err()
}

func TestEndpoints(t *testing.T) {
	for _, test := range []struct {
		name, method, path string
		check              Check
		status             int
		body               string
	}{
		{"live", "GET", "/healthz", healthy, 200, `{"status":"ok"}`},
		{"live without database", "GET", "/healthz", broken, 200, `{"status":"ok"}`},
		{"ready", "GET", "/readyz", healthy, 200, `{"status":"ready","checks":{"database":"ok"}}`},
		{"not ready", "GET", "/readyz", broken, 503, `{"status":"not_ready","checks":{"database":"unavailable"}}`},
		{"database hangs", "GET", "/readyz", hanging, 503, `{"status":"not_ready","checks":{"database":"unavailable"}}`},
		{"wrong method", "POST", "/healthz", healthy, 405, "Method Not Allowed"},
		{"unknown path", "GET", "/", healthy, 404, "404 page not found"},
	} {
		t.Run(test.name, func(t *testing.T) {
			response := get(t, test.method, test.path, test.check)
			if response.Code != test.status {
				t.Errorf("status = %d, want %d", response.Code, test.status)
			}
			if body := strings.TrimSpace(response.Body.String()); body != test.body {
				t.Errorf("body = %s, want %s", body, test.body)
			}
			if test.status == http.StatusOK && response.Header().Get("Content-Type") != "application/json" {
				t.Errorf("Content-Type = %q", response.Header().Get("Content-Type"))
			}
		})
	}
}
