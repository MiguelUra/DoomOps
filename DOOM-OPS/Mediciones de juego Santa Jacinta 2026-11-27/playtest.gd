extends SceneTree

const ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "fire", "reload", "aim"]
var game
var team
var player
var mode := OS.get_environment("DOOMOPS_TEST_MODE")
var output_dir := OS.get_environment("DOOMOPS_TEST_OUT")
var frames := 0
var actors := PackedStringArray(["time,slot,label,team,life,x,y,z,intent,los,goal_dist,route_end_gap,stuck_for"])
var spawns := PackedStringArray(["time,slot,label,team,life,x,y,z,visible,closest_visible,enemies"])
var damage := PackedStringArray(["time,life,delay"])
var zones := PackedStringArray(["time,index,contested,owner,alfa,bravo"])
var latest_spawn := {}
var previous_positions := {}
var previous_lives := {}
var slow_seconds := {}
var damage_samples := 0
var travel := 0.0
var shots := 0
var last_ammo := -1
var target_lane := 0
var replan := true
var path := PackedVector3Array()
var waypoint := 0
var dest := Vector3.ZERO

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	seed(27112026)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game = current_scene
	team = game.team_match
	player = game.player
	game.classes.selected = -1
	game.start_team_match(mode == "zone", 1)
	player.equip(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await physics_frame
	if team.members.size() != 12 or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		push_error("Expected twelve participants and captured input, mouse mode=" + str(Input.mouse_mode))
		quit(1)
		return
	print("START ", mode, " mouse=", Input.mouse_mode, " weapon=", player.weapon.display_name(), " normal=", team.difficulty)
	while not team.finished and frames < 31000:
		await physics_frame
		frames += 1
		check_events()
		if frames % 30 == 0:
			sample()
		if frames % 6 == 0 and not team.finished:
			drive()
		if frames % 3600 == 0:
			print("PROGRESS ", mode, " t=", snappedf(team.elapsed, 0.1), " score=", team.points)
	for action in ACTIONS:
		Input.action_release(action)
	for item in [["actors", actors], ["spawns", spawns], ["damage", damage], ["zones", zones]]:
		var file := FileAccess.open(output_dir.path_join(mode + "-" + item[0] + ".csv"), FileAccess.WRITE)
		file.store_string("\n".join(item[1]) + "\n")
	print("FINISH ", mode, " t=", team.elapsed, " finished=", team.finished, " score=", team.points,
		" player=", team.members[0].kills, "/", team.members[0].deaths, " shots_observed=", shots,
		" distance=", travel, " deaths=", team.members.map(func(m): return m.deaths))
	quit(0 if team.finished and travel > 30.0 else 1)

func check_events() -> void:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for slot in team.members.size():
		var member = team.members[slot]
		var unit = member.unit
		if not is_instance_valid(unit) or not unit.alive:
			continue
		if latest_spawn.has(slot) and latest_spawn[slot] == member.spawned_at:
			continue
		latest_spawn[slot] = member.spawned_at
		if slot == 0:
			target_lane = member.deaths % 3
			replan = true
			last_ammo = -1
		if member.deaths == 0:
			continue
		var position: Vector3 = unit.global_position
		var nearest := INF
		var enemies := PackedStringArray()
		for other in team.members:
			if other.team == member.team or not is_instance_valid(other.unit) or not other.unit.alive:
				continue
			var enemy_pos: Vector3 = other.unit.global_position
			var distance := position.distance_to(enemy_pos)
			if distance >= 54.0:
				continue
			var ray := PhysicsRayQueryParameters3D.create(enemy_pos + Vector3.UP * 1.42, position + Vector3.UP * 1.36, 1)
			if space.intersect_ray(ray).is_empty():
				nearest = minf(nearest, distance)
				enemies.append(other.label)
		spawns.append("%.3f,%d,%s,%d,%d,%.2f,%.2f,%.2f,%d,%.2f,%s" % [
			member.spawned_at, slot, member.label, member.team, member.deaths, position.x, position.y, position.z,
			enemies.size(), nearest if not enemies.is_empty() else -1.0, "|".join(enemies)])
	var samples: Array = team.player_spawn_samples
	if damage_samples < samples.size():
		damage.append("%.3f,%d,%.3f" % [team.elapsed, team.members[0].deaths, samples[-1]])
		damage_samples = samples.size()
	if player.alive:
		var ammo: int = player.weapon.ammo
		if last_ammo >= 0 and ammo < last_ammo:
			shots += last_ammo - ammo
		last_ammo = ammo

func sample() -> void:
	for slot in team.members.size():
		var member = team.members[slot]
		var unit = member.unit
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var position: Vector3 = unit.global_position
		var same: bool = previous_lives.get(slot, -1) == member.deaths
		var distance: float = position.distance_to(previous_positions.get(slot, position)) if same else 0.0
		previous_lives[slot] = member.deaths
		previous_positions[slot] = position
		var intent: int = unit.intent if slot != 0 else -1
		var los: bool = unit.has_los if slot != 0 else false
		var goal_dist := 0.0
		var route_end_gap := -1.0
		if slot != 0 and is_instance_valid(unit.target):
			var goal: Vector3 = unit._navigation_goal()
			goal_dist = Vector2(position.x, position.z).distance_to(Vector2(goal.x, goal.z))
			if not unit.route.is_empty():
				route_end_gap = unit.route[-1].distance_to(goal)
		var suspected: bool = same and slot != 0 and distance < 0.30 and goal_dist > 3.0 and (intent in [1, 2, 3, 4] or not los)
		slow_seconds[slot] = slow_seconds.get(slot, 0.0) + 0.5 if suspected else 0.0
		if slot == 0:
			travel += distance
		actors.append("%.3f,%d,%s,%d,%d,%.2f,%.2f,%.2f,%d,%d,%.2f,%.2f,%.1f" % [
			team.elapsed, slot, member.label, member.team, member.deaths, position.x, position.y, position.z,
			intent, int(los), goal_dist, route_end_gap, slow_seconds[slot]])
	if team.zone != null:
		zones.append("%.3f,%d,%d,%d,%d,%d" % [team.elapsed, team.zone.index, int(team.zone.contested),
			team.zone.controlling_team, team.points[0], team.points[1]])

func set_action(action: String, on: bool) -> void:
	if on and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not on and Input.is_action_pressed(action):
		Input.action_release(action)

func drive() -> void:
	if not player.alive:
		for action in ACTIONS:
			set_action(action, false)
		return
	var position: Vector3 = player.global_position
	var world: World3D = player.get_world_3d()
	var nav := world.navigation_map
	var aim_point := Vector3.ZERO
	var nearest := 32.0
	var camera: Camera3D = player.camera
	camera.force_update_transform()
	for member in team.members.slice(6):
		if not is_instance_valid(member.unit) or not member.unit.alive:
			continue
		var point: Vector3 = member.unit.global_position + Vector3.UP * 1.1
		var distance := camera.global_position.distance_to(point)
		if distance < nearest:
			var ray := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
			if world.direct_space_state.intersect_ray(ray).is_empty():
				nearest = distance
				aim_point = point

	var goal := Vector3.ZERO
	if team.zone != null:
		goal = team.zone.global_position
	else:
		goal = Vector3([-26.0, 0.0, 26.0][target_lane], 0.2, -24.0 if position.z > -19.0 else 19.0)
		if dest.z > 0.0 and position.z < 16.0:
			goal.z = 19.0
		elif dest.z > 0.0 and position.z >= 16.0:
			target_lane = (target_lane + 1) % 3
			goal.x = [-26.0, 0.0, 26.0][target_lane]
	if replan or dest.distance_to(goal) > 2.0 or frames % 60 == 0:
		dest = goal
		goal = NavigationServer3D.map_get_closest_point(nav, goal)
		path = NavigationServer3D.map_get_path(nav, position, goal, true)
		waypoint = 0
		replan = false
	var movement := Vector3.ZERO
	while waypoint < path.size():
		var next := path[waypoint] - position
		next.y = 0.0
		if next.length() > 0.55:
			movement = next.normalized()
			break
		waypoint += 1

	var target_visible := nearest < 32.0
	var direction := (aim_point - camera.global_position).normalized() if target_visible else movement
	if direction.length_squared() > 0.01:
		var pitch := asin(direction.y)
		var yaw := atan2(-direction.x, -direction.z)
		var pitch_delta: float = pitch - player.head.rotation.x - player.recoil.x
		var yaw_delta := wrapf(yaw - player.rotation.y - player.recoil.y, -PI, PI)
		player._apply_look_delta(Vector2(clampf(pitch_delta, -0.20, 0.20), clampf(yaw_delta, -0.27, 0.27)))
		var aligned := absf(pitch_delta) < 0.045 and absf(yaw_delta) < 0.065
		set_action("fire", target_visible and aligned and player.weapon.ammo > 0)
	else:
		set_action("fire", false)
	set_action("aim", target_visible)
	set_action("reload", player.weapon.ammo <= 0 or (not target_visible and player.weapon.ammo < 8))
	if target_visible and nearest < 12.0:
		movement *= 0.0
	var local: Vector3 = player.global_basis.inverse() * movement
	set_action("move_left", local.x < -0.22)
	set_action("move_right", local.x > 0.22)
	set_action("move_forward", local.z < -0.22)
	set_action("move_back", local.z > 0.22)
