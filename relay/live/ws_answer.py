# Answers an approval from a fresh /api/ws connection, knowing only what the push carried
# (session id and request id): session.resume, then approval.respond.
import asyncio, json, sys, websockets
URL, TOKEN, SID, PROMPT, CHOICE = sys.argv[1], open(sys.argv[2]).read().strip(), sys.argv[3], sys.argv[4], sys.argv[5]
async def main():
    async with websockets.connect(f"{URL}?token={TOKEN}", max_size=None) as ws:
        n = 0
        async def call(method, params):
            nonlocal n; n += 1; rid = n
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": rid, "method": method, "params": params}))
            while True:
                f = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if f.get("id") == rid: return f
        res = (await call("session.resume", {"session_id": SID, "omit_messages": True})).get("result") or {}
        gen = next((p.get("execution_generation") for p in res.get("prompts") or [] if p.get("prompt_id") == PROMPT), res.get("execution_generation"))
        print(json.dumps((await call("approval.respond", {"session_id": SID, "execution_generation": gen, "prompt_id": PROMPT, "choice": CHOICE})).get("result")))
asyncio.run(main())
