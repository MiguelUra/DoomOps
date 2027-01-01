extends Node3D
## Bootstrap del juego: entorno, nivel, jugador, HUD y loop de oleadas.
## Orden de arranque pensado para poder enchufar netcode después sin tocar el
## controller ni el HUD.

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const HudScript := preload("res://scripts/hud.gd")
const WeaponScript := preload("res://scripts/weapon.gd")
const OperationScript := preload("res://scripts/operation.gd")
const GameOptions := preload("res://scripts/game_options.gd")
const TeamMatch := preload("res://scripts/team_match.gd")
const ShootingRange := preload("res://scripts/shooting_range.gd")
const MapLighting := preload("res://scripts/map_lighting.gd")
const DedicatedRound := preload("res://scripts/online/round.gd")
const BASE_MAP := "base"
const TOWN_MAP := "pueblo"
const COLONIAL_MAP := "colonial"
const ORBITAL_MAP := "orbital"
const RANGE_MAP := "range"
const MAPS := {BASE_MAP: "res://scenes/level.tscn", TOWN_MAP: "res://scenes/pueblo.tscn",
	COLONIAL_MAP: "res://scenes/colonial.tscn", ORBITAL_MAP: "res://scenes/orbital.tscn",
	RANGE_MAP: "res://scenes/range.tscn"}
const TOWN_NAME := "Santa Jacinta"
const TEAM_MAPS := {TOWN_MAP: TOWN_NAME, COLONIAL_MAP: "Zona Colonial", ORBITAL_MAP: "Estación Espacial"}

var player
var hud
var operation: OperationScript
var team_match: TeamMatch
var practice: ShootingRange
var town_route := -1
var title_camera: Camera3D
var options := GameOptions.new()
var options_dirty := false
var spawn_points: Array[Vector3] = []
var map_id := BASE_MAP
var level: Node3D
var world_environment: WorldEnvironment
var exploring := false

var wave := 0
var score := 0
var alive_enemies := 0
var spawn_queue: Array[Vector3] = []
var spawn_timer := 0.0
var wave_delay := 0.0
var respawn_timer := 0.0
var wave_spawned: Array[Vector3] = []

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
var online_round: DedicatedRound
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


var classes := preload("res://scripts/loadout_classes.gd").new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--dedicated-manifest="):
			Engine.max_fps = Engine.physics_ticks_per_second
			_setup_online_round()
			if not online_round.boot(arg.trim_prefix("--dedicated-manifest=")):
				push_error("No se pudo iniciar el servidor dedicado.")
				get_tree().quit(1)
			return
	var joining_room := not Online.assignment.is_empty()
	var show_title := not joining_room and DisplayServer.get_name() != "headless" and (
		args.is_empty() or (args.size() == 1 and args[0].begins_with("--online-api=")))
	if joining_room:
		# La pausa del menú se conserva al recargar la escena.
		get_tree().paused = false
		_setup_online_round()
	var requested_map := TOWN_MAP if show_title or "--tdm" in args or "--zone" in args or "--ffa" in args else BASE_MAP
	for arg in args:
		if arg.begins_with("--map="):
			requested_map = arg.substr(6)
	if Net.resume_map != "":
		requested_map = Net.resume_map
		Net.resume_map = ""
	_load_map(requested_map)

	_parse_net_args()
	if joining_room:
		net_mode = "client"
		net_ip = str(Online.assignment.host)
		net_port = int(Online.assignment.port)
		Net.dedicated = true
		Net.server_lost.connect(_on_net_failed)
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
			if not Net.start_client(net_ip, net_port) and joining_room:
				Online.call_deferred("leave_match", "No se pudo abrir la conexión con la partida.")
				return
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
	options.load_saved()
	options.apply(player, get_viewport())

	hud = HudScript.new()
	hud.main = self
	add_child(hud)
	hud.bind(player)
	player.hud = hud
	operation = OperationScript.new()
	add_child(operation)
	team_match = TeamMatch.new()
	add_child(team_match)
	practice = ShootingRange.new()
	add_child(practice)
	if Net.online:
		hud.set_online(peers.size())
	if joining_room:
		hud.announce("ESPERANDO JUGADORES")
		get_tree().create_timer(50.0).timeout.connect(func():
			if not online_round.started and Net.dedicated:
				Online.leave_match("La partida no pudo reunir a todos los jugadores."))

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
	var empty_reload := "--reload-empty" in OS.get_cmdline_user_args()
	if "--reload" in OS.get_cmdline_user_args() or empty_reload:
		player.weapon.ammo = 0 if empty_reload else maxi(1, player.weapon.data.mag / 2)
		player.weapon.start_reload()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--reload-phase="):
			var rp_arg := clampf(arg.substr(15).to_float(), 0.0, 1.0)
			player.weapon.ammo = 0 if empty_reload else maxi(1, player.weapon.data.mag / 2)
			player.weapon.reloading = true
			player.weapon.reload_t = (1.0 - rp_arg) * player.weapon.reload_duration()
			player.weapon.set_process(false)

	if shot_path != "":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not joining_room:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	wave_delay = 1.2
	if net_mode == "":
		if "--tdm" in args or "--zone" in args or "--ffa" in args:
			start_team_match("--zone" in args, 1, requested_map, "--ffa" in args)
		elif "--range" in args:
			start_practice()
		elif "--town-mission" in args or "--town-mission-east" in args:
			start_town_operation(1 if "--town-mission-east" in args else 0)
		elif "--mission" in args:
			select_offline_mode(true)
		elif "--explore" in args:
			exploring = true
	await _warm_shot_effects()
	if net_mode == "" and show_title:
		hud.show_mode_menu()
		if not Online.notice.is_empty():
			hud.open_online_menu()


