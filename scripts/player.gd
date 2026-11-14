extends CharacterBody3D
## Controller del jugador: movimiento a tick fijo, cámara a refresco del monitor,
## ADS, recoil, bob y viewmodel 3D facetado en su propio viewport.
## El movimiento está aislado en _physics_process para poder reutilizarlo tal cual
## cuando entre el netcode.

signal died
signal damaged(amount: float)
signal health_changed(hp: float, max_hp: float)
## Reemitidos por el arma activa: el HUD se conecta al jugador, no a un arma.
signal ammo_changed(mag: int, reserve: int)
signal hit_confirmed(headshot: bool)
signal weapon_changed(index: int)

const ProcGen := preload("res://scripts/procgen.gd")
const WeaponScript := preload("res://scripts/weapon.gd")
const ViewmodelScript := preload("res://scripts/viewmodel.gd")

# --- red
const NET_SEND_INTERVAL := 0.05   # 20 Hz
const NET_INTERP := 0.10         # retraso de render de los remotos
const NET_BUFFER_MAX := 48

# --- movimiento (CoD clásico con piernas ágiles)
const WALK_SPEED := 6.5
const SPRINT_SPEED := 9.2
const ADS_SPEED := 3.2
const ACCEL_GROUND := 55.0
const ACCEL_AIR := 14.0
const JUMP_VELOCITY := 5.2
const GRAVITY := 18.0
const MOUSE_SENS := 0.0022

# --- salud
const MAX_HEALTH := 100.0
const REGEN_DELAY := 4.5
const REGEN_RATE := 22.0

var health := MAX_HEALTH
var alive := true
var invuln := 0.0

# --- red
var is_local := true
var net_id := 1
## Estados recibidos del remoto: {t, pos, yaw, hp, alive}. Se renderiza con
## ~100 ms de retraso interpolando entre los dos que rodean ese instante.
var net_states: Array = []
var net_accum := 0.0
var net_sprite: Sprite3D
var net_got_state := false

var head: Node3D
var camera: Camera3D
var weapon
var weapons: Array = []
var slot := 0
var hud
## Bloqueo breve al cambiar de arma (no se dispara mientras se levanta).
var switch_t := 0.0
const SWITCH_TIME := 0.32

var ads := 0.0
var force_ads := false
var demo_move := false
var net_log := false
var net_log_t := 0.0
var recoil := Vector2.ZERO
var view_kick := 0.0
var shake := 0.0
var bob_time := 0.0
var last_damage_at := -100.0
var respawn_pos := Vector3.ZERO
var spawn_yaw := 0.0
var step_t := 0.0

