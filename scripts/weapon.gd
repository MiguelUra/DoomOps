extends Node3D
## Arma hitscan con recoil pattern, dispersión, ADS y feedback.
## Los números viven en `Data`: el jugador instancia una por arma y cambia de
## ranura sin tocar el código de disparo.

signal ammo_changed(mag: int, reserve: int)
signal hit_confirmed(headshot: bool)
signal reload_started
signal reload_finished

const ProcGen := preload("res://scripts/procgen.gd")

## Valores del rifle. Se mantienen como constantes porque el host valida el daño
## máximo posible de un disparo y no debe importarle qué arma lleva el tirador.
const KNIFE_SLOT := 6
const ARISTA_SLOT := 7
const CONDOR_SLOT := 8
const SIERRA_SLOT := 9
const MELEE_CONTACT := 0.24

const DAMAGE := 26.0
const HEADSHOT_MULT := 2.0
const RPM := 620.0
const MAG_SIZE := 30
const RELOAD_TIME := 1.9
const SPREAD_HIP := 0.020
const SPREAD_ADS := 0.0022
const RANGE := 250.0


## Estadísticas de un arma. Todo lo que diferencia una SMG de un rifle está aquí.
class Data:
	var id := "rifle"
	var display := "M4A1"
	var damage := 26.0
	var headshot_mult := 2.0
	var rpm := 620.0
	var mag := 30
	var reload_time := 1.9
	var spread_hip := 0.020
	var spread_ads := 0.0022
	var ads_fov := 55.0
	var range := 250.0
	# Cada arma de fuego configura su propio retroceso en su ficha.
	var recoil_pitch := 0.0
	var recoil_yaw := 0.0
	var recoil_pattern := PackedVector2Array()
	var recoil_recovery := 10.0
	var hip_recoil := 1.0
	var view_kick := 0.0
	## Multiplicador del sonido: la SMG suena más seca y aguda.
	var sound_pitch := 1.0
	var shot_sound := "shot"
	var pellets := 1
	var semi_auto := false
	var shell_reload := false
	var bolt_action := false
	var melee := false


static func rifle_data() -> Data:
	var d := Data.new()
	d.id = "rifle"
	d.display = "M4A1"
	d.recoil_pitch = 0.044 # Más alto = la puntería sube más por disparo.
	d.recoil_yaw = 0.009 # Más alto = más desplazamiento lateral en ambos sentidos.
	d.view_kick = 0.43 # Más alto = el modelo del arma se sacude más.
	d.recoil_recovery = 10.0 # Más alto = la cámara y el arma se estabilizan antes.
	d.hip_recoil = 1.38 # Multiplica el retroceso de cámara desde la cadera. 1.0 aplica el mismo impulso que al apuntar.
	# Cada Vector2 es un disparo. X escala la subida. En Y, el signo marca el lado y la magnitud cuánto se mueve.
	d.recoil_pattern = PackedVector2Array([
		Vector2(1.0, -0.20), Vector2(1.04, 0.29), Vector2(1.08, 0.48),
		Vector2(1.12, 0.36), Vector2(1.08, -0.25), Vector2(1.04, -0.37),
	])
	return d


## Más cadencia y control, menos daño y alcance: obliga a acercarse.
static func smg_data() -> Data:
	var d := Data.new()
	d.id = "smg"
	d.display = "MP5"
	d.damage = 18.0
	d.headshot_mult = 1.8
	d.rpm = 900.0
	d.mag = 32
	d.reload_time = 1.55
	d.spread_hip = 0.027
	d.spread_ads = 0.0045
	d.ads_fov = 62.0
	d.range = 120.0
	d.recoil_pitch = 0.014 # Más alto = la puntería sube más por disparo.
	d.recoil_yaw = 0.0048 # Más alto = más desplazamiento lateral en ambos sentidos.
	d.view_kick = 0.37 # Más alto = el modelo del arma se sacude más.
	d.sound_pitch = 1.14
	d.recoil_recovery = 12.5 # Más alto = la cámara y el arma se estabilizan antes.
	d.hip_recoil = 1.31 # Multiplica el retroceso de cámara desde la cadera. 1.0 aplica el mismo impulso que al apuntar.
	# Cada Vector2 es un disparo. X escala la subida. En Y, el signo marca el lado y la magnitud cuánto se mueve.
	d.recoil_pattern = PackedVector2Array([
		Vector2(0.84, 0.38), Vector2(0.9, -0.53), Vector2(0.97, 0.63),
		Vector2(1.04, -0.36), Vector2(1.06, -0.45), Vector2(1.06, 0.51),
	])
	return d


