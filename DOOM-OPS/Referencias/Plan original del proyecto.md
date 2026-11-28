# Proyecto FPS — Plan v1 (solo dev, aprendiendo, placeholders, P2P)

> Objetivo: FPS con *feel* de CoD clásico (MW2/MW3, BO1/BO2) y estética híbrida 2.5D tipo Doom,
> con iluminación moderna y sin pixelado agresivo.
> Orden: niveles de prueba → multijugador → campaña.
> Realidad: 1 persona, aprendiendo, arte placeholder. El plan se recorta a un **vertical slice**.

---

## 0. Los tres cambios respecto al plan ideal

1. **El alcance se divide por 10.** Un solo dev aprendiendo no hace 6v6 con killstreaks. El objetivo
   realista es: **1 mapa, 1 arma, 2 enemigos, 1 modo 1v1/2v2**. Todo lo demás es fase 2+.
2. **P2P con mejor host = listen server con elección de host.** Es la forma correcta y más barata,
   pero tiene límites que hay que aceptar desde ya (ver §4).
3. **No se toca netcode hasta que el disparo se sienta bien en solitario.** El error más caro para
   un dev solo es pasar 3 meses en red antes de saber si el juego es divertido.

---

## 1. Stack concreto

| Pieza | Elección | Por qué |
|---|---|---|
| Motor | **Godot 4.7+ (Forward+)** | Gratis, iteración instantánea, GDScript para aprender, 3D suficiente para este look |
| Niveles | **TrenchBroom + func_godot** | Blockout tipo Quake/Doom en minutos; entidades y triggers desde el editor |
| Red | **Godot multiplayer + Steam** (SteamMultiplayerPeer / GodotSteam) | Steam da lobby, NAT traversal, relay y elección de ruta gratis |
| Netcode avanzado | **netfox** (cuando toque predicción/lag comp) | MIT, tick consistente, rollback, ejemplos de FPS |
| 3D | Blender (solo para placeholders o render a sprite) | — |
| 2D / texturas | Aseprite o Krita | — |
| Audio | Audacity / Reaper + buses de Godot | El feel es 50% audio |
| Control de versiones | Git + repo privado | Desde el minuto 1 |

Alternativa a Steam si no quieres depender de la tienda: **Epic Online Services P2P** (gratis, NAT punch + relay,
cross-platform) o **noray** (relay de netfox). Para empezar, Steam es lo más simple.

---

## 2. Definición del vertical slice (lo único que importa ahora)

**"Slice 0.1" — debe caber en 6–8 semanas de trabajo real.**

- 1 mapa de ~5 minutos, hecho en TrenchBroom, con 3 zonas y una puerta.
- 1 arma (rifle) con: ADS, recoil pattern, viewmodel sprite, fogonazo con luz, casquillos, decals, hitmarker.
- 2 enemigos: uno melee que corre y uno a distancia que hace cover básico.
- 1 modo: **1v1 o 2v2, P2P, host elegido por mejor conexión**.
- HUD mínimo: vida, munición, crosshair dinámico, killfeed, scoreboard.
- Menú: host / unirse por lobby de Steam, elegir mapa, salir.

**Fuera de alcance explícitamente:** campaña, cinemáticas, perks, loadouts, progresión, killstreaks,
killcam, 8 direcciones de sprite, matchmaking público, anti-cheat, consolas, móvil.

---

## 3. El look con placeholders (cómo validarlo sin arte)

No necesitas arte final para saber si el look funciona. Necesitas **una sala de test**:

1. Pasillo de 3×3×20 m con geometría facetada (flat shading, sin curvas).
2. 3 texturas CC0 de 64–128 px (pared, suelo, metal) con nearest + mipmaps + aniso 4x.
3. 1 sprite billboard de enemigo (aunque sea un recorte feo) de 256 px de alto.
4. Iluminación: lightmap horneado + 2 luces dinámicas + SSAO + bloom + niebla volumétrica.
5. Un fogonazo de arma que ilumine la pared y proyecte sombra.

Si esa sala se ve bien, el proyecto es viable. Si no, se corrige el render **antes** de producir arte.
Regla: **geometría facetada + texels grandes + luz moderna**, nunca "pantalla pixelada".

