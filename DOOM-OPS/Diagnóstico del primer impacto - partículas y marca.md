---
fecha: 2026-11-27
estado: seguimiento en pausa
---

# Diagnóstico del primer impacto en Santa Jacinta

[[DOOM-OPS/Diagnóstico de rendimiento - Santa Jacinta|Diagnóstico inicial]] · [[DOOM-OPS/Plan de desarrollo|Plan de desarrollo]] · [[DOOM-OPS/Mediciones impacto Santa Jacinta 2026-11-27/Reproducción|Datos y reproducción]]

## Resultado

El primer impacto produjo un pico inmediato en las seis tomas. El efecto completo dio **561–584 ms**, las partículas solas **553–586 ms** y la marca sola **319–345 ms**. El pico cayó en el primer intervalo de fotograma después de disparar en las seis tomas. El segundo impacto y la reaparición quedaron entre **11 y 14 ms** en sus ventanas de observación.

La llamada síncrona del primer disparo tomó entre **1,70 y 5,14 ms**. El tiempo restante transcurrió entre fotogramas. Estas mediciones no identifican el coste individual del driver, la GPU ni el resto del ciclo del fotograma. Las dos variantes aisladas conservan el destello, el casquillo, el sonido y el resto del disparo. Falta un control contemporáneo con el mismo impacto y ambos efectos desactivados para atribuirles el pico. Los 312–342 ms del estudio previo corresponden a un protocolo distinto y se conservan en su nota original.

## Método

Se ejecutaron seis procesos gráficos de Godot 4.7.2 en la Mac Intel Iris Pro, con Compatibility/OpenGL, escala 3D al 75 %, ventana de 1152 × 648, VSync activo y tope de 120 FPS. Cada proceso entró en Duelo offline 6v6 en dificultad Normal. Se dejó cargar la primera ronda durante cuatro segundos y se reinició. En la ronda de prueba se disparó dos veces con la M4A1 contra geometría estática con dispersión temporalmente en cero. Después se forzó una baja que usó la lógica habitual de reaparición. En cada toma, los registros verificaron las ramas de efectos que se ejecutaron.

Las tablas muestran ms. Cada máximo de impacto incluye los intervalos iniciados desde el disparo hasta 100 ms después. La ventana de reaparición incluye además el intervalo que termina al detectarla. La mediana previa excluye el primer intervalo de la ronda y el fotograma que dispara. Prueba corta centrada en el primer uso de los efectos. La meta de 60 FPS sostenidos requiere medir una partida completa.

| Variante | Primer impacto | Segundo impacto | Reaparición | Llamada del primer disparo | Mediana previa |
|---|---:|---:|---:|---:|---:|
| full1 | 583,91 | 12,03 | 12,27 | 5,14 | 7,67 |
| full2 | 561,37 | 12,24 | 13,12 | 2,29 | 8,18 |
| particles1 | 586,15 | 12,28 | 11,11 | 1,70 | 7,06 |
| particles2 | 552,59 | 12,18 | 11,92 | 1,73 | 7,42 |
| mark1 | 319,41 | 13,02 | 11,73 | 1,77 | 7,23 |
| mark2 | 345,19 | 12,80 | 11,69 | 1,90 | 8,18 |

`full` habilita ambos efectos, `particles` habilita solo partículas y `mark` habilita solo la marca. Las funciones de referencia están en `scripts/weapon.gd` (disparo en la línea 456, composición del impacto en la 607, partículas en la 638 y textura en la 673). Las variantes se ejecutaron desde guiones externos y esta fase actualizó la documentación.

## Seguimiento en pausa

**Rendimiento en pausa.** El 27 de noviembre de 2026 el usuario decidió retomar el diagnóstico del primer impacto solo si el tirón también se reproduce en su computadora gamer.

### Propuesta archivada

Propuesta de diagnóstico. Intercalar dos tomas de referencia del efecto completo con otras dos que omitan temporalmente partículas y marca al impactar en la misma superficie. Mantener la M4A1, la escala 3D y la lógica del disparo y de reaparición. Si el pico se acerca a los tiempos de los impactos siguientes al desactivar ambos efectos, probar después con otra aprobación un precalentamiento gráfico y medir cuánto añade a la carga. Si el pico sigue siendo comparable, investigar primero el trabajo común del disparo. Un resultado intermedio justificaría medir las contribuciones por separado.

El precalentamiento directo podría trasladar la espera al inicio de la ronda. El control permite determinar si vale la pena asumir ese coste antes de cambiar el juego.
