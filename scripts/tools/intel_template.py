"""Extract the existing Intel slice before Godot signs the app bundle."""
import struct
import sys
from pathlib import Path
from zipfile import ZipFile, ZIP_STORED


def intel(data):
    magic, count = struct.unpack_from(">II", data)
    if magic != 0xcafebabe:
        raise ValueError("Expected a universal Mach-O template")
    for i in range(count):
        cpu, _, start, size, _ = struct.unpack_from(">5I", data, 8 + 20*i)
        if cpu == 0x01000007 and start + size <= len(data):
            part = data[start:start+size]
            if struct.unpack_from("<II", part) == (0xfeedfacf, cpu):
                return part
    raise ValueError("Missing x86_64 Mach-O slice")


if __name__ == "__main__":
    src, dest = map(Path, sys.argv[1:])
    if src.resolve() == dest.resolve():
        raise ValueError("Use a separate output archive")
    with ZipFile(src) as template, ZipFile(dest, "w") as out:
        for entry in template.infolist():
            if "/MacOS/godot_macos_debug." in entry.filename:
                continue
            data = template.read(entry)
            if entry.filename.endswith("/MacOS/godot_macos_release.universal"):
                data = intel(data)
                entry.filename = entry.filename.removesuffix(".universal") + ".x86_64"
            out.writestr(entry, data, compress_type=ZIP_STORED)
