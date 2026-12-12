"""Adapt vinish.dev's CC BY 4.0 vehicles to Puerto Cobre without rebaking materials."""
import json
import struct
import sys
from pathlib import Path
from urllib.request import urlopen

TARGET = Path(__file__).resolve().parents[1] / "assets/vehicles"
MODELS = {
    "grand-tourer": ("BAHÍA GT", (1.97, 1.33, 4.85), .358, 1580, 34, 17),
    "muscle-coupe": ("BRASA V8", (1.99, 1.37, 4.92), .355, 1700, 33, 18),
    "boxy-off-roader": ("SIERRA 4X4", (2.00, 2.2, 4.93), .405, 2150, 26, 13),
}


def convert(name, data):
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    binary = data[20 + size:]
    nodes = doc["nodes"]
    body = nodes[0]
    body.pop("children")
    body["rotation"] = [0, 1, 0, 0]
    children = [0]
    for idx, label in enumerate(("FrontLeft", "FrontRight", "BackLeft", "BackRight"), 1):
        wheel = nodes[idx]
        x, y, z = wheel.pop("translation")
        wheel["name"] = "Wheel" + label
        # El pivote gira en Y y el neumático rueda alrededor de la X local.
        if "rotation" in wheel:
            wheel.pop("rotation")
        else:
            wheel["rotation"] = [0, 1, 0, 0]
        children.append(len(nodes))
        nodes.append({"name": label, "translation": [-x, y, -z], "children": [idx]})
    body["children"] = list(range(5, len(nodes) - 4))
    parts = doc["meshes"][0]["primitives"]
    lamps = [p for p in parts if doc["materials"][p["material"]]["name"] == "Lens_Red"]
    doc["meshes"][0]["primitives"] = [p for p in parts if p not in lamps]
    doc["meshes"].append({"name": "BrakeLens", "primitives": lamps})
    body["children"].append(len(nodes))
    nodes.append({"name": "Piloto trasero", "mesh": len(doc["meshes"]) - 1})
    doc["scene"] = 0
    doc["scenes"][0]["nodes"] = children
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    glb = struct.pack("<4sIII4s", b"glTF", 2, 20 + len(header) + len(binary), len(header), b"JSON")
    (TARGET / (name + ".glb")).write_bytes(glb + header + binary)
    title, dims, radius, mass, speed, acceleration = MODELS[name]
    (TARGET / (name + ".tres")).write_text(f'''[gd_resource type="Resource" script_class="VehicleDefinition" format=3]

[ext_resource type="Script" path="res://scripts/vehicle_definition.gd" id="1"]
[ext_resource type="PackedScene" path="res://assets/vehicles/{name}.glb" id="2"]

[resource]
script = ExtResource("1")
title = "{title}"
mass_kg = {mass}.0
model = ExtResource("2")
collision_size = Vector3{dims}
wheel_radius = {radius}
top_speed = {speed}.0
acceleration = {acceleration}.0
''', encoding="utf-8", newline="\n")


if __name__ == "__main__":
    for slug in MODELS:
        if len(sys.argv) > 1:
            source = (Path(sys.argv[1]) / (slug + ".glb")).read_bytes()
        else:
            with urlopen(f"https://models.vinish.dev/realistic-cars/{slug}.glb", timeout=45) as response:
                source = response.read()
        convert(slug, source)
