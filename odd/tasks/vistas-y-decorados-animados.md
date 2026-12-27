# Vistas de frente y espalda, giro al disparar y decorados animados

- Estado: esperando arte
- Ticket del roadmap: no aplica
- Pedido original: "vamos a darle mas vida al juego. A los personajes vamos a hacerles las vistas de frente y de espalda para cuando se mueven. Tambien si el personaje dispara hacia un lugar el sprite gira primero a esa direccion. Y para los que son decoraciones vamos a darle animacion" + "Todo esto quiza necesite sprites asique haz los prompts y yo le paso la img de referencia a la ia que los crea"
- Última actualización: 2026-12-26

## Resultado esperado

Los personajes se ven de frente al bajar y de espalda al subir, giran hacia el objetivo antes de disparar, y los decorados tienen movimiento.

## Alcance

Incluye:

- Héroes, enemigos y jefes: el código usa las vistas de frente y espalda en cuanto existen sus archivos; mientras faltan, sigue la vista de costado.
- Héroes a distancia y Tiradores: giran primero y disparan después.
- Decorados: fuego, brillo y vaivén por shader, sin arte nuevo; cuadros propios opcionales.
- Prompts (`docs/PROMPTS_CAMINATA.md`) y recortador (`tools/prepare_view_sprites.py`).

No incluye:

- Generar los dibujos: los hace el usuario con su IA.
- Girar por las habilidades (dagas, hacha): solo gira el arma del héroe, para que no tiemble con varias a la vez.

## Decisiones y supuestos

- Confirmado: el usuario genera los sprites a partir de los prompts y el sprite actual como referencia.
- Supuesto reversible: el disparo sale 0,1 s después de girar (`SHOT_WINDUP`). La cadencia no cambia.
- Supuesto reversible: en las vistas de frente y espalda, la segunda mano (Cinder, Raiken) es el mismo dibujo espejado.
- "Menos movimiento" deja los decorados quietos.

## Riesgos

- Los dibujos de la IA pueden variar de tamaño entre poses: el recortador los iguala al sprite actual, pero hay que mirarlos.

## Unidades de trabajo

- [x] Vistas de héroes, enemigos y jefes con respaldo
- [x] Giro antes de disparar
- [x] Decorados animados
- [x] Prompts y recortador
- [ ] Ataque de costado de Halvek, Mordrak, Theron y Darven: prompts (sección 1b) y recortador listos, falta el arte
- [ ] Arte: héroes (14 láminas), glaciar y mazmorras, capítulos 1 a 3, jefes

## Evidencia

- `tools/run_tests.gd` completo en 4 partes: 0 fallas. Pruebas nuevas: `vistas_de_frente_y_espalda`, `gira_antes_de_disparar`, `decorados_con_vida`.
- En una copia del proyecto, láminas de prueba (sprites actuales sobre verde) cortadas e importadas: Theron usa `walk_front` y `walk_back`, y las pruebas pasan también con arte puesto.
- Capturas de los decorados de 6 temas: el fuego, las runas y los cristales cambian sin deformar la base.
- Sin comprobar: láminas reales de la IA, el teléfono y el rendimiento del shader en Android.
- `--part` corría las partes sobre el mismo guardado de prueba y fallaba al azar: ahora cada proceso usa el suyo.

## Próximo paso

Generar `vaelor` con `docs/PROMPTS_CAMINATA.md`, guardarla en `_asset_work/vistas/` y correr `python tools/prepare_view_sprites.py`. Si sale bien, seguir con los otros 13 héroes.
