# Prompts de suelos y decorados de las mazmorras diarias

Dos temas nuevos, con los enemigos que ya están en `assets/personajes/enemigos/luz` y
`assets/personajes/enemigos/void`. El juego toma el arte solo al copiarlo a estas rutas
(mientras tanto usa el suelo y los decorados de la Forja y de las Criptas):

| Tema | Mazmorra | Suelo | Decorados |
|---|---|---|---|
| luz | Catacumbas Carmesí | `assets/mundo/suelos/mazmorra_luz.png` | `assets/mundo/decorados/mazmorra_luz/` |
| void | Profundidades de Obsidiana | `assets/mundo/suelos/mazmorra_void.png` | `assets/mundo/decorados/mazmorra_void/` |

## Reglas de formato

- Suelo: un mosaico **sin costuras** (se repite en las cuatro direcciones), visto
  **desde arriba**, cuadrado. Pixel art de 256×256 como el glaciar, o 1024×1024 si
  sale ilustrado. En pantalla un mosaico mide 420 px de alto, así que el patrón no
  debe tener elementos grandes que se noten al repetirse. Oscuro y de poco
  contraste: los enemigos, gemas y monedas tienen que leerse encima.
- Decorados: un objeto por imagen, fondo transparente, 128×128 pixel art, vista
  3/4 desde arriba, la base del objeto apoyada abajo al centro, sin sombra pegada
  (el juego dibuja la suya).
- Los nombres de archivo importan:
  - `pilar`, `roca`, `cristal`, `lapida`, `brasero`, `calaveras`, `obelisco` y `tronco`
    son **sólidos** (el héroe y los enemigos chocan con ellos). Sirve cualquier
    sufijo: `roca_2.png`, `cristal_dorado.png`.
  - Cualquier otro nombre se dibuja en el piso y se puede pisar (`huesos`,
    `circulo_runico`, `grieta`…).
  - El menú de Mazmorras arma su escena con `pilar.png`, `lapida.png`,
    `brasero.png`, `cristal.png` y `calaveras.png`: conviene que existan esos cinco.

## Tema luz — Catacumbas Carmesí

Catacumbas de piedra carmesí oscura, invadidas por una luz dorada sagrada; los
enemigos son gólems y guardianes de oro con halos.

### mazmorra_luz.png (suelo)

Seamless tileable top-down floor texture, pixel art, 256x256, dark fantasy roguelike, viewed straight from above. Subject: ancient catacomb floor made of worn dark crimson stone slabs with thin golden mortar lines, a few faint engraved sun runes, small cracks with a dim warm golden glow inside. Low contrast, dark overall so characters stand out. Palette: deep crimson, dark maroon, muted gold accents. Avoid: perspective, shadows of objects, large central symbols, bright highlights, text, borders, visible tile seams.

### pilar.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a tall broken catacomb pillar of dark crimson stone with a thin golden band and a small glowing sun rune. Avoid: shadow on the ground, background, text.

### lapida.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: an old crimson stone tombstone with a golden halo carved on top, slightly tilted. Avoid: shadow on the ground, cross, text, background.

### brasero.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a golden ceremonial brazier burning with a soft white-gold holy flame. Avoid: orange fire, smoke clouds, shadow on the ground, background.

### cristal.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a cluster of glowing golden light crystals growing from a small crimson rock. Avoid: blue or purple crystals, shadow on the ground, background.

### calaveras.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a small pile of old skulls, one of them wearing a faded golden halo. Avoid: blood, shadow on the ground, background.

### obelisco_solar.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a short crimson obelisk topped with a golden sun disc that glows softly. Avoid: shadow on the ground, background, text.

### huesos.png (se pisa)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette, flat on the ground. Subject: scattered old bones and a broken golden chain lying flat on the floor. Avoid: skulls piled up, standing objects, shadow, background.

### circulo_runico.png (se pisa)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, limited palette, flat on the ground. Subject: a faded holy sun circle engraved on the floor, thin golden lines with a faint glow, slightly broken. Avoid: purple or blue, perspective, standing objects, background.

## Tema void — Profundidades de Obsidiana

Abismo de obsidiana negra con vetas violetas y cian; los enemigos son criaturas del
vacío (ojo flotante, polillas, hidras de cristal).

### mazmorra_void.png (suelo)

Seamless tileable top-down floor texture, pixel art, 256x256, dark fantasy roguelike, viewed straight from above. Subject: rough black obsidian floor split into irregular glassy plates, thin violet cracks with a faint glow, tiny cyan specks like distant stars inside the cracks. Low contrast, very dark overall so characters stand out. Palette: near black, deep indigo, violet, small cyan accents. Avoid: perspective, shadows of objects, large central symbols, bright areas, text, borders, visible tile seams.

### pilar.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a jagged obsidian spire with violet glowing veins and a small floating shard above it. Avoid: shadow on the ground, background, text.

### lapida.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a cracked obsidian monolith slab with a single glowing violet eye symbol carved on it. Avoid: cross, text, shadow on the ground, background.

### brasero.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a dark iron brazier holding a swirling violet void flame with cyan sparks. Avoid: orange fire, smoke clouds, shadow on the ground, background.

### cristal.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a cluster of sharp violet and cyan void crystals glowing from inside, growing from black rock. Avoid: gold, shadow on the ground, background.

### calaveras.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a small pile of skulls half swallowed by black obsidian, faint violet light in the eye sockets. Avoid: blood, shadow on the ground, background.

### roca_vacio.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a broken obsidian boulder with glassy faces and thin violet cracks. Avoid: shadow on the ground, background.

### grieta_vacio.png (se pisa)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, limited palette, flat on the ground. Subject: a jagged crack in the floor opening into a starry violet void, with tiny cyan stars inside. Avoid: perspective, standing objects, background.

### circulo_runico.png (se pisa)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, limited palette, flat on the ground. Subject: a faint summoning circle on the floor drawn in thin violet light, with an eye-shaped symbol in the center, partly faded. Avoid: gold, perspective, standing objects, background.
