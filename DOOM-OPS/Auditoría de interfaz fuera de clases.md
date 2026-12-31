# Auditoría de interfaz fuera de clases

**Veredicto. Necesita revisión de navegación y legibilidad.** La portada y la partida tienen una jerarquía visual reconocible. Las pantallas de Multijugador concentran los fallos más serios. El recorte del botón de salida convierte una dificultad de lectura en un bloqueo para el ratón.

## Alcance y método

Se revisó DoomOps en `312de5e` con los criterios de Game Studios UX Review y las guías Godot UI y Responsive UI de GodotPrompter. Quedaron fuera el editor y el selector de clases. Se incluyó el armero independiente del Campo de tiro.

En Godot 4.7.2 Compatibility para Windows se ejecutaron 35 comprobaciones de interfaz por tamaño, a 1152 × 648, 1024 × 768 y 960 × 540. En cada tamaño pasaron 29 y se repitieron los mismos seis fallos. El recorrido usó eventos de teclado y ratón y capturas del viewport. Las pantallas de cola, votación y error se ejercitaron con estados controlados. Una sala privada con dos clientes y un dedicado local completó una ronda de Zona Rotatoria en Estación Espacial y mostró el mismo resultado 90–0 en ambos. Se comprobó el marcador con Tab, la apertura y el cierre de Ajustes online y el regreso automático al menú. Las conclusiones se limitan a escritorio con teclado y ratón y a estas resoluciones. La auditoría no certifica accesibilidad ni sustituye pruebas con jugadores, mando o lectores de pantalla.

## Fallos reproducidos

| Prioridad | Pantalla | Evidencia | Resultado esperado |
|---|---|---|---|
| Alta | Entrada a Multijugador | Al abrir desde la portada el panel queda bajo. Tras 0,9 s, «Volver» empieza en Y = 903 y el viewport termina en Y = 900. Acontece en los tres tamaños. [[Capturas/Auditoria UI/Online recortado.png\|Captura]] | Centrar un contenedor que recalcule el tamaño al cambiar de estado. Si falta altura, permitir desplazamiento y dejar la salida siempre visible. |
| Alta | Volver con teclado | Esc funciona en Ajustes y en la partida. En Multijugador y en el resultado local no ejecuta retroceso. El resultado local sí tiene «Elegir modo». | Definir el comportamiento de Esc en cada pantalla. Conserva el contexto y restaura el foco en el botón que abrió la pantalla anterior. |
| Alta | Votación pública | Al registrar un voto se reconstruyen los botones. El control enfocado desaparece y el foco queda vacío. | Mantener un foco visible sobre la elección o la siguiente acción disponible. |
| Media | Sala privada | Con una persona, «Iniciar partida» está desactivado y falta una explicación al lado. [[Capturas/Auditoria UI/Sala privada.png\|Captura]] | Indicar «Invita a otro jugador para iniciar» y confirmar al copiar el código. |
| Media | Cola pública | El botón dice «Salir de la sala» cuando el estado es «Buscando partida». | Usar «Cancelar búsqueda» durante la cola y confirmar que se canceló. |

## Resultado por área

| Área | Lo que funciona | Lo que dificulta la lectura o la navegación |
|---|---|---|
| Portada y modos | Los apartados agrupan filtros y modos. Todos los botones revisados entraron en las tres ventanas. Mapa y dificultad se aplicaron al iniciar. [[Capturas/Auditoria UI/Portada.png\|Captura]] | «Partidas 6v6» no dice que se juegan localmente contra bots. «Última baliza» y «Corte de señal» carecen de una frase que explique el objetivo o su duración. El primer foco queda en Duelo y Tab llega a Multijugador después de Salir. |
| Ajustes y pausa | Continuar y Volver tienen foco al abrir. Las flechas ajustan el volumen y el valor se conserva al regresar. El menú usa el mismo estilo en los dos modos. | «Controles y vídeo» mezcla audio y renderizado. «Escala 3D» no explica que cambia resolución de renderizado y no modifica el tamaño del texto. En online, la partida sigue avanzando bajo Ajustes. «Volver al menú principal» abandona la partida de inmediato. |
| HUD, duelo y Zona Rotatoria | Vida, munición, reloj y puntuación tienen posiciones reconocibles. El objetivo de zona ocupa su propia fila. El HUD muestra recarga, mira de precisión y tiempo de reaparición. Tab retira el texto del objetivo mientras está visible el marcador. [[Capturas/Auditoria UI/HUD a 960.png\|Captura]] | A 960 × 540, el objetivo mide 10,8 px nominales y las etiquetas de vida y ayuda 9,6 px. La ayuda se mezcla con el escenario y desaparece por tiempo. «A 50» o «A 90» funciona como meta pero es implícito. Los contactos del minimapa y algunas barras dependen del color o de marcas muy pequeñas. |
| Marcador y resultados | El marcador local separa Alfa y Bravo. El online incluye bajas, muertes, ping y equipo. El resultado online indica quién ganó y cuándo termina la pantalla. | Con dos personas, el panel online ocupa gran parte de la vista y deja mucho espacio vacío. Señalar «Tú» ayudaría más que solo resaltar el número de jugador. El reloj de la ronda sigue visible detrás del resultado. [[Capturas/Auditoria UI/Resultado online.png\|Captura]] |
| Misiones, Supervivencia y Exploración | Las dos misiones muestran la etapa. El punto de control reanuda con Enter. En Supervivencia se ven la oleada y los enemigos restantes. Exploración identifica Santa Jacinta. | En una derrota con punto de control, el foco está en «Desde el punto de control» y el color principal resalta «Reiniciar misión». La acción visualmente destacada debería conservar el progreso. La salida desde el resultado debería usar el mismo nombre que en pausa. [[Capturas/Auditoria UI/Derrota de misión.png\|Captura]] |
| Campo de tiro y armero de práctica | Los blancos muestran distancia y el HUD informa impactos y daño. E abre el armero y Esc regresa al campo. | «B A/B» y «X Limpiar» exigen conocer el flujo. La línea superior mide 655 px lógicos para un panel de 650. Separa instrucciones y resultados. En el armero, deja visibles primero los cambios que afectan la prueba y agrupa las cifras de detalle. [[Capturas/Auditoria UI/Campo de tiro.png\|Captura]] |

## Orden propuesto para corregir

1. **Salida y foco.** Mantener «Volver» visible, unificar Esc y conservar el foco tras el voto. Aceptación en las tres resoluciones con ratón y con Tab, Enter y Esc.
2. **Inicio de partida online.** Separar buscar, crear y unirse. Dar nombres visibles al servidor y al código. Explicar la condición para iniciar, nombrar la cancelación según el contexto y confirmar la copia del código.
3. **Legibilidad y recuperación.** Añadir tamaño de texto del HUD, simplificar el indicador de meta y dejar una ayuda breve consultable. Confirmar antes de abandonar una partida activa desde Ajustes. Destacar el punto de control en la derrota cuando esté disponible.
4. **Portada y práctica.** Nombrar claramente las partidas locales contra bots y dar contexto a las misiones. En el Campo de tiro, separar los atajos de la lectura de resultados y explicar qué se compara al pulsar B.

La revisión conserva los flujos y las capturas para un pase posterior de cambios y una prueba de primera partida con jugadores.
