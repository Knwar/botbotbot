# Posts one signed delivery (generic webhook, V2 signature) to the webhook
# listener in this container. For integrations_live_test.dart (HERMES_DELIVER).
# Usage: deliver.py <route> <secret>
import hashlib
import hmac
import json
import sys
import time
import urllib.error
import urllib.request

route, secret = sys.argv[1], sys.argv[2]
body = json.dumps({"msg": "hello from the e2e test"}).encode()
ts = str(int(time.time()))
sig = hmac.new(secret.encode(), ts.encode() + b"." + body, hashlib.sha256).hexdigest()
req = urllib.request.Request(
    f"http://127.0.0.1:8644/webhooks/{route}",
    data=body,
    method="POST",
    headers={
        "content-type": "application/json",
        "X-Webhook-Timestamp": ts,
        "X-Webhook-Signature-V2": sig,
        "X-Request-ID": "e2e-" + ts,
    },
)
# Turning webhooks on restarts the gateway a moment later: wait for the
# listener (up to a minute) instead of failing on the first refusal.
for attempt in range(60):
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            print(r.status, r.read()[:200])
        break
    except urllib.error.HTTPError as e:
        print(e.code, e.read()[:300])
        break
    except (urllib.error.URLError, ConnectionError):
        time.sleep(1)
else:
    print("the webhook listener did not answer within a minute")
    sys.exit(1)
