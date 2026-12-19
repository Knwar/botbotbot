"""Push "<bot> couldn't finish a reply" when a turn fails.

The connector pushes a finished reply from ``on_session_end`` but returns early when the turn
failed. This plugin covers that case, with the connector's own rules for which turns notify
(hermes-mobile-app-connector 2.0.3, ``push/adapter.py`` ``_on_session_end``): turns the user
started from the app, the desktop, the CLI or the API server; not delegated subagent turns, not
scheduled tasks (Hermes's scheduler sends its own failure notice), not Kanban or one-shot runs,
not chat apps that notify on their own (Telegram, WhatsApp...) unless
``HERMES_MOBILE_PUSH_HOOK_PLATFORMS`` names them, and nothing while the user is active at a
computer when the push platform's ``quiet_while_active`` is on. A turn the user stopped is not a
failure.

Hermes 1.0.3 ends a failed turn in one of two ways:

- through its turn finalizer, which fires ``on_session_end`` with ``failed=True`` (a tool result
  left pending, the loop's error cap, storage that could not be written...): pushed at once;
- straight from its provider-error handling (a request the provider refused, retries used up),
  which fires ``api_request_error`` for each failed attempt but no ``on_session_end``. Such a
  turn leaves a ``failed_turn`` row, with the error, at the end of its transcript. So each
  ``api_request_error`` arms a check: a later request for the session (a retry, a fallback
  provider) or an ``on_session_end`` disarms it; otherwise, after a short wait, the transcript's
  newest row says whether the turn failed. A stopped turn's row carries no error and is skipped.
"""

import logging
import math
import os
import threading
import time

from . import push

logger = logging.getLogger(__name__)

# The connector's lists (push/adapter.py), kept in step with the pinned version.
OWN_SURFACES = frozenset({"", "ios", "android", "gui", "web", "desktop", "cli", "tui", "local"})
NATIVELY_NOTIFYING = frozenset({
    "telegram", "discord", "slack", "whatsapp", "signal", "matrix",
    "mattermost", "teams", "sms", "email", "dingtalk", "feishu", "wecom",
    "weixin", "bluebubbles", "qqbot", "line", "ntfy",
})
UNATTENDED_SOURCES = frozenset({"kanban", "oneshot"})
UNATTENDED_SESSION_PREFIXES = ("kanban_",)
COMPUTER_CLIENT_KINDS = frozenset({"desktop", "webapp"})
DEFAULT_ACTIVE_SECONDS = 300
FAILED_TURN_DISPLAY_KIND = "failed_turn"  # session_rules/turns.py

# How long after a provider error the transcript is first read, how often after that while the
# turn still looks open (a retry waiting out its backoff), and when to stop looking.
CHECK_AFTER_SECONDS = 8.0
GIVE_UP_AFTER_SECONDS = 600.0

_UNKNOWN = object()


def _fact(ctx, name, *args, **kwargs):
    """``ctx.<name>()`` for the running turn, or ``_UNKNOWN`` when this Hermes lacks it or it fails."""
    accessor = getattr(ctx, name, None)
    if not callable(accessor):
        return _UNKNOWN
    try:
        return accessor(*args, **kwargs)
    except Exception:
        logger.debug("botbotbot: could not read %s() for the turn", name, exc_info=True)
        return _UNKNOWN


def _gate(name):
    try:
        from gateway.platforms._shared import platform_gate_env
    except ImportError:
        return (os.getenv(name) or "").strip()
    return platform_gate_env(name)


def platform_notifies(platform):
    """Whether a turn on *platform* notifies, as the connector decides it for replies."""
    if platform in OWN_SURFACES or platform == "subagent":
        return True
    allowed = _gate("HERMES_MOBILE_PUSH_HOOK_PLATFORMS")
    if allowed:
        return platform in {p.strip().lower() for p in allowed.split(",") if p.strip()}
    return platform not in NATIVELY_NOTIFYING


def _delegated(ctx, platform):
    if platform == "subagent":
        return True
    return _fact(ctx, "in_delegated_child") is True


def _cron(ctx, platform, session_id):
    if platform == "cron" or session_id.startswith("cron_"):
        return True
    run = _fact(ctx, "current_cron_execution")
    return run is not _UNKNOWN and run is not None


def _unattended(ctx, platform, session_id):
    source = _fact(ctx, "session_source")
    source = str(source or "").strip().lower() if source is not _UNKNOWN else ""
    return (session_id.startswith(UNATTENDED_SESSION_PREFIXES) or platform in UNATTENDED_SOURCES
            or bool(os.getenv("HERMES_KANBAN_TASK")) or source in UNATTENDED_SOURCES)


