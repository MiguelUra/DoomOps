extends SceneTree

var game
var trial
var run_name := OS.get_environment("DOOMOPS_IMPACT_RUN")
var variant := OS.get_environment("DOOMOPS_IMPACT_VARIANT")
var output_dir := OS.get_environment("DOOMOPS_IMPACT_OUT")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	seed(20261127)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game = current_scene
	root.scaling_3d_scale = 0.75
	await create_timer(4.0).timeout
	seed(20261127)
	game.classes.selected = -1
	game.start_team_match(false, 1)
	var player = game.player
	player.equip(0)
	var weapon_script: GDScript = load(get_script().resource_path.get_base_dir().path_join("impact_variant.gd"))
	trial = weapon_script.new()
	trial.variant = variant
	trial.player = player
	trial.camera = player.camera
	trial.data = player.weapon.data
	trial.data.spread_hip = 0.0
	trial.data.spread_ads = 0.0
	player.add_child(trial)
	print("SETUP ", run_name, " variant=", variant, " participants=", game.team_match.members.size(),
		" weapon=", trial.display_name(), " window=", DisplayServer.window_get_size(),
		" viewport=", root.get_visible_rect().size, " scale=", root.scaling_3d_scale,
		" max_fps=", Engine.max_fps, " vsync=", DisplayServer.window_get_vsync_mode())
	if not game.team_match.active or game.team_match.members.size() != 12 or player.slot != 0:
		push_error("Unexpected matchup or weapon")
		quit(1)
		return
	var valid := await sample()
	quit(0 if valid else 1)

func sample() -> bool:
	var rows := PackedStringArray(["elapsed_ms,frame_ms,fire_call_ms,score,alive,event,impacts,particles,marks"])
	var start := Time.get_ticks_usec()
	var previous := start
	var now := start
	var next_event := 0
	var was_alive: bool = game.player.alive
	var respawns := 0
	var death := false
	var surface_shots := 0
	var fire_at := [650.0, 1750.0, 2850.0]
	while now - start < 7200000:
		await process_frame
		now = Time.get_ticks_usec()
		var elapsed := (now - start) / 1000.0
		var event := ""
		var fire_ms := 0.0
		if next_event < fire_at.size() and elapsed >= fire_at[next_event]:
			if next_event < 2:
				var player = game.player
				player.head.rotation.x = -0.12
				var camera: Camera3D = player.camera
				camera.force_update_transform()
				var origin := camera.global_position
				var direction := camera.project_ray_normal(root.get_visible_rect().get_center())
				var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * trial.data.range, 1 | 2 | 4, [player.get_rid()])
				var hit := game.get_world_3d().direct_space_state.intersect_ray(query) as Dictionary
				var surface: bool = hit.get("collider") is StaticBody3D
				surface_shots += int(surface)
				var fire_started := Time.get_ticks_usec()
				trial._fire()
				fire_ms = (Time.get_ticks_usec() - fire_started) / 1000.0
				event = "impact" + str(next_event + 1)
			else:
				var team = game.team_match
				var enemy = team.members[6].unit
				if not is_instance_valid(enemy) or not enemy.alive:
					for member in team.members.slice(6):
						if is_instance_valid(member.unit) and member.unit.alive:
							enemy = member.unit
							break
				game.player.invuln = 0.0
				team.members[0].protected_until = 0.0
				if game.player.alive and is_instance_valid(enemy) and enemy.alive:
					team.damage_actor(game.player, enemy, 500, game.player.global_position)
				death = not game.player.alive
				event = "forced_death"
			next_event += 1
		var alive: bool = game.player.alive
		if alive and not was_alive:
			event = "respawn"
			respawns += 1
		was_alive = alive
		var score: Array = game.team_match.points
		rows.append("%.3f,%.3f,%.3f,%d,%d,%s,%d,%d,%d" % [elapsed, (now - previous) / 1000.0,
			fire_ms, score[0] + score[1], int(alive), event, trial.impacts, trial.particles, trial.marks])
		previous = now
	var file := FileAccess.open(output_dir.path_join(run_name + ".csv"), FileAccess.WRITE)
	if file == null:
		push_error("Could not write measurement")
		return false
	file.store_string("\n".join(rows) + "\n")
	file.close()
	var expected_particles := 0 if variant == "mark" else 2
	var expected_marks := 0 if variant == "particles" else 2
	print("DONE ", run_name, " surface_shots=", surface_shots, " impacts=", trial.impacts,
		" particles=", trial.particles, " marks=", trial.marks, " death=", death, " respawns=", respawns)
	return surface_shots == 2 and trial.impacts == 2 and trial.particles == expected_particles and trial.marks == expected_marks and death and respawns == 1
