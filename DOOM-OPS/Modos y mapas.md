# Modos y mapas

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

## Modos offline

| Modo | Reglas y recorrido |
|---|---|
| Duelo por equipos | Santa Jacinta, Zona Colonial o Estación Espacial. Jugador y cinco bots de Alfa contra seis bots de Bravo. 50 bajas o ventaja al acabar 8 minutos. Reaparición protegida y fuego amigo desactivado. |
| Zona rotatoria | 6v6 en Santa Jacinta, Zona Colonial o Estación Espacial. El objetivo cambia cada 42 s. En Santa Jacinta rota Mercado → Plaza → Calle Alta. En Zona Colonial rota Paseo del Conde → Plaza de los Arcos → Parque de los Laureles. En Estación Espacial rota Hangar → Núcleo → Observatorio. Un equipo solo dentro gana 1 punto por segundo. En disputa se detiene la puntuación. Meta de 90 puntos o ventaja al cerrar 8 min. El HUD muestra dirección, distancia y tiempo de la zona. |
| [[Todos contra todos]] | Santa Jacinta, Zona Colonial o Estación Espacial. Cada participante compite contra los otros 11. Meta de 30 bajas o primer puesto al cerrar 8 minutos. Empate si se iguala el primer puesto. |
| Última baliza | Misión en Santa Jacinta. Entrada por Mercado o Calle Alta, repetidor en la ruta elegida, baliza en Plaza y extracción al norte. La recuperación de la baliza fija el punto de control. |
| Corte de señal | Misión en Instalación. Terminal en Sala B, módulo en Ala CQB y extracción en Central. Tomar el módulo habilita el punto de control. |
| Supervivencia | Oleadas con apariciones que buscan distancia y cobertura. El soldado mantiene distancia, y el corredor advierte su embestida con sonido. |
| Campo de tiro | Blancos nominales de 4, 10, 20 y 35 m, marcas de impacto, tiros acertados y daño. Permite comparar clases y accesorios de forma temporal. |
| Explorar Santa Jacinta | Recorrido sin enemigos desde el menú principal. |

## Santa Jacinta

Pueblo ficticio de 68 × 76 m con tres carriles y cruces al norte, junto a la plaza y al sur.

- **Mercado, oeste.** Puestos y toldos con recorridos cortos y rutas de giro.
- **Plaza, centro.** Fuente y muros bajos que cortan las líneas rectas.
- **Calle Alta, este.** Fachadas, pasos abiertos y coberturas alternadas.
- **Casa Coral y Botica.** Dos interiores transitables en lados opuestos de la plaza. Casa Coral está al suroeste, entre el Mercado y el centro. La Botica está al noreste, entre el centro y Calle Alta. Ambas tienen dos entradas abiertas. Casa Verde queda cerrada.

El duelo y Zona rotatoria comparten los bots y los niveles Fácil, Normal y Difícil. Los bots seleccionan objetivos según distancia y visibilidad, flanquean por carriles laterales y buscan cobertura al quedar con poca vida. En Zona rotatoria ajustan su destino al objetivo activo.

El selector local de reaparición usa los 12 puntos base y 8 alternativas. Penaliza puntos ocupados, visibles para rivales, demasiado cerca de un enemigo o usados hace poco. Favorece cobertura y cercanía a aliados. El resumen registra la mediana de tiempo hasta el primer daño por vida con impacto.

### Primera prueba de toldos e interiores

Se corrigieron los dos toldos rayados de Mercado (Isla1 e Isla2). Cada franja solapaba a la siguiente unos 7 cm en el mismo plano. Las franjas ahora encajan borde con borde y la lona queda separada de la parte superior del puesto.

En la primera versión, Casa Coral y Casa Verde tenían paredes con colisión, marcos abiertos, piso, cielo raso, frontones y mobiliario lateral. Los dos muretes de la plaza que interferían con sus entradas se movieron 2,3 m hacia el sur para liberar el paso. Se regeneraron la malla de navegación y las sombras precalculadas de Santa Jacinta.

