# Diagnóstico del proyecto y prioridades

Base revisada en Git. Proyecto `4e10632`, con los cambios de juego de `66370bc`, y documentación de partida `6a6c4a1`. [[Plan de desarrollo|Plan vigente]] · [[Pruebas y próximos pasos|Registro de pruebas]]

| Área | Estado al cruzar código y Obsidian | Pendiente |
|---|---|---|
| Online | El menú ya ofrece salas privadas por código y cola pública. El coordinador Python y el servidor dedicado de Godot ya ejecutan Duelo y Zona rotatoria por equipos. Están documentadas pruebas en Windows con dos clientes y tres partidas automatizadas 6v6 en Santa Jacinta por ENet local. | Confirmar el entorno del VPS, preparar cliente y servidor del mismo commit, y validar desde dos redes con jugadores. Medir arranque, latencia, pérdida, CPU, RAM y tráfico. [[Implementación del multijugador dedicado]] |
| Mapas y bots | Duelo y Zona rotatoria arrancan en Santa Jacinta, Zona Colonial y Estación Espacial offline. El online dedicado ofrece Santa Jacinta y Zona Colonial. La repetición controlada en Santa Jacinta ya se hizo. Bravo disputó 13 de 14 activaciones y ganó una ronda. | Observar flujo, coberturas y reapariciones del jugador con personas. Incorporar Estación Espacial al online sería una decisión de alcance posterior. [[Guia de Mapas Construidos]] · [[Pruebas de partidas completas - Santa Jacinta]] |
| Arsenal, clases y HUD | Hay 13 armas locales, armero por ranuras, bonificaciones locales, minimapa y cambio de clase. En el servidor dedicado se replica el arma principal, secundaria y sus accesorios. | Validar roles y combinaciones de armas en partidas humanas. Decidir más adelante qué bonificaciones o equipo extra tendrían sentido online. [[Arsenal y clases]] · [[Manual de Bonificaciones]] |
| Iluminación y primer impacto | El juego incluye iluminación de primera persona por mapa y prepara los efectos del disparo al cargar con Compatibility. El pase visual en Windows registró 11 comprobaciones correctas. | Medir en la PC gamer el primer fotograma de impacto y una partida real con renderizado. El coste del precalentamiento y la meta de 60 FPS sostenidos siguen pendientes de medición con esta versión. [[Iluminación del arsenal y los mapas]] · [[Diagnóstico del primer impacto - partículas y marca]] |

## Verificación de esta revisión

- Importación de una copia limpia de `4e10632` y ejecución de `--weapon-test` con Godot 4.7.2 en macOS. **174 comprobaciones correctas y 0 fallos.** El proceso headless avisó de nueve instancias de ObjectDB pendientes al cerrar. El entorno restringido impidió guardar preferencias del editor y mostró un aviso al acceder al almacén de certificados de macOS.
- Arranque offline de **seis combinaciones de mapa y modo**. Cada una cargó el mapa solicitado, 12 participantes y 20 puntos candidatos. Las tres variantes de Zona cargaron tres objetivos cada una. Fue una prueba de arranque en modo headless.
- El estado online de este informe se apoya en el código y los registros anteriores de Windows. Quedan por comprobar el endpoint de producción y una sesión humana entre redes.

## Próxima decisión propuesta

Validar primero **una sala privada en el VPS**. Con visto bueno, confirmar el sistema operativo y el endpoint, preparar paquetes de cliente y servidor de la misma revisión y probar con dos jugadores en redes distintas. La prueba se acepta cuando los dos entran por código, terminan una ronda y ven el mismo marcador. Registrar también qué ocurre si uno se desconecta. Medir los recursos durante la sesión dará una referencia real para estimar capacidad antes de ampliar a 6v6 externo y cola pública.

La alternativa es una ronda humana offline en Zona Colonial o Estación Espacial. Sirve para evaluar el mapa y las reapariciones sin depender del VPS. Conviene elegirla primero si el objetivo inmediato es pulir el juego local.
