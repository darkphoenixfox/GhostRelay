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
        img = PSDImage.open(path).composite()
        img.convert("RGB").save(out)
        print("painted background:", out)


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
