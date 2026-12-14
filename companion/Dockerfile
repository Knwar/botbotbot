# Phase-0 placeholder image for the companion: Node 24 runs the TypeScript
# sources directly (type stripping), so there is no build step and no
# node_modules yet. The real service (Fastify, phase 1) adds a build stage.
# Pinned like every image (spec §9); deploy/scripts/pin-images.mjs checks it.
ARG NODE_IMAGE=node:24-alpine@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4
FROM ${NODE_IMAGE}

WORKDIR /app
COPY --chown=0:0 src/ ./src/
COPY --chown=0:0 package.json ./

# The data directory is a named volume; creating it here makes Docker copy
# this ownership into a fresh volume, so UID 10000 can write to it.
RUN mkdir -p /var/lib/companion && chown 10000:10000 /var/lib/companion

ENV NODE_ENV=production PORT=8080
USER 10000:10000
EXPOSE 8080
HEALTHCHECK --interval=5s --timeout=3s --start-period=10s --retries=5 \
  CMD ["node", "-e", "fetch('http://127.0.0.1:8080/healthz').then(r=>process.exit(r.ok?0:1),()=>process.exit(1))"]
CMD ["node", "src/main.ts"]
