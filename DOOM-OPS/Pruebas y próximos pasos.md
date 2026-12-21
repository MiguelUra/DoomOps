# Pruebas y próximos pasos

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

## Resultados conocidos

| Prueba | Resultado |
|---|---|
| `--weapon-test` | Cero fallos reportados en la última revisión de armas. Incluye ranuras, munición, recargas y centrado de miras. |
| Retroceso en Campo de tiro | Se probaron las nueve armas de fuego desde la cadera y apuntando. En una ráfaga de M4A1 a 10 m, el segundo impacto subió unos 42 cm sin compensación. Las seis marcas volvieron a la misma altura con compensación simulada. Se aisló el retroceso desactivando la dispersión aleatoria solo para la prueba. |
| Zona rotatoria y bots | Se comprobó puntuación, disputa, rotación, reinicio, navegación hasta la zona y detección de flanqueos y retirada a cobertura en duelo local. |
| Reapariciones | Se comprobó que un punto ocupado deja de elegirse y que se registra el primer daño. |
| Última baliza | Se completaron ambas rutas y el reintento desde el punto de control. También se verificó el arranque de Corte de señal. |
| Campo de tiro | Un disparo resuelto por el juego registró acierto y marca. También se verificaron el cambio temporal de accesorio y la limpieza. |
| Mac y 60 FPS | Dos muestras cortas anteriores al último conjunto de cambios, con 12 participantes a 1152 × 648 y escala 75 %, dieron 93 y 114 FPS de media. Ambas incluyeron un fotograma cercano a 330 ms. Se necesita un nuevo perfil de juego real para localizar los picos. |
| Online por internet | Pendiente de validación de extremo a extremo en el estado actual. |

## Hitos implementados

1. Instalación editable, supervivencia, sprites enemigos, HUD, audio y combate de primera persona.
2. Santa Jacinta, duelo local 6v6, menú, clases persistentes, granadas, stamina y regeneración.
3. Arsenal de diez armas, accesorios visibles, ópticas, puños cúbicos con anclajes y recargas por arma.
4. Mejoras de navegación de bots y reaparición, Zona rotatoria, Campo de tiro y Última baliza.
5. Ajuste de recoil con subida del cañón, acumulación durante ráfagas y medición de impactos.

## Diagnóstico completado el 27 de noviembre

El primer impacto en superficie reprodujo el tirón de 312–342 ms. La prueba a escala 50 % también lo reprodujo. Consulta el [[DOOM-OPS/Diagnóstico de rendimiento - Santa Jacinta|Diagnóstico de rendimiento en Santa Jacinta]] para las métricas y los datos originales. La comparación posterior reprodujo un tirón con partículas solas y con marca sola, y las partículas reprodujeron los picos más grandes de las variantes aisladas. El seguimiento de rendimiento queda en pausa hasta comprobar si el tirón se reproduce en la computadora gamer. Consulta el [[DOOM-OPS/Diagnóstico del primer impacto - partículas y marca|contraste de partículas y marca]].

## Partidas completas en Normal

Se completaron las rondas de Santa Jacinta en Normal. El recuento registró bots en los tres carriles y 103 reapariciones de bots sin línea de visión enemiga en el punto de aparición. En Zona rotatoria, Alfa ganó 90–0 con un piloto automatizado que aportó 35 bajas. **Siguiente propuesta pendiente de visto bueno.** Repetir Zona con un piloto de apoyo y dos semillas para determinar si Bravo disputa los objetivos cuando disminuye esa ventaja. [[DOOM-OPS/Pruebas de partidas completas - Santa Jacinta|Informe de las dos rondas]].

## Prioridades pendientes

El [[DOOM-OPS/Plan de desarrollo|plan de desarrollo vigente]] contiene el orden propuesto, las alternativas y el flujo de aprobación. Las tareas siguientes están pendientes de visto bueno.

1. Con visto bueno, repetir Zona rotatoria en Normal con apoyo limitado del jugador y dos semillas. Medir llegada de ambos equipos a cada una de las zonas, disputas y reapariciones del jugador.
2. Incorporar **Crear sala** y **Unirse por IP** al menú. Verificar sesiones privadas y errores de conexión antes de incorporar equipos y clases al online.
3. Evaluar servidor dedicado y medir consumo en el VPS cuando exista una compilación de servidor.

El [[DOOM-OPS/Referencias/Plan original del proyecto|plan original]] conserva el contexto y las decisiones iniciales.

## Actualización del 28 de noviembre

Se completó la repetición de Zona rotatoria, se retomó el diagnóstico del primer impacto en Windows y se implementó el primer paquete de armas. Consulta [[Paquete 1 del arsenal]] para los resultados de cadencia, Campo de tiro y Zona rotatoria.