static func pistol_data() -> Data:
	var d := Data.new()
	d.id = "pistol"
	d.display = "1911"
	d.damage = 33.0
	d.headshot_mult = 1.5
	d.rpm = 360.0
	d.mag = 7
	d.reload_time = 1.45
	d.spread_hip = 0.024
	d.spread_ads = 0.004
	d.ads_fov = 64.0
	d.range = 70.0
	d.recoil_pitch = 0.027 # Más alto = la puntería sube más por disparo.
	d.recoil_yaw = 0.005 # Más alto = más desplazamiento lateral en ambos sentidos.
	d.view_kick = 0.76 # Más alto = el modelo del arma se sacude más.
	d.sound_pitch = 1.10
	d.shot_sound = "pistol_shot"
	d.semi_auto = true
	d.recoil_recovery = 12.0 # Más alto = la cámara y el arma se estabilizan antes.
	d.hip_recoil = 1.23 # Multiplica el retroceso de cámara desde la cadera. 1.0 aplica el mismo impulso que al apuntar.
	# Cada Vector2 es un disparo. X escala la subida. En Y, el signo marca el lado y la magnitud cuánto se mueve.
	d.recoil_pattern = PackedVector2Array([
		Vector2(1.08, -0.18), Vector2(1.0, 0.20), Vector2(1.06, 0.32),
	])
	return d


static func shotgun_data() -> Data:
	var d := Data.new()
	d.id = "shotgun"
	d.display = "Escopeta"
	d.damage = 6.5
	d.headshot_mult = 1.0
	d.rpm = 86.0
	d.mag = 5
	d.reload_time = 0.58
	d.spread_hip = 0.072
	d.spread_ads = 0.055
	d.ads_fov = 62.0
	d.range = 45.0
	d.recoil_pitch = 0.045 # Más alto = la puntería sube más por disparo.
	d.recoil_yaw = 0.005 # Más alto = más desplazamiento lateral en ambos sentidos.
	d.view_kick = 1.18 # Más alto = el modelo del arma se sacude más.
	d.sound_pitch = 0.85
	d.shot_sound = "shotgun_shot"
	d.pellets = 8
	d.semi_auto = true
	d.shell_reload = true
	d.recoil_recovery = 7.7 # Más alto = la cámara y el arma se estabilizan antes.
	d.hip_recoil = 1.21 # Multiplica el retroceso de cámara desde la cadera. 1.0 aplica el mismo impulso que al apuntar.
	# Cada Vector2 es un disparo. X escala la subida. En Y, el signo marca el lado y la magnitud cuánto se mueve.
	d.recoil_pattern = PackedVector2Array([
		Vector2(1.16, 0.36), Vector2(1.08, -0.42), Vector2(1.11, 0.26),
	])
	return d


static func ak_data() -> Data:
	var d := Data.new()
	d.id = "ak"
	d.display = "AK-47"
	d.damage = 32.0
	d.rpm = 575.0
	d.range = 215.0
	d.reload_time = 2.18
	d.spread_hip = 0.026
	d.spread_ads = 0.0031
	d.recoil_pitch = 0.047 # Más alto = la puntería sube más por disparo.
	d.recoil_yaw = 0.008 # Más alto = más desplazamiento lateral en ambos sentidos.
	d.view_kick = 0.78 # Más alto = el modelo del arma se sacude más.
	d.sound_pitch = 0.84
	d.recoil_recovery = 8.8 # Más alto = la cámara y el arma se estabilizan antes.
	d.hip_recoil = 1.31 # Multiplica el retroceso de cámara desde la cadera. 1.0 aplica el mismo impulso que al apuntar.
	# Cada Vector2 es un disparo. X escala la subida. En Y, el signo marca el lado y la magnitud cuánto se mueve.
	d.recoil_pattern = PackedVector2Array([
		Vector2(0.95, 0.13), Vector2(1.06, 0.35), Vector2(1.14, 0.56),
		Vector2(1.19, 0.74), Vector2(1.17, -0.47), Vector2(1.14, -0.56),
	])
	return d


