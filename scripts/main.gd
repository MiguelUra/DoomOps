extends Node3D
## Bootstrap del juego: entorno, nivel, jugador, HUD y loop de oleadas.
## Orden de arranque pensado para poder enchufar netcode después sin tocar el
## controller ni el HUD.

const LevelBuilder := preload("res://scripts/level.gd")
const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const HudScript := preload("res://scripts/hud.gd")
const WeaponScript := preload("res://scripts/weapon.gd")

var player
var hud
var spawn_points: Array = []

var wave := 0
var score := 0
var alive_enemies := 0
var spawn_queue: Array = []
var spawn_timer := 0.0
var wave_delay := 0.0
var respawn_timer := 0.0

var shot_path := ""
var shot_frames := 0
var shot_frame := 75          # frame de captura (--shot-frame=N)
var shot_taken := false
var demo_fire := false
## logs de red para depurar el netcode (--net-log)
var net_log := false
## prueba automática del daño autoritativo (--hit-test)
var hit_test := false
var hit_test_t := 0.0
var demo_t := 0.0
## Prueba automática de armas (--weapon-test).
var wt_fails := 0

# --- red
var net_mode := ""
var net_ip := ""
var net_port := Net.DEFAULT_PORT
var peers := {}  # peer_id -> Player
var scores := {}  # peer_id -> kills
var spawn_override := -1
var offline_spawn := Vector3(0, 0.2, 8)
## QA visual offline: orientación inicial en grados (--yaw=180 mira al sur).
var offline_yaw := 0.0
var yaw_override := false

# --- lobby / elección de host
var elect := false
var elect_port := Net.ELECT_PORT
var elect_t := 0.0
var probe_sent := false
var probe_rows := {}
var peer_addrs := {}       # id -> {id, ips, port}
var elect_done := false
## Sube cada vez que el lobby se rearma (alta de un peer): una medición en vuelo
## de la generación anterior se descarta al volver.
var elect_gen := 0
var forced_host := 0       # 0 = normal, -1 = primer cliente (tests)
var migrated := false


func _ready() -> void:
	_setup_input()
	_setup_environment()

	var data: Dictionary = LevelBuilder.build(self)
	spawn_points = data.spawn_points
	offline_spawn = data.player_spawn

	_parse_net_args()
	# tras una migración de host la escena se recarga y arranca con esto
	if Net.resume_mode != "":
		net_mode = Net.resume_mode
		net_ip = Net.resume_ip
		net_port = Net.resume_port
		Net.resume_mode = ""
	if net_mode != "":
		Net.peer_joined.connect(_on_peer_joined)
		Net.peer_left.connect(_on_peer_left)
		Net.connected_ok.connect(_on_net_connected)
		Net.connect_failed.connect(_on_net_failed)
		if net_mode == "host":
			Net.start_host(net_port)
		else:
			Net.start_client(net_ip, net_port)
		if elect and not Net.elected:
			Net.start_probe_server()
			if Net.is_host:
				peer_addrs[multiplayer.get_unique_id()] = {
					"id": multiplayer.get_unique_id(),
					"ips": Net.local_addresses(),
					"port": Net.probe_port,
				}
		elect_done = Net.elected

	_spawn_local_player()

	hud = HudScript.new()
	add_child(hud)
	hud.bind(player, self)
	player.hud = hud
	if Net.online:
		hud.set_online(peers.size())

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg.begins_with("--shot-frame="):
			shot_frame = maxi(1, arg.substr(13).to_int())
	demo_fire = "--demo-fire" in OS.get_cmdline_user_args()
	if "--ads" in OS.get_cmdline_user_args():
		player.force_ads = true
	if "--move" in OS.get_cmdline_user_args():
		player.demo_move = true
	if "--net-log" in OS.get_cmdline_user_args():
		net_log = true
		player.net_log = true
	if "--hit-test" in OS.get_cmdline_user_args():
		hit_test = true
	if "--board" in OS.get_cmdline_user_args():
		hud.force_board = true
	if "--weapon-test" in OS.get_cmdline_user_args():
		_weapon_self_test()
	if "--uav" in OS.get_cmdline_user_args():
		uav_until[player.net_id] = Time.get_ticks_msec() * 0.001 + 999.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--slot="):
			player.equip(maxi(0, arg.substr(7).to_int() - 1))
	# QA de la animación de recarga: natural o congelada en una fase
	if "--reload" in OS.get_cmdline_user_args():
		player.weapon.ammo = maxi(1, player.weapon.data.mag / 2)
		player.weapon.start_reload()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--reload-phase="):
			var rp_arg := clampf(arg.substr(15).to_float(), 0.0, 1.0)
			player.weapon.ammo = maxi(1, player.weapon.data.mag / 2)
			player.weapon.reloading = true
			player.weapon.reload_t = (1.0 - rp_arg) * player.weapon.data.reload_time
			player.weapon.set_process(false)

	if shot_path != "":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hint_t = 0.0
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	wave_delay = 1.2


