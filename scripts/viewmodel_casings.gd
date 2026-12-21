extends Node3D

const Viewmodel := preload("res://scripts/viewmodel.gd")
const CAPACITY := 8
const LIFETIME := 0.38
const GRAVITY := 7.0

var models: Array[MeshInstance3D] = []
var velocities: Array[Vector3] = []
var spins: Array[Vector3] = []
var life: Array[float] = []
var next_slot := 0
var brass: StandardMaterial3D
var shell: StandardMaterial3D


func _ready() -> void:
	brass = _finish(Color("#b29155"))
	shell = _finish(Color("#973f33"))
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.004
	mesh.bottom_radius = 0.005
	mesh.height = 0.025
	mesh.radial_segments = 6
	mesh.rings = 0
	for index in CAPACITY:
		var item := MeshInstance3D.new()
		item.mesh = mesh
		item.layers = Viewmodel.WEAPON_VISUAL_LAYER
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		item.hide()
		models.append(item)
		velocities.append(Vector3.ZERO)
		spins.append(Vector3.ZERO)
		life.append(0.0)
	set_process(false)


func _finish(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	return material


func eject(origin: Vector3, direction: Vector3, size: Vector3, is_shell: bool) -> void:
	var index := next_slot
	next_slot = (next_slot + 1) % CAPACITY
	var model := models[index]
	model.position = origin
	model.rotation = Vector3(0.6, 0.1, -0.8)
	model.scale = size
	model.material_override = shell if is_shell else brass
	model.show()
	velocities[index] = direction
	spins[index] = Vector3(9.0, 11.0, -13.0)
	life[index] = LIFETIME
	set_process(true)


func clear() -> void:
	for index in CAPACITY:
		models[index].hide()
		life[index] = 0.0
	set_process(false)


func _process(delta: float) -> void:
	var active := false
	for index in CAPACITY:
		if life[index] <= 0.0:
			continue
		life[index] -= delta
		var model := models[index]
		if life[index] <= 0.0:
			model.hide()
			continue
		active = true
		velocities[index].y -= GRAVITY * delta
		model.position += velocities[index] * delta
		model.rotation += spins[index] * delta
	set_process(active)