static func sniper_data() -> Data:
	var d := Data.new()
	d.id = "sniper"
	d.display = "Francotirador"
	d.damage = 78.0
	d.headshot_mult = 1.75
	d.rpm = 48.0
	d.mag = 5
	d.reload_time = 2.65
	d.spread_hip = 0.055
	d.spread_ads = 0.0008
	d.ads_fov = 25.0
	d.range = 420.0
	d.recoil_pitch = 0.043 # Más alto = la puntería sube más por disparo.
	d.recoil_yaw = 0.005 # Más alto = más desplazamiento lateral en ambos sentidos.
	d.view_kick = 1.08 # Más alto = el modelo del arma se sacude más.
	d.shot_sound = "sniper_shot"
	d.semi_auto = true
	d.bolt_action = true
	d.recoil_recovery = 7.8 # Más alto = la cámara y el arma se estabilizan antes.
	d.hip_recoil = 1.22 # Multiplica el retroceso de cámara desde la cadera. 1.0 aplica el mismo impulso que al apuntar.
	# Cada Vector2 es un disparo. X escala la subida. En Y, el signo marca el lado y la magnitud cuánto se mueve.
	d.recoil_pattern = PackedVector2Array([
		Vector2(1.21, -0.33), Vector2(1.12, 0.28), Vector2(1.17, -0.20),
	])
	return d


static func knife_data() -> Data:
	var d := Data.new()
	d.id = "knife"
	d.display = "Cuchillo"
	d.melee = true
	d.mag = 0
	d.damage = 100.0
	d.rpm = 96.0
	d.range = 1.85
	d.semi_auto = true
	return d


static func arista_data() -> Data:
	var d := smg_data()
	d.id = "arista"
	d.display = "Arista 90"
	d.damage = 16.0
	d.rpm = 835.0
	d.mag = 48
	d.reload_time = 2.12
	d.range = 104.0
	d.ads_fov = 59.0
	d.recoil_pitch = 0.016
	d.recoil_yaw = 0.004
	d.view_kick = 0.34
	d.sound_pitch = 1.25
	d.recoil_pattern = PackedVector2Array([Vector2(0.82, -0.24), Vector2(0.97, 0.16),
		Vector2(1.02, 0.36), Vector2(1.09, -0.12), Vector2(1.12, -0.31)])
	return d


static func condor_data() -> Data:
	var d := pistol_data()
	d.id = "condor"
	d.display = "Cóndor 50"
	d.damage = 48.0
	d.rpm = 250.0
	d.reload_time = 1.79
	d.range = 91.0
	d.ads_fov = 60.0
	d.recoil_pitch = 0.049
	d.recoil_yaw = 0.007
	d.view_kick = 1.0
	d.sound_pitch = 0.82
	d.recoil_recovery = 9.0
	d.recoil_pattern = PackedVector2Array([Vector2(1.22, 0.21), Vector2(0.92, -0.17), Vector2(1.14, 0.35)])
	return d


static func sierra_data() -> Data:
	var d := rifle_data()
	d.id = "sierra"
	d.display = "Sierra G3"
	d.damage = 42.0
	d.rpm = 340.0
	d.mag = 20
	d.reload_time = 2.33
	d.range = 290.0
	d.ads_fov = 49.0
	d.spread_ads = 0.0017
	d.semi_auto = true
	d.recoil_pitch = 0.033
	d.recoil_yaw = 0.006
	d.view_kick = 0.65
	d.recoil_recovery = 10.5
	d.sound_pitch = 0.91
	d.recoil_pattern = PackedVector2Array([Vector2(1.12, -0.27), Vector2(0.96, 0.33), Vector2(1.08, -0.41)])
	return d


static func loadout(include_offline := true) -> Array[Data]:
	var weapons: Array[Data] = [rifle_data(), smg_data(), pistol_data(), shotgun_data()]
	if include_offline:
		weapons.append(ak_data())
		weapons.append(sniper_data())
		weapons.append(knife_data())
		weapons.append(arista_data())
		weapons.append(condor_data())
		weapons.append(sierra_data())
	return weapons


