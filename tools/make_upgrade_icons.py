"""Arma los íconos de las mejoras nuevas del árbol (assets/mejoras/) en pixel
art de 64x64 ampliado a 256, con piezas del arte que ya tiene el juego.

    python tools/make_upgrade_icons.py

Requiere Pillow. Solo hace falta volver a correrlo para retocar un ícono.
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent / "assets"
OUT = ROOT / "mejoras"
N = 64
INK = (18, 12, 28, 255)


def canvas():
    image = Image.new("RGBA", (N, N))
    return image, ImageDraw.Draw(image)


def piece(path, side):
    """Una pieza del juego recortada a su dibujo y llevada a `side` px."""
    art = Image.open(ROOT / path).convert("RGBA")
    art = art.crop(art.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox())
    scale = side / max(art.size)
    art = art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))), Image.LANCZOS)
    art.putalpha(art.getchannel("A").point(lambda a: 255 if a > 110 else 0))
    return art


def put(image, art, cx, cy):
    image.alpha_composite(art, (max(0, round(cx - art.width / 2)), max(0, round(cy - art.height / 2))))


def outline(image):
    """Contorno oscuro de 1 px alrededor de todo el dibujo."""
    out = Image.new("RGBA", image.size)
    alpha = image.getchannel("A")
    shape = Image.new("RGBA", image.size, INK)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        moved = Image.new("L", image.size)
        moved.paste(alpha, (dx, dy))
        out.paste(shape, (0, 0), moved)
    out.alpha_composite(image)
    return out


def tint(art, color):
    """Pasa una pieza a los tonos de `color` y conserva sus luces."""
    out = art.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = pixels[x, y]
            light = (r * 0.3 + g * 0.59 + b * 0.11) / 255
            if light < 0.55:
                rgb = tuple(int(c * light / 0.55) for c in color)
            else:
                k = (light - 0.55) / 0.45
                rgb = tuple(int(c + (255 - c) * k) for c in color)
            pixels[x, y] = (*rgb, a)
    return out


def plus(draw, cx, cy, arm, half, color, light):
    draw.rectangle((cx - arm - 1, cy - half - 1, cx + arm + 1, cy + half + 1), fill=INK)
    draw.rectangle((cx - half - 1, cy - arm - 1, cx + half + 1, cy + arm + 1), fill=INK)
    draw.rectangle((cx - arm, cy - half, cx + arm, cy + half), fill=color)
    draw.rectangle((cx - half, cy - arm, cx + half, cy + arm), fill=color)
    draw.line((cx - half, cy - arm, cx + half, cy - arm), fill=light)
    draw.line((cx - arm, cy - half, cx - half - 1, cy - half), fill=light)


def furia():
    image, _ = canvas()
    put(image, piece("habilidades/iconos/fire.png", 60), 32, 32)
    put(image, piece("mejoras/dano.png", 50), 32, 32)
    return image


def maestria_evolutiva():
    image, draw = canvas()

    def star(radius, inner, color):
        points = []
        for i in range(16):
            r = (radius if i % 4 == 0 else radius * 0.66 if i % 2 == 0 else inner)
            points.append((32 + math.sin(i * math.pi / 8) * r, 32 - math.cos(i * math.pi / 8) * r))
        draw.polygon(points, fill=color)

    star(30, 14, (150, 84, 20, 255))
    star(28, 13, (232, 160, 48, 255))
    star(24, 11, (255, 214, 96, 255))
    draw.ellipse((19, 19, 45, 45), fill=(66, 30, 110, 255), outline=(150, 84, 20, 255))
    for y, color in ((22, (244, 226, 255, 255)), (30, (190, 130, 255, 255))):
        draw.polygon([(32, y), (41, y + 9), (41, y + 13), (32, y + 4), (23, y + 13), (23, y + 9)], fill=color)
    return outline(image)


def espinas():
    image, draw = canvas()
    for i in range(12):
        angle = i * math.pi / 6
        tip = 30 if i % 2 == 0 else 25
        side = 0.2
        base = [(32 + math.cos(angle + s) * 15, 32 + math.sin(angle + s) * 15) for s in (-side * 1.5, side * 1.5)]
        end = (32 + math.cos(angle) * tip, 32 + math.sin(angle) * tip)
        draw.polygon([base[0], end, base[1]], fill=(96, 168, 206, 255))
        draw.polygon([base[0], end, (32 + math.cos(angle) * 15, 32 + math.sin(angle) * 15)], fill=(206, 240, 255, 255))
    image = outline(image)
    put(image, outline_piece(tint(mirrored("mejoras/invencible_tras_dano.png", 34, 0.85), (60, 140, 190))), 32, 33)
    return image


def mirrored(path, side, shade):
    """El dibujo hecho con su mitad izquierda espejada (la derecha lleva un
    adorno que acá no va), con la derecha oscurecida."""
    art = Image.open(ROOT / path).convert("RGBA")
    solid = art.getchannel("A").point(lambda a: 255 if a > 60 else 0)
    bottom = solid.getbbox()[3]
    tip = solid.crop((0, bottom - 6, art.width, bottom)).getbbox()
    middle = (tip[0] + tip[2]) // 2
    left = art.crop((0, 0, middle, art.height))
    right = left.transpose(Image.FLIP_LEFT_RIGHT)
    right = Image.merge("RGBA", [c.point(lambda v: int(v * shade)) for c in right.split()[:3]] + [right.getchannel("A")])
    whole = Image.new("RGBA", (middle * 2, art.height))
    whole.paste(left, (0, 0))
    whole.paste(right, (middle, 0))
    whole = whole.crop(whole.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox())
    scale = side / max(whole.size)
    whole = whole.resize((round(whole.width * scale), round(whole.height * scale)), Image.LANCZOS)
    whole.putalpha(whole.getchannel("A").point(lambda a: 255 if a > 110 else 0))
    return whole


def outline_piece(art):
    big = Image.new("RGBA", (art.width + 2, art.height + 2))
    big.alpha_composite(art, (1, 1))
    return outline(big)


def firmeza():
    image, draw = canvas()
    for radius, color in ((29, (196, 70, 44, 255)), (24, (255, 150, 60, 255)), (19, (255, 222, 130, 255))):
        draw.arc((26 - radius, 32 - radius, 26 + radius, 32 + radius), 118, 242, fill=color, width=3)
    image = outline(image)
    put(image, outline_piece(tint(mirrored("mejoras/invencible_tras_dano.png", 50, 0.85), (76, 170, 226))), 38, 32)
    return image


def saqueador():
    image, _ = canvas()
    sword = piece("ui/icons/espada.png", 46)
    put(image, sword, 40, 24)
    put(image, sword.transpose(Image.FLIP_LEFT_RIGHT), 24, 24)
    put(image, piece("mundo/recolectables/cofre.png", 46), 32, 41)
    return image


def botiquin():
    image, draw = canvas()
    put(image, piece("mundo/recolectables/pocion.png", 58), 28, 32)
    plus(draw, 48, 46, 10, 3, (86, 214, 112, 255), (206, 255, 214, 255))
    return image


def ultimo_aliento():
    image, draw = canvas()
    heart = mirrored("mejoras/corazon_extra.png", 52, 1.0)
    pixels = heart.load()
    middle = heart.width / 2
    # La mitad derecha, apagada; entre las dos, la grieta.
    crack = [(0, 0), (0.14, 5), (0.28, -4), (0.44, 5), (0.6, -4), (0.78, 3), (1.0, 0)]
    for y in range(heart.height):
        t = y / heart.height
        for (t0, x0), (t1, x1) in zip(crack, crack[1:]):
            if t0 <= t <= t1:
                edge = middle + x0 + (x1 - x0) * (t - t0) / (t1 - t0)
        for x in range(heart.width):
            r, g, b, a = pixels[x, y]
            if a and x > edge + 1.5:
                light = (r + g + b) // 3
                pixels[x, y] = (light * 6 // 10, light * 5 // 10, light * 8 // 10, a)
            elif a and x > edge - 1.5:
                pixels[x, y] = INK
    put(image, heart, 32, 30)
    pulse = [(3, 47), (15, 47), (20, 38), (27, 58), (34, 34), (40, 51), (44, 47), (60, 47)]
    draw.line(pulse, fill=INK, width=6, joint="curve")
    draw.line(pulse, fill=(92, 230, 124, 255), width=3, joint="curve")
    return image


def sabiduria():
    image, draw = canvas()
    cover, page, shade = (44, 122, 74, 255), (244, 232, 200, 255), (204, 184, 142, 255)
    draw.polygon([(3, 30), (32, 37), (61, 30), (61, 55), (32, 62), (3, 55)], fill=cover)
    for side in (-1, 1):
        def x(value):
            return 32 + side * value
        draw.polygon([(x(0), 34), (x(9), 28), (x(25), 27), (x(25), 50), (x(9), 51), (x(0), 57)], fill=page)
        draw.polygon([(x(0), 34), (x(5), 31), (x(5), 53), (x(0), 57)], fill=shade)
        for row in (34, 39, 44):
            draw.line((x(9), row, x(21), row - 1), fill=shade, width=2)
    draw.line((32, 34, 32, 58), fill=(120, 92, 60, 255))
    image = outline(image)
    star, pen = canvas()
    points = []
    for i in range(8):
        r = 14 if i % 2 == 0 else 4.5
        points.append((32 + math.sin(i * math.pi / 4) * r, 15 - math.cos(i * math.pi / 4) * r))
    pen.polygon(points, fill=(120, 240, 150, 255))
    pen.ellipse((29, 12, 35, 18), fill=(240, 255, 240, 255))
    image.alpha_composite(outline(star))
    return image


if __name__ == "__main__":
    for make in (furia, maestria_evolutiva, espinas, firmeza, saqueador, botiquin, ultimo_aliento, sabiduria):
        make().resize((256, 256), Image.NEAREST).save(OUT / (make.__name__ + ".png"))
        print(make.__name__)
