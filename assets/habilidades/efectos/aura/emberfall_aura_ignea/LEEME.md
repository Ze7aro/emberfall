# Emberfall — Aura ígnea
Efecto original de fuego en pixel art: anillo irregular, llamas pequeñas que oscilan, brasas dispersas y centro transparente. Ciclo de 1,2 segundos, continuo y sin cortes.

## Godot 4 (shader)
Copia la carpeta `aura/` a tu proyecto e instancia `aura_ignea.tscn` como hijo del personaje, o en el nodo de efectos del suelo que siga su posición. El z_index es -1 para dibujar debajo del personaje; ajusta las capas del juego según corresponda.

Propiedades del inspector: radio horizontal en píxeles (`radius_px`), duración del ciclo (`cycle_seconds`), proporción vertical (`vertical_ratio`), opacidad (`effect_opacity`) y reproducción (`playing`). Para cambios en ejecución, usa `set_radius()`, `set_opacity()` y `set_vertical_ratio()`. El radio visual debe ajustarse a la lógica de daño existente; el efecto no aplica daño por sí solo.

## Alternativa con AnimatedSprite2D
Copia `sprites/` y asigna `aura_ignea_frames.tres` al SpriteFrames de un AnimatedSprite2D. Selecciona la animación `aura` con autoplay y filtro Nearest. El atlas tiene 36 cuadros de 256×256, en 6 columnas y 6 filas, 30 fps y loop.

## Demo
Abre `project.godot` y ejecuta la escena principal.
