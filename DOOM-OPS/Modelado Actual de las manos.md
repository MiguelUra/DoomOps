# Modelado Actual de las manos

Estado del sistema en el código local, revisado el 3 de diciembre de 2026. Véase [[Cómo se crean las armas en DoomOps]] para la integración de modelos y fichas.

## Diseño de guantes y mangas

`scripts/viewmodel_arms.gd` construye en Godot dos mallas rígidas de puños y dos instancias de una malla compartida de manga. Cada puño combina bloques biselados para el volumen del guante, el panel superior, el reborde de contacto y el puño de la manga. El reborde cambia de lado para distinguir izquierda y derecha. El sombreado de las caras se pinta con color de vértice y `shaders/viewmodel_cloth.gdshader` añade trama y pliegues sutiles. Los guantes son oliváceos y las mangas tienen el borde oscuro.

Cada puño se mueve como una pieza rígida. El rig usa transformaciones directas y marcadores, sin esqueleto ni articulación individual de dedos. La manga se coloca entre un punto de codo estimado y el puño. Godot la rota y ajusta su longitud cada vez que cambia la pose. El jugador local comparte un solo par de manos entre todas sus armas y granadas en la cámara de primera persona.

## Cómo se resuelve el agarre

Los modelos importados aportan mallas. `scripts/viewmodel.gd` crea los marcadores de agarre en Godot. Cada arma ajusta las posiciones y orientaciones según su geometría.

| Marcador | Dónde está | Qué controla |
| --- | --- | --- |
| `AgarreDominante` | Cuerpo del arma | Posición y rotación del puño derecho en la empuñadura. |
| `AgarreApoyo` | Cuerpo o corredera de la escopeta de bombeo | Pose de la izquierda en el guardamanos. En pistolas apoya a la dominante. |
| `AgarreRecarga` | Cargador o cartucho | Pose de la izquierda durante extracción, inserción o recarga por cartucho. |
| `ContactoGuante` | Pieza móvil, cartucho o cuerpo, según el gesto | Punto preciso donde debe tocar el reborde del guante. |
| `Contacto` | Cada guante | Compensa la distancia entre el origen del guante y la superficie que toca. |
| `Granada` | Guante derecho | Posición y rotación de la granada en la mano. |

Godot combina la transformación de la pieza con la del marcador. Así, un marcador montado en un cargador se mueve con él. Al ajustar un contacto, calcula la posición del guante restando al punto objetivo el desplazamiento del reborde, rotado con la orientación de la mano. Las transiciones usan interpolaciones de posición y rotación. El código también define arcos de aproximación y retirada para que la mano rodee piezas cuando el gesto lo requiere.

## Animación durante el juego

- **Reposo, movimiento y disparo.** `player.gd` pasa a la pose del arma el apuntado, el balanceo, el sprint, el desenfundado, el retroceso y la fase de disparo. Los guantes siguen esa pose. En la escopeta de bombeo, el marcador izquierdo está en la corredera móvil y la mano viaja con ella. En la Cenzontle el apoyo va en el cuerpo y queda fijo respecto al guardamanos mientras cicla la pieza móvil.
- **Recarga.** La izquierda pasa del apoyo al cargador o cartucho, sigue su recorrido y vuelve al apoyo. En armas con curvas exportadas de Blender, esas pistas mueven el arma, el cargador o cartucho y, cuando existe, la pieza móvil. Godot calcula las manos cada fotograma. En otras armas, como la 1911, la Cóndor y el SVD, la pose y el recorrido se resuelven por código. El mismo progreso se usa para sincronizar el gesto con la entrada de munición.
- **Gestos particulares.** En la recarga en vacío de la AK, la izquierda rodea el cargador por debajo antes de alcanzar la pieza móvil. En el Francotirador de cerrojo, la derecha deja temporalmente la empuñadura y alcanza la manija durante el ciclo del disparo y en el gesto de recarga en vacío.
- **Cuchillo.** Se calcula el origen de la muñeca derecha a partir del centro del mango, la orientación de agarre y el centro de la palma. La derecha sigue ese anclaje durante preparación, barrido y recuperación. La izquierda acompaña como contrapeso.
- **Granadas.** La derecha lleva el cuerpo en su marcador `Granada`. La izquierda se alinea con el aro del pasador y sigue su retirada. Al soltar, la granada desaparece de la mano y el proyectil usa la misma malla y material. Mientras dura ese gesto, la animación de granada controla el par de manos compartido.

