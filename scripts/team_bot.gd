extends "res://scripts/enemy.gd"

enum Intent { ENGAGE, RALLY, FLANK, COVER, ZONE }

const REACTION := [0.43, 0.27, 0.16]
const SPREAD := [1.20, 0.90, 0.64]
const FIRE_DELAY := [0.68, 0.52, 0.43]
var team_match
var team: int
var label: String
var lane := 0
var difficulty := 1
var intent := Intent.ENGAGE
var tactic_wait := 0.0
var tactic_goal := Vector3.ZERO
var tactic_keep := 0.0
var rally: Vector3
var rally_time := 6.0
var target_timer := 0.0
var heard_player_shot_at := -INF
var heal_delay := 0.0
var separation_wait := 0.0
var separation := Vector3.ZERO


func _ready() -> void:
	speed = randf_range(4.0, 4.8)
	preferred_range = randf_range(7.0, 12.0)
	attack_interval = FIRE_DELAY[difficulty] * randf_range(0.92, 1.12)
	damage = randf_range(13.0, 17.0)
	super._ready()
	target_timer = randf_range(0.02, 0.24)
	if team == 0:
		var tag := Label3D.new()
		tag.text = "◆  " + label
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, 2.12, 0)
		tag.pixel_size = 0.0033
		tag.font_size = 44
		tag.outline_size = 8
		tag.modulate = Color("#83e6eb")
		add_child(tag)


func _physics_process(delta: float) -> void:
	if team_match.finished:
		return
	heal_delay = maxf(0.0, heal_delay - delta)
	separation_wait -= delta
	if heal_delay == 0.0 and health < MAX_HEALTH:
		health = minf(MAX_HEALTH, health + 18.0 * delta)
	if rally_time > 0.0:
		rally_time = maxf(0.0, rally_time - delta)
		if global_position.distance_squared_to(rally) < 3.0 * 3.0:
			rally_time = 0.0
	target_timer -= delta
	if target_timer <= 0.0 or (is_instance_valid(target) and not target.alive):
		target_timer = REACTION[difficulty] + randf_range(0.0, 0.13)
		_select_target()
	tactic_keep = maxf(0.0, tactic_keep - delta)
	tactic_wait -= delta
	if tactic_wait <= 0.0:
		tactic_wait = randf_range(0.42, 0.63)
		_select_tactic()
	super._physics_process(delta)


func _select_target() -> void:
	var choice: Node3D
	var best := INF
	var from := global_position + Vector3.UP * 1.45
	var space := get_world_3d().direct_space_state
	for member in team_match.members:
		if member.team == team or not is_instance_valid(member.unit) or not member.unit.alive:
			continue
		var enemy: Node3D = member.unit
		var distance := global_position.distance_to(enemy.global_position)
		var priority := distance
		if distance < 31.0:
			var ray := PhysicsRayQueryParameters3D.create(from, enemy.global_position + Vector3.UP * 1.2, 1)
			if space.intersect_ray(ray).is_empty():
				priority -= 19.0
		if enemy == target:
			priority -= 2.0
		if enemy == team_match.members[0].unit and heard_player_shot_at >= member.spawned_at \
				and team_match.elapsed - heard_player_shot_at < 1.4:
			priority -= 6.0
		if priority < best:
			best = priority
			choice = enemy
	if choice != target:
		target = choice
		los_timer = 0.0
		route_timer = 0.0
		tactic_wait = 0.0


func _select_tactic() -> void:
	if not is_instance_valid(target) or not target.alive:
		_set_intent(Intent.ENGAGE)
		return
	var world := get_world_3d()
	var nav := world.navigation_map
	if NavigationServer3D.map_get_iteration_id(nav) == 0:
		return
	if (health < 42.0 and heal_delay > 0.0) or (intent == Intent.COVER and health < 66.0):
		if intent == Intent.COVER and (tactic_keep > 0.0 or (not has_los and global_position.distance_to(tactic_goal) < 1.6)):
			return
		var cover := _find_cover(world, target.global_position)
		if cover != Vector3.INF:
			_set_intent(Intent.COVER, cover)
			tactic_keep = 1.8
			return
	if team_match.zone != null:
		rally_time = 0.0
		var center: Vector3 = team_match.zone.global_position
		var offset := Vector3((lane - 1) * 2.4, 0.0, (1.0 if team == 0 else -1.0) * (1.2 + lane * 0.55))
		_set_intent(Intent.ZONE, NavigationServer3D.map_get_closest_point(nav, center + offset))
		return
	if rally_time > 0.0 and not has_los:
		_set_intent(Intent.RALLY, rally)
		return
	if intent == Intent.FLANK and tactic_keep > 0.0 and not has_los:
		return
	if not has_los and lane != 1:
		var enemy: Vector3 = target.global_position
		var toward := enemy - global_position
		toward.y = 0.0
		if toward.length_squared() > 10.0 * 10.0:
			var side := Vector3(-toward.z, 0, toward.x).normalized() * (-1.0 if lane == 0 else 1.0)
			var entry := enemy - toward.normalized() * 5.0 + side * 7.0
			var flank := NavigationServer3D.map_get_closest_point(nav, entry)
			if flank.distance_to(entry) < 4.5 and flank.distance_to(global_position) > 3.0:
				_set_intent(Intent.FLANK, flank)
				tactic_keep = 2.4
				return
	_set_intent(Intent.ENGAGE)


