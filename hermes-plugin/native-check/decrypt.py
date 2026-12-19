import base64, hashlib, json, sys
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
pair = json.load(open(sys.argv[1])); key = base64.b64decode(pair["preview_key"])
aad = ("hermes-preview-v1:" + hashlib.sha256(pair["install_key"].encode()).hexdigest()).encode()
for line in open(sys.argv[2]):
    body = json.loads(line)["body"]; sealed = body["hermes"].get("sealed")
    if not sealed: print("UNSEALED", body); continue
    raw = base64.b64decode(sealed["data"]); print(body["kind"], json.loads(AESGCM(key).decrypt(raw[:12], raw[12:], aad)))
