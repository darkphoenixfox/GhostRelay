"""Reproject Noor's Costume III face and straps into its original GLB UVs.

Run with Python, NumPy and Pillow. The input mesh and reference live beside
the baked GLB in assets/source/characters.
"""

import io
import json
from pathlib import Path
import struct
import sys

import numpy as np
from PIL import Image


ROOT = Path(__file__).resolve().parents[2] / "assets/source/characters"
SOURCE = ROOT / "noor_costume_3_input.glb"
REFERENCE = ROOT / "noor_costume_3_face_reference.png"
EAR_REFERENCE = ROOT / "noor_costume_3_ear_reference.png"
OUTPUT = ROOT / "noor_costume_3.glb"
SIZE = 4096

# These charts come from the supplied Meshy atlas in primitive order.
FACE = {70, 206, 212, 214, 216, 218, 219}
HAIR = (
    set(range(53, 67)) | {69, 81, 118, 119, 123, 124, 125, 126, 127, 128, 130, 131}
    | set(range(71, 80)) | set(range(82, 102)) | {103, 104}
    | {202, 203, 204, 205, 207, 208, 209, 210, 213, 215, 217, 235, 236, 237, 238, 241, 244, 245, 246, 247}
)
STRAPS = {191, 198}
NECK_SKIN = {68, 122, 197, 199, 233}
FRONT_LOCKS = {202, 203, 204, 205, 207, 208, 209, 210, 215, 217, 235, 236, 237, 238, 241, 244, 246, 247}

V2_FACE = {414, 419, 427, 429, 433, 434, 437, 492}
V2_EARS = {403, 405, 481, 491}
V2_NAPE = {129, 130}
V2_NECK_SKIN = {122, 125, 224, 225, 400, 404, 468, 480}
V2_STRAPS = {396, 397, 398, 411, 467, 469}
V2_LOCKS = (
    {408, 409, 410, 412, 413, 415, 416, 417, 418, 420, 421, 422, 423, 424, 425, 426, 428, 430, 431, 432, 435, 436}
    | set(range(482, 489)) | {493, 494, 495, 496, 498} | set(range(499, 511))
)
V2_HAIR = (
    set(range(96, 120)) | {129, 130} | set(range(131, 190)) | set(range(191, 199))
    | {220, 221} | set(range(226, 237)) | {239, 240, 243, 244, 245, 246, 247, 248, 249, 251, 252, 254}
    | V2_LOCKS
)


def chart_ids(texcoords, triangles):
    _, ids = np.unique(np.round(texcoords, 5), axis=0, return_inverse=True)
    parent = list(range(int(ids.max()) + 1))

    def find(i):
        while parent[i] != i:
            i = parent[i]
        return i

    for a, b, c in ids[triangles]:
        root = find(a)
        parent[find(b)] = root
        parent[find(c)] = root
    charts = {}
    return [charts.setdefault(find(ids[triangle[0]]), len(charts)) for triangle in triangles]


def smooth(value):
    t = np.clip(value, 0, 1)
    return t * t * (3 - 2 * t)


def sample(image, x, y):
    x = np.clip(x, 0, image.shape[1] - 2)
    y = np.clip(y, 0, image.shape[0] - 2)
    xi, yi = x.astype(int), y.astype(int)
    dx, dy = (x - xi)[:, None], (y - yi)[:, None]
    top = image[yi, xi] * (1 - dx) + image[yi, xi + 1] * dx
    bottom = image[yi + 1, xi] * (1 - dx) + image[yi + 1, xi + 1] * dx
    return top * (1 - dy) + bottom * dy


def skin_tone(source):
    red, green, blue = source.T
    skin = smooth((red - green - 9) / 22) * smooth((red - blue - 18) / 30)
    lit = smooth((green - 100) / 62) * smooth((red - 155) / 65)
    color = source * np.array((.81, .77, .77))
    return color, skin * lit * .95


def over_skin(printed, weight, source, area):
    skin, blend = skin_tone(source)
    blend *= area * (1 - weight)
    coverage = weight + blend
    color = (printed * weight[:, None] + skin * blend[:, None]) / np.maximum(coverage[:, None], .0001)
    return color, coverage


