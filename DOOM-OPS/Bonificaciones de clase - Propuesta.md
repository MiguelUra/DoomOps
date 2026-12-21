# Bonificaciones de clase

Propuesta del 4 de diciembre de 2026. Referencias internas [[Arsenal y clases]], [[Controles y combate]] y [[Modos y mapas]].

## Regla

Cada clase tiene tres ranuras opcionales, una de Movilidad, una de Manejo y una de Equipo. Cada ranura admite una bonificación de su categoría. Todas están disponibles desde el principio. Son efectos de la clase, distintos de los accesorios del arma y del UAV que se gana por racha. El primer prototipo usa las clases offline existentes, aplica la selección al entrar con la clase y la vuelve a aplicar al reaparecer. El Campo de tiro puede probarla temporalmente. Los valores propuestos sirven como punto de partida.

## Catálogo de 21 bonificaciones

Siete opciones por categoría. Se conservan las seis del piloto inicial y se añaden quince candidatas. Los porcentajes son objetivos iniciales para medir en el juego.

| Categoría | Bonificación | Efecto inicial | Uso |
| --- | --- | --- | --- |
| Movilidad | Fondo | Aumenta el sprint continuo de 5 a 6 s. | Cruzar tramos largos. |
| Movilidad | Respiro | La estamina comienza a recuperarse a los 0,65 s en vez de 0,9 s. | Alternar carreras cortas y pausas. |
| Movilidad | Zancada corta | Aumenta un 6 % la velocidad de sprint y mantiene su duración base. | Ganar una rotación corta. |
| Movilidad | Paso lateral | Aumenta un 8 % la velocidad lateral al caminar desde cadera. | Asomarse entre coberturas. |
| Movilidad | Repliegue | Aumenta un 10 % la velocidad al retroceder desde cadera. | Recuperar distancia sin girar. |
| Movilidad | Segundo impulso | Tras agotar la estamina, permite volver a correr con 20 % recuperado en vez de 25 %. Sigue haciendo falta soltar sprint. | Retomar la carrera tras agotarla. |
| Movilidad | Control aéreo | Aumenta un 15 % el control direccional en el aire, con la misma altura de salto y velocidad máxima. | Corregir la trayectoria durante un salto. |
| Manejo | Cambio ágil | Reduce un 15 % el tiempo de desenfundado al cambiar de arma. | Pasar a la secundaria. |
| Manejo | Entrada lista | Reduce un 15 % el tiempo para poder disparar al salir del sprint. | Entrar desde carrera y reaccionar. |
| Manejo | Encare rápido | Reduce un 12 % el tiempo de transición de cadera a mira. | Apuntar antes al llegar a una esquina. |
| Manejo | Paso apuntado | Aumenta un 8 % la velocidad de movimiento mientras se apunta. | Moverse con el arma encarada. |
| Manejo | Recarga táctica | Reduce un 12 % el tiempo de recarga con munición restante en un arma de cargador. | Aprovechar pausas cortas. |
| Manejo | Vuelta al combate | Reduce un 30 % solo el tiempo adicional de una recarga en vacío con cargador. | Recuperarse tras agotar el cargador. |
| Manejo | Primer cartucho | Reduce un 15 % el tiempo hasta insertar el primer cartucho cuando una escopeta está vacía. | Volver a disponer de un disparo. |
| Equipo | Preparación rápida | Reduce la preparación de la granada de 0,40 a 0,34 s. | Usar el equipo con menos tiempo de exposición. |
| Equipo | Reserva táctica | Añade una aturdidora por vida si la clase lleva aturdidora. | Tener una segunda oportunidad de disputar un acceso. |
| Equipo | Guía de lanzamiento | Muestra la trayectoria inicial hasta el primer contacto visible con el escenario mientras se sostiene la granada. | Juzgar si el lanzamiento supera una cobertura. |
| Equipo | Lanzamiento corto | Habilita una acción secundaria para colocar la granada cerca. | Usar equipo en espacios reducidos. |
| Equipo | Retén | Permite cancelar la preparación antes de liberar la granada y conservar la carga. | Responder a un cambio de situación mientras se prepara el equipo. |
| Equipo | Radar atento | Los puntos rojos de disparos detectados duran 4 s en vez de 3 s. | Conservar un aviso durante una rotación. |
| Equipo | Marca de impacto | El primer impacto confirmado contra un enemigo marca su última posición durante 1,5 s en tu minimapa. Enfriamiento de 10 s. | Seguir la última posición de un rival sin seguimiento en vivo. |


