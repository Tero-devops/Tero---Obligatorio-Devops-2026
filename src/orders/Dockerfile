FROM golang:1.26-alpine AS builder

RUN apk add --no-cache git

WORKDIR /app

COPY go.mod go.sum ./
COPY main.go ./

RUN go mod tidy

RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o orders .

FROM alpine:3.24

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

COPY --from=builder /app/orders .

USER appuser

EXPOSE 8080

CMD ["./orders"]