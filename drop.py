#!/usr/bin/env python3
# drop.py FILE: sends a file to a patel drop link. asks for the link once and keeps it out of this repo
import json, os, re, sys, urllib.error, urllib.request

KEPT = os.path.expanduser("~/.config/rice-drop-link")


def link():
    if os.path.exists(KEPT):
        return open(KEPT).read().strip()
    while True:
        text = input("paste the drop link: ").strip().rstrip("/")
        if re.fullmatch(r"https://[^/]+/share/drop/[\w-]+", text):
            break
        print("that doesn't look like a drop link")
    with open(KEPT, "w") as f:
        os.chmod(KEPT, 0o600)
        f.write(text)
    return text


def main(path):
    base = link()
    origin = "/".join(base.split("/")[:3])

    def ask(method, where, body):
        if not isinstance(body, bytes):
            body = json.dumps(body).encode()
        req = urllib.request.Request(base + "/files" + where, body, method=method, headers={
            "Origin": origin, "X-Patel": "1", "User-Agent": "rice",
            "Content-Type": "application/octet-stream" if method == "PUT" else "application/json"})
        return json.load(urllib.request.urlopen(req, timeout=120))

    data = open(path, "rb").read()
    try:
        up = ask("POST", "", {"name": os.path.basename(path), "size": len(data)})
        for n in range(up["pieces"]):
            ask("PUT", f"/{up['id']}/{n}", data[n * up["piece"]:(n + 1) * up["piece"]])
        ask("POST", f"/{up['id']}/finish", {})
    except urllib.error.HTTPError as e:
        if e.code in (404, 410):
            os.remove(KEPT)
            sys.exit("the drop link has expired, make a new one and run this again")
        sys.exit(f"patel said no ({e.code})")
    except OSError as e:
        sys.exit(f"couldn't reach patel: {e}")


main(sys.argv[1])
