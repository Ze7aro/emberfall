# Reloj confiable contra la trampa de la fecha

- Estado: completo (falta la prueba en el teléfono)
- Ticket del roadmap: AUD-10, TIME-01
- Pedido original: "haz el commit e implementa los pasos del reloj"
- Última actualización: 2026-12-24

## Resultado esperado

Cambiar la fecha o la zona horaria del teléfono no da premios de más. Jugar sin internet sigue siendo posible.

## Alcance

Incluye: energía, regalo diario, ofertas gratis, misiones, entradas a mazmorras y runas.

No incluye: guardados viejos repuestos, APK modificado ni servidor propio.

## Decisiones y supuestos

- `GameClock` (`scripts/systems/game_clock.gd`) es la única hora para premios.
- Hora real: encabezado `Date` de la página de privacidad (GitHub Pages), por HTTPS y sin enviar datos del jugador. Se pide al abrir, al volver a la app y cada 6 horas; si falla, a los 30 s y cada vez más espaciado hasta 10 minutos.
- Sin internet: contador de Android desde el encendido (`SystemClock.elapsedRealtime`). Si el teléfono se reinició, se cree en su fecha hasta 24 horas en total, que se renuevan al conectarse.
- Lo cobrado por adelantado queda cobrado cuando vuelve la hora real. La espera máxima es de un día; en energía, una recarga completa (unas 2 horas).
- Supuesto reversible: el día cambia a las 06:00 UTC para todos (`DAY_STARTS_AT`).
- Las misiones siguen durando 24 horas (o 7 días) desde su último reinicio, con esta misma hora.

## Riesgos

- Quien reinicie el teléfono y juegue varios días sin internet deja de recibir premios y energía con el juego cerrado hasta conectarse. El juego lo avisa.
- Si se reinicia el teléfono sin internet y el contador ya superó el valor guardado, el reinicio no se nota: la hora queda atrasada hasta conectarse.
- Si la página de privacidad deja de existir, solo quedan el contador y las 24 horas.

## Unidades de trabajo

- [x] `GameClock` con hora de internet, contador y crédito.
- [x] `GameState` usa esa hora y no perdona lo adelantado.
- [x] Aviso cuando falta conexión.
- [ ] Prueba en un teléfono.

## Evidencia

- `tools/run_tests.gd`: pruebas `reloj_confiable` y `reloj_adelantado`; pasan todas.
- Consulta real a la página: 0,1 s de diferencia con la PC, 0,4 s de demora. Sin red: avisa una vez y reintenta a los 30 y 60 s.
- Aviso revisado en 390x844 y 480x800; `tools/check_translations.gd` sin textos faltantes.
- No comprobado: el contador de Android en un teléfono real.

## Próximo paso

En un teléfono, con una compilación de depuración: cobrar el regalo; adelantar un día la fecha con y sin internet y ver que no vuelve; repetir tras reiniciar en modo avión (debe dar un día) y, al conectarse, ver que el siguiente día ya figura cobrado.
