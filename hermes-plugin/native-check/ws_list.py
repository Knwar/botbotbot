# What a fresh /api/ws connection can list: live sessions and their status, stored sessions, cron inbox.
import asyncio, json, sys, websockets
URL = "ws://nh-hermes:9120/api/ws?token=" + open("/w/.work/token.txt").read().strip()
async def main():
    async with websockets.connect(URL, max_size=None) as ws:
        n = 0
        async def call(method, params):
            nonlocal n; n += 1; rid = n
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": rid, "method": method, "params": params}))
            while True:
                f = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if f.get("id") == rid: return f
        r = await call("session.active_list", {})
        for s in (r.get("result") or {}).get("sessions", []): print("ACTIVE", s.get("id"), s.get("status"), repr(s.get("title")), {k: s[k] for k in s if k not in ("id", "status", "title", "preview", "session_key")})
        if "error" in r: print("ACTIVE err", r["error"])
        r = await call("session.list", {"limit": 10})
        res = r.get("result") or {}
        rows = res.get("sessions") or res.get("items") or []
        print("LIST keys", sorted(res.keys()), r.get("error"))
        for s in rows[:10]: print("LIST", s.get("id"), s.get("source"), "unread=", s.get("unread"), "pending=", {k: s.get(k) for k in s if "pend" in k or "wait" in k or "status" in k or "attention" in k})
        r = await call("inbox.list", {})
        print("INBOX", json.dumps(r.get("result") or r.get("error"))[:600])
        for m in ("approval.pending",):
            r = await call(m, {"session_id": sys.argv[1]}); print(m, json.dumps(r)[:500])
asyncio.run(main())
