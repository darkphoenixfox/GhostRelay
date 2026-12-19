"""One style reference painting per room, for the director to paint the cameras from (D-340).

For each drafted room, the camera that sees the most of the room's floor is picked, and its
lit greybox render (cam_<id>.png, D-307) goes to the local ComfyUI's Qwen Image 2.1 image edit,
with the game's tone in the prompt (cyberpunk; a facility gone wrong hours ago). The result is a mood
and material reference for the room: its camera and its furniture are close to the greybox's,
but not exact, so it is NOT a backdrop. It goes to assets/source/rooms/<room>/reference.png,
with its model, seed, camera and prompt in reference.json. The director paints the cameras'
backdrops (cam_<id>_paint.png) from it.

    python scripts/tools/room_reference.py              # every drafted Act I room without one
    python scripts/tools/room_reference.py lz_medbay    # just these (made again)
    python scripts/tools/room_reference.py --seed=N ROOM   # another take
    python scripts/tools/room_reference.py --list       # the camera each room would use
    python scripts/tools/room_reference.py --fix="Remove the person lying by the right wall." ROOM
                                                        # edit the room's reference: only that changes
"""
import hashlib
import io
import json
import math
import os
import re
import sys
import time
import urllib.request
import uuid

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ROOMS = os.path.join(ROOT, "assets", "rooms")
SOURCE = os.path.join(ROOT, "assets", "source", "rooms")
COMFY = "http://127.0.0.1:8188"
MODEL = "qwen_image_2.1_int8_convrot.safetensors"
CLIP = "qwen3vl_8b_int8_convrot.safetensors"
VAE = "qwen_image_2.1_vae_bf16.safetensors"
STEPS = 25
# The tone (director, 2026-12-19): cyberpunk, not Silent Hill. A scientific facility, and whatever
# went wrong happened hours ago, not weeks: clean, high-tech, barely damaged. No style picture: the
# director's first paintings are grittier than this, and the model copied their grime.
STYLE_REF = None

PROMPT = ("Repaint picture 1, a grey 3D blockout, as a finished photorealistic pre-rendered background for a "
          "fixed-camera cyberpunk action game set in a high-tech underground research facility. Keep picture 1's camera, "
          "perspective and framing, and every wall, floor edge, corner, doorway and object where it is, with the same "
          "outline and size: each grey shape becomes the real thing it stands for. Glowing shapes stay lights and screens.\n\n"
          "The look: a modern, well-built scientific facility of the near future. Clean engineered surfaces: matte white and "
          "grey composite wall panels with precise seams, brushed steel, polished resin floors, recessed LED strips, cable "
          "trays, small status displays and holographic signage. Cool clinical light with accents of cyan and magenta from "
          "screens and LEDs, deep but clean shadows, cinematic contrast. Something went wrong only hours ago: the place is "
          "abandoned in a hurry, emergency lighting on, a few things knocked over or left behind, a light flickering, some "
          "scuff marks. It is NOT old, rotten or derelict: no rust, no peeling paint, no cracked plaster, no mould, no thick "
          "grime, no water damage, no debris piles.\n\n"
          "Add nothing with volume on the open floor; only flat marks or a dropped sheet of paper. Doors are closed. No people, "
          "no creatures, no bodies: every floor, table and bed is empty. No readable text, no watermark.")
# At cfg 1 (the model's distilled setting) the sampler ignores the negative prompt: what must not be in the
# picture goes in the prompt, and a stray one is taken out afterwards with --fix.
NEGATIVE = ("people, person, creature, body, corpse, dead body, lying figure, slumped figure, body under a sheet, extra furniture on the floor, changed perspective, cropped, text, watermark, "
            "logo, cartoon, flat grey, blurry, rust, peeling paint, cracked plaster, mould, heavy grime, dirt, ruins, derelict, "
            "abandoned for years, horror, debris, water damage")


# The room texts were written for a facility gone to ruin long ago; the tone now is hours ago (D-340).
FRESH = [("trays of rotten food", "trays of half-eaten food"), ("food left to rot", "food left half-eaten"),
         ("abandoned for weeks", "abandoned hours ago"), ("streaked with grime and dried blood", "with fresh scuffs and a smear of blood")]


