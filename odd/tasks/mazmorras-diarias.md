# Mazmorras diarias: Catacumbas (oro) y Obsidiana (gemas)

- Estado: arenas cerradas hechas; Catacumbas usa muros, portales y cráter dibujados en código hasta que llegue su arte
- Ticket del roadmap: AUD-04 (mazmorras con experiencia propia)
- Pedido original: "Las catacumbas carmesi usen los enemigos [enemigos/luz] donde el drop de oro es 15 veces superior a lo que se puede ganar en una run. Profundidades de Obsidiana: usan [enemigos/void] donde el drop es de gemas. se pueden ganar 100 en la primera. estas mazmorras se dificultan cada vez que se hacen (una vez al dia) hasta el max de lvl 6. y las ganancias de oro y gemas van aumentando por nivel. santuario por ahora lo dejamos como esta. Tenemos que crear los suelos y decoraciones asi que pasame los prompts"
- Última actualización: 2026-12-21

## Resultado esperado

Catacumbas Carmesí y Profundidades de Obsidiana se juegan una vez por día
cada una. Tienen enemigos, jefe, suelo y decoración propios. Catacumbas paga
oro ×15 por moneda; Obsidiana suelta gemas en vez de oro, hasta 100 por
partida en el nivel 1. Cada victoria sube la mazmorra un nivel, hasta el 6;
cada nivel la hace más difícil y paga más. Santuario Marchito no cambia.

## Alcance

Incluye:

- Entrada diaria por mazmorra y nivel 1–6 guardados en `GameState`.
- Dificultad y botín por nivel; oro ×15 y gemas como botín.
- Enemigos y jefe de `enemigos/luz` y `enemigos/void`; temas de capítulo
  propios (101 y 102 en `ChapterCatalog`) con suelo y decoración que caen a
  un color liso o a la decoración neutra mientras falte el arte.
- Carta de mazmorra: nivel, estado de la entrada del día y botín.
- Prompts para los suelos y decoraciones de los dos temas.

No incluye:

- Cambios a Santuario Marchito.
- Animación de caminata para los enemigos nuevos (llegaron en un solo cuadro).
- El arte de suelos y decoraciones (lo genera el usuario con los prompts).

## Estado observado

- Mazmorras en `scripts/ui/DungeonSelectionScreen.gd` (`DUNGEONS`), reglas en
  `game_world.gd` (`_dungeon_modifier`), desbloqueo por nivel de cuenta 15
  (`GameState.DUNGEON_UNLOCK_LEVEL`), cadena 1 → 2 → 3 por `dungeons_cleared`.
- El oro y las gemas del suelo se cobran al juntarlos (`_collect_coins` →
  `GameState.add_gold`), también si se pierde.
- Todo el daño al héroe pasa por `player.damage()`.
- `enemigos/luz` y `enemigos/void`: un PNG por arquetipo, sin cuadros de
  caminata. A luz le falta `fast`; a void, `charger`. Los dos `chaser` miden
  ~1270 px y son ilustraciones, no pixel art ampliado.

## Decisiones y supuestos

- Confirmado: la entrada del día se gasta al entrar; si se pierde, queda lo
  juntado y el nivel no sube.
- Confirmado: curva suave. Por nivel, +25 % de botín y +20 % de vida y daño
  enemigo (nivel 6: botín ×2,25, enemigos ×2).
- Confirmado: Catacumbas y Obsidiana mantienen Enjambre y Endurecidos.
- Confirmado: las diarias duran 5 minutos; una entrada por día; los mapas
  serán distintos (arte del usuario).
- Supuesto reversible: "15 veces" = cada moneda vale 15 de oro (×15 sobre el
  oro normal de las monedas), más el bono de victoria de siempre.
- Supuesto reversible: Obsidiana suelta gemas donde normalmente caería oro;
  cada caída vale 3 gemas × botín del nivel (subido de 2 al pasar a 5 minutos) y la partida tiene un tope de
  100 × botín del nivel (100 … 225).
- Supuesto reversible: el daño a corazones es entero, así que el +20 % por
  nivel se aplica como probabilidad de medio corazón extra (promedio exacto).
