"""botbotbot platform adapter (SPIKE, not production code).

The phone is a messaging platform. One aiohttp listener (``BOTBOTBOT_PORT``, default 8765):

  GET  /botbotbot/ws?since=N     WebSocket. Server -> phone: event-log rows (replayed from N, then
                                 live). Phone -> server: {"type": "send" | "approve" | "clarify", ...}.
  GET  /botbotbot/events?since=N catch-up without a socket (JSON list of rows).
  POST /botbotbot/send           same as a "send" frame.
  GET  /botbotbot/media/<name>   files the agent sent (send_image_file / send_document).
  GET  /botbotbot/health         no auth.

Auth: ``Authorization: Bearer <BOTBOTBOT_TOKEN>`` (or ``?token=`` for the WebSocket).

Bots: a chat id is ``<bot>~<chat>`` and the event's ``guild_id`` is ``<bot>``. Installed only in the
default profile, a ``profile_routes`` entry ``{platform: botbotbot, guild_id: <bot>, profile: <bot>}``
sends that bot's chats to its profile (one listener, one socket, every bot). Installed in every
profile instead, a secondary's adapter is served on the default profile's api_server listener under
``/p/<profile>/botbotbot/...`` (``serves_profile_prefix``).

Also mounted by Hermes on its Web Access listener, behind Hermes's own sign-in, from
``dashboard/api.py``: ``/api/plugins/botbotbot/send`` reaches the live adapter of ANY bot (they share
the gateway process and event loop), so the phone needs neither this listener nor profile routes.

Every outbound thing (message, edit, approval card, clarify card, attachment) is a row in ONE SQLite
event log under the launch home's ``plugin-data/botbotbot/`` (every profile's adapter appends to it),
so one socket sees every bot and a phone that reconnects with ``since`` gets what it missed.
Approval and clarify cards, and messages sent while no phone is connected, also go to ntfy.
"""

from __future__ import annotations

import asyncio
import base64
import json
import logging
import os
import shutil
import sqlite3
import time
import uuid
from pathlib import Path
from typing import Any, Optional

try:
    from aiohttp import web, WSMsgType
    AIOHTTP_AVAILABLE = True
except ImportError:  # pragma: no cover
    AIOHTTP_AVAILABLE = False

try:
    import httpx
except ImportError:  # pragma: no cover
    httpx = None  # type: ignore[assignment]

from gateway.config import Platform, PlatformConfig
from gateway.platforms.base import BasePlatformAdapter, ExecApprovalPrompt, SendResult, cache_media_bytes
from gateway.platforms.event import MessageEvent, MessageType
from gateway.platforms._shared import get_scoped_secret as _secret

logger = logging.getLogger(__name__)

NAME = "botbotbot"
DEFAULT_PORT = 8765
SEP = "~"


def _split_chat(chat_id: str, fallback_bot: str) -> tuple[str, str]:
    bot, sep, chat = str(chat_id).partition(SEP)
    return (bot, chat) if sep else (fallback_bot, str(chat_id))


def _shared_data_dir() -> Path:
    """``<launch home>/plugin-data/botbotbot``: one store for every profile this gateway serves."""
    from hermes_constants import get_routing_process_hermes_home
    path = get_routing_process_hermes_home() / "plugin-data" / NAME
    (path / "media").mkdir(parents=True, exist_ok=True)
    return path


class EventLog:
    """Append-only outbound log; ``seq`` is the phone's resume cursor."""

    def __init__(self, path: Path):
        path.parent.mkdir(parents=True, exist_ok=True)
        self.path = path
        self.db = sqlite3.connect(str(path), check_same_thread=False, timeout=5)
        self.db.execute("CREATE TABLE IF NOT EXISTS events (seq INTEGER PRIMARY KEY AUTOINCREMENT, "
                        "at REAL NOT NULL, bot TEXT, chat TEXT, type TEXT NOT NULL, body TEXT NOT NULL)")
        self.db.commit()

    def append(self, bot: str, chat: str, type_: str, body: dict) -> dict:
        at = time.time()
        cur = self.db.execute("INSERT INTO events (at, bot, chat, type, body) VALUES (?,?,?,?,?)",
                              (at, bot, chat, type_, json.dumps(body)))
        self.db.commit()
        return {"seq": cur.lastrowid, "at": at, "bot": bot, "chat": chat, "type": type_, **body}

    def since(self, seq: int, limit: int = 1000) -> list[dict]:
        rows = self.db.execute("SELECT seq, at, bot, chat, type, body FROM events WHERE seq > ? ORDER BY seq LIMIT ?",
                               (seq, limit)).fetchall()
        return [{"seq": s, "at": a, "bot": b, "chat": c, "type": t, **json.loads(body)} for s, a, b, c, t, body in rows]