## Qué se ajusta al incorporar un objeto

En un arma nueva se revisan primero la posición y la rotación de la mano dominante y del apoyo. Después se ajustan el agarre del cargador o cartucho y los contactos con las piezas móviles. Los cambios de geometría pueden exigir revisar esos puntos incluso al conservar las animaciones. Conviene comprobar contacto y separación desde la cadera, al apuntar, durante el movimiento, y en las fases de recarga parcial y en vacío cuando apliquen.

Los contactos se colocan mediante poses y marcadores. El código actual permite que el puño conserve su silueta y que el punto de contacto acompañe a una pieza, con ajustes específicos por arma cuando cambia la trayectoria. Las comprobaciones previas del cuchillo y las granadas tienen capturas en `Documents/GameDev/Prueba-Migracion-Equipo-DoomOps`. Este informe recoge una revisión del código y del historial de pruebas.

## Rework iniciado en la M4A1

Primera integración del 3 de diciembre de 2026. La M4A1 ya muestra el modelo de `art_source/first_person_arms/brazos_primera_persona.blend` importado como `assets/first_person/m4_arms.glb`. Tiene 34 huesos, muñecas y dedos articulados, 2096 triángulos, mangas de lona oliva y guantes de grafito.

Los seis clips de Blender cubren la transición de cadera a mira, esprint, desenfundado, disparo, recarga parcial y en vacío. Godot elige el clip y usa el progreso de la acción para sincronizarlo con el arma y su cargador. Al usar la M4A1 se ocultan las mallas antiguas. El resto del equipo sigue usando el sistema descrito en las secciones anteriores.

La auditoría de Blender pasó y la regresión del arsenal dio 162 comprobaciones sin fallos. El Campo de tiro tiene capturas de la M4A1 en las distintas fases en `Documents/GameDev/Prueba-Manos-M4A1-DoomOps`. Quedan pendientes el pulido visual de los agarres y la migración de las otras armas, el cuchillo y las granadas.

## Corrección de la silueta de los guantes

Estado vigente al 4 de diciembre de 2026. La referencia para el resto del rework es una mano cúbica de una sola pieza, sin dedos ni pulgar separados. En la M4A1, el modelo anterior con dedos se sustituyó en Blender por dos guantes cúbicos con aristas biseladas. El volumen principal de cada guante mide 78 mm por lado. El rig ahora tiene cuatro huesos, dos de antebrazo y dos de mano. El conjunto tiene 656 triángulos y conserva los seis clips exportados y la sincronización del cargador.

Blender aprobó la verificación de las mallas. Godot importó los cuatro huesos y los seis clips. La regresión del arsenal pasó sin fallos y se revisaron ocho poses en el Campo de tiro, incluidas extracción, inserción y recarga en vacío. Las capturas vigentes tienen el prefijo `pose-` en `Documents/GameDev/Prueba-Manos-M4A1-DoomOps`.

## Sistema vigente de brazos continuos en bloque

El 4 de diciembre de 2026 se sustituyó el guante independiente por un extremo de grafito en la misma malla que la manga. Cada brazo tiene una sección rectangular biselada y un solo hueso. La silueta es continua hasta la superficie de agarre. Los dos brazos se comparten entre las doce armas, incluido el cuchillo, y ambas granadas.

El archivo editable es `art_source/first_person_arms/brazos_primera_persona.blend`. Contiene 72 acciones. Para migrar el equipo se muestrearon sus trayectorias de contacto anteriores y se convirtieron en claves editables del nuevo rig en Blender. Godot importa el GLB, selecciona el clip y sincroniza su progreso con la acción del jugador.

En el Campo de tiro se comprobó el cambio de clip en las doce armas y la preparación y lanzamiento de los dos tipos de granada. La regresión del arsenal pasó sus 162 comprobaciones. La auditoría individual aprobó ambas mallas. La auditoría conjunta marca la separación intencional entre el brazo izquierdo y el derecho. Las capturas de la versión vigente están en `Documents/GameDev/Prueba-Manos-M4A1-DoomOps/bloque-*.png`.

Se corrigió el apoyo izquierdo de la M4A1 acercándolo 18 mm al eje del arma y subiéndolo 23 mm. En nueve muestras de los clips el guante pasó de estar separado a tocar el guardamanos, incluido el regreso tras ambas recargas. El Campo de tiro y la regresión del arsenal pasaron sin fallos.
