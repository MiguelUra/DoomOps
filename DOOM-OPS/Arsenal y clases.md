# Arsenal y clases

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]] · [[DOOM-OPS/Controles y combate|Controles y combate]] · [[Arquitectura y balance del arsenal - referencias|Arquitectura y balance del arsenal]]

Valores base del juego, antes de accesorios. El alcance es el máximo del rayo de juego en metros del mapa. La columna de recarga indica el tiempo con munición restante o por cartucho en la escopeta. La caída de daño y la recarga en vacío se detallan en el pase integral. Los valores de retroceso son ajustes de cámara de Godot y se expresan en radianes.

| Tecla | Arma | Daño base | DPM | Munición | Recarga (s) | Alcance | Recoil vertical / lateral |
|---|---|---:|---:|---:|---:|---:|---:|
| 1 | M4A1 | 26 | 620 | 30 | 1,90 | 250 | 0,034 / 0,006 |
| 2 | MP5 | 20 | 900 | 32 | 1,55 | 120 | 0,017 / 0,0048 |
| 3 | 1911 | 34 | 360 | 7 | 1,45 | 70 | 0,027 / 0,005 |
| 4 | Escopeta | En local, 17 por perdigón hasta 9 m, 11,75 a 12 m y 6,5 a 16 m. Ocho perdigones. En LAN/online, hasta 6,5 por perdigón. | 86 | 5 | 0,58 por cartucho | 45 | 0,045 / 0,005 |
| 5 | AK-47 | 34 | 575 | 30 | 2,18 | 215 | 0,049 / 0,013 |
| 6 | Francotirador | 88 | 48 | 5 | 2,65 | 420 | 0,043 / 0,005 |
| 7 | Cuchillo | 100 | 96 | — | — | 1,70 | — |
| 8 | Arista 90 | 18 | 835 | 48 | 2,12 | 104 | 0,016 / 0,0037 |
| 9 | Cóndor 50 | 51 | 250 | 7 | 1,79 | 91 | 0,049 / 0,007 |
| 0 | Sierra G3 | 44 | 340 | 20 | 2,33 | 290 | 0,037 / 0,006 |
| - | Cenzontle | 13 por perdigón hasta 9 m. Ocho perdigones. | 180 | 6 | 0,65 por cartucho | 42 | 0,042 / 0,006 |
| = | SVD | 64 | 220 | 10 | 2,35 | 380 | 0,052 / 0,0055 |
| V | Vértice | 29 | 800 dentro de la ráfaga | 30 | 2,06 | 210 | 0,029 / 0,007 |
| N | Relámpago | 17 | 1.000 | 30 | 1,74 | 90 | 0,0185 / 0,0053 |
| J | Quiebre | 24 | 700 | 25 | 1,88 | 105 | 0,022 / 0,004 |

La conexión directa admite las cuatro primeras. Las salas dedicadas admiten las armas de fuego de clase. Arista 90 es un subfusil con cargador superior, Cóndor 50 es una pistola pesada y Sierra G3 es un rifle semiautomático. Son modelos originales del juego. La escopeta se recarga por cartucho y permite interrumpir la recarga si ya hay munición. La 1911 y la Cóndor animan la corredera. El francotirador tiene ciclo de cerrojo y mira con zoom. El cuchillo ocupa su propia ranura al usar una clase.

La escopeta lanza ocho perdigones en un grupo centrado. Al apuntar, la apertura base baja de 0,072 a 0,042. En el Campo de tiro y contra geometría estática se dibuja cada impacto válido. El daño al mismo blanco se suma y cuenta como un solo disparo.

## Quiebre

Subfusil automático de corto alcance con un patrón de retroceso moderado de siete pasos. Miguel aprobó 700 dpm, 24 de daño y un cargador base de 25. La caída llega a 12 de daño entre 12 y 31 m de mapa. La recarga tarda 1,88 s con munición y 2,11 s desde vacío. El cargador ampliado sube a 34. El armero también admite punto rojo, réflex de anillo, holográfica, compensador y láser. Se equipa con **J** en el arsenal libre o en **Editor de clases → Principal → Subfusiles**.

La silueta toma de las referencias de la KRISS Vector la carcasa descendente, el hueco detrás de la empuñadura, la culata abierta y el cargador inclinado. El exterior original combina arena y grafito con bordes facetados para la estética 2.5D. La fuente es `art_source/quiebre/quiebre.FCStd`. La misma carpeta contiene la copia editable en Blender y el script de modelado. El GLB tiene 2.118 triángulos distribuidos entre cuerpo, mira de serie, pieza visual móvil y dos cargadores.

El rig compartido conserva la mano dominante en el agarre. La mano de apoyo acompaña el cargador inclinado y pasa a la pieza lateral en la recarga desde vacío. Al recargar, el cuerpo se desplaza hacia la derecha y se aleja de la cámara.

Pasaron 201 comprobaciones del arsenal y 38 con renderizado en Godot 4.7.2. El Campo de tiro verificó impactos a 4 m, disparo y retroceso desde cadera y con mira, recargas parcial y desde vacío, compensador, láser, tres ópticas y capacidad ampliada. Una secuencia de 13 disparos dio 699 dpm según el tiempo de simulación y 535 dpm según el reloj en la Mac Intel con Compatibility. La medición en la PC gamer queda pendiente. El acabado respondió a una luminaria del Campo de tiro y se distinguió al sol y en sombra en Santa Jacinta. Dos clientes locales entraron a Duelo dedicado en Zona Colonial con Quiebre, punto rojo y 34 cartuchos. Quedan pendientes el balance con jugadores y la prueba en el VPS.

