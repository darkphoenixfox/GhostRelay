"""Rebuild the C03 comic and continuous sound from the 24 fps master."""
from pathlib import Path
import subprocess

SOURCE = Path("assets/source/scenes/morgue_c03.mp4")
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
            "-vf", f"trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS,{framing}",
            "-c:v", "libtheora", "-q:v", "9", f"assets/scenes/morgue_c03_{name}.ogv",
        ], check=True)
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-i", SOURCE, "-vn",
        "-c:a", "libvorbis", "-q:a", "5", "assets/sfx/morgue_c03.ogg",
    ], check=True)