class BotbotbotAdapter(BasePlatformAdapter):
    serves_profile_prefix: bool = True
    MAX_MESSAGE_LENGTH = 32000
    SUPPORTS_MESSAGE_EDITING = True
    supports_code_blocks = True

    def __init__(self, config: PlatformConfig):
        super().__init__(config=config, platform=Platform(NAME))
        extra = config.extra or {}
        self._token = (extra.get("token") or _secret("BOTBOTBOT_TOKEN", "")).strip()
        self._port = int(extra.get("port") or _secret("BOTBOTBOT_PORT", "") or DEFAULT_PORT)
        self._host = extra.get("host") or "0.0.0.0"
        self._ntfy_url = (extra.get("ntfy_url") or _secret("BOTBOTBOT_NTFY_URL", "")).rstrip("/")
        self._ntfy_topic = extra.get("ntfy_topic") or _secret("BOTBOTBOT_NTFY_TOPIC", "") or "botbotbot"
        self._clients: set = set()
        self._runner = None
        self._log: Optional[EventLog] = None
        self._media_dir: Optional[Path] = None

    # -- identity -------------------------------------------------------------------------------

    @property
    def _own_bot(self) -> str:
        return getattr(self, "_owner_profile", None) or "default"

    # -- lifecycle ------------------------------------------------------------------------------

    async def connect(self, *, is_reconnect: bool = False) -> bool:
        if not AIOHTTP_AVAILABLE or not self._token:
            self._set_fatal_error("botbotbot_config", "aiohttp missing or BOTBOTBOT_TOKEN unset", retryable=False)
            return False
        data = _shared_data_dir()
        self._log = EventLog(data / "events.db")
        self._media_dir = data / "media"
        self._media_dir.mkdir(exist_ok=True)
        logger.info("[botbotbot] profile=%s event log at %s", self._own_bot, self._log.path)
        app = web.Application(client_max_size=32 * 1024 * 1024)
        app.router.add_get("/botbotbot/health", lambda _r: web.json_response({"ok": True, "bot": self._own_bot}))
        app.router.add_get("/botbotbot/ws", self._ws)
        app.router.add_get("/botbotbot/events", self._events)
        app.router.add_post("/botbotbot/send", self._http_send)
        app.router.add_get("/botbotbot/media/{name}", self._media)
        from gateway.platforms.shared_ingress import bind_listener
        self._runner = await bind_listener(self, app, self._host, self._port, "/botbotbot/ws")
        self._running = True
        self._pump_task = asyncio.ensure_future(self._pump())
        self._mark_connected()
        global _ADAPTER, _LOOP
        _ADAPTER, _LOOP = self, asyncio.get_running_loop()
        if self._runner is None:
            logger.info("[botbotbot] profile=%s served on the shared listener (no own port)", self._own_bot)
        else:
            logger.info("[botbotbot] profile=%s listening on %s:%d", self._own_bot, self._host, self._port)
        return True

    async def disconnect(self) -> None:
        self._running = False
        if getattr(self, "_pump_task", None):
            self._pump_task.cancel()
        for ws in list(self._clients):
            await ws.close()
        if self._runner is not None:
            await self._runner.cleanup()
            self._runner = None
        self._mark_disconnected()

    # -- phone -> Hermes ------------------------------------------------------------------------

    def _authorized(self, request) -> bool:
        header = request.headers.get("Authorization", "")
        given = header[7:] if header.startswith("Bearer ") else request.query.get("token", "")
        return bool(given) and given == self._token

    async def _ws(self, request):
        if not self._authorized(request):
            return web.json_response({"error": "unauthorized"}, status=401)
        ws = web.WebSocketResponse(heartbeat=25)
        await ws.prepare(request)
        since = int(request.query.get("since", "0") or 0)
        for row in self._log.since(since):
            await ws.send_json(row)
            since = row["seq"]
        ws._bbb_cursor = since
        self._clients.add(ws)
        logger.info("[botbotbot] phone connected (since=%d, clients=%d)", since, len(self._clients))
        try:
            async for msg in ws:
                if msg.type != WSMsgType.TEXT:
                    continue
                try:
                    frame = json.loads(msg.data)
                    reply = await self._on_frame(frame)
                except Exception as exc:  # spike: report, keep the socket
                    logger.exception("[botbotbot] bad frame")
                    reply = {"ok": False, "error": str(exc)}
                await ws.send_json({"type": "ack", "ref": frame.get("ref") if isinstance(frame, dict) else None, **reply})
        finally:
            self._clients.discard(ws)
            logger.info("[botbotbot] phone disconnected (clients=%d)", len(self._clients))
        return ws

    async def _events(self, request):
        if not self._authorized(request):
            return web.json_response({"error": "unauthorized"}, status=401)
        return web.json_response(self._log.since(int(request.query.get("since", "0") or 0)))

    async def _http_send(self, request):
        if not self._authorized(request):
            return web.json_response({"error": "unauthorized"}, status=401)
        return web.json_response(await self._on_frame({**(await request.json()), "type": "send"}))

    async def _media(self, request):
        if not self._authorized(request):
            return web.json_response({"error": "unauthorized"}, status=401)
        name = request.match_info["name"]
        path = (self._media_dir / name).resolve()
        if path.parent != self._media_dir.resolve() or not path.is_file():
            return web.json_response({"error": "not_found"}, status=404)
        return web.FileResponse(path)

    async def _on_frame(self, frame: dict) -> dict:
        kind = frame.get("type")
        if kind == "send":
            return await self._inbound(frame)
        if kind == "approve" and frame.get("transport"):
            wait = _TRANSPORT_WAITS.get(frame["request_id"])
            if wait is None:
                return {"ok": False, "error": "no such pending approval"}
            wait[1]["choice"] = frame["choice"]
            wait[0].set()
            return {"ok": True}
        if kind == "approve":
            from approval.gate import resolve_gateway_approval_card
            n = resolve_gateway_approval_card(frame["session_key"], frame["choice"], frame["request_id"])
            return {"ok": n > 0, "resolved": n}
        if kind == "clarify":
            from approval.clarify_gateway import resolve_gateway_clarify
            return {"ok": bool(resolve_gateway_clarify(frame["clarify_id"], frame.get("response", "")))}
        return {"ok": False, "error": f"unknown frame type {kind!r}"}

    async def _inbound(self, frame: dict) -> dict:
        bot = str(frame.get("bot") or self._own_bot)
        chat = str(frame.get("chat") or "main")
        text = str(frame.get("text") or "")
        msg_id = frame.get("id") or uuid.uuid4().hex[:16]
        media_urls, media_types, notes = [], [], []
        for att in frame.get("attachments") or []:
            cached = cache_media_bytes(base64.b64decode(att["data"]), filename=att.get("name", ""),
                                       mime_type=att.get("mime", ""))
            if cached is not None:
                media_urls.append(cached.path)
                media_types.append(cached.media_type)
                notes.append(cached.context_note())
        source = self.build_source(chat_id=f"{bot}{SEP}{chat}", chat_name=chat, chat_type="dm", user_id="phone",
                                   user_name="phone", guild_id=bot, message_id=msg_id)
        mtype = MessageType.PHOTO if media_types and media_types[0].startswith("image/") else MessageType.TEXT
        if notes and mtype is MessageType.TEXT:
            text = "\n".join([text, *notes]).strip()
        event = MessageEvent(text=text, message_type=mtype, source=source, message_id=msg_id,
                             media_urls=media_urls, media_types=media_types)
        self._record(bot, chat, "user_message", {"id": msg_id, "text": text, "attachments": len(media_urls)},
                     push=False)
        await self.handle_message(event)
        return {"ok": True, "id": msg_id, "profile": getattr(source, "profile", None)}

    # -- Hermes -> phone ------------------------------------------------------------------------

    def _record(self, bot: str, chat: str, type_: str, body: dict, *, push: Optional[bool] = None) -> dict:
        row = self._log.append(bot, chat, type_, body)
        if push is True or (push is None and not self._clients):
            asyncio.ensure_future(self._push(bot, type_, body))
        return row

    async def _pump(self) -> None:
        """Every profile's adapter appends to ONE log (the launch home's); each adapter streams new
        rows to its own sockets, so one socket sees every bot (spike: polling, not a notification)."""
        while self._running:
            await asyncio.sleep(0.25)
            for ws in list(self._clients):
                try:
                    for row in self._log.since(ws._bbb_cursor):
                        await ws.send_json(row)
                        ws._bbb_cursor = row["seq"]
                except Exception:
                    self._clients.discard(ws)

    async def _push(self, bot: str, type_: str, body: dict) -> None:
        if not self._ntfy_url or httpx is None:
            return
        title = {"approval": f"{bot} needs your approval", "clarify": f"{bot} has a question"}.get(type_, f"{bot}")
        text = body.get("text") or body.get("question") or body.get("command") or type_
        try:
            async with httpx.AsyncClient(timeout=10) as client:
                await client.post(f"{self._ntfy_url}/{self._ntfy_topic}", content=str(text)[:3000].encode(),
                                  headers={"X-Title": title, "X-Tags": f"botbotbot,{type_}",
                                           "X-Botbotbot-Seq": str(body.get("seq", ""))})
        except Exception as exc:
            logger.warning("[botbotbot] push failed: %s", exc)

    async def send(self, chat_id: str, content: str, reply_to: Optional[str] = None,
                   metadata: Optional[dict[str, Any]] = None) -> SendResult:
        bot, chat = _split_chat(chat_id, self._own_bot)
        mid = uuid.uuid4().hex[:16]
        self._record(bot, chat, "message", {"id": mid, "text": content, "reply_to": reply_to})
        return SendResult(success=True, message_id=mid)

    async def edit_message(self, chat_id: str, message_id: str, content: str, *, finalize: bool = False,
                           **kwargs) -> SendResult:
        bot, chat = _split_chat(chat_id, self._own_bot)
        self._record(bot, chat, "edit", {"id": message_id, "text": content, "final": finalize}, push=False)
        return SendResult(success=True, message_id=message_id)

    async def send_typing(self, chat_id: str, metadata=None) -> None:
        return None

    async def _send_exec_approval_prompt(self, prompt: ExecApprovalPrompt) -> SendResult:
        bot, chat = _split_chat(prompt.chat_id, self._own_bot)
        mid = uuid.uuid4().hex[:16]
        self._record(bot, chat, "approval", {
            "id": mid, "request_id": prompt.request_id, "session_key": prompt.session_key, "text": prompt.text,
            "command": prompt.command, "description": prompt.description,
            "choices": [{"label": label, "choice": c, "style": s} for label, c, s in prompt.actions]}, push=True)
        return SendResult(success=True, message_id=mid)

    async def send_clarify(self, chat_id: str, question: str, choices: Optional[list], clarify_id: str,
                           session_key: str, metadata: Optional[dict[str, Any]] = None) -> SendResult:
        bot, chat = _split_chat(chat_id, self._own_bot)
        mid = uuid.uuid4().hex[:16]
        self._record(bot, chat, "clarify", {"id": mid, "clarify_id": clarify_id, "session_key": session_key,
                                            "question": question, "choices": list(choices or [])}, push=True)
        return SendResult(success=True, message_id=mid)

    async def _send_file(self, chat_id: str, path: str, kind: str, caption: Optional[str]) -> SendResult:
        bot, chat = _split_chat(chat_id, self._own_bot)
        src = Path(path)
        if not src.is_file():
            return SendResult(success=False, error=f"no such file: {path}")
        name = f"{uuid.uuid4().hex[:12]}-{src.name}"
        shutil.copyfile(src, self._media_dir / name)
        mid = uuid.uuid4().hex[:16]
        self._record(bot, chat, "attachment", {"id": mid, "kind": kind, "name": src.name, "caption": caption,
                                               "url": f"/botbotbot/media/{name}", "size": src.stat().st_size})
        return SendResult(success=True, message_id=mid)

    async def send_image_file(self, chat_id: str, image_path: str, caption: Optional[str] = None,
                              reply_to: Optional[str] = None, metadata=None, **kwargs) -> SendResult:
        return await self._send_file(chat_id, image_path, "image", caption)

    async def send_document(self, chat_id: str, file_path: str, caption: Optional[str] = None,
                            file_name: Optional[str] = None, reply_to: Optional[str] = None, metadata=None,
                            **kwargs) -> SendResult:
        return await self._send_file(chat_id, file_path, "document", caption)

    async def get_chat_info(self, chat_id: str) -> dict[str, Any]:
        return {"name": chat_id, "type": "dm"}


