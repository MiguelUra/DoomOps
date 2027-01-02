# DOOM//OPS

Prototipo de FPS con el *gunfeel* de CoD clásico (MW2/MW3, BO1/BO2) y una estética
híbrida 2.5D: geometría facetada y texels grandes como Doom/Quake, pero con
iluminación, post-proceso y sprites en alta resolución — sin pixelar la pantalla.

Estado: **vertical slice jugable** (dos mapas, once armas offline,
soldados enemigos, loop de oleadas) + **multijugador P2P**: listen server ENet,
sincronización a 20 Hz, combate y flujo de partida autoritativos en el host,
lag compensation y elección de host por mejor peor RTT.

---

## Requisitos

- Godot **4.7+**. Verificado con **4.7.2** en macOS e Intel Iris Pro.
- El repositorio contiene el mapa y sus materiales. El juego genera los sprites
  y sonidos al arrancar.

## Abrir y editar en Godot

1. Abre `project.godot` con Godot y pulsa **F5** para abrir el menú principal.
2. Abre `res://scenes/level.tscn` desde el panel **Sistema de archivos**.
   Las zonas `Central`, `PasilloEste`, `SalaB` y `AlaCQB` agrupan la geometría.
3. Para mover coberturas o muros, mueve el nodo padre de la pieza. Para
   cambiar su tamaño, ajusta tanto **Size** de la malla como **Size** de
   la colisión. En `Apariciones` puedes mover el inicio del jugador y los
   puntos de combate.
4. Si cambias el suelo, las paredes o las coberturas, selecciona
   `Nivel` y pulsa **Bake NavigationMesh** en la barra de la vista 3D.
   Guarda la escena para que los enemigos usen las rutas actualizadas.

