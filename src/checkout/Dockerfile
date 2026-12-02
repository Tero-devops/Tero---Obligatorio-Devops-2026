FROM node:26-alpine AS build

# un stage para compilar el código y un stage con los pasos para ejecutar la app
# la imagen se creará a partir del último stage.
WORKDIR /app

# Copia los archivos necesarios para instalar dependencias
COPY package.json yarn.lock .yarnrc.yml ./
COPY .yarn/releases/ ./.yarn/releases/

RUN node .yarn/releases/yarn-4.11.0.cjs install

# Copia el código fuente y compila
COPY . .
RUN node .yarn/releases/yarn-4.11.0.cjs build

# Prepara node_modules sin las dependencias de desarrollo
RUN node .yarn/releases/yarn-4.11.0.cjs workspaces focus --production

FROM alpine:3.24 AS runtime

# bibliotecas de C++.
# Node buscaba libstdc++.so.6 y libatomic.so.1
RUN apk add --no-cache --upgrade \
    libstdc++ \
    libatomic \
    libcrypto3 \
    libssl3 \
    busybox \
    busybox-binsh \
    ssl_client

# Crea un grupo y un usuario de sistema para checkout
RUN addgroup -S appgroup \
    && adduser -S -G appgroup appuser

WORKDIR /app

# Copia solo los archivos seleccionados para ejecutar checkout
COPY --from=build /usr/local/bin/node /usr/local/bin/node
#aplicación compilada
COPY --from=build /app/dist ./dist
#dependencias de ejecución
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./package.json

EXPOSE 8080
USER appuser
CMD ["node", "dist/main.js"]