extends CharacterBody3D
## Controller del jugador: movimiento a tick fijo, cámara a refresco del monitor,
## ADS, recoil, bob y viewmodel 3D facetado en su propio viewport.
## El movimiento está aislado en _physics_process para poder reutilizarlo tal cual
## cuando entre el netcode.

signal died
signal damaged(amount: float, source: Vector3)
signal health_changed(hp: float, max_hp: float)
## Reemitidos por el arma activa: el HUD se conecta al jugador, no a un arma.
signal ammo_changed(mag: int, reserve: int)
signal hit_confirmed(headshot: bool)
signal weapon_changed(index: int)

const MapLighting := preload("res://scripts/map_lighting.gd")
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
const BODY_RADIUS := 0.35
const BODY_HEIGHT := 1.75
const REGEN_DELAY := 2.0
const REGEN_RATE := 22.0

var health := MAX_HEALTH
var alive := true
var invuln := 0.0

# --- red
var is_local := true
var net_spawn_ready := true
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
var switch_duration := 0.32

var ads := 0.0
var base_fov := 80.0
var mouse_sensitivity_scale := 1.0
var force_ads := false
var demo_move := false
var net_log := false
var net_log_t := 0.0
var recoil := Vector2.ZERO
var recoil_pending := Vector2.ZERO
var recoil_hold_left := 0.0
var look_sway := Vector2.ZERO
var weapon_sway := Vector2.ZERO
var view_kick := 0.0
var bob_time := 0.0
var idle_pose_time := 0.0
var regen_wait := 0.0
var respawn_pos := Vector3.ZERO
var spawn_yaw := 0.0
var step_t := 0.0

# viewmodel
var vm_layer: CanvasLayer
var vm_view: SubViewport
var vm_cam: Camera3D
var vm_rect: TextureRect
var viewmodel
var viewmodels: Array[Node3D] = []
var view_casings: Node3D
const SPRINT_SECONDS := Classes.Bonuses.BASE_SPRINT_SECONDS
const STAMINA_RECOVERY := 3.5
const STAMINA_DELAY := Classes.Bonuses.BASE_STAMINA_DELAY
const SLOT_ACTIONS := ["slot_1", "slot_2", "slot_3", "slot_4", "slot_5", "slot_6", "slot_7",
	"slot_8", "slot_9", "slot_10", "slot_11", "slot_12", "slot_13", "slot_14", "slot_15"]

var stamina := 1.0
var stamina_wait := 0.0
var sprint_exhausted := false
var sprinting := false
var sprint_pose := 0.0
var previous_slot := 1
var muzzle_light: OmniLight3D
var flash_t := 0.0


const Classes := preload("res://scripts/loadout_classes.gd")
const OnlineLoadout := preload("res://scripts/online/loadout.gd")
const Grenade := preload("res://scripts/grenade.gd")
var class_slots: Array[int] = []
var online_life := 0
var grenade_kind := 0
var grenade_count := 0
var stun_time := 0.0