## QA del cambio de armas (--weapon-test). Corre dentro del juego para tener los
## autoloads y el HUD reales; imprime una línea por comprobación y sale.
func _weapon_self_test() -> void:
	var p = player
	_wt(p.weapons.size() == 2, "dos ranuras (%d)" % p.weapons.size())
	_wt(p.slot == 0, "empieza en la ranura 0")
	_wt(p.weapon.data.id == "rifle", "empieza con el rifle")
	_wt(p.weapon.ammo == 30, "rifle con 30 balas (%d)" % p.weapon.ammo)

	# la munición de cada arma se conserva al cambiar de ranura
	p.weapons[0].ammo = 27
	var changed: Array = []
	var ammo_events: Array = []
	p.weapon_changed.connect(func(i: int): changed.append(i))
	p.ammo_changed.connect(func(mag: int, _res: int): ammo_events.append(mag))

	p.equip(1)
	_wt(p.slot == 1 and p.weapon.data.id == "smg", "equipa la SMG")
	_wt(p.weapon.ammo == 32, "SMG con 32 balas (%d)" % p.weapon.ammo)
	_wt(is_equal_approx(p.switch_t, p.SWITCH_TIME), "bloqueo de cambio activo")
	_wt(changed == [1], "emite weapon_changed (1)")
	_wt(ammo_events.size() == 1 and ammo_events[0] == 32,
		"emite ammo_changed de la SMG")

	p.equip(0)
	_wt(p.weapon.ammo == 27, "el rifle conserva 27 balas (%d)" % p.weapon.ammo)

	# repetir la ranura activa no reinicia el bloqueo
	p.switch_t = 0.0
	p.equip(0)
	_wt(p.switch_t == 0.0, "equipar la misma ranura no hace nada")

	# ranuras fuera de rango se ignoran
	p.equip(-1)
	p.equip(5)
	_wt(p.slot == 0, "ignora ranuras inválidas")

	# raise() cancela recarga y cooldown al desenfundar
	var w = p.weapon
	w.reloading = true
	w.reload_t = 1.0
	w.cooldown = 0.5
	w.raise()
	_wt(not w.reloading and w.reload_t == 0.0, "raise cancela la recarga")
	_wt(w.cooldown == 0.0, "raise limpia el cooldown")

	# reset() rellena al cargador de su arma
	w.ammo = 3
	w.reset()
	_wt(w.ammo == 30, "reset rellena el rifle (%d)" % w.ammo)
	p.equip(1)
	p.weapon.ammo = 4
	p.weapon.reset()
	_wt(p.weapon.ammo == 32, "reset rellena la SMG (%d)" % p.weapon.ammo)

	# animación de recarga: cargador, cerrojo y mano izquierda por fases
	var vm = p.viewmodel
	vm.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.30)
	_wt(vm.mag.position.y < -0.05 and vm.mag.visible, "el cargador baja al recargar")
	_wt(vm.larm.position.y < -0.01, "la mano izquierda acompaña al cargador")
	vm.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.43)
	_wt(not vm.mag.visible, "el cargador sale de cuadro para cambiarlo")
	vm.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.74)
	_wt(vm.mag.visible and vm.mag.position.y > -0.02 and vm.bolt.position.z > 0.01,
		"el cargador vuelve y el cerrojo retrocede")
	vm.pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)
	_wt(is_equal_approx(vm.mag.position.y, 0.0) and vm.mag.visible
		and is_equal_approx(vm.bolt.position.z, 0.0), "la pose vuelve al estado normal")

	# presets: SMG más rápida, menos daño y alcance, recarga antes
	var rifle = p.weapons[0].data
	var smg = p.weapons[1].data
	_wt(smg.rpm > rifle.rpm, "SMG con más cadencia (%.0f > %.0f)" % [smg.rpm, rifle.rpm])
	_wt(smg.damage < rifle.damage, "SMG con menos daño (%.0f < %.0f)" % [smg.damage, rifle.damage])
	_wt(smg.range < rifle.range, "SMG de menor alcance (%.0f < %.0f)" % [smg.range, rifle.range])
	_wt(smg.reload_time < rifle.reload_time, "SMG recarga antes")
	_wt(smg.mag == 32 and rifle.mag == 30, "cargadores 30/32")
	_wt(p.weapons[1].display_name() == "MP5", "nombre visible MP5")
	# el host debe aceptar el ciclo real de la SMG y su daño máximo
	_wt(HIT_COOLDOWN <= 60.0 / smg.rpm, "el host acepta la cadencia de la SMG")
	_wt(smg.damage * smg.headshot_mult <= WeaponScript.DAMAGE * WeaponScript.HEADSHOT_MULT,
		"el daño máximo de la SMG pasa la validación del host")

	print("[weapon] fallos=%d" % wt_fails)
	get_tree().quit(1 if wt_fails > 0 else 0)


func _wt(cond: bool, what: String) -> void:
	if cond:
		print("[weapon] ok  ", what)
	else:
		wt_fails += 1
		print("[weapon] FALLO  ", what)


