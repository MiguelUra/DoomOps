# Rediseño de interfaz y cambio de clase

Cambios del 4 de diciembre de 2026. Véase [[Controles y combate]] y [[Manual de Bonificaciones]].

## Interfaz

La portada mantiene la cámara de Santa Jacinta como fondo. Los selectores de mapa y dificultad se agrupan con los modos 6v6. Las misiones y los otros modos tienen su propio grupo. La pausa separa acciones de partida y ajustes. El editor de clases tiene un panel de equipamiento junto a los selectores.

El HUD usa la misma paleta de verde oscuro, menta y arena. La munición muestra la cantidad actual y la capacidad del cargador. El objetivo de Zona rotatoria tiene fondo propio para conservar el contraste sobre cielos claros. El minimapa, el marcador y las pantallas de resultado comparten la identidad visual. `scripts/ui_style.gd` centraliza tipografía, colores y estados de controles.

## Clase de la próxima vida

Durante una partida local, Esc abre la pausa. En Cambiar clase se puede elegir un conjunto guardado o Arsenal original y pulsar Programar clase. La pausa muestra «En uso» y «Próxima vida». Volver o Esc descarta una elección que todavía esté sin confirmar. Confirmar guarda la selección y vuelve a la pausa. El cambio se aplica al reaparecer, junto con las armas, accesorios, granadas y bonificaciones del conjunto.

La selección persistente sigue en `user://classes.cfg`. El jugador guarda el índice de la clase aplicada en `applied_class_slot` y la pausa lo compara con la selección guardada. `respawn()` aplica el nuevo conjunto por el flujo existente. El Campo de tiro sigue ofreciendo el cambio inmediato de práctica con C. Las clases actuales son locales; el menú de ajustes online conserva su propio flujo.

## Verificación

Se probó con renderizado a 1440 × 810 y 1024 × 768, con 26 comprobaciones correctas por resolución. La prueba de Zona rotatoria verificó cierre y cancelación del selector, persistencia de la selección, conservación de arma, munición, vida y equipo al continuar, y aplicación de una primaria distinta y de Reserva táctica tras una baja y reaparición real. También se comprobó programar Arsenal original. La suite del arsenal pasó 162 comprobaciones. Capturas y registros en `Documents/GameDev/Prueba-UI-DoomOps`.