def _truthy(value):
    if isinstance(value, str):
        return value.strip().lower() in {"true", "yes", "on", "1"}
    return value is True or (type(value) is int and value == 1)


def _active_seconds(settings):
    value = settings.get("active_seconds")
    try:
        seconds = float(value) if value is not None and not isinstance(value, bool) else None
    except (TypeError, ValueError, OverflowError):
        seconds = None
    return seconds if seconds is not None and math.isfinite(seconds) and seconds > 0 else DEFAULT_ACTIVE_SECONDS


def _active_at_computer(viewer, active_seconds):
    if not isinstance(viewer, dict) or viewer.get("kind") not in COMPUTER_CLIENT_KINDS:
        return False
    idle, can_alert = viewer.get("idle_seconds"), viewer.get("can_alert")
    if isinstance(idle, bool) or not isinstance(idle, (int, float)):
        return False
    return 0 <= idle < active_seconds and (can_alert is True or can_alert is None)


def quiet_now(ctx, settings):
    """The connector's "quiet while active": the turn came from a computer and the user is active
    at one, and the push platform's ``quiet_while_active`` is on."""
    if not _truthy(settings.get("quiet_while_active")):
        return False
    client = _fact(ctx, "turn_client")
    if not isinstance(client, dict) or client.get("kind") not in COMPUTER_CLIENT_KINDS:
        return False
    present = _fact(ctx, "active_clients")
    if not isinstance(present, (list, tuple)):
        present = _fact(ctx, "session_viewers")
    if not isinstance(present, (list, tuple)):
        return False
    seconds = _active_seconds(settings)
    return any(_active_at_computer(viewer, seconds) for viewer in present)


def _source(ctx, platform):
    """The session's creation label (``gui`` for app and desktop chats), as the connector reports it."""
    label, surface = _fact(ctx, "session_source"), _fact(ctx, "session_surface")
    label = str(label or "").strip().lower() if label is not _UNKNOWN else ""
    surface = str(surface or "").strip().lower() if surface is not _UNKNOWN else ""
    if label and platform in {"", "local", label, surface}:
        return label
    return platform


def turn_skip_reason(ctx, fields):
    """Why a failure in this turn would not be pushed (whatever its outcome), or ``""``."""
    session_id = str(fields.get("session_id") or "")
    platform = str(fields.get("platform") or "").strip().lower()
    if not session_id:
        return "no session"
    if _delegated(ctx, platform):
        return "delegated subagent turn"
    if _cron(ctx, platform, session_id):
        return "scheduled task (the scheduler sends its own failure notice)"
    if _unattended(ctx, platform, session_id):
        return "unattended run"
    if not platform_notifies(platform):
        return f"{platform} notifies on its own"
    return ""


def skip_reason(ctx, fields):
    """Why this turn's end (``on_session_end``) gets no failure push, or ``""`` when it gets one."""
    if fields.get("interrupted"):
        return "stopped by the user"
    if not fields.get("failed"):
        return "not failed"
    return turn_skip_reason(ctx, fields)


def last_row_state(home, session_id):
    """``failed`` when the session's newest conversation row (not ``session_meta`` or ``system``)
    is Hermes's failed-turn row with an error, ``open`` while the turn may still be running (the
    newest row is the user's, a tool result or a tool call), else ``done``. Read-only, through
    Hermes's documented storage interface (``persistence_assembly``)."""
    from persistence.conversation.messages import TranscriptRead
    from persistence_assembly import open_persistence_reader

    with open_persistence_reader(home) as store:
        rows = store.messages.read_transcript(session_id, TranscriptRead(limit=8, latest=True))
    rows = [row for row in rows if getattr(row, "role", "") not in ("session_meta", "system")]
    if not rows:
        return "open"
    row = rows[-1]
    role, kind = getattr(row, "role", ""), getattr(row, "display_kind", None)
    meta = getattr(row, "display_metadata", None)
    if role == "assistant" and kind == FAILED_TURN_DISPLAY_KIND:
        error = meta.get("error") if isinstance(meta, dict) else None
        return "failed" if isinstance(error, str) and error.strip() else "done"
    if role in ("user", "tool") or (role == "assistant" and getattr(row, "tool_calls", None)):
        return "open"
    return "done"


