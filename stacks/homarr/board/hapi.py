"""Minimal homarr tRPC client. HOMARR_KEY = API key (Management > Tools > API), HOMARR_URL optional."""
import json, os, urllib.parse, urllib.request

URL = os.environ.get("HOMARR_URL", "https://homarr.example.com").rstrip("/") + "/api/trpc/"
KEY = os.environ["HOMARR_KEY"]


def call(proc, inp=None, mutation=False):
    if mutation:
        req = urllib.request.Request(URL + proc, data=json.dumps({"json": inp}).encode(),
                                     headers={"Content-Type": "application/json", "ApiKey": KEY}, method="POST")
    else:
        q = "?input=" + urllib.parse.quote(json.dumps({"json": inp})) if inp is not None else ""
        req = urllib.request.Request(URL + proc + q, headers={"ApiKey": KEY})
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            return json.load(r)["result"]["data"]["json"]
    except urllib.error.HTTPError as e:
        raise SystemExit(f"{proc}: HTTP {e.code} {e.read()[:600]}")
