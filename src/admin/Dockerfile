FROM node:26-alpine

# Actualiza npm global
RUN npm install -g npm@12.2.2

WORKDIR /app

# Copia el archivo de dependencias
COPY package.json ./
RUN npm install

# Copia el código y compila
COPY . .
RUN npm run build

ENV PORT=8080
EXPOSE 8080

USER node

CMD ["node", "dist/app.js"]