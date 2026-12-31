# Todos contra todos

El modo Free For All llegó en la revisión [5a1987e](https://github.com/MiguelUra/DoomOps/commit/5a1987e510f45a2f588332b7c7b7850885915419). Se puede jugar en Santa Jacinta, Zona Colonial y Estación Espacial.

## Reglas

- Gana el primero en llegar a 30 bajas o quien tenga más bajas cuando terminen ocho minutos. Si el primer puesto está igualado al acabar el tiempo, la ronda termina empatada.
- En la portada, el modo se inicia con 11 bots y usa los selectores de mapa y dificultad. En Multijugador se puede crear una sala privada de 2 a 12 jugadores, incluso en número impar, y también puede salir en la votación pública.
- Todas las demás personas o bots son rivales. La puntuación se muestra como **Tú** y **Líder**, con la clasificación individual en **Tab**. Se mantienen las clases, las granadas y los contactos de disparo en el minimapa.
- Las reapariciones usan puntos repartidos por el mapa con protección breve. El selector penaliza la cercanía a rivales, los puntos visibles y los usados recientemente. Los bots buscan sus propios objetivos.
- La votación ofrece el modo cuando todos los clientes de la sala lo soportan. El resultado de Todos contra todos no modifica la habilidad que se emplea para equilibrar equipos.

## Implementación y despliegue

Godot comparte la meta, el desempate y el selector de aparición en `scripts/free_for_all.gd`. La partida local registra bajas y muertes por participante. El dedicado asigna un puesto individual a cada credencial y conserva la autoridad sobre daño, reaparición y resultado. El coordinador `online/lobby.py` valida el aforo y permite ofrecer el modo en la votación.

Para habilitarlo en el VPS se necesitan clientes actualizados, el PCK dedicado y `lobby.py` de la misma revisión. Esta comprobación se hizo con el servidor local. Quedan por validar redes externas y el ritmo del modo con jugadores humanos.

## Validación

- 25 comprobaciones locales con Godot 4.7.2 en los tres mapas. Se probaron los 12 participantes, el marcador, el combate entre bots, la protección y la reaparición, el cierre por la baja 30, el empate por tiempo, la revancha y la regresión de Duelo y Zona Rotatoria.
- Ocho comprobaciones de la API. Incluyeron sala privada impar, votación pública iniciada con cinco participantes tras una salida, compatibilidad de clientes y persistencia de habilidad.
- Una sala privada en Zona Colonial con tres clientes reales y un dedicado local. Se comprobaron la creación y la admisión desde el menú, la salida de pausa, el contacto de disparo para ambos rivales, una reaparición protegida y la baja decisiva tras preparar el marcador. El servidor y los tres clientes mostraron la victoria de J1 con 30 bajas y los clientes regresaron a Multijugador sin errores de ejecución.
- Pasaron las 177 comprobaciones del arsenal.

[[Capturas/Todos contra todos/Clasificación local.png|Clasificación local]] · [[Capturas/Todos contra todos/Resultado dedicado.png|Resultado dedicado]]
