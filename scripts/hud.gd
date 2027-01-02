extends CanvasLayer
## HUD minimalista: vida, munición, oleada, score, crosshair dinámico,
## hitmarker, flash de daño y pantalla de muerte.

const GameOptions := preload("res://scripts/game_options.gd")
const MainMenu := preload("res://scripts/main_menu.gd")
const UI := preload("res://scripts/ui_style.gd")
const TeamHud := preload("res://scripts/team_hud.gd")
const Minimap := preload("res://scripts/minimap.gd")
const HEALTH_WIDTH := 163.0

var player
var main
var hud_root: Control

class Crosshair extends Control:
	var hud

	func _draw() -> void:
		if hud != null:
			hud.render_crosshair(self)


var health_num: Label
var health_cap: Label
var hp_bar_bg: ColorRect
var hp_bar: ColorRect
var stamina_bar: ColorRect
var stamina_track: ColorRect
var stamina_label: Label
var ammo_num: Label
var magazine_size: Label
var ammo_cap: Label
var reload_bar: ProgressBar
var pause_overlay: ColorRect
var resume_button: Button
var leave_overlay: ColorRect
var stay_button: Button
var abandon_button: Button
var online_pause_note: Label
var mode_return_button: Button
var pause_class_button: Button
var pause_title: Label
var pause_map: Label
var pause_loadout: VBoxContainer
var applied_class_label: Label
var queued_class_label: Label
var option_sliders := {}
var offline_overlay: ColorRect
var front_menu: MainMenu
var online_menu: Control
var class_menu := preload("res://scripts/class_menu.gd").new()
var class_previous_pause := false
var class_selection_on_open := -1
var class_previous_mouse := Input.MOUSE_MODE_CAPTURED
var result_class_button: Button
var class_return_screen: Control
var team_hud: TeamHud
var front_settings := false
var team_result := false
var result_buttons: VBoxContainer
var offline_title: Label
var offline_subtitle: Label
var checkpoint_button: Button
var retry_button: Button
var interact_hint: Label
var wave_label: Label
var score_label: Label
var announce_label: Label
var death_label: Label
var death_sub: Label
var hint_label: Label
var hint_panel: Panel
var help_open := false
var help_font_size := 0
var hud_text_scale := 1.0
var net_label: Label
var score_line: Label
var killfeed_box: VBoxContainer
var damage_rect: ColorRect
var health_panel: Panel
var ammo_panel: Panel
var top_panel: Panel
var crosshair: Control
var minimap: Minimap

var hit_alpha := 0.0
var hit_headshot := false
var damage_alpha := 0.0
var damage_sources: Array[Dictionary] = []
var announce_t := 0.0
var online_count := 0
var net_refresh_t := 0.0
## Marcador de TAB: se rellena con los datos que manda el host.
var weapon_label: Label
var board_root: Control
var board_title: Label
var board_rows: Array = []
## Fuerza el marcador visible (QA visual con --board).
var force_board := false
var end_label: Label
var end_sub: Label
## Anchos de columna del marcador (nombre, bajas, muertes, ping).
const COL_W: Array = [270, 100, 120, 110]


