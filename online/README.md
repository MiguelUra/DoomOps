# DoomOps online en Hostinger

El cliente Windows se distribuye con `DoomOps.exe` y `DoomOps.pck` juntos. Para el servidor necesitas `doomops.pck`, `lobby.py` y `config.example.json`, además de Godot **4.7.2 estable estándar** para el sistema operativo del VPS. Para Linux también se incluyen un servicio de systemd y un ejemplo de Caddy. Steam no es necesario.

## Qué se inicia automáticamente

En el VPS se ejecuta el coordinador Python con `lobby.py config.json`. Recibe las búsquedas, reúne a los jugadores compatibles y abre una sala de votación cuando alcanza el mínimo. Al terminar el voto y si hay un puerto libre, el coordinador arranca automáticamente un proceso de Godot por partida con `doomops.pck`. Las plazas de una partida pública se asignan desde la cola del cliente. Para invitar por código se crea una sala privada desde el juego y su anfitrión inicia la partida.

La configuración inicial necesita las rutas de los ejecutables y del PCK, el host público y el acceso por HTTPS y UDP. El límite `matches` determina los procesos de partida simultáneos. La API y el proceso de partida usan puertos distintos.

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

Si IIS ya sirve el dominio por HTTPS, puedes configurar una regla de proxy con ARR y URL Rewrite desde `/v1/` a `http://127.0.0.1:8080/v1/`. El sondeo y las partidas llegan directamente por UDP al VPS. [Guía de proxy inverso de IIS](https://learn.microsoft.com/en-us/iis/extensions/url-rewrite-module/reverse-proxy-with-url-rewrite-v2-and-application-request-routing)

## Entrar a jugar

1. Abre el cliente y entra en **Multijugador online**. Introduce `https://juego.tudominio.com`.
2. Para probar con dos personas, crea una sala privada, comparte el código y pulsa **Iniciar partida** cuando se hayan unido. Las privadas admiten de 2 a 12 participantes. Duelo y Zona Rotatoria requieren un número par. Todos contra todos admite también números impares.
3. En **Partida pública → Modo de búsqueda**, elige **Cualquier modo**, **Duelo**, **Zona Rotatoria** o **Todos contra todos** y pulsa **Buscar partida**. Para probar con dos personas, establece `public_min` en `2` antes de iniciar el servicio. El valor predeterminado es **4** y el máximo es **12**. Los jugadores deben conectarse al mismo coordinador.

Duelo, Zona Rotatoria y Todos contra todos admiten Santa Jacinta, Zona Colonial y Estación Espacial. Cuando eliges un modo fijo, ambas opciones de voto son mapas para ese modo. **Cualquier modo** puede completar una sala de modo fijo o participar en la votación de dos combinaciones de mapa y modo. Duelo y Zona Rotatoria requieren equipos pares. Las salas fijas de Todos contra todos también admiten cantidades impares. En las clases online puedes llevar arma principal, secundaria, cuchillo, granada y las mismas bonificaciones que en las partidas locales.

La cola usa la latencia, la variación y la pérdida de cinco muestras UDP. La puntuación suma el ping mediano, la mitad de la diferencia entre el ping mayor y menor, y el porcentaje de pérdida. El margen de admisión crece con la espera desde 110 puntos hasta el techo `public_max_quality`, que vale 240 por defecto. Una ruta de 253 ms ya supera el techo predeterminado antes de añadir variación o pérdida. Si el grupo acepta esa latencia, se puede ajustar `public_max_quality` en `config.json` y reiniciar el coordinador. La prueba también admite como máximo un 40 % de pérdida en esa ventana corta.

El voto dura 15 segundos, los empates se sortean y una sala pública incompleta vuelve a la cola con las preferencias de los jugadores. La habilidad para equilibrar equipos se actualiza tras partidas públicas por equipos completadas y se guarda por perfil de invitado y servidor. Todos contra todos no cambia esta puntuación. Si se borra el perfil local se crea una identidad nueva.

## Generar otra versión

Desde la carpeta del proyecto, crea `build/online/server` y `build/online/client`. Sustituye `godot` por el ejecutable del editor 4.7.2. La exportación del cliente necesita las plantillas de Windows de esa versión.

```text
godot --headless --path . --export-pack "DoomOps Server Linux" build/online/server/doomops.pck
godot --headless --path . --export-release "DoomOps Client Windows" build/online/client/DoomOps.exe
```

Actualiza juntos `doomops.pck`, `lobby.py` y el cliente cuando terminen las partidas activas. Conserva `config.json` y la carpeta de datos, y vuelve a arrancar el coordinador. `/v1/health` anuncia los modos de búsqueda compatibles en `queue_modes`. Si prefieres un binario Linux de exportación en lugar del ejecutable del editor, instala las plantillas Linux de la misma versión y exporta el preset dedicado con `--export-release`.
