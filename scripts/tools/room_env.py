"""A fake environment map for each room, from its cameras' paintings (D-160).

    python scripts/tools/room_env.py            # every room whose paintings are newer than its map
    python scripts/tools/room_env.py lz_hall --force

Writes assets/rooms/<id>/env.png: the room as seen all round, 512 x 256
(longitude across, the ceiling at the top). Each camera's picture (its painting,
else its render) is laid where that camera looks, as if the walls were far
away, and SPREAD times wider than it saw (it is a fake: the colours and lights
of the room in roughly the right directions); where several cameras see the same way they are mixed, and what no
camera sees is filled from what is around it. The whole is blurred: it is for
soft reflections (the shine on the player's latex), never looked at directly.
u = 0.5 is the room's -z, as the shader that reads it expects (latex_env.gdshader).
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ROOMS = os.path.join(ROOT, "assets", "rooms")
W, H = 512, 256
ASPECT = 16.0 / 9.0
BLUR = 2.0          # px: the finished map's softness
SPREAD = 2.2        # each picture is laid this much wider than its camera saw: more of the room all round, less flat fill
FILL_BLUR = 40.0    # px: how far colour spreads into what no camera sees


def picture(room, cam):
    for name in ("cam_%s_paint.png" % cam, "cam_%s.png" % cam):
        p = os.path.join(ROOMS, room, name)
        if os.path.exists(p):
            return p
    return None


def build(room):
    data = json.load(open(os.path.join(ROOMS, room, "room.json"), encoding="utf-8"))
    u = (np.arange(W) + 0.5) / W
    v = (np.arange(H) + 0.5) / H
    theta = (u[None, :] - 0.5) * 2.0 * math.pi
    phi = v[:, None] * math.pi
    d = np.stack([np.sin(phi) * np.sin(theta), np.cos(phi) * np.ones_like(theta), -np.sin(phi) * np.cos(theta)], axis=-1)
    acc = np.zeros((H, W, 3))
    wt = np.zeros((H, W))
    used = 0
    for c in data.get("cameras", []):
        path = picture(room, c["id"])
        if path is None:
            continue
        img = np.asarray(Image.open(path).convert("RGB").resize((640, 360), Image.LANCZOS), dtype=np.float64) / 255.0
        pos, look = np.array(c["pos"], dtype=np.float64), np.array(c["look"], dtype=np.float64)
        f = look - pos
        f /= np.linalg.norm(f)
        right = np.cross(f, [0.0, 1.0, 0.0])
        right /= np.linalg.norm(right)
        up = np.cross(right, f)
        z = d @ f
        th = math.tan(math.radians(c.get("fov", 56)) / 2.0) * SPREAD   # the fov is the picture's height
        with np.errstate(divide="ignore", invalid="ignore"):
            px = (d @ right) / z / (th * ASPECT)
            py = (d @ up) / z / th
        ok = (z > 0.05) & (np.abs(px) < 1.0) & (np.abs(py) < 1.0)
        edge = np.clip(np.minimum(1.0 - np.abs(px), 1.0 - np.abs(py)) * 4.0, 0.0, 1.0)   # feathered at the picture's edge
        w = np.where(ok, edge, 0.0)
        ix = np.clip(((px + 1.0) * 0.5 * 640).astype(np.int64, copy=False), 0, 639, where=ok, out=np.zeros_like(px, dtype=np.int64))
        iy = np.clip(((1.0 - py) * 0.5 * 360).astype(np.int64, copy=False), 0, 359, where=ok, out=np.zeros_like(py, dtype=np.int64))
        acc += img[iy, ix] * w[..., None]
        wt += w
        used += 1
    if used == 0:
        return None

    def blur(a, r):
        im = Image.fromarray(np.clip(a * 255.0, 0, 255).astype(np.uint8))
        # (the map wraps round: blur a copy three wide and keep the middle)
        wide = Image.new(im.mode, (W * 3, H))
        for i in range(3):
            wide.paste(im, (W * i, 0))
        return np.asarray(wide.filter(ImageFilter.GaussianBlur(r)).crop((W, 0, W * 2, H)), dtype=np.float64) / 255.0

    # If all cameras face one wall, reflect that view around the unseen
    # sides. Keep actual observations wherever a camera covers the room.
    sparse = np.count_nonzero(wt.max(axis=0)) < W * 0.65
    if sparse:
        source, weights = acc.copy(), wt.copy()
        for offset in (W // 2, W // 4, -W // 4):
            w = (1.0 - np.clip(wt, 0.0, 1.0))
            acc += np.roll(source, offset, axis=1) * w[..., None]
            wt += np.roll(weights, offset, axis=1) * w
    seen = np.clip(wt, 0.0, 1.0)
    colour = acc / np.maximum(wt, 1e-6)[..., None]
    spread = blur(colour * seen[..., None], FILL_BLUR) / np.maximum(blur(seen, FILL_BLUR), 1e-3)[..., None]
    mean = (colour * seen[..., None]).sum(axis=(0, 1)) / max(seen.sum(), 1e-6)
    far = np.clip(blur(seen, FILL_BLUR) * 6.0, 0.0, 1.0)[..., None]   # far from every picture: the room's average colour
    fill = spread * far + mean * (1.0 - far)
    out = colour * seen[..., None] + fill * (1.0 - seen[..., None])
    if sparse:
        # Extend each wall's upper and lower colours toward the poles
        # instead of washing the reflection out with a single average.
        for x in range(W):
            rows = np.flatnonzero(seen[:, x] > 0.35)
            if rows.size:
                sample = np.rint(H / 2 + (np.arange(H) - H / 2) * 0.57).astype(int)
                out[:, x] = colour[np.clip(sample, rows[0], rows[-1]), x]
        pole = np.clip((np.abs(v - 0.5) - 0.18) * 5, 0, 1)[:, None, None]
        out = out * (1 - pole) + out.mean(axis=1, keepdims=True) * pole
    out = blur(out, BLUR)
    path = os.path.join(ROOMS, room, "env.png")
    Image.fromarray(np.clip(out * 255.0, 0, 255).astype(np.uint8)).save(path)
    return path, used


def stale(room):
    env = os.path.join(ROOMS, room, "env.png")
    if not os.path.exists(env):
        return True
    t = os.path.getmtime(env)
    folder = os.path.join(ROOMS, room)
    return any(os.path.getmtime(os.path.join(folder, f)) > t for f in os.listdir(folder)
               if f == "room.json" or (f.startswith("cam_") and f.endswith(".png") and "_depth" not in f and "_reflect" not in f and "_glass" not in f))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    force = "--force" in sys.argv
    rooms = args or sorted(r for r in os.listdir(ROOMS) if os.path.exists(os.path.join(ROOMS, r, "room.json")))
    for room in rooms:
        if not force and not stale(room):
            continue
        r = build(room)
        print("%s: %s" % (room, "no camera pictures" if r is None else "env.png from %d cameras" % r[1]))


main()
