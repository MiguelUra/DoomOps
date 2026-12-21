---
fecha: 2026-11-28
estado: implementado y verificado en pruebas automáticas
---

# Paquete 1 del arsenal

[[Arsenal y clases]] · [[Modos y mapas]] · [[Plan de desarrollo]]

La auditoría de las diez armas encontró que el temporizador redondeaba la cadencia al cuadro siguiente y perdía el tiempo sobrante. El usuario aprobó corregir ese problema y preparar una prueba jugable con M4A1, MP5, escopeta y Arista 90.

## Cambios aprobados

| Arma | Papel | Cambios |
| --- | --- | --- |
| M4A1 | Referencia de ráfagas a media distancia | 620 DPM de ficha, 30 balas, desenfunde de 0,32 s. Sirve como referencia de manejo. |
| MP5 | Entrar rápido | Desenfunde de 0,24 s, mira completa en ~0,12 s y movimiento apuntando de 3,68 m/s. La cadencia de ficha es 900 DPM. |
| Escopeta | Premio a acercarse en juego local | En local, 17 por perdigón hasta 9 m, 11,75 a 12 m y 6,5 al comenzar el tramo lejano a 16 m. Seis impactos cercanos suman 102. En LAN/online el máximo es 52. |
| Arista 90 | Sostener fuego durante una rotación | 48 balas, 835 DPM de ficha, desenfunde de 0,36 s y mira completa en ~0,17 s. La MP5 entra más rápido y Arista puede sostener más tiempo una ráfaga. |

El temporizador conserva el sobrante mientras hay una secuencia de disparos. La fase visual comienza con el disparo real. El crédito de cadencia se cancela al interrumpir la solicitud, recargar, cambiar de arma o reiniciar. Un cuadro más largo que un ciclo reinicia el crédito y solo se resuelve un disparo por actualización.

El Campo de tiro tiene un blanco cercano de 4 m. El panel identifica arma, rol y accesorio. Cambiar arma o accesorio limpia los resultados y las marcas para que la siguiente prueba tenga su propio recuento.

## Verificación en Windows

Ráfagas automatizadas de 12 tiros por arma en Godot 4.7.2, con FPS fijos y renderizado desactivado. DPM medidos.

| Arma | Ficha | 30 FPS | 60 FPS | 120 FPS |
| --- | ---: | ---: | ---: | ---: |
| M4A1 | 620 | 618,8 | 618,8 | 618,8 |
| MP5 | 900 | 900 | 900 | 900 |
| AK-47 | 575 | 565,7 | 573,9 | 573,9 |
| Arista 90 | 835 | 825 | 825 | 833,7 |

- Pasaron 97 comprobaciones integradas de armas. Las automáticas medidas quedaron dentro del 3 %.
- Un disparo de escopeta al blanco cercano registró 104 de daño. Se fijó la dispersión a cero para comprobar la suma de los ocho perdigones. También se comprobó el reinicio de estadísticas por arma y accesorio.
- La ronda automatizada de Zona rotatoria en Normal, semilla 28112026, alternó las cuatro armas y llegó al límite reglamentario con 90–27 en 200,03 s. Esta ronda verificó la integración de los cambios. La utilidad de cada arma contra personas queda por contrastar jugando.
- Godot mostró avisos de objetos pendientes al cerrar algunas pruebas, como en la auditoría previa. Los registros y CSV están en `Documents/GameDev/Prueba-Arsenal-DoomOps-2026-11-28`.

## Evidencia previa relacionada

- En la [[Pruebas de partidas completas - Santa Jacinta|repetición de Zona]] del 28 de noviembre, Bravo disputó 13 de 14 activaciones con un piloto limitado. Los resultados fueron 90–45 y 54–90. El informe vive en `Documents/GameDev/Prueba-Zona-Rotatoria-2026-11-28`.
- El tirón del primer disparo se investigó en la RX 6700 XT. Las tomas no reprodujeron el tirón fuerte. Tras preparar los efectos durante la carga, la llamada al primer disparo pasó de 1,17–1,28 a 0,26–0,29 ms. El informe y datos viven en `Documents/GameDev/Rendimiento-DoomOps-2026-11-28`.
- La auditoría anterior al cambio contiene los roles sugeridos de las diez armas, capturas y las cifras de cadencia iniciales. Está en `Documents/GameDev/Auditoria-Arsenal-DoomOps-2026-11-28`.

## Corrección del patrón de escopeta