- Supuesto reversible: el día cambia a medianoche local, igual que el regalo
  diario; luz no tiene `fast` (usa su `chaser`) y void no tiene `charger`
  (usa su `fast`).
- Supuesto reversible: la cadena 1 → 2 → 3 sigue igual.

## Riesgos

- Economía: gemas son la moneda premium; 100–225 por día es mucho frente a
  baúles de 150/400. Revisar con datos de tester.
- Guardado: entrada del día, niveles y gemas de la partida deben sobrevivir
  a cerrar el juego a mitad de partida.
- Arte: sprites de un cuadro se deslizan sin animar.

## Unidades de trabajo

- [x] Estado diario y niveles en `GameState`, con guardado y pruebas.
- [x] Temas 101/102: enemigos, jefe, suelo y decoración con respaldo.
- [x] Dificultad por nivel (vida y daño) y botín: oro ×15 y gemas con tope.
- [x] Duración de 5 minutos (jefe a los 5:00) para las diarias.
- [x] Carta de mazmorra, HUD, pausa y resultados con el botín.
- [x] Prompts de suelos y decoraciones (`docs/PROMPTS_MAZMORRAS.md`).
- [x] Verificación: pruebas, traducciones, arranque y capturas.
- [x] Arte de suelos y decoraciones del usuario en
  `assets/mundo/suelos/mazmorra_luz.png`, `mazmorra_void.png` y
  `assets/mundo/decorados/luz/`, `void/`.
- [x] Arenas cerradas (`scripts/components/dungeon_arena.gd`), 1040×1520 px
  de mundo, con paredes invisibles y cámara limitada:
  - Catacumbas: muros, un portal por muro (salen todos los enemigos, más a
    menudo por los portales lejanos), decorados de borde dentro de los muros
    y de campo en el medio; el jefe cae del cielo tras una sombra de 1,4 s y
    deja un cráter.
  - Obsidiana: anillo de rocas sobre el vacío; grietas al azar (lejos del
    héroe) que avisan 0,9 s, se abren, sueltan hasta 3 enemigos y se cierran
    (máximo 6 a la vez); el jefe abre una grieta grande y sale de ella.
  - El jefe no se mueve ni ataca mientras llega; guardar en ese momento
    hace que vuelva a llegar al reanudar. Sin hordas durante la llegada.
  - Jefes con nombre propio: Guardián del Alba y Ojo del Abismo.
- [ ] Arte de Catacumbas que falta: muros, esquinas, portal (cerrado y
  activo) y cráter (prompts en `docs/PROMPTS_MAZMORRAS.md`); hoy se dibujan
  en código.
- [x] Estilo de cada mapa (arenas del usuario) y nombre propio del jefe.
- [ ] Probar en teléfono: ¿se llega a 100 gemas en 5 minutos? ¿La curva
  de dificultad del nivel 6 es justa?

## Evidencia

- `tools/run_tests.gd`: `mazmorras_diarias`, `botin_de_mazmorra`,
  `tema_de_mazmorra`; 2306 comprobaciones correctas, 0 fallidas.
- `tools/check_translations.gd`: sin textos sin traducir.
- Arranque sin errores de script.
- Capturas a 390×844: cartas (nivel 3 disponible; nivel 1 "Vuelve mañana")
  y partida de cada tema con enemigos, jefe y contador "12 / 100 GEMAS".
- Los `chaser` de luz y void se redujeron a 72 px de alto; originales en
  `enemigos/<tema>/extras/chaser_original.png` (con `.gdignore`).
- No verificado: teléfono, ritmo real de gemas en 5 minutos.
- Arenas: pruebas `arena_de_catacumbas` y `arena_de_obsidiana` (portales,
  grietas, límites, llegada del jefe, guardar durante la llegada); 2369
  comprobaciones correctas. Capturas de ambas arenas: vista general,
  grietas avisando, sombra del jefe, jefe aterrizado y saliendo de la grieta.
- Arte del usuario integrado: 2331 comprobaciones correctas (la prueba exige
  suelo y decorados propios y los cinco del menú); capturas de cartas y
  partidas con el suelo y los decorados nuevos.

## Próximo paso

Integrar el arte de Catacumbas cuando llegue (se usa solo) y probar en
teléfono el ritmo de 5 minutos, las 100 gemas y el nivel 6.
