# Answer an approval from a fresh /api/ws connection, knowing only (session_id, request_id) from the push.
import asyncio, json, sys, websockets
URL = "ws://nh-hermes:9120/api/ws?token=" + open("/w/.work/token.txt").read().strip()
SID, PROMPT, CHOICE = sys.argv[1], sys.argv[2], sys.argv[3]
async def main():
    async with websockets.connect(URL, max_size=None) as ws:
        n = 0
        async def call(method, params):
            nonlocal n; n += 1; rid = n
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": rid, "method": method, "params": params}))
            while True:
                f = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if f.get("id") == rid: return f
        r = await call("session.resume", {"session_id": SID, "omit_messages": True})
        res = r.get("result") or {}
        print("resume:", json.dumps({k: res.get(k) for k in ("running", "execution_generation", "prompts")})[:700], r.get("error"))
        PID = PROMPT if PROMPT != "first" else (res.get("prompts") or [{}])[0].get("prompt_id"); print("prompt", PID)
        gen = next((p.get("execution_generation") for p in res.get("prompts") or [] if p.get("prompt_id") == PID), res.get("execution_generation"))
        r = await call("approval.respond", {"session_id": SID, "execution_generation": gen, "prompt_id": PID, "choice": CHOICE})
        print("respond:", json.dumps(r)[:400])
asyncio.run(main())
