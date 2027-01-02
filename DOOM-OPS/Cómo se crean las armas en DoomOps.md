# Cómo se crean las armas en DoomOps

**Guía vigente para crear armas nuevas en DoomOps.**

Revisión del proyecto local con el Quiebre y el protocolo de armero 6. Véase [[Arsenal y clases]] para balance y pruebas.

Las 15 armas equipables del modo local, incluidas las 14 armas de fuego y el cuchillo, se construyen con el mismo script de combate y una ficha independiente para cada arma. Sus mallas de primera persona se importan mediante GLB. Fragmentaria y aturdidora usan el sistema independiente de granadas.

## Fichas y perfiles compartidos

`scripts/weapon_data.gd` define un Resource con campos editables. Cada `.tres` de `assets/weapons/definitions` fija identidad, daño y caída por distancia, alcance, perdigones, cadencia, capacidad, recarga, dispersión, velocidad de encare, retroceso y sonido. Los valores omitidos usan los defaults del Resource. Las armas comparten el esquema y el código de `scripts/weapon.gd`. La M4A1 y la AK-47 son fichas hermanas. Los defaults del esquema incluyen valores de la M4A1, y la M4A1 jugable tiene su propia ficha.

La MP5 y la Arista 90 componen sus fichas con `smg_handling.tres`, que aporta dispersión al apuntar, recuperación del retroceso y multiplicador de retroceso desde cadera. `create_runtime_data()` duplica la ficha y aplica esos tres campos en la copia. Daño, cadencia, cargador y el patrón de retroceso siguen definidos por arma.

## Registro actual

Las fichas están en `assets/weapons/definitions` y los GLB en `assets/weapons`. El índice es el slot interno utilizado por el juego.

| Slot | Arma e ID | Ficha | GLB | Recarga |
| ---: | --- | --- | --- | --- |
| 0 | M4A1 · `rifle` | `m4a1.tres` | `m4a1.glb` | Curvas propias de Blender |
| 1 | MP5 · `smg` | `mp5.tres` | `mp5.glb` | Curvas propias de Blender |
| 2 | 1911 · `pistol` | `1911.tres` | `1911.glb` | Pose por código |
| 3 | Escopeta de corredera · `shotgun` | `escopeta.tres` | `escopeta.glb` | Curvas de Blender, cartucho a cartucho |
| 4 | AK-47 · `ak` | `ak47.tres` | `ak47.glb` | Curvas propias de Blender |
| 5 | Francotirador · `sniper` | `francotirador.tres` | `francotirador.glb` | Curvas propias de Blender |
| 6 | Cuchillo · `knife` | `cuchillo.tres` | `cuchillo.glb` | Ataque animado por código |
| 7 | Arista 90 · `arista` | `arista90.tres` | `arista90.glb` | Curvas propias de Blender |
| 8 | Cóndor 50 · `condor` | `condor50.tres` | `condor50.glb` | Pose por código y clips de manos |
| 9 | Sierra G3 · `sierra` | `sierra_g3.tres` | `sierra.glb` | Curvas propias de Blender |
| 10 | Cenzontle · `cenzontle` | `cenzontle.tres` | `cenzontle.glb` | Curvas compartidas con la escopeta, cartucho a cartucho |
| 11 | SVD · `svd` | `svd.tres` | `svd.glb` | Pose por código |
| 12 | Vértice · `vertice` | `vertice.tres` | `vertice.glb` | Pose por código y contactos de brazos horneados en Blender |
| 13 | Relámpago · `relampago` | `relampago.tres` | `relampago.glb` | Trayectoria propia y manos ligadas a los contactos en Godot |
| 14 | Quiebre · `quiebre` | `quiebre.tres` | `quiebre.glb` | Trayectoria propia de cargador inclinado y contactos en el rig compartido |

## Arte y animación