Assets placeholder aceptables: texturas de Quake/OpenGameArt (CC0), enemigos como cápsulas o sprites
de 1 frame, armas como rectángulos. Lo importante es el *timing*, el recoil y el sonido.

---

## 4. Multijugador P2P con "mejor conexión"

### Qué significa en la práctica

**Listen server host-authoritative:** uno de los jugadores es servidor y cliente a la vez. El host
manda; los demás predicen su propio movimiento y se corrigen con el estado del host.

### Cómo se elige el host

1. Se crea un **lobby de Steam** (4–8 jugadores).
2. Cada peer mide RTT contra los demás (ping ligero por el relay de Steam).
3. Se calcula una puntuación por candidato: `max(RTT a los demás)` — minimizar el peor ping, no la media.
   Eso protege al jugador con peor conexión de quedar injugable.
4. Gana el de menor puntuación. Ese arranca el listen server en un puerto virtual.
5. El resto se conecta vía Steam P2P. Steam Datagram Relay hace NAT traversal, oculta IPs y elige ruta.

### Límites que hay que aceptar

- **Ventaja de host**: el host tiene 0 ms de latencia contra sí mismo. Aceptable entre amigos, no para competitivo.
- **Sin host migration al principio.** Si el host se cae, se acaba la partida. Se añade después.
- **Trampas**: en P2P el host puede hacer lo que quiera. No hay anti-cheat posible. Es el precio de no pagar servidores.
- **Escalado**: 2v2 va fino; 4v4 empieza a doler si el host no tiene buena subida. El límite real es la **subida del host**.

### Orden de implementación de red

| Etapa | Qué se hace | Criterio | Estado |
|---|---|---|---|
| MP0 | 2 procesos en localhost, movimiento sincronizado sin predicción | Se ven los dos jugadores moverse | ✅ |
| MP1 | Listen server + interpolación de remotos (20 Hz, buffer de 100 ms) | Movimiento remoto fluido | ✅ |
| MP2 | Disparos validados en el host, daño, regen, muerte y respawn | 1v1 jugable con un amigo | ✅ |
| MP3 | Lobby + elección de host por mejor peor RTT + relay | 2v2 online sin abrir puertos | parcial (sin relay) |
| MP4 | Lag compensation (rewind de hitboxes) | Se acierta a lo que ves | ✅ |

**Decisión de arquitectura:** cada peer simula su propio movimiento y el host valida
los impactos. No hay predicción ni reconciliación del jugador local porque no hay
servidor moviendo a nadie: el input local se siente instantáneo por construcción.
El precio es que un cliente puede teletransportarse; se mitiga validando alcance,
cadencia, línea de visión y el punto del impacto contra el cuerpo. El host se
elige por `min(max(RTT al resto))`.

**No metas netfox en MP0.** Primero entiende el modelo con la API de Godot; netfox entra en MP1/MP2
cuando la predicción manual se te quede corta.

---

## 5. Roadmap de 8 semanas (aprender haciendo)

| Semana | Entregable | Aprendes |
|---|---|---|
| 1 | Godot instalado, repo, mapa de 1 sala en TrenchBroom, controller a tick fijo | Nodos, escenas, `_physics_process`, input |
| 2 | Movimiento completo: sprint, ADS, salto, cámara a refresco del monitor, FOV | Matemáticas 3D, lerp, spring de cámara |
| 3 | Rifle hitscan: cadencia, recoil pattern, dispersión, recarga, viewmodel | Recursos `.tres`, máquinas de estado, animación |
| 4 | Enemigo 1 (melee) con navegación y muerte; daño y hitmarker | NavigationAgent3D, señales, feedback |
| 5 | Enemigo 2 (rango) con cover básico; sala de luz y post-proceso | IA simple, lightmaps, shaders |
| 6 | Loop de partida offline: spawns, rondas, score, HUD | Game state, UI, audio buses |
| 7 | MP0 + MP1: listen server, predicción, interpolación | Multiplayer API, tick, RPC |
| 8 | Lobby Steam + elección de host; test 1v1 con un amigo | Steamworks, NAT, RTT |

Si una semana se desborda, **se recorta el alcance, no se alarga la fase**. El enemigo 2 puede
esperar; el netcode no se empieza hasta que la semana 6 esté cerrada.

