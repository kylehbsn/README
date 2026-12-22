"""Writes MaterialService into default.project.json: one MaterialVariant per
PBR set from tools/make_pbr.py (using the uploaded IDs in art/image_ids.json),
and the overrides that make each base material use ours everywhere.

Run after uploading: python3 tools/pbr_project.py
"""
import json

IDS = json.load(open("art/image_ids.json"))

# name, base material, map set, studs per tile, pattern, replaces the base everywhere
VARIANTS = [
    ("CodBrick", "Brick", "brick", 5.3, "Regular", True),
    ("CodStone", "Limestone", "stone", 12, "Regular", True),
    ("CodCobble", "Cobblestone", "cobble", 8, "Regular", True),
    ("CodSlate", "Slate", "slate", 8, "Regular", True),
    ("CodClayTiles", "Slate", "clay", 8, "Regular", False),
    ("CodRender", "Plaster", "render", 10, "Organic", True),
    ("CodPaving", "Pavement", "paving", 7, "Regular", True),
    ("CodAsphalt", "Asphalt", "asphalt", 12, "Organic", True),
    ("CodGrass", "Grass", "grass", 14, "Organic", True),
    ("CodHedge", "Grass", "hedge", 6, "Organic", False),
    ("CodSand", "Sand", "sand", 16, "Organic", True),
    ("CodPlanks", "WoodPlanks", "planks", 4, "Regular", True),
    ("CodWood", "Wood", "wood", 4, "Organic", True),
    ("CodConcrete", "Concrete", "concrete", 12, "Organic", True),
    ("CodMetal", "Metal", "metal", 6, "Organic", True),
    ("CodEarth", "Ground", "earth", 12, "Organic", True),
    ("CodGranite", "Granite", "granite", 4, "Organic", True),
    ("CodCotton", "Fabric", "cotton", 1.5, "Regular", True),
    ("CodDenim", "Fabric", "denim", 1.5, "Regular", False),
]


def asset(key):
    return "rbxassetid://" + str(IDS["pbr/" + key])


service = {"$className": "MaterialService", "$properties": {"Use2022Materials": True}}
for name, base, maps, studs, pattern, replaces in VARIANTS:
    service[name] = {
        "$className": "MaterialVariant",
        "$properties": {
            "BaseMaterial": base,
            "ColorMap": asset(maps + "_color"),
            "NormalMap": asset(maps + "_normal"),
            "RoughnessMap": asset(maps + "_rough"),
            "StudsPerTile": studs,
            "MaterialPattern": pattern,
        },
    }
    if replaces:
        service["$properties"][base + "Name"] = name

project = json.load(open("default.project.json"))
project["tree"]["MaterialService"] = service
with open("default.project.json", "w") as f:
    json.dump(project, f, indent=2)
    f.write("\n")
print("MaterialService:", len(VARIANTS), "variants")
