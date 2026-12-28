# Emberfall

Roguelike de supervivencia 2D vertical (390 × 844) hecho en Godot 4.8, para Android. Gratis, con compras opcionales y anuncios recompensados. Español e inglés.

## Ejecutar

1. Abrir `project.godot` en Godot 4.8.
2. Ejecutar el proyecto (escena raíz `MainLayout`).
3. En escritorio se mueve con las flechas; en el teléfono, con un joystick que aparece donde se toca la pantalla.

En escritorio la tienda funciona en modo simulado: las compras y los anuncios se completan solos y muestran el prefijo `[simulada]`.

## Pruebas

Se ejecutan sin abrir el editor y devuelven código 0 si todo está bien. Ninguna altera el progreso guardado.

```
godot --headless --path . --script tools/run_tests.gd
godot --headless --path . --script tools/check_translations.gd
godot --headless --path . --script tools/verify_tophud.gd
```

Para terminar antes, `run_tests.gd` se puede repartir en varios procesos a la vez con `-- --part=1/4` … `-- --part=4/4`; entre todas las partes corren las mismas pruebas.

- `run_tests.gd`: energía, catálogo y entregas de la tienda, anuncios de un solo uso, misiones y puntos de actividad, mejoras permanentes, idioma y partidas guardadas (guardar, salir, reanudar, subida de nivel y jefe pendientes, derrota y abandono sin premio doble, instantáneas dañadas).
- `check_translations.gd`: recorre todas las pantallas en inglés y lista los textos que quedaron sin traducir.
- `verify_tophud.gd`: barra superior en cuatro anchos, con valores vacíos, llenos y muy grandes.

### Medición de habilidades

No es una prueba (no aprueba ni falla): mide el daño de habilidades activas en escenarios fijos (un objetivo, horda del minuto 1 y del minuto 5), en niveles 1–5 y evolucionada, para comparar un balance antes y después de cambiarlo. `--fixed-fps 60` es obligatorio; con los valores por defecto (Dagas y Esquirla, 30 s simulados) tarda unos 5 minutos.

```
godot --headless --fixed-fps 60 --path . --script tools/measure_skill_dps.gd -- --skills=daggers,shard --seconds=30
```

Para agregar otra habilidad, sumarla a `SKILLS` en el script con la pasiva que exige su evolución.

Lo que no cubren: el combate en sí (salvo esa medición), las compras y los anuncios reales (solo se pueden probar en un teléfono con el juego subido a Play) y el rendimiento, que se mide en el teléfono: al terminar una partida, la pestaña RENDIMIENTO arma un informe para copiar y enviar (cómo leerlo: `odd/tasks/rendimiento-dispositivos.md`).

## Generar la versión para Google Play

```
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -VersionCode 2
```

