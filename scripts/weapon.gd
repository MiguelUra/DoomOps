extends Node3D
## Arma hitscan con recoil pattern, dispersión, ADS y feedback.
## Los números viven en `Data`: el jugador instancia una por arma y cambia de
## ranura sin tocar el código de disparo.

signal ammo_changed(mag: int, reserve: int)
signal hit_confirmed(headshot: bool)
signal reload_started
signal reload_finished

const ProcGen := preload("res://scripts/procgen.gd")
const RangeTarget := preload("res://scripts/range_target.gd")
const Data := preload("res://scripts/weapon_data.gd")
const PISTOL_DEFINITION := preload("res://assets/weapons/definitions/1911.tres")
const CONDOR_DEFINITION := preload("res://assets/weapons/definitions/condor50.tres")
const M4A1_DEFINITION := preload("res://assets/weapons/definitions/m4a1.tres")
const AK_DEFINITION := preload("res://assets/weapons/definitions/ak47.tres")
const MP5_DEFINITION := preload("res://assets/weapons/definitions/mp5.tres")
const ARISTA_DEFINITION := preload("res://assets/weapons/definitions/arista90.tres")
const SHOTGUN_DEFINITION := preload("res://assets/weapons/definitions/escopeta.tres")
const CENZONTLE_DEFINITION := preload("res://assets/weapons/definitions/cenzontle.tres")
const SNIPER_DEFINITION := preload("res://assets/weapons/definitions/francotirador.tres")
const SVD_DEFINITION := preload("res://assets/weapons/definitions/svd.tres")
const VERTICE_DEFINITION := preload("res://assets/weapons/definitions/vertice.tres")
const RELAMPAGO_DEFINITION := preload("res://assets/weapons/definitions/relampago.tres")
const QUIEBRE_DEFINITION := preload("res://assets/weapons/definitions/quiebre.tres")
const SIERRA_DEFINITION := preload("res://assets/weapons/definitions/sierra_g3.tres")
const KNIFE_DEFINITION := preload("res://assets/weapons/definitions/cuchillo.tres")

## Valores del rifle. Se mantienen como constantes porque el host valida el daño
## máximo posible de un disparo y no debe importarle qué arma lleva el tirador.
const SHOTGUN_SLOT := 3
const KNIFE_SLOT := 6
const ARISTA_SLOT := 7
const CONDOR_SLOT := 8
const SIERRA_SLOT := 9
const CENZONTLE_SLOT := 10
const SVD_SLOT := 11
const VERTICE_SLOT := 12
const RELAMPAGO_SLOT := 13
const QUIEBRE_SLOT := 14
const MELEE_CONTACT := 0.24
const READY_EPSILON := 0.000001

const DAMAGE := 26.0
const HEADSHOT_MULT := 2.0
const RPM := 620.0
const MAG_SIZE := 30
const RELOAD_TIME := 1.9
const SPREAD_HIP := 0.023
const SPREAD_ADS := 0.0022
const RANGE := 250.0


static func rifle_data() -> Data:
	return M4A1_DEFINITION.create_runtime_data() as Data


## Más cadencia y control, menos daño y alcance: obliga a acercarse.
static func smg_data() -> Data:
	return MP5_DEFINITION.create_runtime_data() as Data


static func pistol_data() -> Data:
	return PISTOL_DEFINITION.create_runtime_data() as Data


static func shotgun_data(close_range_bonus := false) -> Data:
	var data := SHOTGUN_DEFINITION.create_runtime_data() as Data
	if not close_range_bonus:
		data.close_pellet_bonus = 0.0
	return data


static func ak_data() -> Data:
	return AK_DEFINITION.create_runtime_data() as Data


static func sniper_data() -> Data:
	return SNIPER_DEFINITION.create_runtime_data() as Data


static func knife_data() -> Data:
	return KNIFE_DEFINITION.create_runtime_data() as Data


static func arista_data() -> Data:
	return ARISTA_DEFINITION.create_runtime_data() as Data


static func condor_data() -> Data:
	return CONDOR_DEFINITION.create_runtime_data() as Data


static func sierra_data() -> Data:
	return SIERRA_DEFINITION.create_runtime_data() as Data