# viewmodel
var vm_layer: CanvasLayer
var vm_view: SubViewport
var vm_rect: TextureRect
var viewmodel
var gun_ads: TextureRect
var flash: TextureRect
var muzzle_light: OmniLight3D
var flash_t := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(46.0)
	up_direction = Vector3.UP

	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.75
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.875, 0)
	add_child(cs)

	if not is_local:
		_build_remote()
		respawn_pos = position
		return

	head = Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	add_child(head)

	camera = Camera3D.new()
	camera.current = true
	camera.fov = 80.0
	camera.near = 0.05
	camera.far = 600.0
	head.add_child(camera)

	muzzle_light = OmniLight3D.new()
	muzzle_light.position = Vector3(0.02, -0.02, -1.3)
	muzzle_light.light_color = Color(1.0, 0.75, 0.35)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 9.0
	muzzle_light.shadow_enabled = false
	camera.add_child(muzzle_light)

	_build_viewmodel()

	for i in 2:
		var w := WeaponScript.new()
		w.player = self
		w.camera = camera
		w.data = WeaponScript.rifle_data() if i == 0 else WeaponScript.smg_data()
		w.hit_confirmed.connect(func(headshot: bool): hit_confirmed.emit(headshot))
		w.ammo_changed.connect(func(mag: int, res: int):
			if w == weapon:
				ammo_changed.emit(mag, res))
		add_child(w)
		w.set_process(false)
		weapons.append(w)
	weapon = weapons[0]
	weapon.set_process(true)
	_apply_weapon_textures()

	respawn_pos = position
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Representación de un jugador remoto: sprite billboard + etiqueta con su id.
## Sin cámara, sin viewmodel y sin input: aquí solo se interpola lo que llega.
func _build_remote() -> void:
	net_sprite = Sprite3D.new()
	net_sprite.texture = ProcGen.marine_texture()
	net_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	net_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	net_sprite.pixel_size = 1.95 / 128.0
	net_sprite.position = Vector3(0, 1.0, 0)
	net_sprite.shaded = false
	net_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	net_sprite.double_sided = true
	add_child(net_sprite)

	var tag := Label3D.new()
	tag.text = "J%d" % net_id
	tag.font_size = 48
	tag.pixel_size = 0.005
	tag.position = Vector3(0, 2.25, 0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color(0.7, 0.9, 1.0)
	tag.outline_size = 8
	add_child(tag)

	set_physics_process(false)


func _build_viewmodel() -> void:
	vm_layer = CanvasLayer.new()
	vm_layer.layer = 1
	add_child(vm_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vm_layer.add_child(root)

	# El arma vive en su propio viewport, con FOV de arma: así no la deforma el
	# gran angular del mundo ni la atraviesan las paredes cercanas.
	vm_view = SubViewport.new()
	vm_view.own_world_3d = true
	vm_view.transparent_bg = true
	vm_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vm_view.size = get_viewport().get_visible_rect().size
	root.add_child(vm_view)

	var vm_cam := Camera3D.new()
	vm_cam.fov = 52.0
	vm_cam.near = 0.02
	vm_cam.far = 8.0
	vm_cam.current = true
	vm_view.add_child(vm_cam)

	viewmodel = ViewmodelScript.new()
	vm_cam.add_child(viewmodel)
	viewmodel.setup(false)

	vm_rect = TextureRect.new()
	vm_rect.texture = vm_view.get_texture()
	vm_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vm_rect.stretch_mode = TextureRect.STRETCH_SCALE
	vm_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vm_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vm_rect)

	# vista de puntería: se dibuja encima y aparece al apuntar
	gun_ads = TextureRect.new()
	gun_ads.texture = ProcGen.ads_texture()
	gun_ads.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gun_ads.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gun_ads.stretch_mode = TextureRect.STRETCH_SCALE
	gun_ads.size = Vector2(720, 540)
	gun_ads.pivot_offset = Vector2(360, 174)
	gun_ads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gun_ads.modulate.a = 0.0
	gun_ads.visible = false
	root.add_child(gun_ads)

	flash = TextureRect.new()
	flash.texture = ProcGen.muzzle_flash_texture()
	flash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flash.stretch_mode = TextureRect.STRETCH_SCALE
	flash.size = Vector2(240, 240)
	flash.pivot_offset = Vector2(120, 120)
	flash.visible = false
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)

	get_viewport().size_changed.connect(_layout_viewmodel)
	_layout_viewmodel()


## Cambia las texturas del viewmodel según el arma activa. Las genera ProcGen y
## las cachea allí, así alternar ranuras no reconstruye el arte.
func _apply_weapon_textures() -> void:
	var smg: bool = weapon != null and weapon.data.id == "smg"
	if viewmodel != null:
		viewmodel.setup(smg)
	gun_ads.texture = ProcGen.smg_ads_texture() if smg else ProcGen.ads_texture()


func equip(i: int) -> void:
	if i < 0 or i >= weapons.size() or i == slot:
		return
	weapons[slot].set_process(false)
	slot = i
	weapon = weapons[i]
	weapon.raise()
	weapon.set_process(true)
	switch_t = SWITCH_TIME
	_apply_weapon_textures()
	weapon_changed.emit(slot)
	ammo_changed.emit(weapon.ammo, weapon.reserve)


func _layout_viewmodel() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vm_view != null:
		vm_view.size = vp
	gun_ads.size = Vector2(720, 540)
	gun_ads.pivot_offset = Vector2(360, 174)
	gun_ads.position = vp * 0.5 - Vector2(360, 174)


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or not alive:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var sens: float = MOUSE_SENS * lerp(1.0, 0.55, ads)
		rotate_y(-event.relative.x * sens)
		head.rotate_x(-event.relative.y * sens)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-88.0), deg_to_rad(88.0))


# ---------------------------------------------------------------- simulación

