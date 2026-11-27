"""TestFlight through the App Store Connect API.

    python testflight.py key            writes the .p8 key for xcodebuild, prints its path
    python testflight.py app            finds the app of BUNDLE_ID (output: app_id)
    python testflight.py testers        waits until build BUILD_NUMBER of APP_ID is
                                        processed, then gives it to the internal testers
"""

import os
import sys
import time

from asc import call, errors, fail, output, private_key, secrets, summary


def key():
    values = secrets()
    folder = os.environ.get("RUNNER_TEMP") or "/tmp"
    path = os.path.join(folder, f"AuthKey_{values['ASC_KEY_ID']}.p8")
    with open(path, "w", encoding="utf-8") as out:
        out.write(private_key(values["ASC_KEY_P8"]))
    os.chmod(path, 0o600)
    print(path)


def app():
    bundle = os.environ["BUNDLE_ID"]
    status, payload = call("GET", f"/apps?filter[bundleId]={bundle}&fields[apps]=name,bundleId,sku")
    if status != 200:
        fail(f"App Store Connect answered {status}: {errors(payload)}")
    apps = [a for a in payload.get("data", []) if a["attributes"]["bundleId"] == bundle]
    if not apps:
        fail(
            f"No app uses {bundle} yet: App Store Connect → Apps → + → New App, "
            f"bundle ID {bundle}, then run this workflow again."
        )
    found = apps[0]
    print(f"App {found['attributes']['name']} ({found['id']}) uses {bundle}.")
    output("app_id", found["id"])


def find_build(app_id, number):
    status, payload = call(
        "GET",
        f"/builds?filter[app]={app_id}&filter[version]={number}"
        "&fields[builds]=version,processingState,expired&limit=1",
    )
    if status != 200:
        fail(f"App Store Connect answered {status}: {errors(payload)}")
    builds = payload.get("data", [])
    return builds[0] if builds else None


def testers():
    app_id = os.environ["APP_ID"]
    number = os.environ["BUILD_NUMBER"]

    # The upload is processed by Apple: from a few minutes to half an hour.
    deadline = time.time() + 60 * 60
    build = None
    state = "not uploaded yet"
    while time.time() < deadline:
        build = find_build(app_id, number)
        state = build["attributes"]["processingState"] if build else "not visible yet"
        print(f"Build {number}: {state}")
        if state == "VALID":
            break
        if state in ("FAILED", "INVALID"):
            fail(f"Apple refused build {number} ({state}): see the email App Store Connect sent.")
        time.sleep(30)
    if not build or state != "VALID":
        fail(f"Build {number} is still processing after an hour: it will appear in TestFlight by itself.")

    # An internal group that gets every build, so the next ones need nothing.
    status, payload = call("GET", f"/apps/{app_id}/betaGroups?fields[betaGroups]=name,isInternalGroup,hasAccessToAllBuilds&limit=50")
    if status != 200:
        fail(f"App Store Connect answered {status}: {errors(payload)}")
    groups = [g for g in payload.get("data", []) if g["attributes"].get("isInternalGroup")]
    if groups:
        group = groups[0]
    else:
        status, created = call(
            "POST",
            "/betaGroups",
            {
                "data": {
                    "type": "betaGroups",
                    "attributes": {"name": "PRIXIO", "isInternalGroup": True, "hasAccessToAllBuilds": True},
                    "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
                }
            },
        )
        if status != 201:
            fail(f"The internal TestFlight group could not be created ({status}: {errors(created)}).")
        group = created["data"]
        print("Internal group PRIXIO created.")
    name = group["attributes"]["name"]
    if not group["attributes"].get("hasAccessToAllBuilds"):
        status, added = call(
            "POST",
            f"/betaGroups/{group['id']}/relationships/builds",
            {"data": [{"type": "builds", "id": build["id"]}]},
        )
        if status not in (204, 409):
            print(f"::warning::Build {number} could not be added to {name} ({status}: {errors(added)}).")

    # Every member of the team becomes an internal tester (their address is never
    # written in the logs).
    status, users = call("GET", "/users?fields[users]=username,firstName,lastName&limit=100")
    added = 0
    if status == 200:
        for user in users.get("data", []):
            attributes = user["attributes"]
            status, result = call(
                "POST",
                "/betaTesters",
                {
                    "data": {
                        "type": "betaTesters",
                        "attributes": {
                            "email": attributes["username"],
                            "firstName": attributes.get("firstName") or "",
                            "lastName": attributes.get("lastName") or "",
                        },
                        "relationships": {"betaGroups": {"data": [{"type": "betaGroups", "id": group["id"]}]}},
                    }
                },
            )
            if status in (201, 409):
                added += 1
            else:
                print(f"::warning::A team member could not be added to {name} ({status}: {errors(result)}).")
    else:
        print(f"::warning::The team members could not be listed ({status}: {errors(users)}): add yourself in TestFlight → {name}.")

    print(f"Build {number} is in TestFlight, group {name}, {added} tester(s).")
    print(f"::notice title=TestFlight::Build {number} is ready: open the TestFlight app on your iPhone.")
    summary(
        [
            "### TestFlight",
            "",
            f"Build **{number}** is processed and available to the internal group **{name}** ({added} tester(s)).",
            "",
            "On the iPhone: install the TestFlight app, sign in with the App Store Connect account, then open PRIXIO.",
        ]
    )


if __name__ == "__main__":
    commands = {"key": key, "app": app, "testers": testers}
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command not in commands:
        fail(f"usage: testflight.py {'|'.join(commands)}")
    commands[command]()