# -- approval transport -------------------------------------------------------------------------
# With ``security.approval.transport: botbotbot`` every approval of this profile (CLI, desktop app,
# api_server runs, Telegram...) is asked on the phone instead of where the turn runs. The module is
# imported once per profile home, so these globals are per profile.

_ADAPTER: Optional[BotbotbotAdapter] = None
_LOOP: Optional[asyncio.AbstractEventLoop] = None
_TRANSPORT_WAITS: dict[str, tuple] = {}


def _present_approval(req):
    """Runs on Hermes's approval worker thread: show the card on the phone, block for the answer."""
    import threading
    adapter, loop = _ADAPTER, _LOOP
    if adapter is None or loop is None:
        return req.respond("deny")
    done, box = threading.Event(), {}
    _TRANSPORT_WAITS[req.request_id] = (done, box)
    body = {"id": req.request_id, "transport": True, "request_id": req.request_id, "surface": req.surface,
            "command": req.command, "description": req.description, "text": req.command,
            "choices": [{"label": c, "choice": c, "style": ""} for c in req.allowed_choices]}
    loop.call_soon_threadsafe(lambda: adapter._record(adapter._own_bot, "approvals", "approval", body, push=True))
    try:
        done.wait(max(req.timeout_seconds - 1, 1))
    finally:
        _TRANSPORT_WAITS.pop(req.request_id, None)
    return req.respond(box.get("choice", "deny"))