Produce `build/android/Emberfall.aab` firmado. La clave de firma vive fuera del repositorio (`%USERPROFILE%\.emberfall\`) y la contraseña se escribe en el momento; nunca se guarda en el proyecto. Google Play exige un `VersionCode` mayor en cada envío. La clave se crea una sola vez con `tools\create_release_keystore.ps1`.

Requiere la plantilla de compilación de Android (`Proyecto > Instalar plantilla de compilación de Android`), JDK 21 y el SDK de Android.

## Arquitectura

- `scripts/MainLayout.gd`: controlador raíz. Mantiene la barra superior y el pie de navegación, y cambia de pantalla con `navigate_to(route_id)` y de modal con `open_modal(id)`.
- Autoloads (`scripts/systems/`):
  - `GameClock`: la hora para energía, premios diarios, misiones, mazmorras y runas (`now()` y `today()`; no usar la fecha del teléfono para premios). Con internet la toma de la página de privacidad por HTTPS; sin internet sigue con el contador de Android desde el encendido y, si el teléfono se reinició, cree en su fecha hasta un día por delante. Ver `odd/tasks/reloj-confiable.md`.
  - `GameState`: todo el estado persistente (energía, oro, gemas, héroes, equipo, misiones, campaña, ajustes). Guarda en `user://emberfall_save.json` con escritura atómica, respaldo y firma: en la versión final, un archivo editado o sin firma se descarta y se usa el respaldo (las compilaciones de depuración lo aceptan). La firma dificulta hacer trampa, no la impide. Ahí vive también la partida en curso (`active_run`), para poder cerrar el juego y reanudarla desde Inicio.
  - `Monetization`: compras (Google Play Billing) y anuncios recompensados (AdMob) con el formulario de consentimiento de Google. Las pantallas solo llaman a `buy()` y `show_rewarded()`. Una compra se consume en Google Play solo cuando su entrega ya quedó guardada; las que quedan a medias se vuelven a revisar al conectar, al volver a la app y cada tanto si algo falló.
  - `CloudSave`: copia del progreso en la cuenta de Google del jugador (Play Games), con elección cuando hay dos partidas distintas. No viajan la partida a medias ni los ajustes del teléfono. En escritorio es simulada (`user://nube_simulada.txt`). Solo entra en el APK si el preset tiene `godot_play_game_services/game_id`. Ver `odd/tasks/guardado-en-la-nube.md`.
  - `Localization`: idioma del juego.
  - `MusicDirector` y `SfxPlayer`: música por contexto y efectos.
- `scripts/game_world.gd`: el bucle de una partida (enemigos, experiencia, habilidades, jefe). `scripts/ui.gd` dibuja su HUD, la subida de nivel y la pausa. Delega en:
  - `scripts/components/biome_ground.gd` (`world.ground`): suelo infinito y decorado del capítulo. `decor_motion.gd` le da movimiento (shader por tipo, o cuadros propios en `decorados/<tema>/anim/<nombre>_00.png`); con "Menos movimiento" queda quieto.
  - `scripts/components/character_animations.gd`: vistas de costado, frente y espalda (`view_towards`). Las de frente y espalda (`walk_front_*`, `walk_back_*`, `attack_front_*`, `attack_back_*` en héroes; `front/` y `back/` en enemigos y jefes) se usan si existen. Los héroes a distancia giran y disparan 0,1 s después (`SHOT_WINDUP`).
  - `scripts/systems/run_snapshot_io.gd`: convierte la partida en datos y la reconstruye.
  - `scripts/systems/run_debug.gd` (`world.debug`): botones de prueba; solo en compilaciones de depuración.
- Partidas guardadas: `game_world.capture_snapshot()` describe la partida con datos simples (sin nodos) y `GameState` la escribe junto con el perfil en cada guardado: al pausar, al perder el foco, al subir de nivel, al aparecer el jefe y cada 20 s de juego. Durante la partida se escribe en otro hilo (`save_in_background()`) para que no haya tirones; `save()` espera a que el archivo esté escrito y devuelve si salió bien: es el que usan las compras y el cierre de la app. Reanudar no cobra energía ni repite el arma inicial; la partida vuelve en pausa (o en la misma elección de nivel). Los disparos y avisos que estaban en el aire no se guardan. Al ganar, perder o abandonar, la partida se borra en la misma escritura que entrega las recompensas. `scripts/systems/run_snapshot.gd` lee los valores con tolerancia a datos dañados.
- `scripts/components/`: jugador, enemigos, proyectiles y efectos visuales.
- `scripts/data/`: catálogos de habilidades, equipo, mejoras, bestiario y héroes. Los héroes se definen en `resources/characters/*.tres`.
- `scripts/ui/`: pantallas y modales, construidos por código con el tema de `UiTheme.gd`. Una pantalla llega al controlador raíz con `UiTheme.main_layout(self)`.
- `assets/`: ordenados por tema; el detalle está en `assets/README.md`.

### Idiomas

El juego está escrito en español: los textos del código son la fuente. El inglés sale de `scripts/data/translations_en.gd`, una tabla español → inglés que Godot consulta sola cada vez que un `Label` o `Button` muestra un texto, así que las pantallas no llaman a `tr()`.

- Para un texto nuevo: escribirlo en español en el código y agregar su línea a la tabla. `check_translations.gd` avisa si falta.
- Los textos con partes variables usan la misma plantilla que el código: `"NIVEL %d": "LEVEL %d"`.
- El texto dibujado a mano con `draw_string()` sí tiene que pasar por `Localization.t()`.
- El idioma se elige en Configuración (automático, español o inglés). En automático, los dispositivos en español ven el original y el resto ve inglés.

### Tienda

Los paquetes están en `COIN_OFFERS`, `ENERGY_OFFERS` y `ESSENCE_OFFERS` de `GameState`. El `id` de cada paquete de pago es el identificador del producto en Play Console. El precio que ve el jugador es el que devuelve Google en su moneda; el del catálogo solo se muestra mientras no hay conexión con la tienda.

| Producto | Contenido | Precio de referencia |
|---|---|---|
| `recarga_oro_baja` | 500 monedas (una vez por día, con anuncio) | USD 0,99 |
| `recarga_oro_media` | 1.200 monedas | USD 1,99 |
| `bolsa_oro_media` | 3.200 monedas | USD 4,99 |
| `cofre_oro_medio` | 7.000 monedas | USD 9,99 |
| `cofre_oro_grande` | 15.000 monedas | USD 19,99 |
| `recarga_energia_media` | 60 de energía (una vez por día, con anuncio) | USD 0,99 |
| `recarga_energia_grande` | 150 de energía | USD 1,99 |
| `recarga_esencia_baja` | 200 de Esencia | USD 0,99 |
| `recarga_esencia_media` | 500 de Esencia | USD 1,99 |
| `recarga_esencia_grande` | 1.500 de Esencia | USD 4,99 |
| `recarga_gemas_baja` | 80 gemas | USD 0,99 |
| `recarga_gemas_media` | 170 gemas | USD 1,99 |
| `bolsa_gemas_media` | 450 gemas | USD 4,99 |
| `cofre_gemas_medio` | 950 gemas | USD 9,99 |
| `cofre_gemas_grande` | 2.000 gemas | USD 19,99 |

Las ofertas gratis (100 monedas y 20 de energía) y las que se piden con un anuncio vuelven a estar disponibles al cambiar el día (`free_offers_day`), a las 06:00 UTC para todos.

Las gemas (`GEM_OFFERS`) son la primera sección de la tienda. Con ellas se compran los baúles y las runas de aceleración:

- Baúles (`CHEST_TIERS`): de a uno o de a 10, con un 10 % de descuento (`CHEST_BULK_DISCOUNT`).
- Runa de aceleración (`HOURGLASS_OFFERS`; en el código sigue llamándose hourglass): packs de 3 y 5 por 80 y 125 gemas. La runa suelta se vende aparte: ver abajo. Se usa desde Inicio y durante 20 minutos de tiempo real el reloj de la campaña corre ×2 (`clock_speed()` en `game_world.gd`) mientras la acción sigue a velocidad normal: dificultad, élites, hordas y jefe llegan en la mitad de tiempo, y para que la partida rinda lo mismo cada baja común paga doble (experiencia, oro, drops chicos y bajas para premios y misiones; el contador de bajas muestra las reales). Las mazmorras no se aceleran. Usar otro suma sus 20 minutos. La pausa y la subida de nivel detienen el reloj.

La runa suelta es primero gratis con un anuncio recompensado, una cada 2 días (`HOURGLASS_AD_SECONDS`). Una vez pedida, la misma carta la vende por 30 gemas (`HOURGLASS_GEM_COST`; ya no se compra con Esencia) hasta que termina la espera y vuelve el anuncio; mientras la gratis está disponible no se vende. La tienda no explica qué hace: eso lo dice la ventana de Inicio donde se activa.

### Regalo diario

`LOGIN_REWARDS` de `GameState` tiene los 7 regalos de la semana; el día 1 es una runa de aceleración. Se reclama uno por día del calendario local, la ventana se abre sola al iniciar el juego y después queda en el botón Regalo de Inicio. Saltarse un día no hace perder el lugar, y tras el séptimo la semana vuelve a empezar.

### Experiencia en la partida

Las gemas dan un porcentaje del nivel actual del héroe, no una cantidad fija. La tabla está en `BLUE_GEM_PERCENT` (`game_world.gd`):

| Nivel | 1 | 2–3 | 4 | 5 | 6 | 7 | 8–9 | 10–11 | 12–14 | 15–19 | 20+ |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Gema celeste | 15 % | 10 % | 8 % | 6 % | 5 % | 4 % | 3 % | 2 % | 1,5 % | 0,75 % | 0,4 % |

Sin bonos hacen falta 167 gemas celestes para el nivel 10, 467 para el 15 y 1133 para el 20. Con 2000 se llega al nivel 23.

La gema naranja vale 6 celestes y la dorada, 12 (`GEM_TIER_VALUE`). Los enemigos comunes sueltan naranjas (8 %) desde que cae el primer élite y doradas (3 %) desde que cae el mini-jefe. Los bonos de experiencia multiplican ese porcentaje.

### Oro, Amplitud y magos

- Cada moneda del suelo vale 1 de oro. Un enemigo común suelta 1 moneda el 15 % de las veces, un élite suelta 3 y un mini-jefe 5. Los bonos de oro se acumulan en fracciones (`_collect_coins`), así un +10 % se nota aunque la moneda valga 1. Los cofres de la partida siguen dando 15 y 30 de oro. El del élite suma además dos bonos al azar y el del mini-jefe deja elegir una de 3 runas mayores (`RUNES`: +15 % o más, o +1 proyectil para las habilidades). Al subir de nivel con todo al máximo se elige una runa chica. Las runas no se pueden cambiar, saltear ni descartar.
- Imanes: el de experiencia y el de oro caen el 0,15 % de las veces cada uno (`DROP_MAGNET`, `DROP_GOLD_MAGNET`), antes de la Suerte.
- Armadura no reduce el daño: bloquea el golpe entero con una probabilidad. Pasiva, mejora, casco, set Cavernas y cofres se suman hasta un tope del 60 % (`ARMOR_BLOCK_CAP`).
- Corazones: 5 de base (magos 3, Sylven 4, Theron 6). La armadura da su vida fija por rareza, sin crecer con el nivel (hasta +2, `FLAT_STATS`), y la pasiva Vitalidad +½ por nivel (+2,5). La mejora permanente que daba corazones ahora es Escudos: +1 golpe absorbido al empezar por nivel, hasta 3 (id `health`). Los guardados con más de 3 niveles bajan a 3 y recuperan el oro del resto una vez.
- Mordrak, Kaelgor, Theron, Darven y Raiken atacan cuerpo a cuerpo (`melee_*` en su `.tres`): golpean un arco frente al enemigo más cercano, daño completo al primero y la mitad a los demás. Cinder (pistolas) y Raiken (puños) usan las dos manos en cada ataque (`paired`), con la mitad del daño por mano. El puño de Raiken chispea en cada golpe (`melee_spark`); con Puño del Trueno, cada golpe suelta además un rayo de 240 px hacia adelante (`EVO_BOLT_RANGE`) que daña a los que el puño no alcanzó.
- Amplitud (pasiva y mejora Cantidad) suma proyectiles solo a las habilidades, nunca al ataque básico.
- Los magos (Vaelor, Azyren, Orven, Zerath, Halvek y Eldren) empiezan con 3 corazones y un escudo que absorbe un golpe (`start_shield` en sus `.tres`). El escudo no se recarga; se ve en el HUD como un escudo azul y alrededor del héroe. Se gasta antes que las cargas de la Égida Rúnica.
- Cartas de subir de nivel: después de hacer una evolución por primera vez (`GameState.discovered_evolutions`), su carta muestra "EVO:" con el ícono de la pareja, como en Vampire Survivors. La activa o el arma muestra su pasiva; la pasiva muestra sus activas y el arma del héroe. Lo que ya tienes se ve encendido y lo que falta, apagado (`evolution_hint`).
- HUD: a la izquierda, debajo de las habilidades, una lista con las estadísticas que cambiaron (partida, mejoras permanentes y equipo sumados; `run_stat_rows`). Se apaga en Configuración → "Estadísticas en la partida" (`show_run_stats`).
- Aura Ígnea: centrada en los pies del héroe (`fire_aura_center`), un 15 % más grande (`FIRE_AURA_SCALE`). El borde es el anillo de fuego del shader `assets/habilidades/efectos/aura/emberfall_aura_ignea/aura`, del mismo radio que el daño; el suelo de adentro conserva el tinte de las áreas y Corona Solar suma rayos dorados.
- Escudo (Égida Rúnica y el de los magos): un escudo abierto y ovalado, con puntas abajo, alrededor del héroe (arte en `assets/habilidades/efectos/aegis/emberfall_escudo_puntas/escudo`). El color dice los golpes que todavía absorbe: rojo 3 o más, azul 2, verde 1. Égida guarda 1 carga y 2 desde el nivel 4, Bastión hasta 3 (`AEGIS_MAX_CHARGES`, `BASTION_MAX_CHARGES`) y el escudo propio suma hasta 4 (1 de los magos y 3 de la mejora Escudos), así que el máximo es 7. Al perder una carga destella y al perder la última se rompe. La demo del paquete quedó en `extras/` con `.gdignore`.
- Meteoros: antes de caer se forma un círculo arcano en el suelo (arte en `assets/habilidades/efectos/emberfall_circulos_reales/arcane_circles`), sobre el piso y debajo de enemigos y héroe. El meteoro cae recién cuando el círculo termina: 1 s los normales y los de Obús Ígneo (`METEOR_TELEGRAPH`), 3 s el de Cataclismo (`CATACLYSM_TELEGRAPH`). La demo del paquete quedó en `extras/` con `.gdignore`, porque su `project.godot` hacía que Godot ignorara la carpeta.
- La pantalla final muestra solo las habilidades y pasivas de la partida. El daño de quemaduras, venenos, esquirlas y meteoros se atribuye a la habilidad o al arma que los causó.

## Contenido

- 14 héroes con animaciones y arma propias. Cada arma se desbloquea para todos con un desafío y tiene su evolución.
- 12 habilidades activas y 11 pasivas, 4 espacios de cada una, nivel máximo 5 y una evolución por activa.
- Campaña de 15 etapas (5 capítulos de 3: Criptas, Cavernas, Forja, Glaciar y Glaciar Arcano) y 4 mazmorras con modificadores, 5 variantes de jefe, élites, hordas y un mini-jefe. Cada jefe tiene en `personajes/jefes/` sus poses y una caminata que mira a la derecha. En los mapas abiertos, al aparecer el jefe se cierra un anillo (`scripts/components/boss_ring.gd`) del que no pueden salir ni el héroe ni él; las mazmorras diarias ya son cerradas. Al aparecer el jefe los demás enemigos desaparecen sin dar premios y no salen más (`_clear_field`). Desde el capítulo 4 (`ChapterCatalog.HARD_FROM`) los jefes tienen 2,5 veces la vida (3 en el 5), atacan más seguido y sus ataques de área toman la mitad del anillo, girada para que siempre haya salida a pie (`HALF_DEPTH`); los mini-jefes tienen 2,5 veces la vida y un golpe de medio círculo (`half_swipe.gd`). Las mazmorras se abren al nivel 15 de la cuenta (`DUNGEON_UNLOCK_LEVEL`), con un aviso al llegar; antes, la pantalla muestra el nivel actual.
- Mazmorras diarias (`GameState.is_daily_dungeon`, `odd/tasks/mazmorras-diarias.md`): Catacumbas Carmesí y Profundidades de Obsidiana se juegan una vez por día cada una (la entrada se gasta al empezar) y duran 5 minutos (jefe a los 5:00). Cada victoria sube su nivel, de 1 a 6 (`DUNGEON_MAX_LEVEL`); por nivel, +25 % de botín y +20 % de vida y daño enemigo (el daño a corazones suma medio corazón por probabilidad). Catacumbas: cada moneda vale 15 de oro en el nivel 1. Obsidiana: suelta gemas en vez de oro, 3 por caída y hasta 100 por partida en el nivel 1. Usan los temas 101 (luz) y 102 (void) de `ChapterCatalog.DUNGEON_THEMES`, con enemigos y jefe de `enemigos/luz` y `enemigos/void`; mientras falte su suelo y decoración (`mundo/suelos/mazmorra_*.png`, `mundo/decorados/luz/` y `void/`) toman los de la Forja y las Criptas. Se juegan en una arena chica y cerrada (`scripts/components/dungeon_arena.gd`, `arena` del tema): en Catacumbas los enemigos salen de 4 portales, uno por muro, y el jefe cae del cielo dejando un cráter; en Obsidiana salen de grietas (`grieta_vacio`) que se abren al azar y se cierran, y el jefe abre una grieta grande que queda abierta mientras vive. Muros, esquinas, portales y cráter se dibujan en código hasta que estén `muro_horizontal`, `muro_vertical`, `esquina`, `portal`, `portal_activo` y `crater_luz` en `decorados/luz/`. El Santuario Marchito sigue como antes.
- Arsenal Maldito: la tercera mazmorra diaria (tema 103, `loot: "equipment"`), abierta desde el nivel 15 junto con la primera y fuera de la cadena 1-2-3 (`ARMORY_INDEX`). Los élites llegan el doble de seguido y cada uno suelta un objeto; el jefe suelta de 2 a 4 según el nivel (`armory_boss_items`, `armory_weights`). Usa el suelo y los decorados de la Forja hasta que estén los suyos (`docs/PROMPTS_MAZMORRAS.md`).
- Tutorial (`scripts/data/tutorial_run.gd`): partida de 5 minutos con Vaelor, guiada hasta su evolución (la carta que conviene va marcada en dorado). No gasta energía, no usa equipo ni mejoras permanentes, no cuenta para misiones ni récords y paga solo la primera victoria. Se ofrece antes de la primera partida, desde Inicio mientras no se haya ganado y siempre desde Ajustes. El héroe elegido se guarda aparte y vuelve al terminar (`GameState.return_hero`).
- Ataques de área de los jefes y mini-jefes (golpe, barrido, cono, zonas rúnicas, medio círculo): 1 corazón, o medio si se bloquean (`player.area_damage`); no crecen con el nivel de la mazmorra.
- Equipo: 6 espacios, 24 objetos, 6 rarezas, 3 sets con bonus, forja y fusión. Cada objeto tiene sus secundarias fijas (`RECIPE_SUBS`): subir de rareza desbloquea la siguiente y no cambia las que ya tenía.
- Árbol de 37 mejoras permanentes en tres ramas independientes, una por pestaña (`UpgradeCatalog.BRANCHES`; al subir `UpgradeCatalog.VERSION` el árbol se reinicia una vez y devuelve el oro): daño (rojo, cuadrados), defensa y utilidad (celeste, hexágonos) y curación (verde, pentágonos); cada mejora se abre al tener un nivel en las que tiene conectadas arriba. Fuego, Hielo, Veneno y Electricidad suben el daño según `AbilityCatalog.ELEMENTS`, misiones diarias y semanales con cofres de actividad, Códex y bestiario.
- Inicio es el mapa de campaña (`scripts/ui/CampaignMap.gd`; los accesos y la partida guardada los pone `scripts/ui/HomeScreen.gd`), entre el HUD y la barra de navegación: una isla flotante por capítulo y un camino que une las 15 etapas, con su estado (superada, siguiente o bloqueada, y qué la abre). Se arrastra y se acerca (dos dedos, rueda o botones); tocar una etapa abre su ficha con JUGAR, y tocar fuera o Atrás la cierra. De lejos se ven solo los capítulos. Normal o Heroica se elige en esa ficha (ver abajo); las zonas alteradas tendrán su acceso (`odd/tasks/separacion-campanas.md`). El arte (`assets/mundo/mapa/`) sale de `python tools/make_world_map.py`, y las posiciones de las etapas deben coincidir en los dos archivos; el ícono, de `python tools/make_map_icon.py`.
- Campaña heroica (`scripts/data/heroic_catalog.gd`, tipo de partida `heroic`): las mismas 15 etapas con enemigos de ×1,5 de vida (la velocidad es la de la etapa normal), oleadas al ritmo de la 5-3 normal desde la 4-1 (`FAST_WAVES`), tiradores que disparan dos veces seguidas (`SECOND_SHOT_DELAY`) y reglas propias: en cada capítulo la primera etapa usa una, la segunda otra y la tercera las dos. La opción aparece en la ficha al superar el capítulo 1 y cada capítulo se abre al superarlo en normal. Su progreso son sus primeras victorias (`first_clears`, claves `heroic_N`) y nunca toca `highest_stage_cleared`. Premios: 100 de oro, 60 gemas y 50 de Esencia la primera vez, un objeto épico o mejor al completar el capítulo, y al repetir 50% más de oro y 25 de Esencia.
- Configuración: música y efectos (interruptor para silenciar y volumen de 0 a 100 % cada uno; `GameState.music_volume` y `effects_volume` mueven los buses Music, SFX y UI y se guardan), vibración, menos movimiento, tamaño del joystick e idioma. Créditos, licencias y política de privacidad.

## Documentación

- `docs/tienda/ficha_google_play.md`: textos de la ficha, formularios de Play Console y lista de pendientes para publicar.
- `docs/legal/`: política de privacidad (publicada en https://ze7aro.github.io/emberfall-privacy/).
- `BUILD.md`: comandos para generar el APK de prueba y el AAB de Play.
- `ROADMAP_LANZAMIENTO.md`: prioridades y condiciones para Android 1.0.
- `docs/MEJORAS_PENDIENTES.md`: mejoras en pausa, arte que falta y lista de prueba en el teléfono.
- `docs/PROMPTS_*.md`: textos para generar el arte que falta de mazmorras y vistas. Los íconos de las 8 mejoras nuevas del árbol se arman con `python tools/make_upgrade_icons.py`. Las vistas y los fuegos se cortan con `python tools/prepare_view_sprites.py`.
- `docs/ODD_EMBERFALL.md` y `odd/tasks/`: forma de trabajo y seguimiento de tareas largas.
- `assets/README.md`: qué hay en cada carpeta de arte y quién la carga.

## Pendiente antes de publicar

- Probar en un teléfono real: rendimiento, controles, compras y anuncios.
- Unidad de anuncio recompensado real en `Monetization.REWARDED_UNIT` (hoy usa la de prueba de Google; mientras tanto `tools/build_release.ps1` se niega a compilar salvo con `-AllowTestAds`).
- Crear los productos de la tabla en Play Console.
- Guardado en la nube: alta de Play Games en Play Console, ID del juego en los dos presets, prueba en un teléfono, y mención en la política de privacidad y en el formulario de seguridad de datos.
- Gráfico destacado y capturas para la ficha.
