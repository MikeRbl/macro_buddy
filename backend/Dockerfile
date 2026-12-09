# Backend + web (Next.js con servidor propio y WebSocket en /ws).
# Sirve para Render (runtime docker), Railway, Koyeb o un VPS.
FROM node:22-bookworm-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --include=dev
COPY . .
# GIF/miniaturas de ejercicios (public/assets no está en git)
RUN npm run assets || echo "Aviso: no se pudieron descargar los assets de ejercicios"
RUN npm run build

FROM node:22-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production
ENV PORT=3000
# tsx (devDependency) arranca server.ts, por eso se copian node_modules completos.
COPY --from=build /app /app
EXPOSE 3000
CMD ["npx", "tsx", "server.ts"]