const GRENADE_THROW_TIME := 0.34
const GRENADE_RELEASE_FRAME := 0.12
const GRENADE_GUIDE_STEP := 1.0 / 30.0
const GRENADE_GUIDE_OUTLINE := Color("#142029")
const GRENADE_GUIDE_FILL := Color("#a1fff1")
const GRENADE_GUIDE_BOUNCE := Color("#ce9aff")
const GRENADE_GUIDE_CONTACT := Color("#ffd46b")
enum GrenadePhase { IDLE, PREP, HELD, THROW }
var grenade_phase := GrenadePhase.IDLE
var grenade_pose: Node3D
var grenade_anim_time := 0.0
var grenade_release_requested := false
var grenade_released := false
var short_grenade_throw := false
var grenade_preview: MeshInstance3D
var grenade_preview_body: CharacterBody3D
var grenade_preview_aim := Transform3D.IDENTITY
var grenade_preview_wait := 0.0
var bonus_modifiers := Classes.Bonuses.Modifiers.new()
var applied_class_slot := -1
var impact_mark_cooldown := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(46.0)
	up_direction = Vector3.UP

	var shape := CapsuleShape3D.new()
	shape.radius = BODY_RADIUS
	shape.height = BODY_HEIGHT
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, BODY_HEIGHT * 0.5, 0)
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
	camera.cull_mask &= ~ViewmodelScript.VISUAL_LAYER
	head.add_child(camera)

	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		muzzle_light = OmniLight3D.new()
		muzzle_light.layers |= ViewmodelScript.VISUAL_LAYER
		muzzle_light.position = Vector3(0.02, -0.02, -1.3)
		muzzle_light.light_color = Color(1.0, 0.75, 0.35)
		muzzle_light.light_energy = 0.0
		muzzle_light.omni_range = 9.0
		muzzle_light.shadow_enabled = false
		camera.add_child(muzzle_light)

	_build_viewmodel()

	for preset in _base_arsenal():
		var w := WeaponScript.new()
		w.player = self
		w.camera = camera
		w.data = preset
		w.hit_confirmed.connect(func(headshot: bool): hit_confirmed.emit(headshot))
		w.ammo_changed.connect(func(mag: int, res: int):
			if w == weapon:
				ammo_changed.emit(mag, res))
		add_child(w)
		weapons.append(w)
	weapon = weapons[0]
	weapon.set_process(true)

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
	MapLighting.contact(self)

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

	# Las cámaras comparten luces y ambiente, con geometría y profundidad separadas.
	vm_view = SubViewport.new()
	vm_view.world_3d = get_world_3d()
	vm_view.transparent_bg = true
	vm_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	root.add_child(vm_view)

	vm_cam = Camera3D.new()
	vm_cam.cull_mask = ViewmodelScript.VISUAL_LAYER
	vm_cam.fov = 52.0
	vm_cam.near = 0.02
	vm_cam.far = 8.0
	vm_cam.current = true
	vm_view.add_child(vm_cam)
	vm_cam.global_transform = camera.global_transform
	var arms_light := DirectionalLight3D.new()
	arms_light.rotation_degrees = Vector3(-36.0, -27.0, 0.0)
	arms_light.light_energy = 1.15
	arms_light.layers = ViewmodelScript.ARMS_VISUAL_LAYER
	arms_light.light_cull_mask = ViewmodelScript.ARMS_VISUAL_LAYER
	vm_cam.add_child(arms_light)
	view_casings = preload("res://scripts/viewmodel_casings.gd").new()
	vm_cam.add_child(view_casings)

	var arms := preload("res://scripts/viewmodel_arms.gd").new()
	vm_cam.add_child(arms)
	arms.visible = OS.get_environment("VM_ARMS") != "0"
	for preset in _base_arsenal():
		var model := ViewmodelScript.new()
		vm_cam.add_child(model)
		model.setup(preset.id)
		model.bind_arms(arms)
		model.visible = viewmodels.is_empty()
		viewmodels.append(model)
	viewmodel = viewmodels[0]
	viewmodel.pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)
	grenade_pose = ViewmodelScript.new()
	vm_cam.add_child(grenade_pose)
	grenade_pose.setup_grenade()
	grenade_pose.bind_arms(arms)

	vm_rect = TextureRect.new()
	vm_rect.texture = vm_view.get_texture()
	vm_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vm_rect.stretch_mode = TextureRect.STRETCH_SCALE
	vm_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vm_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vm_rect)

	get_viewport().size_changed.connect(_layout_viewmodel)
	_layout_viewmodel()


func set_viewmodel_map(id: String) -> void:
	var mask := MapLighting.shadow_mask(id)
	var area: Vector4 = MapLighting.GROUND_SHADOW_AREAS.get(id, Vector4(0, 0, 1, 1))
	var strength := 0.16 if id == "base" else 0.26
	for model in viewmodels:
		model.set_baked_shadow(mask, area, strength)
	grenade_pose.set_baked_shadow(mask, area, strength)


func _base_arsenal() -> Array[WeaponScript.Data]:
	return OnlineLoadout.arsenal() if Net.dedicated else WeaponScript.loadout(not Net.online)


func equip(i: int, notify_server := true) -> void:
	if i < 0 or i >= weapons.size() or i == slot:
		return
	if not class_slots.is_empty() and i not in class_slots:
		return
	weapons[slot].cancel_reload()
	weapons[slot].melee_pending = false
	weapons[slot].set_process(true)
	previous_slot = slot
	slot = i
	weapon = weapons[i]
	weapon.raise()
	weapon.set_process(true)
	switch_duration = weapon.data.draw_time * bonus_modifiers.draw_time
	switch_t = switch_duration
	viewmodel.hide()
	viewmodel.flash.hide()
	viewmodel = viewmodels[slot]
	viewmodel.pose(ads, Vector2.ZERO, 0.0, 1.0, false, 0.0)
	viewmodel.show()
	weapon_changed.emit(slot)
	ammo_changed.emit(weapon.ammo, weapon.reserve)
	if notify_server and Net.dedicated and net_spawn_ready and Net.is_ready():
		get_parent().online_round.equip.rpc_id(1, online_life, slot)


func visual_muzzle_position() -> Vector3:
	if scope_active():
		return camera.global_position - camera.global_basis.z * 0.65
	var vm_camera := viewmodel.get_parent() as Camera3D
	var normalized := vm_camera.unproject_position(viewmodel.flash.global_position) / Vector2(vm_view.size)
	return camera.project_position(normalized * get_viewport().get_visible_rect().size, 0.65)


