
#Etapa 1: Construcción y Compilación (Builder)
FROM golang:1.26-alpine AS builder

RUN apk add --no-cache git

WORKDIR /app

COPY . .

RUN go mod tidy

RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o orders .

# Etapa 2: Imagen Final de Producción (Ultra liviana)
FROM alpine:latest

RUN apk --no-cache add ca-certificates

WORKDIR /app

COPY --from=builder /app/orders .

EXPOSE 8080

CMD ["./orders"]