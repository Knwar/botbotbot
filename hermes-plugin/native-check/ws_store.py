# Can the app keep bot pictures, colours/backgrounds and per-task choices in Hermes itself?
import asyncio, base64, json, sys, websockets
URL = "ws://nh-hermes:9120/api/ws?token=" + open("/w/.work/token.txt").read().strip()
PNG = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")
async def main():
    async with websockets.connect(URL, max_size=None) as ws:
        n = 0
        async def call(method, params):
            nonlocal n; n += 1; rid = n
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": rid, "method": method, "params": params}))
            while True:
                f = json.loads(await asyncio.wait_for(ws.recv(), 30))
                if f.get("id") == rid: print("<<", method, json.dumps(f.get("result", f.get("error")))[:400]); return f
        await call("profiles.set_asset", {"name": "default", "asset": "avatar", "data": "data:image/png;base64," + base64.b64encode(PNG).decode()})
        await call("profiles.get_asset", {"name": "default", "asset": "avatar"})
        await call("profiles.set_asset", {"name": "default", "asset": "background", "data": base64.b64encode(PNG).decode()})
        await call("profiles.configure", {"name": "default", "ui_meta": {"botbotbot": {"colour": "#3366ff", "chat_background": "paper", "tasks": {"3610c840f5e5": {"notify": "failures"}}}}})
        r = await call("profiles.list", {})
        for p in (r.get("result") or {}).get("profiles", []): print("PROFILE", p.get("name"), "has_avatar=", p.get("has_avatar"), "ui_meta=", p.get("ui_meta"), "rev=", p.get("ui_meta_revisions"))
asyncio.run(main())
