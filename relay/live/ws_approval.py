# App chat over /api/ws: start a turn that waits on an approval, then close the socket (the phone went away).
# Prints the session id.
import asyncio, json, sys, uuid, websockets
URL, TOKEN = sys.argv[1], open(sys.argv[2]).read().strip()
async def main():
    async with websockets.connect(f"{URL}?token={TOKEN}", max_size=None) as ws:
        n = 0
        async def call(method, params):
            nonlocal n; n += 1; rid = n
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": rid, "method": method, "params": params}))
            while True:
                f = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if f.get("id") == rid: return f
        sid = (await call("session.create", {}))["result"]["session_id"]
        await call("prompt.submit", {"session_id": sid, "text": "clean up #scenario:approval-terminal", "submission_id": uuid.uuid4().hex})
        end = asyncio.get_event_loop().time() + 20
        while asyncio.get_event_loop().time() < end:
            try: f = json.loads(await asyncio.wait_for(ws.recv(), 2))
            except asyncio.TimeoutError: continue
            if "approval" in json.dumps(f.get("method", "")) + json.dumps(f.get("params", {}).get("type", "")): break
        print(sid)
asyncio.run(main())
