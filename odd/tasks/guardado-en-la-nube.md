# Guardado en la nube (Google Play Games)

- Estado: bloqueado (en pausa hasta que exista la cuenta de desarrollador de Google Play; decisión del usuario, 2026-12-24)
- Ticket del roadmap: no aplica (la 1.0 lo excluía; el usuario lo pidió el 2026-12-24)
- Pedido original: "corrige los jefes y empieza con el guardado en la nube"
- Última actualización: 2026-12-24

## Resultado esperado

Quien cambia de teléfono o reinstala recupera su progreso con su cuenta de Google. Si hay dos progresos distintos elige el jugador, y ninguna compra se pierde.

## Alcance

Incluye:

- Conexión con Play Games, copia automática y recuperación.
- Sección en Configuración y ventana para elegir entre dos progresos.
- Modo simulado en escritorio (solo compilaciones de depuración).

No incluye:

- Servidor propio, validación de compras en servidor ni protección contra trampas.
- La partida a medias (`active_run`) y los ajustes del teléfono: no viajan a la nube.

## Estado observado

- Plugin: godot-play-game-services 3.4.0 (MIT), `addons.zip` de sus releases de GitHub, SHA-256 `3a1af78f5b9cbf13253b6bffb7795f0c1a9e7d1495052cd456bb6cfb1c265edd`.
- La 3.4.0 falla al exportar en Godot 4.8 (ruta de recursos vieja) y con el ID de juego vacío. `addons/GodotPlayGameServices/export_plugin.gd` está corregido a mano, marcado con "Emberfall:". Al actualizar el plugin, revisar si ya lo trae.
- `gameSaved(true)` se emite antes de que Google termine de escribir, y varios fallos no emiten nada. Por eso `CloudSave` confirma leyendo de nuevo y usa un tiempo límite.
- El plugin reemplaza el manejador global de excepciones de Android: un cierre inesperado puede verse como congelamiento. Arreglo propuesto en su repositorio (PR 126), sin publicar.

## Decisiones y supuestos

- Confirmado: empezar por Play Games, sin servidor.
- Supuesto reversible: la copia se hace sola si la cuenta está conectada (al abrir, al volver al menú o a la app, tras una compra y cada 5 minutos en el menú).
- Supuesto reversible: una instalación sin partidas jugadas toma la copia de la nube sin preguntar.
- Al reemplazar el progreso del teléfono queda un respaldo local `*.antes_de_nube.json`.

## Riesgos

- Datos: reemplazar el progreso equivocado. Mitigado con elección explícita, respaldo y pruebas.
- Economía: el teléfono sigue mandando; no evita trampas.
- Privacidad: la política pública y el formulario de seguridad de datos deben mencionar esta copia.

## Unidades de trabajo

- [x] Plugin compatible con Godot 4.8, con y sin ID de juego.
- [x] Perfil para la nube, reemplazo seguro y compras que no se pierden (`GameState`).
- [x] Sincronización y conflictos (`CloudSave`).
- [x] Interfaz en Configuración y ventana de elección.
- [ ] Alta en Play Console y prueba en un teléfono.

## Evidencia

- Exportación de depuración real con Godot 4.8 en un proyecto mínimo (plantilla de este proyecto, arm64) con los tres plugins juntos: compila con ID (el manifiesto lleva `games.APP_ID` y el ID llega a los recursos) y sin ID (el plugin queda afuera).
- `tools/run_tests.gd`: pruebas `nube_perfil`, `nube_compras`, `nube_sincroniza`, `nube_elige` y `nube_copias_raras` con una nube simulada y dos teléfonos.
- Recorrido en el menú real (escritorio, nube simulada): recuperar en instalación nueva, elegir nube, elegir teléfono y dejarlo para después.
- Capturas de Configuración y de la elección en 390x844 y 480x800, en español e inglés; `tools/check_translations.gd` sin textos faltantes.
- No comprobado: cuenta de Google real, Play Console, teléfono, exportación de Emberfall completo con el plugin.

## Próximo paso

En pausa hasta nuevo aviso del usuario: `game_id` queda vacío en los dos presets, así que el plugin no entra en el APK y la sección no aparece en Android. Al retomarlo, del usuario, en Play Console: Play Games Services > Configuración; crear el proyecto de juego, activar "Partidas guardadas", crear la credencial de Android (paquete `com.ze7aro.emberfall` y SHA-1 de la clave de firma de Play y de la de depuración) y agregar testers. Después, copiar el ID numérico en Exportar > Android > `godot_play_game_services/game_id` de los dos presets y probar en un teléfono: conectar, copiar, desinstalar, reinstalar y recuperar.
