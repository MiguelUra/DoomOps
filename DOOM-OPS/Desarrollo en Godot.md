# Desarrollo en Godot

[[DOOM-OPS/DOOM-OPS|Índice del proyecto]]

## Arranque y edición

El juego usa Godot 4.7. La versión verificada en esta Mac es 4.7.2. Abre `project.godot` y pulsa **F5** para iniciar el menú. Para abrir un mapa, selecciona `scenes/pueblo.tscn`, `scenes/level.tscn` o `scenes/range.tscn` en el panel Sistema de archivos.

Al mover una cobertura, mueve el nodo padre. Al cambiar su tamaño, ajusta tanto la malla como su colisión. Si cambia el espacio transitable, recalcula el NavigationMesh y guarda la escena. Si cambia geometría que proyecta sombra, vuelve a generar las máscaras.

## Guía de archivos

| Sistema | Archivo |
|---|---|
| Ciclo de vida, selección de mapas, oleadas y coordinación de red | `scripts/main.gd` |
| Movimiento del jugador, ADS, recoil y manejo de granadas | `scripts/player.gd` |
| Arsenal, estadística, dispersión, impactos y recargas | `scripts/weapon.gd` |
| Puños, mangas y anclajes de primera persona | `scripts/viewmodel_arms.gd`, `scripts/viewmodel.gd` |
| Duelo, Zona rotatoria, bots y marcador | `scripts/team_match.gd`, `scripts/team_bot.gd`, `scripts/rotating_zone.gd`, `scripts/team_hud.gd` |
| Misiones y puntos de control | `scripts/operation.gd` |
| Galería y blancos | `scripts/shooting_range.gd`, `scripts/range_target.gd` |
| Menú, HUD y configuración de clases | `scripts/main_menu.gd`, `scripts/hud.gd`, `scripts/loadout_classes.gd`, `scripts/class_menu.gd` |
| Sprites, texturas, audio y sombras | `scripts/procgen.gd`, `scripts/audio.gd`, `scripts/map_lighting.gd` |
| ENet, conexión y elección de anfitrión | `scripts/net.gd` y `scripts/main.gd` |

## Perfil de renderizado

Compatibility (OpenGL), resolución base de ventana 1152 × 648, escala del mundo del 75 % por defecto y HUD a resolución completa. El ajuste de escala del mundo va de 50 % a 100 %. Las sombras del suelo están precalculadas en Santa Jacinta e Instalación, con sombras de contacto para personajes. Las luces y materiales mantienen un aspecto facetado. Forward+ tuvo errores de compilación de shaders en la Mac con Intel Iris Pro.

## Comandos de QA

Desde la raíz del proyecto:

```sh
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --tdm
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --zone
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --range
~/Applications/Godot.app/Contents/MacOS/Godot --path . -- --town-mission-east
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -- --weapon-test
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/bake_shadows.gd
```

`--mission` abre Corte de señal, `--town-mission` abre Última baliza por Mercado, `--waves` abre Supervivencia, y `--map=pueblo --explore` abre Santa Jacinta sin enemigos. `--ads`, `--reload-phase=0..1`, `--reload-empty`, `--shot=/ruta.png` y `--no-shadows` sirven para revisar presentaciones y rendimiento. El listado completo está en [[DOOM-OPS/Referencias/README del proyecto|README del proyecto]].
