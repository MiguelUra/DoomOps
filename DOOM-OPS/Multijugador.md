# Multijugador

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

La implementación de salas privadas, emparejamiento público y partidas por equipos ya está disponible en el proyecto. Consulta [[Implementación del multijugador dedicado]] para el estado vigente, el despliegue y las pruebas.

## Conexión directa con anfitrión

La conexión directa funciona como todos contra todos sobre ENet con un anfitrión que también puede jugar. Replica movimiento a 20 Hz e interpola estados remotos con un búfer de 100 ms. El anfitrión mantiene vida, regeneración, bajas y flujo de ronda. Comprueba los informes de impacto y usa posiciones históricas para la compensación de latencia. El marcador muestra bajas, muertes y ping. Tres bajas consecutivas activan el UAV durante 12 s.

Se puede hospedar Santa Jacinta o Instalación por argumentos. El arsenal de conexión directa tiene M4A1, MP5, 1911 y escopeta. Las salas dedicadas ofrecen Duelo, Zona Rotatoria y el armero de clases.

## Conexión de desarrollo

```sh
# Anfitrión
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --host --map=pueblo

# Cliente en el mismo equipo
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --join=127.0.0.1
```

El puerto base de partida es 7777. La elección opcional de anfitrión mide RTT entre pares y selecciona el candidato con el menor peor RTT. La migración se realiza en lobby, recarga la escena y usa el puerto de elección 7790 por defecto. La conexión actual requiere LAN o que los pares sean alcanzables. En la conexión directa quedan pendientes el relay/NAT traversal y el reingreso tras la caída del anfitrión.

## VPS Windows

Para partidas privadas se consideró el VPS compartido durante el desarrollo. Las especificaciones aportadas fueron Windows Server 2025 Standard, 8 procesadores virtuales AMD EPYC, 16 GB de RAM, 500 GB de almacenamiento e IIS. Una arquitectura posible es alojar la simulación de Godot en un proceso dedicado y reservar IIS para una API de salas o servicios web, si llegan a necesitarse. Esta opción es una propuesta pendiente. El proyecto aún debe separar la versión de servidor, desplegarla y medir CPU, RAM y tráfico con jugadores simultáneos antes de estimar capacidad.

[[DOOM-OPS/Referencias/README del proyecto|Detalles de red y flags del repositorio]].

## Minimapa y UAV

Cada disparo de un rival deja un punto rojo en su posición de tiro durante tres segundos. El anfitrión toma la posición del jugador al enviar el contacto a las demás instancias. El UAV detecta rivales vivos dentro de 45 m y muestra aros naranjas para los contactos que caen dentro de la ventana local. Los puntos de disparos también se dibujan solo dentro de esa ventana. [[Controles y combate#Minimapa de combate|Uso del minimapa y pruebas]].

## Propuesta de partidas privadas en Hostinger

Primera versión recomendada: un proceso dedicado de DoomOps en el VPS y una conexión directa desde el cliente mediante ENet/UDP. Se reutiliza la red de Godot y el modo Todos contra todos actual. El menú ofrecería «Online → Unirse por dirección» con IP o nombre de servidor y puerto. Steam y una API HTTP de salas son opcionales para este primer alcance.

El anfitrión actual todavía crea un jugador local. La versión dedicada debe arrancar sin jugador anfitrión ni interfaz, gestionar altas, bajas y reinicio de ronda y tener un punto de entrada de servidor. El ejecutable debe corresponder al sistema operativo del VPS existente. Para una instalación privada, comprobar IPv4 pública, permitir el puerto UDP configurado (7777 por defecto) en los firewalls aplicables y probar con dos clientes en redes distintas. Usar la misma versión en servidor y clientes. Antes de ampliar cupos medir RTT, pérdida de paquetes, CPU y RAM. El dato sobre un VPS Windows de la sección anterior pertenece a una revisión previa y el sistema del VPS de Hostinger queda por confirmar.

Si hacen falta códigos de invitación, un listado de salas, cuentas o matchmaking, se puede añadir después una API HTTPS para esa capa de coordinación. El cliente consulta la dirección asignada y se conecta al proceso de partida mediante ENet. La simulación, los impactos y el marcador siguen en el servidor del juego. El duelo por equipos y las clases online son hitos separados después de probar la conexión básica.

Referencias oficiales: [Multijugador de Godot](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html), [exportar para servidores dedicados](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html) y [firewall de Hostinger](https://www.hostinger.com/support/8172641-how-to-use-a-managed-vps-firewall-at-hostinger/).

Diseño solicitado para salas privadas, cola pública, votación y equipos en [[Salas y emparejamiento online]].
