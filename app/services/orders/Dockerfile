# syntax=docker/dockerfile:1.7
FROM node:20-alpine AS base
WORKDIR /app

COPY package.json ./
RUN npm install --omit=dev && npm cache clean --force

COPY src ./src
ENV NODE_ENV=production \
    PORT=8081 \
    SERVICE_NAME=orders-service

EXPOSE 8081
CMD ["npm", "start"]