func _find_cover(world: World3D, threat: Vector3) -> Vector3:
	var behind := global_position - threat
	behind.y = 0.0
	behind = behind.normalized()
	var best := Vector3.INF
	var shortest := INF
	for turn in [-1.25, -0.58, 0.0, 0.58, 1.25]:
		var guess := global_position + behind.rotated(Vector3.UP, turn) * 5.7
		var point := NavigationServer3D.map_get_closest_point(world.navigation_map, guess)
		if point.distance_to(guess) > 3.8 or point.distance_to(global_position) < 1.0:
			continue
		var query := PhysicsRayQueryParameters3D.create(threat + Vector3.UP * 1.4, point + Vector3.UP * 1.25, 1)
		if world.direct_space_state.intersect_ray(query).is_empty():
			continue
		var path := NavigationServer3D.map_get_path(world.navigation_map, global_position, point, true)
		if path.size() < 2 or path[-1].distance_to(point) > 1.25:
			continue
		var length := 0.0
		for index in range(1, path.size()):
			length += path[index - 1].distance_to(path[index])
		if length < minf(shortest, 15.0):
			shortest = length
			best = point
	return best


func _set_intent(next: Intent, point := Vector3.ZERO) -> void:
	if next == intent and point.distance_squared_to(tactic_goal) < 1.0:
		return
	intent = next
	tactic_goal = point
	route_timer = 0.0


func _has_tactical_goal() -> bool:
	return intent != Intent.ENGAGE


func _navigation_goal() -> Vector3:
	return tactic_goal if _has_tactical_goal() else super._navigation_goal()


func _steer(direction: Vector3) -> Vector3:
	if separation_wait > 0.0:
		return (direction + separation).limit_length()
	separation_wait = 0.075
	separation = Vector3.ZERO
	for member in team_match.members:
		if member.team != team or member.unit == self or not is_instance_valid(member.unit) or not member.unit.alive:
			continue
		var offset: Vector3 = global_position - member.unit.global_position
		offset.y = 0.0
		var d2 := offset.length_squared()
		if d2 > 0.01 and d2 < 1.35 * 1.35:
			separation += offset * ((1.35 - sqrt(d2)) * 0.75)
	return (direction + separation).limit_length()


func _pose_texture(frame: int) -> Texture2D:
	return ProcGen.team_texture(team, frame)


func take_damage(amount: float, point := Vector3.ZERO) -> void:
	heal_delay = 3.0
	super.take_damage(amount, point)


func _shoot() -> void:
	attack_cooldown = attack_interval * randf_range(0.8, 1.3)
	if not is_instance_valid(target) or not target.alive:
		return
	var origin := global_position + Vector3.UP * 1.25
	var aim := target.global_position + Vector3(0, 1.04, 0)
	var error := Vector3(randf_range(-0.65, 0.65), randf_range(-0.37, 0.45), randf_range(-0.5, 0.5))
	aim += error * SPREAD[difficulty]
	var direction := (aim - origin).normalized()
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + direction * 36.0, 1 | 2 | 4, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var endpoint: Vector3 = origin + direction * 32.0
	if not hit.is_empty():
		endpoint = hit.position
		team_match.damage_actor(hit.collider, self, damage, endpoint)
	if randf() < 0.35 and origin.distance_to(endpoint) > 3.0:
		var finish := origin.move_toward(endpoint, 8.0)
		_tracer(finish.move_toward(origin, 0.7), finish)
	Sfx.play_at("enemy_shot", origin, -9.0, randf_range(0.93, 1.14))
	fired.emit(global_position)
