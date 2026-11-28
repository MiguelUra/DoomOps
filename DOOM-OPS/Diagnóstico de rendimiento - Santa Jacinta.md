---
fecha: 2026-11-27
estado: diagnóstico completado
---

# Diagnóstico de rendimiento en Santa Jacinta

[[DOOM-OPS/Plan de desarrollo|Plan de desarrollo]] · [[DOOM-OPS/Pruebas y próximos pasos|Pruebas y próximos pasos]]

## Hallazgo

El pico reproducido de **312–342 ms** coincide con el primer disparo que impacta una superficie en una ronda con la aplicación cargada. En la comparación específica, el disparo al aire fue seguido por un fotograma de **34 ms** y el impacto posterior por uno de **322 ms**. El rayo central del disparo al aire no intersectó el mapa y el del segundo sí. En el perfil sin renderizado, la ronda cargada tuvo un máximo de **15,89 ms**.

Al bajar temporalmente la escala 3D del 75 % al 50 %, el pico persistió (342 ms en esa muestra). Las reapariciones controladas, en las dos muestras normales al 75 % con la aplicación cargada, tuvieron máximos cercanos de **24,57 y 29,43 ms**. La primera imagen de partida en frío registró entre 1,67 y 2,02 s en las pruebas gráficas, antes del primer disparo controlado. Se considera un problema de primera presentación aparte.

**Interpretación.** El primer impacto es el principal disparador reproducido del tirón de unos 330 ms. La evidencia apunta a la ruta de presentación del impacto. El código crea partículas y prepara la textura de la marca al usarse por primera vez. Falta separar el coste de partículas, textura y primera presentación del driver. La comparación sin renderizado no distingue el trabajo de CPU del driver del trabajo de GPU. Los datos tampoco certifican 60 FPS sostenidos.

## Método y mediciones

Godot 4.7.2, Compatibility/OpenGL, Intel Iris Pro, ventana de 1152 × 648, viewport lógico de 1600 × 900, VSync del proyecto y límite de prueba de 120 FPS. Duelo offline 6v6 en Normal, con 12 participantes y semilla fijada. Cada ejecución incluyó 7,2 s al entrar y otros 7,2 s después de reiniciar una ronda en el mismo proceso. El guion disparó dos veces y forzó una baja para observar la reaparición con la lógica real del juego. El escenario controlado no cubre una partida completa. Se usó tiempo de reloj entre fotogramas. Los monitores de CPU incluidos en el CSV son orientativos y pueden repetirse entre filas.

En la tabla, todas las columnas de tiempo están en ms. Los umbrales cuentan fotogramas estrictamente superiores a 33 y 50 ms.

| Perfil | Sesión | FPS medio | Mediana | p95 | p99 | Máximo | >33 | >50 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 75 % · piloto | Primera entrada | 39.8 | 12.18 | 24.26 | 403.51 | 1934.08 | 7 | 4 |
| 75 % · piloto | Ronda reiniciada | 77.1 | 11.56 | 20.14 | 26.66 | 312.57 | 1 | 1 |
| 75 % · repetición | Primera entrada | 46.4 | 10.81 | 24.66 | 115.60 | 1670.92 | 4 | 4 |
| 75 % · repetición | Ronda reiniciada | 69.1 | 13.16 | 23.32 | 30.13 | 316.27 | 4 | 1 |
| 50 % | Primera entrada | 38.2 | 12.59 | 26.17 | 455.81 | 1832.65 | 10 | 5 |
| 50 % | Ronda reiniciada | 66.3 | 13.98 | 24.69 | 28.71 | 341.83 | 1 | 1 |
| Sin renderizado | Primera entrada | 116.1 | 8.35 | 11.23 | 15.30 | 133.98 | 4 | 2 |
| Sin renderizado | Ronda reiniciada | 120.1 | 8.33 | 10.34 | 12.44 | 15.89 | 0 | 0 |
| 75 % · aire / impacto | Primera entrada | 35.4 | 14.25 | 32.33 | 400.81 | 2020.84 | 11 | 4 |
| 75 % · aire / impacto | Ronda reiniciada | 74.6 | 12.25 | 21.22 | 34.36 | 322.21 | 7 | 2 |

Los CSV por fase, registros y el guion temporal se conservan en la carpeta `Mediciones Santa Jacinta 2026-11-27` de DOOM-OPS. El piloto escribió las filas durante la toma; las repeticiones las guardaron en memoria y escribieron al terminar. La variante aire/impacto añadió el registro de la intersección del rayo.

## Contraste posterior

La comparación aprobada se completó. La comparación posterior reprodujo un tirón con partículas solas y con marca sola, y las partículas reprodujeron los picos más grandes de las variantes aisladas. Falta el control con impacto en la misma superficie y ambos efectos desactivados. Las seis ejecuciones, los guiones y la decisión propuesta están en [[DOOM-OPS/Diagnóstico del primer impacto - partículas y marca|Diagnóstico del primer impacto]].
