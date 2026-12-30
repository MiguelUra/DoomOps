# Paridad de partidas y latencia del VPS

La revisión [312de5e](https://github.com/MiguelUra/DoomOps/commit/312de5e68a258d75b3d25f883e88366d8942f58d) unifica la presentación y el equipo de las partidas competitivas. El modo dedicado tenía una línea de estado propia que desbordaba el panel centrado. También usaba una selección de equipo más reducida y mantenía la simulación de combate separada de la partida local con bots.

| Área | Cambio |
|---|---|
| HUD | Duelo y Zona Rotatoria comparten el panel de equipos con el modo local. El objetivo tiene su propia fila. El marcador online conserva el ping y el equipo de cada jugador. |
| Equipo | Arsenal de serie completo, cuchillo en el tercer espacio de las clases, fragmentaria, aturdidora y selección de las 21 bonificaciones. La escopeta usa la misma ficha base en local y dedicado. La clase pendiente se aplica al reaparecer. |
| Autoridad | El servidor valida el equipo, la munición, la cadencia, el momento de soltar la granada y los enemigos alcanzados. Los clientes reciben la trayectoria visual y la detonación. |
| Mapas | Estación Espacial entra en las salas privadas y en la rotación de votos públicos. Las salas ofrecen dos opciones y el ciclo cubre los tres mapas y los dos modos. |
| Red | El servidor dedicado envía una instantánea de las poses a 20 Hz en lugar de reenviar un RPC por cada jugador que informa su posición. Usa el historial de poses para validar disparos con una ventana máxima de 400 ms y comprueba las paredes actuales antes de aceptar el impacto. El servidor headless limita el refresco a la frecuencia de física. |

## Medición desde la PC de desarrollo

- La sonda UDP del servidor anunciado por la API respondió **36 de 36** paquetes. La mediana fue **253,3 ms** y el percentil 95 **263,9 ms**. Las muestras extrema inferior y superior fueron 250,7 y 265,3 ms.
- El ping ICMP al host de la partida dio **262 a 276 ms** en seis muestras. En el trazado hubo respuestas de 43 a 46 ms en el salto 5 y una respuesta de 259 ms en el salto 6, antes de llegar al VPS.
- El HUD usa el RTT de ENet de la partida. Las mediciones UDP e ICMP se hicieron fuera de Godot y explican la mayor parte de los ~270 ms reportados. El trazado permite observar el salto, pero hace falta confirmar la región y medir una IP candidata desde las redes de ambos jugadores antes de mover el servicio.

## Verificación

- Dos clientes Windows se unieron por código a un dedicado local, lanzaron y vieron detonar una fragmentaria y una aturdidora, comprobaron el inventario y cambiaron al cuchillo. Zona Rotatoria en Estación Espacial terminó **Alfa 0–90 Bravo** y ambos volvieron al menú con el mismo resultado.
- Pasaron **37 comprobaciones de paridad**, incluidas la resolución de bonificaciones, la intersección con posiciones históricas y la obstrucción por una pared. La prueba del coordinador cubrió las seis combinaciones de mapa y modo. El cliente exportado aprobó **177 comprobaciones del arsenal** y el PCK dedicado arrancó en Santa Jacinta.
- La captura corresponde a la partida local de prueba, al inicio de la ronda. [[Capturas/HUD-online-312de5e.png|Ver el HUD compartido a 1152 × 648]].

## Paquetes y despliegue

Los ZIP de cliente Windows y servidor están en `build/online/312de5e`. El protocolo dedicado pasa a la versión 4. En el VPS, actualiza juntos `doomops.pck` y `lobby.py` al quedar libres las partidas y reinicia solo el coordinador. Mantén `config.json` y los datos. Los jugadores necesitan el cliente de la misma revisión. Está pendiente la prueba por Internet con esta build desplegada. El trabajo de paridad se probó en Duelo y Zona Rotatoria competitivos. La misión, las oleadas, la exploración, los bots y la práctica siguen su flujo local.