# ---------------------------------------------------------------- red

func _parse_net_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			net_mode = "host"
		elif arg.begins_with("--join="):
			net_mode = "client"
			net_ip = arg.substr(7)
		elif arg.begins_with("--port="):
			net_port = arg.substr(7).to_int()
		elif arg.begins_with("--spawn="):
			spawn_override = arg.substr(8).to_int()
		elif arg.begins_with("--limit="):
			match_limit = maxi(1, arg.substr(8).to_int())
		elif arg.begins_with("--at="):
			var p := arg.substr(5).split(",")
			if p.size() >= 2:
				offline_spawn = Vector3(p[0].to_float(), 0.2, p[1].to_float())
		elif arg.begins_with("--yaw="):
			offline_yaw = deg_to_rad(arg.substr(6).to_float())
			yaw_override = true
		elif arg == "--elect":
			elect = true
		elif arg.begins_with("--elect-port="):
			elect_port = arg.substr(13).to_int()
		elif arg.begins_with("--force-host="):
			var v := arg.substr(13)
			forced_host = -1 if v == "other" else v.to_int()


func _spawn_local_player() -> void:
	player = PlayerScript.new()
	player.is_local = true
	player.net_id = multiplayer.get_unique_id() if Net.online else 1
	player.name = "P_%d" % player.net_id
	player.died.connect(_on_player_died)
	add_child(player)
	if Net.online:
		var idx := absi(player.net_id) % spawn_points.size()
		if spawn_override >= 0:
			idx = spawn_override % spawn_points.size()
		player.set_spawn(spawn_points[idx])
		player.face_center()
	else:
		player.set_spawn(offline_spawn)
		if yaw_override:
			player.spawn_yaw = offline_yaw
			player.rotation.y = offline_yaw
	peers[player.net_id] = player
	if Net.is_host:
		hp_by_id[player.net_id] = player.MAX_HEALTH
		protect_until[player.net_id] = Time.get_ticks_msec() * 0.001 + SPAWN_PROTECT


## Spawn determinista: los mismos ids caen en el mismo punto en todos los peers.
func _spawn_for(id: int) -> Vector3:
	return spawn_points[absi(id) % spawn_points.size()]


func _spawn_remote(id: int) -> void:
	if not Net.online or id == multiplayer.get_unique_id() or peers.has(id):
		return
	var p = PlayerScript.new()
	p.is_local = false
	p.net_id = id
	p.net_log = net_log
	p.name = "P_%d" % id
	add_child(p)
	p.set_spawn(_spawn_for(id))
	p.face_center()
	peers[id] = p
	if Net.is_host:
		hp_by_id[id] = player.MAX_HEALTH
		protect_until[id] = Time.get_ticks_msec() * 0.001 + SPAWN_PROTECT
	print("[net] jugador remoto %d" % id)
	if hud != null:
		hud.set_online(peers.size())


func _remove_remote(id: int) -> void:
	var n = peers.get(id)
	if n != null:
		n.queue_free()
		peers.erase(id)
	hp_by_id.erase(id)
	protect_until.erase(id)
	shot_at.erase(id)
	if hud != null and Net.online:
		hud.set_online(peers.size())


func _on_peer_joined(id: int) -> void:
	# En un cliente este señal también puede dispararse; el roster autoritativo
	# llega por RPC del host, así que aquí solo actúa el servidor.
	if not Net.is_host:
		return
	_spawn_remote(id)
	# el host manda el alta al resto y la lista existente al recién llegado
	rpc_spawn.rpc(id)
	var ids: Array = []
	for k in peers.keys():
		ids.append(k)
	rpc_roster.rpc_id(id, ids)
	if hud != null:
		hud.announce("JUGADOR %d ENTRA" % id)


func _on_peer_left(id: int) -> void:
	_remove_remote(id)
	if Net.is_host:
		rpc_despawn.rpc(id)
	if hud != null:
		hud.announce("JUGADOR %d SALE" % id)


func _on_net_connected() -> void:
	print("[net] conectado como ", multiplayer.get_unique_id())
	if hud != null:
		hud.announce("CONECTADO")
	if elect:
		rpc_hello.rpc_id(1, Net.local_addresses(), Net.probe_port)


func _on_net_failed() -> void:
	if hud != null:
		hud.announce("NO SE PUDO CONECTAR")


@rpc("authority", "call_remote", "reliable")
func rpc_spawn(id: int) -> void:
	_spawn_remote(id)


@rpc("authority", "call_remote", "reliable")
func rpc_roster(ids: Array) -> void:
	for id in ids:
		_spawn_remote(id)


