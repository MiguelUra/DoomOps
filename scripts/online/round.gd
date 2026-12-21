extends Node
## Reglas de partida y RPC del servidor dedicado. Las salas se coordinan por HTTP.

const Player := preload("res://scripts/player.gd")
const Weapon := preload("res://scripts/weapon.gd")
const Loadout := preload("res://scripts/online/loadout.gd")
const Rules := preload("res://scripts/team_match.gd")
const Zone := preload("res://scripts/rotating_zone.gd")
const ADMISSION_SECONDS := 45.0
const RESPAWN_SECONDS := 3.0
const ARMORY_PROTOCOL := 3

signal equipment_changed(id: int)
signal shot_received(id: int, suppressed: bool, radar: bool)

class Participant:
	var unit: Player
	var team: int
	var ticket: String
	var slot := 0
	var ammo: Array[int] = []
	var shots: Array[int] = []
	var allowed: Array[int] = []
	var builds: Dictionary
	var profile: Dictionary
	var queued: Dictionary
	var selection := -1
	var queued_selection := -1
	var life := 0
	var speed := 0.0
	var radar_at := -INF
	var next_shot := 0.0
	var last_shot := -INF
	var burst_left := 0
	var reload_at := 0.0
	var reappear_at := 0.0
	var moved_at := 0.0
	var position: Vector3

var game
var tickets: Dictionary
var used_tickets := {}
var waiting := {}
var members := {}
var teams := {}
var points: Array[int] = [0, 0]
var arsenal := Loadout.arsenal()
var equipment := {}
var selected_next := -1
var zone: Zone
var mode := "duel"
var started := false
var remaining := Rules.ROUND_TIME
var admission_left := ADMISSION_SECONDS
var end_left := 0.0
var winner := -1
var manifest_path := ""
var state_left := 0.0


func boot(path: String) -> bool:
	manifest_path = path
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or not game.TEAM_MAPS.has(data.get("map")):
		return false
	mode = str(data.get("mode", ""))
	if mode not in ["duel", "zone"] or not data.get("tickets") is Dictionary:
		return false
	tickets = data.tickets
	if tickets.size() < 2 or tickets.size() > Net.DEDICATED_CAPACITY:
		return false
	game._load_map(data.map)
	_create_zone()
	return Net.start_dedicated(int(data.get("port", 0)))


func peer_entered(id: int) -> void:
	waiting[id] = _clock() + 6.0


func send_admission(ticket: String) -> void:
	enter.rpc_id(1, ticket, Loadout.request(game.classes, arsenal), game.classes.selected, ARMORY_PROTOCOL)


func peer_left(id: int) -> void:
	# ENet aún está retirando el peer durante la emisión de peer_disconnected.
	call_deferred("_remove_member", id)


func _remove_member(id: int) -> void:
	waiting.erase(id)
	var member: Participant = members.get(id)
	if member == null:
		return
	used_tickets.erase(member.ticket)
	members.erase(id)
	teams.erase(id)
	equipment.erase(id)
	game._remove_remote(id)
	if started:
		for other in _connected_members():
			game.rpc_despawn.rpc_id(other, id)
		var present := [false, false]
		for team in teams.values():
			present[team] = true
		if not game.match_over and (not present[0] or not present[1]):
			_finish(0 if present[0] else 1, false)


@rpc("any_peer", "call_remote", "reliable")
func enter(ticket: String, profile: Dictionary, selection: int, protocol: int) -> void:
	if not Net.is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	if not waiting.has(id):
		return
	waiting.erase(id)
	if started or not tickets.has(ticket) or used_tickets.has(ticket):
		_reject(id, "El código de admisión expiró o ya está en uso.")
		return
	if protocol != ARMORY_PROTOCOL:
		_reject(id, "Actualiza el cliente y el servidor para usar el armero online.")
		return
	var member := Participant.new()
	member.team = int(tickets[ticket])
	member.ticket = ticket
	_set_queued(member, profile, selection)
	teams[id] = member.team
	members[id] = member
	used_tickets[ticket] = true
	if members.size() == tickets.size():
		_begin()


func _begin() -> void:
	started = true
	var roster := {}
	for id in members:
		var member: Participant = members[id]
		var point := _spawn_point(id)
		game._spawn_remote(id, point)
		roster[id] = point
		member.unit = game.peers[id]
		_reset_member(id, point)
	load_round.rpc(game.map_id, mode, roster, teams, equipment)
	print("[online] START %s %s %d" % [game.map_id, mode, roster.size()])