var player
var camera: Camera3D
var data: Data = rifle_data()

var ammo := 30
var reserve := -1  # -1 = infinita (prototipo)
var cooldown := 0.0
var reloading := false
var reload_t := 0.0
var has_fired := false
var recoil_step := 0
var recoil_chain_left := 0.0
var fire_queued := false
var melee_pending := false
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
	cooldown = maxf(0.0, cooldown - delta)
	if player == null or player.weapon != self:
		return
	if data.shell_reload and old_cycle < 0.52 and shot_progress() >= 0.52:
		Sfx.play("bolt", -9.0, 0.76)
		player.eject_case()
	if data.bolt_action and old_cycle < 0.56 and shot_progress() >= 0.56:
		Sfx.play("bolt", -7.0, 0.91)
		player.eject_case()
	var can_fire: bool = player != null and player.alive and player.switch_t <= 0.0 \
		and not player.grenade_busy() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if melee_pending:
		if not can_fire:
			melee_pending = false
		elif shot_progress() >= MELEE_CONTACT:
			melee_pending = false
			_resolve_melee()
	if not can_fire:
		fire_queued = false
	elif data.semi_auto and Input.is_action_just_pressed("fire"):
		fire_queued = true
	var wants_fire := fire_queued if data.semi_auto else Input.is_action_pressed("fire")

	if reloading:
		if can_fire and data.shell_reload and ammo > 0 and wants_fire and cooldown <= 0.0:
			cancel_reload()
		else:
			_advance_reload(delta)
			return

	if not can_fire:
		return
	if Input.is_action_just_pressed("reload") and ammo < data.mag and (not data.shell_reload or cooldown <= 0.0):
		start_reload()
		return
	if wants_fire and cooldown <= 0.0:
		fire_queued = false
		if ammo <= 0 and not data.melee:
			Sfx.play("empty", -8.0)
			start_reload()
		else:
			_fire()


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


func reload_progress() -> float:
	return clampf(1.0 - reload_t / data.reload_time, 0.0, 1.0)


func shot_progress() -> float:
	return clampf(1.0 - cooldown * data.rpm / 60.0, 0.0, 1.0) if has_fired else 1.0


func cancel_reload() -> void:
	reloading = false
	reload_t = 0.0


func start_reload() -> void:
	if data.melee or reloading or ammo == data.mag or (data.shell_reload and cooldown > 0.0):
		return
	reloading = true
	recoil_chain_left = 0.0
	reload_t = data.reload_time
	if not data.shell_reload:
		Sfx.play("reload_out", -10.0, randf_range(0.96, 1.05))
	reload_started.emit()


func reset() -> void:
	recoil_chain_left = 0.0
	melee_pending = false
	ammo = data.mag
	shots_since_tracer = 0
	has_fired = false
	fire_queued = false
	reloading = false
	reload_t = 0.0
	cooldown = 0.0
	ammo_changed.emit(ammo, reserve)


## Se llama al desenfundar: cancela recarga y dispara el bloqueo de `switch_t`.
func raise() -> void:
	recoil_chain_left = 0.0
	melee_pending = false
	if data.melee:
		has_fired = false
	cancel_reload()
	fire_queued = false
	if not data.semi_auto:
		cooldown = 0.0
		has_fired = false


func get_spread() -> float:
	var s: float = lerp(data.spread_hip, data.spread_ads, player.ads if player else 0.0)
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length() if player else 0.0
	if speed > 1.5:
		s *= 1.6
	if player and player.is_on_floor() == false:
		s *= 1.5
	return s


