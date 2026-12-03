FROM golang:1.27.3-alpine3.24 AS builder

# Herramientas necesarias para compilar SQLite con CGO
RUN apk add --no-cache gcc musl-dev
WORKDIR /app

COPY go.mod go.sum ./

RUN go mod download

COPY main.go ./
COPY api/ ./api/
COPY config/ ./config/
COPY controller/ ./controller/
COPY httputil/ ./httputil/
COPY middleware/ ./middleware/
COPY model/ ./model/
COPY repository/ ./repository/

RUN CGO_ENABLED=1 go build -o catalog .

FROM alpine:3.24 AS runtime

RUN apk add --no-cache --upgrade \
    ca-certificates \
    libcrypto3 \
    libssl3 \
    busybox \
    busybox-binsh \
    ssl_client \
    && addgroup -S appgroup \
    && adduser -S -G appgroup appuser

WORKDIR /app

COPY --from=builder /app/catalog .

USER appuser

EXPOSE 8080

CMD ["./catalog"]