static func loadout(include_offline := true) -> Array[Data]:
	var weapons: Array[Data] = [rifle_data(), smg_data(), pistol_data(), shotgun_data(include_offline)]
	if include_offline:
		weapons.append(ak_data())
		weapons.append(sniper_data())
		weapons.append(knife_data())
		weapons.append(arista_data())
		weapons.append(condor_data())
		weapons.append(sierra_data())
		weapons.append(CENZONTLE_DEFINITION.create_runtime_data() as Data)
		weapons.append(SVD_DEFINITION.create_runtime_data() as Data)
		weapons.append(VERTICE_DEFINITION.create_runtime_data() as Data)
		weapons.append(RELAMPAGO_DEFINITION.create_runtime_data() as Data)
		weapons.append(QUIEBRE_DEFINITION.create_runtime_data() as Data)
	return weapons


var player
var camera: Camera3D
var data: Data = rifle_data()

var ammo := 30
var reserve := -1  # -1 = infinita (prototipo)
var cooldown := 0.0
var last_shot_interval := 0.0
var burst_left := 0
var reloading := false
var reload_t := 0.0
var has_fired := false
var recoil_step := 0
var recoil_chain_left := 0.0
var fire_queued := false
var fire_was_requested := false
var cadence_credit := 0.0
var melee_pending := false
var online_shot := 0
var tracer_mesh: BoxMesh
var tracer_mat: StandardMaterial3D
var shots_since_tracer := 0
var impact_marks: Array[Sprite3D] = []
static var _spark_mesh: BoxMesh


func display_name() -> String:
	return data.display


func _ready() -> void:
	ammo = data.mag
	tracer_mesh = BoxMesh.new()
	tracer_mesh.size = Vector3(0.010, 0.010, 1.0)

	tracer_mat = StandardMaterial3D.new()
	tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer_mat.albedo_color = Color(1.0, 0.70, 0.30, 0.75)
	tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _process(delta: float) -> void:
	var old_cycle := shot_progress()
	recoil_chain_left = maxf(0.0, recoil_chain_left - delta)
	var time_left := cooldown - delta
	cooldown = time_left if time_left > READY_EPSILON else 0.0
	if player == null or player.weapon != self:
		fire_was_requested = false
		cadence_credit = 0.0
		return
	if data.pump_action and old_cycle < 0.52 and shot_progress() >= 0.52:
		Sfx.play("bolt", -9.0, 0.76)
		player.eject_case()
	if data.bolt_action and old_cycle < 0.56 and shot_progress() >= 0.56:
		Sfx.play("bolt", -7.0, 0.91)
		player.eject_case()
	var can_fire: bool = player != null and player.alive and (not Net.dedicated or player.net_spawn_ready) \
		and player.switch_t <= 0.0 \
		and player.stun_time <= 0.0 and not player.grenade_busy() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if melee_pending:
		if not can_fire:
			melee_pending = false
		elif shot_progress() >= MELEE_CONTACT:
			melee_pending = false
			_resolve_melee()
	var ready_pose: bool = player.sprint_pose <= 0.0
	if not can_fire:
		fire_queued = false
	if not can_fire or not ready_pose:
		_interrupt_burst()

	var fire_pressed := can_fire and Input.is_action_just_pressed("fire")
	if reloading:
		# Solo un clic nuevo puede interrumpir una recarga por cartuchos.
		if fire_pressed and ready_pose and data.shell_reload and ammo > 0 and cooldown <= 0.0:
			cancel_reload()
		else:
			_advance_reload(delta)
			return

	if fire_pressed and data.fires_on_press() and burst_left == 0:
		fire_queued = true
	var wants_fire := fire_queued or burst_left > 0 if data.fires_on_press() else Input.is_action_pressed("fire")
	var carry_phase := fire_was_requested
	var phase_credit := cadence_credit if carry_phase else 0.0
	fire_was_requested = can_fire and wants_fire and ready_pose
	if not fire_was_requested:
		cadence_credit = 0.0

	if not can_fire:
		return
	if Input.is_action_just_pressed("reload") and ammo < data.mag and (not data.shell_reload or cooldown <= 0.0):
		start_reload()
		return
	if wants_fire and ready_pose and time_left <= phase_credit + READY_EPSILON:
		fire_queued = false
		if ammo <= 0 and not data.melee:
			Sfx.play("empty", -8.0)
			start_reload()
		else:
			_fire()
			# El sobrante solo afecta al próximo tiro, no a la fase de la animación.
			# Si un cuadro dura un ciclo entero, la secuencia vuelve a arrancar.
			cadence_credit = clampf(phase_credit - time_left, 0.0, delta) if carry_phase and delta < cooldown else 0.0