1. La mayoría de las armas conserva un `.blend` como fuente editable en `art_source`. Algunas mallas se reconstruyeron en Blender y otras partieron de una exportación de las mallas anteriores. Blender exporta un `.glb` que Godot importa. La configuración de importación se guarda junto al recurso. Para el Relámpago, la Cóndor 50 y el Quiebre, el `.FCStd` es la fuente editable. Los scripts `modelar.py` de cada arma comparten `art_source/freecad_asset.py`, que tesela las caras de FreeCAD, guarda el GLB con el color lineal en `COLOR_0` y admite un pivote común para ambos cargadores. Los `.blend` son copias editables importadas de sus GLB.
2. `viewmodel.gd` busca `Cuerpo`, `PiezaMovil` y `Cargador` o `Cartucho`. Las armas de fuego con cargador también aportan `CargadorAmpliado`. El armero importa las miras del piloto desde `assets/weapons/optic_library.glb` y la holográfica, los cargadores ligeros y la empuñadura desde `assets/weapons/attachment_library.glb`. Los cargadores conservan el pivote del modelo de serie para usar la misma animación de recarga. El visor compacto y el silenciador se importan de `assets/weapons/svd_accessories.glb`. El SVD, el Vértice, el Relámpago, el Quiebre y la Cóndor 50 tienen una malla desmontable `MiraSerie` en sus GLB. En la Cóndor es el alza, que acompaña a la corredera y se oculta al colocar el punto rojo compacto. El punto delantero forma parte del cuerpo. La 1911 tiene un martillo propio. La 1911 y la Cóndor 50 admiten el punto rojo compacto sobre la corredera. El cuchillo aporta solo `Cuerpo`. La posición de las piezas se anima desde el rig de Godot.
3. La mayoría de los modelos usa un atlas de acabados. La M4A1, la MP5, el SVD y el cuchillo usan color por vértice y el acabado del shader. Las granadas usan color por vértice. Fogonazo, trazas, partículas y algunos accesorios se construyen en el motor.
4. `viewmodel.gd` configura por arma las anclas de manos, miras, cargador y fogonazo. El jugador usa un SubViewport con cámara propia y un rig compartido de brazos. Al apuntar, los puntos de mira del modelo se alinean con el centro de esa cámara.
5. Las escenas `*_recarga.blend` se exportan mediante scripts de Python de Blender. Los archivos `*_reload_motion.gd` guardan pistas muestreadas de posición y rotación del arma y de las piezas. Godot interpola las pistas con el progreso de la recarga. El script de combate controla cuándo entra la munición y el modelo sigue ese progreso. En el Relámpago y el Quiebre, la muñeca de apoyo sigue el agarre delantero, el cargador y el punto de contacto en la recarga vacía usando los huesos del rig compartido. Desenfundado, retroceso y la mayor parte de la animación de disparo se resuelven en Godot.

## Instanciación, disparo y accesorios

`Weapon.loadout()` devuelve las fichas en orden. `player.gd` crea un nodo de combate y un modelo de primera persona por slot al inicializar al jugador. Equipar cambia las referencias activas, actualiza el HUD y aplica el tiempo de desenfundado. La munición del arma anterior se conserva mientras sigue en el inventario.

Las armas de fuego calculan los impactos mediante rayos desde el centro de la cámara del mundo. La boca del modelo se usa para fogonazos y efectos. La ficha, el encare y el movimiento influyen en la dispersión. Las escopetas lanzan ocho rayos en un grupo centrado y suman los perdigones por objetivo. La recarga de cargador rellena la capacidad en una operación y puede tardar más desde vacío. La recarga de escopeta añade un cartucho por ciclo. El cuchillo resuelve un impacto de corto alcance en el momento de contacto del ataque.

Las clases locales aplican los accesorios sobre copias de las fichas. El choke reduce la dispersión un 27 % en la escopeta de corredera y un 16 % en la Cenzontle, desde la cadera y al apuntar. El cargador ampliado cambia la capacidad, la duración de recarga y la malla visible en las armas que lo admiten. Las restricciones de clase están en `loadout_classes.gd`. El catálogo de `armory.gd` define monturas por arma, compatibilidad, efectos y cupos. Para cada óptica intercambiable, alinea el centro y el punto trasero del perfil con la cámara del modelo de primera persona.

## Granadas y representación remota

`art_source/granadas/granadas.blend` contiene las mallas `Fragmentaria`, `Aturdidora` y `Pasador`. Godot importa las tres desde `assets/weapons/granadas.glb`. La animación de preparación separa el pasador. El objeto lanzado reutiliza la malla y el material de la granada en la mano. `grenade.gd` se ocupa de física, rebote, mecha y efecto.

En conexión directa están disponibles la M4A1, la MP5, la 1911 y la escopeta de corredera. Las salas dedicadas también admiten las armas de fuego de clase, incluidos el Vértice, el Relámpago y el Quiebre. La escopeta usa una variante de su ficha que desactiva el bono de perdigón cercano. El anfitrión valida los impactos y el jugador remoto se ve como un sprite.

## Qué se toca para crear otra arma

1. Darle un ID propio y una ficha `.tres`. Si comparte un perfil existente, enlazarlo y ajustar las propiedades específicas.
2. Preparar una fuente editable y un GLB con las piezas que su tipo utiliza. Si el modelado se hace en FreeCAD, conservar el `.FCStd` y una copia editable en Blender. Ajustar el punto de agarre, las miras y las piezas móviles con el rig del juego.
3. Registrar la ficha en `Weapon.loadout()` y asociar el GLB a su ID en `viewmodel.gd`. Si corresponde, añadirla a las listas de clase y revisar el acceso desde la interfaz. Las fichas y modelos se registran explícitamente.
4. Reutilizar el comportamiento común y preparar la recarga y el sonido cuando el arma lo requiera. Verificar en el Campo de tiro el cambio de arma, cadera, mira, disparo, recarga parcial y en vacío, y accesorios compatibles. La regresión del arsenal se ejecuta con `godot --headless --path . --quit-after 800 -- --weapon-test`.

## Iluminación de las armas

Exporta el RGB de `COLOR_0` en espacio lineal para modelos nuevos y conserva el alfa para el acabado. Revisa el resultado al sol, en sombra y bajo una luminaria del Campo de tiro. Consulta [[Iluminación del arsenal y los mapas]] para comprobar cómo se manejan los atlas y los colores de los modelos anteriores.
