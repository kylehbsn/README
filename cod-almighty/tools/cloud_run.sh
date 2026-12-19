#!/bin/bash
# Runs a Luau script inside a real Roblox server for the live place (Open Cloud
# Luau execution; the API key is added by the network as x-api-key).
# Needs the key permission luau-execution-sessions read + write.
# usage: tools/cloud_run.sh script.luau [timeoutSeconds]  -> prints state, output, error, logs
U=1276667230; P=3656244821
body=$(python3 -c 'import json,sys;print(json.dumps({"script":open(sys.argv[1]).read(),"timeout":sys.argv[2]+"s"}))' "$1" "${2:-120}")
r=$(curl -s -X POST "https://apis.roblox.com/cloud/v2/universes/$U/places/$P/luau-execution-session-tasks" -H 'Content-Type: application/json' -d "$body")
path=$(echo "$r" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("path",""))' 2>/dev/null)
if [ -z "$path" ]; then echo "START FAILED: $r"; exit 1; fi
for i in $(seq 1 120); do
  sleep 3
  t=$(curl -s "https://apis.roblox.com/cloud/v2/$path")
  st=$(echo "$t" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("state",""))')
  case $st in COMPLETE|FAILED|CANCELLED) break;; esac
done
echo "$t" | python3 -c 'import sys,json;d=json.load(sys.stdin);print("STATE",d.get("state"));print("OUTPUT",json.dumps(d.get("output"))[:6000]);print("ERROR",d.get("error"))'
curl -s "https://apis.roblox.com/cloud/v2/$path/logs" | python3 -c '
import sys,json
d=json.load(sys.stdin)
for l in d.get("luauExecutionSessionTaskLogs",[]):
  for m in l.get("messages",[]): print("LOG",m[:400])
  for m in l.get("structuredMessages",[]): print("LOG",m.get("messageType"),m.get("message","")[:400])
' 2>/dev/null | head -150
