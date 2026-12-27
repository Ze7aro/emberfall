# Prompts de vistas y decorados animados

Son 71 láminas. El juego usa cada una en cuanto está cortada; mientras falta, el personaje
sigue con su vista de costado y el decorado con el movimiento que ya tiene por código.
No hace falta hacerlas todas: el orden de abajo es el que más se nota.

| Orden | Qué | Láminas | Qué trae cada una |
|---|---|---|---|
| 1 | Héroes | 14 | Frente y espalda: caminar y atacar |
| 1b | Halvek, Mordrak, Theron y Darven | 4 | Costado: atacar |
| 2 | Jefes de campaña | 5 | Frente y espalda: caminar |
| 3 | Enemigos de los capítulos 1 a 3 | 18 | Frente y espalda: caminar |
| 4 | Enemigos del glaciar y las mazmorras | 22 | Espalda: caminar (el frente ya está) |
| 5 | Fuegos y grieta | 8 | 6 cuadros. Opcional: ya se mueven por código |

## Cómo se hace

1. Adjuntá en tu IA la **imagen de referencia** que indica cada prompt y pegá el texto.
2. Guardá la lámina en `_asset_work/vistas/` con el **nombre exacto** del título
   (`vaelor.png`). Sirven `.png`, `.webp` y `.jpg`.
3. Cortalas con:

   ```powershell
   python tools/prepare_view_sprites.py
   ```

   Quita el fondo verde, separa las poses, las lleva al tamaño del sprite actual y las
   guarda en su carpeta. `--lista` muestra las que faltan.
4. Mirá `_asset_work/vistas/revisar/<nombre>.png`: arriba está el sprite actual y abajo lo
   nuevo. Después abrí el proyecto en Godot para que lo importe.

## Qué mirar antes de aceptar una lámina

- La cantidad de filas y de poses, sin que se toquen entre ellas. Si se tocan, el
  recortador avisa con `OJO`.
- El fondo verde liso o transparente, no un cuadriculado dibujado.
- Que la fila de espalda no tenga ojos ni cara.
- El arma y la ropa iguales en todas las poses. Si cambia algo, pedile a la IA:
  `Keep exactly the same sheet, but fix pose N so it matches the others.`

En las vistas de frente y espalda, el segundo disparo de Cinder y el segundo puño de Raiken son
el mismo dibujo espejado. Por eso alcanza con el lado derecho.

## 1. Héroes

### `vaelor`

Referencia: `assets/personajes/heroes/variante_01_baculo (Vaelor)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a hooded mage in a purple robe carrying a tall staff with a rune ring, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust towards the camera, a burst of cyan light at its tip. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust away from the camera, upwards, a burst of cyan light at its tip. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `azyren`

Referencia: `assets/personajes/heroes/variante_02_baculo (Azyren)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a wizard with a wide purple hat and long coat carrying a staff tipped with an ice crystal, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust towards the camera, a burst of cyan light at its tip. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust away from the camera, upwards, a burst of cyan light at its tip. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `orven`

Referencia: `assets/personajes/heroes/variante_03_baculo (Orven)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a wizard with a drooping purple hat and shoulder pads carrying a twisted wooden staff with a green-cyan orb, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust towards the camera, a burst of cyan light at its tip. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust away from the camera, upwards, a burst of cyan light at its tip. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `zerath`

Referencia: `assets/personajes/heroes/variante_04_baculo (Zerath)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a wizard with a banded purple hat and heavy robe carrying a crescent moon staff with a cyan orb, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust towards the camera, a burst of cyan light at its tip. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust away from the camera, upwards, a burst of cyan light at its tip. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `sylven`

Referencia: `assets/personajes/heroes/variante_05_arco (Sylven)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: an archer with a wide purple hat with a cyan feather, a long coat and a curved bow, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: bow raised and string pulled back, arrow aimed towards the camera; (5) attack: string just released, bow still aimed towards the camera, no arrow. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: bow raised and string pulled back, arrow aimed away from the camera, upwards; (5) attack: string just released, bow still aimed away from the camera, upwards, no arrow. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `halvek`

Referencia: `assets/personajes/heroes/variante_06_baculo (Halvek)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a small wizard with a pointed purple hat and scarf carrying a staff with a diamond-shaped crystal, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust towards the camera, a burst of cyan light at its tip. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust away from the camera, upwards, a burst of cyan light at its tip. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `mordrak`