def face_color(reference, x, y, depth, source):
    # Pixel-space registration between the orthographic mesh and the clean face.
    levels = (326, 350, 387, 417, 476, 504, 533, 549)
    half_width = np.interp(y, levels, (53, 63, 72, 81, 75, 58, 38, 19))
    weight = smooth((half_width - np.abs(x - 449)) / 9)
    weight *= smooth((y - 326) / 12) * smooth((553 - y) / 11)
    weight *= smooth((depth - .055) / .025)
    # Keep the actual dark hairline on the forehead chart.
    weight *= np.where(y < 356, smooth((source.max(1) - 48) / 60), 1)
    ref_x = 544 + (x - 449) * 2.12
    ref_y = np.interp(y, levels, (456, 491, 579, 636, 746, 812, 869, 904))
    trim = smooth((558 - y) / 12) * smooth((y - 328) / 15) * smooth((depth - .02) / .04)
    return over_skin(sample(reference, ref_x, ref_y), weight * .98, source, trim)


def hair_color(chart, x, y, depth, source, front_locks=FRONT_LOCKS):
    luminance = source @ np.array((.25, .65, .10))
    darkness = np.clip(luminance * .83 + 2, 13, 98)
    if chart in front_locks:
        # Replace white skin streaks on the locks with fine dark strands.
        phase = .72 * x + .087 * y + 18 * depth + 2 * np.sin(y * .035)
        strand = 27 + 8 * np.sin(phase) + 4 * np.cos(phase * 2.68) + 5 * np.sin(phase * .37)
        overpaint = smooth((luminance - 63) / 55)
        overpaint = np.maximum(overpaint, smooth((source[:, 0] - source[:, 1] - 10) / 21) * smooth((luminance - 49) / 35))
        darkness = darkness * (1 - overpaint) + strand * overpaint
    color = darkness[:, None] * np.array((.94, .98, 1.04)) + (source - luminance[:, None]) * .15
    return color, np.full(len(x), .96)


def strap_color(reference, x, y, depth, source):
    # Fit the buckle and leather on each side independently of the face.
    levels = (601, 615, 633, 655, 676, 704, 730, 748, 760)
    target_left = np.interp(y, levels, (428, 420, 412, 393, 381, 372, 365, 360, 359))
    reference_left = np.interp(y, levels, (483, 472, 452, 423, 397, 377, 351, 337, 330))
    left = x < 449
    target = np.where(left, target_left, 899 - target_left)
    art = np.where(left, reference_left, 1086 - reference_left)
    lateral = x - target
    ref_x = art + lateral * 2.05
    ref_y = np.interp(y, levels, (987, 1008, 1049, 1093, 1135, 1189, 1240, 1273, 1293))
    width = np.interp(y, levels, (17, 18, 19, 22, 21, 19, 16, 13, 9))
    weight = smooth((width - np.abs(lateral)) / 6) * smooth((y - 601) / 12)
    weight *= smooth((760 - y) / 9) * smooth((depth - .068) / .012)
    # Keep ink off the jacket edges, even where the source atlas joins them.
    weight *= smooth((x - 355) / 7) * smooth((544 - x) / 7)
    trim = smooth((y - 599) / 23) * smooth((816 - y) / 14) * smooth((depth - .056) / .02)
    return over_skin(sample(reference, ref_x, ref_y), weight, source, trim)


def face_v2_color(reference, x, y, depth, source):
    levels = (326, 350, 387, 416, 476, 504, 533, 551)
    half_width = np.interp(y, levels, (53, 65, 72, 81, 76, 62, 42, 23))
    weight = smooth((half_width - np.abs(x - 449)) / 9)
    weight *= smooth((y - 326) / 12) * smooth((556 - y) / 11)
    weight *= smooth((depth - .050) / .035)
    weight *= np.where(y < 356, smooth((source.max(1) - 48) / 60), 1)
    ref_x = 544 + (x - 449) * 2.12
    ref_y = np.interp(y, levels, (456, 491, 579, 636, 746, 812, 869, 904))
    printed = sample(reference, ref_x, ref_y)
    span = np.interp(ref_y, (785, 793, 803, 819, 831, 843, 850), (0, 24, 47, 64, 51, 30, 0))
    lip = smooth((span - np.abs(ref_x - 544)) / 6)
    lip *= smooth((ref_y - 785) / 10) * smooth((850 - ref_y) / 10)
    red, green, blue = printed.T
    lip *= smooth(((red - green) / np.maximum(red, 1) - .24) / .20)
    shine = smooth((np.minimum(green, blue) - .30 * red - 5) / 24)
    # Keep the mouth crease and texture detail, taking the neutral flash out of albedo.
    diffuse_red = np.minimum(red, 132) * .78 + np.minimum(red, 80) * .16
    diffuse_red += shine * .40 * (102 - diffuse_red)
    diffuse = np.column_stack((diffuse_red, diffuse_red * .15, diffuse_red * .25))
    printed += (diffuse - printed) * lip[:, None]
    trim = smooth((562 - y) / 12) * smooth((y - 327) / 16) * smooth((depth - .018) / .05)
    color, coverage = over_skin(printed, weight * .99, source, trim)
    return color, coverage, lip * weight


