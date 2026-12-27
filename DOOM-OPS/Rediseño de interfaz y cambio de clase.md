# Rediseño de interfaz y cambio de clase

Cambios del 4 de diciembre de 2026. Véase [[Controles y combate]] y [[Manual de Bonificaciones]].

## Editor visual de clases

Desde **Clases**, selecciona un conjunto arriba y elige **Principal** o **Secundaria**. La pestaña **Armas** filtra por fusiles, subfusiles, escopetas, precisión y pistolas, según la ranura. En la ranura principal, Subfusiles reúne la MP5 y la Arista 90. Las tarjetas usan las mallas y materiales del juego. Arrastra el modelo central para girarlo y consulta daño, cadencia, capacidad y los detalles de manejo.

En **Accesorios**, abre Óptica, Boca, Cargador o Auxiliar. Las tarjetas muestran la pieza y el visor central la monta al seleccionarla. Solo aparecen las piezas compatibles. Las que rebasan el límite de la clase se muestran bloqueadas hasta liberar un cupo. **Granada y bonificaciones** concentra el equipo de la clase y **Guardar y equipar** conserva los cambios. En una partida, **Cambiar clase** permite revisar el equipo y programar un conjunto para el siguiente respawn.

La vista usa un estudio 3D aislado. `scripts/weapon_gallery_preview.gd` reutiliza el armado de `viewmodel.gd` para que la forma y la posición de los accesorios correspondan a la partida. Las miniaturas se renderizan al cambiar y el visor principal se actualiza al girarlo.

Se verificaron 23 casos por tamaño de ventana en Godot 4.7.2 con Compatibility, a 1152 y 1024 píxeles de ancho. Pasaron los clics sobre armas y ópticas, la rotación, el filtrado, los cambios de malla y capacidad del cargador, los cupos, la persistencia y la aplicación de la clase tras reaparecer. La regresión de armas pasó 174 comprobaciones con cero fallos. Las pruebas de interfaz y reaparición fueron locales.

[[Capturas/editor-clases-fusiles.png|Catálogo de fusiles]] · [[Capturas/editor-clases-opticas.png|Miniaturas de ópticas]] · [[Capturas/editor-clases-accesorios-montados.png|Accesorios montados en el modelo]]

## Interfaz anterior

La portada mantiene la cámara de Santa Jacinta como fondo. Los selectores de mapa y dificultad se agrupan con los modos 6v6. Las misiones y los otros modos tienen su propio grupo. La pausa separa acciones de partida y ajustes. El editor de clases tiene un panel de equipamiento junto a los selectores.

El HUD usa la misma paleta de verde oscuro, menta y arena. La munición muestra la cantidad actual y la capacidad del cargador. El objetivo de Zona rotatoria tiene fondo propio para conservar el contraste sobre cielos claros. El minimapa, el marcador y las pantallas de resultado comparten la identidad visual. `scripts/ui_style.gd` centraliza tipografía, colores y estados de controles.

## Clase de la próxima vida

Durante una partida local, Esc abre la pausa. En Cambiar clase se puede elegir un conjunto guardado o Arsenal original y pulsar Programar clase. La pausa muestra «En uso» y «Próxima vida». Volver o Esc descarta una elección que todavía esté sin confirmar. Confirmar guarda la selección y vuelve a la pausa. El cambio se aplica al reaparecer, junto con las armas, accesorios, granadas y bonificaciones del conjunto.

La selección persistente sigue en `user://classes.cfg`. El jugador guarda el índice de la clase aplicada en `applied_class_slot` y la pausa lo compara con la selección guardada. `respawn()` aplica el nuevo conjunto por el flujo existente. El Campo de tiro sigue ofreciendo el cambio inmediato de práctica con C. Las clases actuales son locales; el menú de ajustes online conserva su propio flujo.

## Verificación

Se probó con renderizado a 1440 × 810 y 1024 × 768, con 26 comprobaciones correctas por resolución. La prueba de Zona rotatoria verificó cierre y cancelación del selector, persistencia de la selección, conservación de arma, munición, vida y equipo al continuar, y aplicación de una primaria distinta y de Reserva táctica tras una baja y reaparición real. También se comprobó programar Arsenal original. La suite del arsenal pasó 162 comprobaciones. Capturas y registros en `Documents/GameDev/Prueba-UI-DoomOps`.