func _setup_online_round() -> void:
	online_round = DedicatedRound.new()
	online_round.name = "OnlineRound"
	online_round.game = self
	add_child(online_round)
	if Online.assignment.is_empty():
		Net.peer_joined.connect(online_round.peer_entered)
		Net.peer_left.connect(online_round.peer_left)


func _warm_shot_effects() -> void:
	# Compatibility compila las variantes al dibujarlas por primera vez.
	if (DisplayServer.get_name() == "headless" or not RenderingServer.render_loop_enabled
			or RenderingServer.get_current_rendering_method() != "gl_compatibility"):
		return
	var active_camera := get_viewport().get_camera_3d()
	if active_camera == null:
		return

	var loading_layer := CanvasLayer.new()
	loading_layer.name = "ShotEffectsLoading"
	loading_layer.layer = 100
	add_child(loading_layer)
	var cover := ColorRect.new()
	cover.color = Color("#111820")
	loading_layer.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var previous_mouse := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var preview: Node3D = player.weapon.make_impact_preview()
	preview.process_mode = Node.PROCESS_MODE_ALWAYS
	active_camera.add_child(preview)
	var weapon_viewport: SubViewport = player.vm_view
	var previous_update_mode := weapon_viewport.render_target_update_mode
	weapon_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var flash: Sprite3D = player.viewmodel.flash
	flash.show()
	player.eject_case()

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	flash.hide()
	player.view_casings.clear()
	weapon_viewport.render_target_update_mode = previous_update_mode
	preview.queue_free()
	loading_layer.queue_free()
	Input.mouse_mode = previous_mouse


func _load_map(id: String) -> void:
	if not MAPS.has(id):
		push_warning("Mapa desconocido: " + id)
		id = BASE_MAP
	if level != null and map_id == id:
		return
	if level != null:
		remove_child(level)
		level.queue_free()
	map_id = id
	level = (load(MAPS[id]) as PackedScene).instantiate()
	level.name = "Nivel"
	add_child(level)
	var headless_server := online_round != null and Online.assignment.is_empty()
	if not headless_server:
		MapLighting.apply(level, map_id, PlayerScript.ViewmodelScript.VISUAL_LAYER)
	offline_spawn = level.get_node("Apariciones/Jugador").global_position
	spawn_points.clear()
	for marker in level.get_node("Apariciones/Combate").get_children():
		if marker is Marker3D:
			spawn_points.append(marker.global_position)
	if spawn_points.is_empty():
		spawn_points.append(offline_spawn)

	if not headless_server:
		_setup_environment()
	if is_instance_valid(player):
		player.set_viewmodel_map(map_id)
	if hud != null:
		hud.set_minimap_level(level, offline_spawn)
	print("[map] ", map_id)


