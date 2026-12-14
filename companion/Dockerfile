# The companion image (spec §1, ADR-6).
#
# Node 24 runs the TypeScript sources directly (type stripping), so there is
# no compile step: one stage installs production dependencies (building
# better-sqlite3's native module if no prebuilt binary fits), the final stage
# copies them next to the sources.
#
# Hardening, checked by the `companion-image` CI job:
# - runs as UID:GID 10000:10000 (ADR-6), never root;
# - works with a read-only root filesystem (`docker run --read-only`,
#   Compose `read_only: true`): it writes only to /var/lib/companion (the
#   data volume) and /tmp (a tmpfs);
# - application files are owned by root and not writable by the service user;
# - npm, npx and corepack are removed from the final image.
#
# Pinned like every image (spec §9); deploy/scripts/pin-images.mjs checks it.
ARG NODE_IMAGE=node:24-alpine@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4

FROM ${NODE_IMAGE} AS deps
WORKDIR /app
# Toolchain only for the fallback build of better-sqlite3; not in the final image.
RUN apk add --no-cache python3 make g++
RUN npm install --global --no-fund --no-audit pnpm@10.34.10
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --prod --frozen-lockfile \
 && node -e "new (require('better-sqlite3'))(':memory:').prepare('select 1').get()"

FROM ${NODE_IMAGE}
WORKDIR /app
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
 # The data directory is a named volume; creating it here makes Docker copy
 # this ownership into a fresh volume, so UID 10000 can write to it.
 && mkdir -p /var/lib/companion \
 && chown 10000:10000 /var/lib/companion \
 && chmod 0700 /var/lib/companion \
 # The CLI (spec §4): `docker compose exec companion companion <cmd>`.
 && printf '#!/bin/sh\nexec node /app/src/cli.ts "$@"\n' > /usr/local/bin/companion \
 && chmod 0755 /usr/local/bin/companion

COPY --from=deps --chown=0:0 /app/node_modules ./node_modules
COPY --chown=0:0 package.json ./
COPY --chown=0:0 openapi/ ./openapi/
COPY --chown=0:0 src/ ./src/

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=8080 \
    DATA_DIR=/var/lib/companion
USER 10000:10000
VOLUME ["/var/lib/companion"]
EXPOSE 8080
HEALTHCHECK --interval=5s --timeout=3s --start-period=10s --retries=5 \
  CMD ["node", "-e", "fetch('http://127.0.0.1:8080/healthz').then(r=>process.exit(r.ok?0:1),()=>process.exit(1))"]
CMD ["node", "src/main.ts"]
