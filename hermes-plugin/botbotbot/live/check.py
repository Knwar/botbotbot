"""Live check of the botbotbot plugin (run by `run.sh check` after `run.sh up`).

1. A reply that fails in an app chat (default bot, over /api/ws) and over the API server (scout).
2. A normal reply: the connector pushes it, the plugin does not.
3. A pairing request on scout, made through Hermes's own PairingStore.
4. A scheduled task that fails and delivers to push: Hermes's scheduler sends the notice itself.
Each push is read from the relay stub and decrypted with the phone's keys from pairing.
"""

import base64
import hashlib
import json
import os
import subprocess
import sys
import time
import urllib.request

from cryptography.hazmat.primitives.ciphers.aead import AESGCM

WORK = os.environ["HP_WORK"]
WEB, API = "http://127.0.0.1:42120", "http://127.0.0.1:42642"
TOKEN = open(f"{WORK}/token.txt").read().strip()
PAIRS = {}
for bot in ("default", "scout"):
    pair = json.load(open(f"{WORK}/pair-{bot}.json"))
    PAIRS[pair["install_key"]] = (bot, pair)
FAILING = "#scenario:hp-missing"  # the fake model answers an unknown scenario with HTTP 400
failures = []


def in_hermes(*args):
    return subprocess.check_output(["docker", "exec", "-u", "hermes", "-e", "HERMES_HOME=/opt/data", "hp-hermes",
                                    "/opt/hermes/.venv/bin/python", *args], text=True)


def pushes():
    """Every /notify the relay stub got: (bot, clear payload, decrypted sealed part)."""
    log = json.loads(in_hermes("-c", "import urllib.request;print(urllib.request.urlopen("
                                     "'http://127.0.0.1:7777/_log').read().decode())"))
    out = []
    for entry in log:
        if entry["path"] != "/notify":
            continue
        key = (entry["auth"] or "").split(" ", 1)[-1]
        bot, pair = PAIRS[key]
        body = entry["body"]
        raw = base64.b64decode(body["hermes"]["sealed"]["data"])
        aad = ("hermes-preview-v1:" + hashlib.sha256(key.encode()).hexdigest()).encode()
        sealed = json.loads(AESGCM(base64.b64decode(pair["preview_key"])).decrypt(raw[:12], raw[12:], aad))
        out.append((bot, body, sealed))
    return out


def wait_push(test, timeout=60, since=0):
    end = time.time() + timeout
    while time.time() < end:
        found = [p for p in pushes()[since:] if test(*p)]
        if found:
            return found
        time.sleep(2)
    return []


def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + (f": {detail}" if detail else ""))
    if not ok:
        failures.append(name)


def show(push):
    bot, body, sealed = push
    clear = {**{k: v for k, v in body.items() if k != "hermes"},
             "hermes": {k: v for k, v in body["hermes"].items() if k != "sealed"}}
    print(f"  [{bot}] clear:  {json.dumps(clear)}")
    print(f"  [{bot}] sealed: {json.dumps(sealed, ensure_ascii=False)}")


def request(method, url, body=None, headers=None):
    req = urllib.request.Request(url, data=json.dumps(body).encode() if body is not None else None, method=method,
                                 headers={"content-type": "application/json", **(headers or {})})
    with urllib.request.urlopen(req, timeout=90) as resp:
        return json.loads(resp.read().decode() or "null")


GENERIC = {"title": "Hermes Agent", "body": "New activity. Open Hermes Agent to view."}


def clear_is_generic(push):
    return {k: push[1].get(k) for k in GENERIC} == GENERIC


# 1a. A failed reply in an app chat (the default bot).
start = len(pushes())
turn = json.loads(in_hermes("/live/ws_turn.py", TOKEN, f"please {FAILING}").strip().splitlines()[-1])
sid = turn["session_id"]
found = wait_push(lambda bot, body, sealed: sealed["hermes"].get("kind") == "failure"
                  and sealed["hermes"].get("session_id") == sid, since=start)