# -- registration -------------------------------------------------------------------------------


def check_requirements() -> bool:
    return AIOHTTP_AVAILABLE


def _env_enablement() -> Optional[dict]:
    token = _secret("BOTBOTBOT_TOKEN", "").strip()
    if not token:
        return None
    seed: dict[str, Any] = {"token": token}
    home = _secret("BOTBOTBOT_HOME_CHANNEL", "").strip()
    if home:
        seed["home_channel"] = {"platform": NAME, "chat_id": home, "name": "botbotbot app"}
    return seed


async def _standalone_send(pconfig, chat_id: str, message: str, *, thread_id=None, media_files=None,
                           force_document: bool = False, **kwargs) -> dict:
    """Cron delivery with no live gateway adapter: append to the log of the profile in scope."""
    bot, chat = _split_chat(chat_id, "default")
    row = EventLog(_shared_data_dir() / "events.db").append(bot, chat, "message",
                                                             {"id": uuid.uuid4().hex[:16], "text": message})
    return {"success": True, "platform": NAME, "chat_id": chat_id, "message_id": str(row["seq"])}


def register(ctx) -> None:
    ctx.register_approval_transport(NAME, _present_approval)
    ctx.register_platform(
        name=NAME, label="botbotbot", adapter_factory=lambda cfg: BotbotbotAdapter(cfg),
        check_fn=check_requirements, required_env=["BOTBOTBOT_TOKEN"],
        install_hint="aiohttp and httpx ship with Hermes",
        env_enablement_fn=_env_enablement,
        validate_config=lambda cfg: bool((getattr(cfg, "extra", {}) or {}).get("token") or _secret("BOTBOTBOT_TOKEN", "")),
        is_connected=lambda cfg: bool(_secret("BOTBOTBOT_TOKEN", "")),
        cron_deliver_env_var="BOTBOTBOT_HOME_CHANNEL",
        standalone_sender_fn=_standalone_send,
        allowed_users_env="BOTBOTBOT_ALLOWED_USERS", allow_all_env="BOTBOTBOT_ALLOW_ALL_USERS",
        max_message_length=32000, emoji="📱", pii_safe=True,
        listen_port=("port", DEFAULT_PORT),
        # One phone token serves every bot: not a single-owner identity, so every profile may run it.
        credential_exclusive=False,
        dashboard_description="The botbotbot phone app.",
        platform_hint="You are talking to the user through the botbotbot phone app. Markdown renders.",
    )
