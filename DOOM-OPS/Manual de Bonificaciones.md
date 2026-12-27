# Manual de Bonificaciones

Referencia técnica del sistema de clases de DoomOps. Revisado el 4 de diciembre de 2026. El catálogo en el repositorio refleja los valores que usa la partida. [[Bonificaciones de clase - Propuesta]] conserva el diseño inicial y el historial de pruebas.

## Cómo se equipan

En **Menú principal → Clases**, elige una clase guardada. Abre **Granada y bonificaciones** y selecciona hasta una bonificación de Movilidad, una de Manejo y una de Equipo. Pulsa **Guardar y equipar**. Cada una de las tres clases guarda su propio conjunto. Las ranuras se pueden dejar vacías. La selección se aplica al entrar con la clase y al reaparecer; en el Campo de tiro se puede aplicar temporalmente al cambiar de clase con C. El Arsenal original usa los valores base.

El sistema está integrado en las clases locales. Las bonificaciones son independientes de los accesorios de las armas y del UAV por racha. El equipamiento compatible se valida al leer el guardado y al aplicar la clase.

## Guía de lanzamiento y arco de la granada

Equipa **Guía de lanzamiento** en Equipo. Mantén **G** después de la preparación para ver los puntos turquesa con borde oscuro y el rombo ámbar del primer contacto. Después del rombo, los puntos lilas indican hacia dónde se desvía la granada. Ese tramo termina al tocar de nuevo el escenario o al agotarse la mecha. Al soltar **G**, la guía desaparece y la animación libera la granada.

El lanzamiento local normal sale a 15 m/s y añade hasta 20° de elevación respecto a la mira. El lanzamiento corto de **H** usa el mismo arco con 7,5 m/s. Las dos granadas usan gravedad de 12 m/s² y una mecha de 1,4 s. La guía usa el mismo paso físico, radio de 0,12 m y cálculo de rebote que la granada. El primer rebote conserva el 48 % de la velocidad reflejada. La dirección y la altura del terreno cambian el alcance.

