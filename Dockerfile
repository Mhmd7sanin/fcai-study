# syntax=docker/dockerfile:1

# --- Dependencies (web app) ---
FROM node:22-bookworm-slim AS deps
WORKDIR /app/web
COPY web/package.json web/package-lock.json web/.npmrc ./
RUN npm ci

# --- Build static export (sync content + next build) ---
FROM node:22-bookworm-slim AS builder
WORKDIR /app

# Canonical content consumed by web/scripts/sync-content.mjs:
# processed datasets + the professor's raw subject files.
COPY data ./data
COPY subjects ./subjects

COPY --from=deps /app/web/node_modules ./web/node_modules
COPY web ./web

WORKDIR /app/web
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
# npm run build triggers prebuild: copy-pdf-worker + sync-content, then next build.
RUN npm run build

# --- Serve the static export on port 3000 ---
FROM nginx:1.27-alpine AS runner
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/web/out /usr/share/nginx/html

EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://127.0.0.1:3000/ >/dev/null || exit 1
