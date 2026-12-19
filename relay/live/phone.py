# The phone's side: reads what arrived on its UnifiedPush topic on ntfy, opens each sealed preview with the
# pairing's preview key and prints one JSON line per message: {kind, fit, bytes, install_id, opened}.
import base64, hashlib, json, sys, urllib.request
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
NTFY, TOPIC, AUTH, PAIR = sys.argv[1], sys.argv[2], sys.argv[3], json.load(open(sys.argv[4]))
req = urllib.request.Request(f"{NTFY}/{TOPIC}/json?poll=1&since=all", headers={"Authorization": "Basic " + base64.b64encode(AUTH.encode()).decode()})
key, install_id = base64.b64decode(PAIR["preview_key"]), hashlib.sha256(PAIR["install_key"].encode()).hexdigest()
for line in urllib.request.urlopen(req, timeout=10).read().decode().splitlines():
    ev = json.loads(line)
    if ev.get("event") != "message": continue
    msg = json.loads(ev["message"]); sealed = msg.get("hermes", {}).get("sealed"); opened = None
    if sealed:
        raw = base64.b64decode(sealed["data"])
        opened = json.loads(AESGCM(key).decrypt(raw[:12], raw[12:], ("hermes-preview-v1:" + msg["relay"]["install_id"]).encode()))
    print(json.dumps({"kind": msg.get("kind"), "fit": msg["relay"]["fit"], "bytes": len(ev["message"].encode()),
                      "install_id_ok": msg["relay"]["install_id"] == install_id, "opened": opened}))