func _advance_reload(delta: float) -> void:
	reload_t -= delta
	while reloading and reload_t <= 0.0:
		ammo = mini(data.mag, ammo + 1) if data.shell_reload else data.mag
		ammo_changed.emit(ammo, reserve)
		if data.shell_reload:
			Sfx.play("mag_in", -10.0, 0.85)
		if ammo < data.mag:
			reload_t += data.reload_time
		else:
			cancel_reload()
			reload_finished.emit()


func reload_duration() -> float:
	return reload_seconds(data, ammo, player.bonus_modifiers if player else null)


static func reload_seconds(stats: Data, count: int, modifiers) -> float:
	if stats.shell_reload:
		return stats.reload_time * (modifiers.first_shell if count == 0 and modifiers else 1.0)
	if count == 0:
		var extra: float = modifiers.empty_reload_extra if modifiers else 1.0
		return stats.reload_time + stats.empty_reload_extra * extra
	return stats.reload_time * (modifiers.partial_reload if modifiers else 1.0)


func reload_progress() -> float:
	return clampf(1.0 - reload_t / reload_duration(), 0.0, 1.0)


func shot_progress() -> float:
	return clampf((last_shot_interval - cooldown) * data.rpm / 60.0, 0.0, 1.0) if has_fired else 1.0


func _interrupt_burst() -> void:
	if burst_left > 0:
		var gap := maxf(0.0, data.burst_recovery - (last_shot_interval - cooldown))
		cooldown = maxf(cooldown, gap)
		last_shot_interval = maxf(last_shot_interval, data.burst_recovery)
		burst_left = 0


func cancel_reload() -> void:
	reloading = false
	reload_t = 0.0


func start_reload() -> void:
	if data.melee or reloading or ammo == data.mag or (data.shell_reload and cooldown > 0.0):
		return
	_interrupt_burst()
	reloading = true
	fire_queued = false
	fire_was_requested = false
	cadence_credit = 0.0
	recoil_chain_left = 0.0
	reload_t = reload_duration()
	if not data.shell_reload:
		Sfx.play("reload_out", -10.0, randf_range(0.96, 1.05))
	reload_started.emit()
	if Net.dedicated and player != null and player.net_spawn_ready and Net.is_ready():
		player.get_parent().online_round.reload.rpc_id(1, player.online_life, player.slot)


func reset() -> void:
	recoil_chain_left = 0.0
	melee_pending = false
	ammo = data.mag
	shots_since_tracer = 0
	has_fired = false
	last_shot_interval = 0.0
	burst_left = 0
	fire_queued = false
	fire_was_requested = false
	cadence_credit = 0.0
	reloading = false
	reload_t = 0.0
	cooldown = 0.0
	ammo_changed.emit(ammo, reserve)


## Se llama al desenfundar: cancela recarga y dispara el bloqueo de `switch_t`.
func raise() -> void:
	_interrupt_burst()
	recoil_chain_left = 0.0
	melee_pending = false
	if data.melee:
		has_fired = false
	cancel_reload()
	fire_queued = false
	fire_was_requested = false
	cadence_credit = 0.0
	if not data.fires_on_press():
		cooldown = 0.0
		has_fired = false


func get_spread() -> float:
	var ads: float = player.ads if player else 0.0
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length() if player else 0.0
	return spread_for(data, ads, speed > 1.5, player != null and not player.is_on_floor())


static func spread_for(stats: Data, ads: float, moving: bool, airborne := false) -> float:
	var spread := lerpf(stats.spread_hip, stats.spread_ads, ads)
	if moving:
		spread *= lerpf(1.6, stats.ads_movement_spread, ads)
	return spread * 1.5 if airborne else spread


static func can_hear_shot(space: PhysicsDirectSpaceState3D, origin: Vector3, listener: Vector3,
		radius: float) -> bool:
	var distance := origin.distance_squared_to(listener)
	if distance > radius * radius:
		return false
	return distance <= radius * radius * 0.25 or space.intersect_ray(
		PhysicsRayQueryParameters3D.create(origin, listener, 1)).is_empty()