func _physics_process(delta: float) -> void:
	if not is_local:
		return
	if not alive:
		velocity = Vector3.ZERO
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if demo_move:
		# caminata sintética para probar el netcode sin teclado (MP1)
		var t := Time.get_ticks_msec() * 0.001
		input_dir = Vector2(cos(t * 1.1), sin(t * 1.3)) * 0.9
	var wish := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var sprinting := Input.is_action_pressed("sprint") and ads < 0.15 and input_dir.y < -0.1
	var target_speed := WALK_SPEED
	if ads > 0.5:
		target_speed = ADS_SPEED
	elif sprinting:
		target_speed = SPRINT_SPEED

	var target := wish * target_speed
	var accel := ACCEL_GROUND if is_on_floor() else ACCEL_AIR
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -0.5
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()
	_net_send(delta)


func _process(delta: float) -> void:
	if not is_local:
		_remote_tick(delta)
		return
	if invuln > 0.0:
		invuln -= delta
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0:
			flash.visible = false
			if viewmodel != null:
				viewmodel.flash.visible = false
	muzzle_light.light_energy = move_toward(muzzle_light.light_energy, 0.0, delta * 55.0)

	if not alive:
		return

	# cambio de arma
	switch_t = maxf(0.0, switch_t - delta)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var want := -1
		if Input.is_action_just_pressed("slot_1"):
			want = 0
		elif Input.is_action_just_pressed("slot_2"):
			want = 1
		elif Input.is_action_just_pressed("last_weapon"):
			want = 1 - slot
		if want >= 0 and want != slot:
			equip(want)

	# recarga: la anima el viewmodel y mientras dura no se puede apuntar
	var reloading: bool = weapon != null and weapon.reloading
	var rp := 0.0
	if reloading and weapon.data.reload_time > 0.0:
		rp = clampf(1.0 - weapon.reload_t / weapon.data.reload_time, 0.0, 1.0)

	# ADS
	var aim := (Input.is_action_pressed("aim") or force_ads) and not reloading
	ads = move_toward(ads, 1.0 if aim else 0.0, delta * 6.5)
	camera.fov = lerp(80.0, 55.0, ads)
	head.position.y = lerp(1.62, 1.54, ads)

	# regeneración (online la lleva el host y llega por rpc_hp)
	if not Net.online and health < MAX_HEALTH \
			and (Time.get_ticks_msec() * 0.001 - last_damage_at) > REGEN_DELAY:
		health = minf(MAX_HEALTH, health + REGEN_RATE * delta)
		health_changed.emit(health, MAX_HEALTH)

	# recoil + shake
	recoil = recoil.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
	camera.rotation.x = recoil.x
	camera.rotation.y = recoil.y
	shake = move_toward(shake, 0.0, delta * 4.0)
	camera.position = Vector3(
		sin(bob_time * 2.1) * shake * 0.03,
		cos(bob_time * 2.7) * shake * 0.02,
		0.0)

	# bob del viewmodel
	var horizontal := Vector2(velocity.x, velocity.z).length()
	var bob_amp := 0.0
	if is_on_floor() and horizontal > 0.5 and ads < 0.5:
		bob_time += delta * (8.0 + horizontal * 0.7)
		bob_amp = minf(horizontal / SPRINT_SPEED, 1.0) * 11.0

	# pasos: un click por zancada, más rápido y fuerte al correr
	if is_on_floor() and horizontal > 1.2:
		step_t -= delta * horizontal
		if step_t <= 0.0:
			step_t = 5.4
			Sfx.play("step", -20.0 + horizontal * 0.9,
				randf_range(0.88, 1.12))
	else:
		step_t = maxf(step_t, 1.2)

	view_kick = move_toward(view_kick, 0.0, delta * 7.0)

	var bob := Vector2(sin(bob_time) * bob_amp, absf(cos(bob_time)) * bob_amp * 0.7)
	# bob en metros (el viewmodel 3D vive en el espacio de la cámara)
	var bob_m := bob * 0.0013 * (1.0 - ads * 0.85)

	# Al apuntar, el arma 3D baja fuera de cuadro y entra la vista por la óptica.
	var ads_k := clampf((ads - 0.30) / 0.45, 0.0, 1.0)
	viewmodel.visible = alive and ads_k < 0.72
	viewmodel.pose(ads_k, bob_m, view_kick, switch_t / SWITCH_TIME, reloading, rp)
	vm_rect.visible = viewmodel.visible
	gun_ads.visible = ads_k > 0.002
	gun_ads.modulate.a = ads_k
	gun_ads.scale = Vector2.ONE * lerp(1.07, 1.0, ads_k)

	# fogonazo: sprite 3D en la boca del cañón o destello 2D en la óptica
	var fs := randf_range(0.85, 1.15)
	if ads_k < 0.5:
		flash.visible = false
	else:
		var vp := get_viewport().get_visible_rect().size
		flash.position = vp * 0.5 - flash.size * 0.5 * fs
		flash.rotation = randf_range(-0.15, 0.15)
		flash.scale = Vector2.ONE * fs


