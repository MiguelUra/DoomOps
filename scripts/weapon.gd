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
	var display := "AR-15"
	var damage := 26.0
	var headshot_mult := 2.0
	var rpm := 620.0
	var mag := 30
	var reload_time := 1.9
	var spread_hip := 0.020
	var spread_ads := 0.0022
	var range := 250.0
	var recoil_pitch := 0.0125
	var recoil_yaw := 0.005
	var view_kick := 0.55
	var shake := 0.25
	## Multiplicador del sonido: la SMG suena más seca y aguda.
	var sound_pitch := 1.0


static func rifle_data() -> Data:
	var d := Data.new()
	d.id = "rifle"
	d.display = "AR-15"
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
	d.range = 120.0
	d.recoil_pitch = 0.0078
	d.recoil_yaw = 0.0062
	d.view_kick = 0.34
	d.shake = 0.15
	d.sound_pitch = 1.14
	return d


var player
var camera: Camera3D
var data: Data = rifle_data()

var ammo := 30
var reserve := -1  # -1 = infinita (prototipo)
var cooldown := 0.0
var reloading := false
var reload_t := 0.0
var tracer_mesh: BoxMesh
var tracer_mat: StandardMaterial3D


func display_name() -> String:
	return data.display


func _ready() -> void:
	ammo = data.mag
	tracer_mesh = BoxMesh.new()
	tracer_mesh.size = Vector3(0.018, 0.018, 1.0)

	tracer_mat = StandardMaterial3D.new()
	tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer_mat.albedo_color = Color(4.0, 2.6, 0.8)
	tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _process(delta: float) -> void:
	cooldown -= delta

	if reloading:
		reload_t -= delta
		if reload_t <= 0.0:
			reloading = false
			ammo = data.mag
			Sfx.play("reload_in", -9.0, randf_range(0.96, 1.05))
			ammo_changed.emit(ammo, reserve)
			reload_finished.emit()
		return

	if player == null or not player.alive:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	# durante el cambio de arma no se dispara ni se recarga
	if player.switch_t > 0.0:
		return

	if Input.is_action_just_pressed("reload") and ammo < data.mag:
		start_reload()
		return

	if Input.is_action_pressed("fire") and cooldown <= 0.0:
		if ammo <= 0:
			Sfx.play("empty", -8.0, randf_range(0.94, 1.06))
			start_reload()
		else:
			_fire()


func start_reload() -> void:
	if reloading or ammo == data.mag:
		return
	reloading = true
	reload_t = data.reload_time
	Sfx.play("reload_out", -10.0, randf_range(0.96, 1.05))
	reload_started.emit()


func reset() -> void:
	ammo = data.mag
	reloading = false
	reload_t = 0.0
	cooldown = 0.0
	ammo_changed.emit(ammo, reserve)


## Se llama al desenfundar: cancela recarga y dispara el bloqueo de `switch_t`.
func raise() -> void:
	reloading = false
	reload_t = 0.0
	cooldown = 0.0


func get_spread() -> float:
	var s: float = lerp(data.spread_hip, data.spread_ads, player.ads if player else 0.0)
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length() if player else 0.0
	if speed > 1.5:
		s *= 1.6
	if player and player.is_on_floor() == false:
		s *= 1.5
	return s


func _fire() -> void:
	ammo -= 1
	cooldown = 60.0 / data.rpm
	ammo_changed.emit(ammo, reserve)

	var basis := camera.global_transform.basis
	var dir := -basis.z
	var spread := get_spread()
	var a := randf() * TAU
	var r := sqrt(randf()) * spread
	dir = (dir + basis.x * cos(a) * r + basis.y * sin(a) * r).normalized()

	var origin := camera.global_position
	var muzzle := origin + basis * Vector3(0.26, -0.16, -0.65)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * data.range, 1 | 2 | 4, [player.get_rid()])
	var hit := space.intersect_ray(query)

	var end := origin + dir * minf(data.range, 90.0)
	if not hit.is_empty():
		end = hit.position
		var collider = hit.collider
		if collider != null and collider.has_method("take_damage"):
			var headshot: bool = hit.position.y > collider.global_position.y + 1.25
			var dmg := data.damage * (data.headshot_mult if headshot else 1.0)
			if collider.has_method("report_player_hit"):
				# online: el daño lo decide el host, no la víctima ni el tirador
				collider.report_player_hit(dmg, hit.position, headshot, player.net_id)
			else:
				collider.take_damage(dmg, hit.position)
			hit_confirmed.emit(headshot)
		_spawn_impact(hit.position, hit.normal)

	_spawn_tracer(muzzle, end)

	# Sonido del disparo: el propio es 2D (siempre igual de fuerte), y una cola
	# 3D en la boca del arma para que se posicione en el mundo.
	var pitch := data.sound_pitch
	Sfx.play("shot", -7.0, randf_range(0.95, 1.05) * pitch)
	Sfx.play_at("shot_far", muzzle, -14.0, randf_range(0.9, 1.1) * pitch)

	player.add_recoil(
		randf_range(data.recoil_pitch * 0.8, data.recoil_pitch * 1.2),
		randf_range(-data.recoil_yaw, data.recoil_yaw))
	player.kick_viewmodel(data.view_kick)
	player.add_shake(data.shake)
	player.flash_muzzle()


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.2:
		return
	var dir := (to - from) / length
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x := up_ref.cross(dir).normalized()
	var y := dir.cross(x).normalized()
	var b := Basis(x, y, dir * length)

	var mi := MeshInstance3D.new()
	mi.mesh = tracer_mesh
	mi.material_override = tracer_mat
	mi.transform = Transform3D(b, (from + to) * 0.5)
	player.get_parent().add_child(mi)

	var tw := mi.create_tween()
	tw.tween_property(mi, "transparency", 1.0, 0.07)
	tw.tween_callback(mi.queue_free)


func _spawn_impact(pos: Vector3, normal: Vector3) -> void:
	if normal.length_squared() < 0.1:
		return
	var up_ref := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := up_ref.cross(normal).normalized()
	var z := x.cross(normal).normalized()
	var b := Basis(x, normal, z)

	var decal := Decal.new()
	decal.texture_albedo = _hole_texture()
	decal.size = Vector3(0.16, 0.3, 0.16)
	decal.transform = Transform3D(b, pos + normal * 0.02)
	decal.modulate = Color(1, 1, 1, 0.95)
	player.get_parent().add_child(decal)

	var tw := decal.create_tween()
	tw.tween_interval(8.0)
	tw.tween_property(decal, "modulate:a", 0.0, 1.2)
	tw.tween_callback(decal.queue_free)

	_sparks(pos, normal)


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

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mesh.material = mat
	p.mesh = mesh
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