Godot 4.7.2 verificó el recorrido completo del jugador por las dos casas, paredes que bloquean la línea de visión y rutas navegables de 14 m a través de cada casa. Se comprobó la geometría de ambos toldos y se capturaron desde arriba. La prueba de arranque de Zona rotatoria cargó Santa Jacinta y simuló 1 200 fotogramas. Evidencia en `Documents/GameDev/Prueba-Santa-Jacinta-Casas-2026-11-28`.

### Interiores en lados opuestos y revisión de superficies

Casa Coral conserva su paso al suroeste. Casa Verde recuperó las fachadas cerradas y su colisión original. El murete movido para su acceso volvió a su posición inicial. La Botica abrió dos accesos al noreste con un interior transitable. Se regeneraron las sombras y la navegación. Ambas rutas a través de las casas se verificaron en Godot, junto con el bloqueo de Casa Verde por ambos lados y el arranque de Zona rotatoria.

Se corrigieron la inclinación y el solape de los faldones en los ocho tejados de dos aguas. La cumbrera cubre ahora la unión entre faldones. También se corrigieron superficies coincidentes en marcos, umbrales y la cruz del campanario. Se separó el puesto de Calle Alta del patio de la Tienda. El análisis geométrico de las mallas de caja registró 182 coincidencias o separaciones menores de 4 mm antes y 65 después. Las restantes corresponden a caras inferiores por debajo del piso o encerradas por otra geometría. Se verificó que los toldos del mercado mantienen el encaje entre franjas.

Evidencia en `Documents/GameDev/Prueba-Santa-Jacinta-Casas-2026-11-28`. El registro `recorrido-redistribucion-visual.log` incluye recorridos y pruebas de los ocho tejados. Las capturas `Botica-redistribucion.png` y `Tejados-redistribucion.png` documentan el resultado.

## Zona Colonial

Mapa de 90 × 106 m para ambos modos locales 6v6. Se selecciona arriba de los botones de partida en `Mapa 6v6`. Los cruces norte, centro y sur y cuatro interiores transitables conectan tres carriles. El Parque de los Laureles añade jardineras, bancos, fuente y accesos múltiples. Su paseo conserva un tramo largo para AR y francotirador. Las dos casas, el museo y el bar tienen espacios distintos para escopeta y SMG. El paseo oeste mantiene la terraza de 2,1 m.

Verificación de selección, rutas y reapariciones en [[Guia de Mapas Construidos]].

## Estación Espacial

Mapa interior de 74 × 88 m con tres carriles, cuatro módulos transitables y una pasarela de 2,3 m. Se juega desde el selector de Partidas 6v6. La construcción y las pruebas están en [[Guia de Mapas Construidos#Estación Espacial]].

## Instalación y Campo de tiro

**Instalación** tiene cuatro zonas: Hall con escalera, Pasillo de emergencia, Sala B y Ala CQB con pasarela. Es el mapa de Corte de señal y un banco de pruebas para líneas de visión largas y espacios interiores.

**Campo de tiro** es una escena propia. `C` rota el arsenal y las clases guardadas, `E` cambia el accesorio del arma activa y `X` limpia las marcas y estadísticas. Cambiar de arma o accesorio reinicia el recuento de la prueba. Las pruebas no sobrescriben las clases guardadas.

## Escenas editables

- `scenes/pueblo.tscn` contiene `Apariciones/Combate`, `Apariciones/Reaparicion`, `ZonasRotatorias`, `OperacionOeste` y `OperacionEste`.
- `scenes/colonial.tscn` contiene los carriles, edificios, terrazas, apariciones, zonas y rutas de bots de Zona Colonial.
- `scenes/level.tscn` contiene Instalación y los marcadores de `Operacion`.
- `scenes/range.tscn` contiene la galería y los marcadores de `Blancos`.

Referencia técnica de escenas, geometría y sistemas de nivel en [[Guia de Mapas Construidos]].
