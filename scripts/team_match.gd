extends Node
## Simulación local de los modos competitivos con bots.

signal player_shot_reported(hearers: int)

const FreeForAll := preload("res://scripts/free_for_all.gd")
const Zone := preload("res://scripts/rotating_zone.gd")
const Bot := preload("res://scripts/team_bot.gd")
const Weapon := preload("res://scripts/weapon.gd")
const TEAM_SIZE := 6
const SCORE_LIMIT := 50
const ROUND_TIME := 480.0
const TEAM_NAMES := ["ALFA", "BRAVO"]
const BOT_NAMES := ["Tajo", "Vega", "Niebla", "Sierra", "Mora",
	"Vértice", "Bruma", "Carbón", "Faro", "Junco", "Lince"]

class Member:
	var label: String
	var team: int
	var lane: int
	var unit: CharacterBody3D
	var kills := 0
	var deaths := 0
	var respawn_in := 0.0
	var protected_until := 0.0
	var spawned_at := 0.0
	var first_damage := false

var game
var members: Array[Member] = []
var points: Array[int] = [0, 0]
var free_for_all := false
var active := false
var finished := false
var remaining := ROUND_TIME
var elapsed := 0.0
var difficulty := 1
var zone: Zone
var respawn_points: Array[Vector3] = []
var last_used := {}
var player_spawn_samples: Array[float] = []


func start(main, rotating := false, difficulty_level := 1, individual := false) -> void:
	game = main
	active = true
	finished = false
	remaining = ROUND_TIME
	elapsed = 0.0
	free_for_all = individual
	points.clear()
	points.resize(TEAM_SIZE * 2 if free_for_all else 2)
	points.fill(0)
	difficulty = clampi(difficulty_level, 0, 2)
	last_used.clear()
	player_spawn_samples.clear()
	respawn_points.assign(game.spawn_points)
	for marker in game.level.get_node("Apariciones/Reaparicion").get_children():
		respawn_points.append(marker.global_position)
	if rotating:
		zone = Zone.new()
		for marker in game.level.get_node("ZonasRotatorias").get_children():
			zone.locations.append(marker)
		add_child(zone)
	var sides: Array = [[], []]
	for point in game.spawn_points:
		sides[int(point.z < 0.0)].append(point)
	for slot in TEAM_SIZE * 2:
		var side := slot / TEAM_SIZE
		var index := slot % TEAM_SIZE
		var member := Member.new()
		member.label = "Tú" if slot == 0 else BOT_NAMES[slot - 1]
		member.team = slot if free_for_all else side
		member.lane = index % 3
		members.append(member)
		var point: Vector3 = sides[side][index] if not free_for_all and index < sides[side].size() \
			else _choose_spawn(member.team)
		_spawn_member(slot, point)


func stop() -> void:
	active = false
	finished = false
	if zone != null:
		zone.hide()
		zone.queue_free()
		zone = null
	for i in range(1, members.size()):
		var bot := members[i].unit
		if is_instance_valid(bot):
			bot.set_physics_process(false)
			bot.collision_layer = 0
			bot.queue_free()
	members.clear()


func _process(delta: float) -> void:
	if not active or finished:
		return
	elapsed += delta
	remaining = maxf(0.0, remaining - delta)
	if remaining == 0.0:
		_finish()
		return
	if zone != null:
		zone.advance(delta, members, points)
		if maxi(points[0], points[1]) >= score_limit():
			_finish()
			return
	for slot in members.size():
		var member := members[slot]
		if member.respawn_in <= 0.0:
			continue
		member.respawn_in = maxf(0.0, member.respawn_in - delta)
		if member.respawn_in == 0.0:
			_spawn_member(slot, _choose_spawn(member.team))


func _spawn_member(slot: int, point: Vector3) -> void:
	var member := members[slot]
	var yaw := PI if point.z < 0.0 else 0.0
	member.protected_until = elapsed + 1.65
	member.spawned_at = elapsed
	member.first_damage = false
	last_used[point] = elapsed
	if slot == 0:
		member.unit = game.player
		game.reset_offline_player(point, yaw)
		game.player.invuln = 1.65
	else:
		var bot := Bot.new()
		bot.team_match = self
		bot.team = member.team
		bot.label = member.label
		bot.lane = member.lane
		bot.difficulty = difficulty
		bot.rally = _lane_rally(member.lane, point)
		if free_for_all:
			bot.rally_time = 0.0
		bot.position = point
		bot.rotation.y = yaw
		member.unit = bot
		if member.team != members[0].team:
			bot.fired.connect(game.hud.mark_enemy_shot.bind(bot.get_instance_id()))
		add_child(bot)


func _lane_rally(lane: int, spawn: Vector3) -> Vector3:
	var side := "Bravo" if spawn.z < 0.0 else "Alfa"
	var routes := game.level.get_node_or_null("RutasCombate/" + side) as Node3D
	if routes != null:
		return (routes.get_child(lane) as Marker3D).global_position
	return Vector3([-26.0, 0.0, 26.0][lane], spawn.y, 9.0 if spawn.z > 0.0 else -9.0)


