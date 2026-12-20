#!/bin/bash
# Lays out the real interface on Roblox servers at every test screen size and
# saves the measurements to $DIR/<name>.json (then tools/ui_render.cjs draws them).
# usage: VERSION=n tools/ui_test.sh outDir
# Insets copy what Roblox keeps clear: its top bar (58), phone notches and
# the home bar. Phones are tested in portrait and landscape.
DIR=${1:-/tmp/ui}; mkdir -p "$DIR"
cd "$(dirname "$0")/.."
SCREENS=(
  "desktop-1080|1920|1080|58|0|0|0|false"
  "desktop-1440|2560|1440|58|0|0|0|false"
  "laptop-768|1366|768|58|0|0|0|false"
  "small-1024x768|1024|768|58|0|0|0|false"
  "ipad-portrait|820|1180|58|20|0|0|true"
  "phone-portrait|390|844|100|34|0|0|true"
  "phone-landscape|844|390|58|21|47|47|true"
  "small-phone-landscape|740|340|58|21|40|40|true"
)
for s in "${SCREENS[@]}"; do
  IFS='|' read -r name w h top bottom left right touch <<< "$s"
  f="$DIR/$name.luau"
  echo "SCREEN = { name = \"$name\", w = $w, h = $h, top = $top, bottom = $bottom, left = $left, right = $right, touch = $touch }" > "$f"
  cat tests/cloud/ui_layout.luau >> "$f"
  (OUT="$DIR/$name.json" tools/cloud_run.sh "$f" 200 > "$DIR/$name.log" 2>&1; echo "$name: $(grep -m1 STATE "$DIR/$name.log")") &
  sleep 2
  # Roblox allows only a few runs at once
  while [ "$(jobs -rp | wc -l)" -ge 4 ]; do sleep 2; done
done
wait
