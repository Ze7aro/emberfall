# Prompts de caminata: vistas opcionales

La caminata y el ataque de Cinder, el ataque de Raiken, los 5 jefes y las mazmorras luz y
void ya tienen su arte y están conectados. Todo lo que camina mira hacia donde va. Lo que
queda es opcional:

| Qué | Imágenes | Qué se ve hoy |
|---|---|---|
| Vista de espalda de los 14 héroes | 42 | Al subir se los ve en 3/4 de frente |
| Vista de espalda del glaciar | 30 | Al subir se usa la vista de costado |
| Frente y espalda de los capítulos 1 a 3 | 108 | Al subir o bajar se usa la vista de costado |

Estas vistas necesitan un cambio chico de código cuando esté el arte.

## Reglas de formato

- PNG con fondo transparente, un archivo por cuadro, con el nombre exacto de la lista.
  Si sale una tira de 3 cuadros, guardala como `sheet.png` en la misma carpeta y se corta.
- Los tres cuadros en el mismo lienzo, con el personaje del mismo tamaño y los pies en la
  misma fila. Sin sombra: la dibuja el juego.
- **Derecha es la derecha de la imagen.** Cabeza, pecho y pies tienen que apuntar al mismo
  lado.
- Los enemigos y jefes se dibujan solo mirando a la derecha: el juego los espeja.
- Usá el sprite actual del personaje como imagen de referencia.

## Vistas de espalda

Sin esto nadie camina al revés: al subir, los héroes usan el 3/4 y los enemigos la vista
de costado. Sirve para que se los vea alejarse.

### Héroes — `assets/personajes/heroes/<carpeta>/walk_up_00.png`, `walk_up_01.png`, `walk_up_02.png`

Lienzo 256×256, de espalda a la cámara.

