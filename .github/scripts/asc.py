"""The App Store Connect API, with the key of the repository's secrets.

ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_P8 (the content of the .p8 file, as text,
with escaped new lines, as base64 or as its body only).
"""

import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

API = "https://api.appstoreconnect.apple.com/v1"
_token = None


def fail(message):
    print(f"::error::{message}")
    sys.exit(1)


def secrets():
    values = {name: os.environ.get(name, "").strip() for name in ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8")}
    missing = [name for name, value in values.items() if not value]
    if missing:
        fail(f"Missing secrets in this repository: {', '.join(missing)} (Settings → Secrets and variables → Actions).")
    return values


def private_key(raw):
    """The PEM key, whatever form the secret holds it in."""
    raw = raw.strip().replace("\\n", "\n")
    if "BEGIN" in raw:
        return raw.strip() + "\n"
    try:
        decoded = base64.b64decode(raw).decode()
        if "BEGIN" in decoded:
            return decoded.strip() + "\n"
    except (ValueError, UnicodeDecodeError):
        pass
    body = re.sub(r"\s+", "", raw)
    lines = "\n".join(body[i : i + 64] for i in range(0, len(body), 64))
    return f"-----BEGIN PRIVATE KEY-----\n{lines}\n-----END PRIVATE KEY-----\n"


def token():
    global _token
    if _token and _token[1] > time.time() + 60:
        return _token[0]
    import jwt

    values = secrets()
    now = int(time.time())
    try:
        value = jwt.encode(
            {"iss": values["ASC_ISSUER_ID"], "iat": now, "exp": now + 1200, "aud": "appstoreconnect-v1"},
            private_key(values["ASC_KEY_P8"]),
            algorithm="ES256",
            headers={"kid": values["ASC_KEY_ID"], "typ": "JWT"},
        )
    except Exception as error:  # noqa: BLE001 - any key problem ends here
        fail(f"ASC_KEY_P8 is not a valid App Store Connect key (.p8): {error}")
    _token = (value, now + 1200)
    return value


def call(method, path, body=None):
    url = path if path.startswith("https://") else f"{API}{path}"
    request = urllib.request.Request(
        url,
        method=method,
        data=json.dumps(body).encode() if body else None,
        headers={"Authorization": f"Bearer {token()}", "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.status, json.loads(response.read() or b"{}")
    except urllib.error.HTTPError as error:
        try:
            return error.code, json.loads(error.read() or b"{}")
        except ValueError:
            return error.code, {}


def errors(payload):
    return "; ".join(e.get("detail") or e.get("title", "") for e in payload.get("errors", [])) or "no detail"


def summary(lines):
    path = os.environ.get("GITHUB_STEP_SUMMARY")
    if path:
        with open(path, "a", encoding="utf-8") as out:
            out.write("\n".join(lines) + "\n")


def output(name, value):
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as out:
            out.write(f"{name}={value}\n")