## QA del cambio de armas (--weapon-test). Corre dentro del juego para tener los
## autoloads y el HUD reales; imprime una línea por comprobación y sale.
func _weapon_self_test() -> void:
	var p = player
	_wt(p.weapons.size() == (4 if Net.online else WeaponScript.RELAMPAGO_SLOT + 1), "ranuras disponibles (%d)" % p.weapons.size())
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
	_wt(is_equal_approx(p.switch_t, p.weapon.data.draw_time), "bloqueo de cambio activo")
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
	p.equip(p.weapons.size())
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

	# Miras y recargas de ambas armas.
	for model in p.viewmodels:
		var label: String = model.weapon_id
		if label == "knife":
			continue
		model.pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)
		var support_at_rest := _weapon_test_support_position(model)
		var camera_3d := model.get_parent() as Camera3D
		model.pose(1.0, Vector2(0.015, -0.01), 1.0, 0.0, false, 0.0)
		var target: Vector2 = camera_3d.get_viewport().get_visible_rect().size * 0.5
		var front := camera_3d.unproject_position(model.to_global(model.sight_point))
		var rear := camera_3d.unproject_position(model.to_global(model.rear_sight))
		_wt(front.distance_to(target) < 0.01 and rear.distance_to(target) < 0.01,
			label + ": mira delantera y trasera centradas")
		if model.shotgun:
			var semiauto: bool = label == "cenzontle"
			model.pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0, false, 0.0, 0.20 if semiauto else 0.52)
			if semiauto:
				_wt(model.bolt.position.z > 0.02 and _weapon_test_support_position(model).distance_to(model.hand_rest) < 0.001,
					"Cenzontle cicla la pieza móvil con la mano fija en el guardamanos")
			else:
				_wt(model.bolt.position.z > 0.08, "la corredera cicla al disparar")
			model.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.56)
			_wt(model.mag.visible, "cartucho visible durante la inserción")
			model.pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)
			_wt(not model.mag.visible and model.bolt.position.is_zero_approx(), "escopeta vuelve al reposo")
			continue
		if model.pistol:
			model.pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0, false, 0.0, 1.0, true)
			_wt(model.bolt.position.z > 0.03, label + ": mantiene abierta la corredera en vacío")
		model.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.30)
		var magazine_height: float = model.mag.position.y - model.mag_seat.y
		_wt(model.mag.visible and (magazine_height > 0.05 if model.top_mag else magazine_height < -0.05),
			label + ": el cargador se separa en la dirección prevista")
		if model.arms != null:
			var grip_tolerance := 0.018 if label == "rifle" else 0.001
			_wt(_weapon_test_support_position(model).distance_to(model.mag.transform * model.mag_grip) < grip_tolerance,
				label + ": la mano acompaña al cargador")
		model.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.43)
		_wt(not model.mag.visible, label + ": el cargador cambia fuera de cuadro")
		for boundary in [0.39, 0.48]:
			model.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, boundary - 0.001)
			var hand_before := _weapon_test_support_position(model)
			model.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, boundary + 0.001)
			_wt(hand_before.distance_to(_weapon_test_support_position(model)) < 0.005,
				label + ": la mano mantiene continuidad en el intercambio")
		model.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.82, true)
		_wt(model.mag.visible and model.mag.position.is_equal_approx(model.mag_seat)
			and model.bolt.position.z > 0.01, label + ": gesto de recarga en vacío")
		model.pose(0.0, Vector2.ZERO, 0.0, 0.0, true, 0.82)
		_wt(model.bolt.position.is_zero_approx(), label + ": gesto omitido en recarga parcial")
		model.pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)
		_wt(model.mag.visible and model.mag.position.is_equal_approx(model.mag_seat)
			and model.bolt.position.is_zero_approx()
			and (model.arms == null or _weapon_test_support_position(model).distance_to(support_at_rest) < 0.001),
			label + ": la pose vuelve al estado normal")

	if WeaponScript.CONDOR_SLOT < p.viewmodels.size():
		var condor = p.viewmodels[WeaponScript.CONDOR_SLOT]
		condor.set_build({"muzzle": "compensator"})
		var muzzle_bounds: AABB = condor.attachments["muzzle"].get_aabb()
		var barrel_front: float = condor.body.get_aabb().position.z
		_wt(muzzle_bounds.position.z < barrel_front - 0.05
			and absf(muzzle_bounds.end.z - barrel_front) < 0.006
			and condor.flash.position.z < muzzle_bounds.position.z,
			"Cóndor 50: compensador asentado en la boca y destello al frente")
		condor.set_build({})
		_wt(condor.flash.position.is_equal_approx(condor.stock_flash_position),
			"Cóndor 50: retirar el compensador restaura el destello de serie")

	# presets: SMG más rápida, menos daño y alcance, recarga antes
	var rifle = p.weapons[0].data
	var smg = p.weapons[1].data
	_wt(smg.rpm > rifle.rpm, "SMG con más cadencia (%.0f > %.0f)" % [smg.rpm, rifle.rpm])
	_wt(smg.damage < rifle.damage, "SMG con menos daño (%.0f < %.0f)" % [smg.damage, rifle.damage])
	_wt(smg.range < rifle.range, "SMG de menor alcance (%.0f < %.0f)" % [smg.range, rifle.range])
	_wt(smg.reload_time < rifle.reload_time, "SMG recarga antes")
	_wt(smg.mag == 32 and rifle.mag == 30, "cargadores 30/32")
	_wt(p.weapons[1].display_name() == "MP5", "nombre visible MP5")
	var class_config := preload("res://scripts/loadout_classes.gd")
	var mp5_modified := WeaponScript.smg_data()
	var arista := WeaponScript.arista_data()
	var mp5_base_mag := mp5_modified.mag
	var mp5_base_reload := mp5_modified.reload_time
	var arista_base_mag := arista.mag
	class_config.configure(mp5_modified, 3)
	_wt(mp5_modified.mag == mp5_base_mag + maxi(2, roundi(mp5_base_mag * 0.35))
		and is_equal_approx(mp5_modified.reload_time, mp5_base_reload * 1.15),
		"la copia equipada recibe el cargador ampliado")
	_wt(WeaponScript.smg_data().mag == mp5_base_mag
		and is_equal_approx(WeaponScript.smg_data().reload_time, mp5_base_reload)
		and WeaponScript.arista_data().mag == arista_base_mag and arista.mag == arista_base_mag,
		"el accesorio de la MP5 respeta ambas fichas guardadas")
	_wt(is_equal_approx(smg.spread_ads, arista.spread_ads)
		and is_equal_approx(smg.recoil_recovery, arista.recoil_recovery)
		and is_equal_approx(smg.hip_recoil, arista.hip_recoil),
		"MP5 y Arista resuelven el manejo del perfil común")
	var arista_spread := arista.spread_ads
	mp5_modified.spread_ads += 0.001
	_wt(is_equal_approx(arista.spread_ads, arista_spread)
		and is_equal_approx(WeaponScript.smg_data().spread_ads, arista_spread),
		"el perfil SMG queda aislado de las copias en partida")
	# el host debe aceptar el ciclo real de la SMG y su daño máximo
	_wt(HIT_COOLDOWN <= 60.0 / smg.rpm, "el host acepta la cadencia de la SMG")
	_wt(smg.damage * smg.headshot_mult <= WeaponScript.DAMAGE * WeaponScript.HEADSHOT_MULT,
		"el daño máximo de la SMG pasa la validación del host")

	for firearm in p.weapons:
		var profile = firearm.data
		if profile.far_damage <= 0.0:
			continue
		var midpoint: float = (profile.falloff_range.x + profile.falloff_range.y) * 0.5
		_wt(is_equal_approx(firearm.damage_at_distance(profile.falloff_range.x), profile.damage)
			and is_equal_approx(firearm.damage_at_distance(midpoint), (profile.damage + profile.far_damage) * 0.5)
			and is_equal_approx(firearm.damage_at_distance(profile.falloff_range.y), profile.far_damage),
			profile.display + ": daño cercano, intermedio y lejano")
		firearm.ammo = 0
		firearm.start_reload()
		firearm._advance_reload(profile.reload_time)
		_wt(firearm.reloading and firearm.ammo == 0 and firearm.reload_progress() < 1.0,
			profile.display + ": recargar en vacío tiene tiempo adicional")
		firearm._advance_reload(profile.empty_reload_extra + 0.01)
		_wt(not firearm.reloading and firearm.ammo == profile.mag,
			profile.display + ": la recarga en vacío se completa")

	var max_network_damage := WeaponScript.DAMAGE * WeaponScript.HEADSHOT_MULT
	for profile in WeaponScript.loadout(false):
		var damage_multiplier := maxf(profile.headshot_mult, profile.upper_torso_mult)
		_wt(profile.damage * damage_multiplier * profile.pellets <= max_network_damage,
			profile.display + ": daño máximo compatible con la validación online")

	p.equip(2)
	_wt(p.weapon.data.id == "pistol" and p.weapon.ammo == 7 and p.weapon.data.semi_auto, "1911 equipa siete balas")
	var pistol = p.weapon
	pistol.ammo -= 1
	pistol.fire_queued = true
	pistol.start_reload()
	_wt(pistol.reloading and not pistol.fire_queued, "iniciar una recarga descarta el disparo en cola")
	pistol._advance_reload(pistol.reload_duration())
	p.equip(3)
	var shotgun = p.weapon
	_wt(shotgun.data.id == "shotgun" and shotgun.ammo == 5, "escopeta equipa cinco cartuchos")
	var close_pellet_damage: float = shotgun.damage_at_distance(9.0)
	_wt(close_pellet_damage * 6 >= p.MAX_HEALTH and close_pellet_damage * 5 < p.MAX_HEALTH,
		"la escopeta offline necesita seis perdigones hasta nueve metros")
	_wt(is_equal_approx(shotgun.damage_at_distance(12.0), 11.75),
		"la escopeta offline hace 11,75 por perdigón a doce metros")
	_wt(is_equal_approx(shotgun.damage_at_distance(16.0), 6.5)
		and shotgun.damage_at_distance(20.0) < shotgun.damage_at_distance(16.0),
		"la escopeta offline empieza el tramo lejano a dieciséis metros")
	_wt(WeaponScript.loadout(false)[3].close_pellet_bonus == 0.0,
		"la escopeta online conserva su daño")
	shotgun.ammo = 0
	shotgun.start_reload()
	shotgun._advance_reload(shotgun.data.reload_time + 0.02)
	_wt(shotgun.ammo == 1 and shotgun.reloading, "la recarga añade un cartucho por ciclo")
	p.equip(2)
	p.equip(3)
	_wt(not shotgun.reloading and shotgun.ammo == 1, "el cambio conserva cartuchos ya insertados")
	p._update_stamina(p.SPRINT_SECONDS, true, true)
	_wt(p.stamina == 0.0 and p.sprint_exhausted, "el sprint agota la stamina")
	p._update_stamina(p.STAMINA_DELAY * 0.5, false, true)
	_wt(p.stamina == 0.0, "la recuperación tiene una pausa")
	p._update_stamina(p.STAMINA_RECOVERY + p.STAMINA_DELAY, false, true)
	_wt(p.stamina == 1.0 and p.sprint_exhausted, "Shift sostenido no reinicia el sprint agotado")
	p._update_stamina(0.01, false, false)
	_wt(not p.sprint_exhausted, "soltar Shift vuelve a habilitar el sprint")

	print("[weapon] fallos=%d" % wt_fails)
	get_tree().quit(1 if wt_fails > 0 else 0)