func _layout_viewmodel() -> void:
	var viewport := get_viewport()
	var size_px := viewport.get_visible_rect().size * viewport.get_screen_transform().get_scale()
	vm_view.size = Vector2i((size_px * 0.75).max(Vector2(2, 2)))


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or not alive:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventKey and not event.echo:
		var short_key: bool = event.physical_keycode == KEY_H and bonus_modifiers.short_throw_speed > 0.0
		if event.physical_keycode == KEY_G or short_key:
			if event.pressed:
				_begin_grenade(short_key)
			elif short_grenade_throw == short_key and grenade_phase in [GrenadePhase.PREP, GrenadePhase.HELD]:
				grenade_release_requested = true
			get_viewport().set_input_as_handled()
			return
		if event.pressed and event.physical_keycode == KEY_V and bonus_modifiers.cancel_throw and grenade_busy() and not grenade_released:
			cancel_grenade()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion:
		var sens: float = MOUSE_SENS * mouse_sensitivity_scale * lerp(1.0, 0.55, ads)
		look_sway += event.relative * sens * 11.0
		look_sway = look_sway.clamp(Vector2(-1.0, -1.0), Vector2.ONE)
		_apply_look_delta(Vector2(-event.relative.y * sens, -event.relative.x * sens))


func _apply_look_delta(motion: Vector2) -> void:
	# El ratón contrarresta primero el retroceso visible en cada eje.
	# Solo el resto ajusta la orientación base que conserva la cámara al recuperarse.
	var correction := Vector2(_recoil_correction(motion.x, recoil.x), _recoil_correction(motion.y, recoil.y))
	var base_motion := motion - correction
	if not is_zero_approx(correction.x):
		recoil_pending.x *= 1.0 - absf(correction.x / recoil.x)
	if not is_zero_approx(correction.y):
		recoil_pending.y *= 1.0 - absf(correction.y / recoil.y)
	recoil += correction
	rotate_y(base_motion.y)
	head.rotate_x(base_motion.x)
	head.rotation.x = clampf(head.rotation.x, deg_to_rad(-88.0), deg_to_rad(88.0))
	_apply_recoil_rotation()


func _recoil_correction(motion: float, offset: float) -> float:
	if motion * offset >= 0.0:
		return 0.0
	return signf(motion) * minf(absf(motion), absf(offset))


# ---------------------------------------------------------------- simulación

func scope_active() -> bool:
	return alive and weapon.data.scoped and ads >= 0.95 \
		and (not weapon.data.bolt_action or weapon.shot_progress() >= 0.86) \
		and not weapon.reloading and not grenade_busy() and switch_t <= 0.0


func grenade_busy() -> bool:
	return grenade_phase != GrenadePhase.IDLE


func _begin_grenade(short_throw := false) -> void:
	if grenade_count == 0 or grenade_busy() or stun_time > 0.0:
		return
	if Net.online and (not Net.dedicated or not Net.is_ready() or not net_spawn_ready):
		return
	weapon.cancel_reload()
	grenade_phase = GrenadePhase.PREP
	grenade_anim_time = 0.0
	grenade_release_requested = false
	grenade_released = false
	grenade_preview_wait = 0.0
	short_grenade_throw = short_throw
	if Net.dedicated:
		get_parent().online_round.arm_grenade.rpc_id(1, online_life, short_throw)
	viewmodel.hide()
	viewmodel.flash.hide()
	grenade_pose.pose_grenade(grenade_kind, 0.0, 0.0, false)
	grenade_pose.show()


func cancel_grenade() -> void:
	if not grenade_busy():
		return
	if Net.dedicated and Net.is_ready() and not grenade_released:
		get_parent().online_round.disarm_grenade.rpc_id(1, online_life)
	grenade_phase = GrenadePhase.IDLE
	grenade_pose.hide()
	if is_instance_valid(grenade_preview):
		grenade_preview.hide()
	viewmodel.visible = alive


func _update_grenade(delta: float) -> void:
	if not grenade_busy():
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		cancel_grenade()
		return
	match grenade_phase:
		GrenadePhase.PREP:
			var prep_time := bonus_modifiers.grenade_prep
			var previous := grenade_anim_time
			grenade_anim_time = minf(prep_time, grenade_anim_time + delta)
			var click_time := prep_time * 0.64
			if previous < click_time and grenade_anim_time >= click_time:
				Sfx.play("mag_out", -6.0, 1.45)
			grenade_pose.pose_grenade(grenade_kind, grenade_anim_time / prep_time, 0.0, false)
			if grenade_anim_time >= prep_time:
				grenade_phase = GrenadePhase.HELD
		GrenadePhase.HELD:
			if grenade_release_requested:
				grenade_phase = GrenadePhase.THROW
				grenade_anim_time = 0.0
				if is_instance_valid(grenade_preview):
					grenade_preview.hide()
		GrenadePhase.THROW:
			grenade_anim_time += delta
			var launch := not grenade_released and grenade_anim_time >= GRENADE_RELEASE_FRAME
			grenade_pose.pose_grenade(grenade_kind, 1.0,
				clampf(grenade_anim_time / GRENADE_THROW_TIME, 0.0, 1.0), grenade_released or launch)
			if launch:
				_throw_grenade()
				grenade_released = true
			if grenade_anim_time >= GRENADE_THROW_TIME:
				cancel_grenade()
				switch_duration = weapon.data.draw_time
				switch_t = switch_duration * 0.6


