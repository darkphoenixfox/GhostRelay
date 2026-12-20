"""Rebuild Tank Hall's editable comic panels from the single 24 fps take.

Run python scripts/tools/cut_relapse_wake.py from the repository root.
"""
from pathlib import Path
import subprocess

SOURCE = Path("assets/source/scenes/relapse_wake.mp4")
# Exclusive end frames. Keep the tank edges only in the establishing view.
CUTS = (
    ("drift", 0, 44, "null"),
    ("eyes", 44, 91, "crop=400:180:440:210"),
    ("strike", 91, 158, "crop=800:736:116:0"),
)


if __name__ == "__main__":
    for name, start, end, framing in CUTS:
        subprocess.run([
            "ffmpeg", "-v", "error", "-y", "-i", SOURCE, "-an",
            "-vf", f"trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS,{framing}",
            "-c:v", "libtheora", "-q:v", "9", f"assets/scenes/relapse_{name}.ogv",
        ], check=True)
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-i", SOURCE, "-vn",
        "-c:a", "libvorbis", "-q:a", "5", "assets/sfx/relapse_wake.ogg",
    ], check=True)
