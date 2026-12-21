extends CharacterBody3D
## Enemigo billboard (sprite 2D en mundo 3D) con IA simple:
## Persigue por la malla de navegación cuando pierde de vista al jugador.
## En combate directo, mantiene distancia y se mueve lateralmente.

signal died(score_value: int)
signal fired(position: Vector3)

const MapLighting := preload("res://scripts/map_lighting.gd")
const ProcGen := preload("res://scripts/procgen.gd")
const GRAVITY := 18.0
const MAX_HEALTH := 100.0
const AIM_TRANSITION := 0.16

var target: Node3D
var health := MAX_HEALTH
var alive := true
var speed := 3.3
var preferred_range := 9.0
var attack_interval := 1.25
var attack_cooldown := 0.9
var damage := 9.0
var runner := false
var runner_windup := 0.0

var sprite: Sprite3D
var aim_progress := 0.0
var pose_frame := 0
var los_timer := 0.0
var has_los := false
var strafe_dir := 1.0
var strafe_timer := 0.0
var hit_flash := 0.0
var bob_time := 0.0
var spawn_grace := 0.4
var route := PackedVector3Array()
var route_index := 0
var route_timer := 0.0
var obstacle_wait := 0.0
var obstacle_direction := Vector3.ZERO
var obstacle_ahead := false


func _ready() -> void:
	if runner:
		speed = 5.6
		health = 50.0
		damage = 17.0
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.4
	up_direction = Vector3.UP

	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6 if runner else 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3.UP * shape.height * 0.5
	add_child(cs)

	sprite = Sprite3D.new()
	sprite.texture = ProcGen.runner_texture(false) if runner else _pose_texture(0)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = (1.73 if runner else 1.95) / 128.0
	sprite.position = Vector3(0, 1.0, 0)
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.double_sided = true
	add_child(sprite)
	MapLighting.contact(self)

	strafe_dir = 1.0 if randf() > 0.5 else -1.0
	strafe_timer = randf_range(1.2, 2.4)
	attack_cooldown = randf_range(0.5, 1.4)


var stun_time := 0.0


func _physics_process(delta: float) -> void:
	if not alive:
		return

	stun_time = maxf(0.0, stun_time - delta)
	if stun_time > 0.0:
		runner_windup = 0.0

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5

	if spawn_grace > 0.0:
		spawn_grace -= delta
		move_and_slide()
		return

	if not is_instance_valid(target):
		has_los = false
		los_timer = 0.0
		_update_aim_pose(delta, false)
		move_and_slide()
		return

	los_timer -= delta
	if not target.alive:
		has_los = false
		los_timer = 0.0
	elif los_timer <= 0.0:
		los_timer = 0.15
		has_los = _check_los()
	if not runner:
		_update_aim_pose(delta, has_los and stun_time <= 0.0)

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var dir := to_target / maxf(dist, 0.001)

	var move_dir := Vector3.ZERO
	if runner and runner_windup > 0.0:
		move_dir = Vector3.ZERO
	elif _has_tactical_goal():
		move_dir = _pursuit_direction(delta, Vector3.ZERO)
	elif not has_los:
		move_dir = _pursuit_direction(delta, dir)
	elif runner:
		move_dir = dir if dist > 1.12 else Vector3.ZERO
	elif dist > preferred_range + 2.0:
		move_dir = dir
	elif dist < preferred_range - 2.5:
		move_dir = -dir
	else:
		var side := Vector3(-dir.z, 0, dir.x) * strafe_dir
		move_dir = side * 0.8
	if has_los and not _has_tactical_goal():
		route_timer = 0.0

	obstacle_wait -= delta
	if move_dir.length_squared() > 0.01:
		var direction := move_dir.normalized()
		if obstacle_wait <= 0.0 or direction.dot(obstacle_direction) < 0.88:
			obstacle_wait = 0.065
			obstacle_direction = direction
			var origin := global_position + Vector3.UP
			var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 1.4, 1)
			obstacle_ahead = not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
		if obstacle_ahead:
			move_dir = move_dir.rotated(Vector3.UP, strafe_dir * deg_to_rad(70.0))

	var target_vel := _steer(move_dir) * speed * (0.32 if stun_time > 0.0 else 1.0)
	velocity.x = move_toward(velocity.x, target_vel.x, 18.0 * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, 18.0 * delta)
	move_and_slide()

	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(1.0, 2.2)
		strafe_dir = -strafe_dir

	attack_cooldown -= delta
	if stun_time <= 0.0:
		if runner:
			_runner_attack(delta)
		elif has_los and pose_frame == ProcGen.ENEMY_POSE_FRAMES - 1 and dist < 28.0 and attack_cooldown <= 0.0:
			_shoot()

	# feedback
	bob_time += delta * 5.0
	sprite.position.y = (0.89 if runner else 1.0) + sin(bob_time) * (0.041 if runner else 0.025)
	if hit_flash > 0.0:
		hit_flash = move_toward(hit_flash, 0.0, delta * 8.0)
		sprite.modulate = Color(1.0 + hit_flash * 2.2, 1.0 + hit_flash * 1.8, 1.0 + hit_flash * 1.5)
	else:
		sprite.modulate = Color.WHITE


