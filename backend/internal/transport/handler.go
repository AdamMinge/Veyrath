// Package transport exposes the backend over HTTP/JSON.
package transport

import (
	"context"
	"encoding/json"
	"log/slog"
	"net/http"
	"time"
)

// Check reports whether a dependency is usable; nil means it is.
type Check func(context.Context) error

type statusResponse struct {
	Status string            `json:"status"`
	Checks map[string]string `json:"checks,omitempty"`
}

// NewHandler returns the HTTP API. Every request context expires after
// requestTimeout.
func NewHandler(logger *slog.Logger, requestTimeout time.Duration, checkDatabase Check) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, _ *http.Request) {
		writeJSON(w, http.StatusOK, statusResponse{Status: "ok"})
	})
	mux.HandleFunc("GET /readyz", func(w http.ResponseWriter, r *http.Request) {
		if err := checkDatabase(r.Context()); err != nil {
			// Details may contain host names, so they are logged, not returned.
			logger.Warn("not ready", "check", "database", "error", err)
			writeJSON(w, http.StatusServiceUnavailable, statusResponse{
				Status: "not_ready", Checks: map[string]string{"database": "unavailable"},
			})
			return
		}
		writeJSON(w, http.StatusOK, statusResponse{
			Status: "ready", Checks: map[string]string{"database": "ok"},
		})
	})
	return logRequests(logger, limitDuration(requestTimeout, mux))
}

func writeJSON(w http.ResponseWriter, status int, body any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	// Encoding these types cannot fail; a write error means the client is gone.
	_ = json.NewEncoder(w).Encode(body)
}

func limitDuration(limit time.Duration, next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		ctx, cancel := context.WithTimeout(r.Context(), limit)
		defer cancel()
		next.ServeHTTP(w, r.WithContext(ctx))
	})
}

// logRequests logs at debug level because, so far, all requests are frequent
// health probes.
func logRequests(logger *slog.Logger, next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		started := time.Now()
		recorder := &statusRecorder{ResponseWriter: w, status: http.StatusOK}
		next.ServeHTTP(recorder, r)
		logger.Debug("request",
			"method", r.Method, "path", r.URL.Path,
			"status", recorder.status, "duration", time.Since(started).String())
	})
}

type statusRecorder struct {
	http.ResponseWriter
	status int
}

func (r *statusRecorder) WriteHeader(status int) {
	r.status = status
	r.ResponseWriter.WriteHeader(status)
}