def ear_v2_color(reference, y, depth):
    ref_x = np.clip(38 + (depth - .034) * 430, 38, 63)
    ref_y = np.interp(y, (385, 404, 426, 449, 468), (57, 69, 86, 108, 126))
    art = sample(reference, ref_x, ref_y)
    # Where the photograph's fringe crosses the ear, sample adjacent skin.
    strand = 1 - smooth((art[:, 0] - 75) / 55)
    adjacent = sample(reference, np.full(len(y), 47), ref_y)
    return art + (adjacent - art) * strand[:, None], np.full(len(y), .98)


def nape_v2_color(chart, x, y, depth, source, ear_reference):
    red, green, blue = source.T
    skin = smooth((red - green - 5) / 17) * smooth((red - blue - 9) / 20)
    skin *= smooth((red - 70) / 74) * smooth((y - 414) / 45)
    hair, _ = hair_color(chart, x, y, depth, source, V2_LOCKS)
    tone, lit = skin_tone(source)
    neck = source + (tone - source) * (.77 * lit[:, None])
    # The lower concha straddles the nape chart on the supplied mesh.
    concha = smooth((np.abs(x - 450) - 74) / 7)
    concha *= smooth((y - 410) / 15) * smooth((459 - y) / 15)
    concha *= smooth((depth - .043) / .008) * smooth((.081 - depth) / .010)
    ear, _ = ear_v2_color(ear_reference, y, depth)
    neck += (ear - neck) * concha[:, None]
    skin = np.maximum(skin, concha)
    return hair + (neck - hair) * skin[:, None], skin


def inner_leather(positions, normals, original):
    x, y, _ = positions.T
    inward = -np.sign(x) * normals[:, 0]
    width = np.interp(y, (-.93, -.64, -.41, -.18, .015), (.100, .137, .133, .136, .125))
    blend = smooth((width - np.abs(x)) / .037) * smooth((inward - .12) / .51)
    blend *= smooth((.011 - y) / .080) * smooth((y + .95) / .035)
    # Replace baked white streaks while keeping the darker leather grain.
    luminance = original @ np.array((.25, .65, .10))
    streak = smooth((luminance - 37) / 64)
    grain = 21 + 4 * np.sin(y * 1180 + positions[:, 2] * 370)
    leather = grain[:, None] * np.array((.91, .94, 1))
    cleaned = original + (leather - original) * streak[:, None]
    return cleaned, blend


