# DoomOps online en Hostinger

El cliente Windows se distribuye con `DoomOps.exe` y `DoomOps.pck` juntos. Para el servidor necesitas `doomops.pck`, `lobby.py` y `config.example.json`, además de Godot **4.7.2 estable estándar** para el sistema operativo del VPS. Para Linux también se incluyen un servicio de systemd y un ejemplo de Caddy. Steam no es necesario.

## VPS Linux

1. En el DNS de tu dominio, apunta un registro A como `juego.tudominio.com` a la IPv4 pública del VPS. Los clientes deben poder resolver ese nombre al VPS tanto para HTTPS como para UDP. Si gestionas DNS en un proveedor con proxy web, usa DNS directo para ese registro.
2. Descarga el binario estándar de Linux para la arquitectura del VPS desde el [archivo oficial de Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/). Instala Python 3.10 o posterior y [Caddy](https://caddyserver.com/docs/install) si el servidor aún no tiene un proxy HTTPS. Usa un puerto HTTPS y un sitio de proxy existentes si ya están configurados.
3. Sube el paquete de servidor por SFTP o SCP. Descomprímelo en una carpeta temporal y, desde esa carpeta, instala los archivos. Sustituye `/ruta/al/binario/godot` por la ubicación del binario descomprimido.

   ```bash
   sudo install -d /opt/doomops
   sudo install -m 0644 lobby.py doomops.pck /opt/doomops/
   sudo install -m 0755 /ruta/al/binario/godot /opt/doomops/godot
   sudo install -m 0644 config.example.json /opt/doomops/config.json
   sudoedit /opt/doomops/config.json
   ```

   Escribe tu dominio en `public_host` sin `https://`. El servicio guarda las identidades y la persistencia de habilidad en `/var/lib/doomops/ratings.sqlite3`.
4. En el [firewall de Hostinger](https://www.hostinger.com/support/8172641-how-to-use-a-managed-vps-firewall-at-hostinger/) permite **7776 UDP** para el sondeo, **7777:7780 UDP** para las cuatro partidas simultáneas configuradas y **80/443 TCP** para HTTPS y la emisión del certificado. Replica las reglas en el firewall del sistema si está activo. Conserva la regla de SSH de tu VPS. El puerto **8080 TCP** queda enlazado a localhost para el proxy. Si cambias `matches`, abre desde `first_port` hasta `first_port + matches - 1`.
5. Arranca la API y configura tu proxy para apuntar a `127.0.0.1:8080`. Si usas Caddy, integra el bloque de `Caddyfile.example` en su configuración, sustituye el dominio y recarga Caddy.

   ```bash
   sudo install -m 0644 doomops.service /etc/systemd/system/doomops.service
   sudo systemctl daemon-reload
   sudo systemctl enable --now doomops
   sudo systemctl reload caddy
   curl https://juego.tudominio.com/v1/health
   ```

   `/v1/health` debe devolver `"ok": true`, el dominio y el puerto de sondeo. Consulta `journalctl -u doomops -f` para la API y los archivos `*.log` de su directorio de datos para los procesos de Godot.

## VPS Windows

Usa el binario estándar de Windows del mismo archivo oficial. Coloca los archivos en una carpeta como `C:\DoomOps` y copia `config.example.json` como `config.json`. Ajusta `game` a la ruta completa del ejecutable de consola de Godot, `pack` a `C:/DoomOps/doomops.pck`, `data` a `C:/DoomOps/data` y `public_host` a tu dominio. Windows admite barras normales en las rutas JSON. Desde PowerShell, con Python instalado, inicia con `python C:/DoomOps/lobby.py C:/DoomOps/config.json`. Para mantenerlo tras reiniciar Windows, programa ese comando al arranque bajo una cuenta con acceso a esas carpetas. Usa Caddy o el proxy HTTPS que ya tengas en el puerto 443 y aplica las mismas reglas en el firewall de Windows y el de Hostinger.

## Entrar a jugar

1. Abre el cliente y entra en **Multijugador online**. Introduce `https://juego.tudominio.com`.
2. Para probar con dos personas, crea una sala privada, comparte el código y pulsa **Iniciar partida** cuando se hayan unido. Las privadas admiten de 2 a 12 participantes. Duelo y Zona Rotatoria requieren un número par. Todos contra todos admite también números impares.
3. Para probar **Buscar partida** con solo dos personas, puedes cambiar `public_min` a `2` antes de iniciar el servicio. El valor de **4** permite 2v2 y la cola puede llenar hasta **6v6**. Los amigos que vayan a entrar a la misma sala deben usar el mismo servidor.

Duelo, Zona Rotatoria y Todos contra todos admiten Santa Jacinta, Zona Colonial y Estación Espacial. Para jugar Todos contra todos en el VPS, usa `lobby.py` y el PCK dedicado de la misma revisión, además de clientes actualizados. Las salas públicas ofrecen dos combinaciones y rotan los mapas y modos. En las clases online puedes llevar arma principal, secundaria, cuchillo, granada y las mismas bonificaciones que en las partidas locales.

La cola usa la latencia, la variación y la pérdida de cinco muestras UDP. El margen inicial es de 110 puntos y aumenta con la espera hasta 240. La puntuación suma el ping mediano, la mitad de la diferencia entre el ping mayor y menor, y el porcentaje de pérdida. Tolera hasta 40 % de pérdida en esta ventana corta. El voto dura 15 segundos, los empates se sortean y una sala pública incompleta vuelve a la cola antes de arrancar. La habilidad para equilibrar equipos se actualiza tras partidas públicas por equipos completadas y se guarda por perfil de invitado y servidor. Todos contra todos no cambia esta puntuación. Si se borra el perfil local se crea una identidad nueva.

## Generar otra versión

Desde la carpeta del proyecto, crea `build/online/server` y `build/online/client`. Sustituye `godot` por el ejecutable del editor 4.7.2. La exportación del cliente necesita las plantillas de Windows de esa versión.

```text
godot --headless --path . --export-pack "DoomOps Server Linux" build/online/server/doomops.pck
godot --headless --path . --export-release "DoomOps Client Windows" build/online/client/DoomOps.exe
```

Actualiza juntos `doomops.pck`, `lobby.py` y el cliente. El coordinador incluye los mapas de las salas y el PCK define el protocolo de partida. Conserva `config.json` y la carpeta de datos al actualizar. Si prefieres un binario Linux de exportación en lugar del ejecutable del editor, instala las plantillas Linux de la misma versión y exporta el preset dedicado con `--export-release`.
