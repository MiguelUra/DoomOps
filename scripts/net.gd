extends Node
## Capa de red del prototipo (MP0–MP1c + sondeo P2P).
##
## Modelo: listen server con ENet. Uno de los peers hospeda y también juega.
## Cada peer simula su PROPIO jugador y replica su transformada; el host valida
## los impactos con lag compensation (ver scripts/main.gd).
##
## Uso:
##   Godot --path . -- --host              (escucha en 7777)
##   Godot --path . -- --host --elect      (lobby con elección de host)
##   Godot --path . -- --join=127.0.0.1     (cliente)
##   --port=7800 cambia el puerto base.

const DEFAULT_PORT := 7777
const MAX_PLAYERS := 8
const DEDICATED_CAPACITY := 12
const PORT_TRIES := 10

## Puerto por defecto del host elegido (el lobby lo puede mover con --elect-port).
const ELECT_PORT := 7790
## Sondeo: el servidor escucha en un puerto efímero y lo anuncia por RPC.
const PROBE_TIMEOUT := 3.0
const PROBE_TRY_MS := 800     # por dirección antes de pasar a la siguiente
const PROBE_SAMPLES := 3
## Margen con el que se prefiere no migrar si la mejora es despreciable.
const HOST_SWITCH_MARGIN_MS := 15

signal peer_joined(id: int)
signal peer_left(id: int)
signal connected_ok
signal connect_failed
signal server_lost

var online := false
var is_host := false
var dedicated := false
var port := DEFAULT_PORT
## Marca que la partida ya pasó por la elección de host (sobrevive a la recarga
## de escena que hace la migración).
var elected := false

## Reanudación tras una migración de host: main recarga la escena y arranca con
## esto en vez de leer los argumentos.
var resume_mode := ""
var resume_ip := ""
var resume_port := 0
var resume_map := ""

var probe_server: ENetConnection
var probe_port := 0


func start_dedicated(game_port: int) -> bool:
	var peer := ENetMultiplayerPeer.new()
	if game_port <= 0 or peer.create_server(game_port, DEDICATED_CAPACITY, 3) != OK:
		return false
	dedicated = true
	port = game_port
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.multiplayer_peer = peer
	online = true
	is_host = true
	_hook()
	return true


func start_host(base_port := DEFAULT_PORT) -> bool:
	var peer := ENetMultiplayerPeer.new()
	for i in PORT_TRIES:
		var candidate := base_port + i
		if peer.create_server(candidate, MAX_PLAYERS) == OK:
			port = candidate
			multiplayer.multiplayer_peer = peer
			online = true
			is_host = true
			_hook()
			print("[net] host en el puerto ", port)
			return true
		peer = ENetMultiplayerPeer.new()
	push_error("[net] no hay puerto libre entre %d y %d" % [base_port, base_port + PORT_TRIES])
	return false


func start_client(ip := "127.0.0.1", base_port := DEFAULT_PORT) -> bool:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, base_port) != OK:
		push_error("[net] no se pudo crear el cliente")
		return false
	port = base_port
	multiplayer.multiplayer_peer = peer
	online = true
	is_host = false
	_hook()
	print("[net] conectando a ", ip, ":", base_port)
	return true


func _hook() -> void:
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
	if not multiplayer.connection_failed.is_connected(_on_failed):
		multiplayer.connection_failed.connect(_on_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_lost):
		multiplayer.server_disconnected.connect(_on_server_lost)


func _on_peer_connected(id: int) -> void:
	peer_joined.emit(id)


func _on_peer_disconnected(id: int) -> void:
	peer_left.emit(id)


func _on_connected() -> void:
	connected_ok.emit()


func _on_failed() -> void:
	online = false
	connect_failed.emit()


func _on_server_lost() -> void:
	online = false
	push_warning("[net] se perdió el host")
	server_lost.emit()


## ¿Hay una sesión lista para mandar RPCs? Evita el error de "peer not connected"
## durante el handshake de ENet.
func is_ready() -> bool:
	if not online:
		return false
	var peer := multiplayer.multiplayer_peer
	if peer == null:
		return false
	return peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## RTT de este peer contra el host, en ms. 0 si somos el host, no hay red o
