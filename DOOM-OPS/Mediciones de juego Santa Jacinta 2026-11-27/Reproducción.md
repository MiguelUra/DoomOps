# Reproducción de las dos partidas

Los CSV y los registros se generaron el 27 de noviembre de 2026. Cada modo incluye muestras de actores, reapariciones, primer daño al jugador por vida y estado de objetivos. El CSV de objetivos en Duelo contiene solo el encabezado. El campo `stuck_for` es un contador interno del guion que incrementa por 0,5 en cada muestra. El resumen recalcula todos los episodios en segundos a partir del tiempo real de la simulación.

Desde la raíz del proyecto, con los archivos del informe en una carpeta externa y `dir` apuntando a ella, ejecuta la variante desde un directorio de salida distinto para conservar los datos originales. Usa `tdm` o `zone` para `mode`.

```sh
DOOMOPS_TEST_MODE="$mode" DOOMOPS_TEST_OUT="$output" \
  "$HOME/Applications/Godot.app/Contents/MacOS/Godot" --path "$PWD" \
  --disable-render-loop --fixed-fps 60 --resolution 1152x648 \
  --log-file "$output/godot-$mode.log" --script "$dir/playtest.gd" -- --tdm
```

`summarize.py` se ejecuta con Python 3 desde la carpeta que contiene los CSV y el propio guion. Para los registros originales, la salida de la consola de Godot también se redirigió a un archivo por modo.