Referencia: `assets/personajes/heroes/variante_07_hacha_dos_manos (Mordrak)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a heavy knight in rounded purple armor carrying a huge double-bladed axe, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: axe raised over the shoulder with both hands; (5) attack: axe swung down towards the camera, wide stance. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: axe raised over the shoulder with both hands; (5) attack: axe swung down away from the camera, upwards, wide stance. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `kaelgor`

Referencia: `assets/personajes/heroes/variante_08_espadon_dos_manos (Kaelgor)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a knight with a tall-horned purple helmet carrying a huge greatsword, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: greatsword raised over the shoulder with both hands; (5) attack: greatsword swung down towards the camera, wide stance. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: greatsword raised over the shoulder with both hands; (5) attack: greatsword swung down away from the camera, upwards, wide stance. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `torvak`

Referencia: `assets/personajes/heroes/variante_09_dos_hachas (Torvak)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a bulky knight in spiked purple armor with a small axe in each hand, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: right arm raised back, ready to throw its axe; (5) attack: right arm fully extended towards the camera, axe at the end of the throw. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: right arm raised back, ready to throw its axe; (5) attack: right arm fully extended away from the camera, upwards, axe at the end of the throw. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `theron`

Referencia: `assets/personajes/heroes/variante_10_escudo_y_espada (Theron)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a knight with a winged purple helmet, a kite shield and a straight sword, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: sword pulled back, shield up; (5) attack: sword thrust towards the camera, shield at the side. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: sword pulled back, shield up; (5) attack: sword thrust away from the camera, upwards, shield at the side. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `cinder`

Referencia: `assets/personajes/heroes/variante_11_dos_pistolas (Cinder)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a slim armored gunslinger with a crested purple helmet and a silver pistol in each hand, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: both pistols raised and aimed towards the camera, no muzzle flash; (5) attack: same aiming pose, only the pistol in the RIGHT side of the image fires, with a small cyan muzzle flash. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: both pistols raised and aimed away from the camera, upwards, no muzzle flash; (5) attack: same aiming pose, only the pistol in the RIGHT side of the image fires, with a small cyan muzzle flash. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `eldren`

Referencia: `assets/personajes/heroes/variante_12_baculo (Eldren)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a wizard with a floppy purple hat and grey-trimmed robe carrying a lantern staff, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust towards the camera, a burst of cyan light at its tip. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: staff raised close to the body, charging; (5) attack: staff thrust away from the camera, upwards, a burst of cyan light at its tip. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `raiken`

Referencia: `assets/personajes/heroes/variante_13_punos (Raiken)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a martial artist with spiky white hair, a purple scarf, black baggy pants and purple boots, bare fists, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: fighting guard, both fists up, knees bent; (5) attack: straight punch towards the camera with the arm on the RIGHT side of the image, no energy effect. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: fighting guard, both fists up, knees bent; (5) attack: straight punch away from the camera, upwards with the arm on the RIGHT side of the image, no energy effect. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `darven`

Referencia: `assets/personajes/heroes/variante_14_dos_espadas (Darven)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a knight with a crested purple helmet, a coat-like armor skirt and a short sword in each hand, cyan rune accents, chibi proportions with a big head. One sheet with 2 rows and 5 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: both swords raised and crossed, ready; (5) attack: both swords slashed down towards the camera, wide stance. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward; (4) attack ready: both swords raised and crossed, ready; (5) attack: both swords slashed down away from the camera, upwards, wide stance. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

## 1b. Ataque de costado (Halvek, Mordrak, Theron y Darven)

Reemplazan los `attack_00` y `attack_01` actuales: el hacha de Mordrak, la espada de Theron y el destello de
Halvek están cortados por el borde, y el golpe de Darven parece una guardia de frente. El ataque de frente y de
espalda ya viene en su lámina de la sección 1.

Son 3 poses mirando a la **derecha** (el juego las espeja para la izquierda). La primera, de pie, solo sirve
para medir el tamaño: el recortador no la guarda. Fijate que ningún arma toque el borde de la lámina.
Guardalas como `<nombre>_ataque.png`.

### `halvek_ataque`

