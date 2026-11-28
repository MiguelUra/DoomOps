# Controles y combate

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]] · [[DOOM-OPS/Arsenal y clases|Arsenal y clases]]

| Acción | Control |
|---|---|
| Caminar, saltar, correr | `WASD`, `Espacio`, `Shift` |
| Disparar, apuntar, recargar | Clic izquierdo, clic derecho, `R` |
| Elegir arma, volver a la anterior | `1–0` en arsenal original; `1–3` en clases; `Q` para la anterior |
| Granada offline | Mantener `G` para preparar y soltar para lanzar |
| Interactuar con un objetivo | `E` |
| Cambiar de clase al morir offline | `C`; en misiones también se ofrece en la pantalla de derrota |
| Marcador y pausa | Mantener `Tab`; `Esc` pausa offline y abre ajustes online |
| Campo de tiro | `C` clases, `E` accesorio, `X` limpiar |

## Movimiento y feedback

El sprint dura cerca de 5 s. La stamina comienza a recuperarse tras 0,9 s y se llena desde cero en unos 3,5 s. Tras agotarla, hay que soltar Shift y recuperar un cuarto para volver a correr. La vida regenera a partir de 3 s sin daño. El HUD indica vida, stamina, munición, recarga, impacto, impacto a la cabeza y dirección del daño. Sensibilidad, volumen, campo de visión y escala 3D se guardan en `user://game_options.cfg`.

## Retroceso y apuntado

El disparo usa el rayo del centro de la cámara, con dispersión según arma, ADS y movimiento. Se resuelve el tiro y después se aplica el impulso de cámara. Cada arma tiene patrón vertical y lateral. El cañón sube en la animación y el arma retrocede hacia la cámara. La recuperación es más lenta entre disparos próximos, lo que permite que suba la ráfaga, y más rápida al dejarlos. Desde la cadera se aplica el multiplicador `hip_recoil`. Un movimiento de ratón contrario consume primero el retroceso visible, después mueve la orientación base.

- `recoil_pitch` aumenta la subida por disparo.
- `recoil_yaw` escala el movimiento lateral. El signo de cada paso del patrón indica el lado.
- `recoil_recovery` aumenta la velocidad a la que se asienta la cámara.
- `view_kick` aumenta el movimiento visual del arma.

[[DOOM-OPS/Pruebas y próximos pasos|Resultados de las pruebas en el Campo de tiro]].

## Armas y puños de primera persona

El sistema usa un solo rig de puños y mangas cúbicas compartido por el arsenal, el cuchillo y las granadas. Las armas son mallas separadas. Los marcadores de agarre se colocan en el cuerpo, cargador o pieza móvil; la mano entera sigue el objeto durante la animación. La granada se fija a un marcador del puño derecho y el puño izquierdo sigue el pasador. El viewmodel se renderiza en un SubViewport con cámara propia, por delante del mundo.

Referencias de desarrollo. [Minecraft Bedrock y puntos de anclaje](https://learn.microsoft.com/en-us/minecraft/creator/documents/attachables?view=minecraft-bedrock-stable) · [Project Killhouse y retroceso en FPS](https://www.devunallocated.com/projects/project-killhouse/weapon-recoil-condensed).
