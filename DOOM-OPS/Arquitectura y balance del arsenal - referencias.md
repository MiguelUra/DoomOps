# Arquitectura y balance del arsenal

29 de noviembre de 2026 · [[Arsenal y clases]] · [[Plan de desarrollo]]

## Qué documentan los estudios

Las fuentes incluyen sistemas visibles, decisiones de balance y una API pública. Las relaciones entre familias, armas y accesorios se pueden contrastar con DoomOps. La estructura de clases y los archivos internos de cada estudio siguen siendo desconocidos.

| Juego | Qué documenta | Aplicación en DoomOps |
|---|---|---|
| Call of Duty | Modern Warfare II agrupó armas y accesorios compatibles en plataformas. Black Ops 6 ofrece un desglose de estadísticas de accesorios y un campo de tiro con blancos móviles y una placa para ver la dispersión. [Plataformas de MWII](https://www.callofduty.com/blog/2022/09/call-of-duty-modern-warfare-II-fjx-cinder-weapon-vault-guide) · [Armas y campo de tiro de BO6](https://www.callofduty.com/blog/2024/10/call-of-duty-black-ops-6-launch-comms-weapons-attachments-intel) | Mostrar qué cambia al equipar un accesorio y dejar probar el cambio en el campo actual. |
| Battlefield 2042 | DICE reajustó la dispersión después de que rediseñar mapas cambiara las distancias de combate. También usa beneficios por combinar arquetipos de arma con roles de clase. [Ajuste de dispersión](https://www.ea.com/en-gb/games/battlefield/battlefield-2042/news/battlefield-2042-update-notes-5-0) · [Roles y arquetipos](https://careers.ea.com/en-gb/games/battlefield/news/dev-notes-classes-in-battlefield-2042) | Medir en qué distancias se disputan Mercado, Calle Alta y la zona rotatoria antes de retocar dispersión o caída de daño. |
| Destiny 2 | Bungie documenta arquetipos, rasgos y un esquema público con estadísticas, ranuras y ventajas intrínsecas. Separó el ajuste de daño base de PvP para afinar subfamilias con mayor precisión. [API de Bungie](https://bungie-net.github.io/multi/schema_Destiny-Definitions-DestinyInventoryItemDefinition.html) · [Ajuste de PvP](https://www.bungie.net/7/en/News/Article/twid_10_03_2024) | Declarar ajustes por contexto y dar visibilidad a los valores finales de cada arma. |
| The Division 2 | Project Resolve documenta que cambios de armas estándar pueden propagarse a las variantes Nombradas y Exóticas, con excepciones de balance. [Project Resolve](https://www.ubisoft.com/es-mx/game/the-division/the-division-2/news-updates/4nCvudIbhKyqzMT1PTfup9/project-resolve) | Hacer explícitos los valores compartidos y probar que un ajuste base afecta solamente a las armas previstas. |

## Estado de DoomOps antes del piloto

`scripts/weapon.gd` contiene la lógica común y las funciones que crean las fichas. La Arista parte de la ficha de la MP5, la Sierra de la M4A1 y la Cóndor de la 1911. La Arista, por ejemplo, recibe la dispersión al apuntar de la MP5. La instancia de cada arma mantiene su munición y tiempos. `scripts/viewmodel.gd` decide la presentación y `scripts/loadout_classes.gd` modifica las fichas al equipar accesorios. `loadout(include_offline)` usa el mismo indicador para el catálogo offline y el ajuste de daño cercano de la escopeta. El campo de tiro ya registra tiros, aciertos y daño acumulado.

Con los datos actuales y un blanco de 100 PV a corta distancia, los impactos al torso dan 5 para la MP5 y 6 para la Arista. El tiempo ideal desde el primer impacto es de unos 267 y 359 ms, respectivamente. La Arista tiene 48 balas frente a las 32 de la MP5. Son cálculos con los valores base, pendientes de contrastar con precisión y resultados reales de partida.

## Prioridad propuesta

1. Medir primero. El campo de tiro puede comparar distancia, impactos para abatir, tiempo desde el primer impacto y dispersión en reposo y movimiento. Para la escopeta, medir frecuencia de bajas de un disparo con y sin choke a 9, 12 y 16 m. Validar los roles en Duelo y Zona rotatoria con el historial de distancias de los enfrentamientos de Santa Jacinta.
2. Probar con MP5 y Arista un recurso de Godot por arma, editable en el Inspector, con valores compartidos explícitos donde hagan falta. Mantener el comportamiento común en `Weapon`, y aplicar accesorios sobre los valores efectivos de cada instancia. Los recursos base pueden compartirse entre cargas y se deben tratar como datos de solo lectura. La primera migración debería reproducir los valores actuales y probar que editar una MP5 o equiparle un accesorio afecta a las configuraciones previstas. [Recursos de Godot](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html) · [Caché de recursos](https://docs.godotengine.org/en/stable/classes/class_resource.html)
3. Dar reglas explícitas a cada modo. Separar las armas disponibles de los ajustes de combate. Cubrir con pruebas tanto la escopeta local como la de LAN antes de ampliar el catálogo de red.
4. Mostrar los efectos de accesorios usando la ficha efectiva. Ejemplos actuales para esa vista son capacidad y duración con cargador ampliado, y dispersión de cadera y al apuntar con choke. El campo de tiro es el lugar para compararlos.

Las recomendaciones son propuestas de trabajo para el arsenal.

## Piloto de migración de las SMG

La MP5 y la Arista 90 tienen fichas editables en `assets/weapons/definitions/mp5.tres` y `assets/weapons/definitions/arista90.tres`. Cada una define su identidad, daño, cadencia, alcance, recarga y patrón de retroceso. Ambas referencian `smg_handling.tres` para compartir explícitamente tres campos ya iguales: dispersión ADS de 0,0045, recuperación del retroceso de 12,5 y multiplicador de retroceso desde cadera de 1,31. Para que una sola SMG tenga un valor distinto en esos campos, duplicar el perfil desde el Inspector y asignarlo a esa ficha.

`scripts/weapon_data.gd` contiene el tipo común. `Weapon.smg_data()` y `Weapon.arista_data()` instancian copias mutables y resuelven en ellas el manejo compartido. Después los accesorios operan en la copia. Las demás armas siguen construyendo sus fichas en código. La disponibilidad local y online y el balance se conservaron durante el piloto.

Las capturas antes y después resultaron idénticas para las 10 fichas locales, las 4 online, el daño a seis distancias por ficha y las ocho configuraciones de accesorios de las SMG. La suite pasó 146 comprobaciones, cuatro nuevas para verificar el aislamiento de la ficha y el perfil común. En el campo de tiro se aplicó y retiró el cargador ampliado mediante clases y el menú de práctica. La MP5 hizo 20 y 12 de daño, y la Arista 90 hizo 18 y 13, a 3,76 y 35,14 m con dispersión temporalmente desactivada. Evidencia en `Documents/GameDev/Prueba-Migracion-SMG-DoomOps-2026-11-29`.

## Migración de la M4A1 y la AK-47

2 de diciembre de 2026. Las dos fichas se editan en el Inspector en `assets/weapons/definitions/m4a1.tres` y `assets/weapons/definitions/ak47.tres`. Cada rifle tiene sus propios valores de dispersión al apuntar, recuperación y multiplicador de retroceso de cadera. Esos tres campos ahora se muestran en el Inspector. Las SMG siguen usando los valores del perfil de manejo que tienen asignado. Las funciones de los rifles entregan copias independientes a los accesorios. La ficha procedural de la Sierra G3 fija sus valores anteriores para que los futuros cambios en el recurso de la M4A1 sean independientes.

Las capturas antes y después dieron el mismo resultado para 10 fichas locales, 4 online, diez distancias y ocho configuraciones de accesorios de los rifles. En el campo de tiro ambos pasaron de 30 a 41 balas con cargador ampliado y regresaron a 30 al retirarlo. Los impactos cercanos y a 35,14 m coincidieron con sus respectivas curvas con dispersión desactivada.

La suite registró 145 comprobaciones correctas y un fallo previo de la validación online de la MP5. La instantánea anterior a la migración ya registra `pellets = 2` en la MP5 y confirma los mismos valores después. Evidencia en `Documents/GameDev/Prueba-Migracion-Rifles-DoomOps-2026-12-02`.

La configuración de dos perdigones era una prueba del Inspector. Se restauró un perdigón por disparo en la ficha de la MP5 y se repitió la suite del arsenal. La validación online de la MP5 pasó y el resultado fue de 146 comprobaciones correctas y cero fallos.

## Migración de la 1911 y la Cóndor 50

2 de diciembre de 2026. La 1911 y la Cóndor 50 tienen fichas independientes en `assets/weapons/definitions/1911.tres` y `assets/weapons/definitions/condor50.tres`. Se editan en el Inspector. Los valores que coinciden, como la capacidad, la dispersión y la familia de sonido, están declarados en cada ficha. Cada arma usa una copia propia al aplicar accesorios.

Las capturas antes y después coincidieron en las 10 fichas locales, las 4 online, el daño a diez distancias y las ocho configuraciones de accesorios de las pistolas. En el campo de tiro ambas pasaron de 7 a 9 balas con cargador ampliado y volvieron a 7 al retirarlo. Los impactos controlados a 3,76 y 35,14 m dieron 34 y 19 para la 1911 y 51 y 29 para la Cóndor. La suite pasó 146 comprobaciones con cero fallos. Evidencia en `Documents/GameDev/Prueba-Migracion-Pistolas-DoomOps-2026-12-02`.

## Migración de la escopeta, el Francotirador, la Sierra G3 y el cuchillo

2 de diciembre de 2026. Las últimas cuatro fichas se editarán en el Inspector desde `assets/weapons/definitions/escopeta.tres`, `francotirador.tres`, `sierra_g3.tres` y `cuchillo.tres`. Las diez armas del arsenal ya cargan su ficha desde un recurso de Godot. Cada arma recibe una copia para partida. La escopeta guarda el bono cercano en su recurso. El código sigue aplicándolo solamente en el contexto local y mantiene el perfil online previo.

Las capturas antes y después fueron idénticas para las diez fichas locales, las cuatro online, el daño a once distancias y trece configuraciones de accesorios, incluido el choke. Pasaron 146 comprobaciones de la suite. El campo de tiro también confirmó los impactos cercanos y lejanos de las tres armas de fuego, el daño de torso alto del Francotirador y los 100 puntos al contacto del cuchillo. Evidencia en `Documents/GameDev/Prueba-Migracion-Arsenal-DoomOps-2026-12-02`.
