package handler

import (
	"net/http"
	"sync"

	"fitxgym-api/pkg/fitxapi"
)

var (
	once       sync.Once
	apiHandler http.Handler
)

// Handler is the Vercel Go Serverless Function entrypoint for /api/* and /health.
func Handler(w http.ResponseWriter, r *http.Request) {
	once.Do(func() {
		apiHandler, _ = fitxapi.NewHandlerFromEnv()
	})
	apiHandler.ServeHTTP(w, r)
}
