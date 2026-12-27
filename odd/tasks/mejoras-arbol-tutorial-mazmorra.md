# Árbol en pestañas, tutorial, mazmorra de equipo y ajustes de UI

- Estado: código terminado; falta el arte del Arsenal y probar en un teléfono
- Ticket del roadmap: no aplica
- Pedido original: 11 mejoras (ataques de área, árbol en 3 pestañas con mejoras nuevas y
  reembolso, guías de evolución, run tutorial de 5 min, mazmorra de equipamiento, diarias más
  difíciles, quitar "Ver stats del equipo", mochila más ancha, "GRATIS" fuera de la card,
  scroll de la tienda, habilidades solo en el Códex).
- Última actualización: 2026-12-26

## Resultado esperado

Los 11 puntos funcionando, con pruebas, traducción al inglés y prompts de arte.

## Alcance

Incluye: código, datos, íconos de las mejoras, prompts del suelo y los decorados.

No incluye: el arte de la mazmorra (lo genera el usuario con los prompts), commits ni publicación.

## Estado observado

- Había cambios locales previos sin commit (`odd/tasks/vistas-y-decorados-animados.md`): se conservan.

## Decisiones y supuestos

- Confirmado por el usuario: mejoras nuevas = Furia, Maestría evolutiva, Espinas, Firmeza,
  Saqueador, Botiquín, Último aliento y Sabiduría. Mazmorra nueva diaria, junto a las otras dos.
- Supuesto reversible: "ataque de área" = golpe al suelo, barrido, cono y zonas rúnicas de los
  jefes, y el medio círculo de los mini-jefes. Embestida, runas (proyectiles) y contacto siguen igual.
- Supuesto reversible: el área quita siempre 1 corazón (½ bloqueado), sin escalar con el nivel de mazmorra.

## Riesgos

- Economía y guardado: el reembolso del árbol se hace una sola vez, con los precios anteriores.

## Unidades de trabajo

- [x] Daño de área
- [x] Guías de evolución
- [x] Diarias
- [x] Equipamiento, mochila, tienda, Códex
- [x] Árbol, mejoras, íconos y reembolso
- [x] Run tutorial
- [x] Mazmorra de equipo y prompts
- [x] Traducción, pruebas, capturas y versión

## Evidencia

- `tools/run_tests.gd` (4 partes) sin fallas, con 5 pruebas nuevas; `check_translations.gd` sin textos pendientes.
- Bot jugando el tutorial entero (3 partidas, con el jefe todavía a los 4:00): siguiendo la carta marcada
  evolucionó a los 2:42 y 2:50 y ganó a los 4:14; eligiendo al azar ganó sin evolucionar.
  Con el jefe a los 4:45 (valor final) evolucionó a los 2:50 y ganó a los 5:04.
- Capturas en 390x844 y 475x844 (celular 16:9) de Inicio, mochila, tienda, Progreso, Arsenal y tutorial.
- No probado: teléfono real, tacto real del scroll de la tienda, balance de las diarias y del Arsenal con jugadores.

## Decisiones posteriores

- Diarias: bajas 200 y 1000, 3 partidas, 15 minutos, 500 de oro, nivel 18, 6 élites, 2 cofres,
  2 pantallas, 3 evoluciones. Mismos premios y puntos.
- Semanales (pedido posterior, 0.17.1): 7000 bajas, 4000 de oro, 50 élites, 15 cofres, 8 mejoras y
  15 pantallas; al menos 7 veces la diaria más dura de cada tipo. Mismos premios.
- El tutorial paga lo mismo que una primera victoria (40 de oro y 85 gemas), una sola vez.

## Próximo paso

Generar el arte del Arsenal con `docs/PROMPTS_MAZMORRAS.md` y copiarlo a sus rutas.
