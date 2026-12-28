# Mejoras pendientes de Emberfall

En pausa desde el 27 de diciembre de 2026, por decisión del usuario. El juego quedó en la versión 0.20.2 (código 19); la 0.21.0 (código 20) agregó las mejoras de rendimiento y la 0.22.1 (código 22) convirtió el mapa en la pantalla de Inicio. Lo que falta para publicar está en `README.md` ("Pendiente antes de publicar"), `ROADMAP_LANZAMIENTO.md` y `docs/tienda/ficha_google_play.md`.

## Para retomar primero

Jugar la campaña heroica en un teléfono (ver la lista del final) y ajustar con eso. Después, si sigue el plan de campañas, las zonas alteradas.

## Mejoras de juego

| Mejora | Qué es | Trabajo | Estado |
|---|---|---|---|
| Zonas alteradas | 2 etapas ya superadas que rotan cada pocos días con reglas especiales; una con tu héroe y otra con uno prestado | Medio | Aprobada como idea. Falta proponer reglas, premios y rotación antes de programar |
| Talentos por héroe | 3 por héroe, uno activo, que se abren jugando con él; cambiarlos sería gratis | Alto: son 42 y hay que balancearlos | Idea. Falta la lista para aprobar |
| Mazmorra semanal | 3 jefes seguidos; antes de cada uno se elige 1 de 3 reliquias que duran hasta el final | Alto | Idea |
| Glaciar Arcano propio | En la partida, el capítulo 5 usa el mismo suelo y decorados que el 4; el violeta solo está en el mapa | Bajo con un tinte, medio con arte | Falta elegir: tinte violeta o arte nuevo |

Zonas alteradas, lo ya decidido:
- Pestaña violeta en el mapa, que aparece recién cuando se puedan jugar.
- Muestra las 2 zonas activas, su regla, si el premio ya se cobró y cuánto falta para que cambien.
- Ganar una no marca la etapa como superada en Normal ni en Heroica.

Descartado: los sellos con premios (decisión del usuario), y gremios, incursiones, PvP, tienda rotativa y subir héroes con tomos.

## Balance de la heroica

Está completa (`scripts/data/heroic_catalog.gd`). Se midió con un bot, solo los primeros 3 a 4 minutos; los datos están en `odd/tasks/separacion-campanas.md`.
- **Objetivo del usuario:** desde la 4-1 heroica, quien superó toda la normal tiene que seguir mejorando.
- **4-2:** quedó pareja con la normal 5-3. Si resulta fácil, sumarle enemigos rápidos solo en heroica.
- **2-2:** la mitad de sus enemigos dispara dos tiros; ver si castiga demasiado para el capítulo 2.
- **3-3:** es muy dura por Golpes pesados más Prisa. El usuario decidió dejarla así.
- **Sin medir:** los minutos finales y los jefes heroicos.

## Otros ajustes anotados

- Invierno Perpetuo hace poco daño comparado con las demás evoluciones (`odd/tasks/balance-frasco-tajo-cadena.md`).
- Las cartas de las activas no muestran qué agrega cada nivel.
- La pantalla de carga muestra "CARGANDO..." en español también en inglés (`scripts/ui/LoadingScreen.gd`).

## Arte que falta (lo genera el usuario)

El juego lo usa solo al copiarlo a su ruta; mientras tanto tiene un reemplazo.

| Arte | Prompts | Después |
|---|---|---|
| Arsenal Maldito: suelo y decorados | `docs/PROMPTS_MAZMORRAS.md` | Copiar a sus rutas |
| Catacumbas: muros, esquina, portal (cerrado y activo) y cráter | `docs/PROMPTS_MAZMORRAS.md` | Copiar a sus rutas |
| Vistas de frente y espalda: 14 héroes, enemigos y jefes | `docs/PROMPTS_CAMINATA.md` | Empezar por `vaelor`, guardar en `_asset_work/vistas/` y correr `python tools/prepare_view_sprites.py` |
| Ataque de costado de Halvek, Mordrak, Theron y Darven | `docs/PROMPTS_CAMINATA.md`, sección 1b | Igual que el anterior |

## Prueba en el teléfono

Nada de lo hecho desde la 0.10.0 está confirmado en un teléfono real.

| Qué mirar | Bien si |
|---|---|
| Fluidez y temperatura, partida de 10 minutos con jefe y horda | No baja de unos 50 fps, no se traba y el teléfono no se calienta mucho |
| Toques: menú, cartas, pausa, misiones, scroll de la tienda, mapa con uno y dos dedos | Todo responde al primer intento |
| Pantallas con notch, y textos en todas las pantallas | Nada tapado, cortado ni encimado |
| Botón Atrás | Cierra la ventana, pausa y sale, en ese orden |
| Cerrar la app en plena partida, con las cartas abiertas y con el jefe; reabrir | La partida se reanuda en pausa, sin perder ni duplicar nada |
| Adelantar la fecha, con y sin internet | El regalo diario no se cobra de nuevo |
| Mazmorras de 5 minutos | Se llega a unas 100 gemas y el nivel 6 es justo |
| Ritmo de nivel, oro, primera partida con Vaelor, jefes del glaciar, runas y heroica | La dificultad se siente bien |
| Sonido | Se escucha y respeta el volumen del teléfono |