## ENet todavía no tiene muestras (los primeros paquetes).
func rtt_ms() -> int:
	if not online or is_host:
		return 0
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null:
		return 0
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return 0
	# el estado de conexión tarda un frame en caer tras cerrar el socket: si el
	# peer 1 ya no está en la lista, get_statistic reventaría con peer nulo.
	if not multiplayer.get_peers().has(1):
		return 0
	var ep := peer.get_peer(1)
	if ep == null or not is_instance_valid(ep):
		return 0
	return int(ep.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


## RTT de otro peer contra el host, en ms. Solo el host tiene esta información
## (para los clientes devuelve su propio RTT si se pregunta por el host).
func peer_rtt_ms(id: int) -> int:
	if not online:
		return 0
	if not is_host:
		return rtt_ms() if id == 1 or id == multiplayer.get_unique_id() else 0
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null:
		return 0
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return 0
	if id == multiplayer.get_unique_id():
		return 0
	var ep := peer.get_peer(id)
	if ep == null or not is_instance_valid(ep):
		return 0
	return int(ep.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	online = false
	is_host = false
	dedicated = false
	(multiplayer as SceneMultiplayer).server_relay = true


# ---------------------------------------------------------------- sondeo P2P
#
# Para elegir host hay que saber cómo se ven los peers ENTRE SÍ, no solo contra
# el host. ENetMultiplayerPeer es una estrella, así que la malla se mide aparte
# con conexiones ENet crudas y efímeras: cada peer abre un puerto de sondeo que
# devuelve el ping con su propio id, y el que mide apunta el RTT directo.

## Direcciones por las que otros peers pueden intentar llegar aquí. La LAN
## primero y loopback al final (sirve para pruebas de varios procesos).
static func local_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		var s := str(a)
		if not s.is_valid_ip_address() or s.count(".") != 3:
			continue
		if s.begins_with("127.") or s.begins_with("169.254."):
			continue
		out.append(s)
	out.append("127.0.0.1")
	return out


## Abre el puerto de sondeo en un puerto efímero del sistema: así dos procesos de
## la misma máquina nunca chocan y no hace falta adivinar un rango.
func start_probe_server() -> int:
	stop_probe_server()
	var c := ENetConnection.new()
	if c.create_host_bound("*", 0, MAX_PLAYERS, 2, 0, 0) != OK:
		push_error("[net] no se pudo abrir el puerto de sondeo")
		return 0
	probe_server = c
	probe_port = c.get_local_port()
	print("[net] sondeo en el puerto ", probe_port)
	return probe_port


func stop_probe_server() -> void:
	if probe_server != null:
		probe_server.destroy()
		probe_server = null
	probe_port = 0


## `service()` de este ENet devuelve un array plano de cuádruplas
## [evento, peer, canal, data]; esta envoltura lo deja como [{kind, peer}].
static func drain(c: ENetConnection) -> Array:
	var raw: Array = c.service(0)
	var out: Array = []
	var i := 0
	while i + 1 < raw.size():
		out.append({ "kind": int(raw[i]), "peer": raw[i + 1] })
		i += 4
	return out


## Llamar cada frame en el lobby: contesta el ping con el id local, que es lo que
## permite descartar una dirección que en realidad apunta a otro peer.
##
## Protocolo mínimo: el que mide manda paquetes vacíos, el sondeado responde con
## su id en texto. No se saluda al conectar: cualquier paquete que no sea un id
## se interpreta como "este puerto no es el peer que busco".
func poll_probe_server() -> void:
	if probe_server == null:
		return
	for ev in drain(probe_server):
		if not (ev.peer is ENetPacketPeer):
			continue
		if int(ev.kind) != ENetConnection.EVENT_RECEIVE:
			continue
		var ep := ev.peer as ENetPacketPeer
		ep.get_packet()
		var payload := ("%d" % multiplayer.get_unique_id()).to_utf8_buffer()
		ep.send(0, payload, ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT)


## Mide el RTT directo contra cada target ({id, ips, port}) y devuelve {id: ms}.
## Corre dentro del lobby: como mucho bloquea ~timeout segundos.
func probe_all(targets: Array, timeout := PROBE_TIMEOUT) -> Dictionary:
	var result := {}
	var slots: Array = []
	for t in targets:
		if int(t.id) == multiplayer.get_unique_id():
			continue
		slots.append({
			"id": int(t.id), "ips": t.ips, "port": int(t.port), "idx": 0,
			"conn": null, "peer": null, "t_try": 0, "t_send": 0,
			"samples": [], "sends": [], "rtt": -1, "bad": false,
		})

	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < end:
		var now := Time.get_ticks_msec()
		var pending := 0
		for s in slots:
			if s.rtt >= 0 or s.bad:
				continue
			pending += 1
			if s.conn == null:
				_probe_open(s)
				continue
			for ev in drain(s.conn):
				if int(ev.kind) != ENetConnection.EVENT_RECEIVE:
					continue
				if not (ev.peer is ENetPacketPeer):
					continue
				var txt := (ev.peer as ENetPacketPeer).get_packet().get_string_from_utf8()
				if txt.to_int() != int(s.id):
					# esa dirección llega a otro peer: probar la siguiente
					_probe_drop(s)
					break
				# el eco no trae marca de tiempo: se empareja FIFO con el envío
				# más antiguo pendiente, que da el RTT real y no el hueco entre
				# pings cuando la red va lenta.
				if not (s.sends as Array).is_empty():
					s.samples.append(now - int((s.sends as Array).pop_front()))
				if s.samples.size() >= PROBE_SAMPLES:
					s.rtt = int((s.samples as Array).min())
			if s.bad or s.conn == null:
				continue
			if now - int(s.t_try) > PROBE_TRY_MS:
				_probe_drop(s)
				continue
			if now - int(s.t_send) >= 60:
				var ep := s.peer as ENetPacketPeer
				if ep != null and ep.get_state() == ENetPacketPeer.STATE_CONNECTED:
					ep.send(0, PackedByteArray([1]), ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT)
					(s.sends as Array).append(now)
				s.t_send = now
		if pending == 0:
			break
		await get_tree().process_frame

	for s in slots:
		if s.conn != null:
			s.conn.destroy()
		if s.rtt >= 0:
			result[int(s.id)] = int(s.rtt)
	return result


func _probe_open(s: Dictionary) -> void:
	var ips: Array = s.ips
	while s.idx < ips.size():
		var ip: String = ips[s.idx]
		var c := ENetConnection.new()
		if c.create_host(4, 2, 0, 0) != OK:
			s.idx += 1
			continue
		var p := c.connect_to_host(ip, int(s.port), 2)
		if p == null:
			c.destroy()
			s.idx += 1
			continue
		s.conn = c
		s.peer = p
		s.t_try = Time.get_ticks_msec()
		s.t_send = Time.get_ticks_msec()
		(s.sends as Array).clear()
		return
	s.bad = true


func _probe_drop(s: Dictionary) -> void:
	if s.conn != null:
		s.conn.destroy()
	s.conn = null
	s.peer = null
	s.samples.clear()
	(s.sends as Array).clear()
	s.idx += 1
	if s.idx >= (s.ips as Array).size():
		s.bad = true
	else:
		_probe_open(s)


## Elige host minimizando el peor RTT de cada candidato ("mejor peor caso").
## matrix: {candidato: {otro: rtt_ms}}. Solo deben llegar filas completas.
## Si el host actual no pierde por más de `margin`, se queda: migrar cuesta.
static func pick_host(matrix: Dictionary, incumbent := 0, margin := HOST_SWITCH_MARGIN_MS) -> int:
	var best := 0
	var best_worst := 1 << 30
	for c in matrix.keys():
		var row: Dictionary = matrix[c]
		var worst := 0
		for o in row.keys():
			worst = maxi(worst, int(row[o]))
		if worst < best_worst or (worst == best_worst and int(c) < best):
			best_worst = worst
			best = int(c)
	if incumbent != 0 and matrix.has(incumbent):
		var irow: Dictionary = matrix[incumbent]
		var iworst := 0
		for o in irow.keys():
			iworst = maxi(iworst, int(irow[o]))
		if best_worst + margin >= iworst:
			return incumbent
	return best
