"""Adds what botbotbot needs to an existing Hermes config.yaml, and nothing else.

Run by seed.sh (the hermes-init service) on every start, with Hermes's own Python:

    ensure_config.py <config.yaml>

It makes sure that:
  - the model is written out: `${MODEL_NAME}` and `${MODEL_BASE_URL}` in
    model.default and model.base_url (deploy/hermes/config.yaml) become the
    values from deploy/.env. Hermes reads a `${VAR}` of a bot other than the
    main one from that bot's own .env only, so a bot made by copying the main
    bot's config would otherwise have no model. Only these placeholders are
    replaced: a model chosen later, in the app or by hand, is kept;
  - Web Access is on, on every interface of the container, port 9120 (webapp.*);
  - every bot is served by this gateway (gateway.multiplex_profiles);
  - the main bot has both plugins switched on (plugins.enabled), unless the
    user switched one off on purpose (it is then in plugins.disabled).

A value the user set on purpose is kept when it does not stop the app working
(another webapp port is not one: the front expects 9120, so it is changed back
and said). The file is written only when something changed, with Hermes's own
YAML library (ruamel.yaml), which keeps comments and layout.
"""
import os
import sys

from ruamel.yaml import YAML

PLUGINS = ["hermes-mobile-app-connector", "botbotbot"]


def ensure(cfg):
    changes = []

    def put(section, key, value):
        sec = cfg.get(section)
        if not isinstance(sec, dict):
            sec = cfg[section] = {}
        if sec.get(key) != value:
            changes.append(f"{section}.{key}: {sec.get(key)!r} -> {value!r}")
            sec[key] = value
        return sec

    model = cfg.get("model")
    if isinstance(model, dict):
        for key, var in (("default", "MODEL_NAME"), ("base_url", "MODEL_BASE_URL")):
            value = os.environ.get(var, "")
            if model.get(key) == "${" + var + "}" and value:
                model[key] = value
                changes.append(f"model.{key}: {value!r} (from {var})")

    put("webapp", "enabled", True)
    put("webapp", "host", "0.0.0.0")
    put("webapp", "port", 9120)
    put("gateway", "multiplex_profiles", True)

    plugins = cfg.get("plugins")
    if not isinstance(plugins, dict):
        plugins = cfg["plugins"] = {}
    enabled = plugins.get("enabled")
    if not isinstance(enabled, list):
        enabled = plugins["enabled"] = []
    disabled = plugins.get("disabled") if isinstance(plugins.get("disabled"), list) else []
    for name in PLUGINS:
        if name not in enabled and name not in disabled:
            enabled.append(name)
            changes.append(f"plugins.enabled: + {name}")
    return changes


def main(path):
    y = YAML()
    y.preserve_quotes = True
    with open(path, encoding="utf-8") as f:
        cfg = y.load(f)
    if cfg is None:
        cfg = {}
    if not isinstance(cfg, dict):
        print(f"hermes-init: {path} is not a YAML mapping; left as it is", file=sys.stderr)
        return 0
    changes = ensure(cfg)
    if not changes:
        return 0
    with open(path, "w", encoding="utf-8") as f:
        y.dump(cfg, f)
    for c in changes:
        print(f"hermes-init: config.yaml {c}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
