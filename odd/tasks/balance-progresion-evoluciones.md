# Progresión, oro, magos y evoluciones

- Estado: completo (falta la prueba en el teléfono)
- Ticket del roadmap: no aplica
- Pedido original: "reduzamos mas rapido la exp […] Amplitud no debe afectar ataques basicos […] En el detalle del final, revisa que muestre las habilidades que uso el jugador en esa run y no otras […] cambialo a 1 por moneda […] Revisa el daño de las evos, comparemos con otros juegos […] Los magos tienen de base 1 solo corazon rojo, y un escudo de 1 golpe […] Revisa cuantos corazones se pueden ganar en total. y vamos a analizar una reduccion"
- Rama: `balance/progresion-y-evoluciones`
- Última actualización: 2026-12-20

## Resultado esperado

Subir de nivel cuesta más a partir del nivel 8, el ataque básico no gana proyectiles con Amplitud, la pantalla final lista solo lo que el jugador usó, una moneda vale 1 de oro, los magos empiezan con 1 corazón y un escudo, y las evoluciones quedan en una banda de daño pareja.

## Estado observado (antes)

- Experiencia: 2000 gemas celestes (una partida completa: ~2600 enemigos, 15 % sueltan oro) daban el nivel 31.
- `amount_bonus()` sumaba proyectiles al ataque básico (`_fire_weapon`).
- Pantalla final: las 3 fuentes con más daño, incluidas fuentes que no eran habilidades del jugador. Las esquirlas de Luna Rota contaban como Esquirla Errante, los charcos de Peste Negra como Frasco Tóxico, los meteoros de Obús Ígneo como Lluvia de Meteoros y las quemaduras de Vaelor como Aura Ígnea.
- Oro: cada moneda daba 6 (élite 18, mini-jefe 30).
- Evoluciones, horda del minuto 5 (DPS): Tormenta de Filos 568, Prisma Infinito 777, Torbellino 532, Invierno Perpetuo 212 y Luna Rota 1888 quedaban fuera de banda. Las demás activas daban de 337 a 427. Las armas daban de 157 a 499.

## Comparación con Vampire Survivors

Datos de vampire.survivors.wiki (infobox de cada arma). El arma evolucionada rinde entre 1× y 3× lo que el arma base al máximo:

| Evolución | Qué cambia | Rinde |
|---|---|---|
| Thousand Edge (Knife) | Mismo daño, enfriamiento 1,0 → 0,35 s | ~2,9× |
| Death Spiral (Axe) | Daño 80 → 60, cantidad 3 → 9, atraviesa todo | ~2,3× |
| Holy Wand (Magic Wand) | Enfriamiento 1,0 → 0,5 s | ~2× |
| Thunder Loop (Lightning Ring) | Cada rayo cae dos veces | ~2× |
| Unholy Vespers (King Bible) | Siempre activa | ~1,7× |
| La Borra (Santa Water) | Más duración, menos enfriamiento | ~1,5× |
| Soul Eater (Garlic) | Daño 15 → 20, más área | ~1,3× |
| Bloody Tear (Whip) | Cura al criticar | ~1× |

En Emberfall la evolución exige la pasiva al máximo, que ya suma por su cuenta. La banda se dejó en ~2–3× del nivel 5: 350–450 de DPS para las activas y 250–400 para las armas.

## Decisiones y supuestos