---

## 6. Reglas de disciplina (las que salvan el proyecto)

1. **Una cosa nueva por semana.** No arrancar red y arte a la vez.
2. **Nada de campaña hasta que el 1v1 sea divertido.** La campaña multiplica por 10 el trabajo de contenido.
3. **Nada de arte final hasta validar el look.** Placeholders hasta la semana 5.
4. **Cada viernes: build jugable + vídeo de 30 s.** Si no hay vídeo, no hay progreso real.
5. **Timebox al netcode.** Si una etapa de red pasa de 2 semanas, se simplifica (menos features, no más código).
6. **Presupuesto de rendimiento fijo:** 144 fps en 1080p con 8 jugadores. Si baja, se recorta luz, no geometría.
7. **El repo manda.** Nada de escenas duplicadas "prueba_final_v2".

---

## 7. Riesgos y antídotos

| Riesgo | Antídoto |
|---|---|
| El netcode se come el proyecto | Empezar en la semana 7, timebox, P2P listen server en vez de dedicado |
| El look no convence | Sala de luz en la semana 1, antes de producir nada |
| Volumen de arte | Placeholders + pipeline 3D→sprite cuando haya arte; 4 direcciones, no 8, al principio |
| Scope creep (perks, streaks, Talents...) | Lista "fuera de alcance" escrita y visible en el README |
| Aprender Godot y hacer un FPS a la vez | Tutoriales solo de los sistemas que necesitas esa semana, no cursos completos |
| Pérdida de motivación | Build jugable semanal; enseñarlo a alguien cada 2 semanas |

---

## 8. Estado actual (actualizado)

### Hecho

- Vertical slice offline jugable: nivel de 4 zonas generado por código, rifle
  hitscan con ADS/recoil/recarga, enemigo billboard con LOS y strafe, HUD con
  hitmarker, loop de oleadas.
- Sonido 100% procedural: disparo, disparo lejano, impacto, cabeza, click de
  cargador vacío, recarga (salida, cargador fuera/dentro y cerrojo), daño,
  disparo enemigo (carabina), muerte enemiga (quejido + golpe), pasos. Autoload
  `Sfx` (`scripts/audio.gd`).
- **MP0 funcionando**: listen server ENet, alta/baja de jugadores, spawns
  deterministas, sync de transformada a 20 Hz, sprite de jugador remoto, daño
  por RPC al dueño, muerte/respawn y contador de jugadores en el HUD.
- **MP1a**: buffer de estados con interpolación para los remotos (render 100 ms
  en el pasado, 20 Hz de envío, tope de 48 estados), ping real de ENet en el HUD
  y flags `--move`/`--net-log` para probar el netcode sin teclado.
- **MP1b**: combate autoritativo en el host. El tirador reporta el impacto, el
  host valida (daño máximo, cadencia, línea de visión con margen por el lag) y
  transmite vida, muerte, respawn y regeneración. La víctima ya no decide si
  muere. Flag `--hit-test` para probarlo sin apuntar.
- **MP1c**: lag compensation. El host rebobina la pose del objetivo al instante
  que veía el tirador (su RTT completo + la ventana de interpolación) antes de
  validar el impacto, así los tiros cuentan donde se vieron.
- **MP3 (parcial)**: lobby con elección de host por mejor peor RTT. Cada peer abre
  un puerto de sondeo efímero y mide el RTT directo contra los demás con ENet
  crudo (3 muestras, FIFO para emparejar ecos); el host junta la matriz y elige
  `min(max(RTT))`, con 15 ms de margen para no migrar por nada. Si gana otro,
  `rpc_migrate` recarga la escena contra el nuevo host. Probado con 3 procesos:
  matriz completa, host actual se queda, y migración forzada (`--force-host=other`)
  con todos reconectando a 7790. Falta relay/NAT y re-elección en partida.
  `tools/election_test.gd` cubre la matemática (7 casos).
- Look validado con placeholders: geometría facetada + texels de 64 px +
  sombreado plano por shader + charcos de luz horneados + glow.
- Arte 2.5D a 96×128: soldados aliados y enemigos (uniforme, casco, gafas,
  chaleco, rifle y camuflaje procedural). Enemigos militares, no demonios.