@rpc("authority", "call_remote", "reliable")
func rpc_despawn(id: int) -> void:
	_remove_remote(id)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and shot_path == "":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_lobby_tick(delta)
	if player == null:
		return

	# oleadas (solo offline: en MP0 los enemigos son locales y desincronizarían)
	if not Net.online:
		if not spawn_queue.is_empty():
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				spawn_timer = 0.45
				_spawn_enemy(spawn_queue.pop_front())
		elif alive_enemies == 0:
			wave_delay -= delta
			if wave_delay <= 0.0:
				_start_wave()
		elif alive_enemies > 0 and spawn_queue.is_empty() and wave_delay > 0.0:
			wave_delay = 0.0

	# respawn
	if not player.alive and respawn_timer > 0.0:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			player.respawn()
			report_respawn(player.net_id)

	if Net.online and Net.is_host:
		_host_regen(delta)
		_host_match_tick(delta)

	# captura para iterar arte
	if shot_path != "" and not shot_taken:
		shot_frames += 1
		if shot_frames >= shot_frame:
			shot_taken = true
			_save_shot()

	# modo demo: dispara solo, para revisar feedback en capturas
	if demo_fire and player.alive and player.weapon != null:
		demo_t -= delta
		if demo_t <= 0.0 and player.weapon.ammo > 0:
			demo_t = 0.11
			player.weapon._fire()

	# prueba del daño autoritativo: dispara al primer rival al ritmo real del arma
	if hit_test and Net.online:
		hit_test_t -= delta
		if hit_test_t <= 0.0 and player.alive:
			for id in peers.keys():
				if id == player.net_id:
					continue
				var other = peers[id]
				if other != null and other.alive:
					report_hit(player.net_id, id, player.weapon.data.damage,
						other.global_position + Vector3(0.0, 1.0, 0.0))
					hit_test_t = 60.0 / player.weapon.data.rpm
					break


## Cuenta atrás del final y marcador periódico para todos los peers.
func _host_match_tick(delta: float) -> void:
	if match_over:
		match_end_t -= delta
		if match_end_t <= 0.0:
			_restart_match()
			return
	# el marcador se sigue emitiendo durante el final: si no, las estadísticas
	# se quedarían congeladas en el último envío previo a la baja decisiva.
	board_t -= delta
	if board_t > 0.0:
		return
	board_t = 0.5
	var ids: Array = peers.keys()
	ids.sort()
	var next := {}
	for id in ids:
		next[int(id)] = {
			"k": int(scores.get(int(id), 0)),
			"d": int(deaths.get(int(id), 0)),
			"ms": Net.peer_rtt_ms(int(id)),
		}
	rpc_board.rpc(next)


@rpc("authority", "call_remote", "unreliable")
func rpc_board(data: Dictionary) -> void:
	board = data


func _start_wave() -> void:
	wave += 1
	var count: int = mini(3 + wave, 9)
	spawn_queue.clear()
	for i in range(count):
		spawn_queue.append(spawn_points.pick_random())
	spawn_timer = 0.0
	wave_delay = 0.0
	if hud != null and shot_path == "":
		hud.announce("OLEADA %d" % wave)
	print("[wave] ", wave, " enemigos=", count)


func _spawn_enemy(pos: Vector3) -> void:
	var e = EnemyScript.new()
	e.position = pos
	add_child(e)
	e.target = player
	e.died.connect(_on_enemy_died)
	alive_enemies += 1


func _on_enemy_died(value: int) -> void:
	alive_enemies = maxi(0, alive_enemies - 1)
	score += value
	if alive_enemies == 0:
		wave_delay = 3.2


func _on_player_died() -> void:
	respawn_timer = 3.0
	if hud != null:
		hud.announce("")


## Marcador online. Lo actualizan todos los peers al recibir la muerte.
func register_kill(killer: int, victim: int) -> void:
	if killer != 0:
		scores[killer] = scores.get(killer, 0) + 1
	if victim != 0:
		deaths[victim] = deaths.get(victim, 0) + 1
	if net_log:
		print("[net] baja J%d -> J%d  (marcador %s)" % [killer, victim, str(scores)])
	if hud != null:
		hud.killfeed(killer, victim)
		if killer == player.net_id:
			hud.announce("BAJA")
	_update_score()
	# el límite de bajas cierra la partida; solo el host decide cuándo
	if Net.is_host and not match_over and killer != 0 and int(scores.get(killer, 0)) >= match_limit:
		_server_match_over(killer)
	# rachas: el host decide el UAV y lo anuncia a todos
	if Net.is_host and killer != 0 and victim != 0 and not match_over:
		_host_streak(killer, victim)


# ---------------------------------------------------------------- rachas

const STREAK_UAV := 3
const UAV_TIME := 12.0

var streaks := {}           # host: id -> bajas seguidas sin morir
var uav_until := {}         # todos: id -> instante local en que caduca su UAV


## Racha del host: 3 bajas sin morir activan un UAV de 12 s para ese jugador.
func _host_streak(killer: int, victim: int) -> void:
	streaks[victim] = 0
	streaks[killer] = int(streaks.get(killer, 0)) + 1
	if int(streaks[killer]) < STREAK_UAV:
		return
	streaks[killer] = 0
	uav_until[killer] = Time.get_ticks_msec() * 0.001 + UAV_TIME
	print("[uav] J%d activa UAV (%d bajas)" % [killer, STREAK_UAV])
	rpc_uav.rpc(killer, UAV_TIME)