var scope_overlay: ColorRect
var scope_style := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	hud_root = Control.new()
	hud_root.theme = UI.theme()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)
	var root := hud_root

	scope_overlay = ColorRect.new()
	scope_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scope_material := ShaderMaterial.new()
	scope_material.shader = preload("res://shaders/sniper_scope.gdshader")
	scope_overlay.material = scope_material
	root.add_child(scope_overlay)
	scope_overlay.hide()

	damage_rect = ColorRect.new()
	damage_rect.color = Color(0.55, 0.02, 0.02, 0.0)
	damage_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_rect)

	crosshair = Crosshair.new()
	crosshair.hud = self
	crosshair.size = Vector2(80, 80)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)

	health_cap = _label(root, 16, UI.MUTED)
	health_cap.text = "VIDA"
	health_num = _label(root, 51, UI.TEXT)
	UI.set_display_font(health_num)
	health_num.text = "100"

	health_panel = _panel(root)

	hp_bar_bg = ColorRect.new()
	hp_bar_bg.color = UI.TRACK
	hp_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hp_bar_bg)

	hp_bar = ColorRect.new()
	hp_bar.color = Color(0.85, 0.22, 0.12, 1.0)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hp_bar)

	stamina_track = ColorRect.new()
	stamina_track.color = UI.TRACK
	stamina_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stamina_track)
	stamina_bar = ColorRect.new()
	stamina_bar.color = UI.GOLD
	stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stamina_bar)
	stamina_label = _label(root, 12, Color("#ffd79c"))
	stamina_label.text = "RESISTENCIA"
	for node in [stamina_track, stamina_bar, stamina_label]:
		node.hide()

	weapon_label = _label(root, 15, UI.MUTED)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_label.text = "M4A1"

	ammo_cap = _label(root, 16, UI.MUTED)
	ammo_cap.text = "MUNICIÓN"
	ammo_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_num = _label(root, 53, UI.TEXT)
	UI.set_display_font(ammo_num)
	ammo_num.text = "30"
	ammo_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	magazine_size = _label(root, 20, UI.MUTED)
	magazine_size.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	ammo_panel = _panel(root)

	reload_bar = ProgressBar.new()
	reload_bar.max_value = 1.0
	reload_bar.show_percentage = false
	reload_bar.add_theme_stylebox_override("background", UI.surface(UI.TRACK, Color.TRANSPARENT, 0, 0))
	reload_bar.add_theme_stylebox_override("fill", UI.surface(UI.ACCENT, Color.TRANSPARENT, 0, 0))
	reload_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reload_bar.hide()
	root.add_child(reload_bar)

	top_panel = _panel(root)

	wave_label = _label(root, 26, UI.GOLD)
	UI.set_display_font(wave_label)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label.text = "OLEADA 1"

	score_label = _label(root, 18, UI.TEXT)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.text = "SCORE 0"

	announce_label = _label(root, 56, UI.GOLD)
	UI.set_display_font(announce_label)
	announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announce_label.modulate.a = 0.0

	death_label = _label(root, 68, UI.DANGER)
	UI.set_display_font(death_label)
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.text = "Has caído"
	death_label.visible = false

	death_sub = _label(root, 20, Color(0.8, 0.8, 0.8))
	death_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_sub.text = "reapareciendo…"
	death_sub.visible = false

	hint_panel = Panel.new()
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_theme_stylebox_override("panel", UI.surface(UI.PANEL, UI.STROKE, 4, 9))
	root.add_child(hint_panel)
	hint_label = _label(hint_panel, 18, UI.TEXT)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.text = "F1 Controles"

	net_label = _label(root, 18, Color(0.55, 0.85, 1.0))
	net_label.text = "ONLINE"
	net_label.visible = false

	score_line = _label(root, 22, Color(0.95, 0.82, 0.5))
	score_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_line.visible = false

	killfeed_box = VBoxContainer.new()
	killfeed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	killfeed_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	killfeed_box.add_theme_constant_override("separation", 2)
	root.add_child(killfeed_box)

	# El minimapa va encima de los degradados y debajo del marcador.
	minimap = Minimap.new()
	minimap.size = Vector2(178, 178)
	root.add_child(minimap)

	_build_board(root)
	interact_hint = _label(root, 23, Color("#ffd79a"))
	interact_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_hint.hide()
	team_hud = TeamHud.new()
	root.add_child(team_hud)
	team_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var overlays := Control.new()
	overlays.theme = hud_root.theme
	overlays.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlays)
	_build_pause(overlays)
	_build_offline_menu(overlays)
	front_menu = MainMenu.new()
	front_menu.team_maps = main.TEAM_MAPS
	overlays.add_child(front_menu)
	front_menu.hide()
	front_menu.duel.connect(func(difficulty, map_id): main.start_team_match(false, difficulty, map_id))
	front_menu.rotating_zone.connect(func(difficulty, map_id): main.start_team_match(true, difficulty, map_id))
	front_menu.free_for_all.connect(func(difficulty, map_id): main.start_team_match(false, difficulty, map_id, true))
	front_menu.town_mission.connect(func(route): main.start_town_operation(route))
	front_menu.shooting_range.connect(func(): main.start_practice())
	front_menu.mission.connect(func(): main.select_offline_mode(true))
	front_menu.waves.connect(func(): main.select_offline_mode(false))
	front_menu.explore.connect(func(): main.select_offline_mode(false, main.TOWN_MAP, true))
	front_menu.settings.connect(_open_front_settings)
	front_menu.classes.connect(func(): _open_classes(true))
	front_menu.online.connect(open_online_menu)
	online_menu = preload("res://scripts/online/menu.gd").new()
	overlays.add_child(online_menu)
	online_menu.hide()
	online_menu.classes.connect(func(): _open_classes(true))
	online_menu.back.connect(func():
		online_menu.hide()
		front_menu.show()
		front_menu.online_button.grab_focus())
	overlays.add_child(class_menu)
	class_menu.closed.connect(_close_classes)

	get_viewport().size_changed.connect(_layout)
	_layout()


func _build_pause(root: Control) -> void:
	pause_overlay = _overlay(root)
	var menu := _overlay_content(pause_overlay, 920.0)
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 2)
	menu.add_child(header)
	pause_map = UI.text(header, "", 18, UI.GOLD)
	pause_title = UI.text(header, "Partida en pausa", 53, UI.TEXT, true)
	UI.section_rule(menu, UI.GOLD)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	menu.add_child(columns)
	var actions := VBoxContainer.new()
	actions.custom_minimum_size.x = 320
	actions.add_theme_constant_override("separation", 10)
	columns.add_child(actions)
	resume_button = _menu_button(actions, "Continuar", _set_paused.bind(false), true)
	pause_class_button = _menu_button(actions, "Cambiar clase", func(): _open_classes(false))
	mode_return_button = _menu_button(actions, "Volver al menú principal", _request_return_to_menu)
	online_pause_note = UI.text(actions, "La partida sigue en curso.", 17, UI.GOLD)
	pause_loadout = VBoxContainer.new()
	pause_loadout.add_theme_constant_override("separation", 6)
	actions.add_child(pause_loadout)
	UI.section_rule(pause_loadout)
	applied_class_label = UI.text(pause_loadout, "", 17, UI.MUTED)
	queued_class_label = UI.text(pause_loadout, "", 18, UI.ACCENT)
	for label in [applied_class_label, queued_class_label]:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var settings := VBoxContainer.new()
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.add_theme_constant_override("separation", 12)
	columns.add_child(settings)
	UI.text(settings, "Ratón y sonido", 25, UI.TEXT, true)
	_add_option(settings, "Sensibilidad", "sensitivity", 0.05, "%.2f×")
	_add_option(settings, "Volumen", "volume", 5.0, "%.0f %%")
	UI.section_rule(settings)
	UI.text(settings, "Imagen e interfaz", 25, UI.TEXT, true)
	_add_option(settings, "Campo de visión", "fov", 1.0, "%.0f°")
	_add_option(settings, "Resolución 3D", "scale", 5.0, "%.0f %%")
	_add_option(settings, "Texto del HUD", "hud_text", 5.0, "%.0f %%")
	UI.text(settings, "F1 muestra los controles durante la partida.", 17, UI.MUTED)
	resume_button.focus_neighbor_right = resume_button.get_path_to(option_sliders.sensitivity[0])

	leave_overlay = _overlay(root)
	var confirmation := _overlay_content(leave_overlay, 560.0)
	UI.text(confirmation, "¿Abandonar la partida?", 39, UI.TEXT, true)
	UI.text(confirmation, "Volverás a Multijugador al abandonar la partida.", 18, UI.MUTED)
	stay_button = _menu_button(confirmation, "Seguir jugando", _cancel_leave, true)
	abandon_button = _menu_button(confirmation, "Abandonar partida", func():
		main.save_options()
		leave_overlay.hide()
		Online.leave_match("Saliste de la partida."))


