"""Blood splatter masks for the hit effects (D-039): greyscale PNGs (white =
blood, the shade is its thickness), never alpha (Godot's alpha-border fix
bleeds colour into low-alpha pixels). A pool with ragged edges, droplets
thrown one way, and a spray of specks.

  python scripts/tools/gen_blood.py   # writes assets/textures/fx/blood_splat_<n>.png
"""
import os
import numpy as np
from PIL import Image, ImageFilter

N, SIZE = 6, 256
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "fx")


def disc(m, cx, cy, rx, ry, ang, val):
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    ca, sa = np.cos(ang), np.sin(ang)
    u = ((xx - cx) * ca + (yy - cy) * sa) / rx
    v = (-(xx - cx) * sa + (yy - cy) * ca) / ry
    np.maximum(m, np.where(u * u + v * v <= 1.0, val, 0.0), out=m)


def splat(seed):
    rng = np.random.default_rng(seed)
    m = np.zeros((SIZE, SIZE), np.float32)
    c = SIZE * 0.42
    ang = rng.uniform(0, 2 * np.pi)          # the direction the blood was thrown
    dx, dy = np.cos(ang), np.sin(ang)
    # The pool: one shape with a noisy, spiky edge, stretched along the throw.
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    u = (xx - c) * dx + (yy - c) * dy
    v = -(xx - c) * dy + (yy - c) * dx
    th = np.arctan2(v, u / 1.35)
    rr = np.sqrt((u / 1.35) ** 2 + v ** 2)
    edge = np.full_like(th, rng.uniform(26, 36))
    for k in range(2, 14):
        edge += rng.normal(0, 7.0 / k ** 0.8) * np.cos(k * th + rng.uniform(0, 6.3))
    for _ in range(rng.integers(5, 10)):   # spikes where it splashed out
        sa = rng.uniform(-np.pi, np.pi)
        edge += rng.uniform(6, 18) * np.exp(-((np.angle(np.exp(1j * (th - sa)))) / 0.07) ** 2)
    np.maximum(m, np.where(rr <= edge, 0.92, 0.0), out=m)
    # Streaks running out along the throw, tapering.
    for _ in range(rng.integers(5, 10)):
        a = ang + rng.normal(0, 0.45)
        L = rng.uniform(40, 95)
        w = rng.uniform(3.0, 6.0)
        for t in np.linspace(0.25, 1, 14):
            disc(m, c + np.cos(a) * L * t, c + np.sin(a) * L * t, w * 1.6 * (1.15 - t) + 1.0, w * (1.1 - t) + 0.7, a, 0.85)
    # Thrown droplets, elongated along their flight, smaller further out.
    for _ in range(rng.integers(14, 26)):
        a = ang + rng.normal(0, 0.5)
        L = rng.uniform(45, 115)
        r = max(1.2, 7 * (1 - L / 125) * rng.uniform(0.5, 1.2))
        disc(m, c + np.cos(a) * L, c + np.sin(a) * L, r * 1.8, r, a, rng.uniform(0.7, 1.0))
    # Fine specks all round.
    for _ in range(rng.integers(30, 60)):
        a = rng.uniform(0, 2 * np.pi)
        L = rng.uniform(30, 120)
        disc(m, c + np.cos(a) * L, c + np.sin(a) * L, rng.uniform(0.8, 1.8), rng.uniform(0.8, 1.6), a, rng.uniform(0.5, 0.9))
    # Thickness variation and soft edges.
    noise = rng.normal(0, 1, (SIZE // 16, SIZE // 16)).astype(np.float32)
    noise = np.asarray(Image.fromarray(((noise + 3) / 6 * 255).clip(0, 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BICUBIC), np.float32) / 255.0
    m *= 0.85 + 0.3 * noise
    img = Image.fromarray((m.clip(0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    # Keep a clear border so nothing clips at the quad's edge.
    a = np.asarray(img, np.float32)
    a[:4, :] = a[-4:, :] = a[:, :4] = a[:, -4:] = 0
    return Image.fromarray(a.astype(np.uint8))


os.makedirs(OUT, exist_ok=True)
for i in range(N):
    splat(1000 + i).save(os.path.join(OUT, "blood_splat_%d.png" % i))
print("wrote", N, "splats to", os.path.abspath(OUT))
