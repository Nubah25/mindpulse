FROM node:20-alpine
WORKDIR /repo
COPY package.json package-lock.json ./
COPY apps/api/package.json apps/api/
RUN npm ci -w apps/api --include-workspace-root=false
COPY packages/api-contract packages/api-contract
COPY apps/api apps/api
WORKDIR /repo/apps/api
RUN npx prisma generate && npx tsc -p tsconfig.json
EXPOSE 4000
CMD ["sh", "-c", "npx prisma migrate deploy && node dist/src/server.js"]
