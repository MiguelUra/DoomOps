extends RefCounted
## Intersección de un rayo con una cápsula vertical, sin mover cuerpos del mundo.


static func capsule_distance(origin: Vector3, direction: Vector3, feet: Vector3,
		radius: float, height: float) -> float:
	var low := feet + Vector3.UP * radius
	var high := feet + Vector3.UP * (height - radius)
	var axis_point := Vector3(feet.x, clampf(origin.y, low.y, high.y), feet.z)
	if origin.distance_squared_to(axis_point) <= radius * radius:
		return 0.0
	var nearest := minf(_sphere_distance(origin - low, direction, radius),
		_sphere_distance(origin - high, direction, radius))
	var offset := Vector2(origin.x - feet.x, origin.z - feet.z)
	var heading := Vector2(direction.x, direction.z)
	var lateral := heading.length_squared()
	if lateral < 0.00001:
		return nearest
	var projection := heading.dot(offset)
	var discriminant := projection * projection - lateral * (offset.length_squared() - radius * radius)
	if discriminant < 0.0:
		return nearest
	var root := sqrt(discriminant)
	for candidate: float in [(-projection - root) / lateral, (-projection + root) / lateral]:
		var vertical := origin.y + candidate * direction.y
		if candidate >= 0.0 and vertical >= low.y and vertical <= high.y:
			nearest = minf(nearest, candidate)
	return nearest


static func _sphere_distance(offset: Vector3, direction: Vector3, radius: float) -> float:
	var projection := offset.dot(direction)
	var discriminant := projection * projection - (offset.length_squared() - radius * radius)
	if discriminant < 0.0:
		return INF
	var distance := -projection - sqrt(discriminant)
	return distance if distance >= 0.0 else INF
