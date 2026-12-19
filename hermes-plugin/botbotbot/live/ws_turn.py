# One app-chat turn over Hermes's /api/ws (as the desktop and phone apps send it), run inside the
# Hermes container: python ws_turn.py <token> <text>. Prints the session id and how the turn ended.
import asyncio, json, sys, uuid
import websockets

async def main(token, text):
    async with websockets.connect("ws://127.0.0.1:9120/api/ws?token=" + token, max_size=None) as ws:
        n = 0

        async def call(method, params):
            nonlocal n
            n += 1
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": n, "method": method, "params": params}))
            while True:
                frame = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if frame.get("id") == n and ("result" in frame or "error" in frame):
                    return frame

        sid = (await call("session.create", {})).get("result", {}).get("session_id")
        await call("prompt.submit", {"session_id": sid, "text": text, "submission_id": uuid.uuid4().hex})
        end = asyncio.get_event_loop().time() + 60
        while asyncio.get_event_loop().time() < end:
            try:
                frame = json.loads(await asyncio.wait_for(ws.recv(), 5))
            except asyncio.TimeoutError:
                continue
            kind = (frame.get("params") or {}).get("type") or frame.get("method")
            if kind in ("message.complete", "turn.complete", "turn.error", "session.error", "error"):
                print(json.dumps({"session_id": sid, "end": kind, "frame": json.dumps(frame)[:400]}))
                return
        print(json.dumps({"session_id": sid, "end": "timeout"}))

asyncio.run(main(sys.argv[1], sys.argv[2]))
