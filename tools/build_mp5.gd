extends SceneTree
## Genera el piloto histórico de culata fija en el directorio de datos del juego.
## godot --headless --path . --script res://tools/build_mp5.gd

const OUTPUT := "user://mp5-piloto-culata-fija.glb"
const METAL := Color("#455461")
const EDGE := Color("#677780")
const DARK := Color("#232b32")
const POLYMER := Color("#363e43")
const RUBBER := Color("#25292c")
const SECTION := [
	Vector2(-0.52, -1), Vector2(0.52, -1), Vector2(1, -0.56), Vector2(1, 0.50),
	Vector2(0.58, 1), Vector2(-0.58, 1), Vector2(-1, 0.50), Vector2(-1, -0.56),
]
const SHADES := [0.62, 0.86, 0.98, 1.12, 1.18, 1.02, 0.91, 0.79]


func _initialize() -> void:
	call_deferred("_build")


func _build() -> void:
	var asset := Node3D.new()
	asset.name = "MP5"
	root.add_child(asset)
	_add_mesh(asset, "Cuerpo", _body())
	var handle := _surface()
	_ring(handle, Vector3(-0.036, 0.047, -0.357), 0.011, 0, 0.022, 8, EDGE)
	_add_mesh(asset, "PiezaMovil", handle)
	_add_mesh(asset, "Cargador", _magazine(0.0)).position = Vector3(0, -0.048, -0.235)
	_add_mesh(asset, "CargadorAmpliado", _magazine(0.047)).position = Vector3(0.24, -0.048, -0.235)

	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var result := document.append_from_scene(asset, state)
	if result == OK:
		result = document.write_to_filesystem(state, OUTPUT)
	print("MP5 GLB ", error_string(result))
	quit(result)


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	return surface


func _add_mesh(asset: Node3D, label: String, surface: SurfaceTool) -> MeshInstance3D:
	surface.generate_normals()
	surface.index()
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = material
	asset.add_child(instance)
	return instance


func _body() -> SurfaceTool:
	var surface := _surface()
	# Sección facetada del cuerpo continuo. Cada estación indica Z, semiancho,
	# altura del centro y semialtura.
	_loft(surface, [
		Vector4(-0.312, 0.024, 0.014, 0.028), Vector4(-0.285, 0.033, 0.011, 0.037),
		Vector4(-0.036, 0.032, 0.011, 0.036), Vector4(0.017, 0.028, 0.010, 0.031),
		Vector4(0.038, 0.022, 0.010, 0.027),
	], METAL)
	_loft(surface, [
		Vector4(-0.285, 0.022, -0.028, 0.019), Vector4(-0.267, 0.027, -0.028, 0.023),
		Vector4(-0.043, 0.026, -0.029, 0.021), Vector4(0.009, 0.022, -0.026, 0.018),
	], POLYMER, 0.65)
	_loft(surface, [
		Vector4(-0.444, 0.025, -0.011, 0.027), Vector4(-0.419, 0.034, -0.010, 0.036),
		Vector4(-0.342, 0.040, -0.007, 0.038), Vector4(-0.296, 0.031, -0.006, 0.033),
	], POLYMER, 0.65)
	_profile(surface, [Vector2(-0.043, -0.043), Vector2(0.001, -0.047),
		Vector2(0.030, -0.138), Vector2(0.014, -0.157), Vector2(-0.022, -0.155),
		Vector2(-0.042, -0.080)], 0.022, POLYMER, 0.65)
	_profile(surface, [Vector2(-0.057, -0.051), Vector2(-0.077, -0.074),
		Vector2(-0.132, -0.074), Vector2(-0.145, -0.047), Vector2(-0.133, -0.047),
		Vector2(-0.123, -0.064), Vector2(-0.082, -0.064), Vector2(-0.072, -0.050)],
		0.013, DARK)
	_profile(surface, [Vector2(0.020, 0.035), Vector2(0.183, 0.029), Vector2(0.213, 0.016),
		Vector2(0.211, -0.047), Vector2(0.180, -0.045), Vector2(0.096, -0.015),
		Vector2(0.020, -0.014)], 0.027, POLYMER, 0.65)
	_loft(surface, [Vector4(0.202, 0.025, -0.007, 0.047),
		Vector4(0.224, 0.031, -0.009, 0.048), Vector4(0.236, 0.028, -0.009, 0.041)],
		RUBBER, 0.65)

	# Líneas del guardamanos, ventana lateral y monturas independientes.
	for side in [-1.0, 1.0]:
		for index in range(4):
			var z := -0.402 + 0.025 * index
			var x: float = side * (0.034 + 0.0013 * index)
			_loft(surface, [Vector4(z - 0.009, 0.0025, -0.009, 0.009),
				Vector4(z + 0.009, 0.0025, -0.009, 0.009)], DARK, 1.0, x)
		_loft(surface, [Vector4(-0.274, 0.0017, 0.008, 0.005),
			Vector4(-0.057, 0.0017, 0.008, 0.005)], EDGE, 1.0, side * 0.033)
	_loft(surface, [Vector4(-0.218, 0.0025, 0.025, 0.010),
		Vector4(-0.164, 0.0025, 0.025, 0.010)], DARK, 1.0, 0.032)
	_loft(surface, [Vector4(-0.268, 0.024, -0.040, 0.016),
		Vector4(-0.204, 0.024, -0.039, 0.018)], METAL)

	_ring(surface, Vector3(0, 0.043, -0.367), 0.014, 0, 0.160, 10, DARK)
	_ring(surface, Vector3(0, 0.018, -0.482), 0.013, 0, 0.121, 12, METAL)
	_ring(surface, Vector3(0, 0.018, -0.553), 0.020, 0.010, 0.034, 12, DARK)
	_loft(surface, [Vector4(-0.089, 0.027, 0.054, 0.022),
		Vector4(-0.050, 0.024, 0.054, 0.020)], DARK)
	_ring(surface, Vector3(0, 0.088, -0.068), 0.030, 0.021, 0.027, 12, DARK)
	_loft(surface, [Vector4(-0.484, 0.017, 0.048, 0.020),
		Vector4(-0.451, 0.015, 0.048, 0.020)], METAL)
	_ring(surface, Vector3(0, 0.088, -0.469), 0.026, 0.019, 0.016, 12, EDGE)
	_loft(surface, [Vector4(-0.475, 0.003, 0.077, 0.011),
		Vector4(-0.464, 0.0025, 0.077, 0.011)], EDGE)
	return surface


