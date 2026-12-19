import asyncio, json, websockets
URL = "ws://nh-hermes:9120/api/ws?token=" + open("/w/.work/token.txt").read().strip()
async def main():
    async with websockets.connect(URL, max_size=None) as ws:
        first = json.loads(await ws.recv()); p = first["params"]["payload"]
        print("gateway.ready keys", sorted(p.keys()))
        for k in ("protocol", "capabilities", "session_authority", "version", "features"):
            if k in p: print(" ", k, json.dumps(p[k])[:500])
        for i, (m, prm) in enumerate([("runtime.describe", {}), ("plugins.list", {})], 1):
            await ws.send(json.dumps({"jsonrpc": "2.0", "id": i, "method": m, "params": prm}))
            while True:
                f = json.loads(await ws.recv())
                if f.get("id") == i: print("<<", m, json.dumps(f.get("result", f.get("error")))[:900]); break
asyncio.run(main())
