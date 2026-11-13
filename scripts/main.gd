extends Node3D
## Bootstrap del juego: entorno, nivel, jugador, HUD y loop de oleadas.
## Orden de arranque pensado para poder enchufar netcode después sin tocar el
## controller ni el HUD.

const LevelBuilder := preload("res://scripts/level.gd")
const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const HudScript := preload("res://scripts/hud.gd")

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
var demo_t := 0.0


func _ready() -> void:
	_setup_input()
	if not ("--noenv" in OS.get_cmdline_user_args()):
		_setup_environment()

	var data: Dictionary = LevelBuilder.build(self)
	spawn_points = data.spawn_points

	player = PlayerScript.new()
	add_child(player)
	player.set_spawn(data.player_spawn)
	player.died.connect(_on_player_died)

	hud = HudScript.new()
	add_child(hud)
	hud.bind(player, self)
	player.hud = hud

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
	demo_fire = "--demo-fire" in OS.get_cmdline_user_args()

	if shot_path != "":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hint_t = 0.0
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	wave_delay = 1.2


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

	# oleadas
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