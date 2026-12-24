"""Compile a saved room list, with one Blender process per job and resumable logs."""

import argparse, concurrent.futures, json, os, subprocess, sys
from pathlib import Path
from plan import fingerprint, safe

ROOT = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument("rooms", nargs="+", type=safe)
parser.add_argument(
    "--blender", default=os.getenv("BLENDER", "C:/dev/Blender/blender.exe")
)
parser.add_argument("--final", action="store_true")
parser.add_argument("--job", type=safe, required=True)
parser.add_argument("--workers", type=int, default=1)
args = parser.parse_args()
mode = "final" if args.final else "preview"


def run(room):
    out = ROOT / "temp/room-art" / room / args.job
    out.mkdir(parents=True, exist_ok=True)
    manifest = out / "manifest.json"

    def ready():
        if not manifest.exists():
            return False
        m = json.loads(manifest.read_text())
        return (
            m["mode"] == mode
            and m["room"] == room
            and m["stamp"] == fingerprint(ROOT, room)
            and not m["warnings"]
            and all((out / s).is_file() for s in m["files"])
        )

    if ready():
        print("Current", room, flush=True)
        return True
    cmd = [
        args.blender,
        "-b",
        "--factory-startup",
        "--python-exit-code",
        "1",
        "--python",
        "scripts/room_art/compiler.py",
        "--",
        room,
        "--job",
        args.job,
        "--final" if args.final else "--survey",
    ]
    with (out / "compile.log").open("w") as log:
        print("Start", room, flush=True)
        result = subprocess.run(cmd, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT)
    success = result.returncode == 0 and ready()
    print("Done" if success else "Inspect", room, flush=True)
    return success


with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
    results = list(pool.map(run, dict.fromkeys(args.rooms)))
sys.exit(0 if all(results) else 1)