- **Viewmodel 3D** (`scripts/viewmodel.gd`): carabina y SMG construidas con cajas
  facetadas y color plano por cara (look Doom), colgadas de una cámara propia en
  un `SubViewport` con FOV de arma (52°). Así el cañón apunta de verdad al
  frente, la óptica de punto rojo queda sobre el cajón y la mira coincide con el
  centro, sin deformación del gran angular del mundo ni atravesar paredes. El
  retroceso, el bob y la subida al cambiar de arma se animan sobre la raíz 3D; el
  fogonazo es un `Sprite3D` en la boca del cañón. ADS propia: vista a través de
  la óptica con cristal translúcido y punto rojo centrado; el arma 3D baja fuera
  de cuadro y entra la vista de óptica. Flag `--ads` para revisarla.
- **Recarga animada**: el viewmodel se parte en mallas independientes (cuerpo,
  cargador, cerrojo y brazo izquierdo). Durante la recarga el arma se levanta y
  se inclina para enseñar la boca del cargador, el cargador cae y el nuevo entra
  con la mano izquierda, y el cerrojo se monta al final (fases 0.40/0.66/0.68–0.80
  del progreso, con clics `mag_out`/`mag_in`/`bolt`). Mientras dura no se puede
  apuntar. QA: `--reload` (natural) y `--reload-phase=0..1` (pose congelada).
- **Segunda arma y ala CQB**: `WeaponScript.Data` con presets (`rifle_data`,
  `smg_data`); el jugador tiene una instancia por ranura y cambia con `1`/`2`/`Q`
  (bloqueo de 0.32 s, munición independiente por arma). La MP5 dispara a 900 RPM,
  pega 18 y recarga en 1.55 s; el rifle mantiene 620 RPM/26. Vista ADS propia para
  la SMG y variante 3D del viewmodel (culata plegable, cañón corto, cargador
  recto). Zona nueva al norte del hall
  (pasillo + sala de 16×14 con pilares, coberturas juntas y pasarela) pensada
  para combate corto. Flag `--slot=N` para arrancar con un arma, `--at=x,z` y
  `--yaw=` para QA visual, y `--weapon-test` (29 comprobaciones) para validar
  ranuras, munición, presets y fases de la recarga.
- **Rachas**: 3 bajas sin morir activan un UAV de 12 s (autoridad del host,
  `rpc_uav`). El HUD estrena radar circular orientado a la cámara con los rivales
  vivos a menos de 45 m, barrido animado y parpadeo en los últimos 3 s. La racha
  se pierde al morir y se limpia al reiniciar la partida. Flag `--uav` para QA.
- **Flujo de partida**: límite de bajas (`--limit=`), pantalla de final con
  ganador y cuenta atrás de 8 s, reinicio automático sin recargar escena (marcador
  y vida a cero), daño bloqueado mientras dura el final, y marcador con TAB
  (bajas/muertes/ping) que emite el host cada 0.5 s. Probado con 2 peers: 4
  partidas seguidas, ambos sincronizados y sin errores.
- Herramienta de QA visual: `--shot=` guarda una captura en el frame `--shot-frame=N`
  (75 por defecto) y reporta `max/avg/black%` para medir exposición sin mirar a ojo.

### Limitación conocida del hardware de desarrollo

Forward+ no corre en este Mac (Intel Iris Pro / MoltenVK). El look se construyó
para `gl_compatibility`, cuyo driver oscurece la escena con luces dinámicas
intensas. Por eso el nivel es unshaded con tono por cara. Ver README para el
detalle y cómo revertirlo en hardware sano.

### Siguiente

1. Perks simples y respawns por equipo (TDM), con el host como autoridad.
2. Relay/NAT traversal y re-elección de host en mitad de partida (resto de MP3).
3. Campaña: primeras misiones con la misma base de armas y enemigos.

---

## 9. Próximos 3 pasos concretos

1. **Meta**: perks simples y TDM con respawns por equipo, host como autoridad.
2. **MP3 final**: relay/NAT y re-elección de host sin recargar la partida.
3. **Contenido**: tercera arma y una zona con más verticalidad antes de tocar
   Steam.

Cuando la sala de test se vea bien y el rifle se sienta bien, se vuelve a este documento y se
planifica el multijugador con datos reales en la mano.