func _weapon_test_support_position(model: Node3D) -> Vector3:
	var skeleton: Skeleton3D = model.arms.skeleton
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("Brazo.L"))
	return model.to_local(skeleton.to_global(hand.origin))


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
	player.net_spawn_ready = not Net.online or Net.is_host
	player.name = "P_%d" % player.net_id
	player.died.connect(_on_player_died)
	add_child(player)
	player.set_viewmodel_map(map_id)
	if Net.online:
		var idx := absi(player.net_id) % spawn_points.size()
		if spawn_override >= 0:
			idx = spawn_override % spawn_points.size()
		_place_online_player(player, spawn_points[idx])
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


func _place_online_player(p, point: Vector3) -> void:
	p.set_spawn(point)
	if map_id == TOWN_MAP:
		p.spawn_yaw = PI if point.z < 0.0 else 0.0
		p.rotation.y = p.spawn_yaw
	else:
		p.face_center()


func _safe_town_spawn(id: int) -> Vector3:
	var best := _spawn_for(id)
	var best_score := -INF
	var space := get_world_3d().direct_space_state
	for point in spawn_points:
		var exposure := 0
		var nearest := 50.0
		for other_id in peers:
			var rival = peers[other_id]
			if other_id == id or not rival.alive:
				continue
			nearest = minf(nearest, point.distance_to(rival.global_position))
			var from: Vector3 = rival.global_position + Vector3.UP * 1.55
			var query := PhysicsRayQueryParameters3D.create(from, point + Vector3.UP * 1.45, 1)
			if space.intersect_ray(query).is_empty():
				exposure += 1
		var quality := minf(nearest, 37.0) - exposure * 50.0 + randf() * 2.0
		if nearest < 4.0:
			quality -= 200.0
		if quality > best_score:
			best_score = quality
			best = point
	return best