Los controles se editan en **Proyecto → Ajustes del proyecto → Mapa de
entrada**. Este comando abre la escena editable desde la raíz del proyecto.

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --editor --path . res://scenes/level.tscn
```

## Controles

| Acción | Tecla |
|---|---|
| Mover | `W A S D` |
| Saltar | `Espacio` |
| Correr | `Shift` |
| Disparar | Clic izquierdo |
| Apuntar (ADS) | Clic derecho |
| Recargar | `R` |
| Interactuar con un objetivo de misión | `E` |
| Cambiar de arma | `1` M4A1 · `2` MP5 · `3` 1911 · `4` escopeta · `5` AK-47 offline · `6` francotirador offline · `7` cuchillo offline · `8` Arista 90 offline · `9` Cóndor 50 offline · `0` Sierra G3 offline · `-` Cenzontle offline · `=` SVD offline · `V` Vértice offline · `N` Relámpago offline · `J` Quiebre offline · `Q` anterior |
| Equipar armas de una clase | `1` principal · `2` secundaria · `3` cuchillo · `Q` anterior |
| Preparar y lanzar granada offline | Mantén `G` para quitar el pasador y suelta para lanzar |
| Elegir clase al morir offline | `C` |
| Pausar y continuar en solitario | `Esc` |
| Abrir ajustes en multijugador | `Esc` (la partida sigue) |
| Ver el marcador en duelo o multijugador | Mantener `Tab` |

En **Clases**, desde el menú principal, puedes nombrar y guardar tres configuraciones. En **Personalizar arma** hay una ranura de óptica y hasta dos piezas funcionales en la primaria o una en la secundaria. La M4A1 admite hierro, punto rojo, réflex y un visor de aumento bajo que ocupa un cupo funcional. La escopeta de corredera admite réflex, la 1911 tiene un réflex compacto y el SVD conserva su visor de serie. En duelo y supervivencia, `C` abre el selector al morir y la elección se aplica al reaparecer. En misión, **Cambiar clase** está en la pantalla de derrota y se aplica al reintentar.

Cada arma guarda su munición al cambiar de ranura. Las armas de fuego son hitscan,
con daño que baja a distancias distintas según el arma. La M4A1 está pensada
para la media distancia y la MP5 para combates cercanos a 900 RPM. La dispersión
se abre al moverse o saltar y se cierra al apuntar. Cada arma tiene su propio
patrón de retroceso y tiempo de desenfundado y de recuperación al salir del sprint.
El HUD marca los impactos y los disparos a la cabeza.

Cada arma tiene su propia pose de recarga. La mano de apoyo acompaña el
cargador y vuelve al guardamanos. La recarga en vacío de las armas con cargador
añade tiempo para su gesto final. Mientras dura la recarga, el arma baja de la línea de mira.

La **1911** es semiautomática y usa cargadores de 7 balas. Su corredera
se mueve al disparar y queda abierta cuando el arma está vacía. La
**escopeta** lleva 5 cartuchos, cicla la corredera tras cada tiro y se
recarga cartucho por cartucho. Puedes interrumpir la recarga con un
disparo si ya hay munición o cambiar de arma y conservar lo recargado.

El sprint continuo consume la **stamina** en unos 5 segundos. Empieza a
recuperarse 0,9 segundos después de dejar de correr y tarda 3,5 segundos
en llenarse desde cero. Si la agotas, suelta **Shift** y recupera al menos
un cuarto de la barra para volver a correr.

La vida empieza a regenerarse tras **3 segundos sin recibir daño**. Cada
impacto reinicia la espera. El arco rojo alrededor de la mira indica de
dónde vino el daño. En pausa se pueden ajustar sensibilidad, volumen,
campo de visión y escala 3D. Los cambios se guardan al cerrar el menú.

## Modos en solitario

El minimapa de combate mantiene el norte arriba y se desplaza contigo. La
flecha blanca permanece en el centro e indica tu dirección. Los disparos
enemigos dejan un punto rojo durante tres segundos si su posición de tiro
queda dentro del área visible.

- **Todos contra todos.** Partida individual en Santa Jacinta, Zona Colonial o
  Estación Espacial. Juega contra 11 bots o entra por Multijugador. Gana quien
  consiga 30 bajas primero o lidere al terminar ocho minutos. Si se iguala
  el primer puesto al acabar el tiempo, la ronda termina empatada.
- **Duelo por equipos · Santa Jacinta.** Juegas en Alfa con cinco bots
  aliados contra seis bots de Bravo. Gana el primero en alcanzar 50 bajas o
  el equipo que vaya por delante al terminar los 8 minutos. Las bajas de
  ambos equipos cuentan, hay reaparición protegida y el fuego amigo está
  desactivado. El selector del menú ajusta la cadencia, la reacción y la
  precisión de los bots en ambos modos por equipos. Los bots pueden flanquear
  y buscar cobertura para recuperarse. El resultado incluye la mediana de
  tiempo hasta el primer daño en las vidas en las que hubo algún impacto.
- **Zona rotatoria · Santa Jacinta.** Dos equipos de seis disputan Mercado,
  Plaza y Calle Alta. La zona cambia cada 42 segundos. Con un solo equipo
  dentro, el equipo anota un punto por segundo. Gana el primero en llegar
  a 90 puntos o el que vaya por delante al terminar los 8 minutos.
- **Campo de tiro.** Compara el arsenal o tus clases contra blancos de 4,
  10, 20 y 35 m. `C` cambia la clase, `E` abre el armero temporal,
  `B` alterna entre el arma base y la configurada desde el mismo punto, y
  `X` limpia las marcas y los resultados. Los cambios de prueba son temporales.
- **Misión · Última baliza.** Elige Mercado o Calle Alta en el menú,
  restablece el repetidor de esa entrada, recupera la baliza de la Plaza
  y extráete por el norte. La baliza establece un punto de control.
- **Misión · Corte de señal.** Despeja cada encuentro, activa el terminal de
  Sala B, recupera el módulo del Ala CQB y vuelve a Central para extraerte.
  Recuperar el módulo guarda un punto de control para reintentar la
  extracción. El resultado muestra el tiempo y los puntos.
- **Supervivencia · Oleadas.** Las apariciones se eligen lejos del jugador,
  fuera de su campo de visión o detrás de cobertura.

El soldado mantiene distancia y usa su rifle. El corredor tiene el visor
violeta, se acerca rápido y anuncia su ataque cuerpo a cuerpo con un sonido.
Los objetivos, el punto de control y las posiciones de cada encuentro
pueden editarse en `Nivel/Operacion` en la escena del mapa.

---

## Mapa

### Santa Jacinta

Pueblo colombiano ficticio de 68 × 76 metros, pensado para el todos contra
todos. En el menú inicial, **Santa Jacinta · Explorar** permite recorrerlo
sin enemigos. Abre `res://scenes/pueblo.tscn` para editarlo en Godot.

