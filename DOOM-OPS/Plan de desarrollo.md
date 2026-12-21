# Plan de desarrollo de DOOM//OPS

**Actualizado el 28 de noviembre de 2026. Estado: prototipo jugable.** Este documento reúne la situación actual y las propuestas que se discutirán antes de desarrollar la próxima versión. Las prioridades y los criterios de aceptación requieren el visto bueno del usuario.

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

## Estado actual

| Área | Implementado | Evidencia y pendientes |
|---|---|---|
| Mapas y modos | Instalación, Santa Jacinta y Campo de tiro. Duelo 6v6, Zona rotatoria, Supervivencia, exploración y las misiones Corte de señal y Última baliza. | Se verificaron las reglas de Zona rotatoria y el flujo completo de Última baliza por Mercado y Calle Alta, incluido el punto de control. Quedan por evaluar rondas completas por dificultad. |
| Bots y reapariciones | Tres dificultades, flanqueo y retirada a cobertura. Santa Jacinta tiene 12 posiciones base y 8 alternativas en los modos locales por equipos. | Las pruebas registraron bots llegando a la zona, flanqueando y retirándose. El resumen ya mide el tiempo hasta el primer daño por vida. Falta comparar carriles y reapariciones en partidas completas. |
| Combate y equipo | Diez armas offline, tres clases, accesorios, dos granadas, stamina, regeneración y puños cúbicos. | La prueba integrada de armas pasó sin fallos. En Campo de tiro se comprobó la subida y compensación del recoil de las nueve armas de fuego. Las cifras de esa prueba se tomaron con la dispersión aleatoria desactivada. |
| Renderizado en la Mac | Godot 4.7.2, Compatibility (OpenGL), escala 3D del 75 % por defecto, sombras precalculadas y sombras de contacto. | Dos muestras cortas anteriores a las últimas ampliaciones, a 1152 × 648 con 12 participantes, dieron 93 y 114 FPS de media. Ambas registraron un fotograma alrededor de 330 ms. El diagnóstico del 27 de noviembre reprodujo un pico de 312–342 ms junto al primer impacto en superficie. La comparación posterior reprodujo un tirón con partículas solas y con marca sola, y las partículas reprodujeron los picos más grandes de las variantes aisladas. Falta el control con impacto en la misma superficie y ambos efectos desactivados. |
| Multijugador | Todos contra todos por ENet. Anfitrión que también juega, replicación a 20 Hz, autoridad del anfitrión para vida y puntuación, interpolación y compensación de latencia. La conexión se inicia por argumentos. | Hay elección de anfitrión en lobby; migrar recarga la escena. El arsenal online se limita a las cuatro armas iniciales. La conexión por internet en la versión actual, las salas desde el menú, el juego por equipos y las clases online siguen pendientes. |

## Objetivo propuesto para la próxima versión

Conseguir que una partida completa en Santa Jacinta se pueda repetir con fluidez, con rutas de bots legibles y reapariciones justas. La experiencia offline dará la base para las primeras salas privadas por internet.

## Orden propuesto de decisiones

| Orden | Decisión por discutir | Alternativas que conviene contrastar | Criterio de aceptación propuesto |
|---|---|---|---|
| 1 | Afinar Santa Jacinta con partidas completas. | Ajustar primero decisiones de bots, pesos de reaparición o coberturas del mapa según el problema observado. | Revisar Duelo y Zona rotatoria en las tres dificultades. Comparar uso de carriles, bajas, disputas, reapariciones expuestas y tiempo hasta primer daño. Volver a probar con la misma configuración tras cada cambio aceptado. |
| 2 | Hacer accesible la conexión privada desde el menú. | Añadir Crear sala y Unirse por IP sobre el anfitrión actual. Evaluar un servidor dedicado en el VPS o un relay cuando las pruebas de conectividad permitan comparar esfuerzo y alcance. | Dos usuarios completan una partida en redes distintas, pueden identificar un error de conexión y pueden volver a unirse. Comparar latencia y estabilidad antes de extender el alcance. |
| 3 | Llevar Duelo y clases al online. | Introducir primero equipos, marcador y reapariciones, o probar primero un conjunto pequeño de equipamiento sincronizado. | Validar bajo el anfitrión equipos, bajas, fuego amigo, reaparición, cambio de clase y reinicio de ronda. Ampliar a Zona rotatoria solo si la base se comporta bien con varios participantes. |

El servidor en el VPS, nuevas armas o mapas y una campaña más larga quedan como decisiones posteriores. Cualquier propuesta de ampliar alcance se revisa por separado.

## Cómo se aprueba cada decisión

1. **Entendimiento.** El asistente explica qué problema va a resolver, qué resultado espera y qué parte del proyecto tocaría.
2. **Contraste.** Presenta la evidencia disponible, las alternativas razonables, el coste o riesgo de cada una y la opción que recomienda.
3. **Verificación.** Propone una prueba y una condición observable para aceptar el resultado. Indica qué queda incierto.
4. **Visto bueno.** El usuario aprueba, corrige o rechaza la propuesta. Hasta que apruebe, la decisión sigue pendiente. El silencio o una pregunta de seguimiento dejan la propuesta abierta.
5. **Ejecución.** Se implementa el alcance aprobado y se muestran los resultados de las pruebas. Si hace falta cambiar el alcance, se presenta el cambio y se espera una nueva aprobación.

Se completaron las rondas de Santa Jacinta en Normal. El recuento registró bots en los tres carriles y 103 reapariciones de bots sin línea de visión enemiga en el punto de aparición. En Zona rotatoria, Alfa ganó 90–0 con un piloto automatizado que aportó 35 bajas. A continuación se aprobó y completó la repetición con un piloto de apoyo y dos semillas. [[DOOM-OPS/Pruebas de partidas completas - Santa Jacinta|Informe de las dos rondas]].

El diagnóstico del primer impacto quedó en pausa el 27 de noviembre y se reanudó el 28 tras el aviso del usuario en Windows.

## Estado de las pruebas del 28 de noviembre

Zona se repitió en Normal con dos semillas y apoyo limitado. Bravo disputó 13 de 14 activaciones y ganó una ronda. Se reanudó el diagnóstico de rendimiento en Windows y se preparan los efectos del primer disparo en la carga. El primer paquete del arsenal está implementado y verificado en Godot. El próximo contraste de esas armas es una partida humana. [[Paquete 1 del arsenal|Detalles y evidencias]].

## Referencias del proyecto

- [[DOOM-OPS/Referencias/README del proyecto|README del proyecto]] para controles, mapas, modos, requisitos de Godot y comandos.
- La copia histórica se conserva en [[DOOM-OPS/Referencias/Plan original del proyecto|Plan original del proyecto]].
