extends CharacterBody3D

signal detonated(point: Vector3)
enum Simulation { OFFLINE, SERVER, REPLICA }

const FRAG_LETHAL_RADIUS := 4.0
const FRAG_RADIUS := 6.0
const STUN_RADIUS := 7.5
const FUSE_TIME := 1.4
const COLLISION_RADIUS := 0.12
const WORLD_MASK := 1
const THROW_SPEED := 15.0
const THROW_LIFT := deg_to_rad(20.0)
const MAX_THROW_PITCH := deg_to_rad(85.0)
const ACCELERATION := Vector3.DOWN * 12.0
const BOUNCE_RETENTION := 0.48

var shooter: Node3D
var match_state
var kind := 0
var simulation := Simulation.OFFLINE
var fuse := FUSE_TIME
var model := MeshInstance3D.new()
var spin := Vector3(7.0, 3.0, -5.0)


func _ready() -> void:
	add_to_group("thrown_grenades")
	configure_collision(self)
	model.name = "GranadaEnVuelo"
	add_child(model)


static func configure_collision(body: CharacterBody3D) -> void:
	body.collision_layer = 0
	body.collision_mask = WORLD_MASK
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = COLLISION_RADIUS
	shape.shape = sphere
	body.add_child(shape)


static func launch_velocity(aim: Basis, speed: float) -> Vector3:
	var pitch := asin(clampf(-aim.z.y, -1.0, 1.0))
	# Eleva la salida sobre la mira y evita que un lanzamiento alto se vuelva hacia atrás.
	var lift := minf(THROW_LIFT, MAX_THROW_PITCH - pitch)
	return (-aim.z).rotated(aim.x.normalized(), lift) * speed


static func flight_motion(initial_velocity: Vector3, delta: float) -> Vector3:
	return (initial_velocity + ACCELERATION * (0.5 * delta)) * delta


static func bounce_velocity(incoming: Vector3, normal: Vector3) -> Vector3:
	return incoming.bounce(normal) * BOUNCE_RETENTION


func set_visual(source: MeshInstance3D, aim_basis: Basis) -> void:
	model.mesh = source.mesh
	# Al salir de la mano, la sombra debe seguir al objeto y no a la cámara.
	var finish := source.material_override.duplicate() as ShaderMaterial
	finish.set_shader_parameter("world_prop", true)
	model.material_override = finish
	model.basis = aim_basis * source.basis
	# La malla empieza cerca de la mano y converge al centro de la colisión.
	model.position = aim_basis * Vector3(source.position.x, source.position.y, -0.27)
	model.scale = Vector3.ONE * 1.65


func _physics_process(delta: float) -> void:
	fuse -= delta
	if fuse <= 0.0:
		_detonate()
		return
	var motion := flight_motion(velocity, delta)
	velocity += ACCELERATION * delta
	model.position = model.position.move_toward(Vector3.ZERO, delta * 2.5)
	model.rotate_object_local(Vector3.RIGHT, spin.x * delta)
	model.rotate_object_local(Vector3.UP, spin.y * delta)
	model.rotate_object_local(Vector3.FORWARD, spin.z * delta)
	var impact := move_and_collide(motion)
	if impact:
		velocity = bounce_velocity(velocity, impact.get_normal())
		spin *= 0.70


func _detonate() -> void:
	set_physics_process(false)
	if simulation == Simulation.SERVER:
		detonated.emit(global_position)
		queue_free()
		return
	if simulation == Simulation.REPLICA:
		model.hide()
		return
	var radius := effect_radius(kind)
	if is_instance_valid(shooter):
		if match_state.active:
			if not match_state.finished:
				for member in match_state.members:
					if member.team != 0 and match_state.elapsed >= member.protected_until:
						_affect(member.unit, radius)
		else:
			for enemy in get_tree().get_nodes_in_group("offline_enemies"):
				_affect(enemy, radius)
	show_blast(global_position)


func show_blast(point: Vector3) -> void:
	set_physics_process(false)
	global_position = point
	var radius := effect_radius(kind)
	Sfx.play_at("frag" if kind == 0 else "stun", point, -1.0)
	var effect := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	effect.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tint := Color("#ff9c46") if kind == 0 else Color("#88edff")
	material.albedo_color = Color(tint, 0.27)
	effect.material_override = material
	for child in get_children():
		child.queue_free()
	add_child(effect)
	var tween := create_tween().set_parallel()
	tween.tween_property(effect, "scale", Vector3.ONE * radius * 2.0, 0.24)
	tween.tween_property(material, "albedo_color", Color(tint, 0.0), 0.24)
	tween.chain().tween_callback(queue_free)


func _affect(target, radius: float) -> void:
	if not is_instance_valid(target) or not target.alive:
		return
	var point: Vector3 = target.global_position + Vector3.UP
	var distance := exposed_distance(get_world_3d().direct_space_state, global_position, point, radius)
	if not is_finite(distance):
		return
	if kind == 1:
		target.stun_time = maxf(target.stun_time, stun_duration(distance))
		return
	var damage := frag_damage(distance)
	if match_state.active:
		match_state.damage_actor(target, shooter, damage, point)
	else:
		target.take_damage(damage, point)


static func effect_radius(grenade_kind: int) -> float:
	return FRAG_RADIUS if grenade_kind == 0 else STUN_RADIUS


static func exposed_distance(space: PhysicsDirectSpaceState3D, center: Vector3, point: Vector3,
		radius: float) -> float:
	var origin := center + Vector3.UP * 0.13
	var distance := origin.distance_to(point)
	if distance >= radius:
		return INF
	var sight := PhysicsRayQueryParameters3D.create(origin, point, WORLD_MASK)
	return distance if space.intersect_ray(sight).is_empty() else INF


static func frag_damage(distance: float) -> float:
	return lerpf(100.0, 12.0, clampf(inverse_lerp(FRAG_LETHAL_RADIUS, FRAG_RADIUS, distance), 0.0, 1.0))


static func stun_duration(distance: float) -> float:
	return lerpf(2.5, 0.7, clampf(distance / STUN_RADIUS, 0.0, 1.0))