@rpc("authority", "call_local", "reliable")
func rpc_uav(owner_id: int, duration: float) -> void:
	uav_until[owner_id] = Time.get_ticks_msec() * 0.001 + duration
	if hud != null and owner_id == player.net_id:
		hud.announce("UAV EN LÍNEA")
		Sfx.play("pickup", -9.0, 1.12)


## ¿El jugador `id` tiene un UAV activo? Lo consulta el HUD para el radar.
func uav_active(id: int) -> bool:
	return uav_remaining(id) > 0.0


func uav_remaining(id: int) -> float:
	return maxf(0.0, float(uav_until.get(id, 0.0)) - Time.get_ticks_msec() * 0.001)


# ---------------------------------------------------------------- flujo de partida
#
# El host cierra la partida al llegar al límite de bajas y, pasados unos
# segundos, reinicia el marcador y a todos. Los clientes solo obedecen: así el
# marcador no se puede tocar desde fuera.

const RESTART_DELAY := 8.0

var deaths := {}            # peer_id -> muertes
var match_limit := 20
var match_over := false
var match_winner := 0
var match_end_t := 0.0
var board := {}             # id -> {k, d, ms}, lo rellena el host
var board_t := 0.0


func _server_match_over(winner: int) -> void:
	if match_over:
		return
	match_over = true
	rpc_match_over.rpc(winner, RESTART_DELAY)


@rpc("authority", "call_local", "reliable")
func rpc_match_over(winner: int, delay: float) -> void:
	match_over = true
	match_winner = winner
	match_end_t = delay
	print("[match] fin: gana J%d" % winner)
	if hud != null:
		hud.announce("")


func _restart_match() -> void:
	if not Net.is_host:
		return
	hp_by_id.clear()
	protect_until.clear()
	dmg_at.clear()
	hp_sent.clear()
	streaks.clear()
	for id in peers.keys():
		hp_by_id[int(id)] = _max_hp()
		protect_until[int(id)] = Time.get_ticks_msec() * 0.001 + SPAWN_PROTECT
	rpc_restart.rpc()


@rpc("authority", "call_local", "reliable")
func rpc_restart() -> void:
	scores.clear()
	deaths.clear()
	board.clear()
	uav_until.clear()
	match_over = false
	match_winner = 0
	match_end_t = 0.0
	board_t = 0.0
	if not player.alive:
		respawn_timer = 0.0
	player.respawn()
	if Net.online:
		report_respawn(player.net_id)
	_update_score()
	if hud != null:
		hud.announce("PARTIDA NUEVA")
	print("[match] reinicio")


func _update_score() -> void:
	if hud == null:
		return
	var ids: Array = scores.keys()
	ids.sort_custom(func(a, b):
		if int(scores.get(a, 0)) != int(scores.get(b, 0)):
			return int(scores.get(a, 0)) > int(scores.get(b, 0))
		return int(deaths.get(a, 0)) < int(deaths.get(b, 0)))
	var parts: Array[String] = []
	for id in ids:
		parts.append("J%d %d" % [id, scores[id]])
	hud.set_score("   ·   ".join(parts))


# ---------------------------------------------------------------- lobby / elección
#
# "Mejor peor caso": cada peer mide su RTT directo contra todos los demás, manda
# su fila al host, y el host elige el candidato cuyo peor enlace sea el menor.
# Así se protege al jugador con peor conexión en vez de optimizar la media.
# Si el elegido no es el host actual, todos se reconectan a él (la escena se
# recarga: es un lobby, la partida aún no ha empezado).

const ELECT_DELAY := 2.0      # margen para que el lobby se estabilice
const ELECT_DEADLINE := 8.0   # sin filas completas, se queda el host actual


func _lobby_tick(delta: float) -> void:
	if Net.probe_port > 0:
		Net.poll_probe_server()
	if not elect or not Net.online or elect_done or migrated:
		return
	elect_t += delta
	if not probe_sent and elect_t >= ELECT_DELAY:
		probe_sent = true
		_measure_row()
	if not Net.is_host or not probe_sent:
		return
	if elect_t >= ELECT_DEADLINE or _rows_complete():
		elect_done = true
		_elect_now()


## Solo se puede elegir cuando TODAS las filas cubren a TODOS los peers: una fila
## vieja (medida antes de que entrara alguien) dejaría fuera a un candidato.
func _rows_complete() -> bool:
	if peer_addrs.size() < 2:
		return false
	for id in peer_addrs.keys():
		var row: Dictionary = probe_rows.get(int(id), {})
		for o in peer_addrs.keys():
			if int(o) == int(id):
				continue
			if not row.has(int(o)) or int(row[int(o)]) < 0:
				return false
	return true


