# Sprites y efectos por código para habilidades

- Estado: en curso
- Ticket del roadmap: relacionado con PLAN_FINALIZACION.md §6.5 y §8
- Pedido original: integrar sprites principales en las habilidades que hoy dibujan su cuerpo por código, manteniendo efectos e impactos generados por código.
- Última actualización: 2026-11-20

## Resultado esperado

Las habilidades activas con silueta principal dibujada por código usan sprites animados como cuerpo principal y conservan por código el movimiento, brillo, estelas, anticipación, impactos y efectos de evolución. Si falta arte, el fallback actual sigue visible.

## Alcance

Incluye Dagas Rúnicas, Lunas Orbitales, Aura Ígnea, Cadena Eléctrica, Frasco Tóxico, Ventisca, Tajo Sombrío, Lluvia de Meteoros, Esquirla Errante y Égida Rúnica. Familiar Espectral y Hacha Bumerán ya cargan arte; sus efectos complementarios permanecen por código.

El usuario producirá los sprites. El código los integrará y conservará los efectos que se dibujan en tiempo real.

No incluye cambios de daño, frecuencia, alcance, colisiones, estados, equilibrio ni arte de terceros.

## Estado observado

- `scripts/components/vfx_art.gd` carga `frame_NN.png` (desde `frame_00`) bajo `assets/habilidades/efectos/<carpeta>/`, con caché.
- `scripts/components/fx_kit.gd` centraliza brillo aditivo, destellos, estelas, elipses y color de evolución.
- Varias habilidades dibujan con mezcla aditiva; un sprite dibujado ahí pierde el contorno oscuro.

## Decisiones y supuestos

- Confirmado: el usuario crea los sprites; esta tarea cubre integración, animación y efectos/impactos por código.
- Convención: `assets/habilidades/efectos/<carpeta>/frame_00.png`, `frame_01.png`…; un lienzo común por secuencia, fondo transparente, arte centrado (la llama apoya en la base; daga y disparo alinean la punta a la derecha).
- Carpetas: `daggers`, `shard`, `familiar_bolt`, `moons`, `aura/llama`, `chain/impacto`, `blizzard/esquirla`, `poison/frasco`, `poison/burbuja`, `slash`, `meteor/roca`, `meteor/marca`, `meteor/impacto`, `aegis`, `aegis/ruptura`.
- Selección (2026-11-20) entre dos tandas del usuario: opción A para dagas, disparo del familiar, lunas, llama, impacto de cadena, esquirla de ventisca, burbuja y roca; opción B para esquirla errante, frasco, tajo, marca e impacto de meteoro, égida y su ruptura. Motivos: lectura al tamaño real, centrado entre cuadros y defectos (agujero negro en el centro, letras legibles como texto, disco opaco).
- Los originales elegidos quedan en `_sprites_revision/usar/` con los nombres y carpetas finales; el resto en `_sprites_revision/quitar/`. `_sprites_revision/.gdignore` evita que Godot los importe.
- El usuario se encarga de redimensionar los originales. `tools/prepare_skill_sprites.py` lleva cada secuencia de `usar/` a su lienzo final en `assets/` (escala común por secuencia, filtro de caja, alfa duro); los cuadros actuales en `assets/` salen de ese script y se reemplazan cuando lleguen los redimensionados.
- Sprites sobre nodos aditivos: `EmberfallVfxArt.sprite_layer()` agrega un hijo con mezcla normal (`sprite_layer.gd`) que dibuja el arte; el padre conserva brillo, estelas y chispas aditivas.
- Impactos (cadena, meteoro, ruptura de égida) bajan a 60 % de opacidad con «Reducir temblor y destellos» (`EmberfallVfxArt.flash_alpha()`).
- Meteoro: con arte de impacto, el nodo vive 0,36 s tras caer solo para dibujarlo; el daño sigue ocurriendo una vez en `_land()`.

## Riesgos

- Algunas habilidades son zonas o eventos de área y necesitan varias piezas de arte, no un único sprite.
- El impacto debe ser legible sin tapar al héroe; limitar destellos simultáneos y respetar «Reducir temblor y destellos».
- Verificar el rendimiento en Android cuando se integren todas las secuencias.
- La marca del meteoro (opción B) tiene relleno opaco en su último cuadro; se dibuja al 80 % de opacidad. El impacto (opción B) tiene un centro oscuro.
- La daga (opción A) es acero oscuro y depende del brillo para leerse sobre el suelo.

## Unidades de trabajo

- [x] Base de animación por cuadros y primera integración vertical en proyectiles (Dagas, Esquirla, proyectil del Familiar), con estela/brillo/impacto por código y fallback actual.
- [x] Integrar arte orbital y mantener órbita, orden de profundidad, estela y daño por código.
- [x] Integrar cuerpo y elementos de fuego, veneno y Ventisca; mantener zonas, estados, brillo, partículas e impactos por código.
- [x] Integrar Cadena Eléctrica y Tajo Sombrío; mantener trazado, barrido e impacto por código.
- [x] Integrar marcas, caída e impacto de Meteoros; mantener telegráfico, daño y explosión por código.
- [x] Integrar el sprite de Égida; mantener carga, bloqueo y ruptura por código.
- [ ] Revisar el conjunto con los sprites redimensionados por el usuario, en partida real y en Android, y documentar comprobación visual y de carga.

## Evidencia

- Exploración inicial del catálogo, scripts de componentes, cargador de arte y efectos compartidos realizada el 2026-11-17.
- 2026-11-20: `godot --headless --path . --import` termina sin errores de parseo ni recursos faltantes tras agregar las 15 secuencias y `sprite_layer.gd`.
- 2026-11-20: escena de prueba (script SceneTree con SubViewport 900×520, nodos de cada habilidad con estado fijado a mano) dibuja las 10 habilidades con sprite: dagas, esquirla, disparo, luna, llamas del aura, impacto de cadena, frasco, charco con burbujas, ventisca con esquirlas, tajo a ambos lados (el derecho espejado), marca y roca del meteoro, marca de Cataclismo, impacto, égida con el héroe visible y ruptura.
- No comprobado: partida real con daño y enemigos, evoluciones salvo Cataclismo, «Reducir temblor y destellos», 390×844 en dispositivo y rendimiento en Android.

## Próximo paso

Cuando el usuario entregue los originales redimensionados en `_sprites_revision/usar/`, correr `python -I tools/prepare_skill_sprites.py`, reimportar en Godot y revisar escala y lectura en una partida real (incluidas evoluciones y la opción de reducir destellos). Luego borrar `_sprites_revision/quitar/` si el usuario lo confirma.