class FailedReplies:
    """The failed-reply push for one bot (profile): its hooks and the checks they arm."""

    def __init__(self, ctx, enabled, *, read_state=last_row_state, check_after=CHECK_AFTER_SECONDS,
                 give_up_after=GIVE_UP_AFTER_SECONDS, clock=time.monotonic):
        self._ctx, self._enabled, self._read_state = ctx, enabled, read_state
        self._check_after, self._give_up_after, self._clock = check_after, give_up_after, clock
        self._lock = threading.Lock()
        self._armed = {}  # session id -> generation of the check that may push for it
        self._generation = 0
        self._pushed = {}  # (session id, turn id) -> None, oldest first; bounded
        self._stop = threading.Event()

    def hooks(self):
        """``(hook name, callback)`` pairs to register."""
        return [("on_session_end", self._guarded(self.on_session_end)),
                ("api_request_error", self._guarded(self.on_api_request_error)),
                ("pre_api_request", self._guarded(self.on_api_request))]

    def stop(self):
        self._stop.set()
        with self._lock:
            self._armed.clear()

    @staticmethod
    def _guarded(callback):
        def hook(**fields):
            try:
                callback(**fields)
            except Exception:
                logger.warning("botbotbot: failed-reply push skipped after an error", exc_info=True)
        hook.__name__ = callback.__name__
        return hook

    def _disarm(self, session_id):
        with self._lock:
            self._armed.pop(session_id, None)

    def on_api_request(self, **fields):
        """A new request for the session (a retry, a fallback, the next step): it is still running."""
        self._disarm(str(fields.get("session_id") or ""))

    def on_session_end(self, **fields):
        session_id = str(fields.get("session_id") or "")
        self._disarm(session_id)
        if skip_reason(self._ctx, fields):
            return
        prepared = self._prepare(fields)
        if prepared is not None:
            self._send(prepared)

    def on_api_request_error(self, **fields):
        session_id = str(fields.get("session_id") or "")
        if turn_skip_reason(self._ctx, fields):
            return
        prepared = self._prepare(fields)
        if prepared is None:
            return
        with self._lock:
            self._generation += 1
            generation = self._armed[session_id] = self._generation
        push.context_thread(lambda: self._watch(session_id, generation, prepared),
                            f"botbotbot-failed-reply-{session_id[:24]}").start()

    def _prepare(self, fields):
        """What a push for this turn needs, read now, in the turn's own context; ``None`` for no push."""
        if not self._enabled():
            return None
        home = push.current_home()
        profile = push.profile_of_home(home)
        adapter = push.find_adapter(self._ctx, profile)
        if adapter is None or quiet_now(self._ctx, push.push_settings(adapter)):
            return None
        platform = str(fields.get("platform") or "").strip().lower()
        return {"adapter": adapter, "home": home, "profile": profile, "platform": platform,
                "source": _source(self._ctx, platform), "session_id": str(fields["session_id"]),
                "turn_id": str(fields.get("turn_id") or "")}

    def _armed_still(self, session_id, generation):
        with self._lock:
            return not self._stop.is_set() and self._armed.get(session_id) == generation

    def _watch(self, session_id, generation, prepared):
        deadline = self._clock() + self._give_up_after
        while not self._stop.wait(self._check_after):
            if not self._armed_still(session_id, generation):
                return
            try:
                state = self._read_state(prepared["home"], session_id)
            except Exception:
                logger.debug("botbotbot: could not read session %s", session_id, exc_info=True)
                state = "open"
            if state == "failed":
                if self._armed_still(session_id, generation):
                    self._disarm(session_id)
                    self._send(prepared)
                return
            if state != "open" or self._clock() >= deadline:
                self._disarm(session_id)
                return

    def _send(self, prepared):
        key = (prepared["session_id"], prepared["turn_id"])
        with self._lock:
            if key in self._pushed:
                return
            self._pushed[key] = None
            while len(self._pushed) > 256:
                self._pushed.pop(next(iter(self._pushed)))
        bot = push.bot_name(prepared["home"], prepared["profile"]) if prepared["home"] is not None else prepared["profile"]
        metadata = {
            "kind": "failure",
            "title": "Reply failed",
            "subtitle": bot,
            "thread_id": prepared["session_id"],
            "profile": prepared["profile"],
            "session_id": prepared["session_id"],
            "platform": prepared["platform"],
            "source": prepared["source"],
        }
        push.send_in_background(prepared["adapter"], f"{bot} couldn't finish a reply.", metadata, what="failed-reply")
