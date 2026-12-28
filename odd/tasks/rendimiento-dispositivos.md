# Rendimiento en los teléfonos de los testers

- Estado: esperando datos de los testers
- Ticket del roadmap: PERF-01
- Pedido original: "las 3 mejoras, y agrega al final de la run, ya sea derrota o victoria, una tab de estadisticas de rendimiento para que ellos me pasen y yo te las pueda dar para ir mejorando con datos reales"
- Última actualización: 2026-12-27

## Resultado esperado

Cada tester termina una partida, abre la pestaña RENDIMIENTO, toca COPIAR PARA ENVIAR y pega el informe en el chat. Con esos informes se decide qué optimizar.

## Equipos

| Equipo | Pantalla | Riesgo estimado (sin medir) |
|---|---|---|
| Samsung A05 (Helio G85) | 720×1600 | Alto, por procesador |
| moto g67 (Dimensity 6300) | 1272×2772 | Medio-alto, por píxeles |
| POCO X6 Pro (Dimensity 8300 Ultra) | 1220×2712, 120 Hz | Bajo; vigilar calor |
| Cuarto tester | pendiente | — |

## Decisiones y supuestos

- Límite de 60 FPS solo en el teléfono (`application/run/max_fps.mobile`): el movimiento se calcula a 60.
- Supuesto reversible: tope de 80 enemigos comunes y 110 contando hordas y enjambres (`ENEMY_CAP` y `EVENT_ENEMY_CAP` en `game_world.gd`). Élites, mini-jefes y jefe entran siempre. Quien llega al tope gana menos experiencia y oro, porque hay menos enemigos.
- Calidad gráfica: Alta (predeterminada, dibuja igual que antes), Media 75 % y Baja 50 %, nunca por debajo de 480 píxeles de ancho. Se aplica en la partida siguiente.
- El informe no se envía ni se guarda solo; no incluye datos de la persona.
- Pendiente del usuario: antes de publicar, decidir si la pestaña queda visible (`PERFORMANCE_TAB` en `RunResultScreen.gd`).

## Cómo leer el informe

- "Lógica" cerca del tiempo del cuadro (1000 / FPS): limita el procesador. Muy por debajo: limita el dibujo, probar Media o Baja.
- "Frenados por el tope" alto: el jugador está desbordado; revisar también la dificultad.
- FPS que bajan minuto a minuto con los mismos enemigos: posible calentamiento.
- Una partida reanudada mide solo desde que se reanudó.

## Unidades de trabajo

- [x] Medidor y contador en pantalla (`perf_monitor.gd`, Ajustes > Medidor de FPS)
- [x] Límite de 60 FPS
- [x] Tope de enemigos
- [x] Calidad gráfica (`WorldView.gd`)
- [x] Pestaña de rendimiento en el resultado
- [ ] Confirmar en los teléfonos: límite de 60, copiar al portapapeles y calidad gráfica
- [ ] Optimizar según los informes

## Evidencia

- Pruebas nuevas: `medidor_de_rendimiento`, `tope_de_enemigos`, `calidad_grafica`.
- En la PC (Intel HD 5500), 83 enemigos y 6 poderes evolucionados a 1220×2712, una corrida corta de cada una: Alta 33 FPS, Media 34, Baja 43. Hay ruido entre corridas.

## Próximo paso

El APK 0.22.1 (mapa como Inicio) ya está exportado. Pasarlo a los testers y pedirles un informe en Alta y otro en Baja del mismo mapa.
