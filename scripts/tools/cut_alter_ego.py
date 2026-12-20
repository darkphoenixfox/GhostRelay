"""Rebuild the checkpoint comic from the 24 fps master. Run from repo root."""
from pathlib import Path
import subprocess

SOURCE = Path("assets/source/scenes/alter_ego_checkpoint.mp4")
# Exclusive ends. Freeze the iris on the command for 28 frames of ink and
# hold before the rise at 178. The soundtrack runs through the gap.
CUTS = (
    ("kneel", 0, 45, "crop=840:1080:540:0"),
    ("eyes", 45, 94, "crop=1920:640:0:220"),
    ("order", 94, 150, "null"),
    ("checkpoint", 178, 268, "null"),
)


def encode(path, *args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", SOURCE, *args, path], check=True)


if __name__ == "__main__":
    for name, start, end, framing in CUTS:
        encode(Path("assets/scenes") / f"alter_ego_{name}.ogv",
               "-vf", f"trim=start_frame={start}:end_frame={end},setpts=PTS-STARTPTS,{framing}",
               "-an", "-c:v", "libtheora", "-q:v", "9")
    encode("assets/sfx/alter_ego_checkpoint.ogg", "-vn", "-c:a", "libvorbis", "-q:a", "5")