func _fire() -> void:
	if data.melee:
		if cooldown <= 0.0:
			has_fired = true
			cooldown = 60.0 / data.rpm
			melee_pending = true
			Sfx.play("knife_swing", -9.0)
		return
	if ammo <= 0 or reloading:
		return
	ammo -= 1
	var practice = player.get_parent().practice
	var practicing: bool = practice != null and practice.active
	if practicing:
		practice.record_shot()
	has_fired = true
	cooldown = 60.0 / data.rpm
	ammo_changed.emit(ammo, reserve)

	var basis := camera.global_transform.basis
	var screen_center := camera.get_viewport().get_visible_rect().get_center()
	var aim_direction := camera.project_ray_normal(screen_center)
	var spread := get_spread()
	var origin := camera.global_position
	var muzzle: Vector3 = player.visual_muzzle_position()
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [player.get_rid()]
	var victims := {}
	var tracer_end := origin + aim_direction * minf(data.range, 90.0)
	var wall_hit := {}
	for pellet in data.pellets:
		var angle := randf() * TAU
		var radius := sqrt(randf()) * spread
		var direction := (aim_direction + basis.x * cos(angle) * radius + basis.y * sin(angle) * radius).normalized()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			origin, origin + direction * data.range, 1 | 2 | 4, exclude))
		if pellet == 0:
			tracer_end = hit.get("position", origin + direction * minf(data.range, 90.0))
		if hit.is_empty() or not is_instance_valid(hit.collider):
			continue
		if wall_hit.is_empty():
			wall_hit = hit
		var collider: Node3D = hit.collider
		if collider.has_method("take_damage"):
			var headshot: bool = hit.position.y > collider.global_position.y + 1.25
			var entry: Dictionary = victims.get(collider, {"damage": 0.0, "headshot": false, "point": hit.position})
			var falloff := lerpf(1.0, 0.35, smoothstep(7.0, 29.0, origin.distance_to(hit.position))) if data.shell_reload else 1.0
			entry.damage += data.damage * (data.headshot_mult if headshot else 1.0) * falloff
			entry.headshot = entry.headshot or headshot
			victims[collider] = entry
	_resolve_hits(victims)
	if not wall_hit.is_empty():
		_spawn_impact(wall_hit.position, wall_hit.normal, wall_hit.collider is StaticBody3D and not practicing)

	if not data.shell_reload:
		shots_since_tracer = (shots_since_tracer + 1) % 3
		if shots_since_tracer == 0:
			# Tras el destello cercano, la traza sigue la trayectoria del impacto.
			_spawn_tracer(origin, tracer_end)

	# Sonido del disparo: el propio es 2D (siempre igual de fuerte), y una cola
	# 3D en la boca del arma para que se posicione en el mundo.
	var pitch := data.sound_pitch
	Sfx.play(data.shot_sound, -7.0, randf_range(0.95, 1.05) * pitch)
	Sfx.play_at("shot_far", muzzle, -14.0, randf_range(0.9, 1.1) * pitch)

	var impulse := _next_recoil(player.ads)
	player.add_recoil(impulse.x, impulse.y)
	player.kick_viewmodel(data.view_kick * lerpf(1.22, 1.0, player.ads))
	player.flash_muzzle()
	if not data.shell_reload and not data.bolt_action:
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
		else:
			collider.take_damage(entry.damage, entry.point)
		if accepted:
			hit_enemy = true
			hit_head = hit_head or entry.headshot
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

	var up_ref := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := up_ref.cross(normal).normalized()
	var z := x.cross(normal).normalized()
	var b := Basis(x, normal, z)

	var mark := Sprite3D.new()
	mark.texture = _hole_texture()
	mark.pixel_size = 0.16 / mark.texture.get_width()
	mark.axis = Vector3.AXIS_Y
	mark.transform = Transform3D(b, pos + normal * 0.005)
	mark.modulate.a = 0.95
	player.get_parent().add_child(mark)
	if impact_marks.size() >= 16:
		impact_marks.pop_front().queue_free()
	impact_marks.append(mark)
	mark.tree_exiting.connect(func(): impact_marks.erase(mark))

	var tw := mark.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(mark, "modulate:a", 0.0, 0.8)
	tw.tween_callback(mark.queue_free)


## Chispas + polvo del impacto: barato, pero es la mitad del feedback del disparo.
func _sparks(pos: Vector3, normal: Vector3) -> void:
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
	player.get_parent().add_child(p)
	get_tree().create_timer(0.45).timeout.connect(p.queue_free)


static var _hole_tex: Texture2D

func _hole_texture() -> Texture2D:
	if _hole_tex == null:
		_hole_tex = ProcGen.bullet_hole_texture()
	return _hole_tex
