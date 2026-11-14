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
var shot_taken := false
var demo_fire := false
## logs de red para depurar el netcode (--net-log)
var net_log := false
## prueba automática del daño autoritativo (--hit-test)
var hit_test := false
var hit_test_t := 0.0
var demo_t := 0.0

# --- red
var net_mode := ""
var net_ip := ""
var net_port := Net.DEFAULT_PORT
var peers := {}  # peer_id -> Player
var scores := {}  # peer_id -> kills
var spawn_override := -1
var offline_spawn := Vector3(0, 0.2, 8)


func _ready() -> void:
	_setup_input()
	_setup_environment()

	var data: Dictionary = LevelBuilder.build(self)
	spawn_points = data.spawn_points
	offline_spawn = data.player_spawn

	_parse_net_args()
	if net_mode != "":
		Net.peer_joined.connect(_on_peer_joined)
		Net.peer_left.connect(_on_peer_left)
		Net.connected_ok.connect(_on_net_connected)
		Net.connect_failed.connect(_on_net_failed)
		if net_mode == "host":
			Net.start_host(net_port)
		else:
			Net.start_client(net_ip, net_port)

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

	if shot_path != "":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hint_t = 0.0
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	wave_delay = 1.2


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

	# captura para iterar arte
	if shot_path != "" and not shot_taken:
		shot_frames += 1
		if shot_frames >= 75:
			shot_taken = true
			_save_shot()

	# modo demo: dispara solo, para revisar feedback en capturas
	if demo_fire and player.alive and player.weapon != null:
		demo_t -= delta
		if demo_t <= 0.0 and player.weapon.ammo > 0:
			demo_t = 0.11
			player.weapon._fire()

	# prueba del daño autoritativo: pide una baja por segundo al primer rival
	if hit_test and Net.online:
		hit_test_t -= delta
		if hit_test_t <= 0.0 and player.alive:
			for id in peers.keys():
				if id == player.net_id:
					continue
				var other = peers[id]
				if other != null and other.alive:
					report_hit(player.net_id, id, WeaponScript.DAMAGE,
						other.global_position + Vector3(0.0, 1.0, 0.0))
					hit_test_t = 1.0
					break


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
	if net_log:
		print("[net] baja J%d -> J%d  (marcador %s)" % [killer, victim, str(scores)])
	if hud != null:
		hud.killfeed(killer, victim)
		if killer == player.net_id:
			hud.announce("BAJA")
	_update_score()


func _update_score() -> void:
	if hud == null:
		return
	var ids: Array = scores.keys()
	ids.sort_custom(func(a, b): return scores[a] > scores[b])
	var parts: Array[String] = []
	for id in ids:
		parts.append("J%d %d" % [id, scores[id]])
	hud.set_score("   ·   ".join(parts))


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
	if not Net.online:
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
	if shooter == victim:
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