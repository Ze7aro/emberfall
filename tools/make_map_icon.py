"""Dibuja el ícono del mapa de campaña (assets/ui/icons/map.png), 32x32.

    python tools/make_map_icon.py

Requiere Pillow. Solo hace falta volver a correrlo para retocarlo.
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets/ui/icons/map.png"
INK = (38, 20, 24, 255)
LIGHT, MID, DARK = (240, 208, 146, 255), (214, 172, 108, 255), (160, 112, 66, 255)
TRAIL, GOAL, GOAL_LIGHT = (60, 160, 172, 255), (196, 48, 72, 255), (244, 120, 128, 255)

image = Image.new("RGBA", (32, 32))
d = ImageDraw.Draw(image)
# Tres pliegos doblados: el del medio queda más bajo y en sombra.
for x, top, fill in [(2, 5, LIGHT), (11, 8, MID), (20, 5, LIGHT)]:
    step = 3 if fill == LIGHT and x == 2 else (-3 if fill == MID else 3)
    shape = [(x, top), (x + 9, top + step), (x + 9, top + step + 19), (x, top + 19)]
    d.polygon(shape, fill=fill, outline=INK)
    d.line([(x + 1, top + 18), (x + 8, top + step + 18)], fill=DARK)
# Camino punteado hasta la cruz.
for x, y in [(5, 20), (7, 17), (10, 16), (13, 18), (16, 19), (19, 16)]:
    d.rectangle([x, y, x + 1, y + 1], fill=TRAIL)
d.line([(22, 11), (26, 15)], fill=GOAL, width=2)
d.line([(26, 11), (22, 15)], fill=GOAL, width=2)
d.point([(22, 11), (26, 11)], fill=GOAL_LIGHT)
image.save(OUT)
