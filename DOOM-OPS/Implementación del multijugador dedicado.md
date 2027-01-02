# Implementación del multijugador dedicado

Fecha: 4 de diciembre de 2026. Diseño de referencia en [[Salas y emparejamiento online]].

## Flujo en el juego

- **Privada.** Crear una sala por código y elegir Santa Jacinta, Zona Colonial o Estación Espacial. Duelo y Zona Rotatoria inician con 2 a 12 participantes en número par. [[Todos contra todos]] admite también números impares. El servidor ejecuta la partida.
- **Pública.** Seleccionar Cualquier modo, Duelo, Zona Rotatoria o Todos contra todos y pulsar Buscar partida. La cola usa cinco ecos UDP para medir ping mediano, variación y pérdida. Con al menos cuatro jugadores por defecto, la sala abre una votación de 15 segundos. En un modo fijo se vota el mapa. En Cualquier modo se puede votar una combinación de mapa y modo o completar una sala compatible.
- **Equipos.** La API compara particiones de igual tamaño. Separa a los dos mejores si el segundo aventaja al tercero por al menos 150 puntos. Minimiza la diferencia de puntuación total y usa la distribución de la mitad superior para desempatar. SQLite guarda la habilidad de los invitados tras una partida pública por equipos completada. La votación puede ofrecer Todos contra todos cuando los clientes lo soportan.

## Implementación

La API de salas corre en Python detrás de HTTPS. Cada asignación incluye un puerto UDP y una credencial individual. Godot arranca sin anfitrión jugador y puede admitir hasta doce clientes. El proceso decide impactos, munición, reapariciones, puntuación, objetivos y cierre. El cliente sigue enviando movimiento y el servidor limita el desplazamiento antes de retransmitirlo. El flujo dedicado ofrece el arsenal original y las armas de fuego de clase.

La guía de despliegue está en online/README.md del proyecto. El paquete de servidor contiene el PCK, la API, la configuración de ejemplo y archivos para Caddy y systemd. La configuración inicial usa 7776 UDP para el sondeo y 7777–7780 UDP para partidas, con 8080 TCP en localhost para el proxy.

## Armero dedicado · 13 de diciembre de 2026

El armero está disponible desde Multijugador online y en la selección de clase durante la partida. El servidor dedicado valida los IDs del arma y de cada pieza, aplica los límites de la clase y replica el equipo al entrar, al reaparecer y al cambiar de arma. La clase programada entra en la siguiente vida. El equipo autorizado se monta en primera persona y se muestra en el marcador de los demás clientes. El servidor deriva del mismo equipo la munición, la recarga, la dispersión y el sonido.

El servidor emite el sonido silenciado hasta 15 m en campo abierto y hasta 7,5 m detrás de una pared. Los enemigos que lo oyen pueden recibir un aviso de un segundo en el radar. Los compañeros pueden oír el disparo sin recibir ese aviso.

## Paquetes locales del 13 de diciembre de 2026

Los ZIP de cliente Windows y servidor se actualizaron en `build/online`. El ejecutable de cliente con su PCK pasó las 162 comprobaciones del arsenal. El PCK del servidor es idéntico al que completó el Duelo 6v6 de Santa Jacinta. El servidor conserva el ejecutable estándar de Godot 4.7.2 y el despliegue en el VPS queda pendiente.

## Pruebas y pendientes

- API y PCK exportado con dos clientes reales de Godot en Windows. Privada por código en Zona Colonial con Zona Rotatoria y pública con voto en Santa Jacinta con Duelo. Se comprobaron sondeo, admisión, equipos, réplica de movimiento, disparos confirmados por el servidor a través del minimapa, marcador y cierre al salir el rival.
- Cola simulada con doce perfiles, reparto 6v6, separación de los dos mejores, vuelta a la cola tras bajas y persistencia del cálculo de habilidad en SQLite.
- Cliente Windows exportado y ejecutado en modo headless. Prueba integrada de armas con cero fallos e inicio offline de Zona Rotatoria en Zona Colonial verificado.
- Tres partidas 6v6 de Santa Jacinta con clientes Godot automatizados por ENet local, desde la admisión hasta el resultado del servidor. Duelo 50–40, Zona rotatoria 90–55, Duelo con PCK exportado 50–43. Se verificaron 36 resultados de cliente, las miras montadas, el visor compacto SVD, el silenciador, la capacidad de los cargadores, las recargas y el cambio de clase al reaparecer. La regresión de arsenal completó 162 comprobaciones. Informe y registros en `Documents/GameDev/Prueba-Armero-Multijugador-2026-12-13`.
- Los soldados remotos usan los sprites 2D del multijugador. Sus piezas se ven en el marcador. El arsenal original mantiene las cuatro armas de serie y el modo dedicado admite las armas de fuego de clase. El equipo dedicado de clase comprende arma principal, secundaria y sus accesorios. Actualizar juntos el servidor dedicado y el cliente por el cambio de protocolo. Quedan por verificar la latencia de redes externas, el servicio de salas en producción y la sesión con jugadores humanos.