check("failed app-chat reply pushed", len(found) == 1, sid)
for p in found:
    show(p)
    check("failed reply: clear text is generic", clear_is_generic(p))
    check("failed reply: sealed body", p[2]["body"] == "default couldn't finish a reply.", p[2]["body"])

# 1b. A failed reply over the API server (scout, a second bot on the same gateway).
start = len(pushes())
request("POST", f"{API}/p/scout/v1/chat/completions",
        {"model": "hermes-agent", "messages": [{"role": "user", "content": f"hi {FAILING}"}]},
        {"Authorization": "Bearer hp-api-key-scout-0123456789abcdef0123"})
found = wait_push(lambda bot, body, sealed: bot == "scout" and sealed["hermes"].get("kind") == "failure", since=start)
check("failed API-server reply pushed for scout", len(found) == 1)
for p in found:
    show(p)
    check("scout failure sealed with scout's install key", p[0] == "scout" and p[2]["hermes"].get("profile") == "scout")

# 2. A normal reply: the connector pushes `reply`, the plugin nothing.
start = len(pushes())
turn = json.loads(in_hermes("/live/ws_turn.py", TOKEN, "hello there").strip().splitlines()[-1])
replies = wait_push(lambda bot, body, sealed: sealed["hermes"].get("session_id") == turn["session_id"], since=start)
time.sleep(12)  # longer than the plugin's provider-error check
kinds = [p[2]["hermes"].get("kind") for p in pushes()[start:] if p[2]["hermes"].get("session_id") == turn["session_id"]]
check("normal reply: connector reply push, no failure push", "failure" not in kinds and replies != [], str(kinds))

# 3. A pairing request on scout (a stranger on Telegram), through Hermes's own PairingStore.
start = len(pushes())
code = in_hermes("-c", "from gateway.pairing import PairingStore;"
                       f"print(PairingStore(profile='scout').generate_code('telegram','{int(time.time())}','Alice'))").strip()
pending = request("GET", f"{WEB}/api/pairing?profile=scout", headers={"Authorization": f"Bearer {TOKEN}"})
found = wait_push(lambda bot, body, sealed: sealed["hermes"].get("kind") == "pairing", since=start, timeout=45)
check("pairing request pushed once", len(found) == 1)
for p in found:
    show(p)
    text = json.dumps(p[1]) + json.dumps(p[2])
    check("pairing: no code anywhere in the push", code and code not in text, f"code {code[:2]}******")
    check("pairing: clear text is generic", clear_is_generic(p))
    check("pairing: sealed body", p[2]["body"] == "Alice wants to talk to scout on Telegram.", p[2]["body"])
    ids = [r.get("request_id") for r in (pending.get("pending") if isinstance(pending, dict) else pending) or []]
    check("pairing: request id is the one /api/pairing lists", p[2]["hermes"].get("request_id") in ids, str(ids))
time.sleep(20)
check("pairing request not pushed again", len([p for p in pushes()[start:] if p[2]["hermes"].get("kind") == "pairing"]) == 1)

# 4. A scheduled task that fails and delivers to push.
start = len(pushes())
headers = {"Authorization": f"Bearer {TOKEN}"}
job = request("POST", f"{WEB}/api/cron/jobs?profile=default", {"name": "hp failing task", "prompt": f"report {FAILING}",
                                                                "schedule": "every 1d", "deliver": "push"}, headers)
request("POST", f"{WEB}/api/cron/jobs/{job['id']}/trigger?profile=default", None, headers)
found = wait_push(lambda bot, body, sealed: "hp failing task" in (sealed.get("subtitle") or "") and "failed" in sealed["body"],
                  since=start, timeout=90)
check("failed scheduled task: Hermes's scheduler pushes its own notice", len(found) == 1)
for p in found:
    show(p)
time.sleep(12)
cron_failures = [p for p in pushes()[start:] if p[2]["hermes"].get("kind") == "failure"]
check("failed scheduled task: no extra failure push from the plugin", not cron_failures)

print("\nall checks passed" if not failures else f"\n{len(failures)} check(s) failed: {failures}")
sys.exit(1 if failures else 0)
