extends SceneTree
## Regenera las máscaras de sombra para el suelo a partir de las colisiones.
## Ejecutar con --headless --path . --script res://tools/bake_shadows.gd.

const RESOLUTION := 768
const MapLighting := preload("res://scripts/map_lighting.gd")
const MAPS := {
	"pueblo": ["res://scenes/pueblo.tscn", Vector2(0.74, 0.48), true],
	"base": ["res://scenes/level.tscn", Vector2(0.34, 0.22), false],
	"colonial": ["res://scenes/colonial.tscn", Vector2(0.74, 0.48), true],
}


func _initialize() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var requested := OS.get_cmdline_user_args()
	for id in requested:
		if not MAPS.has(id):
			push_error("Mapa sin máscara de sombra: " + id)
			quit(1)
			return
	var failures := 0
	for id in MAPS:
		if not requested.is_empty() and id not in requested:
			continue
		var settings: Array = MAPS[id]
		var area: Vector4 = MapLighting.GROUND_SHADOW_AREAS[id]
		var bounds := Rect2(area.x, area.y, area.z, area.w)
		var level: Node3D = load(settings[0]).instantiate()
		root.add_child(level)
		var mask := Image.create_empty(RESOLUTION, RESOLUTION, false, Image.FORMAT_L8)
		for item in level.find_children("*", "CollisionShape3D", true, false):
			var collider := item as CollisionShape3D
			if not collider.shape is BoxShape3D:
				continue
			var size: Vector3 = collider.shape.size
			var top := collider.global_position.y + size.y * 0.5
			if top < 0.4 or (not settings[2] and top > 3.0):
				continue
			var vertices := PackedVector2Array()
			for x in [-0.5, 0.5]:
				for y in [-0.5, 0.5]:
					for z in [-0.5, 0.5]:
						var world := collider.to_global(Vector3(x, y, z) * size)
						var projection: Vector2 = Vector2(world.x, world.z) + settings[1] * maxf(0.0, world.y)
						vertices.append((projection - bounds.position) * RESOLUTION / bounds.size)
			_fill(mask, Geometry2D.convex_hull(vertices))
		var path := "res://scenes/%s_ground_shadows.res" % id
		var result := ResourceSaver.save(ImageTexture.create_from_image(mask), path, ResourceSaver.FLAG_COMPRESS)
		print("[shadows] ", path, " ", result)
		failures += int(result != OK)
		level.free()
	quit(failures)


func _fill(mask: Image, hull: PackedVector2Array) -> void:
	if hull.size() < 4:
		return
	var low := RESOLUTION
	var high := 0
	for point in hull:
		low = mini(low, floori(point.y))
		high = maxi(high, ceili(point.y))
	for y in range(maxi(0, low), mini(RESOLUTION, high)):
		var row := y + 0.5
		var left := INF
		var right := -INF
		for i in range(hull.size() - 1):
			var a := hull[i]
			var b := hull[i + 1]
			if row >= minf(a.y, b.y) and row < maxf(a.y, b.y):
				var x := lerpf(a.x, b.x, (row - a.y) / (b.y - a.y))
				left = minf(left, x)
				right = maxf(right, x)
		if left < right:
			var start := clampi(floori(left), 0, RESOLUTION)
			var stop := clampi(ceili(right), 0, RESOLUTION)
			mask.fill_rect(Rect2i(start, y, stop - start, 1), Color.WHITE)
