# Guia de Mapas Construidos

Revisión del proyecto local del 13 de diciembre de 2026. Véase [[Modos y mapas]] para las reglas y el historial de pruebas.

DoomOps carga cinco escenas editables de Godot. La arquitectura está compuesta en sus archivos `.tscn` con nodos y recursos de Godot. El juego instancia una escena completa y añade los elementos correspondientes al modo, como bots, objetivos o blancos. Los cinco mapas se pueden abrir de forma individual en el editor.

| Mapa | Escena | Identificador | Uso |
| --- | --- | --- | --- |
| Santa Jacinta | `scenes/pueblo.tscn` | `pueblo` | Duelo por equipos, Zona rotatoria, Última baliza, exploración y opción del multijugador. |
| Zona Colonial | `scenes/colonial.tscn` | `colonial` | Duelo 6v6 y Zona rotatoria. |
| Estación Espacial | `scenes/orbital.tscn` | `orbital` | Duelo 6v6 y Zona rotatoria locales. |
| Instalación | `scenes/level.tscn` | `base` | Corte de señal, Supervivencia y opción del multijugador. |
| Campo de tiro | `scenes/range.tscn` | `range` | Galería de pruebas para armas, clases y accesorios. |

## Santa Jacinta

Pueblo de 68 × 76 m de superficie base, con tres carriles comunicados por cruces. El Mercado al oeste aporta toldos, puestos y giros cortos. La Plaza central tiene una fuente y muretes que cortan las líneas de visión. Calle Alta al este alterna fachadas, coberturas y pasos abiertos. Casa Coral es transitable al suroeste y la Botica al noreste. Cada una tiene dos accesos abiertos. Casa Verde es cerrada.

La escena organiza las piezas en `Terreno`, `Manzanas`, `Mercado`, `CalleAlta`, `Plaza` y `Patios`. Las fachadas, tejados, toldos, lomas, letreros y detalles son nodos editables. Se usan mallas primitivas y formas de colisión, con materiales de adoquín, cal y teja y el shader `flat_level.gdshader`. Una misma fachada puede combinar piezas decorativas y colisiones más simples para el recorrido.

`Apariciones/Combate` contiene 12 puntos y `Apariciones/Reaparicion`, ocho alternativas. En los modos locales por equipos se penalizan puntos ocupados, expuestos o recientemente usados, y se considera la posición de aliados y rivales. `ZonasRotatorias` guarda los tres centros que el modo activa en orden Mercado, Plaza y Calle Alta. `OperacionOeste` y `OperacionEste` son dos conjuntos de marcadores de Última baliza para entrar por Mercado o Calle Alta. Ambas rutas llegan a la Plaza y a la extracción al norte.

## Zona Colonial

### Encargo y referencias

Mapa para **Duelo 6v6** y **Zona rotatoria**, de **90 × 106 m**, con tres carriles y complejidad media. Los exteriores ofrecen distancias medias y largas para fusiles de asalto y francotiradores. Las esquinas, puertas e interiores crean puntos para escopetas y subfusiles. El trazado ofrece cobertura para cambiar de carril y una posición elevada accesible desde dos extremos.

