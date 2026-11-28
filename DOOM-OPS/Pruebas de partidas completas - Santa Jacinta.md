---
fecha: 2026-11-27
estado: dos rondas completadas
---

# Pruebas de partidas completas en Santa Jacinta

[[DOOM-OPS/Plan de desarrollo|Plan de desarrollo]] · [[DOOM-OPS/Pruebas y próximos pasos|Pruebas y próximos pasos]] · [[DOOM-OPS/Mediciones de juego Santa Jacinta 2026-11-27/Reproducción|Datos y reproducción]]

## Resultados en Normal

| Modo | Marcador Alfa–Bravo | Tiempo de juego | Oeste · Centro · Este | Reapariciones con línea de visión |
|---|---:|---:|---:|---:|
| Duelo 6v6 | 50–11 | 1 min 37,5 s | 24,7 % · 46,1 % · 29,1 % | 0 de 57 |
| Zona rotatoria | 90–0 | 1 min 45,4 s | 33,2 % · 42,8 % · 23,9 % | 0 de 46 |

Los dos modos finalizaron por su límite de puntuación. Se observaron bots en los tres carriles. El centro fue el sector con más observaciones en la franja central del mapa. El criterio de atasco no detectó episodios sostenidos en estas rondas. Los tres puntos de reaparición más usados sumaron 23 de 57 en Duelo y 29 de 46 en Zona, todos en el lado inicial de Bravo (Z negativa).

En Zona se activaron Mercado, Plaza y Calle Alta, en ese orden. Alfa llegó a los tres objetivos y Bravo no registró presencia dentro de ellos en los muestreos. Ninguna zona se registró en disputa. El piloto automatizado alcanzó 34 bajas en Duelo y 35 en Zona, sin morir en ninguna ronda. El primer daño tras la aparición inicial se registró a los 6,57 s en Duelo y a los 6,23 s en Zona. Por tanto, las 103 reapariciones documentadas pertenecen a bots y queda pendiente observar la exposición y el tiempo hasta el primer daño después de una reaparición del jugador.

## Método y límites

Godot 4.7.2 y dificultad Normal. Una ronda por modo, cada una con once bots y una M4A1 para el jugador Alfa. Un guion externo dirigió al jugador por rutas del mapa mediante las acciones habituales de movimiento, apuntado, disparo y recarga. Ajustó la cámara mediante la rutina de giro del jugador y seleccionó automáticamente rivales visibles. La simulación usó paso fijo con renderizado desactivado y llegó al final con las reglas normales de puntuación. La semilla del generador se fijó a 27112026. El diagnóstico actualizó la documentación.

- **Carriles.** Porcentaje de muestras de bots vivos con Z entre −18 y 18 metros. Los sectores oeste, centro y este se delimitaron por X = −13 y X = 13 metros. Se midió ocupación, por lo que un bot que permanece en un sector aporta varias muestras.
- **Atasco.** Avance horizontal inferior a 0,6 m/s durante al menos 3 s, con objetivo a más de 3 m y conducta de desplazamiento o sin línea de visión al rival. Las posiciones se tomaron cada 0,25 s de juego.
- **Exposición.** Rayo de visión entre enemigo vivo y punto de reaparición, limitado a 54 m, con la misma máscara de geometría que el selector de reapariciones. El recuento excluye las apariciones del inicio.

La puntería automatizada favoreció a Alfa y limita la lectura de equilibrio, presión sobre el jugador y potencial de acampada en multijugador. En especial, el 90–0 justifica verificar si Bravo sigue sin disputar los objetivos cuando Alfa recibe menos ayuda.

## Próxima decisión pendiente de visto bueno

Repetir Zona rotatoria en Normal con dos semillas y un piloto que se mueva con su equipo y solo responda al fuego, limitando su influencia en el marcador. Comparar la primera llegada de cada equipo a Mercado, Plaza y Calle Alta, el tiempo de disputa y las reapariciones del jugador que se produzcan. Si Bravo vuelve a quedarse fuera con bajas más parejas, revisar sus rutas hacia los objetivos y las distancias desde sus apariciones antes de proponer cambios.
