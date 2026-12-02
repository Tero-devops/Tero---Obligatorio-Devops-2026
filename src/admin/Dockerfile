FROM node:26-alpine3.24 AS build

# Actualiza npm global
RUN npm install -g npm@12.2.2 --ignore-scripts

WORKDIR /app

# Copia el archivo de dependencias
COPY package.json ./
RUN npm install --ignore-scripts

# Copia el código y compila
# Copia solo los archivos necesarios para Admin
COPY src/ ./src/
COPY tsconfig.json ./
COPY public/ ./public/
RUN npm run build
RUN npm prune --omit=dev

FROM alpine:3.24 AS runtime

WORKDIR /app

RUN apk add --no-cache --upgrade \
    libstdc++ \
    libatomic \
    ca-certificates \
    libcrypto3 \
    libssl3 \
    busybox \
    busybox-binsh \
    ssl_client \
    && addgroup -S appgroup \
    && adduser -S -G appgroup appuser

COPY --from=build /usr/local/bin/node /usr/local/bin/node

# Copia la aplicación y sus dependencias
COPY --from=build /app/dist ./dist
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./package.json
COPY --from=build /app/public ./public

USER appuser

ENV PORT=8080
EXPOSE 8080

CMD ["node", "dist/app.js"]