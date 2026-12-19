import base64, hashlib, json, os, secrets, sys, urllib.parse, urllib.request, http.client
B = "127.0.0.1"; P = 39120
def req(method, path, body=None, headers=None):
    c = http.client.HTTPConnection(B, P, timeout=30)
    h = {"accept": "application/json", **(headers or {})}
    if body is not None: h["content-type"] = "application/json"; body = json.dumps(body)
    c.request(method, path, body, h); r = c.getresponse(); return r.status, r.getheaders(), r.read().decode()
v = base64.urlsafe_b64encode(secrets.token_bytes(32)).rstrip(b"=").decode()
ch = base64.urlsafe_b64encode(hashlib.sha256(v.encode()).digest()).rstrip(b"=").decode()
q = urllib.parse.urlencode(dict(provider="basic", code_challenge=ch, code_challenge_method="S256", redirect_uri="http://127.0.0.1:9/x", state="s", public_host_hop="1"))
st, hd, _ = req("GET", "/auth/native/authorize?" + q)
cookie = "; ".join(v2.split(";")[0] for k, v2 in hd if k.lower() == "set-cookie")
st, hd, b = req("POST", "/auth/password-login", {"provider": "basic", "username": "admin", "password": "native-password-123", "next": ""}, {"cookie": cookie})
code = urllib.parse.parse_qs(urllib.parse.urlparse(json.loads(b)["next"]).query)["code"][0]
st, hd, b = req("POST", "/auth/native/token", {"code": code, "code_verifier": v})
print(json.loads(b)["access_token"])
