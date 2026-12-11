FROM node:20-alpine
WORKDIR /app
COPY server.js index.html ./
ARG VERSION=v1
ENV VERSION=$VERSION
EXPOSE 8080
USER node
CMD ["node", "server.js"]