func _spawn_remote(id: int, point: Vector3) -> void:
	if not Net.online or id == multiplayer.get_unique_id() or peers.has(id):
		return
	var p = PlayerScript.new()
	p.is_local = false
	p.net_id = id
	p.net_log = net_log
	p.name = "P_%d" % id
	add_child(p)
	_place_online_player(p, point)
	peers[id] = p
	if Net.is_host:
		hp_by_id[id] = _max_hp()
		protect_until[id] = Time.get_ticks_msec() * 0.001 + SPAWN_PROTECT
	print("[net] jugador remoto %d" % id)
	if hud != null:
		hud.set_online(peers.size())


func _remove_remote(id: int) -> void:
	if online_round != null:
		online_round.equipment.erase(id)
	var n = peers.get(id)
	if n != null:
		n.queue_free()
		peers.erase(id)
	hp_by_id.erase(id)
	dmg_at.erase(id)
	protect_until.erase(id)
	shot_at.erase(id)
	_radar_shot_at.erase(id)
	if hud != null and Net.online:
		hud.minimap.forget_shot(id)
		hud.set_online(peers.size())


func _on_peer_joined(id: int) -> void:
	# En un cliente este señal también puede dispararse; el roster autoritativo
	# llega por RPC del host, así que aquí solo actúa el servidor.
	if not Net.is_host or Net.dedicated:
		return
	var point := _safe_town_spawn(id) if map_id == TOWN_MAP else _spawn_for(id)
	_spawn_remote(id, point)
	var roster := {}
	for k in peers:
		roster[k] = peers[k].global_position
		if k != id and k != player.net_id:
			rpc_spawn.rpc_id(k, id, point)
	rpc_roster.rpc_id(id, map_id, roster)
	if hud != null:
		hud.announce("JUGADOR %d ENTRA" % id)


func _on_peer_left(id: int) -> void:
	if Net.dedicated:
		return
	_remove_remote(id)
	if Net.is_host:
		rpc_despawn.rpc(id)
	if hud != null:
		hud.announce("JUGADOR %d SALE" % id)


func _on_net_connected() -> void:
	print("[net] conectado como ", multiplayer.get_unique_id())
	if hud != null:
		hud.announce("CONECTADO")
	if Net.dedicated:
		online_round.send_admission(str(Online.assignment.ticket))
		return
	if elect:
		rpc_hello.rpc_id(1, Net.local_addresses(), Net.probe_port)


func _on_net_failed() -> void:
	if Net.dedicated:
		var message := online_round.result_text() if match_over else "Se perdió la conexión con la partida."
		Online.leave_match(message)
		return
	if hud != null:
		hud.announce("NO SE PUDO CONECTAR")


