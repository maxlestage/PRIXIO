"""Creates the bundle ID of the iOS app in App Store Connect, and finds the team ID.

Reads the App Store Connect API key from ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_P8
(the content of the .p8 file, as text or base64). Tries each identifier of
BUNDLE_IDS in turn: an identifier already registered in the account is kept, one
taken by another account is skipped. The team ID is the seedId Apple gives the
bundle ID (the prefix of the App ID).
"""

import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

import jwt

API = "https://api.appstoreconnect.apple.com/v1"
GUESS = os.environ.get("TEAM_ID_GUESS", "").strip()


def fail(message):
    print(f"::error::{message}")
    sys.exit(1)


def private_key(raw):
    """The PEM key, whether the secret holds the file, its base64, or its body only."""
    raw = raw.strip().replace("\\n", "\n")
    if "BEGIN" in raw:
        return raw
    try:
        decoded = base64.b64decode(raw).decode()
        if "BEGIN" in decoded:
            return decoded
    except (ValueError, UnicodeDecodeError):
        pass
    body = re.sub(r"\s+", "", raw)
    lines = "\n".join(body[i : i + 64] for i in range(0, len(body), 64))
    return f"-----BEGIN PRIVATE KEY-----\n{lines}\n-----END PRIVATE KEY-----\n"


def token():
    key_id = os.environ.get("ASC_KEY_ID", "").strip()
    issuer = os.environ.get("ASC_ISSUER_ID", "").strip()
    p8 = os.environ.get("ASC_KEY_P8", "")
    missing = [n for n, v in [("ASC_KEY_ID", key_id), ("ASC_ISSUER_ID", issuer), ("ASC_KEY_P8", p8)] if not v.strip()]
    if missing:
        fail(f"Missing secrets in this repository: {', '.join(missing)} (Settings → Secrets and variables → Actions).")
    now = int(time.time())
    try:
        return jwt.encode(
            {"iss": issuer, "iat": now, "exp": now + 1200, "aud": "appstoreconnect-v1"},
            private_key(p8),
            algorithm="ES256",
            headers={"kid": key_id, "typ": "JWT"},
        )
    except Exception as error:  # noqa: BLE001 - any key problem ends here
        fail(f"ASC_KEY_P8 is not a valid App Store Connect key (.p8): {error}")


def call(method, path, body=None):
    request = urllib.request.Request(
        f"{API}{path}",
        method=method,
        data=json.dumps(body).encode() if body else None,
        headers={"Authorization": f"Bearer {TOKEN}", "Content-Type": "application/json"},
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


TOKEN = token()

status, listing = call("GET", "/bundleIds?limit=200&fields[bundleIds]=identifier,name,platform,seedId")
if status == 401:
    fail("Apple refused the key: check ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_P8 (the key must be active).")
if status == 403:
    fail(f"The key cannot manage bundle IDs: give it the Admin or App Manager role ({errors(listing)}).")
if status != 200:
    fail(f"App Store Connect answered {status}: {errors(listing)}")
existing = {b["attributes"]["identifier"]: b for b in listing.get("data", [])}
teams = sorted({b["attributes"].get("seedId") for b in existing.values()} - {None})
print(f"{len(existing)} bundle ID(s) already in the account; team(s): {', '.join(teams) or 'none yet'}")

bundle = None
for identifier in [i.strip() for i in os.environ["BUNDLE_IDS"].split(",") if i.strip()]:
    if identifier in existing:
        bundle = existing[identifier]
        print(f"{identifier} is already registered in this account: kept.")
        break
    status, created = call(
        "POST",
        "/bundleIds",
        {"data": {"type": "bundleIds", "attributes": {"identifier": identifier, "name": os.environ["APP_NAME"], "platform": "IOS"}}},
    )
    if status == 201:
        bundle = created["data"]
        print(f"{identifier} created.")
        break
    print(f"{identifier} could not be created ({status}: {errors(created)}): trying the next one.")
if bundle is None:
    fail("No identifier of BUNDLE_IDS could be registered.")

identifier = bundle["attributes"]["identifier"]
team = bundle["attributes"].get("seedId", "")

# The price alerts are push notifications: the capability is turned on now
# (already on is fine).
status, capability = call(
    "POST",
    "/bundleIdCapabilities",
    {
        "data": {
            "type": "bundleIdCapabilities",
            "attributes": {"capabilityType": "PUSH_NOTIFICATIONS"},
            "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}}},
        }
    },
)
push = "on" if status in (201, 409) else f"not changed ({status}: {errors(capability)})"

verdict = ""
if GUESS:
    verdict = "the guess was right" if team == GUESS else f"the guess was {GUESS}"
print(f"Bundle ID: {identifier}  Team ID: {team}  Push notifications: {push}  {verdict}")
print(f"::notice title=Bundle ID {identifier}::Team ID {team}" + (f" ({verdict})" if verdict else ""))
summary(
    [
        "### App Store Connect",
        "",
        "| | |",
        "|---|---|",
        f"| Bundle ID | `{identifier}` |",
        f"| Team ID | `{team}` |",
        f"| App ID | `{team}.{identifier}` |",
        f"| Push notifications | {push} |",
        "",
        "Next: App Store Connect → Apps → + → New App, with this bundle ID.",
    ]
)