El juego ya trazaba ocho rayos, pero el blanco dibujaba solo el primer impacto al recibir el daño acumulado. El patrón también podía concentrarse hacia un lado por el muestreo al azar. Ahora los perdigones se reparten en pares opuestos alrededor de la mira, con rotación y radios que varían por disparo. Se dibuja una marca por cada impacto en el blanco o en una pared y se conserva un único efecto de partículas por disparo.

En Godot 4.7.2, desde la posición de inicio del Campo de tiro y contra el blanco de 4 m, se registraron ocho marcas en ambos disparos. El diámetro pasó de 54,0 cm desde la cadera a 31,6 cm apuntando, aproximadamente un 41 % menos. Cada disparo gastó un solo cartucho y registró un solo acierto con 104 de daño. Una prueba adicional registró ocho marcas en la pared. La prueba integrada de armas terminó con cero fallos. Las capturas y el guion se guardaron en `Documents/GameDev/Prueba-Escopeta-DoomOps-2026-11-28`.

## Choke de escopeta

Accesorio exclusivo de la escopeta en Clases y en el Campo de tiro. Consume la ranura de accesorio del arma. Multiplica por 0,73 la dispersión desde la cadera y al apuntar. Los valores resultantes son 0,05256 y 0,03066. El modelo muestra un collar en la boca del cañón. Los ocho perdigones y el daño por perdigón conservan sus valores.

Godot verificó la reducción de ambos patrones con la misma semilla, el ciclo con E en el Campo de tiro y la conservación al guardar y recargar una clase. Al cambiar a otra arma se limpia la selección incompatible. La prueba integrada de armas dio cero fallos. Evidencia en `Documents/GameDev/Prueba-Choke-DoomOps-2026-11-28`.

## Prueba anterior de consistencia del daño cercano

El 28 de noviembre de 2026 se revisó el balance con Game Studios. Antes, en local, un enemigo de 100 de vida exigía los ocho perdigones a corta distancia. Un grupo completo podía dejarlo vivo desde unos 6 m. En esa iteración la escopeta pasó a causar hasta 17 por perdigón con impacto a 5 m o menos. Seis suman 102 y cinco suman 85. La bonificación baja suavemente de 5 a 9 m. A partir de los 9 m de distancia real al impacto se aplica la caída base. Se conserva el patrón de ocho perdigones, la reducción de dispersión al apuntar y el choke. LAN/online conserva el daño previo.

En Godot 4.7.2 se repitieron doce secuencias por combinación de distancia, modo de puntería y desviación lateral sobre el torso. Se usó un enemigo estático de 100 de vida y la escopeta de serie. Las distancias de la tabla son al centro del enemigo.

| Condición | Bajas de un tiro antes | Bajas de un tiro después |
|---|---:|---:|
| 4 m desde la cadera, con 18 cm de desviación | 9/12 | 12/12 |
| 5 m desde la cadera, con 18 cm de desviación | 5/12 | 12/12 |
| 6 m, apuntando al centro | 0/12 | 12/12 |
| 6 m, apuntando con 18 cm de desviación | 0/12 | 12/12 |
| 9 m, apuntando al centro | 0/12 | 0/12 |

En la galería de pruebas, desde la cadera a 9 m, algunas secuencias aún exigieron más de dos tiros. La prueba integrada de armas terminó con cero fallos. El guion de la comparación está en `Documents/GameDev/Prueba-Escopeta-DoomOps-2026-11-28/damage-probe.gd`.

## Curva local a 9, 12 y 16 metros

- Cercano, hasta 9 m. 17 por perdigón, 102 con seis impactos y hasta 136 con los ocho.
- Intermedio, a 12 m. 11,75 por perdigón y hasta 94 con los ocho.
- Lejano, desde 16 m. 6,5 por perdigón al comienzo del tramo y caída progresiva hasta 2,275 por perdigón desde 29 m.

Las transiciones son suaves y la distancia se mide desde la cámara hasta el punto de impacto de cada perdigón. LAN/online mantiene su curva previa. La prueba integrada de armas de Godot verificó los tres puntos y terminó con cero fallos.

En la repetición de la prueba de galería con un enemigo estático de 100 de vida a 9 m al centro y sin choke, hubo 12 de 12 bajas de un tiro apuntando al centro y 10 de 12 desde la cadera. Con 18 cm de desviación lateral fueron 12 de 12 apuntando y 5 de 12 desde la cadera.