## Mide el RTT contra todos y manda la fila al host (el host se la guarda).
func _measure_row() -> void:
	var targets: Array = []
	for id in peer_addrs.keys():
		if int(id) == player.net_id:
			continue
		targets.append(peer_addrs[id])
	if targets.is_empty():
		return
	var gen := elect_gen
	var row: Dictionary = await Net.probe_all(targets)
	if gen != elect_gen:
		return  # el lobby cambió mientras medíamos: la fila ya no vale
	print("[elect] J%d fila: %s" % [player.net_id, str(row)])
	if Net.is_host:
		probe_rows[player.net_id] = row
	else:
		rpc_probe_row.rpc_id(1, row)


@rpc("any_peer", "call_remote", "reliable")
func rpc_probe_row(row: Dictionary) -> void:
	if not Net.is_host:
		return
	probe_rows[multiplayer.get_remote_sender_id()] = row


## Cada peer anuncia cómo llegar a su puerto de sondeo. El host reparte la lista.
@rpc("any_peer", "call_remote", "reliable")
func rpc_hello(ips: Array, probe_p: int) -> void:
	if not Net.is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	peer_addrs[id] = { "id": id, "ips": ips, "port": probe_p }
	_broadcast_addrs()
	if not migrated:
		rpc_elect_reset.rpc()


func _broadcast_addrs() -> void:
	var list: Array = []
	for id in peer_addrs.keys():
		list.append(peer_addrs[id])
	rpc_addrs.rpc(list)


@rpc("authority", "call_remote", "reliable")
func rpc_addrs(list: Array) -> void:
	peer_addrs.clear()
	for e in list:
		peer_addrs[int(e.id)] = e


@rpc("authority", "call_local", "reliable")
func rpc_elect_reset() -> void:
	if migrated or Net.elected:
		return
	elect_gen += 1
	elect_t = 0.0
	probe_sent = false
	elect_done = false
	probe_rows.clear()
	if Net.is_host and not peer_addrs.has(player.net_id):
		peer_addrs[player.net_id] = {
			"id": player.net_id, "ips": Net.local_addresses(), "port": Net.probe_port }


func _elect_now() -> void:
	var ids: Array = peer_addrs.keys()
	var matrix := {}
	for c in ids:
		var row: Dictionary = probe_rows.get(int(c), {})
		var full := true
		for o in ids:
			if int(o) == int(c):
				continue
			if not row.has(int(o)):
				full = false
				break
		if full and row.size() > 0:
			matrix[int(c)] = row
	Net.elected = true
	if matrix.is_empty():
		print("[elect] sin filas completas: se queda J%d" % player.net_id)
		return
	var winner: int = Net.pick_host(matrix, player.net_id)
	if forced_host == -1:
		for i in ids:
			if int(i) != player.net_id:
				winner = int(i)
				break
	elif forced_host > 0:
		winner = forced_host
	print("[elect] matriz=%s  gana J%d (peor %.0f ms)" % [
		str(matrix), winner, _worst_rtt(matrix, winner)])
	if winner == player.net_id:
		if hud != null:
			hud.announce("HOST: TÚ")
		# que todos sepan que la elección terminó, aunque el host no cambie
		rpc_elected_done.rpc()
		return
	_migrate(winner)


@rpc("authority", "call_remote", "reliable")
func rpc_elected_done() -> void:
	Net.elected = true


func _worst_rtt(matrix: Dictionary, id: int) -> float:
	var row: Dictionary = matrix.get(id, {})
	var worst := 0
	for o in row.keys():
		worst = maxi(worst, int(row[o]))
	return float(worst)


## Host -> todos: el host elegido es otro. Se recarga la escena y todos arrancan
## contra él (él como listen server). Cuesta un par de segundos, pero estamos en
## el lobby y no en mitad de la partida.
func _migrate(winner: int) -> void:
	if migrated:
		return
	rpc_migrate.rpc(winner, elect_port)


@rpc("authority", "call_local", "reliable")
func rpc_migrate(winner: int, target_port: int) -> void:
	if migrated:
		return
	migrated = true
	# la elección ya está hecha: al recargar la escena nadie vuelve a votar
	Net.elected = true
	var i_am := winner == int(player.net_id)
	var entry: Dictionary = peer_addrs.get(winner, {})
	var ip := "127.0.0.1"
	if entry.has("ips") and not (entry.ips as Array).is_empty():
		ip = str((entry.ips as Array)[0])
	print("[elect] migrando a J%d (%s:%d)%s" % [
		winner, ip, target_port, "  [soy el nuevo host]" if i_am else ""])
	if hud != null:
		hud.announce("MIGRANDO DE HOST…")
	# el RPC va en reliable pero ENet lo envía en el siguiente tick: si cerramos
	# el socket de inmediato, los clientes no llegan a enterarse.
	await get_tree().create_timer(0.3).timeout
	Net.stop_probe_server()
	Net.leave()
	if i_am:
		await get_tree().create_timer(0.8).timeout
		Net.resume_mode = "host"
		Net.resume_port = target_port
	else:
		await get_tree().create_timer(1.6).timeout
		Net.resume_mode = "client"
		Net.resume_ip = ip
		Net.resume_port = target_port
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- combate online
#
# El host es el único que lleva la salud. El tirador solo informa "le di a JX en
# este punto"; el host valida (daño máximo, cadencia, línea de visión) y
# transmite la salud resultante. La muerte y el marcador también salen del host,
# así que la víctima ya no puede decidir si muere.

