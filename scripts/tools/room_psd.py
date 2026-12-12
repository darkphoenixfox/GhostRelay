"""Layered PSDs of the room backgrounds, for painting (D-032).

  python scripts/tools/room_psd.py make  assets/rooms/<room>   # after build_room.py (it runs this)
  python scripts/tools/room_psd.py paint [assets/rooms/<room>] # edited PSDs -> cam_<cam>_paint.png

`make` writes assets/source/rooms/<room>/cam_<cam>.psd from the greybox render
and the builder's per-pixel object data (cam_<cam>_layers.npz). Layers, bottom
to top:

  background   the whole render: paint the room here
  occluders    a group, one layer per prop and wall, far to near, cut out of
               the render (anti-aliased edges). Characters can pass behind
               these: keep each one's outline where it is
  glass        (views with see-through glass, D-042) a hidden layer, white
               where the picture shows glass that characters behind can be
               seen through (blurred). Never part of the picture: repaint it
               to match your painted glass, and `paint` makes it the game's
               glass mask (cam_<cam>_glass.png)
  reference    a hidden group: "walkable floor" (red) and "depth" (near is
               bright). Never part of the picture

An edited PSD is never overwritten: a rebuilt one goes to cam_<cam>.rebuilt.psd.

`paint` flattens every PSD saved since `make` wrote it (its visible layers;
the reference group stays hidden) into the game's cam_<cam>_paint.png.
scripts/run.ps1 runs it before every start.

Needs psd-tools (pip install psd-tools).
"""
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image
from psd_tools import PSDImage

NONE = 255
GLASS = "glass"   # the layer whose alpha (or brightness, if opaque) is the see-through mask
SKIP = ("floor", "ceiling")   # never in front of anyone: they stay in the background


def source_dir(room_dir):
    rid = os.path.basename(os.path.normpath(room_dir))
    return os.path.join(room_dir, "..", "..", "source", "rooms", rid)


def stamps(src):
    p = os.path.join(src, "psd_made.json")
    if os.path.exists(p):
        with open(p, encoding="utf-8") as fh:
            return json.load(fh)
    return {}


def save_stamps(src, st):
    with open(os.path.join(src, "psd_made.json"), "w", encoding="utf-8") as fh:
        json.dump(st, fh, indent=1)


def digest(path):
    with open(path, "rb") as fh:
        return hashlib.md5(fh.read()).hexdigest()


def edited(path, st):
    """True when the PSD is not the one `make` wrote (by content: a fresh
    checkout changes file dates, never contents)."""
    return os.path.exists(path) and digest(path) != st.get(os.path.basename(path))