func _throw_grenade() -> void:
	if grenade_count == 0:
		return
	var game = get_parent()
	if Net.dedicated:
		if Net.is_ready():
			game.online_round.throw_grenade.rpc_id(1, online_life, -camera.global_basis.z)
			grenade_count -= 1
		return
	if Net.online:
		return
	var grenade := Grenade.new()
	grenade.shooter = self
	grenade.match_state = game.team_match
	grenade.kind = grenade_kind
	grenade.position = camera.global_position
	grenade.velocity = _grenade_velocity()
	grenade.set_visual(grenade_pose.grenade_models[grenade_kind], camera.global_basis)
	game.add_child(grenade)
	grenade_count -= 1


func _grenade_velocity() -> Vector3:
	var speed := bonus_modifiers.short_throw_speed if short_grenade_throw else Grenade.THROW_SPEED
	return Grenade.launch_velocity(camera.global_basis, speed)


func _draw_grenade_preview() -> void:
	var aim_transform := camera.global_transform
	if is_instance_valid(grenade_preview) and grenade_preview.visible and grenade_preview_aim.is_equal_approx(aim_transform):
		return
	if grenade_preview == null:
		grenade_preview = MeshInstance3D.new()
		grenade_preview.top_level = true
		grenade_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grenade_preview.mesh = ImmediateMesh.new()
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		grenade_preview.material_override = material
		add_child(grenade_preview)
		grenade_preview.global_transform = Transform3D.IDENTITY
		grenade_preview_body = CharacterBody3D.new()
		Grenade.configure_collision(grenade_preview_body)
		grenade_preview.add_child(grenade_preview_body)
	grenade_preview_aim = aim_transform
	var mesh := grenade_preview.mesh as ImmediateMesh
	mesh.clear_surfaces()
	var origin := aim_transform.origin
	var point := origin
	var travel := _grenade_velocity()
	var markers := PackedVector3Array()
	var bounce_markers := PackedVector3Array()
	var first_contact := Vector3.INF
	var collision := KinematicCollision3D.new()
	var step := 1.0 / Engine.physics_ticks_per_second
	var remaining := Grenade.FUSE_TIME
	var marker_tick := 0
	while remaining > step:
		remaining -= step
		var motion := Grenade.flight_motion(travel, step)
		travel += Grenade.ACCELERATION * step
		if grenade_preview_body.test_move(Transform3D(Basis.IDENTITY, point), motion, collision):
			point += collision.get_travel()
			if first_contact.is_finite():
				break
			first_contact = point
			travel = Grenade.bounce_velocity(travel, collision.get_normal())
			marker_tick = 0
			continue
		point += motion
		marker_tick += 1
		if first_contact.is_finite():
			if marker_tick * step >= GRENADE_GUIDE_STEP:
				bounce_markers.append(point)
				marker_tick = 0
		elif marker_tick * step >= GRENADE_GUIDE_STEP * 2.0 and point.distance_squared_to(origin) >= 1.0:
			markers.append(point)
			marker_tick = 0
	var contact := first_contact.is_finite()
	if contact and point.distance_squared_to(first_contact) > 0.01:
		if bounce_markers.is_empty() or point.distance_squared_to(bounce_markers[-1]) > 0.01:
			bounce_markers.append(point)
	if markers.is_empty() and not contact:
		grenade_preview.hide()
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var contact_screen := camera.unproject_position(first_contact) if contact else Vector2.ZERO
	var marker_gap := camera.get_viewport().get_visible_rect().size.y * 0.015
	var bounce_gap_squared := marker_gap * marker_gap * 0.44
	var bounce_screen := PackedVector2Array()
	for marker in bounce_markers:
		if not camera.is_position_behind(marker):
			bounce_screen.append(camera.unproject_position(marker))
			_add_grenade_guide_marker(mesh, aim_transform, marker, GRENADE_GUIDE_BOUNCE, 0.018)
	for marker in markers:
		var screen_point := camera.unproject_position(marker)
		if contact and screen_point.distance_to(contact_screen) < marker_gap:
			continue
		# Un punto cercano de ida podría tapar el tramo de vuelta al verlo de frente.
		var overlaps_bounce := false
		for bounce_point in bounce_screen:
			if screen_point.distance_squared_to(bounce_point) < bounce_gap_squared:
				overlaps_bounce = true
				break
		if not overlaps_bounce:
			_add_grenade_guide_marker(mesh, aim_transform, marker, GRENADE_GUIDE_FILL, 0.018)
	if contact:
		_add_grenade_guide_marker(mesh, aim_transform, first_contact, GRENADE_GUIDE_CONTACT, 0.038)
	mesh.surface_end()
	grenade_preview.show()


