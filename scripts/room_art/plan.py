"""Blender-independent input checks and dependency stamps."""

import json, re, hashlib
from pathlib import Path

HERE = Path(__file__).resolve().parent


def safe(name):
    if not isinstance(name, str) or not re.fullmatch("[a-zA-Z0-9_-]+", name):
        raise ValueError(f"Unsafe asset ID {name!r}")
    return name


def layout(spec):
    geometry = {k: spec.get(k) for k in ("floor", "wall_h", "props", "architecture")}
    return hashlib.sha256(json.dumps(geometry, sort_keys=True).encode()).hexdigest()


def read_plan(root, room):
    source = root / "assets/rooms" / safe(room) / "spec.json"
    spec = json.loads(source.read_text(encoding="utf-8-sig"))
    if spec["id"] != room:
        raise ValueError("Room ID mismatch")
    for collection in ["cameras", "doors"]:
        ids = [safe(x["id"]) for x in spec.get(collection, [])]
        if len(set(x.lower() for x in ids)) != len(ids) or (
            collection == "cameras" and not ids
        ):
            raise ValueError("Invalid " + collection)
    config = json.loads((HERE / "profiles.json").read_text())
    spec.setdefault("wall_h", 3.2)
    spec.setdefault("props", [])
    env = spec.get("environment", {})
    building = env.get("building", room.split("_")[0])
    profile = config["buildings"].get(building, config["buildings"]["lz"]) | config[
        "rooms"
    ].get(room, {})
    profile["door"] = config["buildings"].get(building, config["buildings"]["lz"])[
        "door"
    ]
    profile["door"] = profile["door"].copy()
    if env.get("door"):
        profile["door"].update(
            model=env["door"], finish="steel" if env["door"] == "steel" else "enamel"
        )
    if "lamp" in env:
        profile["door"]["lamp"] = env["lamp"]
    for field in ("key", "accent", "exposure"):
        if field in env:
            profile[field] = env[field]
    if profile.get("layout") and layout(spec) != profile["layout"]:
        raise ValueError(
            "Station geometry changed. Refit the authored set before updating its layout stamp."
        )
    return spec, profile


def fingerprint(root, room):
    files = [
        root / "assets/rooms" / safe(room) / "spec.json",
        HERE.parent / "tools/build_room.py",
        *sorted(HERE.glob("*.py")),
        HERE / "profiles.json",
        *sorted((HERE / "library").glob("*.*")),
    ]
    h = hashlib.sha256()
    for path in files:
        if path.is_file() and not path.name.startswith("."):
            h.update(path.name.encode())
            h.update(path.read_bytes())
    return h.hexdigest()
