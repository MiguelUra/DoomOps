# Plan de desarrollo de DOOM//OPS

**Estado revisado contra `4e10632`.** El proyecto está en fase de validación de partidas humanas y del servicio online. Las prioridades propuestas se aprueban antes de iniciar cada fase.

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]] · [[Diagnóstico del proyecto y prioridades|Diagnóstico y evidencias]]

## Estado actual

| Área | Disponible | Pendiente de validar |
|---|---|---|
| Mapas y modos | Santa Jacinta, Zona Colonial, Estación Espacial, Instalación y Campo de tiro. Santa Jacinta, Zona Colonial y Estación Espacial admiten Duelo, Zona Rotatoria y [[Todos contra todos]] con bots. | Partidas humanas de prueba, con foco en coberturas, rutas y reapariciones. |
| Combate | 15 armas locales, armero, accesorios, bonificaciones locales y cambio de clase. El Quiebre se verificó en el Campo de tiro y con dos clientes dedicados en local. | Balance humano y comprobaciones de equipo en una partida dedicada real. |
| Renderizado | Iluminación de armas por mapa y precalentamiento de efectos del primer disparo en Compatibility. | Comparar primer impacto, carga y estabilidad general en la PC gamer con la versión actual. |
| Multijugador | Salas privadas por código, búsqueda pública por modo con voto y servidor dedicado para Duelo, Zona Rotatoria y Todos contra todos en Santa Jacinta, Zona Colonial y Estación Espacial. | Confirmar despliegue, dos redes externas y consumo real del VPS. |

## Orden propuesto de decisiones

1. **Validar una sala privada desde dos redes.** Preparar cliente y servidor de la misma revisión. Comprobar admisión por código, cierre, marcador y desconexión. Registrar RTT, pérdida y uso del VPS.
2. **Ampliar la validación online.** Probar 6v6 externo y cola pública. Revisar votación, equilibrio, tiempos de espera y uso simultáneo antes de ajustar umbrales.
3. **Probar con jugadores el flujo de mapas y el balance del arsenal.** Usar un mapa y modo fijados para observar reapariciones, coberturas y elección de equipo. La alternativa es empezar por este paso si el VPS aún no está disponible.
4. **Medir rendimiento en la PC gamer.** Registrar carga y primer impacto en la versión actual, además de tiempos de fotograma durante una ronda. Cualquier ajuste se propone a partir de esas mediciones.

## Cómo se aprueba cada decisión

1. **Entendimiento.** El asistente explica qué problema va a resolver, qué resultado espera y qué parte del proyecto tocaría.
2. **Contraste.** Presenta la evidencia disponible, las alternativas razonables, el coste o riesgo de cada una y la opción que recomienda.
3. **Verificación.** Propone una prueba y una condición observable para aceptar el resultado. Indica qué queda incierto.
4. **Visto bueno.** El usuario aprueba, corrige o rechaza la propuesta. Hasta que apruebe, la decisión sigue pendiente. El silencio o una pregunta de seguimiento dejan la propuesta abierta.
5. **Ejecución.** Se implementa el alcance aprobado y se muestran los resultados de las pruebas. Si hace falta cambiar el alcance, se presenta el cambio y se espera una nueva aprobación.

## Decisiones ya resueltas

La repetición controlada de Zona rotatoria en Santa Jacinta se completó. Bravo disputó 13 de 14 activaciones y ganó una ronda. Las próximas pruebas del mapa se centran en jugadores y reapariciones humanas. [[DOOM-OPS/Pruebas de partidas completas - Santa Jacinta|Informe de las rondas]]

El aviso del usuario en Windows reabrió la investigación del primer impacto. El precalentamiento está implementado y la medición en la PC gamer queda pendiente. El armero dedicado y el sistema de salas ya están implementados. El Quiebre amplía el catálogo del armero al protocolo 6, que requiere actualizar juntos cliente y servidor cuando se despliegue. [[Implementación del multijugador dedicado]]

## Referencias del proyecto

- [[DOOM-OPS/Referencias/README del proyecto|README del proyecto]] para controles, mapas, modos, requisitos de Godot y comandos.
- La copia histórica se conserva en [[DOOM-OPS/Referencias/Plan original del proyecto|Plan original del proyecto]].
