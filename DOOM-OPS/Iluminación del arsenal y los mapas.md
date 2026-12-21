# Iluminación del arsenal y los mapas

## Qué se corrigió

Godot dibuja el arma, sus accesorios y las manos con una cámara de primera persona que comparte el mundo y las luces del mapa. En Compatibility, el shader interpretaba los colores lineales de vértice de la M4A1, el SVD, la Vértice y varios accesorios como sRGB. Eso oscurecía sus acabados. Además, la máscara de sombras atenuaba demasiado el aporte base del arma. El shader convierte el color según el renderizador y conserva el canal alfa que identifica los acabados.

- **Santa Jacinta y Zona Colonial.** Una luz direccional tenue afecta armas y manos y sigue la dirección que define el horneado de sombras. Los materiales del escenario conservan su sombreado plano. El arma lee la máscara del suelo con una intensidad de 0,26.
- **Instalación.** La intensidad de la máscara para el arma queda en 0,16. El ajuste del sombreado de los materiales permite leer el techo y mantiene la ambientación industrial.
- **Campo de tiro.** Las seis luminarias emiten luz de corto alcance sin sombras dinámicas. El piso, las paredes y el techo reciben luz. Las marcas y tiras conservan su acabado luminoso. El campo no usa máscara de sombras precalculada.
- **Estación Espacial.** Se mantiene la dirección artística de las luces por sector. Los acabados de la primera persona reciben la corrección del shader.
- **Granadas.** La granada equipada toma la sombra en la cámara. Al lanzarla, su propia posición determina qué parte de la máscara del mapa afecta al modelo.

## Modelos que se incorporen

Exporta `COLOR_0` en espacio lineal para modelos y accesorios nuevos. Reserva el alfa de vértice para la categoría de acabado. El shader convierte el RGB para Compatibility y respeta las texturas de atlas importadas como color. MP5, cuchillo, granadas y piezas generadas en Godot conservan la ruta para los colores sRGB de sus fuentes. Revisa el material del cuerpo, cargador, pieza móvil y accesorios para que cada malla use la ruta de su propia fuente.

## Verificación en Godot 4.7.2 Compatibility

Se capturaron las 13 armas de primera persona en sol y sombra en Santa Jacinta y se revisaron los cinco escenarios. Se probaron el apuntado, la recarga y accesorios, el cambio de dirección y la transición al Campo de tiro. La prueba visual comprobó las capas, la transparencia, la diferencia de luz, la respuesta del SVD a una luz local y el retiro de la máscara en el Campo de tiro. Pasó 11 de 11 comprobaciones. La regresión del arsenal pasó sus 174 comprobaciones también en una copia recién importada desde Git.

| Arma en sombra de Santa Jacinta | Píxeles casi negros antes | Después |
|---|---:|---:|
| M4A1 | 89,9 % | 0,0 % |
| Vértice | 90,2 % | 0,7 % |
| SVD | 50,9 % | 5,0 % |

Se consideran casi negros los píxeles opacos del arma con luminancia de pantalla inferior a 0,04 en una escala de 0 a 1. Se excluyeron las manos de la medición. La M4A1 se mantuvo más oscura a la sombra, con una luminancia media de 0,244 frente a 0,346 al sol.

| Escena | Antes | Después |
|---|---|---|
| Santa Jacinta, M4A1 en sombra | [[Iluminación - evidencia/M4A1 sombra antes.png\|Ver captura]] | [[Iluminación - evidencia/M4A1 sombra después.png\|Ver captura]] |
| Santa Jacinta, Vértice en sombra | [[Iluminación - evidencia/Vértice sombra antes.png\|Ver captura]] | [[Iluminación - evidencia/Vértice sombra después.png\|Ver captura]] |
| Campo de tiro | [[Iluminación - evidencia/Campo de tiro antes.png\|Ver captura]] | [[Iluminación - evidencia/Campo de tiro después.png\|Ver captura]] |

El pase visual se realizó en Windows con una AMD Radeon RX 6700 XT. Los resultados corresponden al renderizador configurado en el proyecto, GL Compatibility.

Código y recursos del juego en el commit [`66370bc`](https://github.com/MiguelUra/DoomOps/commit/66370bcc826d7a0b2384461524afc0f191885a1b).