## Paquetes locales de 52226a8

Se generaron `DoomOps-Cliente-Windows-52226a8.zip` y `DoomOps-Servidor-52226a8.zip` desde la misma revisión de `main`. Están en `build/online/52226a8`. El ZIP del cliente contiene el EXE y el PCK. El ZIP del servidor contiene el PCK dedicado, el coordinador Python y los ejemplos de configuración, systemd y Caddy.

En Windows, el cliente exportado pasó 177 comprobaciones del arsenal y el PCK arrancó una instancia dedicada de Duelo en Santa Jacinta con Godot 4.7.2. Queda pendiente desplegar en Hostinger y jugar una privada con dos clientes desde redes distintas. Para esa primera prueba basta un proceso de partida configurado con `matches: 1`, más la API. La guía de instalación se encuentra en `online/README.md`.

## VPS Windows para la prueba privada

El VPS de Miguel usa Windows. El ZIP del servidor de `52226a8` se puede extraer en `C:/DoomOps` y usar con el ejecutable estándar de consola de Godot 4.7.2 para Windows. Configura Python 3.10 o posterior, la API en `127.0.0.1:8080` y un proxy HTTPS hacia ese puerto. Para una sola partida, instala el proxy en TCP 80 y 443 y permite UDP 7776 y 7777 en los firewalls de Windows y Hostinger. Conserva el acceso de administración. La API y Caddy se pueden arrancar en PowerShell para el primer intento.

En una prueba nueva de Windows por localhost se comprobó la respuesta de la API, la creación de una sala privada, la entrada por código y el inicio de un Duelo en Santa Jacinta. La API lanzó el PCK del servidor y los dos clientes de Godot se conectaron por ENet. Queda pendiente probar HTTPS y UDP desde dos redes contra el VPS de Hostinger y terminar una ronda con jugadores.

## Conexión desde el menú principal en pausa

En `52226a8`, el menú principal pausaba el SceneTree y el autoload Online heredaba ese estado. La solicitud de inicio de sesión y su temporizador quedaban sin procesar y el botón dejaba el menú en «Conectando…». El autoload usa `PROCESS_MODE_ALWAYS` desde `_ready()`. Al cargar una escena con asignación de partida, `main.gd` quita la pausa que conserva el SceneTree tras recargar la escena.

Se reprodujo el bloqueo al restaurar el modo heredado durante una prueba de control de seis segundos. Después se usaron dos clientes de Godot 4.7.2 con el menú habitual, sin argumentos de lanzamiento y con perfiles aislados, contra `https://doomops.designastudios.com/`. El anfitrión creó la sala, el invitado entró por código y los dos iniciaron Zona Rotatoria en Santa Jacinta. En ambos se verificó `SceneTree.paused == false`, el avance del cronómetro, el resultado **ALFA 90–0 BRAVO** y el regreso al menú online. Se automatizó la selección de los botones y el movimiento del anfitrión. La ronda usó el servidor ya desplegado.

