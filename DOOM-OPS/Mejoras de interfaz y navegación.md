# Mejoras de interfaz y navegación

Implementadas en DoomOps a partir de [[Auditoría de interfaz fuera de clases]]. El editor y el selector de clases conservan su implementación. La revisión del juego es [9ba1638](https://github.com/MiguelUra/DoomOps/commit/9ba163811e70d2a1061c01071969a72daf342509).

## Multijugador

- La portada abre con foco en **Multijugador online**. **Volver** y **Esc** desde la pantalla inicial restauran ese foco. El pie queda visible cuando el formulario necesita desplazarse.
- Buscar partida pública, crear una sala y unirse por código tienen sus propios grupos. Los campos **Servidor** y **Código de invitación** tienen etiquetas visibles. La sala explica cuándo puede iniciar y confirma al copiar el código.
- La acción de salida indica si cancela una búsqueda, deja una votación o sale de una sala. El menú espera la confirmación del servicio y ofrece reintentar si falla. Al votar, el botón seleccionado conserva el foco durante las actualizaciones.
- Los ajustes en partida avisan que el juego sigue en curso. **Volver a Multijugador** pide confirmación. **Seguir jugando** recibe el primer foco y **Esc** vuelve a Ajustes con el foco en la acción de salida. Confirmar cierra la conexión y vuelve a Multijugador.
- Tab abre un marcador cuya altura se ajusta a la cantidad de jugadores. **Tú** identifica la fila propia y el cierre de ronda retira el reloj de partida para que quede visible el resultado.

[[Capturas/Mejoras UI/Entrada a Multijugador.png|Entrada a Multijugador]] · [[Capturas/Mejoras UI/Votación con foco.png|Votación]] · [[Capturas/Mejoras UI/Confirmación de salida.png|Confirmación de salida]]

## Portada, ajustes y HUD

- La portada identifica las partidas 6v6 contra bots. Las misiones presentan su objetivo y **Última baliza** tiene un selector de entrada.
- **Ajustes → Imagen e interfaz → Texto del HUD** se guarda por perfil y admite de 100 % a 150 %. **Resolución 3D** controla el renderizado de la escena de forma independiente.
- **F1** abre y cierra la ayuda de controles. El objetivo de equipo usa **Meta 50** o **Meta 90**. En el minimapa se distingue la flecha propia, el rombo de disparo, el círculo de impacto y el cuadro de UAV.
- Los resultados locales permiten **Esc** o **Volver al menú principal**. Cuando hay un punto de control, recibe el foco y el estilo principal.
- En el Campo de tiro, el resumen superior muestra configuración, aciertos y daño. Abajo se indican los atajos de práctica. **B** compara de serie con configurada desde el mismo punto y **X** borra resultados. El armero de práctica muestra capacidad y tiempo de apuntado primero y permite ampliar el resto.

[[Capturas/Mejoras UI/HUD y controles al 150.png|HUD al 150 %]] · [[Capturas/Mejoras UI/Punto de control.png|Punto de control destacado]] · [[Capturas/Mejoras UI/Armero del Campo de tiro.png|Armero del Campo de tiro]]

## Validación

- 144 comprobaciones de interfaz en Windows con Godot 4.7.2 Compatibility. Pasaron 48 en cada ventana de 960 × 540, 1024 × 768 y 1152 × 648. Incluyeron Tab, Enter, Esc y ratón, ajustes persistentes, límites del HUD al 150 %, pausa, resultados, misiones, Supervivencia, Exploración y Campo de tiro.
- Pasaron 41 comprobaciones adicionales de portada y práctica y 16 de Multijugador con una API local y viewport lógico de 760 × 520. Estas últimas cubrieron cancelación, votación, conservación del foco, respuesta HTTP fallida y recuperación de sesión.
- Una sala privada desde el menú normal permitió crear, unirse e iniciar con dos clientes y un servidor dedicado local. La ronda de Zona Rotatoria en Estación Espacial terminó 90–0 a favor de Bravo en ambos clientes. Se comprobó la salida de la pausa al empezar, el regreso al terminar y el abandono confirmado en una sesión aparte.
- Pasaron las 177 comprobaciones de regresión del arsenal. La verificación online se realizó en local con teclado y ratón. Quedan fuera las pruebas con jugadores públicos, mando y el VPS de producción.