func damage_at_distance(distance: float) -> float:
	return damage_for(data, distance)


static func damage_for(data: Data, distance: float) -> float:
	if not data.shell_reload:
		if data.far_damage <= 0.0:
			return data.damage
		var falloff := smoothstep(data.falloff_range.x, data.falloff_range.y, distance)
		return lerpf(data.damage, data.far_damage, falloff)
	if data.close_pellet_bonus == 0.0:
		return data.damage * lerpf(1.0, 0.35, smoothstep(7.0, 29.0, distance))
	var close_transition := smoothstep(9.0, 12.0, distance)
	var far_transition := smoothstep(12.0, 16.0, distance)
	var close_bonus := data.close_pellet_bonus * (1.0 - 0.5 * (close_transition + far_transition))
	return (data.damage + close_bonus) * lerpf(1.0, 0.35, smoothstep(16.0, 29.0, distance))


func _shotgun_offsets(spread: float) -> PackedVector2Array:
	return shot_offsets(data.pellets, spread, randi())


static func shot_offsets(pellet_count: int, spread: float, seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var offsets := PackedVector2Array()
	var rotation := rng.randf() * TAU
	if pellet_count == 1:
		offsets.append(Vector2.from_angle(rotation) * sqrt(rng.randf()) * spread)
		return offsets
	# Los pares opuestos mantienen el centro del grupo sobre la mira.
	for pellet in range(0, pellet_count - 1, 2):
		var angle := rotation + PI * float(pellet) / float(pellet_count)
		var radius := sqrt(rng.randf_range(pellet + 0.35, pellet + 1.65) / pellet_count) * spread
		var offset := Vector2.from_angle(angle) * radius
		offsets.append(offset)
		offsets.append(-offset)
	if pellet_count % 2 != 0:
		offsets.append(Vector2.ZERO)
	return offsets


func _fire() -> void:
	var game = player.get_parent()
	var practice = game.practice
	var practicing: bool = practice != null and practice.active
	if data.melee:
		if cooldown <= 0.0:
			has_fired = true
			cooldown = 60.0 / data.rpm
			last_shot_interval = cooldown
			melee_pending = true
			if practicing:
				practice.record_shot()
			Sfx.play("knife_swing", -9.0)
		return
	if ammo <= 0 or reloading:
		return
	ammo -= 1
	var starts_burst := burst_left == 0
	burst_left = data.burst_remaining(burst_left, ammo)
	if Net.online and not Net.dedicated:
		game.report_weapon_fired()
	if practicing:
		practice.record_shot()
	has_fired = true
	cooldown = data.shot_interval(burst_left)
	last_shot_interval = cooldown
	ammo_changed.emit(ammo, reserve)

	var basis := camera.global_transform.basis
	var screen_center := camera.get_viewport().get_visible_rect().get_center()
	var aim_direction := camera.project_ray_normal(screen_center)
	var spread := get_spread()
	var origin := camera.global_position
	var muzzle: Vector3 = player.visual_muzzle_position()
	game.team_match.report_player_shot(origin, data.shot_hearing_distance())
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [player.get_rid()]
	var victims := {}
	var tracer_end := origin + aim_direction * minf(data.range, 90.0)
	var wall_hit := {}
	var wall_marks: Array[Dictionary] = []
	var pattern: PackedVector2Array
	if Net.dedicated:
		online_shot += 1
		pattern = shot_offsets(data.pellets, spread, online_shot)
		game.online_round.fire.rpc_id(1, player.online_life, player.slot, aim_direction, player.ads, online_shot, starts_burst)
	else:
		pattern = _shotgun_offsets(spread) if data.pellets > 1 else PackedVector2Array()
	for pellet in data.pellets:
		var offset := pattern[pellet] if not pattern.is_empty() else Vector2.from_angle(randf() * TAU) * sqrt(randf()) * spread
		var direction := (aim_direction + basis.x * offset.x + basis.y * offset.y).normalized()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			origin, origin + direction * data.range, 1 | 2 | 4, exclude))
		if pellet == 0:
			tracer_end = hit.get("position", origin + direction * minf(data.range, 90.0))
		if hit.is_empty() or not is_instance_valid(hit.collider):
			continue
		if wall_hit.is_empty():
			wall_hit = hit
		var collider: Node3D = hit.collider
		if data.pellets > 1 and collider is StaticBody3D and not collider is RangeTarget:
			wall_marks.append(hit)
		if collider.has_method("take_damage"):
			var height: float = hit.position.y - collider.global_position.y
			var headshot := height > 1.25
			var entry: Dictionary = victims.get(collider, {"damage": 0.0, "headshot": false, "point": hit.position})
			var damage := damage_at_distance(origin.distance_to(hit.position))
			if headshot:
				damage *= data.headshot_mult
			elif height >= 1.05:
				damage *= data.upper_torso_mult
			entry.damage += damage
			entry.headshot = entry.headshot or headshot
			if data.pellets > 1 and collider is RangeTarget:
				var pellet_points: Array = entry.get("pellet_points", [])
				pellet_points.append(hit.position)
				entry.pellet_points = pellet_points
			victims[collider] = entry
	if not Net.dedicated:
		_resolve_hits(victims)
	if not wall_hit.is_empty():
		_spawn_impact(wall_hit.position, wall_hit.normal,
			data.pellets == 1 and wall_hit.collider is StaticBody3D and not practicing)
	for hit in wall_marks:
		_add_impact_mark(hit.position, hit.normal)

	if not data.shell_reload:
		shots_since_tracer = (shots_since_tracer + 1) % 3
		if shots_since_tracer == 0:
			# Tras el destello cercano, la traza sigue la trayectoria del impacto.
			_spawn_tracer(origin, tracer_end)

	# Sonido del disparo: el propio es 2D (siempre igual de fuerte), y una cola
	# 3D en la boca del arma para que se posicione en el mundo.
	var pitch := data.sound_pitch
	if data.suppressed:
		Sfx.play("suppressed_shot", -10.0, randf_range(0.95, 1.05) * pitch)
		Sfx.play_at("suppressed_shot", muzzle, -23.0, randf_range(0.9, 1.1) * pitch)
	else:
		Sfx.play(data.shot_sound, -7.0, randf_range(0.95, 1.05) * pitch)
		Sfx.play_at("shot_far", muzzle, -14.0, randf_range(0.9, 1.1) * pitch)

	var impulse := _next_recoil(player.ads)
	player.add_recoil(impulse.x, impulse.y)
	player.kick_viewmodel(data.view_kick * lerpf(1.22, 1.0, player.ads))
	player.flash_muzzle(0.16 if data.suppressed else 1.0)
	if not data.pump_action and not data.bolt_action:
		player.eject_case()