@rpc("authority", "call_remote", "reliable")
func load_round(map_id: String, rule: String, roster: Dictionary, assigned: Dictionary, kits: Dictionary) -> void:
	teams = assigned
	mode = rule
	game.rpc_roster(map_id, roster)
	for id: int in kits:
		_apply_equipment(id, kits[id])
	_create_zone()
	for id in game.peers:
		var unit: Player = game.peers[id]
		if unit.net_sprite != null and teams[id] == teams[game.player.net_id]:
			unit.net_sprite.modulate = Color("#9bd8ff")
	started = true
	game.hud.set_online(roster.size())
	game.hud.announce("EQUIPO " + Rules.TEAM_NAMES[teams[game.player.net_id]])
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("[online] ADMITTED %s %s, %d players" % [map_id, mode, roster.size()])


func _create_zone() -> void:
	if mode != "zone":
		return
	zone = Zone.new()
	for marker in game.level.get_node("ZonasRotatorias").get_children():
		zone.locations.append(marker)
	game.add_child(zone)


func tick(delta: float) -> void:
	if not Net.is_host:
		return
	var now := _clock()
	for id in waiting.keys():
		if waiting[id] < now:
			waiting.erase(id)
			_reject(id, "No llegó la credencial de la partida.")
	if not started:
		admission_left -= delta
		if admission_left <= 0.0:
			for id in members:
				denied.rpc_id(id, "Faltaron jugadores al iniciar la partida.")
			get_tree().create_timer(1.0).timeout.connect(func(): get_tree().quit())
			set_process(false)
			admission_left = INF
		return
	if game.match_over:
		end_left -= delta
		if end_left <= 0.0:
			get_tree().quit()
		return
	remaining = maxf(0.0, remaining - delta)
	for id in members:
		var member: Participant = members[id]
		if member.reappear_at > 0.0 and member.reappear_at <= now:
			var point := _spawn_point(id)
			_reset_member(id, point)
			life_equipment.rpc(id, equipment[id])
			game._server_respawn(id, point)
		elif member.reload_at > 0.0 and member.unit.alive:
			_advance_reload(member, now)
	game._host_regen(delta)
	var limit := Rules.SCORE_LIMIT
	if zone != null:
		zone.advance(delta, members.values(), points)
		limit = Zone.SCORE_LIMIT
	if remaining <= 0.0 or points.max() >= limit:
		_finish(-1 if points[0] == points[1] else int(points[1] > points[0]))
		return
	state_left -= delta
	if state_left <= 0.0:
		state_left = 0.25
		var board := {}
		for id in teams:
			board[id] = {"k": game.scores.get(id, 0), "d": game.deaths.get(id, 0),
				"ms": Net.peer_rtt_ms(id), "team": teams[id]}
		round_state.rpc(points, remaining, board, zone.index if zone else -1,
			zone.remaining if zone else 0.0, zone.controlling_team if zone else -1, zone.contested if zone else false)


@rpc("authority", "call_remote", "unreliable_ordered")
func round_state(total: Array[int], time_left: float, board: Dictionary, zone_index: int,
		zone_time: float, zone_owner: int, zone_contested: bool) -> void:
	points = total
	remaining = time_left
	game.rpc_board(board)
	if zone != null and zone_index >= 0:
		if zone.index != zone_index:
			zone._set_zone(zone_index)
		zone.remaining = zone_time
		zone.controlling_team = zone_owner
		zone.contested = zone_contested
		zone._refresh_color()


func _spawn_point(id: int) -> Vector3:
	var side: Array[Vector3] = []
	for point in game.spawn_points:
		if int(point.z < 0.0) == teams[id]:
			side.append(point)
	if side.is_empty():
		side.assign(game.spawn_points)
	var best := side[0]
	var best_score := -INF
	for candidate in side:
		var score := randf()
		for member: Participant in members.values():
			if is_instance_valid(member.unit) and member.unit.net_id != id and member.unit.alive:
				var distance := candidate.distance_to(member.unit.global_position)
				if distance < 3.0:
					score -= 10.0
				elif member.team != teams[id]:
					score += minf(distance, 35.0) / 35.0
		if score > best_score:
			best = candidate
			best_score = score
	return best


