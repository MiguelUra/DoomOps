# DOOM//OPS

Prototipo de FPS con el *gunfeel* de CoD clásico (MW2/MW3, BO1/BO2) y una estética
híbrida 2.5D: geometría facetada y texels grandes como Doom/Quake, pero con
iluminación, post-proceso y sprites en alta resolución — sin pixelar la pantalla.

Estado: **vertical slice jugable** (nivel de prueba de 4 zonas, rifle + SMG,
soldados enemigos, loop de oleadas) + **multijugador P2P**: listen server ENet,
sincronización a 20 Hz, combate y flujo de partida autoritativos en el host,
lag compensation y elección de host por mejor peor RTT.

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
| Cambiar de arma | `1` / `2`, o `Q` para la anterior |
| Liberar el ratón | `Esc` (clic para recapturarlo) |

Hay dos armas y cada una guarda su munición al cambiar de ranura. El rifle
(`AR-15`) pega más y llega lejos; la `MP5` dispara a 900 RPM, pega menos y está
pensada para distancias cortas. Ambas son hitscan, con dispersión que se abre al
moverse o saltar y se cierra al apuntar. El retroceso es un patrón ascendente con
deriva lateral aleatoria; el HUD marca impactos y cabeza. Al desenfundar hay un
bloqueo de 0.32 s en el que no se dispara. La recarga se anima en el viewmodel: el
arma se levanta e inclina, el cargador sale y entra acompañado por la mano
izquierda y el cerrojo se monta al final, con clics sincronizados; mientras dura
no se puede apuntar.

---

## Mapa

Cuatro zonas pensadas como banco de pruebas de ritmos distintos:

1. **Hall** (30×24 m): plataforma con escalera, pilares y cajas. Líneas largas.
2. **Pasillo** (14 m, 3.5 m de alto): embudo con luces de emergencia.
3. **Sala B** (20×20 m): estructura central y esquinas; la zona más abierta.
4. **Ala CQB** (16×14 m, al norte del hall): pasillo de entrada, coberturas
   juntas, pilares y una pasarela con escalera. Es la zona donde la SMG manda.

La cuarta zona se entra por una puerta de 3×3.5 m abierta en el muro norte del
hall. Todo el nivel se sigue generando por código; cuando entre el pipeline de
TrenchBroom esta geometría se sustituirá sin tocar el resto del juego.

---

```
scenes/main.tscn        escena raíz
scripts/main.gd         bootstrap, entorno, oleadas, red y captura de pantalla
scripts/level.gd         nivel de prueba de 4 zonas (generado por código)
scripts/player.gd        controller a tick fijo, ADS, recoil, viewmodel, modo remoto
scripts/viewmodel.gd     arma 3D facetada en primera persona (cajas + color por cara), recarga animada por piezas
scripts/weapon.gd        armas hitscan data-driven, dispersión, recarga, trazadoras
scripts/enemy.gd         IA billboard: persecución, strafe, línea de visión, disparo
scripts/hud.gd           vida, munición, crosshair dinámico, hitmarker, avisos
scripts/net.gd           listen server ENet, sondeo P2P y elección de host
scripts/procgen.gd       texturas, sprites y materiales procedurales
scripts/audio.gd         síntesis de todos los efectos de sonido (autoload `Sfx`)
shaders/flat_level.gdshader   sombreado plano por cara del nivel
tools/audio_test.gd      comprobación de que los 14 sonidos sintetizan bien
tools/sprite_test.gd     vuelca los sprites procedurales a PNG para revisarlos
tools/election_test.gd   casos de la elección de host (peor caso, empates, margen)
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

## Multijugador

Listen server con ENet: uno hospeda y juega; el resto se conecta. Cada peer
simula su propio jugador y replica su transformada a 20 Hz. El host es la
autoridad de la vida y de las bajas.

```bash
# Terminal 1 — host (escucha en 7777, o el siguiente puerto libre)
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --host

# Terminal 2 — cliente
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --join=127.0.0.1

# Puerto distinto / spawn forzado para pruebas
... -- --host --port=7800
... -- --join=127.0.0.1 --port=7800 --spawn=2

# Lobby con elección de host por conexión (3 procesos en la misma máquina)
... -- --host --port=7800 --elect
... -- --join=127.0.0.1 --port=7800 --elect
... -- --join=127.0.0.1 --port=7800 --elect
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

**Flujo de partida.** La partida termina al llegar al límite de bajas (20 por
defecto, `--limit=N`). El host manda `rpc_match_over` a todos, el HUD muestra
`GANA JX` y una cuenta atrás de 8 s; durante ese tiempo el daño está bloqueado.
Al acabar, el host reinicia el marcador y a todos (`rpc_restart`) y empieza otra
partida sin recargar la escena.