func _next_recoil(ads: float) -> Vector2:
	if recoil_chain_left <= 0.0:
		recoil_step = 0
	var step := data.recoil_pattern[recoil_step]
	recoil_step = (recoil_step + 1) % data.recoil_pattern.size()
	recoil_chain_left = maxf(0.26, 60.0 / data.rpm * 1.32)
	return step * Vector2(data.recoil_pitch, data.recoil_yaw) * lerpf(data.hip_recoil, 1.0, ads)


func _resolve_melee() -> void:
	var origin := camera.global_position
	if Net.dedicated:
		if Net.is_ready():
			player.get_parent().online_round.slash.rpc_id(1, player.online_life, player.slot, -camera.global_basis.z)
		return
	var target := origin - camera.global_basis.z * data.range
	var query := PhysicsRayQueryParameters3D.create(origin, target, 1 | 2 | 4, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	if is_instance_valid(hit.collider) and hit.collider.has_method("take_damage"):
		_resolve_hits({hit.collider: {"damage": data.damage, "headshot": false, "point": hit.position}})


func _resolve_hits(victims: Dictionary) -> void:
	var best: Node3D
	var hit_enemy := false
	var hit_head := false
	var team_match = player.get_parent().team_match
	for collider in victims:
		var entry: Dictionary = victims[collider]
		if Net.online and collider.has_method("report_player_hit"):
			if best == null or entry.damage > victims[best].damage:
				best = collider
			continue
		var accepted := true
		if team_match != null and team_match.active:
			accepted = team_match.damage_actor(collider, player, entry.damage, entry.point)
		elif collider.has_method("report_player_hit"):
			collider.report_player_hit(entry.damage, entry.point, entry.headshot, player.net_id)
		elif collider is RangeTarget and entry.has("pellet_points"):
			collider.take_pellet_hits(entry.damage, entry.pellet_points)
		else:
			collider.take_damage(entry.damage, entry.point)
		if accepted:
			hit_enemy = true
			hit_head = hit_head or entry.headshot
			if not Net.online and not collider is RangeTarget:
				player.mark_impact(collider.global_position)
	if best != null:
		# ENet valida un informe por disparo. Se usa el rival con más impacto.
		var entry: Dictionary = victims[best]
		best.report_player_hit(entry.damage, entry.point, entry.headshot, player.net_id)
		hit_enemy = true
		hit_head = entry.headshot
	if hit_enemy:
		hit_confirmed.emit(hit_head)


func _spawn_tracer(origin: Vector3, hit: Vector3) -> void:
	const START := 2.5
	const LENGTH := 0.85
	var distance := origin.distance_to(hit)
	if distance < START + LENGTH:
		return
	var dir := (hit - origin) / distance
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x := up_ref.cross(dir).normalized()
	var y := dir.cross(x).normalized()
	var first := START + LENGTH * 0.5
	var last := minf(distance, 23.0) - LENGTH * 0.5

	var mi := MeshInstance3D.new()
	mi.mesh = tracer_mesh
	mi.material_override = tracer_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.get_parent().add_child(mi)
	mi.global_transform = Transform3D(Basis(x, y, dir * LENGTH), origin + dir * first)

	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", origin + dir * last,
		clampf((last - first) / 260.0, 0.018, 0.052))
	tw.tween_callback(mi.queue_free)


