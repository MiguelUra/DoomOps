extends Node3D
## Rig de primera persona compartido. Cada puño es un bloque rígido;
## los marcadores del objeto determinan la pose de la mano completa.

const CLOTH := preload("res://shaders/viewmodel_cloth.gdshader")
const CANVAS := Color("#576450")
const CUFF := Color("#373e34")
const GLOVE := Color("#434a3d")
const PANEL := Color("#606654")
const PAD := Color("#353e33")
const CORNERS := [
	Vector2(-1.0, -0.88), Vector2(-0.88, -1.0), Vector2(0.88, -1.0), Vector2(1.0, -0.88),
	Vector2(1.0, 0.88), Vector2(0.88, 1.0), Vector2(-0.88, 1.0), Vector2(-1.0, 0.88),
]
const QUAD := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1),
	Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]
const LIGHT := Vector3(-0.38, 0.75, 0.48)

var left_hand: MeshInstance3D
var right_hand: MeshInstance3D
var left_sleeve: MeshInstance3D
var right_sleeve: MeshInstance3D
var left_contact: Marker3D
var right_contact: Marker3D
var grenade_socket: Marker3D


func _ready() -> void:
	var material := ShaderMaterial.new()
	material.shader = CLOTH
	left_hand = _instance("PunoIzquierdo", _glove_mesh(1.0), material)
	right_hand = _instance("PunoDerecho", _glove_mesh(-1.0), material)
	left_contact = _socket(left_hand, "Contacto", Vector3(0.027, -0.011, -0.023))
	right_contact = _socket(right_hand, "Contacto", Vector3(-0.026, -0.006, -0.024))
	grenade_socket = _socket(right_hand, "Granada", Vector3(-0.031, 0.006, -0.039))
	grenade_socket.rotation = Vector3(0.26, 0.06, 0.42)
	var sleeve := _sleeve_mesh()
	left_sleeve = _instance("MangaIzquierda", sleeve, material)
	right_sleeve = _instance("MangaDerecha", sleeve, material)


func _socket(hand: MeshInstance3D, label: String, offset: Vector3) -> Marker3D:
	var point := Marker3D.new()
	point.name = label
	point.position = offset
	hand.add_child(point)
	return point


func _glove_mesh(side: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(surface, Vector3(0, -0.007, 0.002), Vector3(0.046, 0.041, 0.063), GLOVE)
	_box(surface, Vector3(-side * 0.008, 0.013, 0.002), Vector3(0.030, 0.008, 0.045), PANEL)
	# Reborde ancho del guante junto a la cara que toca el objeto.
	_box(surface, Vector3(side * 0.020, -0.010, -0.018), Vector3(0.015, 0.025, 0.026), PAD)
	_box(surface, Vector3(0, -0.015, 0.025), Vector3(0.042, 0.035, 0.023), CUFF)
	surface.index()
	return surface.commit()


func _box(surface: SurfaceTool, center: Vector3, size: Vector3, tint: Color) -> void:
	var half := size * 0.5
	for side in CORNERS.size():
		var next := (side + 1) % CORNERS.size()
		var normal: Vector2 = (CORNERS[side] + CORNERS[next]).normalized()
		var shade := 0.84 + LIGHT.dot(Vector3(normal.x, 0, normal.y)) * 0.24
		for corner in QUAD:
			var edge: Vector2 = CORNERS[side if corner.x == 0 else next]
			var point := Vector3(edge.x * half.x, half.y * (-1.0 if corner.y == 0 else 1.0), edge.y * half.z)
			surface.set_color(Color(tint * shade, 1.0))
			surface.add_vertex(center + point)
	for sign_y in [-1.0, 1.0]:
		for side in CORNERS.size():
			for edge in [Vector2.ZERO, CORNERS[side], CORNERS[(side + 1) % CORNERS.size()]]:
				var point := Vector3(edge.x * half.x, sign_y * half.y, edge.y * half.z)
				surface.set_color(Color(tint * (1.04 if sign_y > 0 else 0.69), 1.0))
				surface.add_vertex(center + point)


func _sleeve_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const HEIGHT := [0.0, 0.58, 0.80, 0.87, 0.92, 1.0]
	const WIDTH := [0.038, 0.034, 0.026, 0.023, 0.022, 0.020]
	for band in HEIGHT.size() - 1:
		var tint := CANVAS if band < 3 else CUFF
		for side in CORNERS.size():
			var next := (side + 1) % CORNERS.size()
			var normal: Vector2 = (CORNERS[side] + CORNERS[next]).normalized()
			var shade := 0.84 + LIGHT.dot(Vector3(normal.x, 0, normal.y)) * 0.24
			for corner in QUAD:
				var row: int = band + corner.y
				var edge: Vector2 = CORNERS[side if corner.x == 0 else next] * WIDTH[row]
				surface.set_color(Color(tint * shade, 1.0))
				surface.add_vertex(Vector3(edge.x, HEIGHT[row] - 0.5, edge.y * 0.86))
	surface.index()
	return surface.commit()


func _instance(label: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part
