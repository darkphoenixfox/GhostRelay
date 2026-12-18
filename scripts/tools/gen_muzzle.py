"""Muzzle flash sprites (D-315), made from fractal noise like the particle
sprites (gen_particles.py), so no two shots look alike.

  muzzle_side.png: a 2 x 2 sheet of the flame seen from the side, a plume of
    burning gas bursting out of the barrel: the muzzle at the cell's left
    middle, the shot going right. A thin white-hot jet near the barrel, a
    ragged billow of yellow and orange fire around and beyond it.
  muzzle_front.png: a 2 x 2 sheet of the flash seen down the barrel: a hot
    core with uneven, flickering prongs.

Colour is baked in (premultiplied for additive blending: black is nothing).

  python scripts/tools/gen_muzzle.py
"""
import os
import numpy as np
from PIL import Image

from gen_particles import noise

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "fx")
W, H = 512, 256


def fire(t):
    """Heat 0..1+ to colour: dark red, orange, yellow, white-hot."""
    stops = np.array([[0.0, 0.0, 0.0], [0.55, 0.12, 0.02], [1.0, 0.45, 0.08], [1.0, 0.78, 0.35], [1.0, 0.95, 0.8], [1.0, 1.0, 1.0]], np.float32)
    x = np.clip(t, 0, 1) * (len(stops) - 1)
    i = np.minimum(x.astype(int), len(stops) - 2)
    f = (x - i)[..., None]
    return stops[i] * (1 - f) + stops[i + 1] * f


def side(rng):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    x = xx / W                     # 0 at the muzzle .. 1 at the far end
    y = (yy - H / 2) / (H / 2)     # -1 .. 1 across
    n1 = noise(rng, W, 5, 3)[:H] - 0.5
    n2 = noise(rng, W, 6, 6)[:H]
    # The billow: swells quickly out of the barrel, widest about 40 % along,
    # then frays; its outline wavers.
    reach = rng.uniform(0.75, 0.95)
    u = x / reach
    r = 0.95 * np.clip(u, 0, None) ** 0.55 * np.clip(1.0 - u, 0, None) ** 0.75 + 0.1
    edge = noise(rng, W, 6, 8)[:H] - 0.5
    r = r * (1.0 + 0.6 * n1 + 0.5 * edge)   # tongues of fire at the edge
    yw = y + n1 * 0.35 * u
    body = np.clip(1.0 - (yw / np.maximum(r, 1e-3)) ** 2, 0, 1) ** 0.8
    body *= np.clip(x / 0.04, 0, 1) * np.clip((1.0 - u) / 0.2, 0, 1)   # from the muzzle to its reach
    heat = body * (0.45 + 0.9 * n2) * (1.0 - 0.55 * u)
    # The jet: a narrow white-hot cone straight out of the barrel.
    jr = 0.16 * (1.0 - np.clip(x / 0.45, 0, 1)) + 0.02
    jet = np.clip(1.0 - (y / jr) ** 2, 0, 1) * np.clip(1.0 - x / 0.45, 0, 1) ** 0.7
    heat = np.maximum(heat, jet * 1.25)
    heat = np.clip(heat - 0.12, 0, None) / 0.88
    col = fire(heat * 1.05)
    a = np.clip(heat * 1.6, 0, 1)
    return col * a[..., None], a


def front(rng, c=256):
    yy, xx = np.mgrid[0:c, 0:c].astype(np.float32) / c - 0.5
    r = np.sqrt(xx * xx + yy * yy) * 2.0
    ang = np.arctan2(yy, xx)
    k = rng.integers(4, 7)
    off = rng.uniform(0, 2 * np.pi)
    lens = rng.uniform(0.45, 1.0, k)
    # Prongs: k uneven petals of fire around a hot core.
    petal = np.zeros_like(r)
    for j in range(k):
        a = off + 2 * np.pi * j / k + rng.uniform(-0.25, 0.25)
        d = np.angle(np.exp(1j * (ang - a)))
        width = 0.32 * (1.0 - r / lens[j]) + 0.02
        petal = np.maximum(petal, np.clip(1.0 - (d / np.maximum(width, 1e-3)) ** 2, 0, 1) * np.clip(1.0 - r / lens[j], 0, 1))
    n = noise(rng, c, 6, 5)
    core = np.clip(1.0 - r / 0.3, 0, 1) ** 1.2
    heat = np.maximum(petal * (0.55 + 0.7 * n), core * 1.3)
    heat = np.clip(heat - 0.08, 0, None)
    col = fire(heat)
    a = np.clip(heat * 1.5, 0, 1)
    return col * a[..., None], a


def sheet(cells, w, h):
    out = np.zeros((h * 2, w * 2, 4), np.float32)
    for i, (rgb, a) in enumerate(cells):
        y, x = (i // 2) * h, (i % 2) * w
        out[y:y + h, x:x + w, :3] = rgb
        out[y:y + h, x:x + w, 3] = a
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA")


def main():
    rng = np.random.default_rng(315)
    sheet([side(rng) for _ in range(4)], W, H).save(os.path.join(OUT, "muzzle_side.png"))
    sheet([front(rng) for _ in range(4)], 256, 256).save(os.path.join(OUT, "muzzle_front.png"))
    print("wrote muzzle_side.png, muzzle_front.png")


if __name__ == "__main__":
    main()