func _add_grenade_guide_marker(mesh: ImmediateMesh, aim: Transform3D, point: Vector3, fill: Color, scale_factor: float) -> void:
	# Escala con la profundidad para conservar el contraste en pantalla a distancia.
	var depth := maxf(0.25, (aim.origin - point).dot(aim.basis.z))
	var size := depth * scale_factor
	var axes := [aim.basis.y, aim.basis.x, -aim.basis.y, -aim.basis.x]
	for edge in axes.size():
		var a: Vector3 = axes[edge] * size
		var b: Vector3 = axes[(edge + 1) % 4] * size
		var inner_a := point + a * 0.64
		var inner_b := point + b * 0.64
		mesh.surface_set_color(GRENADE_GUIDE_OUTLINE)
		for vertex: Vector3 in [point + a, point + b, inner_b, point + a, inner_b, inner_a]:
			mesh.surface_add_vertex(vertex)
		mesh.surface_set_color(fill)
		mesh.surface_add_vertex(point)
		mesh.surface_add_vertex(inner_a)
		mesh.surface_add_vertex(inner_b)


func _physics_process(delta: float) -> void:
	if not is_local or (Net.dedicated and not net_spawn_ready):
		return
	if not alive:
		velocity = Vector3.ZERO
		return

	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back") \
		if captured else Vector2.ZERO
	if demo_move:
		# caminata sintética para probar el netcode sin teclado (MP1)
		var t := Time.get_ticks_msec() * 0.001
		input_dir = Vector2(cos(t * 1.1), sin(t * 1.3)) * 0.9
	var wish := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var sprint_held := captured and Input.is_action_pressed("sprint")
	var can_run: bool = input_dir.y < -0.1 and ads < 0.15 and is_on_floor() and not weapon.reloading and not grenade_busy()
	if captured and (Input.is_action_pressed("aim") or Input.is_action_pressed("fire")
			or Input.is_action_pressed("reload") or weapon.fire_queued):
		can_run = false
	sprinting = sprint_held and can_run and not sprint_exhausted and stamina > 0.0

	var target := wish * _movement_speed(input_dir) * (0.65 if stun_time > 0.0 else 1.0)
	var accel := ACCEL_GROUND if is_on_floor() else _air_acceleration()
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -0.5
		if captured and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()
	if captured and grenade_phase == GrenadePhase.HELD and bonus_modifiers.grenade_guide and not grenade_release_requested:
		grenade_preview_wait -= delta
		if grenade_preview_wait <= 0.0:
			grenade_preview_wait = GRENADE_GUIDE_STEP
			_draw_grenade_preview()
	var motion := get_real_velocity()
	_update_stamina(delta, sprinting and Vector2(motion.x, motion.z).length() > WALK_SPEED * 0.7, sprint_held)
	_net_send(delta)


func _movement_speed(input_dir: Vector2) -> float:
	if ads > 0.5:
		return ADS_SPEED * weapon.data.ads_move_scale * bonus_modifiers.aim_speed
	if sprinting:
		return SPRINT_SPEED * bonus_modifiers.sprint_speed
	var lateral := (bonus_modifiers.lateral_speed - 1.0) * absf(input_dir.x)
	var backward := (bonus_modifiers.backward_speed - 1.0) * maxf(input_dir.y, 0.0)
	return WALK_SPEED * (1.0 + lateral + backward)


func _air_acceleration() -> float:
	return ACCEL_AIR * bonus_modifiers.air_acceleration


func _update_stamina(delta: float, running: bool, held: bool) -> void:
	if running:
		stamina = maxf(0.0, stamina - delta / bonus_modifiers.sprint_seconds)
		stamina_wait = bonus_modifiers.stamina_delay
		if stamina == 0.0:
			sprint_exhausted = true
		return
	var regen_time := maxf(0.0, delta - stamina_wait)
	stamina_wait = maxf(0.0, stamina_wait - delta)
	stamina = minf(1.0, stamina + regen_time / STAMINA_RECOVERY)
	if not held and stamina >= sprint_restart_threshold():
		sprint_exhausted = false