[[Capturas/guia-rebote-suelo.png|Rebote en el suelo]] · [[Capturas/guia-rebote-pared.png|Rebote en la pared]] · [Consulta de movimiento en Godot](https://docs.godotengine.org/en/stable/classes/class_physicsbody3d.html#class-physicsbody3d-method-test-move)

## Dónde está cada parte

| Archivo | Responsabilidad |
| --- | --- |
| `scripts/class_bonuses.gd` | Catálogo, textos, valores de balance, disponibilidad y perfil de modificadores. Es el punto de edición para ajustar una bonificación existente. |
| `scripts/loadout_classes.gd` | Carga y guarda `user://classes.cfg`. Cada clase guarda bajo `bonuses` un diccionario de categoría a ID. |
| `scripts/class_menu.gd` | Genera los selectores desde el catálogo, muestra el efecto y deshabilita las opciones de Equipo incompatibles. |
| `scripts/player.gd` | Resuelve el perfil al aplicar la clase. Usa sus valores para moverse, apuntar, desenfundar y preparar o lanzar granadas. |
| `scripts/weapon.gd` | Usa los modificadores de recarga según el estado de la munición. Un impacto válido puede activar la marca. |
| `scripts/hud.gd` y `scripts/minimap.gd` | Muestran las indicaciones de equipo y los contactos temporales. |
| `scripts/shooting_range.gd` | Aplica una clase de forma temporal mediante el mismo flujo del jugador. |

## Cómo viaja una selección hasta la partida

1. El menú presenta los nombres del catálogo, pero guarda los IDs estables. Por ejemplo, una clase puede guardar `{"mobility": "zancada", "handling": "entrada", "equipment": "reserva"}`.
2. `valid_selection()` comprueba que cada ID pertenezca a su categoría y cumpla su requisito. Una clase antigua sin `bonuses` carga vacía. Un ID inválido o incompatible se omite al validar.
3. En `player.gd`, `_apply_class()` determina el tipo de granada y llama a `resolve()`. Esta función crea un perfil `Modifiers` nuevo con los valores base y aplica los ajustes de las opciones elegidas.
4. El jugador guarda ese perfil en `bonus_modifiers`. Cada sistema lee la propiedad que necesita. Cambiar de clase o reaparecer reconstruye el perfil y el equipo por vida, de modo que los multiplicadores y las cargas se aplican una sola vez.

Los multiplicadores usan `1.0` como valor normal. Las duraciones absolutas del perfil se expresan en segundos y los valores booleanos activan funciones concretas. Al añadir varias propiedades a una bonificación, evita usar la misma propiedad en categorías distintas si esperas que se acumulen. En el resolutor actual, la última asignación prevalece.

## Cómo ajustar una bonificación existente

Cada entrada contiene, en este orden, el **nombre visible**, la **plantilla de descripción**, el **diccionario de propiedades y valores** y, cuando hay cifras visibles, el **formato**. Para cambiar **Zancada corta** de +6 % a +8 %, edita únicamente `"sprint_speed": 1.06` y conviértelo en `"sprint_speed": 1.08`. El jugador multiplica la velocidad base por ese dato y el menú genera el texto «+8 %».

| Formato | Ejemplo |
| --- | --- |
| `Display.PERCENT_CHANGE` | `1.08` se muestra como +8 % y `0.78` como −22 %. |
| `Display.PERCENT_OF_TOTAL` | `0.20` se muestra como 20 %, por ejemplo en el umbral de estamina de Segundo impulso. |
| `Display.NUMBER` | `0.34` se muestra como 0,34. La plantilla aporta la unidad, por ejemplo segundos. |
| Sin formato | Se muestra el texto tal cual. Sirve para una acción como Retén. |

Si la plantilla tiene varios `%s`, los valores se colocan en el orden del diccionario. **Marca de impacto** muestra primero `impact_duration` y luego `impact_cooldown`. Como referencia vigente, **Recarga táctica** usa `partial_reload: 0.78`, es decir, reduce un 22 % la recarga parcial del cargador. El valor anterior de la propuesta queda como registro de diseño.

## Cómo agregar una bonificación

### Si reutiliza un efecto existente

Añade una entrada con ID nuevo en `CATALOG` dentro de `mobility`, `handling` o `equipment`. Reutiliza una propiedad que ya exista en `Modifiers`. El menú encontrará la entrada automáticamente y la partida ya sabrá aplicar esa propiedad. Este ejemplo de formato es ilustrativo y no está incorporado al juego:

```gdscript
# Dentro de CATALOG["mobility"]
"sprint_extendido": [
    "Sprint extendido",
    "Sprint continuo de %s s",
    {"sprint_seconds": 5.5},
    Display.NUMBER,
],
```

Conserva el ID una vez que una bonificación se guarda en clases. Puedes cambiar el nombre visible sin afectar esos guardados. Si renombrar un ID publicado es necesario, añade una migración que traduzca el antiguo. Considera también qué decisión distinta ofrece la opción. Una variante inferior de Fondo en la misma ranura tendría poco uso sin una ventaja propia.

### Si introduce un efecto nuevo

1. Define cuándo actúa y con qué se combina. Elige una propiedad con un nombre que describa el efecto y añade un valor base a `Modifiers`, como `1.0` para un multiplicador o `false` para una función opcional.
2. Añade al catálogo el ID, el texto y el valor activo. Escribe el nombre de la propiedad exactamente como figura en `Modifiers`. El resolutor copia ese valor al perfil.
3. Aplica la propiedad en el sistema responsable. Un tiempo de arma pertenece a `weapon.gd`, una regla de movimiento a `player.gd` y una señal visual al HUD o al minimapa. Mantén el valor de balance en el catálogo para que la interfaz se genere desde la misma fuente.
4. Si requiere cierto equipo, valida el requisito al guardar y al aplicar la clase. `REQUIRED_GRENADE` resuelve el caso actual de Reserva táctica. El selector de Equipo ya consulta esa disponibilidad. Para otro tipo de requisito, actualiza tanto la validación como el selector de la categoría afectada.
5. Si tiene cargas, enfriamiento o estado temporal, define qué pasa al cambiar de clase, reaparecer o reiniciar el modo. Marca de impacto restablece su enfriamiento y elimina el aviso anterior al aplicar la clase.

## Qué conviene comprobar

- La opción se muestra en la categoría correcta, su texto coincide con la medida real y solo se puede elegir una opción de esa categoría.
- Guardar, cerrar y volver a abrir recupera el mismo ID. Una clase antigua, una ranura vacía y un ID desconocido conservan los valores base.
- Cambiar de clase y reaparecer restauran los modificadores esperados. Verifica también accesorios, recarga parcial o en vacío y tipos de granada cuando correspondan.
- Compara el efecto en el Campo de tiro con la misma clase y ranura vacía. Para movilidad, manejo y equipo, usa la misma ruta, arma y situación si repites la comparación en Zona rotatoria.
- Desde la raíz de DoomOps, ejecuta la regresión con `godot --headless --path . --quit-after 800 -- --weapon-test`. Los registros de las 37 comprobaciones del sistema, las 162 del arsenal y el recorrido de Plaza están en `Documents/GameDev/Prueba-Refactor-Bonificaciones-DoomOps`.

Véase también [[Arsenal y clases]] y [[Controles y combate]].