const HIT_COOLDOWN := 0.045      # 45 ms: por debajo del ciclo real del rifle
const HIT_GRACE := 1.5           # margen por el retraso de interpolación
const SPAWN_PROTECT := 2.5

var hp_by_id := {}               # peer_id -> vida (solo host)
var shot_at := {}                # peer_id -> último disparo validado
var protect_until := {}          # peer_id -> instante en que acaba la invulnerabilidad
var dmg_at := {}                 # peer_id -> último daño recibido (para la regen)
var hp_sent := {}                # peer_id -> última vida transmitida (aún)


## Punto de entrada único del daño entre jugadores.
func report_hit(shooter: int, victim: int, amount: float, point: Vector3) -> void:
	if not Net.online or match_over:
		return
	if Net.is_host:
		_server_hit(shooter, victim, amount, point)
	else:
		rpc_report_hit.rpc_id(1, victim, amount, point)


## Cliente -> host. El tirador real es el remitente del paquete, no un campo del
## mensaje: así nadie puede atribuirse bajas ajenas.
@rpc("any_peer", "call_remote", "reliable")
func rpc_report_hit(victim: int, amount: float, point: Vector3) -> void:
	if not Net.is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = player.net_id
	_server_hit(sender, victim, amount, point)


func _server_hit(shooter: int, victim: int, amount: float, point: Vector3) -> void:
	if shooter == victim or match_over:
		return
	var sh = peers.get(shooter)
	var vi = peers.get(victim)
	if sh == null or vi == null or not vi.alive:
		return
	var now := Time.get_ticks_msec() * 0.001
	if now < protect_until.get(victim, 0.0):
		return
	if amount <= 0.0 or amount > WeaponScript.DAMAGE * WeaponScript.HEADSHOT_MULT + 0.01:
		_net_reject("daño imposible (%.1f)" % amount)
		return
	if now - shot_at.get(shooter, -10.0) < HIT_COOLDOWN:
		_net_reject("cadencia")
		return
	shot_at[shooter] = now

	# línea de visión con margen: el host ve al tirador ~100 ms tarde
	var from: Vector3 = sh.global_position + Vector3(0.0, 1.55, 0.0)
	if from.distance_to(point) > WeaponScript.RANGE:
		_net_reject("fuera de alcance")
		return
	# lag compensation: el impacto se valida contra la pose que el tirador veía
	# (su RTT completo + la ventana de interpolación), no contra la actual.
	var lag := clampf(Net.peer_rtt_ms(shooter) * 0.001 + PlayerScript.NET_INTERP, 0.0, 0.5)
	var past: Dictionary = vi.sample_state(now - lag)
	var body: Vector3 = past.pos
	if point.distance_to(body + Vector3(0.0, 1.0, 0.0)) > 2.5:
		_net_reject("el punto no es el cuerpo")
		return
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, point, 1, [sh.get_rid(), vi.get_rid()])
	var blocked := space.intersect_ray(q)
	if not blocked.is_empty() and from.distance_to(blocked.position) < from.distance_to(point) - HIT_GRACE:
		_net_reject("pared")
		return

	var hp: float = float(hp_by_id.get(victim, vi.MAX_HEALTH)) - amount
	hp_by_id[victim] = maxf(hp, 0.0)
	dmg_at[victim] = now
	rpc_hp.rpc(victim, maxf(hp, 0.0))
	hp_sent[victim] = maxf(hp, 0.0)
	if hp <= 0.0:
		# rpc_kill es call_local: el host también pasa por register_kill
		rpc_kill.rpc(shooter, victim)
	if net_log:
		print("[net] J%d hitea a J%d  dmg=%.0f  hp=%.0f" % [shooter, victim, amount, maxf(hp, 0.0)])


func _net_reject(why: String) -> void:
	if net_log:
		print("[net] golpe rechazado: ", why)


## Host -> todos. La víctima local reproduce el daño; los remotos solo actualizan
## el número que muestra su HUD.
@rpc("authority", "call_local", "reliable")
func rpc_hp(victim: int, hp: float) -> void:
	var p = peers.get(victim)
	if p != null:
		p.apply_net_health(hp)


## Host -> todos. Fija el resultado de la baja (marcador + killfeed) y marca al
## muerto en todas las copias.
@rpc("authority", "call_local", "reliable")
func rpc_kill(killer: int, victim: int) -> void:
	var p = peers.get(victim)
	if p != null:
		p.alive = false
		p.health = 0.0
		if p.net_sprite != null:
			p.net_sprite.visible = false
	register_kill(killer, victim)