def bake(positions, texcoords, triangles, original, reference, normals=None, ear_reference=None):
    v2 = normals is not None
    size = 8192 if v2 else SIZE
    atlas = np.asarray(original.resize((size, size), Image.Resampling.BICUBIC)).copy()
    coverage = np.zeros((size, size), dtype=bool)
    effects = np.zeros((size, size, 5 if v2 else 3), dtype=np.uint8)
    skin_charts, hair_charts, strap_charts = (V2_NECK_SKIN, V2_HAIR, V2_STRAPS) if v2 else (NECK_SKIN, HAIR, STRAPS)
    face_charts = V2_FACE | V2_EARS if v2 else FACE
    chart_types = {**dict.fromkeys(face_charts | skin_charts, 0), **dict.fromkeys(hair_charts, 1), **dict.fromkeys(strap_charts, 2)}
    for triangle, chart in zip(triangles, chart_ids(texcoords, triangles)):
        a, b, c = texcoords[triangle] * size
        ab, ac = b - a, c - a
        determinant = ab[0] * ac[1] - ab[1] * ac[0]
        if abs(determinant) < 1e-8:
            continue
        low = np.floor(np.minimum(np.minimum(a, b), c)).astype(int).clip(0, size - 1)
        high = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int).clip(0, size - 1)
        x, y = np.meshgrid(np.arange(low[0], high[0] + 1), np.arange(low[1], high[1] + 1))
        dx, dy = x + .5 - a[0], y + .5 - a[1]
        u = (dx * ac[1] - dy * ac[0]) / determinant
        v = (ab[0] * dy - ab[1] * dx) / determinant
        inside = (u >= 0) & (v >= 0) & (u + v <= 1)
        x, y, u, v = x[inside], y[inside], u[inside], v[inside]
        coverage[y, x] = True
        on_leg = v2 and positions[triangle, 1].min() < .011 and np.min(np.abs(positions[triangle, 0])) < .14
        if (chart not in chart_types and not on_leg) or not len(x):
            continue
        p, q, r = positions[triangle]
        points = p + u[:, None] * (q - p) + v[:, None] * (r - p)
        px = 450 + points[:, 0] * 1000 / .74
        py = 500 - (points[:, 1] - .60) * 1000 / .74
        depth = points[:, 2]
        old = atlas[y, x].astype(float)
        channel = chart_types.get(chart, 3)
        material_weight = None
        if channel == 3:
            p, q, r = normals[triangle]
            local_normals = p + u[:, None] * (q - p) + v[:, None] * (r - p)
            corrected, weight = inner_leather(points, local_normals, old)
        elif chart in skin_charts:
            corrected, weight = skin_tone(old)
            weight *= smooth((py - 531) / 18) * smooth((662 - py) / 17) * smooth((depth - .025) / .02)
        elif v2 and chart in V2_EARS:
            corrected, weight = ear_v2_color(ear_reference, py, depth)
        elif v2 and chart in V2_NAPE:
            corrected, skin = nape_v2_color(chart, px, py, depth, old, ear_reference)
            weight = np.full(len(x), .98)
            material_weight = weight * (1 - skin)
            effects[y, x, 0] = np.rint(weight * skin * 255).astype(np.uint8)
        elif channel == 0 and v2:
            corrected, weight, lip = face_v2_color(reference, px, py, depth, old)
            effects[y, x, 4] = np.rint(lip * 255).astype(np.uint8)
        elif channel == 0:
            corrected, weight = face_color(reference, px, py, depth, old)
        elif channel == 1:
            corrected, weight = hair_color(chart, px, py, depth, old, V2_LOCKS if v2 else FRONT_LOCKS)
        else:
            corrected, weight = strap_color(reference, px, py, depth, old)
        atlas[y, x] = np.rint(old + (corrected - old) * weight[:, None]).clip(0, 255)
        effects[y, x, channel] = np.rint((weight if material_weight is None else material_weight) * 255).astype(np.uint8)

    # Extend edited texels into unused atlas gutters for texture filtering.
    edited = effects.any(axis=2)
    for _ in range(4):
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            candidates = np.roll(edited, (dy, dx), axis=(0, 1)) & ~coverage & ~edited
            y, x = np.nonzero(candidates)
            atlas[y, x] = atlas[(y - dy) % size, (x - dx) % size]
            effects[y, x] = effects[(y - dy) % size, (x - dx) % size]
            edited[y, x] = True
    return Image.fromarray(atlas), [Image.fromarray(channel) for channel in np.moveaxis(effects, -1, 0)]