La corrección está en [676106f](https://github.com/MiguelUra/DoomOps/commit/676106fb18172f56d0e72150bcb02cfac5fcde38). Los ZIP de cliente y servidor de esa revisión están en `build/online/676106f`. El cliente final pasó 177 comprobaciones y el PCK dedicado arrancó localmente con Santa Jacinta y Zona Rotatoria. El nuevo PCK queda disponible para el siguiente despliegue en el VPS.

Consulta [[Paridad de partidas y latencia del VPS]] para el HUD compartido, el equipo competitivo, la prueba del nuevo protocolo y la medición de la ruta.

## Búsqueda pública por modo

La búsqueda específica conserva el modo al reagrupar una sala. Quienes eligen Cualquier modo pueden completar una sala compatible. Un cliente anterior sigue entrando a la cola abierta. El cliente actualizado consulta `queue_modes` en `/v1/health` antes de solicitar un modo fijo.

El VPS ejecuta `python C:/DoomOps/lobby.py C:/DoomOps/config.json` en Windows. Una vez configurado el dominio, el proxy HTTPS hacia `127.0.0.1:8080` y los puertos UDP de sondeo y partidas, el coordinador abre las votaciones y arranca un proceso headless de Godot por partida cuando hay un puerto libre. Con los valores de ejemplo, usa UDP 7776 para el sondeo y UDP 7777–7780 para cuatro partidas simultáneas. Las salas privadas se crean desde el juego. La guía está en `online/README.md`.

`public_min` vale 4 por defecto y puede bajar a 2 para una prueba con dos jugadores. `public_max_quality` vale 240 puntos. El RTT medido anteriormente para el VPS fue 253,3 ms antes de sumar variación y pérdida. El límite se puede ajustar en `config.json` si se quiere admitir esa ruta. [[Paridad de partidas y latencia del VPS|Medición anterior de la ruta]]

Se verificaron ocho casos del coordinador con Python y pasaron 177 comprobaciones del arsenal. Dos clientes Godot 4.7.2 conectados a una API local probaron la selección de Zona Rotatoria y Cualquier modo, la votación de mapa y la entrada por ENet a Zona Rotatoria en Zona Colonial. El despliegue de esta revisión y la prueba desde Internet quedan pendientes. [[Capturas/busqueda-publica-por-modo.png|Selector del cliente]]

## Paquetes Windows y VPS de 8c9b4b7

Los ZIP se generaron desde [8c9b4b7](https://github.com/MiguelUra/DoomOps/commit/8c9b4b7ac0e1edcf7ff59ec428dce6135d8b1fc7) con Godot 4.7.2 estable. Están en `build/online/8c9b4b7` junto con `SHA256SUMS.txt`. Se verificó el contenido de ambos ZIP y sus sumas SHA-256.

- `DoomOps-Cliente-Windows-8c9b4b7.zip` incluye `DoomOps.exe` y `DoomOps.pck` para Windows x64.
- `DoomOps-Servidor-8c9b4b7.zip` incluye `lobby.py`, `doomops.pck`, el runtime estándar de Godot para Windows x64 y su lanzador de consola, `config.windows.example.json` e instrucciones en `Actualizar-VPS.txt`. Verificado el SHA-512 del archivo oficial del runtime antes de extraer los ejecutables. El coordinador requiere Python 3.10 o posterior.

El PCK cliente pasó 177 comprobaciones de arsenal en Godot 4.7.2 headless sobre macOS. Con dos clientes que cargaron ese PCK y el coordinador empaquetado, se probó el sondeo UDP, la búsqueda específica con un segundo jugador en Cualquier modo, la votación por Zona Colonial y el inicio por ENet de Duelo, Zona Rotatoria y Todos contra todos. Los tres procesos dedicados usaron el PCK incluido en el ZIP.

Queda por verificar la ejecución nativa de los EXE de esta revisión en Windows y jugar contra el VPS desde dos redes. En el VPS, conservar `config.json` y el directorio de datos, sustituir `lobby.py` y `doomops.pck` cuando terminen las partidas activas, y arrancar el coordinador. Para la prueba pública con dos personas usar `public_min` de 2. La respuesta de `/v1/health` debe listar `duel`, `zone` y `ffa` en `queue_modes`.

## Relámpago y protocolo del armero 5

El catálogo dedicado acepta el Relámpago como arma principal. Se añadió al final del arsenal, en el slot interno 13, y el protocolo pasa de 4 a 5 para que las instancias usen el mismo catálogo. En Zona Colonial, dos clientes locales entraron a Duelo dedicado con Relámpago, punto rojo y cargador de 41. Instalar el cliente y el servidor de la misma revisión cuando se prepare el próximo despliegue. Los paquetes de 8c9b4b7 corresponden al protocolo 4. [[Arsenal y clases#Relámpago|Ficha y pruebas del Relámpago]]

## Quiebre y protocolo del armero 6

El catálogo dedicado incorpora el Quiebre como arma principal en la ranura interna 14. El protocolo del armero pasa de 5 a 6. Dos clientes locales entraron a Duelo en Zona Colonial y equiparon Quiebre con punto rojo y 34 cartuchos. El próximo despliegue requiere cliente y servidor de la misma revisión. Sigue pendiente verificar esta versión en el VPS y con jugadores en redes externas. [[Arsenal y clases#Quiebre|Ficha y pruebas del Quiebre]]