func _reset_member(id: int, point: Vector3) -> void:
	var member: Participant = members[id]
	member.profile = member.queued
	member.selection = member.queued_selection
	member.allowed = Loadout.slots(member.profile, arsenal)
	member.builds = Loadout.build(member.profile, arsenal)
	member.slot = member.allowed[0]
	member.ammo.resize(arsenal.size())
	member.ammo.fill(0)
	member.shots.resize(arsenal.size())
	member.shots.fill(0)
	for slot: int in member.allowed:
		member.ammo[slot] = member.builds[slot].data.mag
	member.life += 1
	member.speed = 0.0
	member.radar_at = -INF
	equipment[id] = {"profile": member.profile, "slot": member.slot, "life": member.life, "selection": member.selection}
	member.reload_at = 0.0
	member.next_shot = 0.0
	member.last_shot = -INF
	member.burst_left = 0
	member.reappear_at = 0.0
	member.position = point
	member.moved_at = _clock()


func request_local_class() -> void:
	if started and not game.match_over and Net.is_ready():
		request_class.rpc_id(1, Loadout.request(game.classes, arsenal), game.classes.selected)


func _set_queued(member: Participant, profile: Dictionary, selection: int) -> void:
	member.queued = Loadout.validate(profile, arsenal)
	member.queued_selection = -1 if member.queued.is_empty() else clampi(selection, -1, Loadout.Classes.COUNT - 1)


@rpc("any_peer", "call_remote", "reliable")
func request_class(profile: Dictionary, selection: int) -> void:
	if not Net.is_host or not started or game.match_over:
		return
	var id := multiplayer.get_remote_sender_id()
	var member: Participant = members.get(id)
	if member == null:
		return
	_set_queued(member, profile, selection)
	class_queued.rpc_id(id, member.queued_selection)


@rpc("authority", "call_remote", "reliable")
func class_queued(selection: int) -> void:
	selected_next = selection
	game.hud.announce("CLASE PARA LA PRÓXIMA VIDA")


@rpc("authority", "call_remote", "reliable")
func life_equipment(id: int, snapshot: Dictionary) -> void:
	_apply_equipment(id, snapshot)


func _apply_equipment(id: int, snapshot: Dictionary) -> void:
	equipment[id] = snapshot
	if id == game.player.net_id:
		game.player.apply_online_loadout(snapshot.profile, arsenal, snapshot.life, snapshot.selection)
		if snapshot.life == 1:
			selected_next = snapshot.selection
	equipment_changed.emit(id)


@rpc("authority", "call_remote", "reliable")
func equipped(id: int, life: int, slot: int) -> void:
	if equipment.has(id) and equipment[id].life == life:
		equipment[id].slot = slot
		equipment_changed.emit(id)


func equipment_text(id: int) -> String:
	var info: Dictionary = equipment.get(id, {})
	if info.is_empty():
		return ""
	var data := arsenal[int(info.slot)]
	var profile: Dictionary = info.profile
	var side := "primary" if data.id == profile.get("primary", "") else "secondary"
	var parts: Dictionary = profile.get(side + "_parts", {})
	var labels := PackedStringArray([data.display])
	for slot: String in Loadout.Armory.SLOTS:
		if parts.has(slot):
			labels.append(Loadout.Armory.PARTS[parts[slot]].label)
	return " · ".join(labels)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func move_player(pos: Vector3, yaw: float) -> void:
	if not Net.is_host or not started or game.match_over or not pos.is_finite() or not is_finite(yaw):
		return
	var id := multiplayer.get_remote_sender_id()
	var member: Participant = members.get(id)
	if member == null or not member.unit.alive:
		return
	var now := _clock()
	var dt := clampf(now - member.moved_at, 0.03, 0.35)
	var step := pos - member.position
	if Vector2(step.x, step.z).length() > 0.5 + Player.SPRINT_SPEED * dt * 1.3 \
			or absf(step.y) > 0.7 + 17.0 * dt:
		correct_position.rpc_id(id, member.position)
		return
	member.position = pos
	member.speed = Vector2(step.x, step.z).length() / dt
	member.moved_at = now
	member.unit.accept_net_state(pos, yaw)
	pose.rpc(id, pos, yaw)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func pose(id: int, pos: Vector3, yaw: float) -> void:
	var unit: Player = game.peers.get(id)
	if unit != null and not unit.is_local and unit.alive:
		unit.accept_net_state(pos, yaw)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func correct_position(pos: Vector3) -> void:
	if game.player.alive and game.player.global_position.distance_to(pos) > 1.0:
		game.player.global_position = pos
		game.player.velocity = Vector3.ZERO


@rpc("any_peer", "call_remote", "reliable", 2)
func equip(life: int, slot: int) -> void:
	var member := _live_sender()
	if member == null or life != member.life or slot not in member.allowed or member.slot == slot:
		return
	var now := _clock()
	_advance_reload(member, now)
	member.reload_at = 0.0
	member.slot = slot
	member.burst_left = 0
	member.next_shot = maxf(member.next_shot, now + member.builds[slot].data.draw_time)
	var id := member.unit.net_id
	equipment[id].slot = slot
	equipped.rpc(id, life, slot)


