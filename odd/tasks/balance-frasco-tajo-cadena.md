# Rebalance de Frasco Tóxico, Tajo Sombrío y Cadena Eléctrica

- Estado: completo (falta la prueba en el teléfono)
- Ticket del roadmap: no aplica
- Pedido original: "Vamos despacio de a poco. Planeemos las mejoras de Frasco Tóxico, Tajo Sombrío y Cadena Eléctrica" → "Sí, empezá"
- Última actualización: 2026-12-17

## Resultado esperado

Las tres activas más débiles quedan en la banda media de las demás (horda del
minuto 5 en `tools/measure_skill_dps.gd`): ~130 DPS a nivel 5 y ~400
evolucionadas, cada nivel cambia algo visible y la pasiva de la evolución tiene
sentido con el efecto.

## Alcance

Incluye:

- Mecánica, números, descripciones (ES/EN) y pruebas de las tres activas.
- Agregar las tres a `tools/measure_skill_dps.gd`.

No incluye:

- Las demás activas (Lunas, Ventisca, Hacha, etc.) ni Tormenta de Filos.
- Arte nuevo: se reutilizan los efectos existentes.

## Estado observado (antes)

Medición con enemigos quietos, 20 s, DPS horda del minuto 5:

| Activa | Nv1 | Nv3 | Nv5 | EVO |
|---|---|---|---|---|
| Frasco Tóxico | 2,5 | 24,8 | 57,2 | 143,0 |
| Tajo Sombrío | 0 | 17,8 | 28,2 | 33,8 |
| Cadena Eléctrica | 22,6 | 46,0 | 69,4 | 156,2 |

Referencias: Aura Ígnea 134 / 427, Meteoros 145 / 384, Ventisca 113 / 212.

- Frasco: el charco solo renueva un veneno que no se acumula (3+2×nivel/s).
- Tajo: franja de ±44 px de alto; la evolución solo con críticos que matan.
- Cadena: −25 % por salto; el electrocutado (1,5 s) vence antes de la siguiente cadena (2 s).

## Decisiones y supuestos

- Confirmado: Tajo horizontal a ambos lados, más grande (no sigue el movimiento).
- Confirmado: Plaga Abisal usa contagio (charco pequeño al morir envenenado).
- Confirmado: banda de poder media (Aura / Meteoros).
- Confirmado (pedido del usuario): Eclipse Eterno = segunda capa de lunas con la misma cantidad, girando al revés en un área mayor.
- Supuesto reversible: Eclipse Eterno conserva el empuje; cada luna pega el 70 % porque son el doble y Fuerza (+50 %) es ahora su pasiva.
- Confirmado (pedido del usuario): Corona Solar cura por muertes en el aura; Hacha evoluciona con Armadura; Lunas y Ventisca con pasivas coherentes; nieve sin efecto en el glaciar.
- Elegido: Lunas → Fuerza (lunas más pesadas que empujan), Ventisca → Duración (la ralentización de Invierno Perpetuo dura 1,2 s × Duración). Cada pasiva sigue evolucionando una sola activa.
- Elegido: Corona Solar cura medio corazón cada 25 enemigos que mueren dentro del aura (los mate quien los mate).
- Elegido: Invierno Perpetuo no congela del todo; se corrigió el texto ("frena más tiempo").
- Elegido: Tormenta de Filos ráfaga cada 0,6 s y cada daga atraviesa 3 (antes 0,45 s y todos).
- Elegido: niveles 2 y 4 — Hacha: +25 % tamaño y alcance / enfriamiento 1,7 s; su tercera hacha pasa a la evolución y el nivel 5 da +30 % de daño (daño base 14+5×nv). Meteoros: +20 % radio / enfriamiento 2,8 s. Familiar: disparos que atraviesan 1 / 25 % más rápido.
- Supuesto reversible: los charcos de Peste Negra (arma variante_03) no cambian; el impacto y el daño directo son solo del Frasco.
- Supuesto reversible: el frasco apunta a un enemigo a ≤220 px que no esté ya en un charco (antes caía en un punto al azar).
- Ajuste por medición: la primera versión (impacto 20+8×nv, charco 3+2×nv, veneno ×3) dio 599 DPS a nivel 5. Quedó en impacto 12+4×nv, charco y veneno round(1+0,6×nv), acumulación ×2 y +1 s de duración al nivel 4.
- Nota de la medición: con enemigos quietos, las zonas salen favorecidas (nadie sale del charco). Por eso se aceptó un nivel 5 algo por encima de 130.

## Riesgos

- Guardado: el veneno acumulable agrega campos al snapshot del enemigo; los guardados viejos deben cargar igual.
- Rendimiento: el contagio puede crear muchos charcos; tope de charcos extra vivos.
- UI: el Tajo más grande debe seguir leyéndose en 390×844.

