extends StaticBody3D
## Blanco reutilizable. Los marcadores de impacto permanecen hasta que se limpian.

const MAX_MARKS := 24
const SIZE := Vector3(0.95, 1.35, 0.11)

var station
var marks: Array[MeshInstance3D] = []
static var _mark_mesh: BoxMesh
static var _mark_material: StandardMaterial3D


func _ready() -> void:
	if _mark_mesh == null:
		_mark_mesh = BoxMesh.new()
		_mark_mesh.size = Vector3(0.039, 0.039, 0.010)
		_mark_material = StandardMaterial3D.new()
		_mark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mark_material.albedo_color = Color("#ff805e")
	collision_layer = 4
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 1.45
	add_child(collider)
	_panel(Vector3(0, 1.45, 0), SIZE, Color("#657779"))
	_panel(Vector3(0, 1.45, 0.059), Vector3(0.73, 1.12, 0.008), Color("#18282b"))
	_panel(Vector3(0, 1.45, 0.065), Vector3(0.54, 0.76, 0.008), Color("#4c8d87"))
	_panel(Vector3(0, 1.45, 0.071), Vector3(0.28, 0.35, 0.008), Color("#ffd181"))
	_panel(Vector3(0, 0.43, 0), Vector3(0.10, 0.87, 0.10), Color("#374447"))


func take_damage(amount: float, hit_position: Vector3) -> void:
	_add_mark(hit_position)
	station.record_hit(amount)


func take_pellet_hits(amount: float, positions: Array) -> void:
	for point: Vector3 in positions:
		_add_mark(point)
	station.record_hit(amount)


func _add_mark(hit_position: Vector3) -> void:
	var hit := to_local(hit_position)
	var mark := MeshInstance3D.new()
	mark.mesh = _mark_mesh
	mark.material_override = _mark_material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position = Vector3(hit.x, hit.y, 0.080 if hit.z >= 0.0 else -0.080)
	add_child(mark)
	marks.append(mark)
	if marks.size() > MAX_MARKS:
		marks.pop_front().queue_free()


func clear_marks() -> void:
	for mark in marks:
		mark.queue_free()
	marks.clear()


func _panel(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	add_child(part)
	return part