- Experiencia: la gema celeste da 15/10/10/8/6/5/4/3/3/2/2/1/1/1 % hasta el nivel 14, 0,5 % del 15 al 19 y 0,25 % desde el 20. Con 2000 gemas se llega al nivel 21. Supuesto reversible: la intención era frenar el final sin tocar los primeros minutos (las misiones piden el nivel 8 y los desafíos de armas, el 15 y el 20). Ajustado el 2026-12-26 a pedido del usuario: 1,5 % del 12 al 14, 0,75 % del 15 al 19 y 0,4 % desde el 20, más gemas doradas (3 %) tras el mini-jefe; objetivo, cerca del nivel 25.
- Oro: la moneda común vale 1, el élite 3, el mini-jefe 5 y el jefe 20, en la misma proporción que antes. Los cofres (15/30), Saltar (5) y el pago de la pantalla no cambian. Ganancia de oro: las fracciones se acumulan (`_gold_fraction`, se guarda con la partida).
- Magos: son los 6 héroes de báculo (Vaelor, Azyren, Orven, Zerath, Halvek y Eldren). `hp_modifier = -4` deja 1 corazón de base. Las mejoras permanentes y el equipo suman encima. `start_shield = 1`. Supuesto reversible: el escudo es de un solo uso por partida (no se recarga) y la Égida se gasta antes que él.
- Amplitud: la Luna Rota (Zerath) sigue evolucionando con Amplitud, aunque Amplitud ya no le suma disparos.
- Pantalla final: lista las activas y armas de la partida, con nivel y porcentaje del daño entre ellas, y las pasivas con su nivel. La bomba y el equipo quedan fuera. La pausa sigue la misma regla.
- Supuesto reversible: tope de bloqueo en 60 %. La pasiva sola llega al 40 %, así que el equipo y los cofres todavía suman algo.
- Al subir de nivel una armadura ya no gana vida, solo sus estadísticas secundarias.
- Balance: cada arma dorada tiene `damage` y `power` (la fuerza de su rasgo) en `WEAPON_EVOLUTIONS`.

## Riesgos

- Economía: el oro por partida baja mucho (una partida completa daba ~2300 de monedas y ahora da ~400). Los precios de mejoras y héroes no cambiaron, y el oro de la tienda pasa a valer más en comparación. Hay que revisarlo jugando.
- Vaelor es el héroe inicial: un jugador nuevo arranca con 1 corazón y el escudo (3 golpes de medio corazón). Puede resultar duro en la primera partida.
- La medición usa enemigos quietos, así que las zonas salen favorecidas. El Tajo dio 426 y luego 462 sin cambios en su código, porque el orden de las tiradas al azar cambió.

## Unidades de trabajo

- [x] Experiencia: tabla nueva con porcentajes decimales; prueba `experiencia` actualizada (incluye 2000 gemas → nivel 20–22).
- [x] Amplitud fuera del ataque básico (`weapon_shot_count`); prueba `amplitud_sin_ataque_basico`.
- [x] 1 oro por moneda, fracciones de bonos guardadas; prueba `oro_por_moneda`.
- [x] Magos con 1 corazón y escudo (HUD, burbuja, selección de héroe, guardado); prueba `escudo_de_magos`.
- [x] Atribución del daño y pantalla final con las habilidades de la partida; prueba `habilidades_de_la_partida`.
- [x] Evoluciones medidas y ajustadas; `tools/measure_skill_dps.gd` mide también las armas (`--skills=armas`, `--configs=`); prueba `evoluciones_de_armas`.
- [x] Análisis de corazones (abajo).
- [x] Tope de bloqueo de Armadura en 60 % (pedido: "Poné un tope"). Antes todo junto pasaba del 85 % y podía llegar al 100 %. Prueba `tope_de_bloqueo`.
- [x] Reducción de corazones (pedido: "aplica la propuesta"): Vitalidad permanente hasta 6 con devolución del oro de los niveles 7–10, vida de armadura fija por rareza y pasiva Vitalidad de ½ corazón. Prueba `tope_de_corazones`.

## Evidencia

- Horda del minuto 5, DPS de la evolución, antes → después: Tormenta de Filos 568 → 416 (ráfaga 0,6 → 0,85 s), Prisma Infinito 777 → 413 (cada esquirla al 65 %, las divididas al 30 %), Torbellino 532 → 416 (vuelve a golpear cada 0,6 s y sale en una dirección al azar; antes nunca alcanzaba a un enemigo solo a 150 px), Invierno Perpetuo 212 → 361 (radio ×1,5, 10+4×nv). Sin cambios: Plaga 331, Tajo 462, Tormenta Viva 418, Eclipse 402, Cataclismo 413, Legión 419, Corona 427.
- Armas evolucionadas, antes → después: Fénix 486 → 351, Cero Absoluto 256 → 295, Peste Negra 235 → 265, Luna Rota 1888 → 411, Lluvia de Flechas 437 → 348, Sello Rúnico 293 → 347, Segador Carmesí 157 → 234 (además cura), Falla Sísmica 183 → 278, Hacha Tormenta 433 → 325, Estocada Letal 413 → 318, Obús Ígneo 253 (sin cambios, 206 contra un solo enemigo), Torrente Arcano 347, Puño del Trueno 499 → 397, Vendaval de Acero 248 → 290.
- `tools/run_tests.gd`: 2167 correctas, 0 fallidas. `tools/check_translations.gd`: 775 textos, ninguno sin traducir.
- Capturas en 390×844 y 600×800: HUD del mago (medio corazón y escudo azul), pantalla final con 4 activas, 4 pasivas, botín y desbloqueo (en 600×800 el detalle se desplaza y los botones quedan a la vista), y selección de héroe con los corazones de base.
- No probado en el teléfono ni en partidas reales.

