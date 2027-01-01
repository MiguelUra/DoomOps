# Pruebas y próximos pasos

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

## Estado revisado contra `4e10632`

- Godot 4.7.2, copia limpia en macOS. `--weapon-test` dio 174 comprobaciones correctas y 0 fallos. Pasaron los seis arranques offline de Duelo y Zona rotatoria en Santa Jacinta, Zona Colonial y Estación Espacial.
- La repetición de Zona rotatoria en Santa Jacinta ya se completó con dos semillas. Bravo disputó 13 de 14 activaciones y ganó una ronda.
- Hay pruebas previas del dedicado con dos clientes Windows y tres partidas automatizadas 6v6 locales. Queda pendiente una sesión humana desde dos redes y medir el VPS.
- El precalentamiento del disparo está implementado. Queda pendiente medir su efecto, la carga y tiempos de fotograma en la PC gamer.

[[Diagnóstico del proyecto y prioridades|Evidencia y siguiente prueba propuesta]]

## Trayectoria de granadas

Campo de tiro en Godot 4.7.2, macOS y Compatibility a 1152 × 648. Pasaron 15 comprobaciones visuales y funcionales con los controles G y H. La granada normal, apuntando recto, subió 1,10 m sobre la salida y recorrió 15,30 m hasta el primer contacto con el suelo. La diferencia entre la guía y el contacto fue inferior a 1 cm tanto en suelo como en muro. Se comprobó que la guía desaparece al soltar G, que el lanzamiento consume una granada y que H conserva su velocidad corta. La regresión del arsenal registró 174 aciertos y 0 fallos. [[Manual de Bonificaciones#Guía de lanzamiento y arco de la granada|Guía y captura]]

La ampliación de la Guía de lanzamiento pasó 19 comprobaciones en el Campo de tiro con Godot 4.7.2. Los puntos lilas coincidieron con el recorrido de la granada tras rebotar en el suelo y al impactar en ángulo contra una pared. La separación máxima medida fue inferior a 1 cm en ambas pruebas. Se verificaron el rombo de contacto, el lanzamiento corto y la desaparición de la guía al soltar G. La prueba del arsenal dio 174 aciertos y 0 fallos. [[Manual de Bonificaciones#Guía de lanzamiento y arco de la granada|Capturas y comportamiento vigente]]

## Disparo después de la recarga

El Campo de tiro reprodujo el disparo involuntario con un clic rápido antes de recargar la 1911, con clics durante la recarga del Vértice y con un clic antes de insertar el primer cartucho en una escopeta vacía. Se vació la cola de disparo al iniciar la recarga y se evitó guardar nuevos clics durante la animación.

Pasaron las 13 comprobaciones con entrada de disparo y recarga en Godot 4.7.2 a 1152 × 648. Se verificaron las tres reproducciones, el siguiente clic en la 1911, la ráfaga normal del Vértice, el disparo que interrumpe la recarga de una escopeta cargada, el disparo automático de la MP5 y el clic en cola entre tiros fuera de recarga. La regresión integrada del arsenal pasó 175 comprobaciones con cero fallos. [[Controles y combate#Recarga y disparo|Comportamiento de la recarga]]

## Monturas de la Cóndor 50

Godot 4.7.2 pasó 11 comprobaciones con renderizado en el editor y en el Campo de tiro. Se verificaron el asiento del compensador, la posición y la activación del destello, el retorno a la boca de serie, el montaje del láser, la alineación del punto rojo y la malla y capacidad del cargador ampliado. La regresión del arsenal pasó 177 comprobaciones con cero fallos. [[Arsenal y clases#Montaje de accesorios de la Cóndor 50|Monturas y capturas]]

Tras sustituir el modelo por la versión de FreeCAD, se repitieron las verificaciones de las monturas y las recargas en Godot 4.7.2 en macOS. Pasaron 34 comprobaciones con renderizado y 189 de regresión del arsenal. Se comprobó que la ficha de la Cóndor 50 seguía idéntica y que cada accesorio conservaba su efecto. [[Arsenal y clases#Rediseño de la Cóndor 50 en FreeCAD|Resultados y capturas del modelo vigente]]

La segunda revisión corrigió las proporciones según las fotos de Miguel. Se compararon los dos perfiles con la misma cámara. En Godot 4.7.2 pasaron 38 controles con renderizado y las 189 comprobaciones del arsenal en una copia recién importada. [[Arsenal y clases#Diseño vigente|Proporciones, capturas y pruebas vigentes de la Cóndor 50]]

## Clasificación de la Arista 90

La Arista 90 figura en **Clases → Principal → Subfusiles** junto a la MP5. La prueba de Godot comprobó que se puede seleccionar su tarjeta y que el visor actualiza la categoría y el modelo. Pasaron las 177 comprobaciones del arsenal.

## Resultados históricos

| Prueba | Resultado |
|---|---|
| `--weapon-test` | Cero fallos reportados en la última revisión de armas. Incluye ranuras, munición, recargas y centrado de miras. |
| Retroceso en Campo de tiro | Se probaron las nueve armas de fuego desde la cadera y apuntando. En una ráfaga de M4A1 a 10 m, el segundo impacto subió unos 42 cm sin compensación. Las seis marcas volvieron a la misma altura con compensación simulada. Se aisló el retroceso desactivando la dispersión aleatoria solo para la prueba. |
| Zona rotatoria y bots | Se comprobó puntuación, disputa, rotación, reinicio, navegación hasta la zona y detección de flanqueos y retirada a cobertura en duelo local. |
| Reapariciones | Se comprobó que un punto ocupado deja de elegirse y que se registra el primer daño. |
| Última baliza | Se completaron ambas rutas y el reintento desde el punto de control. También se verificó el arranque de Corte de señal. |
| Campo de tiro | Un disparo resuelto por el juego registró acierto y marca. También se verificaron el cambio temporal de accesorio y la limpieza. |
| Mac y 60 FPS | Dos muestras cortas anteriores al último conjunto de cambios, con 12 participantes a 1152 × 648 y escala 75 %, dieron 93 y 114 FPS de media. Ambas incluyeron un fotograma cercano a 330 ms. Se necesita un nuevo perfil de juego real para localizar los picos. |
| Online por internet | Pendiente de validación de extremo a extremo en el estado actual. |

## Hitos implementados

1. Instalación editable, supervivencia, sprites enemigos, HUD, audio y combate de primera persona.
2. Santa Jacinta, duelo local 6v6, menú, clases persistentes, granadas, stamina y regeneración.
3. Arsenal de diez armas, accesorios visibles, ópticas, puños cúbicos con anclajes y recargas por arma.
4. Mejoras de navegación de bots y reaparición, Zona rotatoria, Campo de tiro y Última baliza.
5. Ajuste de recoil con subida del cañón, acumulación durante ráfagas y medición de impactos.

## Diagnóstico completado el 27 de noviembre

El primer impacto en superficie reprodujo el tirón de 312–342 ms. La prueba a escala 50 % también lo reprodujo. Consulta el [[DOOM-OPS/Diagnóstico de rendimiento - Santa Jacinta|Diagnóstico de rendimiento en Santa Jacinta]] para las métricas y los datos originales. La comparación posterior reprodujo un tirón con partículas solas y con marca sola, y las partículas reprodujeron los picos más grandes de las variantes aisladas. El seguimiento de rendimiento queda en pausa hasta comprobar si el tirón se reproduce en la computadora gamer. Consulta el [[DOOM-OPS/Diagnóstico del primer impacto - partículas y marca|contraste de partículas y marca]].

## Partidas completas en Normal

Se completaron las rondas de Santa Jacinta en Normal. El recuento registró bots en los tres carriles y 103 reapariciones de bots sin línea de visión enemiga en el punto de aparición. En Zona rotatoria, Alfa ganó 90–0 con un piloto automatizado que aportó 35 bajas. La repetición con un piloto de apoyo y dos semillas se completó después. [[DOOM-OPS/Pruebas de partidas completas - Santa Jacinta|Informe de las dos rondas]].

## Próximas pruebas

La prioridad propuesta es una sala privada en el VPS con dos jugadores en redes distintas. A continuación se pueden contrastar el 6v6 externo, la cola pública y el equilibrio de mapas y armas en partidas humanas, según el resultado. [[DOOM-OPS/Plan de desarrollo|Plan vigente y aprobaciones]]

El [[DOOM-OPS/Referencias/Plan original del proyecto|plan original]] conserva el contexto y las decisiones iniciales.

## Actualización del 28 de noviembre

Se completó la repetición de Zona rotatoria, se retomó el diagnóstico del primer impacto en Windows y se implementó el primer paquete de armas. Consulta [[Paquete 1 del arsenal]] para los resultados de cadencia, Campo de tiro y Zona rotatoria.
