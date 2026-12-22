FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod ./
COPY pkg ./pkg
COPY backend ./backend
RUN CGO_ENABLED=0 GOOS=linux go build -o /fitx-api ./backend

FROM alpine:3.20
RUN apk --no-cache add ca-certificates
WORKDIR /app
COPY --from=builder /fitx-api /app/fitx-api
COPY web /app/web
ENV WEB_DIR=/app/web
EXPOSE 8080
CMD ["/app/fitx-api"]