@rpc("any_peer", "call_remote", "reliable", 2)
func reload(life: int, slot: int) -> void:
	var member := _live_sender()
	if member == null or life != member.life or slot != member.slot:
		return
	var now := _clock()
	_advance_reload(member, now)
	var data: Weapon.Data = member.builds[slot].data
	if member.reload_at == 0.0 and member.ammo[member.slot] < data.mag:
		member.burst_left = 0
		var extra := data.empty_reload_extra if not data.shell_reload and member.ammo[member.slot] == 0 else 0.0
		member.reload_at = now + data.reload_time + extra


func _advance_reload(member: Participant, now: float) -> void:
	var slot := member.slot
	var data: Weapon.Data = member.builds[slot].data
	var previous := member.ammo[slot]
	while member.reload_at > 0.0 and member.reload_at <= now:
		member.ammo[slot] = member.ammo[slot] + 1 if data.shell_reload else data.mag
		member.reload_at = member.reload_at + data.reload_time if member.ammo[slot] < data.mag else 0.0
	if previous != member.ammo[slot]:
		_sync_ammo(member, slot)


@rpc("any_peer", "call_remote", "reliable", 2)
func fire(life: int, slot: int, aim: Vector3, ads: float, shot_number: int, starts_burst: bool) -> void:
	var member := _live_sender()
	if member == null or life != member.life or slot not in member.allowed \
			or shot_number != member.shots[slot] + 1:
		return
	member.shots[slot] = shot_number
	if slot != member.slot or not aim.is_finite() or not is_finite(ads) or not aim.is_normalized():
		_sync_ammo(member, slot)
		return
	var now := _clock()
	_advance_reload(member, now)
	var data: Weapon.Data = member.builds[slot].data
	var ready_at := member.next_shot
	if data.burst_size > 1:
		if starts_burst:
			ready_at = maxf(ready_at, member.last_shot + data.burst_recovery)
		elif member.burst_left == 0:
			_sync_ammo(member, slot)
			return
	if now + 0.035 < ready_at or member.ammo[member.slot] <= 0:
		_sync_ammo(member, slot)
		return
	if member.reload_at > 0.0 and not data.shell_reload:
		_sync_ammo(member, slot)
		return
	member.reload_at = 0.0
	member.ammo[member.slot] -= 1
	member.burst_left = data.burst_remaining(0 if starts_burst else member.burst_left, member.ammo[slot])
	var interval := data.shot_interval(member.burst_left)
	member.next_shot = maxf(ready_at + interval, now + interval - 0.025)
	member.last_shot = now
	_sync_ammo(member, slot)
	var origin := member.position + Vector3.UP * 1.62
	var basis := Basis.looking_at(aim, Vector3.UP if absf(aim.y) < 0.999 else Vector3.BACK)
	var spread := Weapon.spread_for(data, clampf(ads, 0.0, 1.0), member.speed > 1.5 \
		and now - member.moved_at < 0.25)
	var pattern := Weapon.shot_offsets(data.pellets, spread, shot_number)
	var hits := {}
	var heads := {}
	var exclude: Array[RID] = [member.unit.get_rid()]
	for other: Participant in members.values():
		if not other.unit.alive:
			exclude.append(other.unit.get_rid())
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	for offset in pattern:
		var ray := (aim + basis.x * offset.x + basis.y * offset.y).normalized()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + ray * data.range, 3, exclude))
		var target: Player = hit.get("collider") as Player
		if target == null or not target.alive or teams[target.net_id] == member.team:
			continue
		if now < game.protect_until.get(target.net_id, 0.0):
			continue
		var height: float = (hit.position as Vector3).y - target.global_position.y
		var damage := Weapon.damage_for(data, origin.distance_to(hit.position))
		var scale := data.headshot_mult if height > 1.25 else (data.upper_torso_mult if height >= 1.05 else 1.0)
		hits[target.net_id] = float(hits.get(target.net_id, 0.0)) + damage * scale
		heads[target.net_id] = heads.get(target.net_id, false) or height > 1.25
	_publish_shot(member, data, origin, space, now)
	for id in hits:
		game._apply_network_damage(member.unit.net_id, id, hits[id], origin, now)
	if not hits.is_empty():
		confirm_hit.rpc_id(member.unit.net_id, true in heads.values())