Referencia: `assets/personajes/heroes/variante_06_baculo (Halvek)/walk_left_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a small wizard with a pointed purple hat and scarf carrying a long staff with a diamond-shaped crystal at the top, cyan rune accents, chibi proportions with a big head. One wide sheet with 1 row and 3 columns. SIDE VIEW, three-quarter, the character faces and attacks to the RIGHT in every pose: (1) standing still, exactly the same pose as the reference image; (2) attack ready: staff raised high above the head and tilted back over the shoulder, the whole staff visible, crystal starting to glow cyan, front foot stepping forward; (3) attack: staff thrust forward horizontally to the right with both hands, body leaning into it, a compact burst of cyan rune light around the crystal, the whole staff and the whole burst visible. Same character, same weapon size and same head size in the three poses. No slash trail, no motion lines. Flat solid pure green background (#00FF00) everywhere, with very wide empty green space between poses and around the sheet edges, so that nothing touches, overlaps or gets cut off. All poses at the same scale, feet on the same line. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `mordrak_ataque`

Referencia: `assets/personajes/heroes/variante_07_hacha_dos_manos (Mordrak)/walk_left_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a heavy knight in rounded purple armor carrying a huge double-bladed axe, cyan rune accents, chibi proportions with a big head. One wide sheet with 1 row and 3 columns. SIDE VIEW, three-quarter, the character faces and attacks to the RIGHT in every pose: (1) standing still, exactly the same pose as the reference image; (2) attack ready: axe raised high behind the head with both hands, body twisted back, knees bent, the whole axe visible; (3) attack: axe swung down to the right with both hands, arms extended, axe head low in front of the front foot, body leaning forward in a wide stance, both blades fully visible. Same character, same weapon size and same head size in the three poses. No slash trail, no motion lines. Flat solid pure green background (#00FF00) everywhere, with very wide empty green space between poses and around the sheet edges, so that nothing touches, overlaps or gets cut off. All poses at the same scale, feet on the same line. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `theron_ataque`

Referencia: `assets/personajes/heroes/variante_10_escudo_y_espada (Theron)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a knight with a winged purple helmet, a kite shield and a straight sword, cyan rune accents, chibi proportions with a big head. One wide sheet with 1 row and 3 columns. SIDE VIEW, three-quarter, the character faces and attacks to the RIGHT in every pose: (1) standing still, exactly the same pose as the reference image; (2) attack ready: sword pulled back at shoulder height with its tip pointing to the right, elbow behind the body, shield held in front, knees bent; (3) attack: deep lunge to the right, sword arm fully extended, the full length of the blade pointing straight to the right with its sharp tip visible, shield pulled back against the body. Same character, same weapon size and same head size in the three poses. No slash trail, no motion lines. Flat solid pure green background (#00FF00) everywhere, with very wide empty green space between poses and around the sheet edges, so that nothing touches, overlaps or gets cut off. All poses at the same scale, feet on the same line. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `darven_ataque`

Referencia: `assets/personajes/heroes/variante_14_dos_espadas (Darven)/walk_right_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a knight with a crested purple helmet, a coat-like armor skirt and a short sword in each hand, cyan rune accents, chibi proportions with a big head. One wide sheet with 1 row and 3 columns. SIDE VIEW, three-quarter, the character faces and attacks to the RIGHT in every pose: (1) standing still, exactly the same pose as the reference image; (2) attack ready: both swords raised high and pulled back behind the shoulders, arms open, chest forward, knees bent; (3) attack: lunging to the right, both arms extended forward, the two swords crossing in an X in front of the body, at arm's length to the right, coat flying back, both blades fully visible. The body stays turned to the right, this is a strike, not a frontal guard. Same character, same weapon size and same head size in the three poses. No slash trail, no motion lines. Flat solid pure green background (#00FF00) everywhere, with very wide empty green space between poses and around the sheet edges, so that nothing touches, overlaps or gets cut off. All poses at the same scale, feet on the same line. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

## 2. Jefes de campaña

### `coloso_runico`

Referencia: `assets/personajes/jefes/01_coloso_runico/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a colossal purple stone golem with cyan runes and a glowing diamond core. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `guardian_hueco`

Referencia: `assets/personajes/jefes/02_guardian_hueco/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a tall hollow armored knight in dark purple with a tattered cape and a huge halberd. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `matriarca_ceniza`

Referencia: `assets/personajes/jefes/03_matriarca_ceniza/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a tall horned priestess in a long purple and gold robe with several arms and an ember core. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `coloso_glaciar`

Referencia: `assets/personajes/jefes/04_glaciar/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a colossal ice-spiked armored beast holding a huge ice halberd. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `archimago_glacial`

Referencia: `assets/personajes/jefes/05_glaciar_arcano/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: an ice archmage angel with a halo, crystal wings and a tattered robe. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

## 3. Enemigos de los capítulos 1 a 3

### `chaser_cap1`

Referencia: `assets/personajes/enemigos/chaser/cap1/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a hunched stone ghoul with a skull face, red eyes and long glowing claws, dark stone, cold cyan glow. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `chaser_cap2`

Referencia: `assets/personajes/enemigos/chaser/cap2/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a hunched stone ghoul with a skull face, red eyes and long glowing claws, overgrown with green-brown moss and roots (dull olive moss, clearly different from the background). One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `chaser_cap3`

Referencia: `assets/personajes/enemigos/chaser/cap3/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a hunched stone ghoul with a skull face, red eyes and long glowing claws, cracked with glowing orange lava. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `fast_cap1`

Referencia: `assets/personajes/enemigos/fast/cap1/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a slim long-eared fox-hare beast on four legs with a long wispy tail, dark stone, cold cyan glow. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `fast_cap2`

Referencia: `assets/personajes/enemigos/fast/cap2/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a slim long-eared fox-hare beast on four legs with a long wispy tail, overgrown with green-brown moss and roots (dull olive moss, clearly different from the background). One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `fast_cap3`

Referencia: `assets/personajes/enemigos/fast/cap3/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a slim long-eared fox-hare beast on four legs with a long wispy tail, cracked with glowing orange lava. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `tank_cap1`

Referencia: `assets/personajes/enemigos/tank/cap1/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a huge stone golem carrying a rune slab on one shoulder, with a red loincloth, dark stone, cold cyan glow. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `tank_cap2`

Referencia: `assets/personajes/enemigos/tank/cap2/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a huge stone golem carrying a rune slab on one shoulder, with a red loincloth, overgrown with green-brown moss and roots (dull olive moss, clearly different from the background). One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `tank_cap3`

Referencia: `assets/personajes/enemigos/tank/cap3/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a huge stone golem carrying a rune slab on one shoulder, with a red loincloth, cracked with glowing orange lava. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `shooter_cap1`

Referencia: `assets/personajes/enemigos/shooter/cap1/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a floating hooded wraith without legs, holding a glowing orb in one hand, dark stone, cold cyan glow. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) robe tatters drifting left; (2) robe tatters hanging straight; (3) robe tatters drifting right, always at the same height. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) robe tatters drifting left; (2) robe tatters hanging straight; (3) robe tatters drifting right, always at the same height. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `shooter_cap2`

Referencia: `assets/personajes/enemigos/shooter/cap2/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a floating hooded wraith without legs, holding a glowing orb in one hand, overgrown with green-brown moss and roots (dull olive moss, clearly different from the background). One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) robe tatters drifting left; (2) robe tatters hanging straight; (3) robe tatters drifting right, always at the same height. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) robe tatters drifting left; (2) robe tatters hanging straight; (3) robe tatters drifting right, always at the same height. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `shooter_cap3`

