FROM node:20-bookworm-slim

WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev

COPY src/ ./src/
ENV NODE_ENV=production PORT=8000
EXPOSE 8000

USER 1000
CMD ["node", "src/app.js"]
