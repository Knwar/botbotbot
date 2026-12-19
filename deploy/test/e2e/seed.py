# Seeds the e2e stack for app/tool/hermes_live/integrations_live_test.dart.
# Runs in the hermes container as the hermes user, from deploy/test/e2e.sh:
#   - an image in the main bot's media folder (the Library lists, then deletes it);
#   - a chat on the main bot whose reply names a document (the fake model
#     repeats the prompt), so the Library lists that file as from the chat;
#   - two pairing requests on the second bot (the smoke denies one, approves
#     the other, and revokes it again).
# Usage: seed.py <second bot>
import asyncio
import json
import os
import sys
import uuid
from pathlib import Path

import websockets

HOME = Path("/opt/data")
IMAGE = HOME / "cache/images/e2e-live.png"
DOCUMENT = HOME / "cache/documents/e2e-report.pdf"


def files():
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    IMAGE.write_bytes(b"\x89PNG\r\n\x1a\n")
    DOCUMENT.parent.mkdir(parents=True, exist_ok=True)
    DOCUMENT.write_bytes(b"%PDF-1.4 e2e\n")


def pairings(bot):
    sys.path.insert(0, "/opt/hermes")
    from gateway.pairing import PairingStore

    store = PairingStore(profile=bot)
    store.generate_code("telegram", "5151", "Dora")
    store.generate_code("telegram", "5252", "Eve")
    print(f"{bot}: {len(store.list_pending())} pairing requests")


async def chat():
    token = os.environ["HERMES_DASHBOARD_SESSION_TOKEN"]
    url = f"ws://127.0.0.1:9120/api/ws?token={token}"
    async with websockets.connect(url, max_size=None) as ws:
        n = 0

        async def call(method, params):
            nonlocal n
            n += 1
            rid = n
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": rid, "method": method, "params": params}))
            while True:
                frame = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if frame.get("id") == rid:
                    if "error" in frame:
                        raise SystemExit(f"{method}: {frame['error']}")
                    return frame["result"]

        sid = (await call("session.create", {}))["session_id"]
        await call(
            "prompt.submit",
            {"session_id": sid, "text": f"made it MEDIA:{DOCUMENT}", "submission_id": uuid.uuid4().hex},
        )
        loop = asyncio.get_running_loop()
        end = loop.time() + 30
        while loop.time() < end:
            try:
                frame = json.loads(await asyncio.wait_for(ws.recv(), 3))
            except asyncio.TimeoutError:
                continue
            kind = (frame.get("params") or {}).get("type")
            if kind in ("message.complete", "turn.complete", "session.idle"):
                print(f"seed chat {sid}: {kind}")
                return
        raise SystemExit("seed chat: no reply within 30 s")


files()
pairings(sys.argv[1])
asyncio.run(chat())
print(f"library: {IMAGE} and {DOCUMENT}")
