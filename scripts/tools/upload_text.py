"""The ink still's "UPLOAD COMPLETE" (D-327): white letters with a black
border, over where the video's glowing words stand, so they read whole once the
still has turned to comic ink. Writes assets/scenes/upload_ink_text.png, the
still's size, transparent elsewhere.

  python scripts/tools/upload_text.py"""
from PIL import Image, ImageDraw, ImageFont

STILL = "assets/scenes/upload_ink.png"
OUT = "assets/scenes/upload_ink_text.png"
LINES = [("UPLOAD", (342, 384), 92), ("COMPLETE", (342, 466), 92)]   # text, centre, letter height (px) in the 832 x 1120 still
STROKE = 9
TILT = -2.0

w, h = Image.open(STILL).size
layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
for text, (cx, cy), size in LINES:
    font = ImageFont.truetype("assets/fonts/oxanium.ttf", size)
    try:
        font.set_variation_by_name("ExtraBold")
    except Exception:
        pass
    pad = STROKE * 2 + 10
    box = ImageDraw.Draw(layer).textbbox((0, 0), text, font=font, stroke_width=STROKE)
    tw, th = box[2] - box[0] + pad * 2, box[3] - box[1] + pad * 2
    t = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    ImageDraw.Draw(t).text((pad - box[0], pad - box[1]), text, font=font, fill=(255, 255, 255, 255), stroke_width=STROKE, stroke_fill=(0, 0, 0, 255))
    t = t.rotate(TILT, resample=Image.BICUBIC, expand=True)
    layer.alpha_composite(t, (round(cx - t.width / 2), round(cy - t.height / 2)))
layer.save(OUT)
print("wrote", OUT)
