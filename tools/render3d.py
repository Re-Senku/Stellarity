# render3d
import sys

import numpy as np
from lupa import LuaRuntime
from PIL import Image

mod, out_path = sys.argv[1], sys.argv[2]
yaw, t = float(sys.argv[3]), float(sys.argv[4])
SIZE = 512

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(f'package.path = "{mod}/?.lua;" .. package.path')
lua.execute("Stellarity = {}")
R3D = lua.eval(f'dofile("{mod}/lib/render3d.lua")')
model = lua.eval(f'dofile("{mod}/lib/trader_model.lua")')

inst = R3D.new(model, lua.table_from({"yaw": yaw, "size": SIZE}))
inst.idle(inst, t)
count = inst.build(inst)

tex = np.array(Image.open(f"{mod}/assets/trader/trader.png").convert("RGBA")).astype(float)
tex_h, tex_w = tex.shape[:2]
img = np.zeros((SIZE, SIZE, 4))
verts = inst.verts
V = [(verts[i][1], verts[i][2], verts[i][3], verts[i][4], verts[i][5]) for i in range(1, count + 1)]

def draw_triangle(a, b, c):
    xs = [a[0], b[0], c[0]]
    ys = [a[1], b[1], c[1]]
    x0, x1 = max(int(min(xs)), 0), min(int(max(xs)) + 1, SIZE - 1)
    y0, y1 = max(int(min(ys)), 0), min(int(max(ys)) + 1, SIZE - 1)
    if x1 <= x0 or y1 <= y0:
        return
    X, Y = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
    d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(d) < 1e-9:
        return
    w1 = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d
    w2 = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d
    w3 = 1 - w1 - w2
    inside = (w1 >= -1e-6) & (w2 >= -1e-6) & (w3 >= -1e-6)
    u = w1 * a[2] + w2 * b[2] + w3 * c[2]
    v = w1 * a[3] + w2 * b[3] + w3 * c[3]
    tx = np.clip((u * tex_w).astype(int), 0, tex_w - 1)
    ty = np.clip((v * tex_h).astype(int), 0, tex_h - 1)
    colour = tex[ty, tx].copy()
    colour[..., :3] *= a[4]
    region = img[y0:y1 + 1, x0:x1 + 1]
    visible = inside & (colour[..., 3] > 127)
    region[visible] = colour[visible]

for i in range(0, count, 3):
    draw_triangle(V[i], V[i + 1], V[i + 2])

background = Image.new("RGBA", (SIZE, SIZE), (60, 90, 120, 255))
background.alpha_composite(Image.fromarray(img.astype("uint8"), "RGBA"))
background.save(out_path)
print("verts", count, "faces", count // 6)
