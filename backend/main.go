package main

import (
	"log"
	"net/http"

	"fitxgym-api/pkg/fitxapi"
)

func main() {
	port := fitxapi.EnvOr("PORT", "8080")
	handler, cacheName := fitxapi.NewHandlerFromEnv()

	log.Printf("FITX GYM Go API listening on :%s (cache=%s)", port, cacheName)
	if err := http.ListenAndServe(":"+port, handler); err != nil {
		log.Fatal(err)
	}
}