Referencia: `assets/personajes/enemigos/shooter/cap3/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a floating hooded wraith without legs, holding a glowing orb in one hand, cracked with glowing orange lava. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) robe tatters drifting left; (2) robe tatters hanging straight; (3) robe tatters drifting right, always at the same height. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) robe tatters drifting left; (2) robe tatters hanging straight; (3) robe tatters drifting right, always at the same height. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `charger_cap1`

Referencia: `assets/personajes/enemigos/charger/cap1/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a horned armored beetle with a battering-ram snout, on six legs, dark stone, cold cyan glow. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `charger_cap2`

Referencia: `assets/personajes/enemigos/charger/cap2/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a horned armored beetle with a battering-ram snout, on six legs, overgrown with green-brown moss and roots (dull olive moss, clearly different from the background). One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `charger_cap3`

Referencia: `assets/personajes/enemigos/charger/cap3/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a horned armored beetle with a battering-ram snout, on six legs, cracked with glowing orange lava. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `elite_cap1`

Referencia: `assets/personajes/enemigos/elite/cap1/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a crowned hunched stone ghoul with red eyes, long glowing claws and a burning aura, dark stone, cold cyan glow. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `elite_cap2`

Referencia: `assets/personajes/enemigos/elite/cap2/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a crowned hunched stone ghoul with red eyes, long glowing claws and a burning aura, overgrown with green-brown moss and roots (dull olive moss, clearly different from the background). One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `elite_cap3`

