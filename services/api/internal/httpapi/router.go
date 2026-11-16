package httpapi

import (
	"encoding/json"
	"log/slog"
	"net/http"
	"time"
)

// NewHandler wires HTTP routes and request logging.
func NewHandler(logger *slog.Logger) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json; charset=utf-8")
		if err := json.NewEncoder(w).Encode(struct {
			Status string `json:"status"`
		}{Status: "ok"}); err != nil {
			logger.ErrorContext(r.Context(), "write health response", "error", err)
		}
	})

	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		defer func() {
			logger.InfoContext(r.Context(), "http request",
				"method", r.Method, "path", r.URL.Path, "duration", time.Since(start))
		}()
		mux.ServeHTTP(w, r)
	})
}