func _request_return_to_menu() -> void:
	if not Net.dedicated:
		show_mode_menu()
	elif main.match_over:
		main.save_options()
		Online.leave_match("Saliste de la partida.")
	else:
		pause_overlay.hide()
		leave_overlay.show()
		stay_button.grab_focus()


func _cancel_leave() -> void:
	leave_overlay.hide()
	pause_overlay.show()
	mode_return_button.grab_focus()


func _overlay(root: Control) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.color = Color("#0e1714d9")
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(overlay)
	overlay.hide()
	return overlay


func _overlay_content(overlay: Control, width := 620.0) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = width
	frame.add_theme_stylebox_override("panel", UI.surface(UI.PANEL, UI.STROKE, 6, 32))
	center.add_child(frame)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 18)
	frame.add_child(menu)
	return menu


func _menu_button(menu: VBoxContainer, title: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 48.0
	button.add_theme_font_size_override("font_size", 20)
	UI.style_button(button, primary)
	button.pressed.connect(action)
	menu.add_child(button)
	return button


func _add_option(menu: VBoxContainer, title: String, key: String, step: float, value_format: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	menu.add_child(row)
	var caption := UI.text(row, title, 18, UI.MUTED)
	caption.custom_minimum_size.x = 165.0
	var slider := HSlider.new()
	var bounds: Vector2 = GameOptions.LIMITS[key]
	slider.min_value = bounds.x
	slider.max_value = bounds.y
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var value_label := UI.text(row, "", 18, UI.ACCENT)
	value_label.custom_minimum_size.x = 74.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	option_sliders[key] = [slider, value_label, value_format]
	slider.value_changed.connect(func(value: float):
		value_label.text = value_format % value
		main.apply_option(key, value))


func _build_offline_menu(root: Control) -> void:
	offline_overlay = _overlay(root)
	var menu := _overlay_content(offline_overlay)
	offline_title = UI.text(menu, "", 47, UI.TEXT, true)
	offline_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offline_subtitle = UI.text(menu, "", 19, UI.MUTED)
	offline_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_buttons = VBoxContainer.new()
	result_buttons.add_theme_constant_override("separation", 12)
	menu.add_child(result_buttons)
	checkpoint_button = _menu_button(result_buttons, "Desde el punto de control",
		func(): main.retry_checkpoint())
	retry_button = _menu_button(result_buttons, "Reiniciar misión", _retry_result, true)
	result_class_button = _menu_button(result_buttons, "Cambiar clase", func(): _open_classes(false))
	_menu_button(result_buttons, "Volver al menú principal", show_mode_menu)


func open_online_menu() -> void:
	front_menu.hide()
	online_menu.open()


func show_mode_menu() -> void:
	var return_from_settings := front_settings
	if pause_overlay.visible or leave_overlay.visible:
		main.save_options()
	front_settings = false
	pause_overlay.hide()
	leave_overlay.hide()
	offline_overlay.hide()
	help_open = false
	main.prepare_front_menu()
	hud_root.hide()
	front_menu.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if return_from_settings:
		front_menu.settings_button.grab_focus()
	else:
		front_menu.online_button.grab_focus()


func _open_front_settings() -> void:
	front_settings = true
	front_menu.hide()
	_set_paused(true)


func _retry_result() -> void:
	if team_result:
		main.start_team_match(main.team_match.zone != null, main.team_match.difficulty,
			main.map_id, main.team_match.free_for_all)
	else:
		main.restart_operation()


func show_team_result(title: String, summary: String) -> void:
	show_operation_result(true, title, summary, false)
	team_result = true
	retry_button.text = "Jugar otra partida"


func show_operation_result(won: bool, title: String, summary: String, checkpoint: bool) -> void:
	front_menu.hide()
	team_result = false
	retry_button.text = "Reiniciar misión"
	result_buttons.show()
	checkpoint_button.visible = checkpoint and not won
	UI.style_button(checkpoint_button, true)
	UI.style_button(retry_button, not checkpoint_button.visible)
	result_class_button.visible = not won
	offline_title.text = title
	offline_subtitle.text = summary
	hud_root.hide()
	offline_overlay.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if checkpoint_button.visible:
		checkpoint_button.grab_focus()
	else:
		retry_button.grab_focus()


func close_offline_menu() -> void:
	front_menu.hide()
	offline_overlay.hide()
	hud_root.show()
	_set_paused(false)


func _set_paused(paused: bool) -> void:
	if not paused and front_settings:
		show_mode_menu()
		return
	if pause_overlay.visible and not paused:
		main.save_options()
	get_tree().paused = paused and not Net.online
	pause_overlay.visible = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		if player != null:
			player.cancel_grenade()
		_refresh_pause()
		resume_button.grab_focus()


func _refresh_pause() -> void:
	var in_match := not front_settings
	var has_local_classes: bool = in_match and player != null and (not Net.online or
		(Net.dedicated and main.online_round.started and not main.match_over))
	pause_map.visible = in_match and main != null
	if pause_map.visible:
		pause_map.text = main.TEAM_MAPS.get(main.map_id, "Campo de tiro" if main.map_id == main.RANGE_MAP else "Instalación")
	pause_title.text = "Partida en pausa" if in_match and not Net.online else "Ajustes"
	mode_return_button.visible = in_match and (not Net.online or Net.dedicated)
	mode_return_button.text = "Volver a Multijugador" if Net.dedicated else "Volver al menú principal"
	online_pause_note.visible = in_match and Net.online and not main.match_over
	pause_class_button.visible = has_local_classes
	pause_loadout.visible = has_local_classes
	resume_button.text = "Continuar" if in_match else "Volver al menú"
	if has_local_classes:
		applied_class_label.text = "En uso · " + main.classes.slot_name(player.applied_class_slot)
		var selected: int = main.online_round.selected_next if Net.dedicated else main.classes.selected
		var pending: bool = selected != player.applied_class_slot
		queued_class_label.text = "Próxima vida · " + main.classes.slot_name(selected) if pending else "Próxima vida · Misma clase"


func _open_classes(editing: bool) -> void:
	class_return_screen = front_menu if front_menu.visible else (offline_overlay if offline_overlay.visible else null)
	if online_menu.visible:
		class_return_screen = online_menu
	if pause_overlay.visible:
		class_return_screen = pause_overlay
	if class_return_screen != null:
		class_return_screen.hide()
	class_previous_pause = get_tree().paused
	class_previous_mouse = Input.mouse_mode
	class_selection_on_open = main.classes.selected
	get_tree().paused = not Net.online
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	class_menu.open(main.classes, editing, player.applied_class_slot if player != null else -1,
		Net.dedicated or class_return_screen == online_menu)


func _close_classes() -> void:
	class_menu.hide()
	if class_return_screen != null:
		class_return_screen.show()
		class_return_screen = null
	get_tree().paused = class_previous_pause
	Input.mouse_mode = class_previous_mouse
	if Net.dedicated and main.classes.selected != class_selection_on_open:
		main.online_round.request_local_class()
	if front_menu.visible:
		front_menu.duel_button.grab_focus()
	elif offline_overlay.visible:
		result_class_button.grab_focus()
	elif pause_overlay.visible:
		_refresh_pause()
		pause_class_button.grab_focus()
	elif online_menu.visible:
		online_menu.endpoint.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if class_menu.visible:
		if event.is_action_pressed("pause"):
			_close_classes()
			get_viewport().set_input_as_handled()
		return
	if (not Net.online or Net.dedicated) and player != null and not player.alive and not pause_overlay.visible \
		and not front_menu.visible and not leave_overlay.visible and (not offline_overlay.visible or result_class_button.visible) \
		and event is InputEventKey and event.pressed \
		and not event.echo and event.physical_keycode == KEY_C:
		_open_classes(false)
		get_viewport().set_input_as_handled()
		return
	if main == null or main.shot_path != "" or front_menu.visible or online_menu.visible:
		return
	if event.is_action_pressed("pause"):
		if leave_overlay.visible:
			_cancel_leave()
		elif offline_overlay.visible:
			show_mode_menu()
		else:
			_set_paused(not pause_overlay.visible)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		if not (pause_overlay.visible or leave_overlay.visible or offline_overlay.visible):
			help_open = not help_open
			get_viewport().set_input_as_handled()
	elif Net.online and not leave_overlay.visible and not pause_overlay.visible and event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Marcador de TAB: fondo translúcido, cabecera y 8 filas fijas que se rellenan.
func _build_board(root: Control) -> void:
	board_root = Control.new()
	board_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_root.visible = false
	root.add_child(board_root)

	var bg := ColorRect.new()
	bg.color = UI.PANEL
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.name = "BG"
	board_root.add_child(bg)

	board_title = _label(board_root, 29, UI.GOLD)
	UI.set_display_font(board_title)
	board_title.text = "MARCADOR"
	board_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_title.name = "Title"

	var head_row := HBoxContainer.new()
	head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_theme_constant_override("separation", 0)
	head_row.name = "Head"
	board_root.add_child(head_row)
	var widths: Array = [170, 76, 88, 85, 290] if Net.dedicated else COL_W
	for j in widths.size():
		var l := _label(head_row, 17 if Net.dedicated else 15, UI.MUTED)
		l.text = ["JUGADOR", "BAJAS", "MUERTES", "PING", "      EQUIPO ACTIVO"][j]
		l.custom_minimum_size = Vector2(widths[j], 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if j in [0, 4] \
			else HORIZONTAL_ALIGNMENT_RIGHT

	for i in Net.DEDICATED_CAPACITY:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 0)
		board_root.add_child(row)
		var cells: Array = []
		for j in widths.size():
			var l := _label(row, 16 if j == 4 else 20, Color(0.92, 0.93, 0.95))
			l.custom_minimum_size = Vector2(widths[j], 26)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if j in [0, 4] \
				else HORIZONTAL_ALIGNMENT_RIGHT
			if j == 4:
				l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cells.append(l)
		board_rows.append({ "row": row, "cells": cells })

	# el final de partida sustituye al título del marcador: así no se pisan
	end_label = _label(root, 38, Color(1.0, 0.5, 0.22))
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.visible = false

	end_sub = _label(root, 19, Color(0.85, 0.85, 0.85))
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_sub.visible = false


func bind(p) -> void:
	player = p
	player.damaged.connect(_on_damaged)
	# el jugador reemite las señales del arma activa: sobreviven al cambio de ranura
	player.hit_confirmed.connect(_on_hit)
	player.weapon_changed.connect(_on_weapon_changed)
	weapon_label.text = player.weapon.display_name()
	for key in option_sliders:
		var item: Array = option_sliders[key]
		var value: float = main.options.values[key]
		item[0].set_value_no_signal(value)
		item[1].text = item[2] % value
	set_text_scale(main.options.values.hud_text / 100.0)
	set_minimap_level(main.level, main.offline_spawn)


func set_minimap_level(level: Node3D, spawn: Vector3) -> void:
	minimap.set_level(level, spawn)


func mark_enemy_shot(position: Vector3, source_id: int, duration := -1.0) -> void:
	if duration < 0.0:
		duration = player.bonus_modifiers.shot_notice if is_instance_valid(player) else Minimap.SHOT_LIFETIME
	minimap.mark_shot(source_id, position, duration)


func _update_minimap(delta: float) -> void:
	var remaining: float = main.uav_remaining(player.net_id)
	var visible_enemies := PackedVector3Array()
	if remaining > 0.0:
		for id in main.peers:
			var peer = main.peers[id]
			if id != player.net_id and is_instance_valid(peer) and peer.alive:
				var offset: Vector3 = peer.global_position - player.global_position
				if Vector2(offset.x, offset.z).length() <= Minimap.UAV_RANGE:
					visible_enemies.append(peer.global_position)
	minimap.update_display(delta, player.global_position, player.rotation.y, remaining, visible_enemies)


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color("#0d1714be"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _panel(parent: Control) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UI.surface(Color("#172320ef"), UI.STROKE))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	parent.move_child(panel, 1)
	return panel


func set_text_scale(amount: float) -> void:
	hud_text_scale = amount
	for entry in [[health_cap, 19], [health_num, 51], [stamina_label, 15], [weapon_label, 19],
			[ammo_cap, 19], [ammo_num, 53], [magazine_size, 22], [wave_label, 27],
			[score_label, 20], [hint_label, 18], [net_label, 18], [death_sub, 20], [end_sub, 19]]:
		entry[0].add_theme_font_size_override("font_size", roundi(entry[1] * amount))
	team_hud.set_text_scale(amount)
	minimap.set_text_scale(amount)
	_layout()


func _position_help() -> void:
	var vp := get_viewport().get_visible_rect().size
	hint_panel.position = Vector2((vp.x - hint_panel.size.x) * 0.5, vp.y - hint_panel.size.y - 18)


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var w := vp.x
	var h := vp.y

	var scale := hud_text_scale
	var card_top := h - 42 - 120 * scale
	var health_origin := Vector2(32, card_top)
	health_panel.position = health_origin
	health_panel.size = Vector2(200, 120) * scale
	health_cap.position = health_origin + Vector2(18, 11) * scale
	health_cap.size = Vector2(164, 26) * scale
	health_num.position = health_origin + Vector2(18, 30) * scale
	health_num.size = Vector2(164, 66) * scale
	hp_bar_bg.position = health_origin + Vector2(18, 102) * scale
	hp_bar_bg.size = Vector2(HEALTH_WIDTH, 5) * scale
	hp_bar.position = hp_bar_bg.position
	hp_bar.size = hp_bar_bg.size

	stamina_label.position = health_origin + Vector2(18, 113) * scale
	stamina_label.size = Vector2(165, 20) * scale
	stamina_track.position = health_origin + Vector2(18, 137) * scale
	stamina_track.size = Vector2(HEALTH_WIDTH, 4) * scale
	stamina_bar.position = stamina_track.position
	stamina_bar.size = stamina_track.size

	var ammo_origin := Vector2(w - 32 - 235 * scale, card_top)
	ammo_panel.position = ammo_origin
	ammo_panel.size = Vector2(235, 120) * scale
	weapon_label.position = ammo_origin + Vector2(15, 8) * scale
	weapon_label.size = Vector2(203, 25) * scale
	ammo_cap.position = ammo_origin + Vector2(15, 87) * scale
	ammo_cap.size = Vector2(203, 25) * scale
	ammo_num.position = ammo_origin + Vector2(15, 25) * scale
	ammo_num.size = Vector2(145, 63) * scale
	magazine_size.position = ammo_origin + Vector2(165, 58) * scale
	magazine_size.size = Vector2(53, 28) * scale
	reload_bar.position = ammo_origin + Vector2(16, 113) * scale
	reload_bar.size = Vector2(202, 3) * scale

	var context_width := minf(w - 500.0, 760.0 * scale)
	var context_left := (w - context_width) * 0.5
	top_panel.position = Vector2(context_left, 24)
	top_panel.size = Vector2(context_width, 84 * scale)
	minimap.position = Vector2(32, 48)
	wave_label.position = Vector2(context_left, 24 + 6 * scale)
	wave_label.size = Vector2(context_width, 38 * scale)
	score_label.position = Vector2(context_left + 14, 24 + 44 * scale)
	score_label.size = Vector2(context_width - 28, 32 * scale)
	score_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


	announce_label.position = Vector2(w * 0.5 - 450, h * 0.24)
	announce_label.size = Vector2(900, 90)

	death_label.position = Vector2(w * 0.5 - 450, h * 0.36)
	death_label.size = Vector2(900, 100)
	death_sub.position = Vector2(w * 0.5 - 450, h * 0.36 + 104)
	death_sub.size = Vector2(900, 30)

	_position_help()

	var bw := 880.0 if Net.dedicated else 700.0
	var bh := 125.0 + 27 * clampi(online_count, 2, Net.DEDICATED_CAPACITY) if Net.dedicated else 404.0
	board_root.position = Vector2(w * 0.5 - bw * 0.5, h * 0.5 - bh * 0.5)
	board_root.size = Vector2(bw, bh)
	var bg: ColorRect = board_root.get_node("BG")
	bg.position = Vector2.ZERO
	bg.size = Vector2(bw, bh)
	board_title.position = Vector2(0, 18)
	board_title.size = Vector2(bw, 34)
	var head: HBoxContainer = board_root.get_node("Head")
	var gutter := 12.0 if Net.dedicated else 40.0
	head.position = Vector2(gutter, 80)
	head.size = Vector2(bw - gutter * 2.0, 22)
	for i in board_rows.size():
		var row: HBoxContainer = board_rows[i].row
		row.position = Vector2(gutter, 106 + i * 27 if Net.dedicated else 110 + i * 34)
		row.size = Vector2(bw - gutter * 2.0, 26 if Net.dedicated else 30)

	# van dentro de la franja del título del marcador (solo se ven al acabar)
	end_label.position = board_root.position + Vector2(0, 2)
	end_label.size = Vector2(bw, 44)
	end_sub.position = board_root.position + Vector2(0, 46)
	end_sub.size = Vector2(bw, 24)

	net_label.position = Vector2(44, 2)
	net_label.size = Vector2(420, 26)

	score_line.position = Vector2(w * 0.5 - 400, 18)
	score_line.size = Vector2(800, 30)

	killfeed_box.position = Vector2(w - 520, 10)
	killfeed_box.size = Vector2(500, 200)

	crosshair.position = Vector2(w * 0.5 - 40, h * 0.5 - 40)
	interact_hint.position = Vector2(w * 0.5 - 290, h * 0.73)
	interact_hint.size = Vector2(580, 36)


func _process(delta: float) -> void:
	if player == null or get_tree().paused:
		return

	scope_overlay.visible = player.scope_active()
	if scope_overlay.visible and scope_style != player.weapon.data.scope_style:
		scope_style = player.weapon.data.scope_style
		scope_overlay.material.set_shader_parameter("sight_style", scope_style)

	var hp := clampf(player.health, 0.0, player.MAX_HEALTH)
	health_num.text = str(int(round(hp)))
	hp_bar.size.x = hp_bar_bg.size.x * (hp / player.MAX_HEALTH)
	hp_bar.color = UI.ACCENT if hp > 35.0 else UI.DANGER

	var show_stamina: bool = player.alive and (player.stamina < 0.999 or player.sprinting or player.sprint_exhausted)
	stamina_label.visible = show_stamina
	stamina_track.visible = show_stamina
	stamina_bar.visible = show_stamina
	if show_stamina:
		health_panel.size.y = 150.0 * hud_text_scale
		stamina_label.text = "SUELTA SHIFT" if player.sprint_exhausted and player.stamina >= player.sprint_restart_threshold() else "RESISTENCIA"
		stamina_bar.size.x = stamina_track.size.x * player.stamina
		stamina_bar.color = UI.DANGER if player.sprint_exhausted else UI.GOLD
	else:
		health_panel.size.y = 120.0 * hud_text_scale

	var w = player.weapon
	if w != null:
		reload_bar.visible = player.alive and w.reloading
		ammo_cap.text = "RECARGANDO" if reload_bar.visible else "MUNICIÓN"
		if (not Net.online or Net.dedicated) and not reload_bar.visible:
			var grenade_name := "FRAG" if player.grenade_kind == 0 else "ATURD."
			var grenade_key := "G/H" if player.bonus_modifiers.short_throw_speed > 0.0 else "G"
			ammo_cap.text = "%s · %s ×%d" % [grenade_key, grenade_name, player.grenade_count]
		if reload_bar.visible:
			reload_bar.value = w.reload_progress()
		ammo_num.text = "—" if w.data.melee else str(w.ammo)
		magazine_size.text = "" if w.data.melee else "/ %d" % w.data.mag
		ammo_num.size.x = (203.0 if w.data.melee else 145.0) * hud_text_scale
		var low_ammo := mini(5, maxi(1, floori(w.data.mag * 0.2)))
		ammo_num.add_theme_color_override("font_color",
			UI.DANGER if not w.data.melee and w.ammo <= low_ammo else UI.TEXT)

	var local_team: bool = main != null and main.team_match != null and main.team_match.active
	var tab := force_board or Input.is_action_pressed("scoreboard")
	var dedicated_round: bool = Net.dedicated and main != null and main.online_round != null
	if dedicated_round:
		team_hud.update_online(main.online_round, player.camera, tab or main.match_over)
	else:
		team_hud.update_match(main.team_match if main != null else null, tab, delta)
	wave_label.visible = not local_team and not Net.online
	score_label.visible = not local_team and not Net.online
	top_panel.visible = not local_team and not dedicated_round
	if dedicated_round:
		score_line.hide()
	var practicing: bool = main != null and main.practice != null and main.practice.active
	if local_team:
		interact_hint.hide()
	elif main != null:
		var operation = main.operation
		if practicing:
			wave_label.text = "CAMPO DE TIRO"
			score_label.text = main.practice.status()
			var comparison: String = main.practice.comparison_status()
			if not comparison.is_empty():
				score_label.text += "\n" + comparison
			interact_hint.hide()
		elif operation != null and operation.active:
			wave_label.text = "%s   %d/3" % [operation.title.to_upper(), operation.stage + 1]
			var next: String = operation.objectives[operation.stage]
			var count: int = main.alive_enemies
			score_label.text = "%s   ·   %d %s" % [next, count, "HOSTIL" if count == 1 else "HOSTILES"]
			interact_hint.visible = operation.can_interact and main.alive_enemies == 0
			interact_hint.text = "E   ·   " + operation.actions[operation.stage]
		elif main.exploring:
			wave_label.text = main.TOWN_NAME if main.map_id == main.TOWN_MAP else "EXPLORACIÓN"
			score_label.text = ""
			interact_hint.hide()
		else:
			wave_label.text = "OLEADA %d" % main.wave if main.wave > 0 else "PREPÁRATE"
			var remaining: int = main.alive_enemies + main.spawn_queue.size()
			score_label.text = "%d PUNTOS   ·   %d RESTANTES" % [main.score, remaining]
			interact_hint.hide()

	if top_panel.visible and score_label.visible:
		top_panel.size.y = maxf(84.0 * hud_text_scale, score_label.get_combined_minimum_size().y
			+ 52.0 * hud_text_scale)
	# el ping se refresca 4 veces por segundo: no hace falta más y así no
	# reconstruimos el texto en cada frame.
	if Net.online:
		net_refresh_t -= delta
		if net_refresh_t <= 0.0:
			net_refresh_t = 0.25
			_refresh_net_label()
	var show_board: bool = Net.online and (force_board
		or Input.is_action_pressed("scoreboard")
		or (main != null and main.match_over))
	if show_board != board_root.visible:
		board_root.visible = show_board
	if show_board:
		_refresh_board()

	var over: bool = main != null and main.match_over
	end_label.visible = over
	end_sub.visible = over
	# al acabar, el ganador ocupa la cabecera del marcador
	board_title.visible = not over
	if over:
		end_label.text = main.online_round.result_text() if Net.dedicated else "GANA J%d" % main.match_winner
		var action := "Regreso a Multijugador" if Net.dedicated else "Reinicio"
		end_sub.text = "%s en %d s" % [action, ceili(maxf(main.match_end_t, 0.0))]

	hit_alpha = move_toward(hit_alpha, 0.0, delta * 5.0)
	damage_alpha = move_toward(damage_alpha, 0.0, delta * 2.2)
	damage_rect.color.a = damage_alpha
	for i in range(damage_sources.size() - 1, -1, -1):
		damage_sources[i].life -= delta
		if damage_sources[i].life <= 0.0:
			damage_sources.remove_at(i)

	# el aviso grande se oculta con el marcador: si no, se pisa con el título
	announce_label.visible = not show_board
	if announce_t > 0.0:
		announce_t -= delta
		announce_label.modulate.a = clampf(announce_t * 1.5, 0.0, 1.0)

	death_label.visible = not player.alive
	death_sub.visible = not player.alive
	if death_sub.visible and main != null:
		var seconds: float = main.team_match.members[0].respawn_in if local_team else main.respawn_timer
		death_sub.text = "Reaparición en %d s" % maxi(1, ceili(seconds))
		if not Net.online or Net.dedicated:
			death_sub.text += "   ·   C Cambiar clase"
			var next_class: int = main.online_round.selected_next if dedicated_round else main.classes.selected
			if next_class != player.applied_class_slot:
				death_sub.text += "   ·   Próxima clase: " + main.classes.slot_name(next_class)

	var armory_open: bool = practicing and is_instance_valid(main.practice.compare_layer)
	hint_panel.visible = player.alive and not (show_board or tab or over or pause_overlay.visible
		or leave_overlay.visible or class_menu.visible or armory_open) and (main == null or main.shot_path.is_empty())
	if hint_panel.visible:
		_update_help(practicing, local_team or Net.online)

	crosshair.queue_redraw()

	_update_minimap(delta)


func _update_help(practicing: bool, team_game: bool) -> void:
	var message := "F1 Controles"
	var width := 205.0
	if help_open:
		var weapons := "1–4 / Q Cambiar arma" if Net.online and not Net.dedicated else "1–0, -, =, V, N, J / Q Cambiar arma"
		if not player.class_slots.is_empty():
			weapons = "1–%d / Q Cambiar arma" % player.class_slots.size()
		var pause := "Esc Ajustes" if Net.online else "Esc Pausa"
		var grenade := " · G Granada" if Net.dedicated or not Net.online else ""
		message = "WASD Moverse · Shift Correr · Espacio Saltar\nClic izq. Disparar · Clic der. Apuntar · R Recargar\n%s\n%s%s" % [weapons, pause, grenade]
		if team_game:
			message += " · Tab Marcador"
		if practicing:
			message += "\n" + main.practice.short_controls()
		message += "\nMinimapa · Flecha Tú · Rombo Disparo\nCuadro UAV · Círculo Impacto · F1 Cerrar controles"
		width = 835.0
	elif practicing:
		message = main.practice.short_controls() + "  ·  F1 Controles"
		width = 835.0
	var font_size := hint_label.get_theme_font_size("font_size")
	var max_width := get_viewport().get_visible_rect().size.x - 2.0 * (ammo_panel.size.x + 52.0)
	width = minf(width, max_width)
	if message == hint_label.text and hint_panel.size.x == width and font_size == help_font_size:
		return
	help_font_size = font_size
	hint_label.text = message
	hint_label.position = Vector2(14, 8)
	hint_label.size.x = width - 28.0
	var text_height := hint_label.get_line_count() * (
		hint_label.get_line_height() + hint_label.get_theme_constant("line_spacing"))
	hint_label.size.y = text_height
	hint_panel.size = Vector2(width, text_height + 16.0)
	_position_help()


func _on_damaged(amount: float, source: Vector3) -> void:
	damage_alpha = clampf(damage_alpha + 0.12 + amount * 0.005, 0.0, 0.48)
	if source.is_finite():
		if damage_sources.size() >= 3:
			damage_sources.pop_front()
		damage_sources.append({"position": source, "life": 0.82})


func clear_damage() -> void:
	damage_sources.clear()
	damage_alpha = 0.0
	hit_alpha = 0.0
	damage_rect.color.a = 0.0
	announce_t = 0.0
	announce_label.modulate.a = 0.0
	interact_hint.hide()
	death_label.hide()
	death_sub.hide()


func reset_round_ui(_duel: bool) -> void:
	for item in killfeed_box.get_children():
		killfeed_box.remove_child(item)
		item.queue_free()
	help_open = false



func _on_hit(headshot: bool) -> void:
	hit_alpha = 1.0
	hit_headshot = headshot
	Sfx.play("headshot" if headshot else "hit", -11.0,
		randf_range(1.6, 1.75) if headshot else randf_range(0.96, 1.06))


func _on_weapon_changed(_index: int) -> void:
	weapon_label.text = player.weapon.display_name()


func announce(text: String, duration := 2.4) -> void:
	announce_label.text = text
	announce_t = duration
	announce_label.modulate.a = 1.0


## Marcador de TAB / final de partida. Ordena por bajas y usa los datos del host.
func _refresh_board() -> void:
	var data: Dictionary = main.board if main != null else {}
	var ids: Array = data.keys()
	var free_for_all: bool = Net.dedicated and main.online_round.is_free_for_all()
	ids.sort_custom(func(a, b):
		var ea: Dictionary = data[a]
		var eb: Dictionary = data[b]
		if not free_for_all and ea.get("team", -1) != eb.get("team", -1):
			return int(ea.team) < int(eb.team)
		if int(ea.get("k", 0)) != int(eb.get("k", 0)):
			return int(ea.get("k", 0)) > int(eb.get("k", 0))
		if int(ea.get("d", 0)) != int(eb.get("d", 0)):
			return int(ea.get("d", 0)) < int(eb.get("d", 0))
		return int(a) < int(b))
	for i in board_rows.size():
		var row: HBoxContainer = board_rows[i].row
		var cells: Array = board_rows[i].cells
		if i >= ids.size():
			row.visible = false
			continue
		row.visible = true
		var id := int(ids[i])
		var e: Dictionary = data[ids[i]]
		var ms := int(e.get("ms", 0))
		var ping := "—"
		if id == 1 and Net.is_host:
			ping = "HOST"
		elif ms > 0:
			ping = "%d ms" % ms
		var prefix: String = ["ALFA", "BRAVO"][int(e.team)] + " · " if not free_for_all and e.has("team") else ""
		var mine: bool = player != null and id == player.net_id
		var player_name := "Tú" if mine else "J%d" % (id % 10000 if Net.dedicated else id)
		if free_for_all and not mine:
			player_name = main.online_round.participant_name(id)
		cells[0].text = prefix + player_name
		cells[1].text = str(int(e.get("k", 0)))
		cells[2].text = str(int(e.get("d", 0)))
		cells[3].text = ping
		if Net.dedicated:
			cells[4].text = "      " + main.online_round.equipment_text(id)
		var col := Color(1.0, 0.85, 0.4) if mine else Color(0.92, 0.93, 0.95)
		for c in cells:
			c.add_theme_color_override("font_color", col)


## Modo online: oculta el marcador de oleadas y muestra el número de jugadores.
func set_online(count: int) -> void:
	if online_count != count:
		online_count = count
		_layout()
	wave_label.visible = false
	score_label.visible = false
	net_label.visible = true
	score_line.visible = true
	_refresh_net_label()


func _refresh_net_label() -> void:
	var conn := "HOST"
	if not Net.is_host:
		var ms := Net.rtt_ms()
		conn = "%d ms" % ms if ms > 0 else "…"
	net_label.text = "ONLINE  ·  %d %s  ·  %s" % [
		online_count, "JUGADOR" if online_count == 1 else "JUGADORES", conn]


func set_score(text: String) -> void:
	score_line.text = text


## Últimas bajas, arriba a la derecha. Se desvanecen solas.
func team_feed(killer: String, victim: String, team: int) -> void:
	while killfeed_box.get_child_count() >= 5:
		var old := killfeed_box.get_child(0)
		killfeed_box.remove_child(old)
		old.queue_free()
	var label := _label(killfeed_box, 18, TeamHud.COLORS[team] if team >= 0 else UI.TEXT)
	label.text = "%s   ›   %s" % [killer, victim]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var tween := label.create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.35)
	tween.tween_callback(label.queue_free)


func killfeed(killer: int, victim: int) -> void:
	var l := _label(killfeed_box, 20, Color(0.88, 0.92, 0.96))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if Net.dedicated and main.online_round.is_free_for_all():
		l.text = "%s   ▸   %s" % [main.online_round.participant_name(killer),
			main.online_round.participant_name(victim)]
	else:
		l.text = "J%d   ▸   J%d" % [killer, victim]
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	var tw := l.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.tween_callback(l.queue_free)


func render_crosshair(ci: Control) -> void:
	if player == null or player.weapon == null or not player.alive:
		return
	var c := Vector2(40, 40)
	for hit in damage_sources:
		var world_dir: Vector3 = hit.position - player.global_position
		var local_dir: Vector3 = player.global_basis.inverse() * world_dir
		if Vector2(local_dir.x, local_dir.z).length_squared() < 0.01:
			continue
		var angle := Vector2(local_dir.x, local_dir.z).angle()
		var opacity := minf(hit.life * 2.0, 1.0)
		ci.draw_arc(c, 113.0, angle - 0.24, angle + 0.24, 14, Color(0.10, 0.02, 0.01, opacity), 12.0, true)
		ci.draw_arc(c, 113.0, angle - 0.23, angle + 0.23, 14, Color(1.0, 0.23, 0.13, opacity), 6.0, true)
	var ads: float = player.ads
	if ads < 0.999 and not player.weapon.reloading and not player.grenade_busy() and not player.scope_active():
		if player.weapon.data.melee:
			ci.draw_circle(c, 2.0, Color(1, 1, 1, 0.80))
		else:
			var gap := clampf(4.0 + player.weapon.get_spread() * 850.0, 4.0, 26.0)
			var ln := 7.0
			var col := Color(1, 1, 1, 0.85 * (1.0 - ads))

			ci.draw_line(c + Vector2(-gap - ln, 0), c + Vector2(-gap, 0), col, 2.0)
			ci.draw_line(c + Vector2(gap, 0), c + Vector2(gap + ln, 0), col, 2.0)
			ci.draw_line(c + Vector2(0, -gap - ln), c + Vector2(0, -gap), col, 2.0)
			ci.draw_line(c + Vector2(0, gap), c + Vector2(0, gap + ln), col, 2.0)
			ci.draw_circle(c, 1.4, Color(1, 1, 1, 0.7 * (1.0 - ads)))

	if hit_alpha > 0.01:
		var hc := Color(1.0, 0.35, 0.2, hit_alpha) if hit_headshot else Color(1.0, 0.92, 0.45, hit_alpha)
		ci.draw_line(c + Vector2(-15, -15), c + Vector2(-6, -6), hc, 2.5)
		ci.draw_line(c + Vector2(15, -15), c + Vector2(6, -6), hc, 2.5)
		ci.draw_line(c + Vector2(-15, 15), c + Vector2(-6, 6), hc, 2.5)
		ci.draw_line(c + Vector2(15, 15), c + Vector2(6, 6), hc, 2.5)
