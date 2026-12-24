"""Rebuild the C03 comic and continuous sound from the 24 fps master."""
from pathlib import Path
import subprocess
import sys

SOURCE = Path("assets/source/scenes/morgue_c03.mp4")
# Keep deep shadows and the latch highlights while cooling the steel midtones.
# Apply one curve before encoding all panels so overlapping frames agree.
GRADE = (
    "curves=r='0/0 0.18/0.115 0.45/0.34 0.8/0.72 1/1':"
    "g='0/0 0.18/0.14 0.45/0.396 0.8/0.78 1/1':"
    "b='0/0 0.18/0.145 0.45/0.405 0.8/0.79 1/1',format=yuv420p"
)
# Cut on the latch releasing and on the worker lifting her head.
CUTS = (
    ("latch", 0, 33, "crop=896:496:0:16"),
    ("reach", 33, 66, "null"),
    ("reveal", 66, 90, "crop=672:640:432:0"),
)


if __name__ == "__main__":
    for name, start, end, framing in CUTS:
        subprocess.run([
            "ffmpeg", "-v", "error", "-y", "-i", SOURCE, "-an",
            "-vf", f"trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS,{framing},{GRADE}",
            "-c:v", "libtheora", "-q:v", "9", f"assets/scenes/morgue_c03_{name}.ogv",
        ], check=True)
    if "--video-only" in sys.argv:
        sys.exit(0)
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-i", SOURCE, "-vn",
        "-c:a", "libvorbis", "-q:a", "5", "assets/sfx/morgue_c03.ogg",
    ], check=True)
