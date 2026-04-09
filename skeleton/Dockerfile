# Last verified: 2026-03-24. Bump node version here AND in pinned versions comment in playground-cli.sh when upgrading.
# nginx: nginxinc/nginx-unprivileged:1.27.4-alpine
FROM node:20.19.0-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM nginxinc/nginx-unprivileged:1.27.4-alpine AS serve
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
