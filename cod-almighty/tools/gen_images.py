"""Writes src/shared/Images.luau from art/image_ids.json (made by upload_images.py).

Run: python3 tools/gen_images.py art/image_ids.json src/shared/Images.luau
"""
import json
import sys

ids = json.load(open(sys.argv[1]))
groups = {}
for key, value in sorted(ids.items()):
    folder, name = key.split("/", 1)
    groups.setdefault(folder, {})[name] = value

lines = [
    "--!strict",
    "-- Image IDs for our own uploaded art (textures, upgrade pictures, loading screen).",
    "-- Made by tools/gen_images.py from art/image_ids.json: don't edit by hand.",
    "-- A missing name gives 0, which means \"skip it\" everywhere it's used.",
    "",
    "local Images = {}",
    "",
]
for folder in sorted(groups):
    lines.append(f"Images.{folder} = {{")
    for name, value in groups[folder].items():
        lines.append(f"\t{name} = {value},")
    lines.append("} :: { [string]: number }")
    lines.append("")
lines += [
    "-- \"rbxassetid://123\", or \"\" if we don't have that one.",
    "function Images.get(folder: { [string]: number }?, name: string): string",
    "\tlocal id = folder and folder[name]",
    "\treturn if id and id ~= 0 then \"rbxassetid://\" .. id else \"\"",
    "end",
    "",
    "return Images",
    "",
]
open(sys.argv[2], "w").write("\n".join(lines))