Para definir la distribución se revisó la vista satelital de la Ciudad Colonial de Santo Domingo. Se tomaron como referencias la cuadrícula, los cruces y la alternancia entre calles estrechas y plazas abiertas. Las fotos de El Conde y Las Damas guiaron el adoquín, el estuco de colores, los balcones y las contraventanas. Plaza de España aportó la referencia para la arcada de piedra. El trazado del juego adapta esos elementos a las distancias y rutas del 6v6. [Vista satelital en Google Maps](https://www.google.com/maps/@18.4745,-69.8857,17z/data=!3m1!1e3) · [Ciudad Colonial en UNESCO](https://whc.unesco.org/en/list/526/) · [Calle El Conde](https://commons.wikimedia.org/wiki/Category:Calle_El_Conde) · [Calle Las Damas](https://commons.wikimedia.org/wiki/File:Calle_las_Damas,_Santo_Domingo,_Zona_Colonial.jpg) · [Plaza de España](https://commons.wikimedia.org/wiki/File:Plaza_Espa%C3%B1a_CCSD_RD_02_2017_1991.jpg)

La revisión del lateral este tomó los árboles de sombra, bancos y caminos de Parque Duarte y Parque Colón. El diseño del Parque de los Laureles combina esas referencias con una plazoleta propia, una fuente octogonal, parterres y accesos entre jardineras. [Recorrido del Ministerio de Relaciones Exteriores](https://mirex.gob.do/wp-content/uploads/2024/01/Un-Paseo-por-la-Ciudad-Colonial.pdf#page=32) · [Parque Colón](https://es.godominicanrepublic.com/que-hacer/parque-colon) · [Fotos de Parque Duarte](https://commons.wikimedia.org/wiki/Category:Parque_Duarte,_Santo_Domingo)

### Trazado y recorrido vigentes

| Sector | Construcción y juego |
| --- | --- |
| **Paseo del Conde · oeste** | Toldos, puestos, bancos, jardineras y coberturas bajas. La terraza sube **2,1 m** y se recorre desde ambos extremos. Los peldaños visibles cubren rampas continuas de colisión para el jugador y los bots. |
| **Plaza de los Arcos · centro** | Pórticos de piedra, pavimento enmarcado y muretes que interrumpen la visión a lo largo de la calle. Los cruces permiten pasar al museo, a las casas y al bar sin recorrer todo el mapa. |
| **Parque de los Laureles · este** | Laureles, bancos, farolas, parterres y una fuente centrada en su plazoleta. Los accesos norte y sur tienen carteles elevados sobre postes propios. El paseo junto a las fachadas conserva una línea de visión verificada de **61 m** y el parque ofrece caminos alrededor de la fuente. |

Los cruces exteriores del norte, centro y sur conectan los tres carriles. Los cuatro interiores permiten cambiar de carril a cubierto y tienen dos accesos cada uno.

| Edificio | Ubicación e interior |
| --- | --- |
| **Casa del Patio** | Noroeste, entre el paseo y la plaza. Patio abierto con palmera, galerías cubiertas y habitaciones laterales. Sus accesos desplazados permiten rodear las jardineras por distintas rutas. [[Zona Colonial - evidencia/zona-colonial-casa-del-patio.png\|Captura]] |
| **Bar del Son** | Suroeste, entre el paseo y la plaza. Barra de cedro con botellero, taburetes, pista de baile, sofás y escenario. El bajo del botellero es un armario sólido. [[Zona Colonial - evidencia/zona-colonial-bar-del-son.png\|Captura]] |
| **Museo de la Caliza** | Noreste, entre la plaza y el parque. Nave alta de piedra, dos galerías laterales, pedestales y piezas expuestas. Las puertas arqueadas comunican las salas. [[Zona Colonial - evidencia/zona-colonial-museo-de-la-caliza.png\|Captura]] |
| **Casa Añil** | Sureste, entre la plaza y el parque. Sala, comedor y cocina con mobiliario propio. Los muros dividen las habitaciones y dejan libre el arco de cada paso. [[Zona Colonial - evidencia/zona-colonial-casa-anil.png\|Captura]] |

![[Zona Colonial - evidencia/zona-colonial-vista-general.png|780]]

### Construcción e integración en Godot

La escena editable es `scenes/colonial.tscn` y su identificador es `colonial`. Se armó en Godot 4.7.2 mediante scripts de edición que construyeron los nodos, hornearon la navegación y guardaron un `PackedScene`. Los scripts de edición se usaron durante el desarrollo. La geometría que carga el juego está en la escena guardada y se puede editar desde Godot.

- **Árbol de la escena.** `ZonaColonial` es un `NavigationRegion3D`. Sus ramas son `Terreno`, `Manzanas`, `PaseoDelConde`, `PlazaDeLosArcos`, `ParqueDeLosLaureles`, `CrucesYEntradas`, `Apariciones`, `ZonasRotatorias` y `RutasCombate`. Las zonas, cruces y edificios se editaron por grupos.
- **Mallas y materiales.** El suelo, los muros, el mobiliario y buena parte de la decoración usan mallas primitivas con recursos reutilizados. Se usaron las texturas de adoquín, cal y teja de `scenes/pueblo_textures/` con `shaders/flat_level.gdshader` y variantes de color. Se agruparon adornos repetidos por material, entre ellos ventanas, faroles, follaje y botellas.
- **Colisiones.** Los cuerpos estáticos bloquean en la capa 1. La mampostería encima de los portales usa mallas curvas con colisión de triángulos. Las jambas y los muros usan formas de caja. Los muebles combinan formas ajustadas a sus piezas para mantener libres los huecos de paso.
- **Navegación.** El horneado usa colisiones de la capa 1, celdas de **0,20 m** en planta y **0,10 m** en altura, agente de **1,80 m** de alto y **0,60 m** de radio, subida máxima de **0,20 m** y pendiente máxima de **42°**. La versión revisada guarda **1 307 polígonos** navegables. El minimapa proyecta esos polígonos al plano XZ en una sola malla 2D.
Consulta [[Iluminación del arsenal y los mapas]] para ver la dirección de luz de las armas, el sombreado de Instalación y las seis luminarias del Campo de tiro.

- **Sombras.** `tools/bake_shadows.gd` proyecta formas de caja sobre una máscara de **768 × 768 px**. `scripts/map_lighting.gd` carga `scenes/colonial_ground_shadows.res` y la aplica al shader. Las copas de árboles del parque usan formas auxiliares de proyección desactivadas para la física del juego.
- **Apariciones y bots.** `Apariciones/Jugador` fija la posición de exploración. `Apariciones/Combate` contiene seis puntos iniciales por extremo y `Apariciones/Reaparicion` guarda ocho alternativas. `RutasCombate/Alfa` y `RutasCombate/Bravo` guardan tres destinos iniciales por equipo, uno por carril. Las pantallas de los extremos bloquean la vista recta desde las doce apariciones iniciales.
- **Selector y modos.** `scripts/main.gd` registra la escena y la pasa a la lógica compartida en `scripts/team_match.gd`. El selector del menú envía el mapa elegido y el reinicio conserva ese mapa. Duelo termina al llegar a **50 bajas** o a **8 minutos**. Zona rotatoria pasa por **Paseo del Conde → Plaza de los Arcos → Parque de los Laureles** cada **42 s** y termina al llegar a **90 puntos** o a **8 minutos**. `scripts/rotating_zone.gd` lee el metadato `nombre` de cada marcador. El parque usa una zona de **6 m** de radio centrada sobre la fuente, con suelo transitable alrededor de la pila.

### Revisiones de diseño

1. **Primera versión.** Se construyeron los tres carriles, los cuatro edificios transitables, las pantallas de salida, dos terrazas laterales y los cruces. El este era la Calle de Piedra. Se conectaron el selector y los modos, se hornearon navegación y sombras y se agrupó el dibujo del minimapa en una malla 2D.
2. **Interiores y parque.** Se remodelaron los portales para que el hueco y la colisión siguieran el arco de piedra. Las cuatro plantas repetidas se sustituyeron por dos casas, un museo y un bar. El lateral este se convirtió en el Parque de los Laureles, con el objetivo de Zona rotatoria y las rutas de bots actualizados. Se conservó la geometría exterior del Paseo del Conde y su terraza.
3. **Fuente, carteles y mobiliario.** Se enmarcó la plazoleta y se alinearon la fuente y el centro de captura en **X = 36,65 m, Z = 0,55 m**. La copa de piedra y su colisión se integraron bajo el nodo de la fuente. Los carteles se colocaron en postes independientes en las entradas norte y sur. En el Bar del Son se cerró el bajo del botellero y se ajustaron las colisiones del armario, los costados y cada estante. También se revisaron encimeras, mesas, sofás, bancos, taburetes, macetas, pedestales, puestos y barandas. Se volvieron a hornear la navegación y las sombras.

[[Zona Colonial - evidencia/zona-colonial-plaza.png|Portal de Casa Añil]] · [[Zona Colonial - evidencia/zona-colonial-parque.png|Fuente y plazoleta]] · [[Zona Colonial - evidencia/zona-colonial-cartel-del-parque.png|Cartel del parque]] · [[Zona Colonial - evidencia/zona-colonial-estanteria-del-bar.png|Botellero del Bar del Son]]

### Verificación y resultados

Pruebas locales del **4 de diciembre de 2026** en Godot 4.7.2. Se comprobó la selección de ambos modos desde el menú y el reinicio en el mismo mapa. Pasaron las pruebas de las **20 apariciones**, los **tres cruces**, las rutas por los **cuatro interiores**, las colisiones de los **ocho portales** en ambos sentidos y el recorrido por la terraza oeste. En el parque se verificó el acceso a la captura por los cuatro lados y la separación de los postes respecto al mobiliario. La revisión física comprobó **152 formas activas de mobiliario** y **seis barridos** de la cápsula del jugador contra el botellero, tres a ras de suelo y tres a altura de salto.

| Versión | Duelo 6v6 | Zona rotatoria |
| --- | --- | --- |
| Primera versión | 36–50, 86 bajas, 3:06 | 39–90, 91 bajas, 3:05 |
| Interiores y parque | 34–50, 84 bajas, 3:07 | 0–90, 51 bajas, 1:53 |
| Fuente, carteles y colisiones | 35–50, 85 bajas, 3:05 | 0–90, 49 bajas, 1:54 |

Los marcadores están en orden Alfa–Bravo. Las duraciones se redondearon al segundo. Las seis partidas fueron automatizadas en dificultad Normal con el jugador inmóvil. Cada prueba de Zona rotatoria activó los tres objetivos. Se verificó que Santa Jacinta conserva su secuencia y que el Campo de tiro mantiene su minimapa rectangular. Queda pendiente probar con jugadores el equilibrio entre equipos, las coberturas, la selección de armas y las reapariciones. [[Zona Colonial - evidencia/pruebas-automatizadas.txt|Registro de las pruebas]]

### Abrir, probar y actualizar

En el juego, abre **Jugar → Mapa 6v6 → Zona Colonial** y selecciona el modo. Para iniciar desde la raíz del proyecto:

```sh
godot --path . -- --tdm --map=colonial
godot --path . -- --zone --map=colonial
godot --path . -- --explore --map=colonial
```

En el editor, abre `scenes/colonial.tscn`. Si cambias pisos, coberturas, portales o muebles sólidos, selecciona la raíz `ZonaColonial`, vuelve a hornear la navegación y guarda la escena. Si cambias elementos que proyectan sombras, regenera la máscara del mapa:

```sh
godot --headless --path . --script tools/bake_shadows.gd -- colonial
```

Vuelve a comprobar la colisión del prop modificado, los pasos vecinos, el minimapa y las rutas de bots. Si mueves una zona, valida que su círculo tenga superficie navegable y que el objetivo siga activándose en el orden previsto.

## Estación Espacial

Mapa interior de **74 × 88 m** para Duelo 6v6 y Zona rotatoria locales. La escena editable es `scenes/orbital.tscn` y su identificador es `orbital`. Se construyó en Godot 4.7.2. Usa la gravedad habitual del juego.

### Distribución y arquitectura

| Carril | Distribución |
| --- | --- |
| **Hangar · oeste** | Cápsula de servicio, módulos de carga y pasarela de **2,3 m** con dos rampas que permiten abordarla desde ambos lados. Las marcas ámbar señalan el sector. |
| **Núcleo · centro** | Reactor en el cruce principal. El cuerpo, su base y las consolas aportan cobertura, con espacio alrededor para cruzar o disputar la captura. |
| **Observatorio · este** | Ventanales sólidos frente a un planeta y un campo estelar decorativos. Consolas y cajones bajos dejan una línea de visión verificada de **56 m**. |

Tres cruces exteriores conectan los carriles en los extremos y el centro. Cuatro módulos amplían las posibilidades de rotación. **Taller** tiene una isla de herramientas y carga, **Soporte Vital** tiene bancales hidropónicos, **Control de Vuelo** tiene consolas y una mesa de navegación, y **Laboratorio** tiene tanques de muestras. Cada módulo tiene dos accesos y da una opción de combate cercano.

![[Estación Espacial - evidencia/estacion-espacial-vista-general.png|780]]

### Implementación

- `EstacionEspacial` es un `NavigationRegion3D` con **733 polígonos** horneados desde las colisiones de capa 1. La escena incluye `Casco`, `Orbita`, los tres carriles, `Modulos`, `CrucesYEntradas`, `Iluminacion` y los grupos de marcadores.
- Las mallas, los materiales y las luces están guardados en la escena. Las superficies usan placas metálicas reutilizadas. El planeta usa `shaders/orbital_planet.gdshader` y las estrellas usan una malla estática. La estación usa iluminación propia de ambiente y sector.
- `Apariciones/Combate` tiene 12 puntos iniciales, seis por extremo. `Apariciones/Reaparicion` tiene ocho alternativas. `RutasCombate/Alfa` y `RutasCombate/Bravo` tienen tres destinos iniciales por lado.
- La secuencia de captura es **Hangar → Núcleo → Observatorio**. Los objetivos conservan el radio de **6 m** y el intervalo de **42 s** del modo. Los ventanales bloquean el paso aunque se vea el espacio al otro lado.

En el menú abre **Partidas 6v6 → Mapa → Estación Espacial** y selecciona el modo. Para iniciar desde la raíz del proyecto:

```sh
godot --path . -- --tdm --map=orbital
godot --path . -- --zone --map=orbital
godot --path . -- --explore --map=orbital
```

### Verificación del 13 de diciembre de 2026

Se comprobó la selección de ambos modos, el reinicio en el mismo mapa, las **20 apariciones**, las rutas por los **tres cruces** y **cuatro módulos**, el navmesh del minimapa, los ventanales, las dos rampas y el orden de las zonas. La cápsula del jugador completó la pasarela de extremo a extremo. Zona Colonial siguió disponible desde el selector.

En Normal, con el jugador inmóvil, una partida automatizada de Duelo terminó 35–50 y otra de Zona rotatoria terminó 0–90. Se activaron los tres objetivos. Queda por validar el equilibrio con jugadores.

[[Estación Espacial - evidencia/estacion-espacial-observatorio.png|Observatorio]] · [[Estación Espacial - evidencia/estacion-espacial-nucleo.png|Núcleo]] · [[Estación Espacial - evidencia/estacion-espacial-hangar.png|Hangar]] · [[Estación Espacial - evidencia/pruebas-automatizadas.txt|Registro de pruebas]]

## Instalación

Es el mapa interior. `Central` contiene el hall y la escalera. El `PasilloEste` conecta con `SalaB`. `AlaCQB` incluye coberturas y una pasarela. La escena define muros, pisos, techos, puertas, colisiones y detalles por zona. Sus materiales reutilizan texturas de piso, muro, metal y charcos guardadas como `.res` en `scenes/level_textures`.

`scripts/level.gd` conserva el generador original de esta distribución. La versión que se juega se carga como `level.tscn`, donde están los cambios actuales y sus marcadores. `Operacion` fija terminal, módulo, extracción, control y posiciones de encuentro. El script de misión toma esos puntos y añade los elementos interactivos y enemigos por fase.

## Campo de tiro

Galería de 15 × 49 m de superficie de pista. `range.tscn` guarda piso, muros, techo, líneas, marcas visuales, punto inicial y cuatro marcadores de blancos. El script `shooting_range.gd` materializa los blancos al iniciar la práctica. Las etiquetas nominales son 4, 10, 20 y 35 m medidos desde el punto inicial y redondeados. El objeto de blanco registra impactos, perdigones y daño. Las pruebas de clases y accesorios se aplican temporalmente.

## Geometría, navegación, sombras y minimapa

- **Geometría y colisión.** Las mallas determinan lo visible. Las colisiones determinan qué bloquea al jugador y los rayos. Al abrir una puerta o casa se revisan ambas, junto con las coberturas y las líneas de visión.
- **Navegación.** Santa Jacinta, Instalación, Zona Colonial y Estación Espacial guardan una `NavigationMesh` en su nodo raíz `NavigationRegion3D`. Las cuatro escenas usan geometría de colisión de capa 1 para el horneado. Los bots consultan rutas con `NavigationServer3D`. El Campo de tiro carece de malla de navegación.
- **Sombras.** `tools/bake_shadows.gd` proyecta las colisiones de caja sobre máscaras de suelo de 768 × 768 píxeles para Santa Jacinta, Instalación y Zona Colonial. `map_lighting.gd` carga las máscaras `.res`, las aplica al shader del mapa y también puede añadir sombras de contacto a actores. Esto es independiente del horneado de navegación. El Campo de tiro usa sus materiales de galería y el cargador omite ese pase de sombras.
- **Minimapa.** Proyecta los polígonos navegables al plano XZ en una sola malla 2D y muestra un recorte centrado en el jugador. En Campo de tiro, donde no hay malla de navegación, usa un rectángulo. Los disparos detectados aparecen como contactos temporales.

### Cómo se activa una escena

`scripts/main.gd` resuelve el identificador del mapa, instancia el `PackedScene`, lee `Apariciones/Jugador` y `Apariciones/Combate`, configura el ambiente y entrega el nivel al minimapa. El modo añade su lógica a esa escena. Por eso una misma versión de Santa Jacinta sirve para el duelo, las zonas y la misión, con objetivos distintos.

### Qué se revisa tras editar

1. Guardar la escena en el editor y comprobar que mallas y colisiones dejan los mismos pasos previstos.
2. Si cambian pisos, coberturas o accesos de Santa Jacinta, Instalación, Zona Colonial o Estación Espacial, actualizar la navegación y verificar el recorrido de los bots y el minimapa.
3. Regenerar las máscaras de sombra si cambia geometría que proyecta sombras. Revisar conflictos entre superficies, especialmente faldones de tejado y toldos.
4. Validar los marcadores de inicio, combate y objetivos afectados en su modo de juego.

El informe se basa en las escenas, los scripts y las verificaciones anteriores documentadas en [[Modos y mapas]].
