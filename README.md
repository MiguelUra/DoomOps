# DOOM//OPS

Prototipo de FPS con el *gunfeel* de CoD clásico (MW2/MW3, BO1/BO2) y una estética
híbrida 2.5D: geometría facetada y texels grandes como Doom/Quake, pero con
iluminación, post-proceso y sprites en alta resolución — sin pixelar la pantalla.

Estado: **vertical slice jugable** (1 nivel de prueba, 1 rifle con mira de punto
rojo, soldados enemigos, loop de oleadas) + **MP0**: listen server ENet con
sincronización de transform y killfeed. Sin predicción ni lag-comp todavía.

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
scripts/player.gd        controller a tick fijo, ADS, recoil, viewmodel 2D, modo remoto
scripts/weapon.gd        rifle hitscan, dispersión, recarga, trazadoras, decals
scripts/enemy.gd         IA billboard: persecución, strafe, línea de visión, disparo
scripts/hud.gd           vida, munición, crosshair dinámico, hitmarker, avisos
scripts/net.gd           listen server ENet (host/cliente), puerto libre
scripts/procgen.gd       texturas, sprites y materiales procedurales
scripts/audio.gd         síntesis de todos los efectos de sonido (autoload `Sfx`)
shaders/flat_level.gdshader   sombreado plano por cara del nivel
tools/audio_test.gd      comprobación de que los 12 sonidos sintetizan bien
tools/sprite_test.gd     vuelca los sprites procedurales a PNG para revisarlos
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

## Multijugador (MP0)

Listen server con ENet: uno hospeda y juega; el resto se conecta. En esta fase
cada peer simula su propio jugador y replica su transformada a 20 Hz; **no hay
predicción ni lag compensation todavía** (eso es MP1/MP2).

```bash
# Terminal 1 — host (escucha en 7777, o el siguiente puerto libre)
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --host

# Terminal 2 — cliente
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --join=127.0.0.1

# Puerto distinto / spawn forzado para pruebas
... -- --host --port=7800
... -- --join=127.0.0.1 --port=7800 --spawn=2
```

Qué funciona ya: alta/baja de jugadores, spawns deterministas, movimiento
interpolado (buffer de estados con 100 ms de retraso de render), etiqueta con el
id, contador de jugadores con ping (RTT de ENet), marcador de bajas y killfeed.

**Combate autoritativo en el host.** El que dispara no aplica daño: informa al
host de "le di a JX en este punto". El host valida daño máximo, cadencia y línea
de visión, lleva la vida de todos, y reparte salud y bajas por RPC. La
regeneración también es del host, así que un cliente no puede curarse ni
declararse vivo.

**Lag compensation**: antes de validar, el host rebobina la pose del objetivo al
instante que veía el tirador (RTT completo + ventana de interpolación). Los
impactos cuentan donde se vieron, no donde están 100–200 ms después.

El HUD online muestra `ONLINE · N JUGADORES · HOST|NN ms`, refrescado 4 veces
por segundo.

Qué falta: predicción/reconciliación, validación de disparos en el host, armas
servidas por el host, lobby de Steam y elección de host por mejor conexión. Las
oleadas de enemigos están desactivadas en online a propósito.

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
| `--ads` | Fuerza la mira (ADS) para revisar la vista por la óptica. |
| `--move` | El jugador camina en círculos solo: sirve para probar el netcode. |
| `--net-log` | Imprime cada segundo la posición interpolada de los remotos. |
| `--hit-test` | Pide una baja por segundo al primer rival (prueba del daño autoritativo). |
| `--host` | Arranca un listen server. |
| `--join=IP` | Se conecta a un host. |
| `--port=N` | Puerto base (por defecto 7777). |
| `--spawn=N` | Fuerza el punto de spawn (0–6) para pruebas. |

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

1. **Hecho:** vertical slice offline jugable (nivel, rifle, enemigo, oleadas,
   audio, HUD) y MP0 (listen server + sync de movimiento).
2. **Ahora:** MP1 — predicción local e interpolación con buffer; luego validación
   de disparos en el host y lobby Steam con elección de host por mejor peor-RTT.
3. **Al final:** campaña clásica.

El detalle de fases, riesgos y límites del P2P está en [`PLAN.md`](PLAN.md).