# Animaciones pixel art para habilidades

- Estado: en curso
- Ticket del roadmap: no aplica; relacionado con PLAN_FINALIZACION.md §6.5
- Pedido original: "puedes realizarlos?"
- Última actualización: 2026-11-17

## Resultado esperado

Las 12 habilidades activas tienen efectos más expresivos y coherentes con el pixel art oscuro de Emberfall, con siluetas claras, paletas limitadas y evoluciones legibles. El código de combate conserva daño, alcance, frecuencia, duración y colisiones.

## Alcance

Incluye:

- Dagas Rúnicas, Lunas Orbitales, Aura Ígnea, Cadena Eléctrica, Frasco Tóxico y Ventisca.
- Hacha Bumerán, Tajo Sombrío, Lluvia de Meteoros, Esquirla Errante, Familiar Espectral y Ágida Rúnica.
- Reutilizar el arte existente de hacha y familiar; conservar las animaciones y reglas de evoluciones.

No incluye:

- Animaciones de armas básicas de héroes, enemigos, jefes, UI o pasivas.
- Cambios de balance (salvo quitar el retroceso de Ventisca por pedido explícito), nuevos assets de terceros o audio.

## Estado observado

- Las 12 activas están declaradas en `scripts/data/ability_catalog.gd`.
- `scripts/components/vfx_art.gd` carga frames para hacha y familiar; los otros efectos se dibujan por código.
- `docs/PLAN_FINALIZACION.md` §6.5 define tamaños y estilo previstos para VFX pixel art.
- Hay cambios locales preexistentes en scripts de combate, UI, componentes y recursos; mantenerlos intactos fuera del alcance.

## Decisiones y supuestos

- Confirmado: mantener el estilo oscuro, pixel art, contorno nítido y acentos por elemento; evitar antialiasing visual en las nuevas siluetas.
- Supuesto reversible: priorizar una solución híbrida y de bajo impacto: cuadros pixelados cuando hay arte reutilizable y dibujo/código para movimiento, estelas, destellos y zonas.
- Pendiente del usuario: ninguno.

## Riesgos

- Muchos efectos simultáneos pueden tapar al héroe o reducir legibilidad; mantener contraste y jerarquía de capas.
- El renderizado por código debe evitar bucles/cargas por cuadro que afecten Android.
- Godot no está actualmente en el PATH; validar carga/parseo cuando se localice un ejecutable disponible.

## Unidades de trabajo

- [x] Proyectiles: Dagas Rúnicas, Hacha Bumerán y Esquirla Errante; añadir detalles y estelas nítidas, preservando movimiento.
- [x] Impactos y barridos: Cadena Eléctrica, Tajo Sombrío y Lluvia de Meteoros; reforzar anticipación e impacto.
- [x] Zonas y aura: Aura Ígnea, Frasco Tóxico y Ventisca; añadir elementos pixelados y conservar la capa bajo el jugador.
- [x] Invocación y defensa: Familiar Espectral y Ágida Rúnica; dar feedback visual al disparo y al bloqueo.
- [x] Lunas Orbitales y repaso del conjunto: acentos rúnicos animados y revisión estática de efectos y reglas.

## Evidencia

- Exploración del catálogo, scripts de efectos, assets disponibles y documentación visual completada.
- Proyectiles: skill_projectile.gd añade destello rúnico, afterimages con filtro nearest y brillo animado.
- Impactos: fx_lightning.gd, slash_fx.gd y meteor_strike.gd añaden segmentos/píxeles y acentos de impacto.
- Zonas: persistent_aura.gd, poison_bomb_projectile.gd, poison_pool.gd y frost_zone.gd añaden brasas, silueta de frasco, burbujas pixeladas, runas y copos en bloques.
- Persistentes: orbital_moon.gd, orbital_wave.gd, spectral_familiar.gd y aegis_bubble.gd añaden marcas orbitales, destello de disparo y destello de bloqueo.
- Ajuste pedido después: velocidad angular de Lunas Orbitales sube de 1.8 a 2.4 rad/s; conserva la cantidad y el radio.
- Ajuste pedido después: Ventisca pasa de nieve sobre un disco a ráfagas angulosas, corrientes circulares opuestas y una capa más densa de nieve; conserva al jugador por encima y no cambia el combate.
- Ajuste de comportamiento pedido después: Ventisca ya no aplica el retroceso genérico al daño; sigue dañando y congelando. El resto de las fuentes de daño conserva su empujón habitual.
- git diff --check -- scripts/components: sin errores de whitespace. Godot no está en PATH, así que parseo y revisión visual siguen pendientes.

## Próximo paso

Ejecutar una carga de proyecto y revisar visualmente las doce habilidades en Godot; corregir cualquier problema de parseo, orden de capas o legibilidad detectado.