**Marcador con TAB.** Mantener TAB abre el marcador (bajas, muertes y ping de
cada jugador, ordenado por bajas). Los datos los manda el host cada 0.5 s, así
que un cliente no puede falsear su puntuación. Al terminar la partida el
marcador se queda visible con las estadísticas finales. El ping que muestra es
el que mide el host: en una máquina local puede salir más alto que el del HUD
del cliente porque incluye el tiempo de respuesta del proceso que renderiza.

**Rachas: UAV.** Tres bajas sin morir activan un UAV de 12 s para ese jugador.
El host lleva la racha y manda `rpc_uav`; el resto solo obedece. Durante el UAV
aparece un radar circular arriba a la izquierda con los rivales vivos a menos de
45 m, orientado como la cámara (arriba = hacia donde miras). Al morir se pierde
la racha, y el UAV se mantiene aunque mueras después de activarlo. `--uav` lo
fuerza para QA visual.

### Elección de host por mejor peor RTT

Objetivo: que el host sea el peer que deja a **todos** con una conexión decente,
no el que tiene la mejor media. Como `ENetMultiplayerPeer` es una estrella (todo
pasa por el host), la malla se mide aparte con conexiones ENet crudas y efímeras:

1. Cada peer abre un puerto de sondeo efímero (`create_host_bound("*", 0, …)`) y
   anuncia su id, sus IPs y ese puerto por RPC al host.
2. A los 2 s del último alta (o como máximo a los 8 s), cada peer mide el RTT
   directo contra todos los demás: 3 muestras, se queda la menor, emparejando
   cada eco con su envío en FIFO. Si una IP no contesta en 800 ms, prueba la
   siguiente (LAN y luego loopback).
3. Cada peer manda su fila al host. El host solo elige cuando **todas** las filas
   cubren a **todos**: `min(max(RTT de cada candidato))`. Empate → id menor.
4. Si el host actual no pierde por más de 15 ms, se queda: migrar cuesta. Si
   pierde, manda `rpc_migrate` y todos recargan la escena contra el nuevo host
   (que escucha en `ELECT_PORT`, 7790).

La migración es de lobby, no de partida: recargar la escena reinicia ids, vida y
marcador. `--force-host=other` fuerza la migración para probar el camino sin
depender de que un peer tenga peor RTT. `--elect-port=` cambia el puerto del
host elegido.

Qué falta: relay/NAT traversal (hoy solo funciona en LAN o con puertos abiertos),
lobby de Steam, re-elección si el host cae en mitad de la partida, y armas
servidas por el host. Las oleadas de enemigos están desactivadas en online a
propósito.

---

## Flags de desarrollo

Se pasan después de `--`:

| Flag | Efecto |
|---|---|
| `--shot=/ruta.png` | Captura un frame y sale. Imprime `[img] max/avg/black%`. |
| `--shot-frame=N` | Frame de la captura (por defecto 75); útil para ver estados tardíos. |
| `--env=bare\|tonemap\|glow\|ssao\|fog\|full` | Aísla etapas del entorno. |
| `--amb=0.5` | Fuerza la energía de la luz ambiental (calibración). |
| `--tm=filmic\|aces\|agx\|linear` | Cambia el tonemap. |
| `--demo-fire` | El jugador dispara solo: sirve para revisar feedback en capturas. |
| `--ads` | Fuerza la mira (ADS) para revisar la vista por la óptica. |
| `--move` | El jugador camina en círculos solo: sirve para probar el netcode. |
| `--net-log` | Imprime cada segundo la posición interpolada de los remotos. |
| `--hit-test` | Dispara al primer rival al ritmo y daño del arma activa (prueba del daño autoritativo). |
| `--host` | Arranca un listen server. |
| `--join=IP` | Se conecta a un host. |
| `--port=N` | Puerto base (por defecto 7777). |
| `--spawn=N` | Fuerza el punto de spawn (0–9) para pruebas. |
| `--slot=N` | Empieza con el arma de la ranura N (1 = rifle, 2 = SMG). |
| `--at=x,z` | Coloca al jugador offline en esa posición (QA visual del mapa). |
| `--yaw=grados` | Orientación inicial offline (0 mira al norte, 180 al sur). |
| `--weapon-test` | Prueba automática de armas (ranuras, munición, recarga y animación; 29 comprobaciones) y sale. |
| `--reload` | Recarga el arma activa al arrancar (QA de la animación natural). |
| `--reload-phase=0..1` | Congela la recarga en esa fase para revisar la pose en capturas. |
| `--uav` | Activa el UAV del jugador local al arrancar (QA del radar). |
| `--elect` | Activa el lobby con elección de host por mejor peor RTT. |
| `--elect-port=N` | Puerto del host elegido (por defecto 7790). |
| `--limit=N` | Bajas para cerrar la partida (por defecto 20). |
| `--board` | Deja el marcador visible (QA visual de la tabla). |
| `--force-host=other\|N` | Fuerza el ganador de la elección, para probar la migración. |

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