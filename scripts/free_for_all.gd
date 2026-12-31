extends RefCounted
## Reglas individuales compartidas por los bots y el servidor dedicado.

const ID := "ffa"
const TITLE := "Todos contra todos"
const SCORE_LIMIT := 30


static func winner(points: Array[int], contenders: Array) -> int:
	var first := -1
	var best := -1
	for slot: int in contenders:
		if points[slot] > best:
			first = slot
			best = points[slot]
		elif points[slot] == best:
			first = -1
	return first


static func spawn_point(candidates: Array[Vector3], rivals: Array[Vector3],
		recent_spawns: Dictionary, now: float, space: PhysicsDirectSpaceState3D) -> Vector3:
	var best := candidates[0]
	var best_score := -INF
	for point in candidates:
		var nearest := 45.0
		var visible := 0
		for rival in rivals:
			var distance := point.distance_to(rival)
			nearest = minf(nearest, distance)
			if distance < 45.0:
				var query := PhysicsRayQueryParameters3D.create(
					rival + Vector3.UP * 1.42, point + Vector3.UP * 1.36, 1)
				visible += int(space.intersect_ray(query).is_empty())
		var recent := maxf(0.0, 10.0 - (now - float(recent_spawns.get(point, -20.0))))
		var score := nearest - recent * 5.0 - visible * 70.0 + randf()
		score -= maxf(0.0, 12.0 - nearest) * 4.0
		if nearest < 3.0:
			score -= 600.0
		if score > best_score:
			best = point
			best_score = score
	return best
