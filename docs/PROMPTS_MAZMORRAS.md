# Prompts de suelos y decorados de las mazmorras diarias

Tres temas. Luz y void van con los enemigos que ya están en `assets/personajes/enemigos/luz` y
`assets/personajes/enemigos/void`. El juego toma el arte solo al copiarlo a estas rutas
(mientras tanto usa el suelo y los decorados de la Forja y de las Criptas):

| Tema | Mazmorra | Suelo | Decorados |
|---|---|---|---|
| luz | Catacumbas Carmesí | `assets/mundo/suelos/mazmorra_luz.png` | `assets/mundo/decorados/luz/` |
| void | Profundidades de Obsidiana | `assets/mundo/suelos/mazmorra_void.png` | `assets/mundo/decorados/void/` |
| arsenal | Arsenal Maldito | `assets/mundo/suelos/mazmorra_arsenal.png` | `assets/mundo/decorados/arsenal/` |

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

### Arena de Catacumbas: piezas que faltan

Diseño acordado: mapa cerrado, más chico que la campaña, con un límite que no se
cruza y un portal en el medio de cada borde, de donde salen los enemigos. El jefe
cae del cielo. Ya están hechos el suelo y los decorados de borde: `lapida`,
`obelisco_solar`, `pilar`, `brasero` y `cristal`. Estas piezas completan el resto,
con el mismo estilo: piedra carmesí, adornos de oro y el sol grabado.

La arena ya funciona con versiones dibujadas en código; cada pieza reemplaza a la
suya en cuanto existe en `assets/mundo/decorados/luz/` con este nombre.
Obsidiana no necesita piezas nuevas: sus grietas usan `grieta_vacio.png`.

#### muro_horizontal.png (borde de arriba y de abajo; se repite a lo largo)

Pixel art game tile, 256x64, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of crimson stone props with gold trim and engraved sun symbols. Subject: a straight low wall segment of dark crimson stone blocks with a thin gold band along the top; the left and right ends cut cleanly so the segment repeats seamlessly side by side. Avoid: towers, doors, shadow on the ground, background, text.

#### muro_vertical.png (bordes izquierdo y derecho; se repite hacia abajo)

Pixel art game tile, 64x256, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of crimson stone props with gold trim and engraved sun symbols. Subject: the same low crimson stone wall seen from its side running vertically, top face visible, thin gold band; the top and bottom ends cut cleanly so it repeats seamlessly. Avoid: towers, doors, shadow on the ground, background, text.

#### esquina.png (las cuatro esquinas)

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of crimson stone props with gold trim and engraved sun symbols. Subject: a square corner tower of crimson stone, slightly taller than a low wall, with a small golden sun emblem on top. Avoid: shadow on the ground, background, text.

#### portal.png (uno por borde, en el piso)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of crimson stone props with gold trim and engraved sun symbols. Subject: a round summoning portal set into the floor, a ring of crimson stone with eight small golden sun studs, the inside a swirling pool of white-gold holy light. Lies flat on the ground so it works on any edge. Avoid: standing arch, perspective, shadow, background, text.

#### portal_activo.png (el mismo portal mientras sale un enemigo)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette. Subject: exactly the same round crimson-and-gold floor portal as before, but fully open: the light inside is brighter, overflowing past the ring with short rays of golden light. Same size and position as the closed version. Avoid: changing the ring shape, standing arch, perspective, background, text.

#### crater_luz.png (donde cae el jefe; queda en el piso)

Pixel art game decal, 192x192, transparent background, viewed from above, dark fantasy roguelike, limited palette, flat on the ground. Subject: an impact crater in crimson stone floor tiles, broken slabs pushed outward in a ring, glowing golden cracks radiating from the center. Avoid: fire, smoke, perspective, standing objects, background.

#### Campo de batalla (se pisa o es obstáculo bajo)

Para el centro del mapa sirven `calaveras`, `huesos` y `circulo_runico` (prompts
de arriba), más estas dos, que se pisan:

##### grieta_luz.png

Pixel art game decal, 128x128, transparent background, viewed from above, dark fantasy roguelike, limited palette, flat on the ground. Subject: a jagged crack across crimson floor slabs with faint golden light glowing from inside. Avoid: perspective, standing objects, background.

##### escombros.png

Pixel art game decal, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette, flat on the ground. Subject: a few small broken crimson stone chunks and a fallen golden ornament scattered on the floor. Avoid: big rocks, perspective, shadow, background.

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

## Tema arsenal — Arsenal Maldito

La mazmorra de equipamiento: una armería subterránea abandonada, piedra gris acero,
planchas de hierro remachadas y brasas naranjas de una forja que sigue encendida. Por
ahora usa los enemigos de luz y la Matriarca de Ceniza como jefa; el suelo y los
decorados son los de la Forja hasta que existan estos archivos.

