# The push relay image. No dependencies at run time: Node 24 runs the
# TypeScript sources directly (type stripping), so the image is Node plus src/.
#
# Runs as 10000:10000 with a read-only root filesystem; it writes only to
# /var/lib/relay (installs.json). npm, npx and corepack are removed.
ARG NODE_IMAGE=node:24-alpine@sha256:0b019592717d952c939500c73f855a8441f7b6d0b9ad4b4cdcaf086c7de477c4

FROM ${NODE_IMAGE}
WORKDIR /app
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
 && mkdir -p /var/lib/relay \
 && chown 10000:10000 /var/lib/relay \
 && chmod 0700 /var/lib/relay

COPY --chown=0:0 package.json ./
COPY --chown=0:0 src/ ./src/

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=8088 \
    DATA_DIR=/var/lib/relay
USER 10000:10000
VOLUME ["/var/lib/relay"]
EXPOSE 8088
HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=5 \
  CMD ["node", "-e", "fetch('http://127.0.0.1:'+(process.env.PORT||8088)+'/healthz').then(r=>process.exit(r.ok?0:1),()=>process.exit(1))"]
CMD ["node", "src/main.ts"]
