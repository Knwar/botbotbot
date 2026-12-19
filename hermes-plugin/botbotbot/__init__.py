"""botbotbot: the two phone pushes Hermes and its mobile connector don't send.

1. A reply that failed, see ``failed_reply.py`` (hooks ``on_session_end``, ``api_request_error``,
   ``pre_api_request``).
2. A new pairing request from a stranger on a chat app, see ``pairing_requests.py``.

Both go out through the hermes-mobile-app-connector's ``push`` platform (``push.py``). Switch
either off per bot in config.yaml: ``plugins.entries.botbotbot.settings.failed_replies: false``
or ``...settings.pairing_requests: false``.
"""

import logging

from . import failed_reply, pairing_requests, push

logger = logging.getLogger(__name__)


def _setting(ctx, key):
    """A per-call reader for a boolean setting (default on), so a config change needs no restart."""

    def enabled():
        try:
            value = ctx.get_config(key, True)
        except Exception:
            return True
        if isinstance(value, str):
            return value.strip().lower() not in {"false", "no", "off", "0"}
        return value is not False and value != 0

    return enabled


def register(ctx):
    """Plugin entry point: Hermes calls it once per bot (profile) the plugin is enabled for."""
    failures = failed_reply.FailedReplies(ctx, _setting(ctx, "failed_replies"))
    for name, callback in failures.hooks():
        ctx.register_hook(name, callback)
    ctx.on_unload(failures.stop)
    home = push.current_home()
    if home is None:
        logger.info("botbotbot: Hermes home unknown; not watching pairing requests")
        return
    watcher = pairing_requests.PairingWatcher(ctx, home, _setting(ctx, "pairing_requests")).start()
    ctx.on_unload(watcher.stop)


__all__ = ["register"]
