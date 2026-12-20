"""Build the three full-frame tank intro panels and their shared soundtrack.

Run from the repo root: python scripts/tools/cut_tank_intro.py
Panel times in assets/library.json are the same frame boundaries at 24 fps.
"""
from pathlib import Path
import subprocess

SOURCE = Path("assets/source/scenes/tank_intro_v2.mp4")
# Helmet release, eye close-up and tank drain. End frames are exclusive.
CUTS = (("float1", 0, 124), ("float2", 124, 214), ("wake3", 214, 372))


def encode(path, *args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", SOURCE, *args, path], check=True)


if __name__ == "__main__":
    for name, start, end in CUTS:
        encode(Path("assets/scenes") / (name + ".ogv"),
               "-vf", f"trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS",
               "-an", "-c:v", "libtheora", "-q:v", "8")
    encode("assets/sfx/tank_intro.ogg", "-vn", "-c:a", "libvorbis", "-q:a", "5")
