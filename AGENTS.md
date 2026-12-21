# Trabajo en DOOM//OPS

Antes de iniciar trabajo en el juego, consulta el índice, el plan y las notas relevantes del vault de Obsidian. En la PC de Miguel, la carpeta del vault es `C:\Users\Miguel\Documents\ObsidianVaults\DoomOps\DOOM-OPS`. El repositorio guarda el vault en la rama `ObsidianDoomOps`.

Al terminar, registra en Obsidian los cambios importantes, las decisiones que afecten trabajo futuro, las pruebas y sus resultados, y lo que quede por verificar. Actualiza las fichas vigentes cuando cambien los valores que documentan. Conserva el contexto histórico de las pruebas anteriores.

## Publicación al terminar

1. Verifica los cambios y actualiza el vault antes de cerrar el trabajo.
2. Crea commits separados en las copias locales correspondientes. Publica los cambios del juego en `main` y los de Obsidian en `ObsidianDoomOps`, en el remoto `MiguelUra/DoomOps`. Si solo cambió una de las copias, publica esa rama.
3. Comprueba que GitHub recibió los commits de las ramas publicadas. Informa los commits y cualquier verificación pendiente al cerrar la tarea.

## Creación de armas

Para incorporar un arma nueva, sigue la nota `Cómo se crean las armas en DoomOps.md` del vault. Usa una ficha `.tres` con ID propio y el código de combate compartido. Mantén el modelo editable en Blender y su exportación GLB, registra la ficha y el modelo en Godot y verifica en el Campo de tiro el manejo y las funciones que correspondan al arma. Registra el resultado en Obsidian.
