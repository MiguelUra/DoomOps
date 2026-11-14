extends Node
## Capa de red del prototipo (MP0).
##
## Modelo: listen server con ENet. Uno de los peers hospeda y también juega.
## Cada peer simula su PROPIO jugador y replica su transformada; no hay
## predicción ni lag compensation todavía. El netcode "de verdad" (predicción,
## reconciliación, rewind de hitboxes) entra en MP1/MP2.
##
## Uso:
##   Godot --path . -- --host              (escucha en 7777)
##   Godot --path . -- --join=127.0.0.1     (cliente)
##   --port=7800 cambia el puerto base.

const DEFAULT_PORT := 7777
const MAX_PLAYERS := 8
const PORT_TRIES := 10

signal peer_joined(id: int)
signal peer_left(id: int)
signal connected_ok
signal connect_failed

var online := false
var is_host := false
var port := DEFAULT_PORT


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