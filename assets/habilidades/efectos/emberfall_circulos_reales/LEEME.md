# Emberfall — Círculos arcanos (arte original proporcionado)
Los tres WEBP del usuario se incluyen sin modificación. La variante grande se escala 2× con filtro nearest para conservar el pixel art.

## Tiempos
| Fase | Chico | Grande |
|---|---:|---:|
| Borde (horario, desde arriba) | 0.6 s | 1.8 s |
| Fade de detalles internos | 0.3 s | 0.9 s |
| Fade de activación (tercera imagen) | 0.1 s | 0.3 s |
| Total | 1 s | 3 s |

## Shader (recomendado)
Copia la carpeta `arcane_circles/` al proyecto de Godot. Instancia `large.tscn` o `small.tscn` y coloca en la coordenada deseada. El círculo se forma automáticamente y conserva el estado final hasta que tu lógica lo elimine. Puedes modificar las tres duraciones en el inspector, llamar a `play()` para repetirlo y escuchar la señal `formation_finished`. Si activas `auto_free` se elimina tras el tiempo indicado en `hold_after_formation`.

## Spritesheets
Copia la carpeta `spritesheets/` y asigna el archivo `small_frames.tres` o `large_frames.tres` en un AnimatedSprite2D. Elige la animación `formacion`, filtro Nearest y velocidad 1. Ambos atlas usan 30 FPS sin loop.
- Chico: 30 frames de 128×128, 6 columnas × 5 filas.
- Grande: 90 frames de 256×256, 10 columnas × 9 filas.
- Orden de lectura: izquierda a derecha y luego de arriba abajo.

## Demo
Abre `project.godot` y ejecuta la escena principal. El botón reproduce simultáneamente ambos tamaños.
