"""Particle sprites for the rooms' emitters (D-202): soft, ragged puffs of
smoke and licks of flame, made from fractal noise so that no two look alike,
and sparks: tiny white-hot dots with a soft glow (D-205).
Each file is a 2 x 2 sheet of four variants (a particle picks one), white
with the density in alpha, so a preset's colours tint them.

  python scripts/tools/gen_particles.py   # writes assets/textures/fx/smoke.png, flame.png and spark.png
"""
import os
import numpy as np
from PIL import Image

CELL = 256
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "fx")


def noise(rng, size, octaves=6, base=4):
    """Fractal value noise in 0..1: smooth blobs at several scales (tileable, by wrapping)."""
    out = np.zeros((size, size), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        n = base * 2 ** o
        g = rng.random((n + 1, n + 1)).astype(np.float32)
        g[-1, :] = g[0, :]
        g[:, -1] = g[:, 0]
        t = np.linspace(0, n, size, endpoint=False)
        i = t.astype(int)
        f = t - i
        f = f * f * (3 - 2 * f)
        a = g[i][:, i] * (1 - f)[None, :] + g[i][:, i + 1] * f[None, :]
        b = g[i + 1][:, i] * (1 - f)[None, :] + g[i + 1][:, i + 1] * f[None, :]
        out += amp * (a * (1 - f)[:, None] + b * f[:, None])
        total += amp
        amp *= 0.55
    return out / total


def smoke(rng, cell=CELL):
    yy, xx = np.mgrid[0:cell, 0:cell].astype(np.float32) / cell - 0.5
    warp = noise(rng, CELL, 4, 3) - 0.5   # a ragged, uneven edge
    r = np.sqrt(xx * xx + yy * yy) * 2.0 + warp * 0.55
    fall = np.clip(1.0 - r, 0, 1) ** 1.6
    detail = noise(rng, CELL, 6, 4)
    dens = np.clip(fall * (0.35 + 1.1 * detail) - 0.08, 0, 1)
    shade = 0.78 + 0.22 * noise(rng, CELL, 5, 4)   # volume: lighter and darker billows
    return shade, dens


def flame(rng, cell=CELL):
    yy, xx = np.mgrid[0:cell, 0:cell].astype(np.float32) / cell - 0.5
    h = 0.5 - yy                                   # 0 at the bottom edge .. 1 at the top
    n = noise(rng, CELL, 5, 3) - 0.5
    # A lick: a rounded base low down, widest a quarter of the way up, then
    # narrowing to a ragged tip that wavers more the higher it goes.
    low = np.clip((h - 0.04) / 0.22, 0, 1)
    high = np.clip((0.96 - h) / 0.7, 0, 1)
    width = 0.26 * np.sqrt(low) * high ** 0.9 + 1e-4
    x = xx + n * 0.22 * h
    body = np.clip(1.0 - (x / width) ** 2, 0, 1) ** 1.6   # soft sides
    detail = noise(rng, CELL, 6, 5)
    dens = np.clip(body * (0.45 + 1.0 * detail) - 0.12 * h, 0, 1) ** 1.1
    shade = np.clip(0.7 + 0.45 * body * (1 - h), 0, 1)   # the core and the base brighter
    return shade, dens


def spark(rng, cell):
    """A white-hot dot: a hard core and a faint glow around it, a little uneven."""
    yy, xx = np.mgrid[0:cell, 0:cell].astype(np.float32) / cell - 0.5
    sx, sy = 1.0 + 0.25 * rng.random(), 1.0 + 0.25 * rng.random()
    r = np.sqrt((xx * sx) ** 2 + (yy * sy) ** 2) * 2.0
    core = np.clip(1.5 - r / (0.45 + 0.1 * rng.random()), 0, 1) ** 0.5
    glow = np.exp(-(r / 0.45) ** 2) * 0.45 * np.clip(1.0 - r, 0, 1)
    return np.ones_like(r), np.clip(core + glow, 0, 1)


def sheet(make, seed, name, cell=CELL):
    rng = np.random.default_rng(seed)
    img = np.zeros((cell * 2, cell * 2, 4), np.float32)
    for k in range(4):
        shade, dens = make(rng, cell)
        y, x = (k // 2) * cell, (k % 2) * cell
        img[y:y + cell, x:x + cell, 0:3] = shade[..., None]
        img[y:y + cell, x:x + cell, 3] = dens
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))
    print("wrote", name)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet(smoke, 202, "smoke.png")
    sheet(flame, 203, "flame.png")
    sheet(spark, 205, "spark.png", 32)
