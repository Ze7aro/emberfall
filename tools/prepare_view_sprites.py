"""Corta las láminas de docs/PROMPTS_CAMINATA.md y las deja listas para el juego.

    python tools/prepare_view_sprites.py            todas las de _asset_work/vistas/
    python tools/prepare_view_sprites.py vaelor     solo esa
    python tools/prepare_view_sprites.py --lista    nombres que reconoce y cuáles faltan

Quita el fondo verde, separa las poses, las lleva al tamaño del sprite actual
con los pies en la misma fila y guarda los PNG en su carpeta. Deja además
_asset_work/vistas/revisar/<nombre>.png con el resultado, para mirarlo.
Necesita Pillow y numpy.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = os.path.join(ROOT, "_asset_work", "vistas")
HEROES = "assets/personajes/heroes/"
ENEMIES = "assets/personajes/enemigos/"
BOSSES = "assets/personajes/jefes/"
DECOR = "assets/mundo/decorados/"
ATTACK = ["attack_00", "attack_01"]
WALK = ["walk_00", "walk_01", "walk_02"]
DECOR_FRAMES = 6
# Ataque de costado: "<héroe>_ataque", con la vista que mira a la derecha como medida.
SIDE_ATTACKS = {"halvek": "walk_left", "mordrak": "walk_left", "theron": "walk_right", "darven": "walk_right"}
SIDE_ATTACK_CANVAS = 384  # más ancho que el de caminar: el arma extendida no entra en 256

ROSTERS = {
    "yeti": "glaciar/cap4/yeti", "frost_sickle": "glaciar/cap4/frost sickle",
    "golem_de_hielo": "glaciar/cap4/golem de hielo", "frost_axe": "glaciar/cap4/frost axe",
    "guardian_de_hielo": "glaciar/cap4/guardian de hielo",
    "automata_arcano": "glaciar/cap6/automata arcano", "ice_penguin": "glaciar/cap6/ice penguin",
    "frost_mage": "glaciar/cap6/frost mage", "snowy_arcane": "glaciar/cap6/snowy arcane",
    "serafin": "glaciar/cap6/boss",
    **{"luz_" + k: "luz/" + k for k in ["chaser", "tank", "shooter", "charger", "elite", "boss"]},
    **{"void_" + k: "void/" + k for k in ["chaser", "fast", "tank", "shooter", "elite", "boss"]},
}
BOSS_FOLDERS = {
    "coloso_runico": "01_coloso_runico", "guardian_hueco": "02_guardian_hueco",
    "matriarca_ceniza": "03_matriarca_ceniza", "coloso_glaciar": "04_glaciar",
    "archimago_glacial": "05_glaciar_arcano",
}
DECOR_PROPS = {
    "brasero_cap1": "cap1/brasero", "brasero_cap2": "cap2/brasero", "brasero_cap3": "cap3/brasero",
    "brasero_2_cap3": "cap3/brasero_2", "roca_llameante": "cap3/roca_llameante",
    "brasero_luz": "luz/brasero", "brasero_void": "void/brasero", "grieta_vacio": "void/grieta_vacio",
}


def jobs():
    """nombre -> (filas de archivos de salida, imágenes de referencia, tipo)"""
    found = {}
    for path in sorted(glob.glob(os.path.join(ROOT, HEROES, "variante_*"))):
        folder = HEROES + os.path.basename(path) + "/"
        name = folder.split("(")[1].split(")")[0].lower()
        rows = [[folder + "%s_%s_%s.png" % (f.split("_")[0], view, f.split("_")[1]) for f in WALK + ATTACK]
                for view in ["front", "back"]]
        found[name] = (rows, [folder + "walk_right_%02d.png" % i for i in range(3)], "hero")
        if name in SIDE_ATTACKS:
            # La primera pose, de pie, solo da el tamaño: no se guarda.
            found[name + "_ataque"] = ([[None] + [folder + f + ".png" for f in ATTACK]],
                                       [folder + SIDE_ATTACKS[name] + "_00.png"], "attack")
    for kind in ["chaser", "fast", "tank", "shooter", "charger", "elite"]:
        for cap in [1, 2, 3]:
            folder = "%s%s/cap%d/" % (ENEMIES, kind, cap)
            found["%s_cap%d" % (kind, cap)] = (views(folder), [folder + f + ".png" for f in WALK], "enemy")
    for name, sub in ROSTERS.items():
        folder = ENEMIES + sub + "/"
        found[name] = (views(folder)[1:], [folder + "front/" + f + ".png" for f in WALK], "enemy")
    for name, sub in BOSS_FOLDERS.items():
        folder = BOSSES + sub + "/"
        found[name] = (views(folder), [folder + f + ".png" for f in WALK], "enemy")
    for name, sub in DECOR_PROPS.items():
        folder, stem = (DECOR + sub).rsplit("/", 1)
        rows = [["%s/anim/%s_%02d.png" % (folder, stem, i) for i in range(DECOR_FRAMES)]]
        found[name] = (rows, [DECOR + sub + ".png"], "decor")
    return found


def views(folder):
    return [[folder + view + "/" + f + ".png" for f in WALK] for view in ["front", "back"]]


def opaque(image):
    return np.asarray(image)[..., 3] > 40


def box(mask):
    ys, xs = np.where(mask.any(axis=1))[0], np.where(mask.any(axis=0))[0]
    return (xs[0], ys[0], xs[-1] + 1, ys[-1] + 1) if len(xs) else None


def remove_background(image):
    """Transparente si ya lo es; si no, borra el verde y su reborde."""
    data = np.array(image.convert("RGBA"))
    if (data[..., 3] < 40).mean() > 0.05:
        return Image.fromarray(data)
    rgb = data[..., :3].astype(int)
    corners = np.array([rgb[2, 2], rgb[2, -3], rgb[-3, 2], rgb[-3, -3]])
    key = np.median(corners, axis=0)
    if not (key[1] > 150 and key[1] > key[0] + 60 and key[1] > key[2] + 60):
        raise ValueError("el fondo no es verde ni transparente")
    distance = np.sqrt(((rgb - key) ** 2).sum(axis=2))
    clear = distance < 110
    greenish = (rgb[..., 1] > np.maximum(rgb[..., 0], rgb[..., 2]) + 40) & (distance < 190)
    for _ in range(3):  # mezcla de verde y contorno, solo pegada al fondo
        near = clear.copy()
        near[1:] |= clear[:-1]
        near[:-1] |= clear[1:]
        near[:, 1:] |= clear[:, :-1]
        near[:, :-1] |= clear[:, 1:]
        clear |= near & greenish
    data[clear] = 0
    return Image.fromarray(data)


def runs(filled):
    """Tramos seguidos con algo dibujado: [(inicio, fin)]"""
    edges = np.flatnonzero(np.diff(np.concatenate([[0], filled.astype(int), [0]])))
    return list(zip(edges[::2], edges[1::2]))


def split(mask, axis, count):
    """Separa en `count` partes por los huecos más anchos; si se tocan, en partes iguales."""
    parts = runs(mask.any(axis=axis))
    parts = [p for p in parts if p[1] - p[0] > 2]
    if len(parts) < count:
        size = mask.shape[1 - axis]
        return [(size * i // count, size * (i + 1) // count) for i in range(count)], False
    while len(parts) > count:
        gaps = [parts[i + 1][0] - parts[i][1] for i in range(len(parts) - 1)]
        i = int(np.argmin(gaps))
        parts[i:i + 2] = [(parts[i][0], parts[i + 1][1])]
    return parts, True


def feet_x(mask):
    """Centro de los pies: el cuarto de abajo del dibujo."""
    x0, y0, x1, y1 = box(mask)
    xs = np.where(mask[y1 - max(1, (y1 - y0) // 4):y1].any(axis=0))[0]
    return (xs[0] + xs[-1] + 1) / 2.0


def ask_mipmaps(target, reference):
    """Si el sprite actual se importa con mipmaps, el nuevo también: se ve chico sin bordes ásperos."""
    if os.path.exists(target + ".import") or not os.path.exists(reference + ".import"):
        return
    if "mipmaps/generate=true" in open(reference + ".import", encoding="utf8").read():
        with open(target + ".import", "w", encoding="utf8", newline="\n") as out:
            out.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\nmipmaps/generate=true\n')


def cut(name, job):
    rows, references, kind = job
    path = next(p for p in (os.path.join(SHEETS, name + e) for e in (".png", ".webp", ".jpg")) if os.path.exists(p))
    sheet = remove_background(Image.open(path))
    mask = opaque(sheet)
    bands, clean = split(mask, 1, len(rows))
    poses = []
    for band, files in zip(bands, rows):
        columns, apart = split(mask[band[0]:band[1]], 0, len(files))
        clean = clean and apart
        cells = [sheet.crop((x0, band[0], x1, band[1])) for x0, x1 in columns]
        if any(box(opaque(c)) is None for c in cells):
            raise ValueError("no encuentro las %d poses" % len(files))
        poses.append(cells)

    drawings = [Image.open(os.path.join(ROOT, r)).convert("RGBA") for r in references]
    boxes = [box(opaque(d)) for d in drawings]
    height = max(b[3] - b[1] for b in boxes)
    if kind == "attack":  # más lienzo alrededor del mismo centro: el héroe no se corre
        canvas = (SIDE_ATTACK_CANVAS, SIDE_ATTACK_CANVAS)
        feet = max(b[3] for b in boxes) + (SIDE_ATTACK_CANVAS - drawings[0].height) // 2
    elif kind == "hero" or kind == "decor" or drawings[0].size[0] == drawings[0].size[1]:
        canvas = drawings[0].size
        feet = max(b[3] for b in boxes)
    else:  # capítulos 1 a 3: recortados; un cuadrado del lado mayor conserva la escala
        side = max(max(d.size) for d in drawings)
        canvas, feet = (side, side), side
    center = canvas[0] / 2.0
    if kind == "decor":
        center = feet_x(opaque(drawings[0]))

    made, clipped = [], False
    for cells, files in zip(poses, rows):
        steps = cells if kind == "decor" else cells[:1] if kind == "attack" else cells[:3]
        scale = height / max(box(opaque(c))[3] - box(opaque(c))[1] for c in steps)
        floor = max(box(opaque(c))[3] for c in steps)
        for cell, file in zip(cells, files):
            if file is None:
                continue
            size = (max(1, round(cell.width * scale)), max(1, round(cell.height * scale)))
            small = np.array(cell.resize(size, Image.BOX if scale < 1 else Image.NEAREST))
            small[..., 3] = np.where(small[..., 3] > 110, 255, 0)
            small = Image.fromarray(small)
            x, y = round(center - feet_x(opaque(cell)) * scale), round(feet - floor * scale)
            b = box(opaque(small))
            if b[2] - b[0] <= canvas[0]:  # antes corrido que cortado
                x = min(max(x, -b[0]), canvas[0] - b[2])
            clipped = clipped or x + b[0] < 0 or x + b[2] > canvas[0] or y + b[1] < 0
            frame = Image.new("RGBA", canvas)
            frame.paste(small, (x, y))
            target = os.path.join(ROOT, file)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            frame.save(target)
            ask_mipmaps(target, os.path.join(ROOT, references[0]))
            made.append(frame)

    preview = Image.new("RGB", (canvas[0] * max(len(r) for r in rows), canvas[1] * (len(rows) + 1)), (70, 75, 85))
    for i, picture in enumerate(drawings):
        preview.paste(picture, (canvas[0] * i, canvas[1] - picture.height), picture)
    for i, frame in enumerate(made):
        preview.paste(frame, (canvas[0] * (i % len(rows[0])), canvas[1] * (1 + i // len(rows[0]))), frame)
    os.makedirs(os.path.join(SHEETS, "revisar"), exist_ok=True)
    preview.save(os.path.join(SHEETS, "revisar", name + ".png"))
    notes = ([] if clean else ["poses pegadas: cortadas en partes iguales"]) + (["algo se sale del lienzo"] if clipped else [])
    print("%-20s %d cuadros%s" % (name, len(made), "  OJO: " + ", ".join(notes) if notes else ""))


def main():
    known = jobs()
    os.makedirs(SHEETS, exist_ok=True)
    open(os.path.join(SHEETS, ".gdignore"), "a").close()  # Godot no importa las láminas
    if "--lista" in sys.argv:
        for name, (rows, _, kind) in known.items():
            files = [os.path.join(ROOT, f) for row in rows for f in row if f]
            done = all(os.path.exists(f) for f in files)
            if kind == "attack":  # ya había un ataque: el nuevo se reconoce por el lienzo
                done = done and all(Image.open(f).width == SIDE_ATTACK_CANVAS for f in files)
            print("%s %s" % ("listo " if done else "falta ", name))
        return 0
    present = [os.path.splitext(f)[0] for f in sorted(os.listdir(SHEETS)) if f.endswith((".png", ".webp", ".jpg"))]
    wanted = sys.argv[1:] or present
    if not wanted:
        print("No hay láminas en _asset_work/vistas/")
    failed = False
    for name in wanted:
        try:
            if name not in known:
                raise ValueError("nombre desconocido (ver --lista)")
            if name not in present:
                raise ValueError("no está en _asset_work/vistas/")
            cut(name, known[name])
        except ValueError as error:
            failed = True
            print("%-20s ERROR: %s" % (name, error))
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