func score_limit() -> int:
	if free_for_all:
		return FreeForAll.SCORE_LIMIT
	return Zone.SCORE_LIMIT if zone != null else SCORE_LIMIT


func report_player_shot(origin: Vector3, radius: float) -> void:
	if not active or finished:
		return
	var space := game.player.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var hearers := 0
	for member in members:
		if member.team == members[0].team or not is_instance_valid(member.unit) or not member.unit.alive:
			continue
		var listener := member.unit.global_position + Vector3.UP * 1.45
		if Weapon.can_hear_shot(space, origin, listener, radius):
			member.unit.heard_player_shot_at = elapsed
			hearers += 1
	player_shot_reported.emit(hearers)


func _choose_spawn(team: int) -> Vector3:
	if free_for_all:
		var rivals: Array[Vector3] = []
		for member in members:
			if member.team != team and is_instance_valid(member.unit) and member.unit.alive:
				rivals.append(member.unit.global_position)
		return FreeForAll.spawn_point(respawn_points, rivals, last_used, elapsed,
			game.level.get_world_3d().direct_space_state)
	var best := respawn_points[0]
	var best_score := -INF
	var space := game.level.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	for point in respawn_points:
		var nearest := 45.0
		var ally_distance := 36.0
		var occupied := false
		var visible := 0
		for member in members:
			var unit := member.unit
			if not is_instance_valid(unit) or not unit.alive:
				continue
			var distance := point.distance_to(unit.global_position)
			occupied = occupied or distance < 2.65
			if member.team == team:
				ally_distance = minf(ally_distance, distance)
				continue
			nearest = minf(nearest, distance)
			if distance < 54.0:
				var query := PhysicsRayQueryParameters3D.create(
					unit.global_position + Vector3.UP * 1.42, point + Vector3.UP * 1.36, 1)
				visible += int(space.intersect_ray(query).is_empty())
		var home := (point.z < 0.0) == (team == 1)
		var recent := maxf(0.0, 5.0 - (elapsed - float(last_used.get(point, -20.0))))
		var priority := nearest - 0.25 * ally_distance + (8.0 if home else 0.0) - recent * 2.0
		priority -= visible * 100.0 + (600.0 if occupied else 0.0)
		priority -= maxf(0.0, 12.0 - nearest) * 3.0
		if zone != null and zone.contains(point):
			priority -= 65.0
		if priority > best_score:
			best = point
			best_score = priority
	return best


func slot_of(unit: Node) -> int:
	for i in members.size():
		if members[i].unit == unit:
			return i
	return -1


func damage_actor(victim: Node, attacker: Node, amount: float, impact: Vector3) -> bool:
	if not active or finished or amount <= 0.0:
		return false
	var v := slot_of(victim)
	var a := slot_of(attacker)
	if v < 0 or a < 0 or not victim.alive:
		return false
	var target := members[v]
	var source := members[a]
	if source.team == target.team or elapsed < target.protected_until:
		return false
	if v == 0:
		if victim.invuln > 0.0:
			return false
		if not target.first_damage:
			target.first_damage = true
			player_spawn_samples.append(elapsed - target.spawned_at)
		victim.take_damage(amount, impact, attacker.global_position)
	else:
		victim.take_damage(amount, impact)
	if not victim.alive:
		source.kills += 1
		target.deaths += 1
		target.respawn_in = 2.4
		game.hud.team_feed(source.label, target.label, -1 if free_for_all else source.team)
		if zone == null:
			points[source.team] += 1
			if points[source.team] >= score_limit():
				_finish()
	return true


func _finish() -> void:
	finished = true
	if free_for_all:
		var winner := FreeForAll.winner(points, range(members.size()))
		var title := "Empate" if winner < 0 else ("Victoria" if winner == 0 else "Gana " + members[winner].label)
		var player := members[0]
		var summary := "Todos contra todos · %d bajas · %d muertes\nMejor puntuación · %d bajas" % [
			player.kills, player.deaths, points.max()]
		game.hud.show_team_result(title, summary)
		return
	var title := "Empate"
	if points[0] != points[1]:
		title = "Victoria de Alfa" if points[0] > points[1] else "Victoria de Bravo"
	var player := members[0]
	var summary := "ALFA %d  /  %d BRAVO   ·   %d bajas   ·   %d muertes" % [
		points[0], points[1], player.kills, player.deaths]
	if not player_spawn_samples.is_empty():
		var sorted := player_spawn_samples.duplicate()
		sorted.sort()
		var middle := sorted.size() >> 1
		var median: float = sorted[middle] if sorted.size() % 2 else (sorted[middle - 1] + sorted[middle]) * 0.5
		summary += "\nPrimer daño por vida · mediana %.1f s · %d vidas medidas" % [median, sorted.size()]
	game.hud.show_team_result(title, summary)