def make(room_dir):
    src = source_dir(room_dir)
    with open(os.path.join(src, "objects.json"), encoding="utf-8") as fh:
        names = json.load(fh)
    with open(os.path.join(room_dir, "room.json"), encoding="utf-8") as fh:
        room = json.load(fh)
    st = stamps(src)
    for cam in room["cameras"]:
        cid = cam["id"]
        data = np.load(os.path.join(src, "cam_%s_layers.npz" % cid))
        ids, depth, walk = data["ids"], data["depth"], data["walk"]
        render = np.asarray(Image.open(os.path.join(room_dir, "cam_%s.png" % cid)).convert("RGB"))
        h, w = ids.shape
        # Coverage per object: 1 where the pixel shows it, sub-pixel share on edges.
        cover = {}
        for k in np.unique(ids):
            if k != NONE:
                cover[int(k)] = (ids == k).astype(np.float32)
        ej, ei = data["edge"][:, 0], data["edge"][:, 1]
        for k in cover:
            cover[k][ej, ei] = (data["sub_ids"] == k).sum(axis=1) / 4.0
        psd = PSDImage.new("RGB", (w, h))
        psd.create_pixel_layer_from_array(np.dstack([render, np.full((h, w), 255, np.uint8)]), name="background")
        occ = psd.create_group(name="occluders")
        # Far to near, so nearer objects sit on top.
        order = sorted((k for k in cover if names[k] not in SKIP and cover[k].any()),
                       key=lambda k: -float(np.median(depth[ids == k])) if (ids == k).any() else 0.0)
        for k in order:
            a = np.round(cover[k] * 255).astype(np.uint8)
            ys, xs = np.nonzero(a)
            t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            occ.create_pixel_layer_from_array(np.dstack([render[t:b, l:r], a[t:b, l:r]]), name=names[k], top=int(t), left=int(l))
        gpath = os.path.join(room_dir, "cam_%s_glass.png" % cid)
        if os.path.exists(gpath):
            gm = np.asarray(Image.open(gpath).convert("L"))
            cyan = np.zeros((h, w, 4), np.uint8)
            cyan[..., 0:3] = 255
            cyan[..., 3] = gm
            gl = psd.create_pixel_layer_from_array(cyan, name=GLASS)
            gl.visible = False
        ref = psd.create_group(name="reference")
        red = np.zeros((h, w, 4), np.uint8)
        red[..., 0] = 255
        red[..., 3] = np.where(walk, 110, 0)
        ref.create_pixel_layer_from_array(red, name="walkable floor")
        near = np.clip(1.0 - depth / max(float(np.percentile(depth[ids != NONE], 99)), 0.01), 0.0, 1.0)
        g = np.round(near * 255).astype(np.uint8)
        ref.create_pixel_layer_from_array(np.dstack([g, g, g, np.full((h, w), 255, np.uint8)]), name="depth")
        ref.visible = False
        out = os.path.join(src, "cam_%s.psd" % cid)
        if edited(out, st):
            out = os.path.join(src, "cam_%s.rebuilt.psd" % cid)
            print("cam_%s.psd has your edits: the new one is %s" % (cid, out))
        psd.save(out)
        st[os.path.basename(out)] = digest(out)
        print("wrote", out, "layers:", ", ".join(names[k] for k in order))
    save_stamps(src, st)


def paint(room_dir):
    src = source_dir(room_dir)
    if not os.path.isdir(src):
        return
    st = stamps(src)
    for f in sorted(os.listdir(src)):
        if not (f.startswith("cam_") and f.endswith(".psd")) or f.endswith(".rebuilt.psd"):
            continue
        path = os.path.join(src, f)
        out = os.path.join(room_dir, f[:-4] + "_paint.png")
        if not edited(path, st):
            continue
        if os.path.exists(out) and os.path.getmtime(out) >= os.path.getmtime(path):
            continue
        psd = PSDImage.open(path)
        img = psd.composite()
        img.convert("RGB").save(out)
        print("painted background:", out)
        _export_glass(psd, os.path.join(room_dir, f[:-4] + "_glass.png"))


def _export_glass(psd, out):
    """The PSD's glass layer (hidden or not) -> the game's glass mask (D-042)."""
    layer = next((l for l in psd.descendants() if l.name.lower() == GLASS and not l.is_group()), None)
    if layer is None:
        return
    a = layer.numpy()   # h, w, channels in 0..1, the layer's own bounds
    if a.shape[2] == 4 and a[..., 3].min() < 1.0:
        v = a[..., 3] * a[..., :3].mean(axis=2)   # transparent = no glass
    else:
        v = a[..., :3].mean(axis=2)                # opaque: black = no glass
    full = np.zeros((psd.height, psd.width), np.float32)
    t, l = max(layer.top, 0), max(layer.left, 0)
    b, r = min(layer.top + v.shape[0], psd.height), min(layer.left + v.shape[1], psd.width)
    full[t:b, l:r] = v[t - layer.top:b - layer.top, l - layer.left:r - layer.left]
    Image.fromarray(np.round(full * 255).astype(np.uint8)).convert("RGB").save(out)
    print("glass mask:", out)


def main():
    mode = sys.argv[1]
    rooms = sys.argv[2:]
    if not rooms:
        base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "rooms")
        rooms = [os.path.join(base, d) for d in sorted(os.listdir(base))]
    for r in rooms:
        (make if mode == "make" else paint)(os.path.abspath(r))


if __name__ == "__main__":
    main()