def fresh(text):
    for a, b in FRESH:
        text = text.replace(a, b)
    return text


def texts(room):
    """The room's look, and each camera's description and what it shows, from BACKDROP.md."""
    md = fresh(open(os.path.join(ROOMS, room, "BACKDROP.md"), encoding="utf-8").read())
    look = re.search(r"## The room\n\n(.+?)\n", md).group(1)
    cams = {}
    for m in re.finditer(r"## Camera (\w+)\n\n.*?\n\n(.*?)(?=\n## |\Z)", md, re.S):
        body = m.group(2).strip()
        desc = "" if body.startswith("In view") else body.split("\n\n")[0]
        seen = re.findall(r"^- (.+?) \(", body, re.M)
        cams[m.group(1)] = (desc, seen)
    return look, cams


def floor_seen(room, cam):
    """Square metres of floor the camera sees, from its depth image: its cells of 0.25 m."""
    path = os.path.join(ROOMS, room, f"cam_{cam['id']}_depth.png")
    a = np.asarray(Image.open(path).convert("RGB"))[::4, ::4].astype(np.float64)
    d = (a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]) / 16777215.0 * 64.0
    h, w = d.shape
    pos, look = np.array(cam["pos"], float), np.array(cam["look"], float)
    fwd = look - pos
    fwd /= np.linalg.norm(fwd)
    right = np.cross(fwd, [0, 1, 0])
    right /= np.linalg.norm(right)
    up = np.cross(right, fwd)
    t = math.tan(math.radians(cam.get("fov", 60)) / 2)
    ys, xs = np.mgrid[0:h, 0:w]
    u = (xs + 0.5) / w * 2 - 1
    v = 1 - (ys + 0.5) / h * 2
    ray = fwd + u[..., None] * right * t * w / h + v[..., None] * up * t
    p = pos + ray * d[..., None]   # planar depth: distance along the camera's axis
    floor = (np.abs(p[..., 1]) < 0.08) & (d > 0.05)
    cells = {(int(math.floor(x * 4)), int(math.floor(z * 4))) for x, z in zip(p[..., 0][floor], p[..., 2][floor])}
    return len(cells) / 16.0


def best_camera(room):
    data = json.load(open(os.path.join(ROOMS, room, "room.json"), encoding="utf-8"))
    scores = [(floor_seen(room, c), c["id"]) for c in data["cameras"]
              if os.path.exists(os.path.join(ROOMS, room, f"cam_{c['id']}.png"))]
    return max(scores)[1], scores


def post(path, data, headers):
    req = urllib.request.Request(COMFY + path, data=data, headers=headers)
    return json.loads(urllib.request.urlopen(req, timeout=120).read())


def upload(path, name):
    b = uuid.uuid4().hex
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\n"
            "Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + \
        f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    return post("/upload/image", body, {"Content-Type": f"multipart/form-data; boundary={b}"})["name"]


