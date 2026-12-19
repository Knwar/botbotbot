"""SPIKE: routes Hermes mounts at /api/plugins/botbotbot/ on the dashboard / Web Access listener, behind
Hermes's own sign-in. Probes whether they share the gateway process (and so the live adapter)."""
import os
import sys

from fastapi import APIRouter, WebSocket

router = APIRouter()


def _adapters():
    return [(name, getattr(mod, "_ADAPTER", None)) for name, mod in list(sys.modules.items())
            if name.endswith("botbotbot.adapter") or ("botbotbot__home_" in name and name.endswith(".adapter"))]


@router.get("/ping")
async def ping():
    return {"pid": os.getpid(), "argv0": os.path.basename(sys.argv[0]),
            "adapters": [{"module": n, "live": a is not None, "bot": getattr(a, "_own_bot", None)} for n, a in _adapters()]}


@router.websocket("/echo")
async def echo(ws: WebSocket):
    await ws.accept()
    await ws.send_json({"pid": os.getpid(), "hello": "from the Web Access listener"})
    await ws.close()


@router.post("/send")
async def send(frame: dict):
    """Chat through the Web Access listener: hand the frame to the live adapter of the frame's bot
    (each profile's adapter is its own module instance), on the adapter's own event loop."""
    import asyncio
    bot = frame.get("bot") or "default"
    for _name, adapter in _adapters():
        if adapter is not None and adapter._own_bot == bot:
            mod = sys.modules[type(adapter).__module__]
            loop = mod._LOOP
            same = loop is asyncio.get_running_loop()
            if same:
                result = await adapter._on_frame({**frame, "type": "send"})
            else:
                result = await asyncio.wrap_future(asyncio.run_coroutine_threadsafe(
                    adapter._on_frame({**frame, "type": "send"}), loop))
            return {**result, "same_loop_as_gateway": same}
    return {"ok": False, "error": f"no live adapter for bot {bot!r}"}
