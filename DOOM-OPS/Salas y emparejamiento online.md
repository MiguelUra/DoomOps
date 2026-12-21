# Salas y emparejamiento online

Diseño solicitado para DoomOps. El juego ofrecerá dos opciones, **Crear partida privada** y **Buscar partida**. El VPS alojará la coordinación de salas y el servidor que ejecuta las partidas. Véase [[Multijugador]] para el estado de la red actual.

## Partida privada

El creador elige mapa y modo, recibe un código de invitación y lo comparte. Los invitados entran por código. El dueño de la sala inicia la partida en el VPS. Se puede ofrecer equilibrio automático para partidas privadas como opción. Las privadas quedan fuera de la cola pública y, como recomendación inicial, del cálculo de habilidad.

## Partida pública

1. **Medir conexión al servidor.** El cliente toma varias muestras de RTT y comprueba pérdida e irregularidad. Si hay varios servidores o regiones, el coordinador elige una región con buena conexión para el grupo. Con un solo VPS, la calidad de conexión sirve para decidir si ese servidor es adecuado para cada jugador.
2. **Formar la sala.** La cola prioriza jugadores con conexión adecuada y considera cuánto llevan esperando. Si se abre el margen con el tiempo, mantener un límite de calidad de partida. La habilidad no es un filtro duro de entrada en esta primera versión.
3. **Votar al cerrar el grupo.** Mostrar dos combinaciones de mapa y modo, por ejemplo Santa Jacinta · Duelo y Zona Colonial · Zona rotatoria. En la siguiente sala pueden aparecer Santa Jacinta · Zona rotatoria y Zona Colonial · Duelo. Cada miembro emite un voto durante un plazo. Para empates, el servidor puede sortear entre las opciones empatadas. Si se pierde suficiente gente antes de iniciar, reponer cupos antes de cerrar los equipos.
4. **Formar equipos.** Con la lista final, repartir en dos equipos del mismo tamaño. Usar una puntuación de habilidad interna, separada del nivel o la experiencia visibles. Distribuir a los dos jugadores claramente superiores en equipos opuestos. Entre las divisiones válidas, elegir la que deje más próximas las sumas de habilidad y mejor distribuya a los jugadores de mayor nivel. Con 12 jugadores hay 462 divisiones únicas de 6 contra 6, descontando el intercambio de nombres de equipo.
5. **Iniciar la partida.** El servicio asigna un servidor y entrega dirección, puerto y una credencial breve de admisión específica para esa partida. Cada jugador entra por ENet. El servidor recibe el mapa, el modo y los equipos decididos en la sala. Si alguien se desconecta antes de comenzar, volver a cerrar la lista y equilibrar. Los equipos se conservan durante la partida.

## Reparto técnico

- **Servicio de salas por HTTPS.** Mantiene salas privadas, códigos, cola, muestras de conexión, votos, habilidad y asignaciones. El cliente puede actualizar el estado de la sala por consultas periódicas en el primer alcance.
- **Proceso dedicado de Godot.** Simula movimiento, disparos, objetivos, marcador y reapariciones por ENet/UDP. El servicio de salas coordina qué jugadores van a ese proceso.
- **Identidad persistente propia.** Permite guardar una estimación de habilidad sin depender de Steam. Los jugadores nuevos empiezan con una puntuación provisional. Se recomienda que las primeras partidas la ajusten con más rapidez, usando resultados de partida y una contribución razonable al objetivo.

## Orden propuesto de implementación

1. Separar el servidor dedicado y probar conexión a Hostinger desde dos redes.
2. Incorporar las salas privadas por código y los modos por equipos en el servidor.
3. Añadir la cola pública, el criterio de conexión, la votación y el balance de equipos.
4. Medir capacidad, tiempos de espera, conexión y diferencia de habilidad. Para un 6v6 humano se requieren 12 clientes. El límite ENet actual es de 8 y los modos por equipos actuales funcionan de forma local con bots.

Quedan por calibrar los umbrales de conexión, el mínimo para iniciar una sala pública y la fórmula de actualización de habilidad.