@rpc("authority", "call_remote", "reliable")
func rpc_spawn(id: int, point: Vector3) -> void:
	_spawn_remote(id, point)


@rpc("authority", "call_remote", "reliable")
func rpc_roster(host_map: String, roster: Dictionary) -> void:
	if not player.net_spawn_ready:
		_load_map(host_map)
		var point: Vector3 = roster.get(player.net_id, _spawn_for(player.net_id))
		if spawn_override >= 0:
			point = spawn_points[spawn_override % spawn_points.size()]
		_place_online_player(player, point)
		player.velocity = Vector3.ZERO
		player.net_spawn_ready = true
	for id in roster:
		_spawn_remote(id, roster[id])


@rpc("authority", "call_remote", "reliable")
func rpc_despawn(id: int) -> void:
	_remove_remote(id)


func _process(delta: float) -> void:
	if online_round != null:
		if Net.is_host:
			online_round.tick(delta)
		elif match_over:
			match_end_t = maxf(0.0, match_end_t - delta)
		elif respawn_timer > 0.0:
			respawn_timer = maxf(0.0, respawn_timer - delta)
		return
	_lobby_tick(delta)
	if player == null:
		return

	# oleadas (solo offline: en MP0 los enemigos son locales y desincronizarían)
	if not Net.online and not migrated and not operation.active and not exploring and not team_match.active:
		if not spawn_queue.is_empty():
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				spawn_timer = 0.45
				_spawn_next_wave_enemy()
		elif alive_enemies == 0:
			wave_delay -= delta
			if wave_delay <= 0.0:
				_start_wave()

	# respawn
	if not player.alive and respawn_timer > 0.0:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			if not Net.online or map_id != TOWN_MAP:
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
	if demo_fire and player.alive and player.weapon != null and not player.weapon.reloading:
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
					var point: Vector3 = other.global_position + Vector3.UP
					var distance: float = player.camera.global_position.distance_to(point)
					var damage: float = player.weapon.damage_at_distance(distance) * player.weapon.data.pellets
					report_hit(player.net_id, id, damage, point)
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
	wave_spawned.clear()
	var count: int = mini(3 + wave, 9)
	var candidates := spawn_points.duplicate()
	candidates.shuffle()
	for i in range(count):
		spawn_queue.append(candidates[i % candidates.size()])
	spawn_timer = 0.0
	wave_delay = 0.0
	if hud != null and shot_path == "":
		hud.announce("OLEADA %d" % wave)
	print("[wave] ", wave, " enemigos=", count)


func _spawn_next_wave_enemy() -> void:
	var point := Vector3.INF
	for candidate in spawn_queue + spawn_points:
		if not _wave_spawn_is_safe(candidate):
			continue
		if not point.is_finite():
			point = candidate
		if candidate not in wave_spawned:
			point = candidate
			break
	if not point.is_finite():
		return
	var index := spawn_queue.find(point)
	spawn_queue.remove_at(maxi(index, 0))
	wave_spawned.append(point)
	_spawn_enemy(point, wave >= 2 and wave_spawned.size() % 3 == 2)


func _wave_spawn_is_safe(point: Vector3) -> bool:
	const MIN_DISTANCE := 7.5
	if not player.alive or player.global_position.distance_squared_to(point) < MIN_DISTANCE * MIN_DISTANCE:
		return false
	for enemy in get_tree().get_nodes_in_group("offline_enemies"):
		if enemy.alive and enemy.global_position.distance_squared_to(point) < 1.5 * 1.5:
			return false
	var target := point + Vector3.UP * 1.1
	if not player.camera.is_position_in_frustum(target):
		return true
	var query := PhysicsRayQueryParameters3D.create(player.camera.global_position, target, 1)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _spawn_enemy(pos: Vector3, runner := false) -> void:
	var e = EnemyScript.new()
	e.position = pos
	e.runner = runner
	e.add_to_group("offline_enemies")
	add_child(e)
	e.target = player
	e.died.connect(_on_enemy_died)
	e.fired.connect(hud.mark_enemy_shot.bind(e.get_instance_id()))
	alive_enemies += 1


func _on_enemy_died(value: int) -> void:
	alive_enemies = maxi(0, alive_enemies - 1)
	score += value
	if alive_enemies == 0 and spawn_queue.is_empty():
		wave_delay = 3.2


func _on_player_died() -> void:
	if team_match.active:
		return
	if operation.active:
		operation.on_player_died()
		return
	respawn_timer = 3.0
	if hud != null:
		hud.announce("")


func clear_offline_encounter() -> void:
	hud.minimap.clear_shots()
	for grenade in get_tree().get_nodes_in_group("thrown_grenades"):
		grenade.set_physics_process(false)
		grenade.queue_free()
	for enemy in get_tree().get_nodes_in_group("offline_enemies"):
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy.queue_free()
	spawn_queue.clear()
	wave_spawned.clear()
	alive_enemies = 0
	respawn_timer = 0.0


