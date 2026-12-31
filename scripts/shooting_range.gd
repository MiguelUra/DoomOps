extends Node
## Prueba de clases y accesorios con ajustes temporales.

const Target := preload("res://scripts/range_target.gd")
const Classes := preload("res://scripts/loadout_classes.gd")
const ArmoryPanel := preload("res://scripts/armory_panel.gd")
const UI := preload("res://scripts/ui_style.gd")

var game
var gallery: Node3D
var targets: Array[Target] = []
var active := false
var selected_class := -1
var trials: Dictionary = {}
var compare_layer: CanvasLayer
var compare_panel: ArmoryPanel
var shots := 0
var on_target := 0
var hit_this_shot := false
var total_damage := 0.0


func start(main) -> void:
	game = main
	active = true
	if not game.player.weapon_changed.is_connected(_on_weapon_changed):
		game.player.weapon_changed.connect(_on_weapon_changed)
	gallery = Node3D.new()
	gallery.name = "Galeria"
	game.level.add_child(gallery)
	for marker in game.level.get_node("Blancos").get_children():
		var target := Target.new()
		target.station = self
		gallery.add_child(target)
		target.global_position = marker.global_position
		targets.append(target)
		var label := Label3D.new()
		label.position = Vector3.UP * 2.45
		label.text = "%d m" % roundi(game.offline_spawn.distance_to(marker.global_position))
		label.font_size = 60
		label.outline_size = 12
		label.pixel_size = 0.013
		label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		label.modulate = Color("#9de6dc")
		target.add_child(label)
	selected_class = game.classes.selected
	_equip_class()


func stop() -> void:
	active = false
	if is_instance_valid(gallery):
		gallery.hide()
		for target in targets:
			target.collision_layer = 0
		gallery.queue_free()
	gallery = null
	targets.clear()
	trials.clear()
	_close_armory(false)


func _unhandled_input(event: InputEvent) -> void:
	if not active or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or game.player.grenade_busy() \
		or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_C:
			selected_class = -1 if selected_class == game.classes.presets.size() - 1 else selected_class + 1
			_equip_class()
		KEY_E:
			_open_armory()
		KEY_B:
			_compare()
		KEY_X:
			var trial: Dictionary = trials.get(game.player.slot, {})
			trial.erase("a")
			trial.erase("b")
			clear_results()
		_:
			return
	get_viewport().set_input_as_handled()


func _equip_class() -> void:
	var preset: Dictionary = {} if selected_class < 0 else game.classes.presets[selected_class]
	trials.clear()
	game.player._apply_class(preset, selected_class)
	for weapon in game.player.weapons:
		weapon.reset()
	clear_results()


func _trial() -> Dictionary:
	var player = game.player
	if not trials.has(player.slot):
		trials[player.slot] = {
			"parts": player.viewmodel.mounted_parts.duplicate(),
			"base": false,
			"start": player.global_position,
			"yaw": player.rotation.y,
			"pitch": player.head.rotation.x,
			"limit": _limit(player),
		}
	return trials[player.slot]


func _limit(player: Node) -> int:
	if player.class_slots.size() > 1:
		return 1 if player.slot == player.class_slots[1] else 2
	return 1 if player.slot in Classes.SECONDARY and player.slot not in Classes.PRIMARY else 2


func _input(event: InputEvent) -> void:
	if is_instance_valid(compare_layer) and event.is_action_pressed("pause"):
		_close_armory()
		get_viewport().set_input_as_handled()


