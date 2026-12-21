# Web portal: Vite build served by nginx, which also proxies the API and the realtime socket.
# Build context is the repo root (npm workspaces + the shared OpenAPI contract):
#   docker build -f apps/web/Dockerfile .
FROM node:22-alpine AS build
WORKDIR /repo
COPY package.json package-lock.json ./
COPY apps/web/package.json apps/web/
RUN npm ci -w apps/web --include-workspace-root=false
COPY packages/api-contract packages/api-contract
COPY apps/web apps/web
# Brand colours: tailwind.config.js reads assets/brand/brand.json.
COPY assets/brand assets/brand
# The games' Flutter web build (apps/web/public/games) is included if it was built beforehand
# with `npm run build:games -w apps/web`; without it the rest of the portal works as normal.
RUN npm run build -w apps/web

FROM nginx:1.27-alpine
COPY apps/web/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /repo/apps/web/dist /usr/share/nginx/html
EXPOSE 80