## La víctima avisa de que ya reapareció (su cliente manda el respawn porque el
## movimiento es suyo). El host reabre su vida y lo anuncia al resto.
func report_respawn(id: int) -> void:
	if not Net.online:
		return
	if Net.is_host:
		var p = peers.get(id)
		if p != null:
			_server_respawn(id, p.global_position)
	else:
		rpc_report_respawn.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func rpc_report_respawn() -> void:
	if not Net.is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = player.net_id
	var p = peers.get(sender)
	if p == null:
		return
	_server_respawn(sender, p.global_position)


func _server_respawn(id: int, pos: Vector3) -> void:
	hp_by_id[id] = _max_hp()
	hp_sent[id] = _max_hp()
	protect_until[id] = Time.get_ticks_msec() * 0.001 + SPAWN_PROTECT
	rpc_respawn.rpc(id, pos)


## Regen autoritativa: el host sube la vida y la transmite cuando cambia el
## entero, así el cliente no puede curarse a sí mismo.
func _host_regen(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for id in hp_by_id.keys():
		var p = peers.get(id)
		if p == null or not p.alive:
			continue
		var hp: float = hp_by_id[id]
		if hp <= 0.0 or hp >= p.MAX_HEALTH:
			continue
		if now - dmg_at.get(id, -100.0) < p.REGEN_DELAY:
			continue
		hp = minf(p.MAX_HEALTH, hp + p.REGEN_RATE * delta)
		hp_by_id[id] = hp
		if int(hp) != int(hp_sent.get(id, -1.0)):
			hp_sent[id] = hp
			rpc_hp.rpc(id, hp)


@rpc("authority", "call_local", "reliable")
func rpc_respawn(id: int, pos: Vector3) -> void:
	var p = peers.get(id)
	if p == null:
		return
	if p.is_local:
		p.health = p.MAX_HEALTH
		return
	p.apply_net_respawn(pos)


func _max_hp() -> float:
	return player.MAX_HEALTH if player != null else 100.0


func _save_shot() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(shot_path)
	print("[shot] ", shot_path, " err=", err)
	print("[fps] ", Engine.get_frames_per_second())
	print("[img] ", _image_stats(img))
	get_tree().quit()


## Estadísticas para validar la exposición sin mirar la captura a ojo.
func _image_stats(img: Image) -> String:
	var w := img.get_width()
	var h := img.get_height()
	var mx := 0.0
	var sum := 0.0
	var dark := 0
	var count := 0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var p := img.get_pixel(x, y)
			var l: float = 0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b
			mx = maxf(mx, l)
			sum += l
			if l < 0.02:
				dark += 1
			count += 1
	return "max=%.3f avg=%.3f black=%.1f%%" % [mx, sum / float(count), 100.0 * dark / float(count)]


# ---------------------------------------------------------------- entorno

func _setup_environment() -> void:
	var mode := "full"
	var amb := -1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--env="):
			mode = arg.substr(6)
		elif arg.begins_with("--amb="):
			amb = arg.substr(6).to_float()

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.010, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.46, 0.62)
	env.ambient_light_energy = 0.55
	if amb >= 0.0:
		env.ambient_light_energy = amb
	if mode == "bare":
		var we0 := WorldEnvironment.new()
		we0.environment = env
		add_child(we0)
		return

	var tm := "filmic"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tm="):
			tm = arg.substr(5)
	match tm:
		"aces": env.tonemap_mode = Environment.TONE_MAPPER_ACES
		"agx": env.tonemap_mode = Environment.TONE_MAPPER_AGX
		"linear": env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_: env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 1.0

	if mode in ["glow", "full"]:
		env.glow_enabled = true
		env.glow_intensity = 0.6
		env.glow_bloom = 0.08
		env.glow_hdr_threshold = 1.4
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	if mode in ["ssao", "full"]:
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.8
		env.ssao_power = 1.4

	if mode in ["fog", "full", "glow"]:
		env.fog_enabled = true
		env.fog_light_color = Color(0.10, 0.13, 0.18)
		env.fog_light_energy = 0.6
		env.fog_density = 0.018
		env.fog_aerial_perspective = 0.4
		env.fog_sky_affect = 0.0

	if mode == "full":
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(0.55, 0.60, 0.70)
		env.volumetric_fog_length = 34.0
		env.volumetric_fog_anisotropy = 0.4

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 1.05
	env.adjustment_brightness = 0.98

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


# ---------------------------------------------------------------- input

func _setup_input() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("jump", KEY_SPACE)
	_key("sprint", KEY_SHIFT)
	_key("reload", KEY_R)
	_key("pause", KEY_ESCAPE)
	_key("scoreboard", KEY_TAB)
	_key("slot_1", KEY_1)
	_key("slot_2", KEY_2)
	_key("last_weapon", KEY_Q)
	_mouse("fire", MOUSE_BUTTON_LEFT)
	_mouse("aim", MOUSE_BUTTON_RIGHT)


func _key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)