func _open_armory() -> void:
	var player = game.player
	if not player.alive or player.weapon.data.melee or is_instance_valid(compare_layer):
		return
	var trial: Dictionary = trials.get(player.slot, {})
	compare_layer = CanvasLayer.new()
	compare_layer.layer = 11
	add_child(compare_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#101915eb")
	backdrop.theme = UI.theme()
	compare_layer.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	backdrop.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var surface := PanelContainer.new()
	surface.custom_minimum_size.x = minf(625, get_viewport().get_visible_rect().size.x - 48)
	surface.add_theme_stylebox_override("panel", UI.surface(UI.PANEL, UI.STROKE, 5, 21))
	center.add_child(surface)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	surface.add_child(rows)
	UI.text(rows, "Armero del Campo de tiro", 26, UI.TEXT, true)
	var compare_hint := UI.text(rows, "Pulsa B en la galería para comparar desde el mismo punto.", 16, UI.MUTED)
	compare_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	compare_panel = ArmoryPanel.new()
	rows.add_child(compare_panel)
	compare_panel.configure(Classes.Weapon.loadout()[player.slot],
		trial.get("parts", player.viewmodel.mounted_parts), _limit(player), player.bonus_modifiers)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	var apply := Button.new()
	apply.text = "Probar configuración"
	UI.style_button(apply, true)
	actions.add_child(apply)
	apply.pressed.connect(_apply_draft)
	var cancel := Button.new()
	cancel.text = "Cancelar"
	UI.style_button(cancel)
	actions.add_child(cancel)
	cancel.pressed.connect(_close_armory)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	compare_panel.choices["optic"].grab_focus()


func _close_armory(capture_mouse := true) -> void:
	if not is_instance_valid(compare_layer):
		return
	compare_layer.hide()
	compare_layer.queue_free()
	compare_layer = null
	compare_panel = null
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _apply_draft() -> void:
	var trial := _trial()
	trial.parts = compare_panel.parts.duplicate()
	trial.base = false
	trial.erase("a")
	trial.erase("b")
	_close_armory()
	_start_pass(trial)


func _compare() -> void:
	if not game.player.alive or game.player.weapon.data.melee:
		return
	var trial := _trial()
	if shots > 0:
		trial["a" if trial.base else "b"] = tr("%d/%d aciertos, %.0f de daño") % [on_target, shots, total_damage]
	trial.base = not trial.base
	_start_pass(trial)


func _start_pass(trial: Dictionary) -> void:
	var player = game.player
	var slot: int = player.slot
	var parts: Dictionary = {} if trial.base else trial.parts
	player.apply_weapon_build(slot, Classes.Weapon.loadout()[slot], parts, trial.limit)
	player.global_position = trial.start
	player.rotation.y = trial.yaw
	player.head.rotation.x = trial.pitch
	player.velocity = Vector3.ZERO
	player.ads = 0.0
	player.recoil = Vector2.ZERO
	player.recoil_pending = Vector2.ZERO
	player._apply_recoil_rotation()
	player.weapon.reset()
	clear_results()


func _on_weapon_changed(_slot: int) -> void:
	if active:
		clear_results()


func record_shot() -> void:
	shots += 1
	hit_this_shot = false


func record_hit(amount: float) -> void:
	if shots > 0 and not hit_this_shot:
		on_target += 1
		hit_this_shot = true
	total_damage += amount


func clear_results() -> void:
	shots = 0
	on_target = 0
	hit_this_shot = false
	total_damage = 0.0
	for target in targets:
		target.clear_marks()


func status() -> String:
	var weapon_name: String = game.player.weapon.display_name()
	var trial: Dictionary = trials.get(game.player.slot, {})
	var label := tr("Clase equipada")
	if not trial.is_empty():
		label = tr("De serie") if trial.base else tr("Configurada")
	var results := tr("%d/%d aciertos") % [on_target, shots]
	return tr("%s  ·  %s  ·  %s  ·  %.0f de daño") % [weapon_name, label, results, total_damage]


func short_controls() -> String:
	return tr("E  Armero   ·   B  Comparar   ·   X  Borrar resultados   ·   C  Cambiar clase")


func comparison_status() -> String:
	var trial: Dictionary = trials.get(game.player.slot, {})
	if not trial.has("a") and not trial.has("b"):
		if not trial.is_empty() and trial.parts.is_empty():
			return tr("Equipa un accesorio en el armero para comparar dos configuraciones.")
		return ""
	return tr("De serie %s   ·   Configurada %s") % [trial.get("a", "—"), trial.get("b", "—")]
