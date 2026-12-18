"""Placeholder matte paintings for the drafted rooms, from their greybox renders (D-293).

Each camera's greybox render (cam_<id>.png) goes to the local ComfyUI (127.0.0.1:8188),
through Qwen Image 2.1's image edit. It is asked to repaint the render as a matte painting:
the same camera, walls, floor, doors and furniture, with the room's and the camera's text from
BACKDROP.md. The result is the camera's painted background, cam_<id>_paint.png (D-031).
Its provenance (model, seed, prompt, the render's MD5) goes in
assets/source/rooms/<room>/matte.json. These are placeholders, to be replaced by better
paintings: a camera whose painting is not in matte.json (the director's own) is never touched.

    python scripts/tools/matte_comfy.py                  # every drafted room, in the order the player reaches them
    python scripts/tools/matte_comfy.py lz_medbay lt_market   # just these
    python scripts/tools/matte_comfy.py --list           # the order, and what is done
    python scripts/tools/matte_comfy.py --stale          # also redo mattes whose greybox render changed since
    python scripts/tools/matte_comfy.py --force ROOM     # redo this room's mattes
"""
import hashlib
import io
import json
import os
import re
import sys
import time
import urllib.request
import uuid

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ROOMS = os.path.join(ROOT, "assets", "rooms")
SOURCE = os.path.join(ROOT, "assets", "source", "rooms")
COMFY = "http://127.0.0.1:8188"
MODEL = "qwen_image_2.1_int8_convrot.safetensors"
CLIP = "qwen3vl_8b_int8_convrot.safetensors"
VAE = "qwen_image_2.1_vae_bf16.safetensors"
STEPS = 25

STYLE = ("Repaint this flat grey 3D blockout as a finished, photorealistic matte painting: a pre-rendered background "
         "for a fixed-camera survival horror game in a decaying cyberpunk world. Keep exactly the same camera, perspective "
         "and framing, and keep every wall, floor edge, doorway, opening and object exactly where it is, with the same "
         "outline and size: each grey box becomes the real thing it stands for. Give every surface real materials, "
         "grime, wear, cables and small detail. Light it with motivated, moody light from the lamps, screens and "
         "signs in the scene: moody, but the floor and everything on it clearly readable, never murky. Add nothing that stands on the "
         "floor where the blockout has bare floor (no extra chairs, stools, tables or crates): the open floor stays open, "
         "with only flat dirt, stains, papers and puddles on it. Seats, chairs and stools are drawn separately as 3D models: paint none. Doors are closed. No people, no bodies standing, no creatures, no text "
         "other than short signs named below, no watermark.")
NEGATIVE = "extra furniture on the floor, chairs, stools, dark murky image, people, person, character, creature, text overlay, watermark, logo, cartoon, flat grey, blurry, changed perspective"


def md5(path):
    return hashlib.md5(open(path, "rb").read()).hexdigest()


def rooms_in_order():
    """The drafted rooms, breadth first from the start room along doors and act joins:
    roughly the order the player reaches them."""
    specs = {}
    for id in os.listdir(ROOMS):
        p = os.path.join(ROOMS, id, "spec.json")
        if os.path.exists(p):
            specs[id] = json.load(open(p, encoding="utf-8"))
    start = next((k for k, s in specs.items() if "start" in s.get("spawns", {})), "lz_tank_room")
    # Cheapest first: a room costs 1, and a locked door 10 more (it opens later in play).
    import heapq
    cost, heap, order, seen = {start: 0}, [(0, start)], [], set()
    while heap:
        c, a = heapq.heappop(heap)
        if a in seen:
            continue
        seen.add(a)
        order.append(a)
        nxt = [(d["to"], 10 if d.get("locked") else 0) for d in specs[a].get("doors", [])]
        nxt += [(x["room"], 0) for e in specs[a].get("events", []) for x in e.get("do", []) if x.get("do") == "move"]
        for b, extra in nxt:
            if b in specs and c + 1 + extra < cost.get(b, 1e9):
                cost[b] = c + 1 + extra
                heapq.heappush(heap, (cost[b], b))
    order += sorted(set(specs) - seen)
    return [r for r in order if os.path.exists(os.path.join(ROOMS, r, ".draft"))]


def texts(room):
    """The room's look and each camera's description, from its BACKDROP.md."""
    md = open(os.path.join(ROOMS, room, "BACKDROP.md"), encoding="utf-8").read()
    look = re.search(r"## The room\n\n(.+?)\n", md).group(1)
    cams = {}
    for m in re.finditer(r"## Camera (\w+)\n\n.*?\n\n(.+?)\n\n", md, re.S):
        if not m.group(2).startswith("In view"):
            cams[m.group(1)] = m.group(2)
    return look, cams