# ---------------------------------------------------------------- red

## 20 Hz de envío: suficiente para un rifle hitscan con interpolación del lado
## receptor. Todavía sin predicción del jugador local (llega en MP1b).
func _net_send(delta: float) -> void:
	if not Net.is_ready():
		return
	net_accum += delta
	if net_accum < NET_SEND_INTERVAL:
		return
	net_accum = 0.0
	net_state.rpc(global_position, rotation.y, head.rotation.x if head else 0.0)


## Interpolación con buffer: se dibuja al remoto NET_INTERP segundos en el
## pasado y se mezcla entre los dos estados que rodean ese instante. Con 20 Hz
## de envío el movimiento queda continuo aunque lleguen paquetes irregulares.
## El buffer no se recorta por delante: el host lo usa para rebobinar (lag comp).
func _remote_tick(_delta: float) -> void:
	if net_states.is_empty():
		return
	var s := sample_state(Time.get_ticks_msec() * 0.001 - NET_INTERP)
	global_position = s.pos
	rotation.y = s.yaw
	if net_sprite != null:
		net_sprite.visible = alive
		net_sprite.position.y = 1.0 + sin(Time.get_ticks_msec() * 0.005) * 0.01
	if net_log:
		net_log_t += _delta
		if net_log_t >= 1.0:
			net_log_t = 0.0
			print("[net] J%d render=%s buffer=%d hp=%.0f alive=%s" % [
				net_id, str(global_position.snapped(Vector3(0.1, 0.1, 0.1))),
				net_states.size(), health, str(alive)])


## Estado interpolado del remoto en un instante pasado (reloj local del host).
## Es la pieza que permite validar un disparo contra donde el tirador lo vio.
func sample_state(at_time: float) -> Dictionary:
	if net_states.is_empty():
		return { "pos": global_position, "yaw": rotation.y }
	var first: Dictionary = net_states[0]
	if at_time <= first.t:
		return first
	for i in range(net_states.size() - 1):
		var a: Dictionary = net_states[i]
		var b: Dictionary = net_states[i + 1]
		if at_time <= b.t:
			var span := maxf(b.t - a.t, 0.0001)
			var f := clampf((at_time - a.t) / span, 0.0, 1.0)
			var apos: Vector3 = a.pos
			var bpos: Vector3 = b.pos
			return { "pos": apos.lerp(bpos, f), "yaw": lerp_angle(a.yaw, b.yaw, f) }
	return net_states[net_states.size() - 1]


@rpc("any_peer", "call_remote", "unreliable_ordered")
func net_state(pos: Vector3, yaw: float, _pitch: float) -> void:
	if is_local:
		return
	var now := Time.get_ticks_msec() * 0.001
	if not net_states.is_empty():
		var last: Dictionary = net_states[net_states.size() - 1]
		# descarta duplicados (reordenación / reenvío de ENet)
		var lpos: Vector3 = last.pos
		if lpos.is_equal_approx(pos) and absf(last.yaw - yaw) < 0.0005:
			return
	net_states.append({ "t": now, "pos": pos, "yaw": yaw })
	while net_states.size() > NET_BUFFER_MAX:
		net_states.pop_front()
	if not net_got_state:
		net_got_state = true
		print("[net] primer estado de J%d en %s" % [net_id, str(pos.snapped(Vector3(0.1, 0.1, 0.1)))])
	# primer paquete: coloca al remoto donde toca sin interpolar desde el origen
	if net_states.size() == 1:
		global_position = pos
		rotation.y = yaw