func _process(delta: float) -> void:
	if not is_local:
		_remote_tick(delta)
		return
	if invuln > 0.0:
		invuln -= delta
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0:
			viewmodel.flash.hide()
	if muzzle_light != null and muzzle_light.light_energy > 0.0:
		muzzle_light.light_energy = move_toward(muzzle_light.light_energy, 0.0, delta * 55.0)

	if not alive:
		return

	stun_time = maxf(0.0, stun_time - delta)
	_update_grenade(delta)
	impact_mark_cooldown = maxf(0.0, impact_mark_cooldown - delta)
	# cambio de arma
	switch_t = maxf(0.0, switch_t - delta)
	if not grenade_busy() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		for i in SLOT_ACTIONS.size():
			if Input.is_action_just_pressed(SLOT_ACTIONS[i]):
				if class_slots.is_empty():
					equip(i)
				elif i < class_slots.size():
					equip(class_slots[i])
				break
		if Input.is_action_just_pressed("last_weapon"):
			equip(previous_slot)

	# recarga: la anima el viewmodel y mientras dura no se puede apuntar
	var reloading: bool = weapon != null and weapon.reloading
	var rp := 0.0
	if reloading and weapon.data.reload_time > 0.0:
		rp = weapon.reload_progress()

	# ADS
	var aim: bool = (force_ads or (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
		and Input.is_action_pressed("aim"))) and not weapon.data.melee and not grenade_busy() and not reloading and not sprinting and switch_t <= 0.0
	var cycling_bolt: bool = weapon.data.bolt_action and weapon.shot_progress() < 0.86
	var aim_rate: float = weapon.data.ads_rate / (bonus_modifiers.aim_time if aim else 1.0)
	ads = move_toward(ads, 1.0 if aim and not cycling_bolt else 0.0, delta * aim_rate)
	camera.fov = lerpf(base_fov, weapon.data.ads_fov * base_fov / 80.0, smoothstep(0.0, 1.0, ads))
	head.position.y = lerp(1.62, 1.54, ads)

	# regeneración (online la lleva el host y llega por rpc_hp)
	if not Net.online and health < MAX_HEALTH:
		var heal_time := maxf(0.0, delta - regen_wait)
		regen_wait = maxf(0.0, regen_wait - delta)
		if heal_time > 0.0:
			health = minf(MAX_HEALTH, health + REGEN_RATE * heal_time)
			health_changed.emit(health, MAX_HEALTH)

	# Retroceso de cámara. El impulso del arma se anima por separado.
	_advance_recoil(delta)
	vm_cam.global_transform = camera.global_transform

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

	view_kick *= exp(-delta * (weapon.data.recoil_recovery + 7.0))
	var strafe := velocity.dot(global_basis.x) / WALK_SPEED
	var sway_target := look_sway + Vector2(strafe * 0.40, 0.0)
	weapon_sway = weapon_sway.lerp(sway_target.clamp(Vector2(-1.0, -1.0), Vector2.ONE),
		1.0 - exp(-delta * 15.0))
	look_sway *= exp(-delta * 24.0)

	var bob := Vector2(sin(bob_time) * bob_amp, absf(cos(bob_time)) * bob_amp * 0.7)
	# bob en metros (el viewmodel 3D vive en el espacio de la cámara)
	var bob_m := bob * 0.0013 * (1.0 - ads * 0.85)
	idle_pose_time += delta
	var idle := Vector2(sin(idle_pose_time * 1.2) + 0.28 * sin(idle_pose_time * 2.9),
		cos(idle_pose_time * 1.7))
	bob_m += idle * weapon.data.draw_time * 0.004 * (1.0 - smoothstep(0.3, 1.5, horizontal))

	var sprint_pose_rate: float = 7.0 if sprinting else 1.0 / (
		weapon.data.sprint_recovery * bonus_modifiers.sprint_recovery)
	sprint_pose = move_toward(sprint_pose, 1.0 if sprinting else 0.0, delta * sprint_pose_rate)
	vm_rect.visible = not scope_active()
	viewmodel.pose(ads, bob_m, view_kick, switch_t / switch_duration, reloading, rp,
		reloading and weapon.ammo == 0, sprint_pose, weapon.shot_progress(), weapon.ammo == 0,
		not grenade_busy(), weapon_sway, delta)


# ---------------------------------------------------------------- red

## 20 Hz de envío: suficiente para un rifle hitscan con interpolación del lado
## receptor. Todavía sin predicción del jugador local (llega en MP1b).
func _net_send(delta: float) -> void:
	if not net_spawn_ready or not Net.is_ready():
		return
	net_accum += delta
	if net_accum < NET_SEND_INTERVAL:
		return
	net_accum = fmod(net_accum, NET_SEND_INTERVAL)
	if Net.dedicated:
		get_parent().online_round.move_player.rpc_id(1, online_life, global_position, rotation.y, is_on_floor())
	else:
		net_state.rpc(global_position, rotation.y, head.rotation.x if head else 0.0)


