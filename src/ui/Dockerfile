FROM node:26-alpine

RUN npm install -g npm@12.2.2

WORKDIR /app

COPY package.json ./
RUN npm install

COPY . .
RUN npm run build

ENV PORT=8080
EXPOSE 8080

USER node

CMD ["node", "dist/app.js"]