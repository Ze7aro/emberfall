# Emberfall — Escudo abierto ovalado (3 golpes)

Perfil vertical ligeramente elíptico: ancho al 85% respecto de la altura, conservando el anclaje centrado.

Se conserva el borde y las dos filas exteriores del patrón hexagonal mediante una máscara radial. Se conserva una apertura inferior cercana a los 90° y se enderezan ligeramente las dos puntas inferiores, desplazándolas gradualmente hacia fuera y suavizando el corte. Los WEBP fuente no se modifican.

El color indica **golpes restantes**, no daño acumulado.
- 3: rojo.
- 2: azul.
- 1: verde.
- 0: ruptura y desaparición.

En los primeros impactos cambia instantáneamente el color y se reproduce un flash de 0,12 s. El último impacto fragmenta el escudo en 12 sectores durante 0,30 s. Los dos WEBP originales están incluidos sin modificación.

## Integración Godot 4
Copia la carpeta `escudo/` completa a tu proyecto. Instancia `shield.tscn` como hijo del personaje. El escudo es únicamente visual: llama a `take_hit()` desde la lógica de combate cuando el impacto sea confirmado.

```gdscript
if shield.remaining_hits > 0:
    shield.take_hit()
    return # El escudo absorbió este golpe.
# Aplicar el daño normal.
```

Usa `activate(3)` para recargar/reutilizar el escudo o `activate(1)` / `activate(2)` para niveles menores. Puedes escuchar `hits_changed(remaining)` inmediatamente después de cada golpe y `shield_broken` al concluir la animación. Sin addons.

## Sprites alternativos
- Tres PNG transparentes de 192×192, uno por estado.
- Atlas transparente de ruptura verde, 10 frames de 256×256 (5 columnas × 2 filas, 30 FPS), centrado con margen para los fragmentos.
- Recomendación: con shader solo necesitas los WEBP originales y no las variantes prerenderizadas.

## Demo
Abre project.godot en Godot 4 y ejecuta la escena principal. Golpear consume una carga y Reiniciar devuelve las tres.
