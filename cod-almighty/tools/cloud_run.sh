#!/bin/bash
# Runs a Luau script inside a real Roblox server for the live place (Open Cloud
# Luau execution; the API key is added by the network as x-api-key).
# Needs the key permission luau-execution-sessions read + write.
# usage: tools/cloud_run.sh script.luau [timeoutSeconds]  -> prints state, output, error, logs
# Set VERSION=n to run against a saved (unpublished) place version instead of
# the live one: tools/save_version.sh saves one without making it live.
# Set OUT=file to write the full JSON output there.
U=1276667230; P=3656244821
TARGET="universes/$U/places/$P"
if [ -n "$VERSION" ]; then TARGET="$TARGET/versions/$VERSION"; fi
body=$(python3 -c 'import json,sys;print(json.dumps({"script":open(sys.argv[1]).read(),"timeout":sys.argv[2]+"s"}))' "$1" "${2:-120}")
# starting can be refused when several runs are queued: try again a few times
for attempt in 1 2 3 4 5 6 7 8; do
  r=$(curl -s -X POST "https://apis.roblox.com/cloud/v2/$TARGET/luau-execution-session-tasks" -H 'Content-Type: application/json' -d "$body")
  path=$(echo "$r" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("path",""))' 2>/dev/null)
  [ -n "$path" ] && break
  sleep $((attempt * 8))
done
if [ -z "$path" ]; then echo "START FAILED: $r"; exit 1; fi
for i in $(seq 1 120); do
  sleep 3
  t=$(curl -s "https://apis.roblox.com/cloud/v2/$path")
  st=$(echo "$t" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("state",""))')
  case $st in COMPLETE|FAILED|CANCELLED) break;; esac
done
if [ -n "$OUT" ]; then echo "$t" | python3 -c 'import sys,json;d=json.load(sys.stdin);r=(d.get("output") or {}).get("results") or [""];open(sys.argv[1],"w").write(r[0] if isinstance(r[0],str) else json.dumps(r[0]))' "$OUT"; fi
echo "$t" | python3 -c 'import sys,json;d=json.load(sys.stdin);print("STATE",d.get("state"));print("OUTPUT",json.dumps(d.get("output"))[:3000]);print("ERROR",d.get("error"))'
curl -s "https://apis.roblox.com/cloud/v2/$path/logs" | python3 -c '
import sys,json
d=json.load(sys.stdin)
for l in d.get("luauExecutionSessionTaskLogs",[]):
  for m in l.get("messages",[]): print("LOG",m[:400])
  for m in l.get("structuredMessages",[]): print("LOG",m.get("messageType"),m.get("message","")[:400])
' 2>/dev/null | head -150