Referencia: `assets/personajes/enemigos/elite/cap3/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Subject: a crowned hunched stone ghoul with red eyes, long glowing claws and a burning aura, cracked with glowing orange lava. One sheet with 2 rows and 3 columns. TOP ROW, FRONT VIEW, facing straight towards the camera, face and chest visible: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. BOTTOM ROW, BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

## 4. Enemigos del glaciar y las mazmorras (solo espalda)

Son sprites chicos (56 y 72 px): cuanto más simple el dibujo, mejor queda.

**Glaciar Eterno (capítulo 4)**

### `yeti`

Referencia: `assets/personajes/enemigos/glaciar/cap4/yeti/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a hulking ice-blue yeti with shaggy frozen fur and big fists. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `frost_sickle`

Referencia: `assets/personajes/enemigos/glaciar/cap4/frost sickle/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a small horned ice demon with a spiky back and a sickle. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `golem_de_hielo`

Referencia: `assets/personajes/enemigos/glaciar/cap4/golem de hielo/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a stocky golem covered in sharp ice spikes. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `frost_axe`

Referencia: `assets/personajes/enemigos/glaciar/cap4/frost axe/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a horned ice warrior with a small axe. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `guardian_de_hielo`

Referencia: `assets/personajes/enemigos/glaciar/cap4/guardian de hielo/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a massive armored ice guardian with curved horns and icicles. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

**Glaciar Arcano (capítulo 5)**

### `automata_arcano`

Referencia: `assets/personajes/enemigos/glaciar/cap6/automata arcano/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a round-headed ice automaton with rune cubes for hands. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `ice_penguin`

Referencia: `assets/personajes/enemigos/glaciar/cap6/ice penguin/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a round ice penguin with rune-marked flippers. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `frost_mage`

Referencia: `assets/personajes/enemigos/glaciar/cap6/frost mage/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a small hooded frost mage with a fur-trimmed cloak and an ice wand. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `snowy_arcane`

Referencia: `assets/personajes/enemigos/glaciar/cap6/snowy arcane/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a small snowy wizard with a wide pointed hat and a crystal staff. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `serafin`

Referencia: `assets/personajes/enemigos/glaciar/cap6/boss/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: an owl-like ice seraph with a halo and layered feather wings. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

**Catacumbas Carmesí**

### `luz_chaser`

Referencia: `assets/personajes/enemigos/luz/chaser/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a hunched golden ghoul with long pale claws. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `luz_tank`

Referencia: `assets/personajes/enemigos/luz/tank/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a blocky golden sandstone golem. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `luz_shooter`

Referencia: `assets/personajes/enemigos/luz/shooter/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a golden warrior with a spiky feathered mane. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `luz_charger`

Referencia: `assets/personajes/enemigos/luz/charger/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a golden armored tortoise beast with a horned shell. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `luz_elite`

Referencia: `assets/personajes/enemigos/luz/elite/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a small pale guardian with big curled golden ram horns. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `luz_boss`

Referencia: `assets/personajes/enemigos/luz/boss/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a golden winged guardian with a halo. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

**Profundidades de Obsidiana**

### `void_chaser`

Referencia: `assets/personajes/enemigos/void/chaser/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a hunched dark purple ghoul with pale claws. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `void_fast`

Referencia: `assets/personajes/enemigos/void/fast/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a blue and violet moth with big wings. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `void_tank`

Referencia: `assets/personajes/enemigos/void/tank/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a spiked purple crab-like beast. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `void_shooter`

Referencia: `assets/personajes/enemigos/void/shooter/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a three-headed cyan and violet serpent. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `void_elite`

Referencia: `assets/personajes/enemigos/void/elite/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a dark purple armored automaton with glowing violet eyes. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

### `void_boss`

