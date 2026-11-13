# DOOM//OPS

Prototipo de FPS con el *gunfeel* de CoD clásico (MW2/MW3, BO1/BO2) y una estética
híbrida 2.5D: geometría facetada y texels grandes como Doom/Quake, pero con
iluminación, post-proceso y sprites en alta resolución — sin pixelar la pantalla.

Estado: **vertical slice offline jugable** (1 nivel de prueba, 1 rifle, 1 enemigo,
loop de oleadas). El multijugador P2P es la siguiente fase.

---

## Requisitos

- Godot **4.7+** (probado con 4.7.2).
- Nada más. Texturas, sprites, sonidos y nivel se generan por código: no hay
  assets externos todavía.

## Cómo ejecutar

```bash
# Renderer principal (Forward+). Requiere GPU con Vulkan/Metal moderno.
~/Applications/Godot.app/Contents/MacOS/Godot --path .

# Fallback para GPUs antiguas o drivers rotos (ver más abajo).
~/Applications/Godot.app/Contents/MacOS/Godot --path . \
  --rendering-method gl_compatibility --rendering-driver opengl3
```

También se puede abrir `project.godot` desde el gestor de proyectos de Godot y
pulsar **F5**.

## Controles

| Acción | Tecla |
|---|---|
| Mover | `W A S D` |
| Saltar | `Espacio` |
| Correr | `Shift` |
| Disparar | Clic izquierdo |
| Apuntar (ADS) | Clic derecho |
| Recargar | `R` |
| Liberar el ratón | `Esc` (clic para recapturarlo) |

El rifle es hitscan, con dispersión que se abre al moverse o saltar y se cierra
al apuntar. El retroceso es un patrón ascendente con deriva lateral aleatoria;
el HUD marca impactos y cabeza.

---

## Estructura

```
scenes/main.tscn        escena raíz
scripts/main.gd         bootstrap, entorno, oleadas, captura de pantalla
scripts/level.gd         nivel de prueba de 3 zonas (generado por código)
scripts/player.gd        controller a tick fijo, ADS, recoil, viewmodel 2D
scripts/weapon.gd        rifle hitscan, dispersión, recarga, trazadoras, decals
scripts/enemy.gd         IA billboard: persecución, strafe, línea de visión, disparo
scripts/hud.gd           vida, munición, crosshair dinámico, hitmarker, avisos
scripts/procgen.gd       texturas, sprites y materiales procedurales
scripts/audio.gd         síntesis de todos los efectos de sonido (autoload `Sfx`)
shaders/flat_level.gdshader   sombreado plano por cara del nivel
tools/audio_test.gd      comprobación de que los 12 sonidos sintetizan bien
shots/ref/               capturas de referencia del look actual
```

El audio es 100% procedural (WAV sintetizado al arrancar), así que no hay
dependencias de assets. `tools/audio_test.gd` imprime duración, pico y RMS de
cada efecto:

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tools/audio_test.gd
```

---

## Flags de desarrollo

Se pasan después de `--`:

| Flag | Efecto |
|---|---|
| `--shot=/ruta.png` | Captura el frame 75 y sale. Imprime `[img] max/avg/black%`. |
| `--env=bare\|tonemap\|glow\|ssao\|fog\|full` | Aísla etapas del entorno. |
| `--amb=0.5` | Fuerza la energía de la luz ambiental (calibración). |
| `--tm=filmic\|aces\|agx\|linear` | Cambia el tonemap. |
| `--demo-fire` | El jugador dispara solo: sirve para revisar feedback en capturas. |

Ejemplo de iteración visual:

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --path . \
  --rendering-method gl_compatibility --rendering-driver opengl3 \
  -- --env=glow --shot="$PWD/shots/test.png"
```

---

## Nota sobre el renderer (importante)

En este Mac (Intel Iris Pro, macOS, MoltenVK) **Forward+ no arranca**: falla al
compilar shaders (`invalid value 'metal3.2'`) y con `Placement heap type is not
supported`. Por eso el desarrollo visual se hace en `gl_compatibility`.

Ese driver además tiene dos bugs que condicionan el look:

1. Las luces dinámicas sobre superficies grandes devuelven negro cuando
   `light_energy` sube de ~1 (con el pico de brillo en ~0.5), y los colores por
   vértice se ignoran.
2. Las mallas grandes con material iluminado pueden quedar en negro.

Solución adoptada: **el nivel no usa luces en runtime**. `shaders/flat_level.gdshader`
calcula el tono por cara (arriba claro, base oscura, laterales medios) y un
degradado de altura que imita oclusión ambiental. Los "charcos de luz" del suelo
son quads aditivos. El resultado es determinista en cualquier GPU y encaja con la
estética Doom/Quake.

Para volver a iluminación dinámica en una máquina con Forward+ sano:
poner `ProcGen.FLAT_SHADING = false` — el nivel pasa a `StandardMaterial3D` y se
construyen las `OmniLight3D`.

---

## Roadmap

1. **Ahora:** pulir gunfeel y feedback (audio, recoil, impactos), cerrar el
   vertical slice offline.
2. **Después:** multijugador P2P — listen server, sync de estado, predicción;
   elección de host por mejor peor-RTT; lobby Steam y relay.
3. **Al final:** campaña clásica.

El detalle de fases, riesgos y límites del P2P está en [`PLAN.md`](PLAN.md).