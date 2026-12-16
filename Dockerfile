FROM golang:1.27.4-alpine@sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280 AS builder
LABEL stage=gobuilder
ENV CGO_ENABLED=0
RUN apk add --no-cache git ca-certificates tzdata
WORKDIR /build
COPY go.mod go.sum ./
RUN go mod download && go mod verify
COPY . .
ARG VERSION=0.4.0
ARG GIT_SHA=unknown
RUN go build -trimpath \
    -ldflags="-s -w -X github.com/MERKAT0R/go-rflink/rflink.Version=${VERSION} -X github.com/MERKAT0R/go-rflink/rflink.GitSHA=${GIT_SHA}" \
    -o /app/go-rflink .

FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e
# ca-certificates: TLS to MQTT brokers
# tzdata: correct timestamps in logs / runtime
# wget: Docker HEALTHCHECK / compose healthcheck (busybox wget exists, full package is explicit)
RUN apk add --no-cache ca-certificates tzdata wget
ENV TZ=Etc/UTC
WORKDIR /app
COPY --from=builder /app/go-rflink /app/go-rflink
# serial device is expected to be passed at runtime (--device)
# optional: HEALTHCHECK when HTTP is enabled (override via compose if Listen differs)
ENTRYPOINT ["./go-rflink"]