func _magazine(extra: float) -> SurfaceTool:
	var surface := _surface()
	_profile(surface, [Vector2(-0.020, 0.006), Vector2(0.019, 0.006), Vector2(0.016, -0.062),
		Vector2(0.000, -0.128), Vector2(-0.022 - extra * 0.55, -0.190 - extra),
		Vector2(-0.057 - extra * 0.55, -0.178 - extra), Vector2(-0.037, -0.124),
		Vector2(-0.023, -0.060)], 0.014, METAL)
	_profile(surface, [Vector2(-0.054 - extra * 0.55, -0.171 - extra),
		Vector2(-0.018 - extra * 0.55, -0.187 - extra), Vector2(-0.021 - extra * 0.55, -0.195 - extra),
		Vector2(-0.059 - extra * 0.55, -0.181 - extra)], 0.016, DARK)
	return surface


func _profile(surface: SurfaceTool, points: Array, half_width: float, tint: Color, finish := 1.0) -> void:
	var outline := PackedVector2Array()
	var center := Vector2.ZERO
	for point: Vector2 in points:
		center += point
	center /= points.size()
	for point: Vector2 in points:
		outline.append(center.lerp(point, 0.92))
	var triangles := Geometry2D.triangulate_polygon(outline)
	for side in [-1.0, 1.0]:
		var x: float = side * half_width
		var side_color := Color(tint * (1.01 if side < 0 else 0.89), finish)
		for i in range(0, triangles.size(), 3):
			var a := _point(x, outline[triangles[i]])
			var b := _point(x, outline[triangles[i + 1]])
			var c := _point(x, outline[triangles[i + 2]])
			_triangle(surface, a, b if side > 0 else c, c if side > 0 else b, side_color)
		for i in points.size():
			var j := (i + 1) % points.size()
			var inset: float = x - 0.003 * side
			_quad(surface, _point(x, outline[i]), _point(x, outline[j]),
				_point(inset, points[j]), _point(inset, points[i]), Color(tint * 1.13, finish))
	for i in points.size():
		var j := (i + 1) % points.size()
		var inset := half_width - 0.003
		_quad(surface, _point(-inset, points[i]), _point(inset, points[i]),
			_point(inset, points[j]), _point(-inset, points[j]), Color(tint * 0.82, finish))


func _point(x: float, point: Vector2) -> Vector3:
	return Vector3(x, point.y, point.x)


func _loft(surface: SurfaceTool, stations: Array, tint: Color, finish := 1.0, x := 0.0) -> void:
	for index in range(stations.size() - 1):
		var near: Vector4 = stations[index]
		var far: Vector4 = stations[index + 1]
		for i in SECTION.size():
			var next := (i + 1) % SECTION.size()
			_quad(surface, _section_point(near, i, x), _section_point(far, i, x),
				_section_point(far, next, x), _section_point(near, next, x), Color(tint * SHADES[i], finish))
	for end in [0, stations.size() - 1]:
		var station: Vector4 = stations[end]
		for i in range(1, SECTION.size() - 1):
			var a := _section_point(station, i, x)
			var b := _section_point(station, i + 1, x)
			_triangle(surface, _section_point(station, 0, x), a if end == 0 else b,
				b if end == 0 else a, Color(tint * 0.87, finish))


func _section_point(station: Vector4, index: int, x: float) -> Vector3:
	var point: Vector2 = SECTION[index]
	return Vector3(x + point.x * station.y, station.z + point.y * station.w, station.x)


func _ring(surface: SurfaceTool, center: Vector3, outer: float, inner: float, length: float,
		sides: int, tint: Color) -> void:
	var half := Vector3(0, 0, length * 0.5)
	for index in sides:
		var a := Vector2.from_angle(TAU * float(index) / sides)
		var b := Vector2.from_angle(TAU * float(index + 1) / sides)
		var radial_a := Vector3(a.x, a.y, 0)
		var radial_b := Vector3(b.x, b.y, 0)
		var outer_a := center + radial_a * outer
		var outer_b := center + radial_b * outer
		_quad(surface, outer_a - half, outer_b - half, outer_b + half, outer_a + half,
			Color(tint * (0.87 + 0.18 * a.y), 1.0))
		if inner > 0.0:
			var inner_a := center + radial_a * inner
			var inner_b := center + radial_b * inner
			_quad(surface, outer_a + half, outer_b + half, inner_b + half, inner_a + half, tint)
			_quad(surface, outer_b - half, outer_a - half, inner_a - half, inner_b - half, tint)
			_quad(surface, inner_b - half, inner_a - half, inner_a + half, inner_b + half, tint.darkened(0.38))
		else:
			_triangle(surface, outer_a + half, outer_b + half, center + half, tint)
			_triangle(surface, outer_b - half, outer_a - half, center - half, tint)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangle(surface, a, b, c, color)
	_triangle(surface, a, c, d, color)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
