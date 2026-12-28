# Separación de campañas: Normal, Heroica y Alteradas

- Estado: en pausa por decisión del usuario (ver `docs/MEJORAS_PENDIENTES.md`)
- Ticket del roadmap: no aplica
- Pedido original: "Antes de aplicar esos cambios estaría bueno separar bien cada campaña para que se entienda cuando una tiene las archligths o cuales superaste." Aprobado: primero el mapa con la campaña normal; Heroica y Alteradas después.
- Última actualización: 2026-12-27

## Resultado esperado

Un mapa de campaña, abierto desde Inicio, donde se ve de un vistazo qué etapas se superaron, cuál sigue y
cuáles están bloqueadas. Cada campaña tendrá su pestaña, color y progreso propios.

## Alcance

Incluye (unidad 1): mapa con la campaña normal, estado superada / siguiente / bloqueada, elegir etapa desde
el mapa, y el nombre de la campaña en Inicio y en el resultado.

Unidad 2: campaña heroica con diez reglas y premios propios. Los sellos quedaron fuera por decisión del usuario.

No incluye: zonas alteradas (unidad 3).

## Decisiones y supuestos

- Confirmado: Heroica y Alteradas no se muestran hasta que se puedan jugar; con una sola campaña no hay pestañas.
- Confirmado: ganar una zona alterada no marcará la etapa como superada en Normal ni en Heroica.
- Colores: Normal turquesa (`ACCENT`), Heroica rojo, Alteradas violeta. Dorado = superada.
- Confirmado: la heroica se abre capítulo por capítulo al superarlo en normal.
- El progreso no cambia de formato: sale de `highest_stage_cleared` (`GameState.is_stage_cleared`).
- La heroica usa su propio tipo de partida (`heroic`, `HeroicCatalog`); su progreso son sus claves `heroic_N` en `first_clears`.
- Reglas confirmadas por el usuario: por capítulo, la etapa 1 usa la primera, la 2 la segunda y la 3 las dos. Están en `HeroicCatalog`.
- El ×1,5 sube la vida, no la velocidad: con las dos, al final de la 5-3 los enemigos llegarían a 348 (255 en la normal) contra los 220 del héroe,
  sin forma de escapar. Escalada tampoco sube la velocidad; solo Prisa lo hace.
- Golpes pesados también alcanza a los ataques de área (de 1 corazón a 1 y medio).
- Jefe furioso acorta el ciclo completo entre ataques un 20% (25% más ataques); el aviso previo dura lo mismo.

## Unidades de trabajo

- [x] 1. Mapa con la campaña normal
- [x] 1b. Mapa de islas a pantalla completa (reemplaza la lista por capítulos)
- [x] 2. Campaña heroica con reglas y premios (sin sellos)
- [ ] 3. Zonas alteradas (2 etapas que rotan)

## Evidencia

- Unidad 1 (0.18.0, código 15): `CampaignMapModal.gd`, sello y puntos dorados en `MapSelection.gd`, botón Mapa en Inicio.
- `tools/run_tests.gd` (4 partes) sin fallas, con la prueba nueva `mapa_de_campana`; `check_translations.gd` sin pendientes.
- Capturas en 390x844 y 475x844: Inicio (siguiente, superada, bloqueada), mapa y resultado.
- Corregido de paso: con el héroe a menos de 1 px del centro del anillo, el jefe del glaciar podía atacar la mitad equivocada (`_choose_half`); la prueba fallaba al azar.
- Unidad 1b (0.19.0, código 16): elegido con el usuario a partir de bocetos y de un prototipo web. Islas propias generadas con `tools/make_world_map.py`; el progreso y el guardado no cambian.
- Unidad 1b: `tools/run_tests.gd` (4 partes) sin fallas, con gestos, islas y elección en `mapa_de_campana`; `check_translations.gd` sin pendientes; capturas en 390x844 y 475x844; toques simulados de uno y dos dedos sobre la pantalla real.
- Pendiente de decisión: dentro de la partida el capítulo 5 usa el mismo suelo y decorados que el 4 (archivos idénticos); el violeta solo está en el mapa.
- Unidad 2 (0.20.0, código 17): pruebas nuevas `heroica_progreso`, `heroica_premios`, `heroica_reglas` (las 15 etapas contra su versión normal), `heroica_guardada` y `heroica_pantallas`; `tools/run_tests.gd` (4 partes) sin fallas; `check_translations.gd` sin pendientes; capturas en 390x844 y 475x844.
- Dificultad medida con un bot que no muere (18 partidas, 3 por caso, solo los primeros 3 a 4 minutos, árbol al 60%, sin equipo). Medios corazones perdidos por minuto: normal 3-3 3,8 y 5-3 6,3; heroica 1-1 2,6, 5-3 8,7 y 3-3 11,3. Con ×1,3 la 3-3 da 11,4: su dureza viene de Golpes pesados + Prisa, no de la vida. Se deja ×1,5.
- Segunda medición (12 partidas): heroica 4-1 7,2, 4-3 10,6 y 5-1 7,0; la normal 5-3 dio 9,5 (8,0 juntando las dos tandas), así que hay bastante azar entre partidas.
- Decisión del usuario: la 3-3 heroica queda como está. Objetivo: desde la heroica 4-1, quien superó toda la normal debe seguir mejorando.
- Aprobado y hecho (0.20.1, código 18): desde la heroica 4-1 las oleadas llegan al ritmo de la 5-3 normal (`HeroicCatalog.FAST_WAVES`); antes la 4-1 y la 5-1 salían parecidas a la normal 5-3.
- Tercera medición (20 partidas, 4 por etapa): normal 5-3 6,9; heroica 4-1 10,3, 4-2 5,3, 5-1 8,9 y 5-2 7,7. La 4-2 queda por debajo: Emboscada adelanta el jefe a los 12 minutos y ese tramo no se mide aquí. Las pruebas (4 partes) pasan.
- Pedido del usuario (0.20.2, código 19): en toda la heroica los tiradores disparan dos veces seguidas (`HeroicCatalog.SECOND_SHOT_DELAY`, 0,25 s, el segundo vuelve a apuntar). Prueba `heroica_dos_tiros`; captura de la ráfaga. Medición (16 partidas): normal 5-3 6,9; heroica 4-2 7,2 (antes 5,3), 5-1 8,0 y 2-2 8,2.
- Pedido del usuario (0.22.0, código 21): el mapa es la pantalla de Inicio y la portada con el héroe se quitó. Sin encabezado ni ficha fija: HUD arriba, navegación abajo. La ficha aparece al tocar una etapa y ahí se elige Normal o Heroica (0.22.1, código 22); los iconos conservan sus lugares y los botones de zoom van abajo. Pruebas (4 partes) y traducciones sin fallas; capturas en 390x867 y 475x844; jugar, guardar, reanudar y ganar probados desde el mapa.
- Sin medir: los minutos finales y los jefes heroicos.
- No probado: teléfono real ni una partida heroica completa jugada por una persona.

## Próximo paso

Unidad 3, solo con el visto bueno del usuario: proponer las zonas alteradas antes de programarlas.