Referencia: `assets/personajes/enemigos/void/boss/front/walk_00.png`

```text
Use the attached image as the exact character reference: same design, colors, outfit, weapon, proportions and pixel-art style. Pixel art game sprite sheet, dark fantasy roguelike, crisp dark outline, limited palette, no blur. Very low resolution chunky pixel art, big readable shapes, few details. Subject: a floating giant eyeball on a cyan rune ring with small tentacles; from behind, only the smooth back of the eyeball. One sheet with 1 row and 3 columns. BACK VIEW, facing straight away from the camera: only the back of the head and the back of the body are visible, no face, no eyes: (1) walking, left foot forward; (2) feet together, passing pose; (3) walking, right foot forward. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between poses so that nothing touches or overlaps. All poses at the same scale, feet on the same line within each row. Avoid: shadow on the ground, pure bright green on the character, gradients, scenery, text, labels, numbers, grid lines, frame borders, cropped weapons.
```

## 5. Fuegos y grieta (opcional)

### `brasero_cap1`

Referencia: `assets/mundo/decorados/cap1/brasero.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: a dark stone brazier with violet fire. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the flames change from frame to frame, a smooth seamless loop: they lick, lean and split into small tongues, with a few sparks. The object under the flames is IDENTICAL in every frame. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

### `brasero_cap2`

Referencia: `assets/mundo/decorados/cap2/brasero.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: a stone brazier wrapped in roots with teal fire. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the flames change from frame to frame, a smooth seamless loop: they lick, lean and split into small tongues, with a few sparks. The object under the flames is IDENTICAL in every frame. The fire is teal-cyan, clearly different from the green background. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

### `brasero_cap3`

Referencia: `assets/mundo/decorados/cap3/brasero.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: an iron brazier with orange fire. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the flames change from frame to frame, a smooth seamless loop: they lick, lean and split into small tongues, with a few sparks. The object under the flames is IDENTICAL in every frame. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

### `brasero_2_cap3`

Referencia: `assets/mundo/decorados/cap3/brasero_2.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: an iron brazier wrapped in dry roots with orange fire. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the flames change from frame to frame, a smooth seamless loop: they lick, lean and split into small tongues, with a few sparks. The object under the flames is IDENTICAL in every frame. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

### `roca_llameante`

Referencia: `assets/mundo/decorados/cap3/roca_llameante.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: a ring of volcanic rocks with fire inside. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the flames change from frame to frame, a smooth seamless loop: they lick, lean and split into small tongues, with a few sparks. The object under the flames is IDENTICAL in every frame. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

### `brasero_luz`

Referencia: `assets/mundo/decorados/luz/brasero.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: a golden chalice brazier with white-golden fire. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the flames change from frame to frame, a smooth seamless loop: they lick, lean and split into small tongues, with a few sparks. The object under the flames is IDENTICAL in every frame. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

### `brasero_void`

Referencia: `assets/mundo/decorados/void/brasero.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: a black horned brazier with violet fire and cyan wisps. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the flames change from frame to frame, a smooth seamless loop: they lick, lean and split into small tongues, with a few sparks. The object under the flames is IDENTICAL in every frame. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

### `grieta_vacio`

Referencia: `assets/mundo/decorados/void/grieta_vacio.png`

```text
Use the attached image as the exact reference: same object, colors, size, angle and pixel-art style. Pixel art game prop animation sheet, crisp dark outline, no blur. Subject: a jagged crack in the ground opening into a violet starry void, seen from above. One sheet with 1 row and 6 columns: 6 frames of the same animation. Only the light inside changes from frame to frame, a smooth seamless loop: it dims, swells and the stars inside drift slightly. The outline of the crack is IDENTICAL in every frame. Flat solid pure green background (#00FF00) everywhere, with wide empty green space between frames so that nothing touches. Same scale and same base line in all frames. Avoid: shadow on the ground, gradients, scenery, text, labels, numbers, grid lines, frame borders.
```

## Detalles de recorte vistos de paso

- `variante_06_baculo (Halvek)`: `attack_00` tiene un resto a la izquierda, `attack_01` está cortado de ese lado
  (se arregla con `halvek_ataque`, sección 1b), y el personaje está dibujado más chico que los demás.
- `idle.png` de los tres primeros jefes: resto de la pose vecina en el borde.