func reset_offline_player(pos: Vector3, yaw: float) -> void:
	player.set_spawn(pos)
	player.spawn_yaw = yaw
	player.respawn()
	hud.clear_damage()


func select_offline_mode(mission: bool, selected_map := BASE_MAP, exploration := false) -> void:
	practice.stop()
	town_route = -1
	team_match.stop()
	clear_offline_encounter()
	operation.stop()
	_load_map(selected_map)
	exploring = exploration
	wave = 0
	score = 0
	wave_delay = 1.2
	hud.close_offline_menu()
	hud.reset_round_ui(false)
	player.camera.make_current()
	reset_offline_player(offline_spawn, offline_yaw)
	if mission:
		operation.configure(self, level.get_node("Operacion"))
		operation.start()


func start_town_operation(route: int) -> void:
	select_offline_mode(false, TOWN_MAP, false)
	town_route = clampi(route, 0, 1)
	var layout := level.get_node("OperacionOeste" if town_route == 0 else "OperacionEste") as Node3D
	var entry := layout.get_node("Inicio") as Marker3D
	reset_offline_player(entry.global_position, entry.global_rotation.y)
	operation.configure(self, layout, "Mercado" if town_route == 0 else "Calle Alta")
	operation.start()


func restart_operation() -> void:
	if town_route >= 0:
		start_town_operation(town_route)
	else:
		select_offline_mode(true)


func start_practice() -> void:
	select_offline_mode(false, RANGE_MAP, true)
	practice.start(self)


func start_team_match(rotating := false, difficulty := 1, selected_map := TOWN_MAP, free_for_all := false) -> void:
	practice.stop()
	town_route = -1
	team_match.stop()
	clear_offline_encounter()
	operation.stop()
	_load_map(selected_map if TEAM_MAPS.has(selected_map) else TOWN_MAP)
	exploring = false
	hud.close_offline_menu()
	hud.reset_round_ui(true)
	player.camera.make_current()
	team_match.start(self, rotating and not free_for_all, difficulty, free_for_all)


func prepare_front_menu() -> void:
	practice.stop()
	town_route = -1
	team_match.stop()
	clear_offline_encounter()
	operation.stop()
	_load_map(TOWN_MAP)
	if title_camera == null:
		title_camera = Camera3D.new()
		title_camera.fov = 62.0
		add_child(title_camera)
	title_camera.position = Vector3(-3.7, 2.6, 8.8)
	title_camera.look_at(Vector3(0.6, 2.1, -6.7))
	title_camera.make_current()
	player.vm_rect.hide()


func retry_checkpoint() -> void:
	hud.close_offline_menu()
	operation.resume_checkpoint()


func apply_option(key: String, value: float) -> void:
	options.set_value(key, value)
	if key == "hud_text":
		hud.set_text_scale(options.values.hud_text / 100.0)
	else:
		options.apply(player, get_viewport())
	options_dirty = true


func save_options() -> void:
	if not options_dirty:
		return
	if options.save() == OK:
		options_dirty = false
	else:
		push_warning("No se pudieron guardar los ajustes de DOOM//OPS")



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
	if Net.dedicated:
		online_round.register_kill(killer, victim)
		return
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
	var positions := {}
	for id in peers.keys():
		hp_by_id[int(id)] = _max_hp()
		protect_until[int(id)] = Time.get_ticks_msec() * 0.001 + SPAWN_PROTECT
		if map_id == TOWN_MAP:
			var slot := positions.size()
			positions[id] = spawn_points[((slot % 2) * 4 + slot / 2) % spawn_points.size()]
	rpc_restart.rpc(positions)


@rpc("authority", "call_local", "reliable")
func rpc_restart(positions: Dictionary) -> void:
	scores.clear()
	deaths.clear()
	board.clear()
	uav_until.clear()
	_radar_shot_at.clear()
	_local_radar_shot_at = -RADAR_SHOT_INTERVAL_MS
	hud.minimap.clear_shots()
	match_over = false
	match_winner = 0
	match_end_t = 0.0
	board_t = 0.0
	if not player.alive:
		respawn_timer = 0.0
	if not positions.is_empty():
		for id in positions:
			rpc_respawn(id, positions[id])
	else:
		player.respawn()
	if Net.online and positions.is_empty():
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
	if Net.dedicated:
		return
	if not Net.is_host:
		return
	probe_rows[multiplayer.get_remote_sender_id()] = row


## Cada peer anuncia cómo llegar a su puerto de sondeo. El host reparte la lista.
@rpc("any_peer", "call_remote", "reliable")
func rpc_hello(ips: Array, probe_p: int) -> void:
	if Net.dedicated:
		return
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
	Net.resume_map = map_id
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
const RADAR_SHOT_INTERVAL_MS := 100
var _radar_shot_at := {}
var _local_radar_shot_at := -RADAR_SHOT_INTERVAL_MS