## Análisis de corazones

Máximo de vida (1 corazón = 2 unidades):

| Fuente | Corazones |
|---|---|
| Base | 3 (Theron 4, magos 1 + escudo) |
| Mejora permanente Vitalidad (10 niveles de ½) | +5 |
| Armadura (vida ×3,95 al nivel 60; legendaria: 4 medios → 16) | +8 |
| Pasiva Vitalidad en la partida (5 niveles de 1) | +5 |
| Total | 21 (Theron 22, magos 19 + escudo) |

- Al empezar la partida se llega a 16 corazones, 5,3 veces la base. En Vampire Survivors el tope es unas 3,3 veces (Hollow Heart ×2,49 y PowerUp ×1,33).
- En el HUD de 390 px entran unos 11 corazones antes de chocar con el nivel. Con 20 la fila pasa por debajo de "NV." (comprobado en captura).
- Aplicado: Vitalidad permanente hasta 6 niveles (+3; se devuelve el oro de los niveles 7–10 con `RETIRED`), vida de la armadura sin crecer por nivel (tope +2) y pasiva Vitalidad de ½ corazón por nivel (+2,5). Total: ~10,5 corazones (Theron 11,5, magos 8,5 + escudo). Entra en el HUD y deja la vida en ~3,5 veces la base.

## Árbol en tres ramas (0.13.0)

- Pedido: rojo = daño, celeste = defensa y utilidad, verde = curación, según el dibujo del usuario, más Cazaélites, daño por elemento, crítico e imán divididos, y Vitalidad convertida en Escudos.
- 29 mejoras (15, 8 y 6) en `UpgradeCatalog.BRANCHES`. Cada una pide un nivel en las que tiene conectadas arriba; las ramas no dependen entre sí. Revivir pasa de 2200 a 4400 de oro porque ya no exige todo el árbol.
- Corazones de base: +2 para todos (magos 3, Sylven 4, el resto 5, Theron 6), así se conservan las diferencias. Escudos da hasta 3 golpes absorbidos; se conserva el escudo propio de los magos.
- Guardados: Vitalidad por encima de 3 se devuelve en oro; Imán y Cazajefes copian su nivel a la mitad nueva una sola vez (`upgrades_version`, `SPLIT`).
- Pendiente: probar en el teléfono; medir si +2 corazones de base facilita demasiado las primeras etapas.

## Próximo paso

Probar en el teléfono el ritmo de nivel, la economía de oro y la primera partida con Vaelor.

## Jefes del glaciar y runas (0.14.0)

- Capítulos 4 y 5: jefe con vida ×2,5 y ×3, ataques de área sobre media arena y menos espera entre ataques. Mini-jefes con vida ×2,5 y un golpe de medio círculo (`half_swipe.gd`).
- En todos los capítulos, al aparecer el jefe se van los demás enemigos, sin recompensa, y no salen más.
- Imanes: 0,4 % → 0,15 % cada uno. La interfaz pasó a la capa 2, encima de la nieve.
- Cofre del mini-jefe: una runa mayor a elegir entre 3 (`RUNES`), en lugar de los dos bonos al azar. Subir de nivel con todo al máximo: una runa chica a elegir, en lugar de 20 de oro. Ninguna runa se puede cambiar, saltear ni descartar (0.14.1).
- `run_tests.gd` ahora falla si una prueba no está en la lista: había cuatro que no corrían.
- Evidencia: 3308 comprobaciones, 0 fallidas; traducciones completas; capturas en 390x844 y 600x800.
- Pendiente: probar en el teléfono la dificultad de los jefes y el peso de las runas.
