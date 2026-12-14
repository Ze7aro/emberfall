"""Normalize the chosen skill sprites (_sprites_revision/usar/<folder>/frame_NN.png) into assets/habilidades/efectos/<folder>/frame_NN.png.

Every sequence gets one shared canvas: the art keeps its relative size across
frames (one scale factor per sequence), is anchored the same way in every frame
and has a hard alpha, so the pixels stay crisp when Godot draws it with nearest.
Usage: python -I tools/prepare_skill_sprites.py
"""
import glob
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "_sprites_revision", "usar")
OUT = os.path.join(ROOT, "assets", "habilidades", "efectos")

# folder (under usar/ and under efectos/), canvas, anchor, fill (fraction of the canvas the largest frame uses)
JOBS = [
    ("daggers", (64, 32), "right", 1.0),
    ("shard", (64, 64), "center", 0.9),
    ("familiar_bolt", (48, 48), "right", 1.0),
    ("moons", (64, 64), "center", 1.0),
    ("aura/llama", (32, 48), "bottom", 1.0),
    ("chain/impacto", (48, 48), "center", 1.0),
    ("blizzard/esquirla", (24, 24), "center", 1.0),
    ("poison/frasco", (48, 48), "center", 0.9),
    ("poison/burbuja", (16, 16), "center", 1.0),
    ("slash", (128, 128), "center", 0.95),
    ("meteor/roca", (96, 96), "center", 1.0),
    ("meteor/marca", (128, 128), "center", 0.97),
    ("meteor/impacto", (192, 192), "center", 0.95),
    ("aegis", (192, 192), "center", 0.97),
    ("aegis/ruptura", (192, 192), "center", 0.97),
]


def hard_alpha(im, cut=96):
    r, g, b, a = im.split()
    a = a.point(lambda v: 255 if v >= cut else 0)
    return Image.merge("RGBA", (r, g, b, a))


def prepare(folder, canvas, anchor, fill):
    sources = sorted(glob.glob(os.path.join(SRC, *folder.split("/"), "frame_*.png")))
    crops = []
    for src in sources:
        im = Image.open(src).convert("RGBA")
        bbox = im.getchannel("A").getbbox()
        crops.append(im.crop(bbox))
    max_w = max(c.width for c in crops)
    max_h = max(c.height for c in crops)
    scale = min(canvas[0] * fill / max_w, canvas[1] * fill / max_h, 1.0)
    dest = os.path.join(OUT, *folder.split("/"))
    os.makedirs(dest, exist_ok=True)
    for i, crop in enumerate(crops):
        if scale < 1.0:
            size = (max(1, round(crop.width * scale)), max(1, round(crop.height * scale)))
            # Box filter averages each block of upscaled pixel art into one pixel.
            crop = crop.resize(size, Image.BOX)
        crop = hard_alpha(crop)
        x = (canvas[0] - crop.width) // 2
        y = (canvas[1] - crop.height) // 2
        if anchor == "right":
            x = canvas[0] - crop.width - (canvas[0] - round(max_w * scale)) // 2
        elif anchor == "bottom":
            y = canvas[1] - crop.height - 2
        frame = Image.new("RGBA", canvas, (0, 0, 0, 0))
        frame.alpha_composite(crop, (max(0, x), max(0, y)))
        frame.save(os.path.join(dest, f"frame_{i:02d}.png"))
    print(f"{folder:20s} {len(crops)} frames {canvas[0]}x{canvas[1]} scale={scale:.3f}")


if __name__ == "__main__":
    for job in JOBS:
        prepare(*job)
