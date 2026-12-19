"""The relay chair's upload cinematic (D-327): cuts the director's
neural_chair_upload.mp4 into the comic page's clips.

  python scripts/tools/cut_upload.py [source.mp4]

First half (0 to 5.875 s), three quick cuts up her body, each a third of it,
cropped and followed as the camera pushes in: upload_legs.ogv, upload_waist.ogv,
upload_eyes.ogv (800 x 400). Second half, the whole picture: upload_full.ogv.
And the frame 2 s before the end, upload_ink.png, which the last panel turns to
comic ink. The clips are silent: the whole soundtrack is one sound,
assets/sfx/upload.ogg, that plays through as the page opens, and the panels
come at the video's own times (director). Theora at quality 8, Vorbis 5."""
import os, subprocess, sys, tempfile
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else "assets/source/scenes/neural_chair_upload.mp4"
OUT = "assets/scenes"
FPS = 24
HALF = 5.875
END = 11.75
INK_AT = END - 2.0
SIZE = (800, 400)
# A cut: name, from s, to s, its view at key times: (s, centre x, centre y, width) in source pixels,
# and its size. The eyes cut holds still on her head, square: the video's own push-in is its zoom (director).
CUTS = [
    ("legs", 0.0, HALF / 3, [(0.0, 270, 735, 540), (HALF / 3, 270, 740, 540)], SIZE),
    ("waist", HALF / 3, 2 * HALF / 3, [(HALF / 3, 500, 580, 400), (2 * HALF / 3, 500, 580, 400)], SIZE),
    ("eyes", 2 * HALF / 3, HALF, [(2 * HALF / 3, 490, 390, 600)], (640, 640)),
]


def run(*a):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *a], check=True)


def view(keys, t):
    for (t0, *a), (t1, *b) in zip(keys, keys[1:]):
        if t <= t1:
            u = 0.0 if t1 == t0 else max(0.0, (t - t0) / (t1 - t0))
            return [x + (y - x) * u for x, y in zip(a, b)]
    return keys[-1][1:]


def encode(frames_dir, start, length, out):
    run("-framerate", str(FPS), "-i", os.path.join(frames_dir, "%04d.png"), "-ss", f"{start}", "-t", f"{length}", "-i", SRC,
        "-map", "0:v", "-c:v", "libtheora", "-q:v", "8", "-an", "-shortest", out)


for name, t0, t1, keys, size in CUTS:
    with tempfile.TemporaryDirectory() as d:
        run("-ss", f"{t0}", "-t", f"{t1 - t0}", "-i", SRC, "-vf", f"fps={FPS}", os.path.join(d, "src_%04d.png"))
        files = sorted(f for f in os.listdir(d) if f.startswith("src_"))
        for i, f in enumerate(files):
            cx, cy, w = view(keys, t0 + i / FPS)
            h = w * size[1] / size[0]
            im = Image.open(os.path.join(d, f)).convert("RGB")
            box = (round(cx - w / 2), round(cy - h / 2), round(cx + w / 2), round(cy + h / 2))
            im.crop(box).resize(size, Image.LANCZOS).save(os.path.join(d, "%04d.png" % (i + 1)))
        encode(d, t0, t1 - t0, os.path.join(OUT, f"upload_{name}.ogv"))
    print("cut", name, len(files), "frames")
run("-ss", f"{HALF}", "-i", SRC, "-c:v", "libtheora", "-q:v", "8", "-an", os.path.join(OUT, "upload_full.ogv"))
run("-i", SRC, "-vn", "-c:a", "libvorbis", "-q:a", "5", "assets/sfx/upload.ogg")
run("-ss", f"{INK_AT}", "-i", SRC, "-frames:v", "1", os.path.join(OUT, "upload_ink.png"))
print("full and ink still written")