func _spawn_impact(pos: Vector3, normal: Vector3, mark_surface: bool) -> void:
	if normal.length_squared() < 0.1:
		return
	_sparks(pos, normal)
	if not mark_surface:
		return
	_add_impact_mark(pos, normal)


func _add_impact_mark(pos: Vector3, normal: Vector3) -> void:
	var mark := _make_impact_mark(pos, normal)
	player.get_parent().add_child(mark)
	if impact_marks.size() >= 16:
		impact_marks.pop_front().queue_free()
	impact_marks.append(mark)
	mark.tree_exiting.connect(func(): impact_marks.erase(mark))

	var tw := mark.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(mark, "modulate:a", 0.0, 0.8)
	tw.tween_callback(mark.queue_free)


## Monta los mismos efectos delante de la cámara para el primer renderizado.
func make_impact_preview() -> Node3D:
	var preview := Node3D.new()
	preview.add_child(_make_impact_mark(Vector3(-0.08, 0.0, -0.4), Vector3.BACK))
	preview.add_child(_make_sparks(Vector3(0.08, 0.0, -0.4), Vector3.BACK))
	return preview


func _make_impact_mark(pos: Vector3, normal: Vector3) -> Sprite3D:
	var up_ref := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := up_ref.cross(normal).normalized()
	var z := x.cross(normal).normalized()
	var mark := Sprite3D.new()
	mark.texture = _hole_texture()
	mark.pixel_size = 0.16 / mark.texture.get_width()
	mark.axis = Vector3.AXIS_Y
	mark.transform = Transform3D(Basis(x, normal, z), pos + normal * 0.005)
	mark.modulate.a = 0.95
	return mark


## Chispas + polvo del impacto: barato, pero es la mitad del feedback del disparo.
func _sparks(pos: Vector3, normal: Vector3) -> void:
	var p := _make_sparks(pos, normal)
	player.get_parent().add_child(p)
	get_tree().create_timer(0.45).timeout.connect(p.queue_free)


func _make_sparks(pos: Vector3, normal: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 9
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.28
	p.direction = normal
	p.spread = 42.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	p.damping_min = 2.0
	p.damping_max = 5.0

	if _spark_mesh == null:
		_spark_mesh = BoxMesh.new()
		_spark_mesh.size = Vector3(0.035, 0.035, 0.035)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_spark_mesh.material = mat
	p.mesh = _spark_mesh
	p.position = pos + normal * 0.03
	p.color = Color(1.6, 1.1, 0.45, 1.0)
	p.emitting = true
	return p


static var _hole_tex: Texture2D

func _hole_texture() -> Texture2D:
	if _hole_tex == null:
		_hole_tex = ProcGen.bullet_hole_texture()
	return _hole_tex