## Interpolación con buffer: se dibuja al remoto NET_INTERP segundos en el
## pasado y se mezcla entre los dos estados que rodean ese instante. Con 20 Hz
## de envío el movimiento queda continuo aunque lleguen paquetes irregulares.
## El buffer no se recorta por delante: el host lo usa para rebobinar (lag comp).
func _remote_tick(_delta: float) -> void:
	if net_states.is_empty():
		return
	var delay := 0.0 if Net.dedicated and Net.is_host else NET_INTERP
	var s := sample_state(Time.get_ticks_msec() * 0.001 - delay)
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
	if is_local or Net.dedicated or multiplayer.get_remote_sender_id() != net_id:
		return
	accept_net_state(pos, yaw)


func accept_net_state(pos: Vector3, yaw: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if not net_states.is_empty():
		var last: Dictionary = net_states[net_states.size() - 1]
		# descarta duplicados (reordenación / reenvío de ENet)
		var lpos: Vector3 = last.pos
		if not Net.dedicated and lpos.is_equal_approx(pos) and absf(last.yaw - yaw) < 0.0005:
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
func apply_net_health(value: float, source := Vector3.INF) -> void:
	var prev := health
	health = value
	if is_local:
		if value < prev:
			damaged.emit(prev - value, source)
			Sfx.play("hurt", -8.0, randf_range(0.94, 1.06))
		health_changed.emit(maxf(health, 0.0), MAX_HEALTH)
		if health <= 0.0 and alive:
			health = 0.0
			_die()
	else:
		health_changed.emit(maxf(health, 0.0), MAX_HEALTH)


# ---------------------------------------------------------------- combate

func add_recoil(pitch: float, yaw: float) -> void:
	var impulse := Vector2(pitch, yaw)
	recoil += impulse * 0.58
	recoil_pending += impulse * 0.42
	# Un disparo nuevo prolonga el asentamiento lento durante la ráfaga.
	recoil_hold_left = minf(0.11, 60.0 / weapon.data.rpm * 0.92)
	_apply_recoil_rotation()


func _advance_recoil(delta: float) -> void:
	var rate: float = weapon.data.recoil_recovery
	var held := minf(delta, recoil_hold_left)
	if held > 0.0:
		_step_recoil(held, rate * 0.38)
		recoil_hold_left -= held
	if delta > held:
		_step_recoil(delta - held, rate)
	_apply_recoil_rotation()


func _step_recoil(delta: float, rate: float) -> void:
	const RISE := 57.0
	var rise_decay := exp(-delta * RISE)
	var recovery := exp(-delta * rate)
	# Respuesta continua del impulso pendiente, independiente de la tasa de cuadros.
	var transfer := RISE * delta * rise_decay if is_equal_approx(rate, RISE) \
		else (RISE / (RISE - rate)) * (recovery - rise_decay)
	recoil = recoil * recovery + recoil_pending * transfer
	recoil_pending *= rise_decay


func _apply_recoil_rotation() -> void:
	recoil = recoil.clamp(Vector2(-0.45, -0.25), Vector2(0.45, 0.25))
	camera.rotation.x = recoil.x
	camera.rotation.y = recoil.y


func eject_case() -> void:
	if not alive or grenade_busy():
		return
	var id: String = weapon.data.id
	var port := Vector3(0.035, 0.035, -0.142)
	var size := Vector3.ONE
	match id:
		"pistol", "condor":
			port = Vector3(0.028, 0.050, -0.113) if id == "condor" else Vector3(0.022, 0.047, -0.101)
			size = Vector3(0.83, 0.78, 0.83)
		"smg", "arista":
			size = Vector3(0.83, 0.80, 0.83)
		"relampago":
			port = Vector3(0.050, 0.038, -0.324)
			size = Vector3(0.75, 0.78, 0.75)
		"quiebre":
			port = Vector3(0.049, 0.043, -0.355)
			size = Vector3(0.88, 0.84, 0.88)
		"shotgun", "cenzontle":
			size = Vector3(1.48, 1.58, 1.48)
		"sniper":
			size = Vector3(1.12, 1.37, 1.12)
		"svd":
			port = Vector3(0.030, 0.044, -0.170)
			size = Vector3(1.12, 1.37, 1.12)
		"vertice":
			port = Vector3(0.047, 0.044, -0.182)
	var origin: Vector3 = viewmodel.transform * port
	var lateral := Vector3(1.45, 0.93, -0.43)
	view_casings.eject(origin, lateral, size, weapon.data.shell_reload)


func kick_viewmodel(amount: float) -> void:
	view_kick = maxf(view_kick, amount)


func flash_muzzle(intensity := 1.0) -> void:
	var flash: Sprite3D = viewmodel.flash
	flash.modulate.a = lerpf(0.85, 0.60, ads) * intensity
	flash.rotation.z = randf_range(-0.26, 0.26)
	flash.scale = Vector3.ONE * (randf_range(0.90, 1.10) * lerpf(1.0, 0.80, ads))
	flash.show()
	flash_t = 0.028
	if muzzle_light != null:
		muzzle_light.light_energy = 0.9 * intensity


func take_damage(amount: float, _hit_pos := Vector3.ZERO, source := Vector3.INF) -> void:
	if not alive or invuln > 0.0 or amount <= 0.0:
		return
	health -= amount
	regen_wait = REGEN_DELAY
	damaged.emit(amount, source)
	Sfx.play("hurt", -8.0, randf_range(0.94, 1.06))
	health_changed.emit(maxf(health, 0.0), MAX_HEALTH)
	if health <= 0.0:
		health = 0.0
		_die()


func _die() -> void:
	alive = false
	cancel_grenade()
	velocity = Vector3.ZERO
	viewmodel.visible = false
	vm_rect.visible = false
	viewmodel.flash.hide()
	Sfx.play("hurt", -4.0, 0.72)
	# la muerte la registra el host: aquí solo se avisa a la UI local
	died.emit()


func respawn() -> void:
	cancel_grenade()
	global_position = respawn_pos
	velocity = Vector3.ZERO
	health = MAX_HEALTH
	alive = true
	invuln = 2.5
	regen_wait = 0.0
	stun_time = 0.0
	stamina = 1.0
	stamina_wait = 0.0
	sprint_exhausted = false
	sprinting = false
	sprint_pose = 0.0
	recoil = Vector2.ZERO
	recoil_pending = Vector2.ZERO
	recoil_hold_left = 0.0
	look_sway = Vector2.ZERO
	weapon_sway = Vector2.ZERO
	_apply_recoil_rotation()
	view_casings.clear()
	view_kick = 0.0
	ads = 0.0
	head.rotation.x = 0.0
	rotation.y = spawn_yaw
	viewmodel.visible = true
	vm_rect.visible = true
	switch_t = 0.0
	if not Net.online:
		_apply_class()
	for w in weapons:
		w.reset()
	ammo_changed.emit(weapon.ammo, weapon.reserve)
	health_changed.emit(health, MAX_HEALTH)


func _apply_class(override: Variant = null, override_slot := -1) -> void:
	var game = get_parent()
	var definition: Dictionary = game.classes.active() if override == null else override
	applied_class_slot = game.classes.selected if override == null else override_slot
	var data := Classes.Weapon.loadout()
	var was_custom := not class_slots.is_empty()
	class_slots.clear()
	if not definition.is_empty():
		class_slots.assign([definition.primary, definition.secondary, WeaponScript.KNIFE_SLOT])
	_apply_class_equipment(definition)
	for index in weapons.size():
		var parts: Dictionary = {}
		var limit := 2
		if index == definition.get("primary", -1):
			parts = definition.get("primary_parts", {})
		elif index == definition.get("secondary", -1):
			parts = definition.get("secondary_parts", {})
			limit = 1
		apply_weapon_build(index, data[index], parts, limit)
	if not class_slots.is_empty():
		equip(class_slots[0])
		previous_slot = class_slots[1]
	elif was_custom:
		equip(0)
		previous_slot = 1
	switch_t = 0.0


func apply_weapon_build(index: int, base: WeaponScript.Data, parts: Dictionary, limit: int) -> void:
	var build := Classes.resolve(base, parts, limit)
	weapons[index].data = build.data
	viewmodels[index].set_build(build.parts)


func apply_online_loadout(profile: Dictionary, base: Array[WeaponScript.Data], life: int, selection: int) -> void:
	online_life = life
	applied_class_slot = selection
	class_slots = OnlineLoadout.slots(profile, base)
	_apply_class_equipment(profile)
	var kit := OnlineLoadout.build(profile, base)
	for index in weapons.size():
		if kit.has(index):
			weapons[index].data = kit[index].data
			viewmodels[index].set_build(kit[index].parts)
		else:
			apply_weapon_build(index, base[index], {}, 2)
		weapons[index].online_shot = 0
		weapons[index].reset()
	equip(class_slots[0], false)
	previous_slot = class_slots[1]
	switch_t = 0.0
	ammo_changed.emit(weapon.ammo, weapon.reserve)


func _apply_class_equipment(profile: Dictionary) -> void:
	grenade_kind = profile.get("grenade", 0)
	bonus_modifiers = Classes.Bonuses.resolve(profile.get("bonuses", {}), grenade_kind)
	grenade_count = 1 + bonus_modifiers.extra_stuns
	impact_mark_cooldown = 0.0
	get_parent().hud.minimap.clear_impact()


func sprint_restart_threshold() -> float:
	return bonus_modifiers.sprint_restart


func mark_impact(point: Vector3) -> void:
	if bonus_modifiers.impact_duration <= 0.0 or impact_mark_cooldown > 0.0:
		return
	impact_mark_cooldown = bonus_modifiers.impact_cooldown
	get_parent().hud.minimap.mark_impact(point, bonus_modifiers.impact_duration)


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