Código y recursos del juego en [`a869b7e`](https://github.com/MiguelUra/DoomOps/commit/a869b7e1807da5dd7a9ec03e3a6d41862037cafc).

[[Capturas/quiebre-perfil.jpg|Perfil]] · [[Capturas/quiebre-trescuartos.jpg|Vista de tres cuartos]] · [[Capturas/quiebre-armero.jpg|Armero con holográfica y ampliado]] · [[Capturas/quiebre-mira.jpg|Mira de serie en el Campo de tiro]] · [[Capturas/quiebre-recarga.jpg|Recarga parcial]]

## Rediseño de la Cóndor 50 en FreeCAD

### Diseño vigente

La revisión parte de las proporciones de las cuatro referencias de Miguel. El perfil superior tiene un frontal trapezoidal largo, de aproximadamente tres quintos del conjunto superior, y una corredera trasera corta con estrías rebajadas. Una franja inferior continua une las dos masas. El guardamonte es compacto y la empuñadura de grafito baja casi recta hasta la base, con el talón del cargador al ras. El acabado combina planos de acero satinado, un rebaje lateral oscuro y puntos de mira ámbar.

Se compararon las siluetas con la misma cámara ortográfica. En la malla del cuerpo, la relación de ancho a alto del perfil pasó de 2,08 a 1,73. La fuente editable sigue en `art_source/condor50/condor50.FCStd`, con su copia en Blender. El GLB vigente contiene 1.928 triángulos en cinco mallas.

En primera persona se bajó y alejó ligeramente la pose de cadera, se redujo el giro lateral visual del tiro y se dejó espacio debajo del arma durante los cambios de cargador. La ficha de combate conserva 51 de daño, 250 disparos por minuto, 7 cartuchos de serie y 9 con ampliado. La recarga parcial tarda 1,79 s y la vacía 2,00 s. Se ajustaron a la nueva geometría la mira de serie, el punto rojo compacto, el compensador, el láser y la salida visual de casquillos.

[[Capturas/condor-anterior-perfil.jpg|Perfil anterior]] · [[Capturas/condor-revision-perfil.jpg|Perfil revisado]] · [[Capturas/condor-revision-trescuartos.jpg|Vista de tres cuartos]] · [[Capturas/condor-revision-armero.jpg|Modelo con accesorios en el armero]] · [[Capturas/condor-revision-cadera.jpg|Vista de cadera]] · [[Capturas/condor-revision-recarga.jpg|Recarga parcial]]

Se verificaron 38 controles con renderizado en el Campo de tiro y el editor de clases. Se disparó de serie y con punto rojo y compensador, y se comprobaron ambas recargas, la corredera, el láser y el cargador ampliado. Pasaron también las 189 comprobaciones del arsenal en una copia recién importada. La ficha de combate coincide byte por byte con la anterior. Quedan pendientes la evaluación del jugador y la comprobación en Windows.

### Primera revisión en FreeCAD · 3e12645

La primera revisión se verificó en Godot, pero Miguel rechazó su proporción: la empuñadura se veía corta y el volumen superior se leía como dos bloques separados. Las capturas de esa versión se conservan como referencia histórica.

Modelo exterior de pistola pesada para la estética 2.5D de DoomOps, con frontal largo y facetado, corredera estriada, acero satinado, empuñadura de grafito y puntos de mira ámbar. Se equipa con **9** en el arsenal libre o en **Editor de clases → Secundaria → Pistolas**. La fuente es `art_source/condor50/condor50.FCStd`. En la misma carpeta quedan la copia editable en Blender y el script de modelado. El GLB del juego tiene 2.210 triángulos en cinco mallas.

La ficha `condor50.tres` conserva los valores anteriores, incluidos 51 de daño, 250 disparos por minuto, 7 cartuchos y los tiempos base de 1,79 s en recarga parcial y 2,00 s desde vacío. El cargador ampliado conserva su capacidad de 9. Se mantuvieron las trayectorias de recarga y los clips de manos. El alza de serie sigue la corredera y deja su sitio al punto rojo compacto. Se ajustó la boca del compensador al nuevo frontal y se montó el láser en el riel inferior.

Pasaron 34 comprobaciones con renderizado en Godot 4.7.2 en el Campo de tiro y el editor de clases. Se verificaron el tiro semiautomático, el retroceso, la alineación de las dos miras, ambas recargas, el cierre de la corredera en vacío, la capacidad ampliada y el montaje del compensador y el láser. Pasaron también las 189 comprobaciones del arsenal. El GLB del Relámpago se regeneró con el exportador compartido y coincidió byte por byte con el anterior. Queda pendiente ver el nuevo acabado en Windows y en una partida desplegada.

[[Capturas/condor-freecad.png|Modelo editable]] · [[Capturas/condor-armero.jpg|Cóndor con punto rojo y compensador en el armero]] · [[Capturas/condor-recarga-parcial.jpg|Recarga parcial]] · [[Capturas/condor-recarga-vacia.jpg|Recarga desde vacío]] · [[Capturas/condor-punto-rojo.jpg|Punto rojo en el Campo de tiro]]

## Relámpago

Subfusil de asalto cercano inspirado en la silueta exterior de la MP7 A1. Se equipa con **N** en el arsenal libre o en **Editor de clases → Principal → Subfusiles**. La malla original se creó en FreeCAD con paneles facetados, acabado gris y detalles turquesa. La fuente es `art_source/relampago/relampago.FCStd`. El GLB contiene 2.280 triángulos entre el cuerpo, la mira de serie, la pieza móvil y las dos variantes de cargador. Se conserva una copia editable en Blender.

La ficha `assets/weapons/definitions/relampago.tres` define 17 de daño y 1.000 disparos por minuto. El daño cae de 17 a 9 entre 8 y 25 m de mapa. Usa 30 cartuchos, 41 con ampliado. La recarga base tarda 1,74 s con munición y 1,99 s desde vacío. Admite punto rojo, réflex de anillo, holográfica de ventana ancha, compensador, silenciador, cargador ampliado y láser.

El rig compartido mantiene la mano dominante en el agarre. En la recarga, la mano izquierda pasa del agarre anterior al cargador y, desde vacío, a la pieza móvil. El cuerpo se desplaza hacia la derecha y se aleja de la cámara para dejar espacio al gesto.

Godot 4.7.2 registró 189 comprobaciones del arsenal y 32 en el Campo de tiro con renderizado, todas correctas. Una secuencia real sobre el blanco de 4 m registró 4 disparos y 4 impactos. Dos clientes locales con el protocolo de armero 5 entraron a un Duelo dedicado en Zona Colonial con el Relámpago, punto rojo y 41 cartuchos. Queda pendiente probar el balance con jugadores y desplegar clientes y servidor de esta revisión en el VPS. [Referencia visual del fabricante](https://www.heckler-koch.com/en/Products/Military%20and%20Law%20Enforcement/Submachine%20guns/MP7)

[[Capturas/relampago-freecad.jpg|Modelo en FreeCAD]] · [[Capturas/relampago-armero.jpg|Editor de clases]] · [[Capturas/relampago-mira.jpg|Mira de serie en el Campo de tiro]] · [[Capturas/relampago-recarga.jpg|Recarga parcial]]

## Vértice · 13 de diciembre de 2026

Rifle de asalto compacto de tres disparos por pulsación. El exterior original tiene cuerpo angular azul petróleo, culata hueca y cargador curvo. El modelo editable está en `art_source/vertice/vertice.blend` y el GLB en `assets/weapons/vertice.glb`. Se equipa con V en el arsenal libre o como primaria de una clase.

La ráfaga tiene 800 disparos/min en su interior y una pausa de 0,24 s al terminar. El daño base es 29, cae a 22 entre 26 y 56 m de mapa y el cargador lleva 30 tiros. La recarga parcial tarda 2,06 s y la vacía 2,32 s. Admite punto rojo, réflex de anillo, holográfica gran ventana, compensador, cargador ampliado, láser y empuñadura delantera.

Pasaron 174 comprobaciones del arsenal y 18 en el Campo de tiro. Dos clientes locales en Santa Jacinta confirmaron la mira, la capacidad de 41 con ampliado y las dos ráfagas, separadas por 242 ms. El protocolo dedicado del armero pasa a la versión 3. Actualizar juntos los paquetes de cliente y servidor. El despliegue y la partida con jugadores por Internet quedan pendientes. Capturas y registros en `Documents/GameDev/Prueba-Vertice-DoomOps-2026-12-13`.

## SVD semiautomático · 3 de diciembre de 2026

El SVD se equipa con `=` en el arsenal local y está disponible como arma principal de clase. Mantiene la mira telescópica entre disparos. Su ventaja sobre el Francotirador consiste en el segundo tiro y el cargador de 10 balas. Hace 64 de daño base hasta 38 m y cae a 56 a los 90 m, con multiplicadores de 1,10 en torso alto y 1,8 en cabeza. Dispara una vez por pulsación, hasta 220 DPM. La recarga dura 2,35 s con munición restante y 2,67 s desde vacío. El cargador ampliado admite 14 balas.

El modelo original usa madera facetada, culata calada, guardamanos ranurado y un ocular con lente hundida. La fuente es `art_source/svd/svd.blend` y Godot importa `assets/weapons/svd.glb`. La pose de recarga usa el rig de manos y el recorrido de cargador compartidos. La pieza móvil tiene un recorrido corto al disparar y un gesto adicional en la recarga en vacío. La ficha `assets/weapons/definitions/svd.tres` habilita la mira mediante `scoped`.

Godot pasó 162 comprobaciones de regresión y 16 verificaciones en el Campo de tiro. Se comprobó el acceso con `=`, el apuntado, dos impactos con daño, una pulsación sostenida, las dos recargas y la clase con cargador ampliado. Blender validó la malla sin errores. El GLB tiene 4.700 triángulos entre cuatro mallas, incluidas las dos variantes de cargador. Registros y capturas en `Documents/GameDev/Prueba-SVD-DoomOps-2026-12-03`. Falta contrastar el balance en partidas completas con jugadores.

## Pase integral de armas del 28 de noviembre de 2026

Game Studios revisó el rol de las diez armas. Las referencias de *Call of Duty* sirven para comparar siluetas y funciones de juego. El pase trabaja sobre los modelos facetados, el rig de puños y los materiales originales de DOOM//OPS. Los valores corresponden a enemigos de 100 de vida y a las distancias que se juegan en los mapas del proyecto.

| Arma | Referencia de juego | Daño al cuerpo | Inicio y fin de la caída | Recuperación tras sprint |
|---|---|---:|---:|---:|
| M4A1 | M4 de MWII | 26 → 19 | 23–54 m | 160 ms |
| MP5 | Lachmann Sub de MWII | 20 → 12 | 11–31 m | 100 ms |
| 1911 | 1911 de Black Ops Cold War | 34 → 19 | 9–29 m | 100 ms |
| Escopeta | Hauer 77 de Black Ops Cold War | 17 por perdigón hasta 9 m, 11,75 a 12 m y 6,5 a 16 m en local | 9, 12 y 16 m | 160 ms |
| AK-47 | AK-47 de Black Ops Cold War | 34 → 24 | 25–58 m | 190 ms |
| Francotirador | Pelington 703 y LW3 Tundra de Black Ops Cold War | 88 → 73, multiplica por 1,16 en torso alto y por 1,65 en cabeza | 45–90 m | 230 ms |
| Cuchillo | Gutter Knife de MWIII | 100 al contacto | Alcance de 1,70 m | 90 ms |
| Arista 90 | PDSW 528 de MWII | 18 → 13 | 14–34 m | 130 ms |
| Cóndor 50 | .50 GS de MWII | 51 → 29 | 11–35 m | 170 ms |
| Sierra G3 | Lachmann-762 de MWII y MTZ Interceptor de MWIII | 44 → 34 | 34–72 m | 200 ms |

La MP5 y la 1911 apuntan y se recuperan rápido. Arista 90 sostiene el fuego con 48 cartuchos y recarga más lento que la MP5. El AK pierde control lateral a cambio de mayor daño y la Sierra conserva precisión y daño con disparos separados. La Cóndor puede abatir con dos impactos al cuerpo dentro de su tramo cercano. El francotirador hace 102,08 al torso alto en su tramo de daño máximo. La escopeta en LAN/online conserva su curva anterior.

El desenfundado y el retroceso en primera persona tienen un gesto por arma. Hay movimiento de reposo de amplitud baja y el disparo espera el regreso del arma tras el sprint. La recarga en vacío añade 140–280 ms en armas con cargador, con el gesto final sincronizado a esa duración. El AK carga lateralmente solo al vaciarse. Las dos pistolas tienen tiempos y recorridos distintos en la corredera. Se conserva el ciclo de bombeo por cartucho de la escopeta y el cerrojo del francotirador. Los acabados procedurales diferencian acero cepillado, polímero, madera y filo y atenúan el grano cuando se vuelve demasiado fino en pantalla.

La suite de Godot pasó sin fallos. El Campo de tiro registró impactos de las nueve armas de fuego a unos 3,8 y 35,1 m con dispersión fijada a cero y un golpe del cuchillo. La MP5 hizo 12 a 35,1 m, la M4A1 hizo 23,62 y el AK hizo 31,75. La prueba con renderizado revisó poses y acabados de todo el arsenal y disparos tras sprint con MP5 y Cóndor. También se midió la cadencia de las cuatro automáticas a 60 FPS y se probó por ENet el daño de MP5 y 1911 a 32 m. Las pruebas fueron controladas. El balance en partidas completas queda por medir. Evidencia en `Documents/GameDev/Prueba-Arsenal-DoomOps-2026-11-28`, registros `pase-armas-*` y carpeta de capturas `pase-armas`.

Fuentes consultadas. [Animación de Modern Warfare con Infinity Ward](https://blog.activision.com/call-of-duty/2019-07/Modern-Warfare-Initial-Intel-Detailing-Advancements-in-Animation-and-Authenticity) · [Armas y Gunsmith de MWIII](https://www.callofduty.com/blog/2023/11/call-of-duty-modern-warfare-III-launch-comms-weapons-detail) · [Armas de Black Ops Cold War](https://www.callofduty.com/blog/2020/11/Black-Ops-Cold-War-Weapon-Overview) · [M4 en el Gunsmith de MWII](https://www.callofduty.com/ca/en/blog/2022/09/call-of-duty-modern-warfare-II-fjx-cinder-weapon-vault-guide) · [Ajustes de Lachmann Sub y PDSW 528](https://www.callofduty.com/en/patchnotes/2023/03/Call-of-Duty-Modern-Warfare-II-Warzone-2-Season-02-Reloaded-Patch-Notes.html/1000) · [Ajustes de Lachmann-762 y .50 GS](https://www.callofduty.com/patchnotes/2023/09/Call-of-Duty-Modern-Warfare-II-Warzone-Season-06-Patch-Notes.html).

## Piloto de la MP5 en Blender

La fuente editable está en `art_source/mp5/mp5.blend` y Godot usa `assets/weapons/mp5.glb`. Se trabajó en Blender 5.3 sobre el cuerpo facetado del piloto original. La MP5 lleva la culata retráctil extendida en primera persona. El espacio abierto, las dos guías y la cantonera corta identifican la silueta. El guardamanos también tiene un perfil facetado nuevo. Sus guías, anclajes, puente, cantonera y guardamanos se pueden editar por grupos de vértices en el cuerpo.

Al exportar desde Blender, usar glTF 2.0 en formato GLB, colores de vértice activos y animaciones desactivadas. Mantener `Cuerpo`, `PiezaMovil`, `Cargador` y `CargadorAmpliado` como objetos de nivel superior. Godot construye el nodo raíz y el rig de primera persona usa esas cuatro mallas. El shader del arsenal usa el alfa del color de vértice para el acabado. `art_source` queda fuera de la importación de Godot, por lo que el juego funciona con el GLB exportado. El generador histórico `tools/build_mp5.gd` escribe el piloto de culata fija en `user://mp5-piloto-culata-fija.glb`.

Godot pasó 142 comprobaciones del arsenal. En el campo de tiro se revisaron cadera, mira y recarga. La mira quedó centrada, ambos cargadores se intercambiaron, la recarga en vacío llegó a 32 balas y se verificaron 20 de daño y 900 disparos por minuto. Evidencia en `Documents/GameDev/Prueba-MP5-DoomOps-2026-11-28`. `mp5-modelo-perfil-blender.png` muestra la revisión y `mp5-modelo-perfil.png` conserva el piloto inicial de culata fija.

### Recarga de la MP5 en primera persona

La pose anterior desplazaba el arma hacia el borde derecho durante la recarga. La revisión la lleva hacia el centro, gira el cuerpo lo suficiente para mostrar el cargador y le da un asentamiento corto antes de volver al encuadre habitual. El brazo dominante mantiene el agarre. La mano de apoyo acompaña al cargador durante el intercambio y la variante en vacío conserva su gesto propio sobre la pieza móvil. El ciclo de munición y las duraciones siguen gobernados por la lógica existente del arma.

Los fotogramas clave del cuerpo y del cargador están en `art_source/mp5/mp5_recarga.blend`. Desde la raíz de DoomOps, usar `blender -b art_source/mp5/mp5_recarga.blend --python art_source/mp5/exportar_recarga.py` para regenerar `assets/weapons/mp5_reload_motion.gd`. Godot muestrea ambas trayectorias según el progreso de la recarga y resuelve el agarre de las manos sobre los marcadores del rig. El GLB del modelo se exporta por separado.

Godot pasó 142 comprobaciones del arsenal. En el campo de tiro se activaron por la entrada de recarga una variante con 14 balas y otra en vacío. Ambas llegaron a 32, el contacto de la mano se mantuvo durante el tramo del cargador y la pieza móvil actuó en la variante en vacío. Capturas y GIF en `Documents/GameDev/Prueba-MP5-DoomOps-2026-11-28/recarga-blender`. Referencias de encuadre, peso y actuación en primera persona. [Infinity Ward en Modern Warfare](https://blog.activision.com/call-of-duty/2019-07/Modern-Warfare-Initial-Intel-Detailing-Advancements-in-Animation-and-Authenticity) · [Bungie en GDC](https://www.gdcvault.com/play/1022298/The-Art-of-First-Person).

#### Revisión de la pose elevada

La segunda pasada mueve el cuerpo de la MP5 desde el hombro derecho hacia arriba y lo gira hacia el jugador antes de separar el cargador. La inclinación se sostiene durante el intercambio y abre la vista al cargador y a la mano de apoyo. Las curvas revisadas están en `mp5_recarga.blend`. Se conservaron las curvas locales del cargador y la sincronía de la recarga.

Godot pasó 142 comprobaciones con cero fallos. En el campo de tiro se verificó que ambas variantes llegan a 32 balas y se revisó visualmente el nuevo ángulo. Las capturas de la revisión están en `Documents/GameDev/Prueba-MP5-DoomOps-2026-11-28/recarga-elevada`.

Para probar el encuadre, la MP5 quedó una pulgada a la derecha (0,0254 unidades en el eje horizontal de la cámara) desde la cadera y durante la recarga. El desplazamiento se desvanece al apuntar. Godot pasó las 142 comprobaciones del arsenal y el campo de tiro confirmó la mira centrada. Captura en `Documents/GameDev/Prueba-MP5-DoomOps-2026-11-28/mp5-una-pulgada-cadera.png`.

## Proporciones de la M4A1 y recargas en primera persona

La M4A1 tenía una malla más corta que la AK-47 dentro del rig de primera persona. Su longitud pasó de 1,012 a 1,151 unidades de Godot. La AK sirve como referencia con 1,068. Se alargaron culata, guardamanos y cañón, se ensanchó el cuerpo y se acercó la pose desde la cadera. Se adelantó la mano de apoyo y se ajustó la dominante. La separación de los marcadores pasó de 0,422 a 0,480 unidades. Son medidas del modelo de juego. El punto del fogonazo y la mira de hierro siguen el nuevo extremo del arma. Las tres miras mantienen la alineación delantera y trasera con el centro de la cámara en ADS.

Cada una de las ocho armas con cargador tiene puntos propios de despeje, salida, entrada y giro de la pieza. La mano de apoyo sigue el marcador del cargador, incluso mientras cambia de pieza fuera de cuadro, y vuelve al agarre con un arco. La M4A1 expone el brocal y en vacío usa un contacto anclado a su lateral. La AK conserva un giro de cargador más pronunciado y la Arista 90 se despeja hacia arriba. MP5, 1911, Cóndor, Sierra y Francotirador tienen recorridos distintos. Las pistolas cierran la corredera de forma progresiva durante la recarga en vacío. En la escopeta la mano lleva y orienta cada cartucho al insertarlo. El progreso, los clics y el gesto final se coordinan con el ciclo de recarga del juego.

Godot completó 19 secuencias con renderizado, recargas parciales y en vacío de las nueve armas de fuego más la variante con cargador ampliado de la M4A1. También se verificaron las tres ópticas, la recarga de la M4A1 con R de 8 a 30 balas y 142 comprobaciones de la suite integrada. Las capturas comparativas, el vídeo y el registro están en `Documents/GameDev/Prueba-Recargas-DoomOps-2026-11-28`.

Referencias de animación de videojuegos. [Infinity Ward sobre peso y recargas en Modern Warfare](https://blog.activision.com/call-of-duty/2019-07/Modern-Warfare-Initial-Intel-Detailing-Advancements-in-Animation-and-Authenticity) · [Blizzard sobre animación en primera persona de Overwatch](https://gdcvault.com/play/1024319/Animation-Bootcamp-The-First-Person) · [Bungie sobre animación en primera persona de Destiny](https://www.gdcvault.com/play/1022297/The-Art-of-First-Person) · [M4 en el Gunsmith de Modern Warfare II](https://www.callofduty.com/blog/2022/09/call-of-duty-modern-warfare-II-fjx-cinder-weapon-vault-guide).

### Rediseño desde cero de la M4A1 · 3 de diciembre de 2026

La nueva malla de primera persona toma de las referencias la culata telescópica, el guardamanos estriado, la torre delantera triangular y el asa de transporte. Usa color por vértice con polímero oliva y metal gris. El asa viene con las miras de hierro en el arsenal sin clase. Las clases pueden seleccionar punto rojo, anillo réflex o miras de hierro.

La fuente editable está en `art_source/m4a1/m4a1.blend`. El GLB en `assets/weapons/m4a1.glb` contiene siete mallas y 10864 triángulos entre el cuerpo, la pieza móvil, los dos cargadores y las tres ópticas. La escena `m4a1_recarga.blend` incorpora las nuevas mallas. La exportación de sus curvas produce el mismo SHA-256 que antes. Los valores de combate siguen en la ficha de la M4A1.

Godot pasó 162 comprobaciones de regresión y 24 verificaciones con renderizado en el Campo de tiro. Se probaron el encuadre, las tres miras desde clases, el disparo, la recarga parcial y en vacío a 30 balas y la recarga del ampliado a 41. Blender comprobó las tres configuraciones de la malla. Capturas, registros y copia anterior en `Documents/GameDev/Prueba-Rediseño-M4A1-DoomOps-2026-12-03`.

### Piloto de la M4A1 en Blender

Se partió de la malla facetada del juego. Blender contiene un guardamanos de perfil más continuo, ventanas laterales y una culata con carrillera, refuerzos y cantonera diferenciados. La fuente está en `art_source/m4a1/m4a1.blend`. Exportar a `assets/weapons/m4a1.glb` con color de vértice activo y animaciones desactivadas. Mantener cuerpo, pieza móvil y los dos cargadores como objetos raíz. Las ópticas siguen montadas por el juego.

En primera persona la M4A1 sube y gira hacia el jugador con un movimiento más contenido que la MP5. El cargador sigue un recorrido propio con una entrada más vertical y el arma se asienta antes de volver al hombro. La posición habitual desde la cadera conserva el encuadre de la M4A1, que ya queda más a la derecha que la MP5 ajustada. Las manos siguen los marcadores de Godot. La fuente de las curvas es `art_source/m4a1/m4a1_recarga.blend`. Desde la raíz del proyecto se exportan con `blender -b art_source/m4a1/m4a1_recarga.blend --python art_source/m4a1/exportar_recarga.py`.

Godot pasó 142 comprobaciones. Las tres ópticas se alinearon con el centro y los dos cargadores se intercambiaron. La entrada de recarga del campo de tiro dejó 30 balas en la recarga parcial y en vacío, y 41 con el cargador ampliado. Las capturas y GIF están en `Documents/GameDev/Prueba-M4A1-DoomOps-2026-11-28`.

#### Revisión completa de materiales y cargadores

La M4A1 usa un atlas UV original de 512 × 512 hecho en Blender. Incluye metal anodizado, bordes bruñidos, polímero oliva, goma y latón como acabados separados. Se definieron la ventana lateral, los pasadores, los bordes del brocal, las ranuras del guardamanos y la empuñadura. Los dos cargadores se reconstruyeron con perfil curvo continuo, canales, base y un cartucho visible como detalle de la malla. Las tres ópticas se exportan con sus acabados y se montan por separado desde Godot.

La fuente `art_source/m4a1/m4a1.blend` contiene el atlas empaquetado. Para regenerar el GLB, mostrar las tres ópticas y exportar los siete objetos de nivel superior con UV, textura y color de vértice activos, en formato GLB y sin animaciones. Godot extrae `assets/weapons/m4a1_M4A1_Acabados.png` desde el GLB y el shader usa ese atlas en las piezas importadas de la M4A1. La escena animada `m4a1_recarga.blend` lleva las mismas mallas actualizadas. Se comprobó por hash que sus curvas exportadas son idénticas a las del piloto anterior.

En Godot se confirmó la textura de 512 × 512 y se revisaron el perfil, la cadera, las tres miras y la visibilidad de los detalles durante la recarga. Las 142 comprobaciones del arsenal pasaron con cero fallos. Recarga parcial y en vacío de 30 balas y recarga con ampliado de 41 verificadas. Evidencia y comparación con el piloto anterior en `Documents/GameDev/Prueba-M4A1-DoomOps-2026-11-28/rework-visual`.

## Rework visual de la 1911 y la escopeta

La 1911 usa corredera de acero con biseles y muescas, cachas de nogal texturizado, medallones y tornillos visibles. Sus dos cargadores tienen perfiles nuevos, base diferenciada y un cartucho visible durante el gesto de recarga. La escopeta distingue metal, madera y goma. En Blender se rehízo el guardamanos móvil con nervaduras, se definieron el portón de carga, la unión de la culata y el soporte de la mira, y se reconstruyó el cartucho rojo con base de latón.

Las fuentes son `art_source/1911/1911.blend` y `art_source/escopeta/escopeta.blend`. Cada una tiene su propio atlas UV empaquetado de 512 × 512. Para exportar a `assets/weapons`, usar GLB con color de vértice activo, UV y textura, animaciones desactivadas y las piezas como objetos de nivel superior. Godot extrae el atlas y aplica el material a la malla importada. La corredera, el guardamanos móvil y las piezas de recarga se mueven con el rig de Godot.

Godot pasó 142 comprobaciones con cero fallos. En el campo de tiro confirmamos las miras centradas, el cargador ampliado de la 1911, el montaje del choke y la visibilidad de las piezas de recarga. Desde vacío, los ciclos terminaron en 7 balas y 5 cartuchos. Capturas y registro en `Documents/GameDev/Prueba-1911-Escopeta-DoomOps-2026-11-28`.

#### Martillo de la 1911 y anclaje de miras de la escopeta

Se añadió un martillo facetado con ojal visible detrás de la corredera de la 1911. Blender lo exporta como el objeto `Martillo` con su pivote. Godot usa el recorrido de la corredera para inclinar la pieza en primera persona. En la escopeta, la base del punto delantero se integra al cañón y el alza trasera se monta sobre una base con dos pilares unidos al cajón.

Se revisaron la vista de perfil y el apuntado en Godot, el movimiento del martillo al abrir la corredera y las recargas completas. Las 142 comprobaciones del arsenal pasaron con cero fallos. Evidencia en `Documents/GameDev/Prueba-1911-Escopeta-DoomOps-2026-11-28/martillo-y-miras`.

## Rework visual del Francotirador y la Arista 90

El Francotirador distingue el chasis oliva, el acero del cajón, la cantonera y el visor de lentes verdosas. En Blender se definieron los anillos del visor, sus monturas, la unión de la culata y la palanca del cerrojo. Los dos cargadores se reconstruyeron con nervaduras y bases separadas. La Arista 90 conserva su silueta compacta y su cargador superior. Se añadieron paneles oscuros sobre el polímero verde, respiraderos, monturas de las miras y dos cargadores superiores nuevos con una franja oscura y marcas ámbar.

Las fuentes son `art_source/francotirador/francotirador.blend` y `art_source/arista90/arista90.blend`. Cada una contiene un atlas UV empaquetado de 512 × 512. Exportar GLB con textura y color de vértice activos, animaciones desactivadas y los cuatro objetos como raíces. Las piezas nuevas usan el rig de primera persona de Godot y los marcadores existentes.

Godot pasó 142 comprobaciones. El campo de tiro confirmó miras centradas, zoom y recorrido del cerrojo del Francotirador, salida hacia arriba del cargador de la Arista 90, intercambio de las mallas de cargador ampliado y recargas base desde vacío a 5 y 48 balas. Capturas y registros en `Documents/GameDev/Prueba-Francotirador-Arista-DoomOps-2026-11-28`.

## Recargas en Blender de la escopeta, el Francotirador y la Arista 90

La escopeta se eleva e inclina para presentar el portón. El arma sostiene esa pose entre cartuchos, mientras la mano de apoyo acompaña cada cartucho y vuelve al guardamanos. Al finalizar o interrumpir la recarga, el cuerpo vuelve progresivamente a la pose habitual. El Francotirador usa una presentación más contenida, un asiento visible del cargador y una curva propia del cerrojo en vacío. La Arista 90 gira para mostrar su cuna y da prioridad a la separación vertical del cargador superior antes del intercambio.

Las curvas editables están en `art_source/escopeta/escopeta_recarga.blend`, `art_source/francotirador/francotirador_recarga.blend` y `art_source/arista90/arista90_recarga.blend`. Desde la raíz del proyecto, abrir la fuente con `blender -b <archivo.blend> --python art_source/exportar_recarga.py`. Godot muestrea el cuerpo y la pieza según el progreso de la recarga y anima las manos con los marcadores del rig. En la escopeta el cuerpo se interpola con un progreso independiente del ciclo de cada cartucho.

Godot pasó 142 comprobaciones. En el campo de tiro se probaron las recargas parciales y en vacío de las tres armas, el contacto de la mano, la estabilidad de la escopeta entre cartuchos y su interrupción al disparar. Las capacidades verificadas fueron 5, 5 y 48. Capturas, GIF y registros en `Documents/GameDev/Prueba-Recargas-3-Armas-DoomOps-2026-11-28`.

## Recargas en Blender de la AK-47 y la Sierra G3

3 de diciembre de 2026. La AK-47 presenta el brocal con una inclinación más marcada y el cargador curvo dibuja un arco visible. La Sierra G3 mantiene el rifle más firme y usa una entrada de cargador más recta. Las dos tienen curvas propias para el cuerpo, el cargador y la pieza móvil en la variante en vacío. Las manos visuales usan los agarres de Godot. La Cóndor 50 conserva su recarga anterior por decisión de Miguel.

Fuentes de Blender en `art_source/ak/ak_recarga.blend` y `art_source/sierra/sierra_recarga.blend`. Se exportan con `blender -b <archivo.blend> --python art_source/exportar_recarga.py` desde la raíz de DoomOps. En el campo de tiro se verificaron los ciclos parciales y en vacío, el contacto del guante con el cargador y las capacidades finales de 30 y 20 balas. La suite del arsenal pasó 146 comprobaciones con cero fallos. Evidencia en `Documents/GameDev/Prueba-Recargas-AK-Sierra-DoomOps-2026-12-03`.

## Prueba de cuatro armas

La M4A1 es la referencia, la MP5 desenfunda y apunta antes, Arista 90 sostiene la ráfaga con sus 48 balas y la escopeta premia el impacto completo de cerca en local. La cadencia ya conserva el tiempo sobrante entre cuadros. [[Paquete 1 del arsenal|Valores de manejo y mediciones]].

## Auditoría de accesorios y miras · 12 de diciembre de 2026

La auditoría verificó el sistema de clases, las miras intercambiables de la M4A1, los visores fijos y el Campo de tiro. Pasaron 162 comprobaciones del arsenal y 10 de accesorios. La propuesta es un armero por arma con óptica propia, hasta dos piezas funcionales en la primaria, una en la secundaria y comparación A/B. El reporte incluye fuentes oficiales y criterios por fase. El piloto local se implementó en la revisión siguiente.

Reporte y registros en `Documents/GameDev/Reporte-Accesorios-DoomOps-2026-12-12`.


## Piloto local del armero · 12 de diciembre de 2026

En **Clases**, cada arma tiene su propio panel **Personalizar arma** con ranuras para óptica, boca, cargador o tubo y montura auxiliar. Las primarias admiten dos piezas funcionales y las secundarias una. Hierro y retículas sin zoom quedan fuera de ese límite. El visor opcional de la M4A1 consume un cupo, fija el FOV ADS de ficha en 42°, usa una retícula circular y reduce la velocidad de encare a 0,84 de la original. El zoom pasa a la ranura de óptica y el compensador conserva su reducción de retroceso. SVD y Francotirador conservan el visor de fábrica.

Se construyeron en Blender el alza de hierro para M4A1, el punto rojo, el réflex de anillo, el réflex compacto de la 1911 y el visor de aumento bajo. El fuente editable está en `art_source/optics/optic_library.blend` y el GLB en `assets/weapons/optic_library.glb`. La escopeta de corredera comparte el réflex de anillo. El compacto sigue el movimiento de la corredera. El catálogo `scripts/armory.gd` resuelve compatibilidad, cupos y estadísticas. El guardado por IDs conserva las clases del formato anterior y solo cambia al guardar. En el Campo de tiro, E abre el armero temporal y B alterna entre base y configuración con munición llena y desde la misma posición de prueba.

Godot pasó 162 comprobaciones del arsenal y 36 del piloto con renderizado. Se verificaron la migración y reapertura de clases, la validación de cupos, las configuraciones de la M4A1, la escopeta y la 1911, el visor de serie del SVD y las recargas de 41 de la M4A1. Las cinco geometrías de Blender pasaron la revisión sin errores. Capturas y registros en `Documents/GameDev/Prueba-Armero-DoomOps-2026-12-12`. La integración posterior se documenta en [[Implementación del multijugador dedicado]].

## Balance del armero en Santa Jacinta · 12 de diciembre de 2026

Se completaron 116 partidas locales, 58 de Duelo y 58 de Zona rotativa, con un participante automatizado y 11 bots normales. La Cenzontle con choke y láser alcanzó 12,86 bajas/min frente a 8,78 de serie. Se redujo el efecto del choke de la Cenzontle del 27 % al 16 % tanto en cadera como en mira. En las mismas cuatro condiciones, la combinación bajó a 9,79 bajas/min. Al sumar cuatro cruces con semillas nuevas, la combinación superó a la Cenzontle base en cuatro de ocho y quedó en 818,9 frente a 828,1 de daño/min. Choke y tubo ampliado siguieron dando 11,33 bajas/min frente a 9,21 de serie, con más tiempo en recarga.

El choke de la escopeta de corredera conserva el 27 %. El cargador ampliado de la 1911 dio 21,6 % más bajas/min en la primera tanda y 9,3 % en la confirmación con la pistola como arma única. Se conservaron los valores de la 1911, la M4A1 y el SVD. Pasaron 162 comprobaciones del arsenal. Informe y registros en `Documents/GameDev/Prueba-Balance-Armero-Santa-Jacinta-2026-12-12`. Queda pendiente la sesión humana.

## Armero para el arsenal local completo · 12 de diciembre de 2026

La MP5 y la Arista 90 admiten punto rojo y réflex de anillo. La AK-47 y la Sierra G3 también admiten el visor de aumento bajo. La Cenzontle admite el réflex de anillo y la Cóndor 50 comparte el punto rojo compacto con la 1911. El Francotirador y el SVD tienen visor de serie y admiten las piezas funcionales del armero. El cuchillo se equipa como arma cuerpo a cuerpo.

El punto rojo compacto se rediseñó en Blender con una ventana más amplia, un punto rojo más grande y un contorno oscuro. Sigue la corredera de ambas pistolas. El archivo editable es `art_source/optics/optic_library.blend` y Godot importa `assets/weapons/optic_library.glb`. El ID de guardado sigue siendo `micro`.

Godot pasó 162 comprobaciones del arsenal y 80 del armero con renderizado. Se verificaron selección en Clases, guardado por ID, monturas en el Campo de tiro, encare, comparación A/B, los dos visores de serie, disparo con las pistolas y recarga en vacío de la Arista con ampliado. Se revisó el punto rojo de ambas pistolas sobre fondos claro y oscuro. Capturas y registros en `Documents/GameDev/Prueba-Armero-Completo-DoomOps-2026-12-12`.

## Holográfica, cargador ligero y empuñadura · 13 de diciembre de 2026

La M4A1 y la MP5 admiten la holográfica de ventana ancha, con el FOV y encare de serie y coste cero. El cargador ligero baja la capacidad de 30 a 24 en la M4A1 y de 32 a 26 en la MP5. Reduce el tiempo base de recarga un 16 % y ocupa un cupo de cargador. La empuñadura delantera está disponible en M4A1, AK-47 y Sierra G3. Con encare completo y en movimiento, el multiplicador de dispersión pasa de 1,60 a 1,30. Encarar tarda alrededor de un 8,7 % más. La empuñadura compite con el láser en montura auxiliar.

Se completaron 140 partidas automatizadas en Santa Jacinta, 70 de Duelo por equipos y 70 de Zona rotativa. La M4A1 con las tres piezas dio 15,19 bajas/min frente a 14,81 de serie. En ocho cruces, la MP5 con holográfica y ligero dio 13,89 bajas/min frente a 13,24 de serie, con una caída del 1,3 % en daño/min. Con Recarga táctica, compensador y ampliado dieron 16,31 bajas/min y ligero dio 15,81. La variante experimental con solo un 10 % de reducción de recarga se descartó tras el contraste. La cifra vigente del ligero es 16 %.

Las tres piezas se hicieron desde cero en Blender. Fuente editable en `art_source/attachments/attachment_library.blend` y exportación en `assets/weapons/attachment_library.glb`. Pasaron 162 comprobaciones del arsenal y 31 con renderizado en el Campo de tiro. Informe, capturas y datos en `Documents/GameDev/Prueba-Nuevos-Accesorios-DoomOps-2026-12-12`.

## Visor compacto SVD y silenciador · 13 de diciembre de 2026

El SVD admite un visor compacto de un cupo con FOV de 42° frente a los 31° de serie, retícula de aro abierto y encare un 11,5 % más rápido. El silenciador está disponible en el SVD, la M4A1 y la MP5. Ocupa boca, tiene audio propio, reduce el destello y alarga el encare un 13,6 %. En modos locales por equipos, los bots reciben un aviso a 28 m de serie o 15 m con silenciador en campo abierto. Ante una pared, el radio se reduce a la mitad. El aviso permite priorizar al tirador al elegir un blanco y los bots comprueban la línea de visión al atacar.

En 140 partidas automatizadas de Santa Jacinta se compararon las piezas en Duelo y Zona rotativa. Con el ajuste de 15 m, el SVD con ambas piezas pasó de 13,24 a 12,79 bajas/min respecto al arma de serie, y del 95,7 % al 34,8 % de disparos con aviso. El SVD con silenciador solo dio 14,64 bajas/min y 1.155,6 de daño/min, frente a 1.150,1 de serie. La prueba con 12 m había dado un 19,4 % de disparos con aviso para la combinación. Las partidas sustentan el ajuste de 15 m como valor vigente.

Fuente de las piezas en `art_source/attachments/svd_accessories.blend`. El visor de serie se separó en la malla `MiraSerie` del SVD y pasó la comparación de triángulos contra la exportación anterior. Pasaron las 162 comprobaciones del arsenal, 28 de las piezas y 36 del piloto en Godot. Informe, capturas y evidencia en `Documents/GameDev/Prueba-Visor-SVD-y-Silenciador-2026-12-13`.

## Armero en partidas dedicadas · 13 de diciembre de 2026

El armero está disponible desde Multijugador online y en la selección de clase durante la partida. El servidor dedicado valida los IDs del arma y de cada pieza, aplica los límites de la clase y replica el equipo al entrar, al reaparecer y al cambiar de arma. La clase programada entra en la siguiente vida. El equipo autorizado se monta en primera persona y se muestra en el marcador de los demás clientes. El servidor deriva del mismo equipo la munición, la recarga, la dispersión y el sonido.

El servidor emite el sonido silenciado hasta 15 m en campo abierto y hasta 7,5 m detrás de una pared. Los enemigos que lo oyen pueden recibir un aviso de un segundo en el radar. Los compañeros pueden oír el disparo sin recibir ese aviso.

Tres partidas 6v6 de Santa Jacinta con clientes Godot automatizados por ENet local, desde la admisión hasta el resultado del servidor. Duelo 50–40, Zona rotatoria 90–55, Duelo con PCK exportado 50–43. Se verificaron 36 resultados de cliente, las miras montadas, el visor compacto SVD, el silenciador, la capacidad de los cargadores, las recargas y el cambio de clase al reaparecer. La regresión de arsenal completó 162 comprobaciones. Más detalles en [[Implementación del multijugador dedicado]].

## Clases offline

El editor vigente muestra modelos por categoría, un visor 3D giratorio y miniaturas de los accesorios compatibles. Las piezas montadas y las estadísticas se actualizan en el visor al elegirlas. [[Rediseño de interfaz y cambio de clase#Editor visual de clases|Flujo del editor y capturas]]

Tres configuraciones persistentes en `user://classes.cfg`. Cada clase elige arma principal, secundaria, ópticas, hasta dos piezas funcionales en la principal y una en la secundaria, tipo de granada y hasta tres bonificaciones, una por categoría. La carga base de granadas es una por vida. Reserva táctica permite llevar dos aturdidoras. Con una clase equipada, las teclas son **1** principal, **2** secundaria y **3** cuchillo. En el arsenal original se usan las teclas de la tabla.

- **Primarias:** M4A1, MP5, escopeta de corredera, AK-47, Francotirador, Arista 90, Sierra G3, Cenzontle, SVD y Vértice.
- **Secundarias:** 1911, MP5 y Cóndor 50. Una clase no puede repetir la misma arma en las dos ranuras.
- **Compensador:** multiplica los ejes de retroceso y el impulso visual por 0,78.
- **Láser:** multiplica la dispersión desde la cadera por 0,70.
- **Cargador ampliado:** suma un 35 % de capacidad redondeada, con mínimo de dos unidades, y multiplica el tiempo de recarga por 1,15.
- **Choke:** reduce la dispersión desde la cadera y al apuntar un 27 % en la escopeta de corredera y un 16 % en la Cenzontle. Con choke, los valores de cadera y mira son 0,05256 y 0,03066 en corredera y 0,06384 y 0,03696 en Cenzontle.
- **Ópticas del piloto:** M4A1 con hierro, punto rojo, réflex y visor de aumento bajo. Escopeta de corredera con réflex. 1911 con réflex compacto. SVD con su visor de serie.
- **Granadas:** fragmentaria con diámetro letal de 8 m y daño parcial hasta el límite de 6 m de radio. Aturdidora para ralentizar e interrumpir ataques.

Las estadísticas base y los patrones están en `scripts/weapon.gd`. Las clases se guardan en `scripts/loadout_classes.gd` y el catálogo de piezas está en `scripts/armory.gd`. El menú se abre desde `scripts/class_menu.gd`.

## Prueba anterior de daño y área de las granadas

Revisión del balance actual con Game Studios el 28 de noviembre de 2026. Las distancias se miden en 3D, desde 0,13 m encima del centro de la granada hasta un punto a 1 m encima de la base del enemigo. Una pared que bloquee esa línea impide el efecto.

| Distancia al punto evaluado | Daño de fragmentación |
|---|---:|
| 0 m | 100 |
| 1 m | 85,3 |
| 2 m | 70,7 |
| 3 m | 56 |
| 4 m | 41,3 |
| 5 m | 26,7 |
| 5,99 m | 12,1 |
| 6 m o más | 0 |

Dentro del radio, el daño cae linealmente desde 100 hacia 12. En el borde salta a cero. Con una diferencia vertical de 0,75 m, como la de una granada en el piso directamente debajo del punto evaluado, la fragmentaria hizo 89 de daño. El valor de 100 se verificó con ambos puntos coincidentes. La aturdidora hace 0 de daño y aplica entre unos 0,7 y 2,5 s de aturdimiento dentro de 7,5 m. Las granadas solo están disponibles offline.

La prueba controlada en Godot verificó el daño, la cobertura, el efecto de la aturdidora y la ausencia de daño propio. En Zona rotatoria, la prueba verificó daño al rival y cero daño al aliado y al rival con protección de reaparición. El código del juego se conservó. Evidencia en `Documents/GameDev/Prueba-Arsenal-DoomOps-2026-11-28/granada.log`.

## Diámetro letal de la fragmentaria

La fragmentaria hace 100 de daño hasta 4 m del punto de explosión inclusive, lo que da 8 m de diámetro letal para enemigos con 100 de vida. La distancia se sigue midiendo en 3D al punto del torso. Entre 4 y 6 m el daño cae linealmente de 100 hacia 12, con 56 a 5 m y 0 a partir de 6 m. Se conserva el bloqueo por cobertura, el filtro de aliados y la protección de reaparición. La aturdidora conserva sus valores.

La prueba controlada en Godot registró 100 a 4 m, 99,56 a 4,01 m, 56 a 5 m y 0 a 6 m. El caso de la explosión a los pies pasó de 89 a 100. También se verificaron la cobertura, la ausencia de daño propio, la aturdidora y las reglas de Zona rotatoria. Cero fallos en `Documents/GameDev/Prueba-Arsenal-DoomOps-2026-11-28/granada-diametro-8m.log`.

## Cenzontle

Escopeta semiautomática para el juego local. Se equipa con guion (`-`) en el arsenal libre o como arma principal de una clase. El modelo original usa la referencia del usuario en arena y grafito, con silueta facetada y un atlas empaquetado en `art_source/cenzontle/cenzontle.blend`. Su ficha se edita en `assets/weapons/definitions/cenzontle.tres`.

La Cenzontle dispara una vez por pulsación, tiene seis cartuchos y se recarga uno a uno. La pieza móvil cicla con el disparo y el guardamanos queda fijo. Admite el choke y reutiliza las curvas de recarga por cartucho del juego. El rol inicial es permitir un segundo disparo más rápido a cambio de menor daño por perdigón frente a la escopeta de corredera.

Se probaron el acceso con guion, dos pulsaciones con una mantenida, la recarga incremental y el choke en el campo de tiro. La suite del arsenal pasó 150 comprobaciones con cero fallos. Capturas y registros en `Documents/GameDev/Prueba-Cenzontle-DoomOps`.

## Rework visual de la AK-47

La AK de DoomOps usa un modelo con referencia visual en la foto de Miguel. El acabado grafito sustituye la madera, con culata sintética, guardamanos con rieles, ventana lateral definida, empuñadura estriada y cargadores curvos nervados. El brocal, la empuñadura y las miras tienen uniones visibles al cuerpo. El atlas de 512 × 512 está empaquetado en `art_source/ak/ak47.blend`. Godot usa `assets/weapons/ak47.glb` con cuerpo, pieza móvil y los dos cargadores separados. La escena `art_source/ak/ak_recarga.blend` incluye las mallas nuevas y su exportación reproduce las curvas de recarga anteriores.

En el campo de tiro se comprobaron las miras centradas, el contacto de la mano con el cargador, el intercambio de cargador estándar y ampliado, y una recarga en vacío hasta 30 balas. Godot pasó 150 comprobaciones con cero fallos. Evidencia en `Documents/GameDev/Prueba-AK-Visual-DoomOps`.

## Modelos de Blender para la Sierra G3 y la Cóndor 50

Godot carga las mallas de primera persona desde `assets/weapons/sierra.glb` y `assets/weapons/condor50.glb`. Los originales editables están en `art_source/sierra/sierra.blend` y `art_source/condor50/condor50.blend`. Cada archivo incluye un atlas de 512 × 512 y cuatro objetos separados: cuerpo, pieza móvil, cargador estándar y cargador ampliado. La Sierra lleva acabados en acero y oliva, y la Cóndor en bronce oscuro y grafito.

La Cóndor conserva su recarga. La escena `art_source/sierra/sierra_recarga.blend` usa las mallas nuevas y vuelve a exportar las mismas curvas que usaba el juego. Se conservaron las estadísticas de ambas armas.

Godot pasó 150 comprobaciones del arsenal con cero fallos. En el campo de tiro se verificaron las miras centradas, el contacto de la mano con el cargador, el modelo del cargador ampliado y la recarga en vacío hasta 7 balas en la Cóndor y 20 en la Sierra. Capturas y registros en `Documents/GameDev/Prueba-Sierra-Condor-DoomOps`.

## Remodelado de la Sierra G3 a partir de referencias visuales

La Sierra G3 de primera persona toma como base la variante clásica de las imágenes de Miguel, con culata fija, empuñadura y guardamanos en verde oliva, carcasa gris grafito y miras de hierro. Se reconstruyeron los cuatro objetos con mallas facetadas. El guardamanos tiene dos filas de aberturas, el alza tiene una apertura central, el punto delantero queda protegido por un aro y ambos cargadores tienen nervaduras en relieve.

La fuente editable sigue en `art_source/sierra/sierra.blend` y su exportación en `assets/weapons/sierra.glb`. La escena `art_source/sierra/sierra_recarga.blend` se actualizó con las cuatro mallas y la exportación de sus curvas conserva la misma huella SHA-256. La ficha de balance conserva sus valores.

Verificado en el campo de tiro con capturas de perfil, desde la cadera, al apuntar y durante la recarga. Se comprobaron el encuadre de las miras, el contacto de la mano con el cargador, el intercambio por el ampliado y la recarga desde vacío hasta 20 balas. La suite completa del arsenal pasó 150 comprobaciones con cero fallos. Evidencia en `Documents/GameDev/Prueba-Sierra-Remodelada-DoomOps`.

## Remodelado de la Cóndor 50 a partir de referencias visuales

La Cóndor 50 de primera persona adopta el acabado de acero satinado con cachas de grafito de las referencias de Miguel. Se reconstruyó la silueta facetada con bloque delantero alargado, lomo acanalado, estrías en la corredera, miras oscuras y guardamonte abierto. La corredera y los dos cargadores siguen siendo objetos separados del cuerpo, con un atlas empaquetado de 512 × 512. La fuente editable está en `art_source/condor50/condor50.blend` y Godot importa `assets/weapons/condor50.glb`.

Conserva la recarga y el balance existentes. En el Campo de tiro se comprobaron la alineación de las miras, el contacto de la mano con el cargador, el cargador ampliado, la corredera abierta tras agotar la munición con un disparo y la recarga hasta 7 balas. La suite del arsenal pasó 150 comprobaciones con cero fallos. Capturas y registros en `Documents/GameDev/Prueba-Condor-Remodelada-DoomOps`.

### Montaje de accesorios de la Cóndor 50

El compensador se asienta sobre la boca del modelo, con el destello en la salida del accesorio. Al retirarlo, el destello vuelve a la boca de serie. El láser queda centrado debajo del bloque delantero. El punto rojo compacto sigue la corredera y el cargador ampliado monta su malla y aumenta la capacidad de 7 a 9. El editor de clases usa las mismas monturas que la primera persona.

[[Capturas/condor-compensador-editor.png|Compensador en la boca]] · [[Capturas/condor-laser-editor.png|Láser bajo el bloque delantero]]

## Balance de escopetas y SMG del 3 de diciembre de 2026

La prueba de Godot comparó 224 condiciones con 500 series por condición antes y después del ajuste. Usó la cápsula del enemigo estándar, 100 de vida, puntería fija al torso y dos puntos de mira (centrado y desviado 0,18 m), con la dispersión del juego. Las escopetas se probaron desde cadera y apuntando, con y sin choke. Las SMG se probaron con el cargador estándar y el ampliado. El tiempo para abatir parte del primer disparo y supone la cadencia nominal, puntería sostenida y ausencia de reacción del blanco. Los porcentajes corresponden a esta prueba controlada.

- A 5 m ambas escopetas abatían con un disparo el 100 % de las veces con mira centrada. En la Cenzontle se redujo el bono cercano por perdigón de 6,5 a 5,75. Su máximo cercano con los ocho perdigones pasó de 104 a 98. Conserva 180 disparos/minuto, seis cartuchos y el choke del 27 %. La escopeta de corredera conserva su configuración.
- A 5 m la Cenzontle abatió en dos disparos en el 100 % de las series centradas. A 9 m desde cadera sin choke pasó de 99,6 % a 88,6 % en hasta dos disparos y con choke conservó 100 %. A 12 m apuntando sin choke conservó 97,8 % en hasta dos disparos. Su segundo disparo está disponible a unos 333 ms, frente a 698 ms en la escopeta de corredera.
- La MP5 y la Arista 90 conservan su configuración. A 5 m apuntando, la MP5 obtuvo una mediana de 267 ms con cinco impactos al torso y la Arista una de 359 ms con seis. A 25 m fueron 467 y 431 ms, respectivamente. La Arista tiene 48 balas frente a 32 y recarga desde vacío en 2,31 s frente a 1,77 s. Los datos encajan con entrada rápida para la MP5 y fuego sostenido para la Arista en la prueba controlada.
- Las 150 comprobaciones de regresión pasaron. El disparo real en Campo de tiro reprodujo una baja al primer impacto a 5 m con corredera y dos con la Cenzontle a 5 y 9 m. Se comprobó la selección de las cuatro armas en Duelo y Zona rotatoria de Santa Jacinta, y en Instalación. Los CSV y scripts de diagnóstico están en `Documents/GameDev/Prueba-Balance-Arsenal-DoomOps`.

### Sesión con jugadores pendiente

Hacer una ronda de familiarización en Campo de tiro. Después, usar bloques iguales por arma con el mismo número de bots, dificultad y accesorios. En Santa Jacinta repetir en Duelo y Zona rotatoria, pasando por interiores y calles. En Instalación usar Supervivencia para comprobar pasillos y salas. Rotar el orden de las armas entre participantes. Probar primero el equipamiento estándar y reservar bloques separados para choke y cargador ampliado.

Por bloque anotar versión, jugador, mapa, modo, arma, accesorio, tiempo de uso y bajas. Por duelo anotar distancia aproximada, primer disparo, tiros hasta la baja, recarga bajo presión y quién ganó. Al acabar, registrar en qué situaciones cada arma fue la primera elección y cuándo se sintió poco fiable. El arsenal en red sigue limitado a las cuatro armas iniciales. La primera prueba humana se puede hacer offline contra bots; para PvP con las cuatro haría falta una build privada con su propia validación.

## Migración del cuchillo y las granadas a Blender

Godot carga el cuchillo desde `assets/weapons/cuchillo.glb` y la fragmentaria, la aturdidora y su pasador desde `assets/weapons/granadas.glb`. Las mallas editables están en `art_source/cuchillo/cuchillo.blend` y `art_source/granadas/granadas.blend`. Se conservaron la geometría facetada, los colores por vértice y el agarre del cuchillo. En Blender las granadas y el pasador se presentan separados para editarlos. Godot usa las mallas en sus coordenadas locales y les aplica las poses existentes. Al lanzar cada granada, el proyectil toma la misma malla y material que tenía en la mano.

En el Campo de tiro se comprobó el agarre del cuchillo en desenfundado, reposo, barrido y recuperación, además del cambio al rifle y el impacto real contra un blanco. Para ambas granadas se verificó la separación del pasador y el uso de la misma malla y material en vuelo. La suite del arsenal pasó 150 comprobaciones con cero fallos. También pasó la prueba de daño, cobertura, aturdimiento y protección de reaparición, incluido el diámetro letal de 8 m de la fragmentaria. Evidencia visual y registros en `Documents/GameDev/Prueba-Migracion-Equipo-DoomOps`.

Referencia técnica de fichas, modelos, animaciones e integración en Godot en [[Cómo se crean las armas en DoomOps]].

El menú de clases permite equipar una bonificación por categoría. Catálogo y pruebas en [[Bonificaciones de clase - Propuesta]].

Instrucciones para ajustar o ampliar el sistema en [[Manual de Bonificaciones]].