## El que dispara NO aplica daño: se lo cuenta al host, que es el único que
## lleva la salud. Aquí solo se reenvía el informe.
func report_player_hit(amount: float, hit_pos: Vector3, _headshot: bool, shooter: int) -> void:
	if not Net.online:
		take_damage(amount, hit_pos)
		return
	var m := get_parent()
	if m != null and m.has_method("report_hit"):
		m.report_hit(shooter, net_id, amount, hit_pos)


## Salud autoritativa que llega del host. Solo la víctima reproduche el daño;
## el resto de peers solo actualiza el número (y el sprite si cae a 0).
func apply_net_health(value: float) -> void:
	var prev := health
	health = value
	if is_local:
		if value < prev:
			last_damage_at = Time.get_ticks_msec() * 0.001
			damaged.emit(prev - value)
			Sfx.play("hurt", -8.0, randf_range(0.94, 1.06))
		health_changed.emit(maxf(health, 0.0), MAX_HEALTH)
		if health <= 0.0 and alive:
			health = 0.0
			_die()
	else:
		health_changed.emit(maxf(health, 0.0), MAX_HEALTH)


# ---------------------------------------------------------------- combate

func add_recoil(pitch: float, yaw: float) -> void:
	recoil.x += pitch
	recoil.y += yaw
	recoil.x = clampf(recoil.x, -0.45, 0.45)
	recoil.y = clampf(recoil.y, -0.25, 0.25)


func kick_viewmodel(amount: float) -> void:
	view_kick = minf(1.6, view_kick + amount)


func flash_muzzle() -> void:
	if viewmodel != null:
		viewmodel.flash.visible = true
		viewmodel.flash.rotation.z = randf_range(-0.4, 0.4)
		viewmodel.flash.scale = Vector3.ONE * randf_range(0.85, 1.2)
	# el destello 2D solo se usa mirando por la óptica
	if ads > 0.6:
		flash.visible = true
	flash_t = 0.045
	muzzle_light.light_energy = 6.0


func add_shake(amount: float) -> void:
	shake = minf(1.5, shake + amount)


func take_damage(amount: float, _hit_pos: Vector3 = Vector3.ZERO) -> void:
	if not alive or invuln > 0.0:
		return
	health -= amount
	last_damage_at = Time.get_ticks_msec() * 0.001
	damaged.emit(amount)
	Sfx.play("hurt", -8.0, randf_range(0.94, 1.06))
	health_changed.emit(maxf(health, 0.0), MAX_HEALTH)
	if health <= 0.0:
		health = 0.0
		_die()


func _die() -> void:
	alive = false
	velocity = Vector3.ZERO
	viewmodel.visible = false
	vm_rect.visible = false
	flash.visible = false
	Sfx.play("hurt", -4.0, 0.72)
	# la muerte la registra el host: aquí solo se avisa a la UI local
	died.emit()


func respawn() -> void:
	global_position = respawn_pos
	velocity = Vector3.ZERO
	health = MAX_HEALTH
	alive = true
	invuln = 2.5
	recoil = Vector2.ZERO
	head.rotation.x = 0.0
	rotation.y = spawn_yaw
	viewmodel.visible = true
	vm_rect.visible = true
	switch_t = 0.0
	for w in weapons:
		w.reset()
	health_changed.emit(health, MAX_HEALTH)


## Respawn confirmado por el host: recoloca al remoto de golpe (sin interpolar a
## través del salto) y lo devuelve a la vida.
func apply_net_respawn(pos: Vector3) -> void:
	net_states.clear()
	global_position = pos
	velocity = Vector3.ZERO
	health = MAX_HEALTH
	alive = true
	if net_sprite != null:
		net_sprite.visible = true
	health_changed.emit(health, MAX_HEALTH)


func set_spawn(p: Vector3) -> void:
	respawn_pos = p
	global_position = p


## Mira hacia el centro de la sala: evita aparecer de cara a una pared.
func face_center() -> void:
	var d := Vector3(0.0, global_position.y, 0.0) - global_position
	if d.length_squared() > 0.25:
		look_at(global_position + d, Vector3.UP)
		spawn_yaw = rotation.y