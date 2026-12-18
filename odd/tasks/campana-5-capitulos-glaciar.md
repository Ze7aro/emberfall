# Campaña en 5 capítulos × 3 subcapítulos, con glaciar

- Estado: completo (pendiente: arte de jefes del glaciar)
- Ticket del roadmap: no aplica
- Pedido original: "Cap 1–3 con 3 subcaps cada uno, mismos enemigos y mismo suelo; Cap 4 (glaciar) con 3 subcaps; Cap 5 (glaciar V2) con 3 subcaps. La versión 2 son los enemigos que están ahora en glaciar cap6." Integrar el arte de `assets/personajes/enemigos/glaciar` y `assets/mundo` (suelo y decorados del glaciar).
- Última actualización: 2026-12-17

## Resultado esperado

- La campaña tiene 15 etapas: capítulos 1–5 con 3 subcapítulos cada uno. Dentro de un capítulo se repiten el suelo, los decorados y el plantel de enemigos.
- Los capítulos 4 (Glaciar) y 5 (Glaciar arcano) usan su propio suelo, sus decorados y los sprites nuevos con vista de frente y de perfil.
- La dificultad base sube por capítulo (+15 % de vida) y por subcapítulo (+5 %).
- Los jefes de los capítulos 4 y 5 tienen una carpeta preparada. Mientras no haya arte, usan uno existente teñido de hielo.

## Alcance

Incluye:

- Catálogo de capítulos con datos de campaña: nombre, suelo, tinte, decorados, plantel, jefe y curva.
- 15 etapas con nombres, mezclas de enemigos y ritmo de aparición.
- Plantel por capítulo, vista frente/perfil y filtrado nítido para el pixel art.
- Colisión de los decorados nuevos.
- Diorama y tarjetas del menú para los capítulos 4–5.
- Regresiones automatizadas.

No incluye:

- Arte de los jefes del glaciar (lo hace el usuario).
- Sets de equipo de los capítulos 4–5 (por ahora sueltan piezas sin set).
- Mazmorras nuevas.

## Estado observado

- `GameState.STAGE_COUNT = 10`; `HomeScreen` usa `chapter = 1 + i/4`, así que había 4/4/2 etapas por capítulo.
- La dificultad no dependía de la etapa: `_difficulty_multiplier()` solo aplica el modificador de mazmorra.
- El arte se busca como `enemigos/<arquetipo>/capN/walk_XX.png`. El filtrado es lineal con mipmaps.
- Suelos, tintes, decorados, jefes y diorama solo conocen los capítulos 1–3.
- `glaciar/cap5` es idéntico byte a byte a `glaciar/cap4`. Los suelos `cap4/5/6_glaciar.png` son idénticos entre sí, y también las carpetas `decorados/cap4/5/6`.

## Decisiones y supuestos

- Confirmado: curva por capítulo, multiplicador `1 + 0.15·(cap−1) + 0.05·(sub−1)`, solo en etapas de campaña; las mazmorras quedan igual.
- Confirmado: el capítulo 5 usa los enemigos de `glaciar/cap6` (V2).
- Confirmado: el usuario hace el arte de los jefes del glaciar.
- Supuesto reversible: los índices de etapa 1–9 conservan su mezcla de enemigos y su ritmo. Las partidas guardadas mantienen su progreso por índice, sin migración.
- Supuesto reversible: las mazmorras se desbloquean al terminar la etapa 9 (fin del capítulo 3; antes era la 10).
- Supuesto reversible: el daño de contacto sigue medido en corazones. La curva escala vida, velocidad (como ya hacía el tiempo) y vida del jefe.
- Supuesto reversible: los nombres de las etapas nuevas.
- Supuesto reversible: el arco de ruinas y el arbusto se atraviesan; el obelisco y el tronco bloquean.

## Riesgos

- Guardado: `highest_stage_cleared` se recorta a `STAGE_COUNT`. Los requisitos `stage_07`–`stage_10` de personajes ahora caen en otro capítulo.
- Balance: los capítulos 2–3 se endurecen (×1.15 a ×1.40).
- Exportación: el arte se carga por rutas dinámicas; `export_filter=all_resources` lo incluye.

## Unidades de trabajo

- [x] Catálogo de capítulos y etapas (`scripts/data/chapter_catalog.gd`), con 15 etapas en el menú, curva de dificultad y regresiones.
- [x] Mundo por capítulo: suelo, tinte, decorados y colisiones de 4–5; diorama y tarjetas.
- [x] Plantel por capítulo con vista frente/perfil y filtrado nítido; el mini-jefe usa el élite del plantel. El bestiario no lista todavía a los enemigos del glaciar.
- [x] Jefes de 4–5: `Variant.GLACIAL` / `GLACIAL_ARCANE`, carpetas `jefes/04_glaciar/` y `jefes/05_glaciar_arcano/`, con respaldo teñido.
- [x] Verificación: carga headless, pruebas y capturas de combate en 390×844 y 768×1024.

## Evidencia

- `tools/run_tests.gd`: 1444 correctas, 0 fallidas. Pruebas nuevas: `campaign_chapters`, `chapter_art` y `campaign_save_progress`.
- `tools/check_translations.gd`: los nombres nuevos están traducidos. Quedan 4 textos sin traducir que no son de esta tarea ("Ajustes" y textos del códice).
- Capturas (script temporal, fuera del repo): combate en las etapas 10 (4-1) y 13 (5-1) a 390×844 y en la 13 a 768×1024; menú en las etapas 10 y 13. Se ven el plantel correcto, las vistas de frente y de perfil, píxeles nítidos, decorados del glaciar, el mini-jefe con el arte del élite, "Capítulo 4 · Nivel 1" y 15 puntos en el carrusel.
- Se borraron los duplicados que no se usaban (`enemigos/glaciar/cap5/`, `decorados/cap6/`, `suelos/cap6_glaciar.png`), tras confirmar por MD5 que eran copias de cap4. La reimportación queda sin avisos y las pruebas siguen en 1444/0.

## Próximo paso

- Usuario: arte de los jefes en `assets/personajes/jefes/04_glaciar/` y `05_glaciar_arcano/` (`idle.png`, `attack_01.png`, `attack_02.png`). Luego ajustar `facing` en `VARIANT_INFO`.
- Opcional: los enemigos del glaciar en el bestiario y los sets de equipo de los capítulos 4–5.