def generate(images, prompt, seed):
    g = {"2": {"class_type": "UNETLoader", "inputs": {"unet_name": MODEL, "weight_dtype": "default"}},
         "3": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "qwen_image", "device": "default"}},
         "4": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
         "5": {"class_type": "QwenImage21Cache", "inputs": {"model": ["2", 0], "device": "auto", "dtype": "default"}},
         "6": {"class_type": "TextEncodeQwenImage21", "inputs": {"clip": ["3", 0], "prompt": prompt, "negative_prompt": NEGATIVE,
                                                                "resolution": 0, "vae": ["4", 0]}},
         "7": {"class_type": "KSampler", "inputs": {"model": ["5", 0], "positive": ["6", 0], "negative": ["6", 1], "latent_image": ["6", 2],
                                                    "seed": seed, "steps": STEPS, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
         "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["4", 0]}},
         "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "ghostrelay/reference"}}}
    for i, name in enumerate(images):
        g[f"L{i}"] = {"class_type": "LoadImage", "inputs": {"image": name}}
        g["6"]["inputs"][f"images.image_{i + 1}"] = [f"L{i}", 0]
    pid = post("/prompt", json.dumps({"prompt": g}).encode(), {"Content-Type": "application/json"})["prompt_id"]
    while True:
        time.sleep(3)
        h = json.loads(urllib.request.urlopen(f"{COMFY}/history/{pid}", timeout=60).read())
        if pid in h:
            st = h[pid].get("status", {})
            if st.get("status_str") == "error":
                raise RuntimeError(json.dumps(st)[:1500])
            out = h[pid]["outputs"].get("9", {}).get("images")
            if out:
                o = out[0]
                url = f"{COMFY}/view?filename={o['filename']}&subfolder={o['subfolder']}&type={o['type']}"
                return Image.open(io.BytesIO(urllib.request.urlopen(url, timeout=120).read())).convert("RGB")


def act1_rooms():
    return sorted(r for r in os.listdir(ROOMS)
                  if r.startswith("lz_") and os.path.exists(os.path.join(ROOMS, r, ".draft"))
                  and os.path.exists(os.path.join(ROOMS, r, "BACKDROP.md")))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    seed_arg = next((int(a.split("=")[1]) for a in sys.argv if a.startswith("--seed=")), None)
    rooms = args or act1_rooms()
    fix = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--fix=")), None)
    if fix:
        for room in args:
            out = os.path.join(SOURCE, room, "reference.png")
            seed = seed_arg if seed_arg is not None else 1
            prompt = f"{fix} Change nothing else: the camera, framing, every object, material, colour and light stay exactly as they are."
            img = generate([upload(out, f"gr_ref_fix_{room}.png")], prompt, seed)
            img.resize((1920, 1080), Image.LANCZOS).save(out)
            meta_path = os.path.join(SOURCE, room, "reference.json")
            meta = json.load(open(meta_path, encoding="utf-8"))
            meta.setdefault("fixes", []).append({"prompt": prompt, "seed": seed, "date": time.strftime("%Y-%m-%d")})
            with open(meta_path, "w", encoding="utf-8", newline="\n") as f:
                json.dump(meta, f, indent=1, ensure_ascii=False)
                f.write("\n")
            print(f"{room}: fixed", flush=True)
        return
    style = None
    for room in rooms:
        cam, scores = best_camera(room)
        out = os.path.join(SOURCE, room, "reference.png")
        if "--list" in sys.argv:
            print(room, cam, " ".join(f"{c}:{s:.1f}m2" for s, c in sorted(scores, key=lambda x: x[1])),
                  "done" if os.path.exists(out) else "")
            continue
        if os.path.exists(out) and not args:
            continue
        look, cams = texts(room)
        desc, seen = cams.get(cam, ("", []))
        prompt = f"{PROMPT}\n\nThe place: {look}"
        if desc:
            prompt += f"\n\nThis view: {desc}"
        if seen:
            prompt += "\n\nIn view, nearest first: " + "; ".join(seen) + "."
        seed = seed_arg if seed_arg is not None else int(hashlib.md5(f"{room}/reference".encode()).hexdigest()[:8], 16)
        if STYLE_REF and not style:
            style = upload(STYLE_REF, "gr_reference_style.png")
        t = time.time()
        img = generate([upload(os.path.join(ROOMS, room, f"cam_{cam}.png"), f"gr_ref_{room}.png")] + ([style] if style else []), prompt, seed)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.resize((1920, 1080), Image.LANCZOS).save(out)
        with open(os.path.join(SOURCE, room, "reference.json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump({"camera": cam, "model": MODEL, "text_encoder": CLIP, "steps": STEPS, "seed": seed,
                       "style": os.path.relpath(STYLE_REF, ROOT).replace("\\", "/") if STYLE_REF else None, "date": time.strftime("%Y-%m-%d"),
                       "prompt": prompt}, f, indent=1, ensure_ascii=False)
            f.write("\n")
        print(f"{room}: camera {cam}, {time.time() - t:.0f} s", flush=True)


if __name__ == "__main__":
    main()
