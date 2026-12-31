extends Control

const UI := preload("res://scripts/ui_style.gd")
const SHOT_LIFETIME := preload("res://scripts/class_bonuses.gd").BASE_SHOT_NOTICE
const UAV_RANGE := 45.0
const MAP_AREA := Rect2(10, 29, 158, 138)
const PIXELS_PER_METER := 4.0
const ACCENT := UI.ACCENT
const ENEMY := Color("#ff5348")

var _map_view := Control.new()
var _terrain := MeshInstance2D.new()
var _contacts := Node2D.new()
var _shots := {}
var _impact_remaining := 0.0
var _impact_position := Vector3.ZERO
var _player_yaw := 0.0
var _uav_remaining := 0.0
var _uav_positions := PackedVector3Array()


var _heading_size := 16


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_view.position = MAP_AREA.position
	_map_view.size = MAP_AREA.size
	_map_view.clip_contents = true
	add_child(_map_view)
	_map_view.add_child(_terrain)
	_map_view.add_child(_contacts)
	_terrain.scale = Vector2.ONE * PIXELS_PER_METER
	_terrain.modulate = Color("#476154")
	_contacts.draw.connect(_draw_contacts)


func set_level(level: Node3D, spawn: Vector3) -> void:
	clear_shots()
	var center := Vector2(spawn.x, spawn.z)
	_center_view(center)
	var vertices := PackedVector2Array()
	var indices := PackedInt32Array()
	var region := level as NavigationRegion3D
	if region != null and region.navigation_mesh != null:
		var mesh := region.navigation_mesh
		for vertex in mesh.get_vertices():
			var point := region.to_global(vertex)
			vertices.append(Vector2(point.x, point.z))
		for index in mesh.get_polygon_count():
			var polygon := mesh.get_polygon(index)
			for i in range(1, polygon.size() - 1):
				indices.append(polygon[0])
				indices.append(polygon[i])
				indices.append(polygon[i + 1])
	if indices.is_empty():
		var bounds := Rect2(center - Vector2(12, 46), Vector2(24, 50))
		vertices = PackedVector2Array([
			bounds.position, Vector2(bounds.end.x, bounds.position.y),
			bounds.end, Vector2(bounds.position.x, bounds.end.y),
		])
		indices = PackedInt32Array([0, 1, 2, 0, 2, 3])
	# Todos los polígonos comparten color y se dibujan en una sola superficie.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	_terrain.mesh = terrain_mesh


func mark_shot(source_id: int, position: Vector3, duration := SHOT_LIFETIME) -> void:
	_shots[source_id] = {"position": position, "remaining": duration}
	_contacts.queue_redraw()


func clear_shots() -> void:
	_shots.clear()
	_uav_positions.clear()
	clear_impact()


func mark_impact(position: Vector3, duration: float) -> void:
	_impact_position = position
	_impact_remaining = duration
	_contacts.queue_redraw()


func clear_impact() -> void:
	_impact_remaining = 0.0
	_contacts.queue_redraw()


func forget_shot(source_id: int) -> void:
	_shots.erase(source_id)
	_contacts.queue_redraw()


func update_display(delta: float, position: Vector3, yaw: float, uav_remaining: float,
		uav_positions: PackedVector3Array) -> void:
	_impact_remaining = maxf(0.0, _impact_remaining - delta)
	for id in _shots.keys():
		var shot: Dictionary = _shots[id]
		shot.remaining -= delta
		if shot.remaining <= 0.0:
			_shots.erase(id)
	_center_view(Vector2(position.x, position.z))
	_player_yaw = yaw
	if (_uav_remaining > 0.0) != (uav_remaining > 0.0):
		queue_redraw()
	_uav_remaining = uav_remaining
	_uav_positions = uav_positions
	_contacts.queue_redraw()


func _center_view(center: Vector2) -> void:
	_terrain.position = MAP_AREA.size * 0.5 - center * PIXELS_PER_METER


func set_text_scale(amount: float) -> void:
	# La cabecera tiene dos estados, MINIMAPA y MINIMAPA con UAV activo.
	_heading_size = clampi(roundi(16.0 * amount), 16, 20)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.PANEL)
	draw_rect(Rect2(Vector2.ZERO, size), UI.STROKE, false, 1.0)
	draw_rect(MAP_AREA, Color("#111d17"))
	draw_line(Vector2(10, 24), Vector2(size.x - 10, 24), UI.STROKE)
	draw_string(ThemeDB.fallback_font, Vector2(10, 19), "MINIMAPA",
		HORIZONTAL_ALIGNMENT_LEFT, -1, _heading_size, ACCENT)
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 21, 19), "N",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#b5cbce"))
	if _uav_remaining > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(size.x - 65, 19), "UAV",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffbf7d"))


func _project(point: Vector3) -> Vector2:
	return _terrain.transform * Vector2(point.x, point.z)


func _draw_contacts() -> void:
	var view := Rect2(Vector2.ZERO, MAP_AREA.size)
	for shot in _shots.values():
		var point := _project(shot.position)
		if not view.has_point(point):
			continue
		var fade := minf(1.0, shot.remaining / 0.55)
		var diamond := PackedVector2Array([point + Vector2.UP * 7, point + Vector2.RIGHT * 7,
			point + Vector2.DOWN * 7, point + Vector2.LEFT * 7])
		_contacts.draw_colored_polygon(diamond, Color(ENEMY, fade))
		diamond.append(diamond[0])
		_contacts.draw_polyline(diamond, Color(0.08, 0.03, 0.04, fade), 1.5, true)
	if _impact_remaining > 0.0:
		var point := _project(_impact_position)
		if view.has_point(point):
			_contacts.draw_arc(point, 5.0, 0.0, TAU, 16, Color("#ffd083"), 1.5, true)
	if _uav_remaining > 0.0:
		for position in _uav_positions:
			var point := _project(position)
			if view.has_point(point):
				_contacts.draw_rect(Rect2(point - Vector2(5, 5), Vector2(10, 10)), Color("#ffbf7d"), false, 1.6)
	var center := MAP_AREA.size * 0.5
	var arrow := PackedVector2Array()
	for vertex: Vector2 in [Vector2(0, -7), Vector2(5, 5), Vector2(0, 2), Vector2(-5, 5)]:
		arrow.append(center + vertex.rotated(-_player_yaw))
	_contacts.draw_colored_polygon(arrow, Color("#f2fffb"))
