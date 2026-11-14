extends CharacterBody3D
## Enemigo billboard (sprite 2D en mundo 3D) con IA simple:
## persigue, mantiene rango, strafea y dispara si tiene línea de visión.
## Sin navmesh todavía: steering + avoidance por raycast.

signal died(score_value: int)

const ProcGen := preload("res://scripts/procgen.gd")
const GRAVITY := 18.0
const MAX_HEALTH := 100.0

var target: Node3D
var health := MAX_HEALTH
var alive := true
var speed := 3.3
var preferred_range := 9.0
var attack_interval := 1.25
var attack_cooldown := 0.9
var damage := 9.0

var sprite: Sprite3D
var los_timer := 0.0
var has_los := false
var strafe_dir := 1.0
var strafe_timer := 0.0
var hit_flash := 0.0
var bob_time := 0.0
var spawn_grace := 0.4


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.4
	up_direction = Vector3.UP

	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)

	sprite = Sprite3D.new()
	sprite.texture = ProcGen.enemy_texture()
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = 1.95 / 128.0
	sprite.position = Vector3(0, 1.0, 0)
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.double_sided = true
	add_child(sprite)

	strafe_dir = 1.0 if randf() > 0.5 else -1.0
	strafe_timer = randf_range(1.2, 2.4)
	attack_cooldown = randf_range(0.5, 1.4)


func _physics_process(delta: float) -> void:
	if not alive:
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5

	if spawn_grace > 0.0:
		spawn_grace -= delta
		move_and_slide()
		return

	if target == null:
		move_and_slide()
		return

	los_timer -= delta
	if los_timer <= 0.0:
		los_timer = 0.15
		has_los = _check_los()

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	var dir := to_target / maxf(dist, 0.001)

	var move_dir := Vector3.ZERO
	if dist > preferred_range + 2.0:
		move_dir = dir
	elif dist < preferred_range - 2.5:
		move_dir = -dir
	else:
		var side := Vector3(-dir.z, 0, dir.x) * strafe_dir
		move_dir = side * 0.8

	# avoidance: si hay pared delante, girar
	if move_dir.length() > 0.1:
		var probe_from := global_position + Vector3(0, 1.0, 0)
		var q := PhysicsRayQueryParameters3D.create(
			probe_from, probe_from + move_dir.normalized() * 1.4, 1)
		var probe := get_world_3d().direct_space_state.intersect_ray(q)
		if not probe.is_empty():
			move_dir = move_dir.rotated(Vector3.UP, strafe_dir * deg_to_rad(70.0))

	var target_vel := move_dir.normalized() * speed
	velocity.x = move_toward(velocity.x, target_vel.x, 18.0 * delta)
	velocity.z = move_toward(velocity.z, target_vel.z, 18.0 * delta)
	move_and_slide()

	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(1.0, 2.2)
		strafe_dir = -strafe_dir

	attack_cooldown -= delta
	if has_los and dist < 28.0 and attack_cooldown <= 0.0:
		_shoot()

	# feedback
	bob_time += delta * 5.0
	sprite.position.y = 1.0 + sin(bob_time) * 0.025
	if hit_flash > 0.0:
		hit_flash = move_toward(hit_flash, 0.0, delta * 8.0)
		sprite.modulate = Color(1.0 + hit_flash * 2.2, 1.0 + hit_flash * 1.8, 1.0 + hit_flash * 1.5)
	else:
		sprite.modulate = Color.WHITE


func _check_los() -> bool:
	var from := global_position + Vector3(0, 1.45, 0)
	var to := target.global_position + Vector3(0, 1.2, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()


func _shoot() -> void:
	attack_cooldown = attack_interval * randf_range(0.85, 1.25)
	if target == null or not target.alive:
		return

	var from := global_position + Vector3(0, 1.45, 0)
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
			target.take_damage(damage, hit.position)

	_tracer(from, end)
	Sfx.play_at("enemy_shot", from, -4.0, randf_range(0.9, 1.1))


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
	died.emit(100)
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