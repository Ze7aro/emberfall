# Limpieza, peso y refactor

- Estado: completo (falta la prueba en el teléfono)
- Ticket del roadmap: no aplica
- Pedido original: "revisar los archivos que no se usen y borrarlos; refactorizar codigo; mejorar peso de los archivos; actualizar la documentacion y readme"
- Última actualización: 2026-12-22

## Unidades

- [x] Archivos sin uso: `assets/ui/escenarios/` (solo la nombraban claves `preview` que nadie leía), 10 `spritesheet.png` del glaciar idénticos a sus cuadros, 14 herramientas que recortaban láminas ya inexistentes, y funciones y señales sin llamadas.
- [x] Peso: fuera del paquete también `icon_1024.png` y las muestras y traducciones de ejemplo de AdMob (`export_presets.cfg`).
- [x] Refactor: de `game_world.gd` salieron `biome_ground.gd`, `run_snapshot_io.gd` y `run_debug.gd`; `UiTheme.main_layout()` e `icon_grid()` reemplazan copias en las pantallas.
- [x] Documentación: README, `assets/README.md`, nota en el roadmap y `docs/historico/`.

## Decisiones

- No se recomprimieron PNG ni MP3: git guardaría otra copia y el repositorio pesaría más.
- `reloj_misma_recompensa` fallaba antes de empezar por la semilla de la prueba, no por el juego; ahora se siembra por baja.

## Evidencia

- `run_tests.gd`: 2398 correctas, 0 fallidas. `check_translations.gd` y `verify_tophud.gd`: sin errores.
- Paquete Android sin comprimir: 43,3 → 38,4 MB (sin contar el motor). Arranca desde el paquete exportado, en escritorio y sin pantalla.
- Capturas de Inicio, Tienda, Equipo, Mejoras, Códex y Mazmorras (bloqueada) en dos altos, y de cuatro mapas.

## Próximo paso

Generar un APK y jugar una partida en el teléfono: guardar, salir y reanudar.
