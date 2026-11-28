# Modos y mapas

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

## Modos offline

| Modo | Reglas y recorrido |
|---|---|
| Duelo por equipos | Santa Jacinta. Jugador y cinco bots de Alfa contra seis bots de Bravo. 50 bajas o ventaja al acabar 8 minutos. Reaparición protegida y fuego amigo desactivado. |
| Zona rotatoria | 6v6 en Santa Jacinta. Mercado → Plaza → Calle Alta cada 42 s. Un equipo solo dentro gana 1 punto por segundo. En disputa se detiene la puntuación. Meta de 90 puntos o ventaja al cerrar 8 min. El HUD muestra dirección, distancia y tiempo de la zona. |
| Última baliza | Misión en Santa Jacinta. Entrada por Mercado o Calle Alta, repetidor en la ruta elegida, baliza en Plaza y extracción al norte. La recuperación de la baliza fija el punto de control. |
| Corte de señal | Misión en Instalación. Terminal en Sala B, módulo en Ala CQB y extracción en Central. Tomar el módulo habilita el punto de control. |
| Supervivencia | Oleadas con apariciones que buscan distancia y cobertura. El soldado mantiene distancia, y el corredor advierte su embestida con sonido. |
| Campo de tiro | Blancos nominales de 10, 20 y 35 m, marcas de impacto, tiros acertados y daño. Permite comparar clases y accesorios de forma temporal. |
| Explorar Santa Jacinta | Recorrido sin enemigos desde el menú principal. |

## Santa Jacinta

Pueblo ficticio de 68 × 76 m con tres carriles y cruces al norte, junto a la plaza y al sur.

- **Mercado, oeste.** Puestos y toldos con recorridos cortos y rutas de giro.
- **Plaza, centro.** Fuente y muros bajos que cortan las líneas rectas.
- **Calle Alta, este.** Fachadas, pasos abiertos y coberturas alternadas.

El duelo y Zona rotatoria comparten los bots y los niveles Fácil, Normal y Difícil. Los bots seleccionan objetivos según distancia y visibilidad, flanquean por carriles laterales y buscan cobertura al quedar con poca vida. En Zona rotatoria ajustan su destino al objetivo activo.

El selector local de reaparición usa los 12 puntos base y 8 alternativas. Penaliza puntos ocupados, visibles para rivales, demasiado cerca de un enemigo o usados hace poco. Favorece cobertura y cercanía a aliados. El resumen registra la mediana de tiempo hasta el primer daño por vida con impacto.

## Instalación y Campo de tiro

**Instalación** tiene cuatro zonas: Hall con escalera, Pasillo de emergencia, Sala B y Ala CQB con pasarela. Es el mapa de Corte de señal y un banco de pruebas para líneas de visión largas y espacios interiores.

**Campo de tiro** es una escena propia. `C` rota el arsenal y las clases guardadas, `E` cambia el accesorio del arma activa y `X` limpia las marcas y estadísticas. Las pruebas no sobrescriben las clases guardadas.

## Escenas editables

- `scenes/pueblo.tscn` contiene `Apariciones/Combate`, `Apariciones/Reaparicion`, `ZonasRotatorias`, `OperacionOeste` y `OperacionEste`.
- `scenes/level.tscn` contiene Instalación y los marcadores de `Operacion`.
- `scenes/range.tscn` contiene la galería y los marcadores de `Blancos`.