Preparación rápida conserva el lanzamiento y la mecha. La opción de reserva aparece deshabilitada con fragmentación y el menú explica el requisito. Conviene probar la duración y frecuencia del aturdimiento antes de mantener dos cargas. Para la primera versión se dejan fuera cambios a daño, vida máxima, dispersión, cadencia e inmunidades, de modo que el balance medido del arsenal siga sirviendo de referencia.

Radar atento solo prolonga contactos que el minimapa ya detecta. Marca de impacto fija el punto en el momento del impacto. Vigilar la combinación de bonificaciones de movilidad, entrada y equipo en Zona rotatoria, sobre todo la velocidad de llegada y la frecuencia de aturdimiento.

## Integración y verificación

1. Guardar identificadores estables por categoría junto a la clase en `user://classes.cfg`. Una clase anterior empieza con las tres ranuras vacías. Una selección desconocida o incompatible se trata como vacía.
2. Añadir tres selectores en el menú existente con nombre y efecto visible. Aplicar los modificadores sobre los valores normales al cargar una clase. Al cambiar de clase o reaparecer, recalcularlos para evitar acumulación.
3. Medir tiempos de sprint y desenfundado y disponibilidad de granadas en Campo de tiro. Verificar clases antiguas, ranuras vacías, cambiar de clase, reaparecer y usar accesorios a la vez.
4. Probar Santa Jacinta contra bots en Duelo y Zona rotatoria. Comparar rotaciones, entradas a objetivo y frecuencia de aturdimiento con las ranuras vacías. Si una opción domina en ambos modos, revisar su efecto antes de ampliar el catálogo. Una fase posterior podría estudiar multijugador con clases validadas por el anfitrión.

Estado actual: las 21 bonificaciones están implementadas en las clases offline de DoomOps.



## Implementación y prueba en Zona rotatoria

El menú Personalizar clases guarda un conjunto propio por clase en `user://classes.cfg`. Las clases anteriores cargan con ranuras vacías. Las bonificaciones acompañan a la clase al reaparecer y se reaplican en el Campo de tiro. Con Lanzamiento corto, H permite preparar y soltar un tiro corto. Con Retén, V cancela antes de soltar. Reserva táctica solo se equipa con aturdidora. La Guía de lanzamiento muestra un arco de referencia hasta el primer contacto estimado con el escenario.

En Plaza, Santa Jacinta, se comparó la misma clase con M4A1 y aturdidora, una vez con ranuras vacías y otra con Zancada corta, Entrada lista y Reserva táctica. Se usó el mismo acceso, con posición inicial a 18,91 m del centro. El rival se colocó en una posición fija para repetir el efecto de cada carga durante la disputa.

| Indicador | Clase base | Set probado |
| --- | ---: | ---: |
| Tiempo hasta entrar al área | 1,467 s | 1,350 s |
| Tiempo hasta disparar al salir del sprint | 0,183 s | 0,167 s |
| Aturdidoras disponibles por vida | 1 | 2 |
| Aturdimientos provocados en el caso controlado | 1 | 2 |

La prueba del menú, guardado, reaparición y efectos registró 37 comprobaciones sin fallos. La regresión del arsenal registró 162 sin fallos. El caso controlado muestra la ventaja de la combinación, pero la preferencia y el equilibrio con jugadores humanos quedan pendientes. Registros y captura en `Documents/GameDev/Prueba-Bonificaciones-DoomOps`.
### Piloto con bots activos

Dos pares de tramos automatizados de 49 s, en dificultad Normal. En la primera comparación, Alfa pasó de 38 a 40 puntos y el jugador simulado de 13 a 18 bajas. En la segunda, Alfa pasó de 40 a 41 puntos con 18 bajas en ambos casos. El set permitió lanzar dos aturdidoras en lugar de una en las dos repeticiones y solo la segunda repetición con el set registró presencia de rivales aturdidos. Son dos comparaciones de un controlador automatizado, insuficientes para medir elecciones de los jugadores o para decidir por sí solas un nuevo ajuste de balance. El registro bruto es `bots-final.log`.

### Dónde se editan las bonificaciones

El catálogo y los valores de las 21 bonificaciones ahora están en `scripts/class_bonuses.gd`. Cada entrada reúne su ID, nombre, descripción y modificadores. El menú genera las cifras visibles a partir de esos valores. Para aumentar Zancada corta del 6 % al 8 %, cambia `sprint_speed` de `1.06` a `1.08` en su entrada. El juego y el menú leen el mismo dato.

Las clases guardan los mismos IDs y categorías. Al equipar una clase, se resuelve un perfil con los modificadores efectivos. Movimiento, armas, granadas y minimapa consumen ese perfil. La regresión pasó 37 comprobaciones de bonificaciones y 162 del arsenal.

Instrucciones para ajustar o ampliar el sistema en [[Manual de Bonificaciones]].