### mazmorra_arsenal.png (suelo)

Seamless tileable top-down floor texture, pixel art, 256x256, dark fantasy roguelike, viewed straight from above. Subject: abandoned armory floor made of worn steel-gray stone slabs with a few riveted iron plates set between them, shallow sword scratches, thin cracks with a dim ember-orange glow inside. Low contrast, very dark overall so characters stand out. Palette: near black, cold steel gray, small muted orange accents. Avoid: perspective, shadows of objects, large central symbols, bright highlights, text, borders, visible tile seams.

### pilar.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a tall broken armory pillar of dark steel-gray stone with riveted iron bands and a rusted sword chained to its front, faint orange ember glow in the cracks. Avoid: shadow on the ground, background, text.

### lapida.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a dented iron kite shield planted upright in the ground like a tombstone, with an engraved hammer emblem and thin glowing orange cracks. Avoid: cross, shadow on the ground, background, text.

### brasero.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a black iron forge brazier full of glowing coals, with two red-hot sword blades heating inside and a small orange flame. Avoid: smoke clouds, shadow on the ground, background, text.

### cristal.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a cluster of raw ore crystals in steel blue and ember orange growing from a dark anvil-shaped rock. Avoid: purple crystals, shadow on the ground, background, text.

### calaveras.png

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a small pile of old skulls, some still wearing dented iron helmets, next to a broken axe head. Avoid: blood, shadow on the ground, background, text.

### roca_yunque.png (sólido)

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, object centered with its base at the bottom center. Subject: a heavy cursed anvil on a cracked stone block, with a glowing orange rune on its side and a hammer resting on top. Avoid: shadow on the ground, background, text.

### armas_rotas.png (se pisa)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette, flat on the ground. Subject: scattered broken swords, a snapped spear and loose chain links lying flat on the floor, dull steel with a few orange embers. Avoid: standing objects, perspective, shadow, background, text.

### huesos.png (se pisa)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette, flat on the ground. Subject: scattered old bones, an empty gauntlet and arrow tips lying flat on the floor. Avoid: standing objects, perspective, shadow, background, text.

### circulo_runico.png (se pisa)

Pixel art game decal, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette, flat on the ground. Subject: a faded blacksmith's rune circle engraved on the floor, thin orange lines with a faint glow and a crossed hammer and sword in the center, partly broken. Avoid: standing objects, perspective, shadow, background, text.

### Arena del Arsenal

Mismo mapa cerrado con un portal por borde que las Catacumbas. Mientras falten, el
juego dibuja estas piezas en código.

#### muro_horizontal.png (borde de arriba y de abajo; se repite a lo largo)

Pixel art game tile, 256x64, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of dark steel and riveted iron props with ember glow. Subject: a straight low wall of dark gray stone blocks reinforced with riveted iron plates, a thin line of ember light along the top; the left and right ends cut cleanly so it repeats seamlessly side by side. Avoid: towers, doors, shadow on the ground, background, text.

#### muro_vertical.png (bordes izquierdo y derecho; se repite hacia abajo)

Pixel art game tile, 64x256, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of dark steel and riveted iron props with ember glow. Subject: the same low iron-plated stone wall seen running vertically, top face visible, thin line of ember light; the top and bottom ends cut cleanly so it repeats seamlessly. Avoid: towers, doors, shadow on the ground, background, text.

#### esquina.png (las cuatro esquinas)

Pixel art game prop, 128x128, transparent background, 3/4 top-down view, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of dark steel and riveted iron props with ember glow. Subject: a square corner tower of iron-plated dark stone, slightly taller than a low wall, with a small rack of crossed swords on top. Avoid: shadow on the ground, background, text.

#### portal.png (uno por borde, en el piso)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette, matching a set of dark steel and riveted iron props with ember glow. Subject: a round summoning portal set into the floor, a ring of riveted iron with eight small sword hilts, the inside a slow swirl of molten orange light. Lies flat so it works on any edge. Avoid: standing arch, perspective, shadow, background, text.

#### portal_activo.png (el mismo portal mientras sale un enemigo)

Pixel art game prop, 128x128, transparent background, viewed from above, dark fantasy roguelike, 1px dark outline, limited palette. Subject: exactly the same round iron floor portal as before, but fully open: the molten light is brighter and overflows past the ring with sparks. Same size and position as the closed version. Avoid: changing the ring shape, standing arch, perspective, background, text.

#### crater_luz.png (donde cae el jefe; el nombre es fijo aunque el tema sea otro)

Pixel art game decal, 192x192, transparent background, viewed from above, dark fantasy roguelike, limited palette, flat on the ground. Subject: an impact crater in dark steel-gray floor slabs, broken plates pushed outward in a ring, molten orange cracks radiating from the center. Avoid: smoke, perspective, standing objects, background.