func _update_aim_pose(delta: float, aiming: bool) -> void:
	if runner:
		return
	aim_progress = move_toward(aim_progress, 1.0 if aiming else 0.0, delta / AIM_TRANSITION)
	var frame := roundi(aim_progress * (ProcGen.ENEMY_POSE_FRAMES - 1))
	if frame != pose_frame:
		pose_frame = frame
		sprite.texture = _pose_texture(frame)


func _runner_attack(delta: float) -> void:
	if runner_windup > 0.0:
		runner_windup = maxf(0.0, runner_windup - delta)
		if runner_windup > 0.0:
			return
		if _runner_in_reach(2.2):
			target.take_damage(damage, target.global_position, global_position)
		sprite.texture = ProcGen.runner_texture(false)
		attack_cooldown = 1.15
	elif attack_cooldown <= 0.0 and _runner_in_reach(1.8):
		runner_windup = 0.42
		sprite.texture = ProcGen.runner_texture(true)
		Sfx.play_at("runner", global_position + Vector3.UP, -3.0)


func _runner_in_reach(distance: float) -> bool:
	var nearby := target.global_position.distance_squared_to(global_position) < distance * distance
	return has_los and nearby and _check_los(0.95)


func _pursuit_direction(delta: float, direct: Vector3) -> Vector3:
	route_timer -= delta
	if route_timer <= 0.0:
		route_timer = randf_range(0.35, 0.55)
		var nav_map := get_world_3d().navigation_map
		route = NavigationServer3D.map_get_path(nav_map, global_position, _navigation_goal(), true)
		route_index = 0

	while route_index < route.size():
		var offset := route[route_index] - global_position
		offset.y = 0.0
		if offset.length_squared() > 0.09:
			return offset.normalized()
		route_index += 1
	return direct


func _pose_texture(frame: int) -> Texture2D:
	return ProcGen.enemy_texture(frame)


func _has_tactical_goal() -> bool:
	return false


func _navigation_goal() -> Vector3:
	return target.global_position


func _steer(direction: Vector3) -> Vector3:
	return direction


func _check_los(eye_height := 1.45) -> bool:
	var from := global_position + Vector3.UP * eye_height
	var to := target.global_position + Vector3(0, 1.2, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()


func _shoot() -> void:
	attack_cooldown = attack_interval * randf_range(0.85, 1.25)
	if target == null or not target.alive:
		return

	var muzzle_y := sprite.position.y + (ProcGen.SPRITE_H * 0.5 - ProcGen.ENEMY_AIM_MUZZLE.y) * sprite.pixel_size
	var from := global_position + Vector3.UP * muzzle_y
	var to := target.global_position + Vector3(0, 1.1, 0)
	var dir := (to - from).normalized()

	# dispersión: el enemigo no es un francotirador
	var spread := 0.045
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x_axis := up_ref.cross(dir).normalized()
	var y_axis := dir.cross(x_axis).normalized()
	dir = (dir + x_axis * randf_range(-spread, spread) + y_axis * randf_range(-spread, spread)).normalized()

	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 80.0, 1 | 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var end := from + dir * 80.0
	if not hit.is_empty():
		end = hit.position
		if hit.collider == target:
			target.take_damage(damage, hit.position, global_position)

	_tracer(from, end)
	Sfx.play_at("enemy_shot", from, -4.0, randf_range(0.9, 1.1))
	fired.emit(global_position)


func _tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.2:
		return
	var dir := (to - from) / length
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x := up_ref.cross(dir).normalized()
	var y := dir.cross(x).normalized()

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, 1.0)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(3.0, 0.7, 0.25)
	mi.material_override = mat
	mi.transform = Transform3D(Basis(x, y, dir * length), (from + to) * 0.5)
	get_parent().add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "transparency", 1.0, 0.06)
	tw.tween_callback(mi.queue_free)


func take_damage(amount: float, _hit_pos: Vector3 = Vector3.ZERO) -> void:
	if not alive:
		return
	health -= amount
	hit_flash = 1.0
	if health <= 0.0:
		_die()


func is_dead() -> bool:
	return not alive


func _die() -> void:
	alive = false
	health = 0.0
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	died.emit(125 if runner else 100)
	Sfx.play_at("enemy_die", global_position + Vector3(0, 1.2, 0), -3.0,
		randf_range(0.88, 1.08))
	_gore()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tw.tween_property(sprite, "scale", Vector3(0.6, 0.3, 0.6), 0.5)
	tw.chain().tween_callback(queue_free)


func _gore() -> void:
	var p := CPUParticles3D.new()
	p.amount = 16
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.8
	p.direction = Vector3(0, 1, 0)
	p.spread = 75.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.035, 0.03)
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.015, 0.01)
	mat.emission_energy_multiplier = 1.2
	mesh.material = mat
	p.mesh = mesh
	p.position = global_position + Vector3(0, 1.1, 0)
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)
