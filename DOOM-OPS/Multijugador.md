# Multijugador

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

## Estado

El modo online funciona como todos contra todos sobre ENet con un anfitrión que también puede jugar. Replica movimiento a 20 Hz e interpola estados remotos con un búfer de 100 ms. El anfitrión mantiene vida, regeneración, bajas y flujo de ronda. Comprueba los informes de impacto y usa posiciones históricas para la compensación de latencia. El marcador muestra bajas, muertes y ping. Tres bajas consecutivas activan el UAV durante 12 s.

Se puede hospedar Santa Jacinta o Instalación por argumentos. El arsenal online tiene M4A1, MP5, 1911 y escopeta. Duelo 6v6 con bots, Zona rotatoria, misiones, Campo de tiro, granadas y clases pertenecen a los modos offline actuales.

## Conexión de desarrollo

```sh
# Anfitrión
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --host --map=pueblo

# Cliente en el mismo equipo
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --join=127.0.0.1
```

El puerto base de partida es 7777. La elección opcional de anfitrión mide RTT entre pares y selecciona el candidato con el menor peor RTT. La migración se realiza en lobby, recarga la escena y usa el puerto de elección 7790 por defecto. La conexión actual requiere LAN o que los pares sean alcanzables. Quedan pendientes el relay/NAT traversal, las salas desde el menú, el reingreso tras caída del anfitrión y el duelo online con clases.

## VPS Windows

Para partidas privadas se consideró el VPS compartido durante el desarrollo. Las especificaciones aportadas fueron Windows Server 2025 Standard, 8 procesadores virtuales AMD EPYC, 16 GB de RAM, 500 GB de almacenamiento e IIS. Una arquitectura posible es alojar la simulación de Godot en un proceso dedicado y reservar IIS para una API de salas o servicios web, si llegan a necesitarse. Esta opción es una propuesta pendiente. El proyecto aún debe separar la versión de servidor, desplegarla y medir CPU, RAM y tráfico con jugadores simultáneos antes de estimar capacidad.

[[DOOM-OPS/Referencias/README del proyecto|Detalles de red y flags del repositorio]].
