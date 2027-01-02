# Controles y combate

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]] · [[DOOM-OPS/Arsenal y clases|Arsenal y clases]]

| Acción | Control |
|---|---|
| Caminar, saltar, correr | `WASD`, `Espacio`, `Shift` |
| Disparar, apuntar, recargar | Clic izquierdo, clic derecho, `R` |
| Elegir arma, volver a la anterior | `1–0`, `-`, `=`, `V`, `N` y `J` en el arsenal local completo. `=` equipa el SVD, `V` el Vértice, `N` el Relámpago y `J` el Quiebre. `1–3` en clases. `Q` para volver al arma anterior |
| Granada offline | Mantener `G` para preparar y soltar para lanzar |
| Interactuar con un objetivo | `E` |
| Cambiar de clase offline | `Esc` → Cambiar clase → Programar clase. Se aplica al reaparecer. Al morir también se puede usar `C`. |
| Marcador y pausa | Mantener `Tab`; `Esc` pausa offline y abre ajustes online |
| Campo de tiro | `C` clases, `E` armero temporal, `B` comparar base y configuración, `X` limpiar |

## Movimiento y feedback

El sprint dura cerca de 5 s. La stamina comienza a recuperarse tras 0,9 s y se llena desde cero en unos 3,5 s. Tras agotarla, hay que soltar Shift y recuperar un cuarto para volver a correr. La vida regenera a partir de 3 s sin daño. El HUD indica vida, stamina, munición, recarga, impacto, impacto a la cabeza y dirección del daño. Sensibilidad, volumen, campo de visión y escala 3D se guardan en `user://game_options.cfg`.

## Recarga y disparo

Al iniciar una recarga se descarta cualquier clic de disparo pendiente. Los clics durante la recarga tampoco quedan guardados para el final. En las escopetas de recarga por cartuchos, un clic nuevo puede interrumpir la recarga y disparar cuando el arma está lista y ya tiene un cartucho. El fuego automático responde a si mantienes pulsado el gatillo.

## Retroceso y apuntado

El disparo usa el rayo del centro de la cámara, con dispersión según arma, ADS y movimiento. Se resuelve el tiro y después se aplica el impulso de cámara. Cada arma tiene patrón vertical y lateral. El cañón sube en la animación y el arma retrocede hacia la cámara. La recuperación es más lenta entre disparos próximos, lo que permite que suba la ráfaga, y más rápida al dejarlos. Desde la cadera se aplica el multiplicador `hip_recoil`. Un movimiento de ratón contrario consume primero el retroceso visible, después mueve la orientación base.

- `recoil_pitch` aumenta la subida por disparo.
- `recoil_yaw` escala el movimiento lateral. El signo de cada paso del patrón indica el lado.
- `recoil_recovery` aumenta la velocidad a la que se asienta la cámara.
- `view_kick` aumenta el movimiento visual del arma.

[[DOOM-OPS/Pruebas y próximos pasos|Resultados de las pruebas en el Campo de tiro]].

## Armas y puños de primera persona

El sistema usa un solo rig de puños y mangas cúbicas compartido por el arsenal, el cuchillo y las granadas. Las armas son mallas separadas. Los marcadores de agarre se colocan en el cuerpo, cargador o pieza móvil; la mano entera sigue el objeto durante la animación. La granada se fija a un marcador del puño derecho y el puño izquierdo sigue el pasador. El viewmodel se renderiza en un SubViewport con cámara y capa propias, por delante del mundo. Desde el 4 de diciembre de 2026 las dos cámaras comparten el World3D. Las armas reciben la luz ambiente y las luces cercanas del mapa. El shader conserva los acabados y ajusta la contribución precalculada a partir de la máscara de sombras del suelo, muestreada en la posición del jugador. Las manos conservan su luz de apoyo.

Consulta [[Iluminación del arsenal y los mapas]] para ver la configuración vigente de los materiales, la sombra del arma y las pruebas por mapa.

En Godot 4.7.2 Compatibility se comprobó el cambio de luminosidad de la M4A1, la AK-47 y el SVD entre sol y sombra en Santa Jacinta, la respuesta del SVD a una luz local y la retirada de la máscara al entrar al Campo de tiro. La regresión del arsenal y las pruebas de la M4A1 y el SVD pasaron sin fallos. Registros en `Documents/GameDev/Prueba-Iluminacion-Armas-DoomOps-2026-12-04`.

El agarre del cuchillo se revisó en Blender. El mango quedaba apoyado en el borde del puño derecho. Se giró el marcador de agarre y se centró el mango en la palma, usando la malla existente. En Godot se verificó el contacto durante reposo, preparación, barrido, recuperación y sprint. La suite del arsenal pasó 142 comprobaciones con cero fallos. Capturas y escena de revisión en `Documents/GameDev/Prueba-Agarre-Cuchillo-DoomOps-2026-11-28`.

Referencias de desarrollo. [Minecraft Bedrock y puntos de anclaje](https://learn.microsoft.com/en-us/minecraft/creator/documents/attachables?view=minecraft-bedrock-stable) · [Project Killhouse y retroceso en FPS](https://www.devunallocated.com/projects/project-killhouse/weapon-recoil-condensed).

## Minimapa de combate

El minimapa aparece arriba a la izquierda durante la partida. Muestra una ventana de unos 40 × 35 m de las zonas transitables alrededor del jugador, a partir de la malla de navegación. El terreno se desplaza con el movimiento y el norte sigue arriba. La flecha blanca queda centrada y gira para indicar la orientación del jugador.

Cada disparo enemigo deja un punto rojo durante tres segundos en el lugar desde el que se efectuó, aunque falle. Si ese enemigo vuelve a disparar, el punto se actualiza y su tiempo se reinicia. Los disparos aliados no aparecen. Los contactos que quedan fuera de la ventana se ocultan y solo aparecen al entrar en ella antes de caducar. Los aros del UAV también se recortan a la ventana local. Los puntos se limpian al cambiar de mapa o iniciar otro encuentro.

Godot 4.7.2 verificó disparos de bots enemigos y aliados, renovación y caducidad del punto, limpieza al cambiar de mapa y disparos de los enemigos de Supervivencia. Una prueba entre dos instancias por ENet verificó que ambas reciben solo el contacto del rival. Evidencia en `Documents/GameDev/Prueba-Minimapa-DoomOps-2026-11-28`.

En la prueba con renderizado en Santa Jacinta se comprobó que el terreno se desplaza y la flecha queda centrada. Dos contactos de prueba a 8 y 24 m al este permitieron verificar que solo se muestra el cercano al inicio. Al mover al jugador 16 m al este se vieron ambos en sus posiciones relativas correctas antes de caducar. Se volvieron a probar los disparos aliados y enemigos, la caducidad y el cambio de mapa. Evidencia en `Documents/GameDev/Prueba-Minimapa-DoomOps-2026-11-28`, capturas `Minimapa-local-inicio.png` y `Minimapa-local-desplazado.png`.

Para la implementación de los guantes, las mangas y sus puntos de contacto, véase [[Modelado Actual de las manos]].


Flujo de pausa, equipamiento y pruebas en [[Rediseño de interfaz y cambio de clase]].