func report_weapon_fired() -> void:
	if not Net.online or match_over or not player.alive or not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var now := Time.get_ticks_msec()
	if now - _local_radar_shot_at < RADAR_SHOT_INTERVAL_MS:
		return
	_local_radar_shot_at = now
	if Net.is_host:
		_publish_radar_shot(player.net_id)
	else:
		rpc_report_weapon_fired.rpc_id(1)


@rpc("any_peer", "call_remote", "unreliable")
func rpc_report_weapon_fired() -> void:
	if Net.is_host and not Net.dedicated:
		_publish_radar_shot(multiplayer.get_remote_sender_id())


func _publish_radar_shot(id: int) -> void:
	var shooter = peers.get(id)
	var now := Time.get_ticks_msec()
	if match_over or not is_instance_valid(shooter) or not shooter.alive:
		return
	if now - int(_radar_shot_at.get(id, -RADAR_SHOT_INTERVAL_MS)) < RADAR_SHOT_INTERVAL_MS:
		return
	_radar_shot_at[id] = now
	rpc_radar_shot.rpc(id, shooter.global_position)


@rpc("authority", "call_local", "unreliable")
func rpc_radar_shot(id: int, position: Vector3) -> void:
	if hud != null and not match_over and id != player.net_id:
		if Net.dedicated and online_round.teams.get(id) == online_round.teams.get(player.net_id):
			return
		if Net.dedicated:
			Sfx.play_at("shot_far", position)
		hud.mark_enemy_shot(position, id)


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
	if not Net.is_host or Net.dedicated:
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

	_apply_network_damage(shooter, victim, amount, from, now)


func _apply_network_damage(shooter: int, victim: int, amount: float, from: Vector3, now: float) -> void:
	var hp := float(hp_by_id.get(victim, _max_hp())) - amount
	hp_by_id[victim] = maxf(hp, 0.0)
	dmg_at[victim] = now
	rpc_hp.rpc(victim, maxf(hp, 0.0), from)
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
func rpc_hp(victim: int, hp: float, source: Vector3) -> void:
	var p = peers.get(victim)
	if p != null:
		p.apply_net_health(hp, source)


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
	if not Net.is_host or Net.dedicated:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = player.net_id
	var p = peers.get(sender)
	if p == null:
		return
	_server_respawn(sender, p.global_position)


func _server_respawn(id: int, pos: Vector3) -> void:
	if map_id == TOWN_MAP and not Net.dedicated:
		if hp_by_id.get(id, 0.0) > 0.0:
			return
		pos = _safe_town_spawn(id)
	hp_by_id[id] = _max_hp()
	hp_sent[id] = _max_hp()
	dmg_at.erase(id)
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
			rpc_hp.rpc(id, hp, Vector3.INF)


@rpc("authority", "call_local", "reliable")
func rpc_respawn(id: int, pos: Vector3) -> void:
	var p = peers.get(id)
	if p == null:
		return
	if p.is_local:
		if map_id == TOWN_MAP or Net.dedicated:
			_place_online_player(p, pos)
			p.respawn()
			respawn_timer = 0.0
		else:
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
	var renderer := RenderingServer.get_current_rendering_method()
	var forward_plus := renderer == "forward_plus"
	var mode := "full" if forward_plus else "fog"
	var amb := -1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--env="):
			mode = arg.substr(6)
		elif arg.begins_with("--amb="):
			amb = arg.substr(6).to_float()

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	var outdoors := map_id == TOWN_MAP or map_id == COLONIAL_MAP
	env.background_color = Color("#a2c1c7") if outdoors else Color(0.008, 0.010, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.46, 0.62)
	env.ambient_light_energy = 0.55
	if map_id == ORBITAL_MAP:
		env.ambient_light_color = Color("#9daec3")
		env.ambient_light_energy = 0.64
	elif map_id == RANGE_MAP:
		env.ambient_light_color = Color("#bbd3d8")
		env.ambient_light_energy = 0.80
	if amb >= 0.0:
		env.ambient_light_energy = amb
	if world_environment == null:
		world_environment = WorldEnvironment.new()
		add_child(world_environment)
	world_environment.environment = env
	if mode == "bare":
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

	if forward_plus and mode in ["ssao", "full"]:
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.8
		env.ssao_power = 1.4

	if map_id != RANGE_MAP and map_id != ORBITAL_MAP and mode in ["fog", "full", "glow"]:
		env.fog_enabled = true
		env.fog_light_color = Color("#b0c8c6") if outdoors else Color(0.10, 0.13, 0.18)
		env.fog_light_energy = 0.6
		env.fog_density = 0.004 if outdoors else 0.018
		env.fog_aerial_perspective = 0.4
		env.fog_sky_affect = 0.0

	if forward_plus and mode == "full" and not outdoors and map_id != ORBITAL_MAP:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(0.55, 0.60, 0.70)
		env.volumetric_fog_length = 34.0
		env.volumetric_fog_anisotropy = 0.4

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 1.05
	env.adjustment_brightness = 0.98
