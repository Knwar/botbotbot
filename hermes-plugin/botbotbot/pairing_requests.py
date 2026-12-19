"""Push "<name> wants to talk to <bot> on <platform>" for a new pairing request.

When a stranger messages a bot on Telegram, WhatsApp or another chat app, Hermes DMs them a pairing
code and writes the request to the bot's ``{platform}-pending.json``. No hook fires for it, so a
light background poll watches those files and pushes once per new request.

The files hold only a salted hash of the code (``gateway/pairing.py``); the push carries the
request id (which the app approves with ``/api/pairing``), sealed by the connector, never a code.
"""

import json
import logging
import re
import threading
import time
from pathlib import Path

from . import push

logger = logging.getLogger(__name__)

DEFAULT_POLL_SECONDS = 15
MIN_POLL_SECONDS, MAX_POLL_SECONDS = 5, 300
CODE_TTL_SECONDS = 3600  # gateway/pairing.py: a request expires after an hour
_REQUEST_ID = re.compile(r"^[0-9a-f]{16}$")
_PENDING_SUFFIX = "-pending.json"
_PLATFORM_NAMES = {
    "whatsapp": "WhatsApp", "imessage": "iMessage", "bluebubbles": "iMessage", "sms": "SMS",
    "qqbot": "QQ", "wecom": "WeCom", "dingtalk": "DingTalk", "weixin": "WeChat",
}


def platform_label(platform):
    key = str(platform or "").strip().lower()
    return _PLATFORM_NAMES.get(key) or key.replace("_", " ").title() or "a chat app"


def pairing_dir(home):
    """Where Hermes keeps this bot's pairing files (new layout, or a populated legacy ``pairing/``)."""
    try:
        from hermes_constants import get_hermes_dir
        return Path(get_hermes_dir("platforms/pairing", "pairing", home=Path(home)))
    except Exception:
        return Path(home) / "platforms" / "pairing"


def read_pending(directory, now=None):
    """The live pending requests in *directory*: ``[{platform, request_id, user_name, created_at}]``.

    Reads Hermes's ``{platform}-pending.json`` files (``gateway/pairing.py`` ``PairingStore``; its
    file format, not a published API, read without taking Hermes's lock and never written). Only
    hashed entries count: their key is a random 16-hex request id. A pre-hash entry, whose key may
    be the code itself, is skipped, so a code can never reach a push. Expired entries are skipped.
    """
    now = time.time() if now is None else now
    found = []
    try:
        files = sorted(Path(directory).glob("*" + _PENDING_SUFFIX))
    except OSError:
        return found
    for path in files:
        platform = path.name[: -len(_PENDING_SUFFIX)]
        if not platform or platform.startswith("_"):
            continue
        try:
            data = json.loads(path.read_text(encoding="utf-8-sig"))
        except (OSError, ValueError):
            continue
        if not isinstance(data, dict):
            continue
        for entry_id, info in data.items():
            if not isinstance(info, dict) or not isinstance(entry_id, str) or not _REQUEST_ID.match(entry_id):
                continue
            if not isinstance(info.get("hash"), str) or not isinstance(info.get("salt"), str):
                continue
            created = info.get("created_at")
            if isinstance(created, bool) or not isinstance(created, (int, float)) or now - created > CODE_TTL_SECONDS:
                continue
            found.append({"platform": platform, "request_id": entry_id,
                          "user_name": str(info.get("user_name") or "").strip()[:80], "created_at": float(created)})
    return found


def _poll_seconds(ctx):
    try:
        value = int(ctx.get_config("pairing_poll_seconds", DEFAULT_POLL_SECONDS))
    except Exception:
        value = DEFAULT_POLL_SECONDS
    return min(MAX_POLL_SECONDS, max(MIN_POLL_SECONDS, value))


class PairingWatcher:
    """Watches one bot's pending pairing requests; one per registered profile.

    Requests already waiting when the watcher starts count as seen (no push again after a restart);
    ones that arrive later are pushed once each.
    """

    def __init__(self, ctx, home, enabled, *, clock=time.time):
        self._ctx, self._home, self._enabled, self._clock = ctx, Path(home), enabled, clock
        self._profile = push.profile_of_home(self._home)
        self._started_at = clock()
        self._seen = set()
        self._seeded = False
        self._stop = threading.Event()
        self._thread = None

    @property
    def running(self):
        return self._thread is not None and self._thread.is_alive()

    def start(self):
        self._thread = push.context_thread(self._run, f"botbotbot-pairing-{self._profile}")
        self._thread.start()
        return self

    def stop(self, timeout=2.0):
        self._stop.set()
        if self._thread is not None:
            self._thread.join(timeout)

    def _run(self):
        while not self._stop.is_set():
            try:
                self.poll()
            except Exception:
                logger.warning("botbotbot: pairing watch for bot %s failed this round", self._profile, exc_info=True)
            self._stop.wait(_poll_seconds(self._ctx))

    def poll(self):
        """One look at the pending files; returns the requests pushed."""
        if not push.gateway_running():
            return []
        requests = read_pending(pairing_dir(self._home), now=self._clock())
        keys = {(r["platform"], r["request_id"]) for r in requests}
        new = [r for r in requests if (r["platform"], r["request_id"]) not in self._seen]
        if not self._seeded:
            self._seeded = True
            new = [r for r in new if r["created_at"] >= self._started_at]
        self._seen = keys  # forget requests that were approved, denied or expired
        if not new or not self._enabled():
            return []
        adapter = push.find_adapter(self._ctx, self._profile)
        if adapter is None:
            return []
        bot = push.bot_name(self._home, self._profile)
        for request in new:
            push.send_in_background(adapter, message(request, bot), metadata(request, self._profile, bot),
                                    what="pairing-request")
        return new


def message(request, bot):
    name = request.get("user_name") or "Someone"
    return f"{name} wants to talk to {bot} on {platform_label(request['platform'])}."


def metadata(request, profile, bot):
    """Routing fields for the app (sealed by the connector): which bot, platform and request."""
    return {
        "kind": "pairing",
        "title": "Pairing request",
        "subtitle": bot,
        "thread_id": f"pairing-{profile}",
        "profile": profile,
        "platform": request["platform"],
        "source": request["platform"],
        "request_id": request["request_id"],
    }