- **Mercado, al oeste.** Puestos y toldos alternan los pasos y favorecen
  enfrentamientos a corta distancia.
- **Plaza, en el centro.** La fuente y los muros bajos dividen la calle y
  permiten rodear a quien controle el centro.
- **Calle Alta, al este.** Muros y fachadas alternan pasos abiertos y cerrados.
  Los cruces al norte, en la plaza y al sur permiten cambiar de carril.

Los patios de aparición tienen muros desfasados. En multijugador el
anfitrión selecciona las reapariciones dando prioridad a posiciones
cubiertas y alejadas de los rivales.

### Instalación

Cuatro zonas pensadas como banco de pruebas de ritmos distintos:

1. **Hall** (30×24 m): plataforma con escalera, pilares y cajas. Líneas largas.
2. **Pasillo** (14 m, 3.5 m de alto): embudo con luces de emergencia.
3. **Sala B** (20×20 m): estructura central y esquinas; la zona más abierta.
4. **Ala CQB** (16×14 m, al norte del hall): pasillo de entrada, coberturas
   juntas, pilares y una pasarela con escalera. Es la zona donde la SMG manda.

El ala CQB se conecta con la sala central por la puerta norte. La Sala B queda
al este. Los letreros señalan ambos accesos y la malla de navegación conecta
las salas para que los enemigos puedan seguir al jugador entre ellas.
Los enemigos levantan el arma al verte y vuelven a bajarla cuando pierden
la línea de visión.

---

