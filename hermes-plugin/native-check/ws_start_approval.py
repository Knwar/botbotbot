# Exploratory /api/ws client: create a session, send the approval scenario, print every frame.
import asyncio, json, sys, uuid, websockets
URL = "ws://nh-hermes:9120/api/ws?token=" + open("/w/.work/token.txt").read().strip()
async def main():
    async with websockets.connect(URL, max_size=None) as ws:
        n = 0
        async def call(method, params):
            nonlocal n; n += 1; rid = n
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": rid, "method": method, "params": params}))
            while True:
                f = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if f.get("id") == rid and ("result" in f or "error" in f): print("<<", method, json.dumps(f)[:900]); return f
                print("..", json.dumps(f)[:400])
        r = await call("session.create", {})
        sid = (r.get("result") or {}).get("session_id")
        open("/w/.work/sid.txt", "w").write(sid or "")
        await call("prompt.submit", {"session_id": sid, "text": "clean up #scenario:approval-terminal", "submission_id": uuid.uuid4().hex})
        end = asyncio.get_event_loop().time() + 15
        while asyncio.get_event_loop().time() < end:
            try: f = json.loads(await asyncio.wait_for(ws.recv(), 3)); print("..", json.dumps(f)[:600])
            except asyncio.TimeoutError: pass
asyncio.run(main())