func _sync_ammo(member: Participant, slot: int) -> void:
	ammo_state.rpc_id(member.unit.net_id, member.life, slot, member.shots[slot], member.ammo[slot])


@rpc("authority", "call_remote", "reliable", 2)
func ammo_state(life: int, slot: int, shots: int, count: int) -> void:
	var player: Player = game.player
	if life != player.online_life or slot not in player.class_slots:
		return
	var weapon: Weapon = player.weapons[slot]
	var predicted := clampi(count - maxi(0, weapon.online_shot - shots), 0, weapon.data.mag)
	if weapon.ammo != predicted:
		weapon.ammo = predicted
		weapon.ammo_changed.emit(predicted, weapon.reserve)


func _publish_shot(member: Participant, data: Weapon.Data, origin: Vector3,
		space: PhysicsDirectSpaceState3D, now: float) -> void:
	var radar_tick := now >= member.radar_at
	if radar_tick:
		member.radar_at = now + 0.22
	for id in _connected_members():
		if id == member.unit.net_id:
			continue
		var listener: Participant = members[id]
		var heard := not data.suppressed or Weapon.can_hear_shot(space, origin,
			listener.position + Vector3.UP * 1.45, data.shot_hearing_distance())
		if heard:
			shot_effect.rpc_id(id, member.unit.net_id, origin, data.suppressed, radar_tick and listener.team != member.team)


@rpc("authority", "call_remote", "unreliable")
func shot_effect(id: int, position: Vector3, suppressed: bool, radar: bool) -> void:
	if game.match_over or not equipment.has(id):
		return
	Sfx.play_at("suppressed_shot" if suppressed else "shot_far", position, -14.0 if suppressed else -6.0)
	if radar:
		game.hud.mark_enemy_shot(position, id, 1.0 if suppressed else -1.0)
	shot_received.emit(id, suppressed, radar)


@rpc("authority", "call_remote", "unreliable")
func confirm_hit(headshot: bool) -> void:
	game.player.hit_confirmed.emit(headshot)
	Sfx.play("headshot" if headshot else "hit")


func _live_sender() -> Participant:
	var member: Participant = members.get(multiplayer.get_remote_sender_id())
	if not Net.is_host or not started or game.match_over or member == null or not member.unit.alive:
		return null
	return member


func register_kill(killer: int, victim: int) -> void:
	if not Net.is_host:
		return
	if mode == "duel":
		points[teams[killer]] += 1
	members[victim].reappear_at = _clock() + RESPAWN_SECONDS


func _finish(team: int, rated := true) -> void:
	game.match_over = true
	winner = team
	end_left = 9.0
	if rated:
		var file := FileAccess.open(manifest_path.trim_suffix(".json") + ".result.json", FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"winner": team}))
	for id in _connected_members():
		finished.rpc_id(id, team, points)
	print("[online] END %d %s" % [team, str(points)])


@rpc("authority", "call_remote", "reliable")
func finished(team: int, total: Array[int]) -> void:
	game.match_over = true
	winner = team
	points = total
	game.match_end_t = 8.0
	game.player.net_spawn_ready = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().create_timer(8.0).timeout.connect(func(): Online.leave_match(result_text()))


func result_text() -> String:
	var result: String = "Empate" if winner < 0 else "Gana " + Rules.TEAM_NAMES[winner]
	return "%s · %d–%d" % [result, points[0], points[1]]


func banner() -> String:
	if not started:
		return "Esperando jugadores…"
	var side: String = Rules.TEAM_NAMES[teams[game.player.net_id]]
	var clock := ceili(remaining)
	return "%s   ·   ALFA %d : %d BRAVO   ·   %d:%02d" % [
		side, points[0], points[1], floori(clock / 60.0), clock % 60]


func _connected_members() -> Array[int]:
	var result: Array[int] = []
	var transport := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if transport == null:
		return result
	for id in multiplayer.get_peers():
		var connection := transport.get_peer(id)
		if members.has(id) and connection != null and connection.get_state() == ENetPacketPeer.STATE_CONNECTED:
			result.append(id)
	return result


func _reject(id: int, message: String) -> void:
	denied.rpc_id(id, message)
	var peer := multiplayer.multiplayer_peer
	get_tree().create_timer(0.3).timeout.connect(func():
		if is_instance_valid(peer) and multiplayer.get_peers().has(id):
			peer.disconnect_peer(id))


@rpc("authority", "call_remote", "reliable")
func denied(message: String) -> void:
	Online.leave_match(message)


func _clock() -> float:
	return Time.get_ticks_msec() * 0.001