**`variante_01_baculo (Vaelor)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a hooded mage in a purple robe carrying a tall staff with a rune ring, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_02_baculo (Azyren)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a wizard with a wide purple hat and long coat carrying a staff tipped with an ice crystal, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_03_baculo (Orven)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a wizard with a drooping purple hat and shoulder pads carrying a twisted wooden staff with a green orb, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_04_baculo (Zerath)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a wizard with a banded purple hat and heavy robe carrying a crescent moon staff with a cyan orb, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_05_arco (Sylven)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: an archer with a wide purple hat with a cyan feather, long coat and a curved bow, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_06_baculo (Halvek)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a small wizard with a pointed purple hat and scarf carrying a staff with a diamond-shaped crystal, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_07_hacha_dos_manos (Mordrak)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a heavy knight in rounded purple armor carrying a huge double-bladed axe, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_08_espadon_dos_manos (Kaelgor)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a knight with a tall-horned purple helmet carrying a huge greatsword on the shoulder, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_09_dos_hachas (Torvak)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a bulky knight in spiked purple armor with a small axe in each hand, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_10_escudo_y_espada (Theron)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a knight with a winged purple helmet, a kite shield and a straight sword, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_11_dos_pistolas (Cinder)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a slim armored gunslinger with a crested purple helmet and a silver pistol in each hand, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_12_baculo (Eldren)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a wizard with a floppy purple hat and grey-trimmed robe carrying a lantern staff, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_13_punos (Raiken)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a martial artist with spiky white hair, purple scarf, black baggy pants and purple boots, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`variante_14_dos_espadas (Darven)`**

Pixel art game character sprite, 256x256 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette, chibi proportions with a big head, 3/4 view. Subject: a knight with a crested purple helmet and coat-like armor skirt with a short sword in each hand, cyan rune accents. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

### Glaciar — `assets/personajes/enemigos/glaciar/<carpeta>/back/walk_00.png`, `walk_01.png`, `walk_02.png`

Lienzo 56×56, de espalda a la cámara.

**`cap4/yeti`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a hulking ice-blue yeti with shaggy frozen fur and big fists. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap4/frost sickle`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a small horned ice demon with a spiky back and a sickle. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap4/golem de hielo`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a stocky golem covered in sharp ice spikes. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap4/frost axe`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a horned ice warrior with a small axe. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap4/guardian de hielo`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a massive armored ice guardian with curved horns and icicles. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap6/automata arcano`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a round-headed ice automaton with rune cubes for hands. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap6/ice penguin`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a round ice penguin with rune-marked flippers. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap6/frost mage`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a small hooded frost mage with a fur-trimmed cloak and an ice wand. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap6/snowy arcane`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: a small snowy wizard with a wide pointed hat and a crystal staff. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`cap6/boss`**

Pixel art game enemy sprite, 56x56 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited icy blue palette, no anti-aliasing. Subject: an owl-like ice seraph with a halo and layered feather wings. Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

### Capítulos 1 a 3 — `assets/personajes/enemigos/<tipo>/cap<N>/front/` y `.../back/`

`walk_00.png`, `walk_01.png` y `walk_02.png` en cada carpeta. Lienzo 320×320 para los tres
cuadros. Cada prompt sirve para los tres capítulos: cambiá `[VARIANT]` por
`plain dark stone, cyan glow` (cap1), `overgrown with green moss and roots` (cap2) o
`cracked with glowing orange lava` (cap3). Para la espalda, cambiá la oración
`Walking straight TOWARDS...` por `Walking AWAY from the camera: only the back of the head and the back of the body are visible, no face, no eyes.`

**`chaser`**

Pixel art game enemy sprite, 320x320 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette. Subject: a hunched stone ghoul with a skull face, red eyes and long glowing claws, [VARIANT]. Walking straight TOWARDS the camera, face and chest visible, symmetrical front view. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`fast`**

Pixel art game enemy sprite, 320x320 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette. Subject: a slim long-eared fox-hare beast with a long wispy tail, [VARIANT]. Walking straight TOWARDS the camera, face and chest visible, symmetrical front view. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`tank`**

Pixel art game enemy sprite, 320x320 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette. Subject: a huge stone golem with a rune slab on one shoulder and a red loincloth, [VARIANT]. Walking straight TOWARDS the camera, face and chest visible, symmetrical front view. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`shooter`**

Pixel art game enemy sprite, 320x320 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette. Subject: a floating hooded wraith holding a glowing orb in one hand, [VARIANT]. Walking straight TOWARDS the camera, face and chest visible, symmetrical front view. Three frames of the same floating cycle, one image per frame: 00 = low, 01 = middle, 02 = high. Same character and size in all three. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`charger`**

Pixel art game enemy sprite, 320x320 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette. Subject: a horned armored beetle with a battering-ram snout, [VARIANT]. Walking straight TOWARDS the camera, face and chest visible, symmetrical front view. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

**`elite`**

Pixel art game enemy sprite, 320x320 canvas, transparent background, dark fantasy roguelike, 1px dark outline, limited palette. Subject: a crowned hunched stone ghoul with red eyes, long glowing claws and a burning purple aura, [VARIANT]. Walking straight TOWARDS the camera, face and chest visible, symmetrical front view. Three frames of the same walk cycle, one image per frame: 00 = one foot forward, 01 = passing pose with feet together, 02 = the other foot forward. Same character, size and position in all three, feet on the same row. Avoid: shadow on the ground, background, text, frame borders, parts of neighbouring frames, cropped weapons.

## Detalles de recorte vistos de paso

No afectan la dirección, pero se notan y se corrigen borrando píxeles en un editor:

- `variante_08_espadon_dos_manos (Kaelgor)`: `walk_left_00`, `walk_left_01`, `walk_right_00` y
  `walk_right_01` tienen un pedazo de otro cuadro debajo de los pies.
- `variante_06_baculo (Halvek)`: `attack_00` tiene un resto a la izquierda, `attack_01` está cortado de ese lado, y el
  personaje está dibujado más chico que los demás.
- `idle.png` de los tres jefes: resto de la pose vecina en el borde.
