#!/bin/bash
# Builds the place and saves it as a new version WITHOUT publishing it, so
# live servers keep running the current game. Prints the version number,
# for tools/cloud_run.sh (VERSION=n).
set -e
cd "$(dirname "$0")/.."
rojo build -o CodAlmighty.rbxlx >/dev/null
curl -s -X POST "https://apis.roblox.com/universes/v1/1276667230/places/3656244821/versions?versionType=Saved" \
  -H "Content-Type: application/xml" --data-binary @CodAlmighty.rbxlx | python3 -c 'import sys,json;print(json.load(sys.stdin)["versionNumber"])'