def lift(img, target=0.2):
    """A dark painting brightened with a gamma curve until its mean brightness is `target`:
    the floor must stay readable in play (the model likes murk)."""
    import numpy as np
    a = np.asarray(img).astype(np.float32) / 255.0
    mean = float((a @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)).mean())
    if mean >= target or mean <= 0.0:
        return img
    g = np.log(target) / np.log(mean)
    return Image.fromarray((np.clip(a ** g, 0, 1) * 255 + 0.5).astype(np.uint8))


def post(path, data, headers):
    req = urllib.request.Request(COMFY + path, data=data, headers=headers)
    return json.loads(urllib.request.urlopen(req, timeout=60).read())


def upload(path, name):
    boundary = uuid.uuid4().hex
    body = (f"--{boundary}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\n"
            "Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + \
           f"\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{boundary}--\r\n".encode()
    return post("/upload/image", body, {"Content-Type": f"multipart/form-data; boundary={boundary}"})["name"]


def generate(image_name, prompt, seed):
    graph = {
        "1": {"class_type": "LoadImage", "inputs": {"image": image_name}},
        "2": {"class_type": "UNETLoader", "inputs": {"unet_name": MODEL, "weight_dtype": "default"}},
        "3": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "qwen_image", "device": "default"}},
        "4": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "5": {"class_type": "QwenImage21Cache", "inputs": {"model": ["2", 0], "device": "auto", "dtype": "default"}},
        "6": {"class_type": "TextEncodeQwenImage21", "inputs": {"clip": ["3", 0], "prompt": prompt, "negative_prompt": NEGATIVE,
                                                               "resolution": 0, "images.image_1": ["1", 0], "vae": ["4", 0]}},
        "7": {"class_type": "KSampler", "inputs": {"model": ["5", 0], "positive": ["6", 0], "negative": ["6", 1], "latent_image": ["6", 2],
                                                   "seed": seed, "steps": STEPS, "cfg": 1.0, "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["7", 0], "vae": ["4", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "ghostrelay/matte"}},
    }
    pid = post("/prompt", json.dumps({"prompt": graph}).encode(), {"Content-Type": "application/json"})["prompt_id"]
    while True:
        time.sleep(3)
        h = json.loads(urllib.request.urlopen(f"{COMFY}/history/{pid}", timeout=30).read())
        if pid in h:
            st = h[pid].get("status", {})
            if st.get("status_str") == "error":
                raise RuntimeError(json.dumps(st)[:800])
            out = h[pid]["outputs"].get("9", {}).get("images")
            if out:
                o = out[0]
                url = f"{COMFY}/view?filename={o['filename']}&subfolder={o['subfolder']}&type={o['type']}"
                return Image.open(io.BytesIO(urllib.request.urlopen(url, timeout=60).read())).convert("RGB")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    force, stale = "--force" in sys.argv, "--stale" in sys.argv
    order = rooms_in_order()
    rooms = [r for r in order if r in args] if args else order
    for room in rooms:
        man_path = os.path.join(SOURCE, room, "matte.json")
        man = json.load(open(man_path, encoding="utf-8")) if os.path.exists(man_path) else {}
        look, cams = texts(room)
        for cam in sorted(cams):
            render = os.path.join(ROOMS, room, f"cam_{cam}.png")
            paint = os.path.join(ROOMS, room, f"cam_{cam}_paint.png")
            if not os.path.exists(render):
                continue
            ours = cam in man
            if os.path.exists(paint) and not ours:
                print(f"{room}/{cam}: the director's painting, kept")
                continue
            done = ours and os.path.exists(paint)
            if "--list" in sys.argv:
                print(f"{room}/{cam}: {'done' if done else 'to do'}{' (render changed)' if done and man[cam]['render_md5'] != md5(render) else ''}")
                continue
            if done and not force and not (stale and man[cam]["render_md5"] != md5(render)):
                continue
            prompt = f"{STYLE}\n\nThe place: {look}\n\nThis view: {cams[cam]}"
            seed = int(hashlib.md5(f"{room}/{cam}".encode()).hexdigest()[:8], 16)
            t = time.time()
            img = generate(upload(render, f"gr_{room}_{cam}.png"), prompt, seed)
            img = lift(img.resize((1920, 1080), Image.LANCZOS))
            img.save(paint)
            man[cam] = {"model": MODEL, "text_encoder": CLIP, "steps": STEPS, "seed": seed, "render_md5": md5(render),
                        "date": time.strftime("%Y-%m-%d"), "prompt": prompt}
            os.makedirs(os.path.dirname(man_path), exist_ok=True)
            with open(man_path, "w", encoding="utf-8", newline="\n") as f:
                json.dump(man, f, indent=1, ensure_ascii=False)
                f.write("\n")
            print(f"{room}/{cam}: painted in {time.time() - t:.0f} s", flush=True)


if __name__ == "__main__":
    main()
