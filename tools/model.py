# model
import base64
import json
import os
import sys

FACES = ("north", "east", "south", "west", "up", "down")

src, mod = sys.argv[1], sys.argv[2]
model = json.load(open(src))
elements = {e["uuid"]: e for e in model["elements"]}
groups = {g["uuid"]: g for g in model["groups"]}

# texture
texture = model["textures"][0]
png = base64.b64decode(texture["source"].split(",", 1)[1])
os.makedirs(os.path.join(mod, "assets/trader"), exist_ok=True)
with open(os.path.join(mod, "assets/trader/trader.png"), "wb") as f:
    f.write(png)

bones, cubes = [], []

def num(v):
    if v == int(v):
        return str(int(v))
    return ("%.5f" % v).rstrip("0").rstrip(".")

def arr(values):
    return "{" + ",".join(num(x) for x in values) + "}"

def walk(node, parent):
    if isinstance(node, str):
        e = elements[node]
        inflate = e.get("inflate", 0) or 0
        start = [e["from"][i] - inflate for i in range(3)]
        end = [e["to"][i] + inflate for i in range(3)]
        uvs = []
        for name in FACES:
            face = e["faces"][name]
            uvs.append(face["uv"] if face.get("texture") is not None else None)
        cubes.append(dict(
            bone=parent,
            name=e["name"],
            f=start,
            t=end,
            origin=e.get("origin", [0, 0, 0]),
            rot=e.get("rotation", [0, 0, 0]),
            uv=uvs,
        ))
    else:
        g = groups[node["uuid"]]
        bones.append(dict(
            name=g["name"],
            parent=parent,
            pivot=g.get("origin", [0, 0, 0]),
            rot=g.get("rotation", [0, 0, 0]),
        ))
        index = len(bones)
        for child in node["children"]:
            walk(child, index)

for node in model["outliner"]:
    walk(node, 0)

out = [
    "-- AUTO-GENERATED: tools/model.py --",
    "return {",
    "    tex_w = %d, tex_h = %d," % (model["resolution"]["width"], model["resolution"]["height"]),
    "    bones = {",
]
for b in bones:
    out.append('        { name = "%s", parent = %d, pivot = %s, rot = %s },' % (
        b["name"], b["parent"], arr(b["pivot"]), arr(b["rot"])))
out.append("    },")
out.append("    cubes = {")
for c in cubes:
    uvs = ",".join(arr(u) if u else "false" for u in c["uv"])
    out.append('        { bone = %d, name = "%s", from = %s, to = %s, origin = %s, rot = %s, uv = {%s} },' % (
        c["bone"], c["name"], arr(c["f"]), arr(c["t"]), arr(c["origin"]), arr(c["rot"]), uvs))
out.append("    }")
out.append("}")

os.makedirs(os.path.join(mod, "lib"), exist_ok=True)
with open(os.path.join(mod, "lib/trader_model.lua"), "w") as f:
    f.write("\n".join(out) + "\n")
print("bones", len(bones), "cubes", len(cubes))