```
scenes/main.tscn        escena raíz
scenes/level.tscn       mapa editable, colisiones, apariciones y malla de navegación
scenes/pueblo.tscn      Santa Jacinta, mapa multijugador de tres carriles
scenes/pueblo_textures/ texturas de cal, adoquín y teja
scenes/level_textures/  texturas que usa el mapa
scripts/main.gd         bootstrap, entorno, oleadas, red y captura de pantalla
scripts/main_menu.gd    menú principal y tema compartido de la interfaz
scripts/team_match.gd   reglas, reapariciones y puntuación del duelo local
scripts/team_bot.gd     selección de objetivos y combate de los bots por equipo
scripts/operation.gd    objetivos, encuentros y punto de control de la misión
scripts/game_options.gd ajustes locales de control, audio y vídeo
scripts/level.gd        generador original del nivel
scripts/player.gd        controller a tick fijo, ADS, recoil, viewmodel, modo remoto
scripts/viewmodel.gd     arma 3D facetada en primera persona (cajas + color por cara), recarga animada por piezas
scripts/weapon.gd        armas hitscan data-driven, dispersión, recarga, trazadoras
scripts/enemy.gd        IA billboard con navegación, movimiento lateral y disparo
scripts/hud.gd           vida, munición, crosshair dinámico, hitmarker, avisos
scripts/net.gd           listen server ENet, sondeo P2P y elección de host
scripts/procgen.gd       texturas, sprites y materiales procedurales
scripts/audio.gd         síntesis de todos los efectos de sonido (autoload `Sfx`)
shaders/flat_level.gdshader   sombreado plano por cara del nivel
tools/audio_test.gd      comprobación de los efectos sintetizados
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

Para jugar en Santa Jacinta, inicia el anfitrión con `--host --map=pueblo`
después de `--`. Los clientes solo necesitan `--join=IP`. El anfitrión
les comunica el mapa al conectarse.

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
| `--ads` | Fuerza la mira (ADS) para revisar el alineado de cada arma. |
| `--move` | El jugador camina en círculos solo: sirve para probar el netcode. |
| `--net-log` | Imprime cada segundo la posición interpolada de los remotos. |
| `--hit-test` | Dispara al primer rival al ritmo y daño del arma activa (prueba del daño autoritativo). |
| `--host` | Arranca un listen server. |
| `--map=pueblo` | Selecciona Santa Jacinta para explorar, jugar oleadas u hospedar una partida. |
| `--explore` | Recorre el mapa seleccionado sin enemigos. |
| `--join=IP` | Se conecta a un host. |
| `--port=N` | Puerto base (por defecto 7777). |
| `--spawn=N` | Fuerza el punto de aparición (0–11) para pruebas multijugador. |
| `--mission` | Inicia Corte de señal directamente. |
| `--waves` | Inicia Supervivencia directamente. |
| `--tdm` | Inicia directamente el duelo local 6v6 en Santa Jacinta. |
| `--zone` | Inicia Zona rotatoria en Santa Jacinta. |
| `--ffa` | Inicia Todos contra todos con bots en Santa Jacinta. |
| `--range` | Abre el Campo de tiro. |
| `--town-mission` / `--town-mission-east` | Inicia Última baliza por Mercado o Calle Alta. |
| `--slot=N` | Empieza con el arma de la ranura N (1 = M4A1, 2 = MP5, 3 = 1911, 4 = escopeta, 11 = Cenzontle offline, 12 = SVD offline, 13 = Vértice offline, 14 = Relámpago offline, 15 = Quiebre offline). |
| `--at=x,z` | Coloca al jugador offline en esa posición (QA visual del mapa). |
| `--yaw=grados` | Orientación inicial offline (0 mira al norte, 180 al sur). |
| `--weapon-test` | Prueba automática de ranuras, munición, poses de recarga y alineación de ambas miras. |
| `--reload` | Recarga el arma activa al arrancar (QA de la animación natural). |
| `--reload-phase=0..1` | Congela la recarga en esa fase para revisar la pose en capturas. |
| `--reload-empty` | Prueba la recarga con el cargador vacío. Se puede combinar con `--reload-phase`. |
| `--uav` | Activa el UAV del jugador local al arrancar (QA del radar). |
| `--elect` | Activa el lobby con elección de host por mejor peor RTT. |
| `--elect-port=N` | Puerto del host elegido (por defecto 7790). |
| `--limit=N` | Bajas para cerrar la partida (por defecto 20). |
| `--board` | Deja el marcador visible (QA visual de la tabla). |
| `--force-host=other\|N` | Fuerza el ganador de la elección, para probar la migración. |

Ejemplo de iteración visual:

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --path . \
  -- --shot="$PWD/shots/test.png"
```

---

## Renderizado

El proyecto abre con **Compatibility (OpenGL)** y una ventana de **1152 × 648**
para la Intel Iris Pro. El mundo 3D se dibuja al **75 %** de la resolución de la
ventana, con el HUD a resolución completa. Las texturas usan mipmaps para
reducir el parpadeo lejano y los charcos de luz del suelo se dibujan con planos
aditivos. En Compatibility, el perfil por defecto usa niebla sin glow.

Santa Jacinta y la instalación usan máscaras de sombra precalculadas en el
suelo. Las sombras de contacto de los personajes se mueven con ellos. Este
perfil mantiene el sombreado plano del mapa en OpenGL y no necesita mapas
de sombra en tiempo real. En Santa Jacinta, el tono de las fachadas sigue la
dirección del sol.

Tras mover edificios o coberturas, puedes regenerar ambas máscaras desde
la raíz del proyecto.

```bash
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tools/bake_shadows.gd
```

Usa `--no-shadows` después de `--` para comparar el rendimiento.

Forward+ dio errores de compilación de shaders en esta Mac. En otro equipo se
puede probar con `--rendering-method forward_plus`; allí el entorno también
activa la oclusión ambiental y la niebla volumétrica.

---

## Plan de desarrollo

El [plan vigente](PLAN.md) reúne lo que ya funciona, la evidencia de pruebas y las decisiones que quedan por aprobar. El orden propuesto comienza por medir la estabilidad en la Mac y revisar partidas completas de Santa Jacinta antes de ampliar el multijugador.
