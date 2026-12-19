# Hermes for the botbotbot home stack: the pinned Hermes image, plus the two
# plugins every bot needs, ready to copy into a bot's plugins/ folder.
#
#   - hermes-mobile-app-connector 2.0.3, Hermes's official push plugin, from
#     the commit Hermes 1.0.3's catalog pins (49283ed8…). compose.yaml passes
#     it as the build context `connector` (a Git URL with that commit).
#   - botbotbot (hermes-plugin/botbotbot): the two pushes the connector does
#     not send (a failed reply, a pairing request). Build context `botbotbot`.
#
# Hermes installs the connector by itself at boot, but only with internet
# access and from its catalog; here it is in the image, so a stack that starts
# offline has it too. seed.sh (the hermes-init service, mounted from this
# folder) copies both into the main bot on every start. The app copies them
# into every bot it makes.
ARG HERMES_IMAGE=nousresearch/hermes-agent:v1.0.3@sha256:a573bcc2879965f535d2f4be4dae7165df041f162872afde5ad5d87064682761
FROM ${HERMES_IMAGE}

COPY --from=connector . /opt/botbotbot/plugins/hermes-mobile-app-connector/
COPY --from=botbotbot . /opt/botbotbot/plugin-src/botbotbot/

# Only what Hermes loads: no tests, no live scripts. The connector must be the
# tested 2.0.3; a build from another commit fails here.
RUN set -eu; \
    p=/opt/botbotbot/plugins; \
    rm -rf "$p/hermes-mobile-app-connector/tests" "$p/hermes-mobile-app-connector/pytest.ini"; \
    grep -qx 'version: "2.0.3"' "$p/hermes-mobile-app-connector/plugin.yaml"; \
    mkdir -p "$p/botbotbot"; \
    cp /opt/botbotbot/plugin-src/botbotbot/plugin.yaml /opt/botbotbot/plugin-src/botbotbot/*.py "$p/botbotbot/"; \
    rm -rf /opt/botbotbot/plugin-src; \
    for d in "$p"/*/; do echo "installed by the botbotbot stack (deploy/hermes/seed.sh)" > "$d/BOTBOTBOT_MANAGED"; done; \
    chmod -R a+rX,go-w /opt/botbotbot
