# Arsenal y clases

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]] · [[DOOM-OPS/Controles y combate|Controles y combate]]

Valores base del juego, antes de accesorios. El alcance es el alcance del rayo de juego, en metros del mapa. Los valores de retroceso son ajustes de cámara de Godot y se expresan en radianes.

| Tecla | Arma | Daño base | DPM | Munición | Recarga (s) | Alcance | Recoil vertical / lateral |
|---|---|---:|---:|---:|---:|---:|---:|
| 1 | M4A1 | 26 | 620 | 30 | 1,90 | 250 | 0,044 / 0,009 |
| 2 | MP5 | 18 | 900 | 32 | 1,55 | 120 | 0,014 / 0,0048 |
| 3 | 1911 | 33 | 360 | 7 | 1,45 | 70 | 0,027 / 0,005 |
| 4 | Escopeta | 6,5 × 8 | 86 | 5 | 0,58 por cartucho | 45 | 0,045 / 0,005 |
| 5 | AK-47 | 32 | 575 | 30 | 2,18 | 215 | 0,047 / 0,008 |
| 6 | Francotirador | 78 | 48 | 5 | 2,65 | 420 | 0,043 / 0,005 |
| 7 | Cuchillo | 100 | 96 | — | — | 1,85 | — |
| 8 | Arista 90 | 16 | 835 | 48 | 2,12 | 104 | 0,016 / 0,004 |
| 9 | Cóndor 50 | 48 | 250 | 7 | 1,79 | 91 | 0,049 / 0,007 |
| 0 | Sierra G3 | 42 | 340 | 20 | 2,33 | 290 | 0,033 / 0,006 |

Online están disponibles las cuatro primeras. Arista 90 es una compacta con cargador superior, Cóndor 50 es una pistola pesada y Sierra G3 es un rifle semiautomático. Son modelos originales del juego. La escopeta se recarga por cartucho y permite interrumpir la recarga si ya hay munición. La 1911 y la Cóndor animan la corredera. El francotirador tiene ciclo de cerrojo y mira con zoom. El cuchillo ocupa su propia ranura al usar una clase.

## Clases offline

Tres configuraciones persistentes en `user://classes.cfg`. Cada clase elige arma principal, secundaria, un accesorio por arma y una granada por vida. Con una clase equipada, las teclas son **1** principal, **2** secundaria y **3** cuchillo. En el arsenal original se usan las teclas de la tabla.

- **Primarias:** M4A1, MP5, Escopeta, AK-47, Francotirador, Arista 90 y Sierra G3.
- **Secundarias:** 1911, MP5 y Cóndor 50. Una clase no puede repetir la misma arma en las dos ranuras.
- **Compensador:** multiplica los ejes de retroceso y el impulso visual por 0,78 y suma 3° al FOV al apuntar.
- **Láser:** multiplica la dispersión desde la cadera por 0,70.
- **Cargador ampliado:** suma un 35 % de capacidad redondeada, con mínimo de dos unidades, y multiplica el tiempo de recarga por 1,15.
- **Ópticas del M4A1:** punto rojo, anillo réflex y miras de hierro.
- **Granadas:** fragmentación para daño de área y aturdidora para ralentizar e interrumpir ataques.

Las estadísticas base y los patrones están en `scripts/weapon.gd`. Las reglas de las clases y accesorios están en `scripts/loadout_classes.gd`; el menú está en `scripts/class_menu.gd`.
