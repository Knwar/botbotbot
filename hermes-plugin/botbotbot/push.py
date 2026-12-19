"""Sending a push through the hermes-mobile-app-connector's live ``push`` platform adapter.

The connector already pairs the phone, holds the relay address and install key, and seals every
notification with the phone's preview key. We hand it the text and the routing fields through its
public ``send(chat_id, content, metadata=...)``; it keeps the title and body out of clear text.
"""

import asyncio
import logging
import sys
import threading
from pathlib import Path

logger = logging.getLogger(__name__)

PUSH_PLATFORM = "push"
CONNECTOR = "hermes-mobile-app-connector"
# Any value works as the chat for push: the connector fans out to every paired phone.
PUSH_CHAT_ID = "device"

_logged = set()
_logged_lock = threading.Lock()


def log_once(key, level, message, *args):
    """Log *message* the first time *key* is seen in this process."""
    with _logged_lock:
        if key in _logged:
            return
        _logged.add(key)
    logger.log(level, message, *args)


def current_home():
    """The Hermes home the calling code runs for (a profile's own home under multi-bot mode)."""
    try:
        from hermes_constants import get_hermes_home
        return Path(get_hermes_home())
    except Exception:
        return None


def profile_of_home(home):
    """The profile name for a Hermes home: ``default`` for the root, else the profile's folder name."""
    if home is None:
        return "default"
    home = Path(home)
    return home.name if home.parent.name == "profiles" else "default"


def bot_name(home, profile):
    """What the user calls the bot: the profile's display name when it has one, else its name.

    Reads ``display_name`` from the profile's ``profile.yaml`` (Hermes's own file; best effort).
    """
    try:
        import yaml
        data = yaml.safe_load((Path(home) / "profile.yaml").read_text(encoding="utf-8")) or {}
        name = str(data.get("display_name") or "").strip() if isinstance(data, dict) else ""
        if name:
            return name[:60]
    except Exception:  # noqa: S110 -- no file or no name: the profile name is fine
        pass
    return profile


def _adapter_platform(adapter):
    value = getattr(getattr(adapter, "platform", None), "value", None)
    return str(value or getattr(adapter, "name", None) or "").strip().lower()


def live_push_adapter(profile):
    """The connector's running ``push`` adapter for *profile*, or ``None``.

    PRIVATE HERMES NAMES, kept to this one function: Hermes has no plugin API that hands out
    another platform's live adapter. It finds the in-process gateway the way
    ``gateway.pairing._iter_live_gateway_adapters`` does: ``gateway.run._gateway_runner_ref()``,
    then ``runner._profile_adapters[profile]`` for a served profile and ``runner.adapters`` for the
    default (primary) one (``runner._primary_profile_name`` when the primary is not ``default``).
    Never borrows another profile's adapter. ``gateway.run`` is only looked up, never imported:
    outside a gateway process (CLI, workers) there is nothing to find. Tested in
    ``tests/test_push.py``.
    """
    module = sys.modules.get("gateway.run")
    ref = getattr(module, "_gateway_runner_ref", None)
    if not callable(ref):
        return None
    try:
        runner = ref()
    except Exception:
        return None
    if runner is None:
        return None
    served = getattr(runner, "_profile_adapters", None) or {}
    if profile in served:
        mapping = served.get(profile) or {}
    elif profile in ("default", getattr(runner, "_primary_profile_name", None)):
        mapping = getattr(runner, "adapters", None) or {}
    else:
        mapping = {}
    for adapter in list(mapping.values()):
        if adapter is not None and _adapter_platform(adapter) == PUSH_PLATFORM:
            return adapter
    return None


def gateway_running():
    """Whether this process hosts a running Hermes gateway (see ``live_push_adapter``)."""
    module = sys.modules.get("gateway.run")
    ref = getattr(module, "_gateway_runner_ref", None)
    try:
        return callable(ref) and ref() is not None
    except Exception:
        return False


def find_adapter(ctx, profile):
    """The push adapter to send with, or ``None`` with one log line saying why (once per profile)."""
    adapter = live_push_adapter(profile)
    if adapter is not None:
        return adapter
    has_plugin = getattr(ctx, "has_plugin", None)
    try:
        installed = bool(has_plugin(CONNECTOR)) if callable(has_plugin) else True
    except Exception:
        installed = True
    if not installed:
        log_once(("no-connector", profile), logging.INFO,
                 "botbotbot: %s is not installed or not enabled for bot %s; its pushes are off",
                 CONNECTOR, profile)
    else:
        log_once(("no-adapter", profile), logging.INFO,
                 "botbotbot: no running push platform for bot %s (the phone is not paired yet, or "
                 "the gateway was not restarted since pairing); its pushes are off", profile)
    return None


def push_settings(adapter):
    """The push platform's own settings (``platforms.push`` in config.yaml), as the connector reads them."""
    extra = getattr(getattr(adapter, "config", None), "extra", None)
    return extra if isinstance(extra, dict) else {}


def context_thread(target, name):
    """An unstarted daemon thread running *target* under the caller's context (profile home and
    secret scope), as Hermes asks of plugin background work (``agent.memory_provider.spawn_context_thread``)."""
    try:
        from agent.memory_provider import spawn_context_thread
    except Exception:
        import contextvars
        context = contextvars.copy_context()
        return threading.Thread(target=context.run, args=(target,), name=name, daemon=True)
    return spawn_context_thread(target, name=name)


def send_in_background(adapter, content, metadata, *, what):
    """Send one push on a worker thread, under the caller's context, so the connector reads the
    calling profile's pairing. Never raises; a failed send is logged. Returns the thread."""

    def run():
        try:
            result = asyncio.run(adapter.send(PUSH_CHAT_ID, content, metadata=metadata))
        except Exception as exc:
            logger.warning("botbotbot: could not send the %s push: %s", what, exc)
            return
        if getattr(result, "success", False):
            logger.info("botbotbot: sent the %s push", what)
        else:
            logger.warning("botbotbot: the %s push was not delivered: %s", what, getattr(result, "error", ""))

    thread = context_thread(run, f"botbotbot-{what}-push")
    thread.start()
    return thread
