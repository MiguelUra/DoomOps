# Reproducción de la comparación de impacto

Los seis pares CSV y LOG se generaron el 27 de noviembre de 2026. Orden de ejecución: full1, particles1, mark1, mark2, particles2, full2. Los registros confirman dos impactos en geometría estática, las ramas de efectos ejecutadas, una baja y una reaparición en cada variante válida.

Desde la raíz del proyecto, con estos guiones en una misma carpeta externa al proyecto y con `dir` apuntando a ella, se puede repetir una toma gráfica. Usa un directorio `output` distinto para conservar las mediciones originales.

```sh
DOOMOPS_IMPACT_RUN=full1 DOOMOPS_IMPACT_VARIANT=full DOOMOPS_IMPACT_OUT="$output" \
  "$HOME/Applications/Godot.app/Contents/MacOS/Godot" --path "$PWD" \
  --script "$dir/impact_diagnostic.gd" --resolution 1152x648 --max-fps 120 -- --tdm
python3 "$dir/summarize.py" "$output"
```

Las variantes son `full`, `particles` y `mark`. Cambia el identificador de la toma para cada ejecución. La escala 3D se fija solo en memoria. El guion registra tiempos de reloj y guarda los CSV al finalizar.