def build(v2=False):
    source = ROOT / "noor_costume_3_v2_input.glb" if v2 else SOURCE
    output = ROOT / "noor_costume_3_v2.glb" if v2 else OUTPUT
    data = source.read_bytes()
    magic, version, length, size, kind = struct.unpack_from("<4sIII4s", data)
    assert (magic, version, length, kind) == (b"glTF", 2, len(data), b"JSON")
    doc = json.loads(data[20:20 + size])
    binary = data[28 + size:]
    mesh, = doc["meshes"]
    primitive, = mesh["primitives"]
    pbr = doc["materials"][0]["pbrMetallicRoughness"]

    def view_bytes(index):
        view = doc["bufferViews"][index]
        offset = view.get("byteOffset", 0)
        return binary[offset:offset + view["byteLength"]]

    def array(index, columns):
        accessor = doc["accessors"][index]
        kind = {5123: "<u2", 5125: "<u4", 5126: "<f4"}[accessor["componentType"]]
        view = accessor["bufferView"]
        assert not doc["bufferViews"][view].get("byteStride")
        return np.frombuffer(view_bytes(view), dtype=kind, offset=accessor.get("byteOffset", 0),
                             count=accessor["count"] * columns).reshape(-1, columns)

    def texture(info):
        image = doc["images"][doc["textures"][info["index"]]["source"]]
        payload = view_bytes(image["bufferView"])
        return image, Image.open(io.BytesIO(payload)).convert("RGB")

    col_meta, color = texture(pbr["baseColorTexture"])
    orm_meta, orm = texture(pbr["metallicRoughnessTexture"])
    normal_meta, normal = texture(doc["materials"][0]["normalTexture"])
    positions = array(primitive["attributes"]["POSITION"], 3)
    normals = array(primitive["attributes"]["NORMAL"], 3) if v2 else None
    texcoords = array(primitive["attributes"]["TEXCOORD_0"], 2)
    triangles = array(primitive["indices"], 1).reshape(-1, 3)
    with Image.open(REFERENCE) as image:
        assert image.size == (1086, 1448)
        reference = np.asarray(image.convert("RGB"))
    ears = None
    if v2:
        with Image.open(EAR_REFERENCE) as image:
            assert image.size == (118, 166)
            ears = np.asarray(image.convert("RGB"))
    baked, effects = bake(positions, texcoords, triangles, color, reference, normals, ears)

    weights = [np.asarray(effect.resize(orm.size, Image.Resampling.BOX)).astype(np.float32) / 255 for effect in effects]
    orm_pixels = np.asarray(orm).astype(np.float32)
    f, h, s = weights[:3]
    leg = weights[3] if v2 else 0
    lip = weights[4] if v2 else 0
    combined = np.clip(f + h + s + leg, 0, 1)
    orm_pixels[..., 1] = orm_pixels[..., 1] * (1 - combined) + 164 * f + 139 * h + 129 * s + 132 * leg
    orm_pixels[..., 1] += (56 - orm_pixels[..., 1]) * lip
    orm_pixels[..., 2] *= 1 - np.clip(f + h + .72 * s + .7 * leg, 0, 1)
    orm = Image.fromarray(np.rint(orm_pixels).clip(0, 255).astype(np.uint8))
    normal_pixels = np.asarray(normal).astype(np.float32)
    normal_mask = (.70 * f + .31 * h + .58 * s + .52 * leg - .27 * lip)[..., None]
    normal_pixels = normal_pixels + (np.array((128, 128, 255)) - normal_pixels) * normal_mask
    normal = Image.fromarray(np.rint(normal_pixels).clip(0, 255).astype(np.uint8))

    if v2:
        from noor_costume_finish import finish
        baked, orm, normal = finish(positions, normals, texcoords, triangles, baked, orm, normal, weights)

    replacements = {}
    for meta, image, name, image_format in (
        (col_meta, baked, "Costume_III_Albedo", "JPEG"),
        (orm_meta, orm, "Costume_III_Material", "PNG"),
        (normal_meta, normal, "Costume_III_Normal", "PNG"),
    ):
        stream = io.BytesIO()
        options = dict(quality=96, subsampling=0) if image_format == "JPEG" else dict(optimize=True)
        image.save(stream, image_format, **options)
        meta.update(name=name, mimeType=f"image/{image_format.lower()}")
        replacements[meta["bufferView"]] = stream.getvalue()
    updated = bytearray()
    for index, view in enumerate(doc["bufferViews"]):
        payload = replacements.get(index) or view_bytes(index)
        updated.extend(b"\0" * (-len(updated) % 4))
        view.update(byteOffset=len(updated), byteLength=len(payload))
        updated.extend(payload)
    doc["buffers"][0]["byteLength"] = len(updated)
    updated.extend(b"\0" * (-len(updated) % 4))
    raw = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    raw += b" " * (-len(raw) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28 + len(raw) + len(updated), len(raw), b"JSON")
    output.write_bytes(header + raw + struct.pack("<I4s", len(updated), b"BIN\0") + updated)
    print(f"Baked {baked.width}-pixel albedo and corrected material maps for {len(triangles):,} triangles.")


if __name__ == "__main__":
    build("--v2" in sys.argv[1:])
