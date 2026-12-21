"""Uploads the game's PNGs (as Image assets) and OGGs (as Audio) to Roblox and records their IDs.

Uses Open Cloud (the API key is added by the network as x-api-key).
Already-uploaded files are skipped, so it is safe to run again.
Run: python3 tools/upload_images.py art/image_ids.json art/textures/*.png art/upgrades/*.png ...
"""
import json
import os
import subprocess
import sys
import time

CREATOR = "1203569562"
API = "https://apis.roblox.com/assets/v1"


def curl(args):
    out = subprocess.run(["curl", "-s", *args], capture_output=True, text=True, check=True).stdout
    return json.loads(out)


def key_for(path):
    folder = os.path.basename(os.path.dirname(path))
    return folder + "/" + os.path.splitext(os.path.basename(path))[0]


def upload(path):
    key = key_for(path)
    audio = path.endswith(".ogg")
    request = {
        "assetType": "Audio" if audio else "Image",
        "displayName": "Cod Almighty " + key.replace("/", " ").replace("_", " "),
        "description": "Original sound for Cod Almighty." if audio else "Original art for Cod Almighty.",
        "creationContext": {"creator": {"userId": CREATOR}},
    }
    op = curl(["-X", "POST", API + "/assets", "--form-string", "request=" + json.dumps(request), "--form", "fileContent=@" + path + ";type=" + ("audio/ogg" if audio else "image/png")])
    if "path" not in op:
        raise RuntimeError(f"{key}: {op}")
    for _ in range(30):
        if op.get("done"):
            break
        time.sleep(2)
        op = curl([API + "/" + op["path"]])
    resp = op.get("response") or {}
    if not resp.get("assetId"):
        raise RuntimeError(f"{key}: {op}")
    return resp["assetId"], (resp.get("moderationResult") or {}).get("moderationState")


def main():
    out_path, files = sys.argv[1], sys.argv[2:]
    ids = json.load(open(out_path)) if os.path.exists(out_path) else {}
    for path in files:
        key = key_for(path)
        if key in ids:
            continue
        asset_id, state = upload(path)
        ids[key] = int(asset_id)
        print(key, asset_id, state, flush=True)
        with open(out_path, "w") as f:
            json.dump(ids, f, indent=1, sort_keys=True)
        time.sleep(1)


main()