## Unidades de trabajo

- [x] Frasco Tóxico: impacto, daño directo, veneno que persiste, niveles, contagio; medido en la banda.
- [x] Agregado a pedido: Eclipse Eterno pasa a dos capas de lunas (la segunda, con la misma cantidad, gira al revés en una órbita ×1,6) y pierde el ×1,5 de daño.
- [x] Correcciones del análisis: Tormenta de Filos, niveles 2 y 4 de Hacha/Meteoros/Familiar, pasivas de evolución, curación de Corona Solar, textos de Eclipse e Invierno, nieve en capítulos 4 y 5.
- [x] Tajo Sombrío: tamaño, cruz, tajo extra, Guadaña con toda muerte; medido y revisado visualmente.
- [x] Cadena Eléctrica: caída 10 %, electrocutado 2,5 s, ramas, Tormenta Viva con 2 cadenas; medida.
- [x] APK para probar en el teléfono (versión 0.10.0, código 2).

## Evidencia

- `tools/measure_skill_dps.gd` ahora incluye Frasco, Tajo y Cadena (y suma el daño de veneno al Frasco).
- Frasco, horda del minuto 5 (DPS), antes → después: Nv1 2,5 → 29,4 · Nv2 9,1 → 36,8 · Nv3 24,8 → 86,5 · Nv4 32,3 → 120,9 · Nv5 57,2 → 175,8 · EVO 156,0 → 367,5.
- `tools/run_tests.gd`: 1539 correctas, 0 fallidas (nueva prueba `frasco_toxico`: acumulación, veneno común, guardado viejo y nuevo, salpicadura, charco de Peste Negra sin cambios, tope del contagio).
- `tools/check_translations.gd`: 557 textos, ninguno sin traducir.
- Eclipse Eterno, horda del minuto 5 (DPS): antes 175,2 → dos capas con ×1,5 de daño 611,6 → dos capas sin el ×1,5 401,6 (queda esta). Solo: 0 → 38,9 (la capa externa alcanza a 150 px).
- `tools/run_tests.gd` con la prueba `eclipse_eterno`: 1544 correctas, 0 fallidas.
- Capturas de Eclipse Eterno en 390×844 y 768×1024: las dos órbitas y las 12 lunas se leen y caben en pantalla.
- Tanda de correcciones, horda del minuto 5 (DPS), antes → después: Tormenta de Filos 1827 → 680; Hacha Nv1–5 103/126/171/173/451 → 84/125/153/278/418, EVO 587 → 532; Meteoros 24/38/86/89/145 → 19/41/94/126/168, EVO 384 → 392; Familiar 10/12/31/36/64 → 10/23/58/94/169, EVO 215 → 419; Eclipse Eterno con Fuerza 485.
- `tools/run_tests.gd` con la prueba `evolution_pairs` (pasivas únicas, curación de Corona Solar, niveles de Hacha y Meteoros, nieve solo en el glaciar): 1569 correctas, 0 fallidas.
- Capturas de los capítulos 4 y 5 en 390×844 y 768×1024: la nieve se ve sobre el suelo y los enemigos, por debajo del HUD. Son cuadros fijos; el movimiento no se comprobó a la vista.
- Tajo Sombrío, horda del minuto 5 (DPS), antes → después: Nv1 0 → 10,8 · Nv3 17,8 → 53,0 · Nv5 28,2 → 201,3 · EVO 33,8 → 438,6. Primera versión (18+8×nv, ±68 px, 1,3 s, eco completo) daba 455 / 1529; quedó en 12+5×nv (+4 desde Nv2), ±60 px, 1,5 s, eco al 50 % y estallido al 40 %.
- Cadena Eléctrica: Nv1 22,6 → 31,9 · Nv3 46,0 → 100,0 · Nv5 69,4 → 176,4 · EVO 156,2 → 447,2. Primera versión (18+7×nv, 1,6 s, Tormenta Viva 2×8 cada 1,2 s) daba 241 / 703; quedó en 14+5×nv, 1,8 s, 2×6 cada 1,5 s.
- Capturas del Tajo en 390×844 (nivel 5, cruz) y 768×1024 (Guadaña): la cruz se lee y entra en pantalla.
- `tools/run_tests.gd` con `tajo_sombrio` y `cadena_electrica`: 1578 correctas, 0 fallidas. `tools/check_translations.gd`: ninguno sin traducir.
- Limitación de la medición: los enemigos quietos favorecen zonas y penalizan cuerpo a cuerpo (Tajo, Aura, Lunas a nivel bajo).
- No probado en partida real ni en el teléfono.

## Próximo paso

Probar el APK 0.10.0 en el teléfono y ajustar con lo que se sienta. Pendientes
fuera de este documento: Invierno Perpetuo sigue bajo (212 evolucionada) y las
activas no muestran qué agrega cada nivel.
