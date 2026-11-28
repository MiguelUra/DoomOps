extends CanvasLayer
## HUD minimalista: vida, munición, oleada, score, crosshair dinámico,
## hitmarker, flash de daño y pantalla de muerte.

const GameOptions := preload("res://scripts/game_options.gd")
const MainMenu := preload("res://scripts/main_menu.gd")
const TeamHud := preload("res://scripts/team_hud.gd")
const HEALTH_WIDTH := 163.0

var player
var main
var hud_root: Control

class Crosshair extends Control:
	var hud

	func _draw() -> void:
		if hud != null:
			hud.render_crosshair(self)


## Radar del UAV. Solo se dibuja mientras el jugador local tiene la racha activa.
class Radar extends Control:
	var hud

	func _draw() -> void:
		if hud != null:
			hud.render_radar(self)

var health_num: Label
var health_cap: Label
var hp_bar_bg: ColorRect
var hp_bar: ColorRect
var stamina_bar: ColorRect
var stamina_track: ColorRect
var stamina_label: Label
var ammo_num: Label
var ammo_cap: Label
var reload_bar: ProgressBar
var pause_overlay: ColorRect
var resume_button: Button
var mode_return_button: Button
var option_sliders := {}
var offline_overlay: ColorRect
var front_menu: MainMenu
var class_menu := preload("res://scripts/class_menu.gd").new()
var class_previous_pause := false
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
var default_hints := ""
var net_label: Label
var score_line: Label
var killfeed_box: VBoxContainer
var damage_rect: ColorRect
var health_panel: Panel
var ammo_panel: Panel
var top_panel: Panel
var crosshair: Control
var radar: Control
## Alcance del radar del UAV, en metros.
const RADAR_RANGE := 45.0

var hit_alpha := 0.0
var hit_headshot := false
var damage_alpha := 0.0
var damage_sources: Array[Dictionary] = []
var announce_t := 0.0
var hint_t := 11.0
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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	hud_root = Control.new()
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

	health_cap = _label(root, 16, Color(0.75, 0.78, 0.82))
	health_cap.text = "VIDA"
	health_num = _label(root, 49, MainMenu.TEXT)
	health_num.text = "100"

	health_panel = _panel(root)

	hp_bar_bg = ColorRect.new()
	hp_bar_bg.color = Color(0.08, 0.08, 0.09, 0.85)
	hp_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hp_bar_bg)

	hp_bar = ColorRect.new()
	hp_bar.color = Color(0.85, 0.22, 0.12, 1.0)
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hp_bar)

	stamina_track = ColorRect.new()
	stamina_track.color = Color("#29343c")
	stamina_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stamina_track)
	stamina_bar = ColorRect.new()
	stamina_bar.color = Color("#ffc87d")
	stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stamina_bar)
	stamina_label = _label(root, 12, Color("#ffd79c"))
	stamina_label.text = "STAMINA"
	for node in [stamina_track, stamina_bar, stamina_label]:
		node.hide()

	weapon_label = _label(root, 15, Color(0.72, 0.75, 0.7))
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_label.text = "M4A1"

	ammo_cap = _label(root, 16, Color(0.75, 0.78, 0.82))
	ammo_cap.text = "MUNICIÓN"
	ammo_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_num = _label(root, 53, MainMenu.TEXT)
	ammo_num.text = "30"
	ammo_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	ammo_panel = _panel(root)

	reload_bar = ProgressBar.new()
	reload_bar.max_value = 1.0
	reload_bar.show_percentage = false
	reload_bar.add_theme_stylebox_override("background", MainMenu.surface(Color("#30434c"), Color.TRANSPARENT, 0))
	reload_bar.add_theme_stylebox_override("fill", MainMenu.surface(MainMenu.ACCENT, Color.TRANSPARENT, 0))
	reload_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reload_bar.hide()
	root.add_child(reload_bar)

	top_panel = _panel(root)

	wave_label = _label(root, 26, Color(0.95, 0.75, 0.4))
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label.text = "OLEADA 1"

	score_label = _label(root, 18, Color(0.7, 0.72, 0.75))
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.text = "SCORE 0"

	announce_label = _label(root, 64, Color(1.0, 0.45, 0.2))
	announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announce_label.modulate.a = 0.0

	death_label = _label(root, 78, Color(0.85, 0.1, 0.06))
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.text = "HAS MUERTO"
	death_label.visible = false

	death_sub = _label(root, 20, Color(0.8, 0.8, 0.8))
	death_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_sub.text = "reapareciendo…"
	death_sub.visible = false

	hint_label = _label(root, 16, Color(0.8, 0.82, 0.85))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.text = "WASD mover   ·   SHIFT correr   ·   CLIC IZQ disparar   ·   CLIC DER apuntar   ·   R recargar   ·   %s/Q armas   ·   ESPACIO saltar" % ("1–4" if Net.online else "1–0")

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

	# el radar va encima de los degradados pero debajo del marcador
	radar = Radar.new()
	radar.hud = self
	radar.size = Vector2(168, 168)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.visible = false
	root.add_child(radar)

	_build_board(root)
	interact_hint = _label(root, 23, Color("#ffd79a"))
	interact_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_hint.hide()
	team_hud = TeamHud.new()
	root.add_child(team_hud)
	team_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var overlays := Control.new()
	overlays.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlays)
	_build_pause(overlays)
	_build_offline_menu(overlays)
	front_menu = MainMenu.new()
	overlays.add_child(front_menu)
	front_menu.hide()
	front_menu.duel.connect(func(difficulty): main.start_team_match(false, difficulty))
	front_menu.rotating_zone.connect(func(difficulty): main.start_team_match(true, difficulty))
	front_menu.town_mission.connect(func(route): main.start_town_operation(route))
	front_menu.shooting_range.connect(func(): main.start_practice())
	front_menu.mission.connect(func(): main.select_offline_mode(true))
	front_menu.waves.connect(func(): main.select_offline_mode(false))
	front_menu.explore.connect(func(): main.select_offline_mode(false, main.TOWN_MAP, true))
	front_menu.settings.connect(_open_front_settings)
	front_menu.classes.connect(func(): _open_classes(true))
	overlays.add_child(class_menu)
	class_menu.closed.connect(_close_classes)

	get_viewport().size_changed.connect(_layout)
	_layout()


func _build_pause(root: Control) -> void:
	pause_overlay = _overlay(root)
	var menu := _overlay_content(pause_overlay)
	var title := _label(menu, 46, Color("#f4d294"))
	title.text = "En pausa"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_add_option(menu, "Sensibilidad", "sensitivity", 0.05, "%.2f×")
	_add_option(menu, "Volumen", "volume", 5.0, "%.0f %%")
	_add_option(menu, "Campo de visión", "fov", 1.0, "%.0f°")
	_add_option(menu, "Escala 3D", "scale", 5.0, "%.0f %%")
	resume_button = _menu_button(menu, "Continuar", _set_paused.bind(false))
	mode_return_button = _menu_button(menu, "Elegir modo", show_mode_menu)


func _overlay(root: Control) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.color = Color("#0d151ded")
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(overlay)
	overlay.hide()
	return overlay


func _overlay_content(overlay: Control) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 470.0
	menu.add_theme_constant_override("separation", 17)
	center.add_child(menu)
	return menu


func _menu_button(menu: VBoxContainer, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 52.0
	button.add_theme_font_size_override("font_size", 23)
	MainMenu.style_button(button)
	button.pressed.connect(action)
	menu.add_child(button)
	return button


func _add_option(menu: VBoxContainer, title: String, key: String, step: float, value_format: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	menu.add_child(row)
	var caption := _label(row, 20, Color("#d8dce5"))
	caption.text = title
	caption.custom_minimum_size.x = 165.0
	var slider := HSlider.new()
	var bounds: Vector2 = GameOptions.LIMITS[key]
	slider.min_value = bounds.x
	slider.max_value = bounds.y
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var value_label := _label(row, 19, Color("#ffc67d"))
	value_label.custom_minimum_size.x = 74.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	option_sliders[key] = [slider, value_label, value_format]
	slider.value_changed.connect(func(value: float):
		value_label.text = value_format % value
		main.apply_option(key, value))


func _build_offline_menu(root: Control) -> void:
	offline_overlay = _overlay(root)
	var menu := _overlay_content(offline_overlay)
	offline_title = _label(menu, 52, Color("#f4d294"))
	offline_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offline_subtitle = _label(menu, 20, Color("#c3c8d1"))
	offline_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_buttons = VBoxContainer.new()
	result_buttons.add_theme_constant_override("separation", 12)
	menu.add_child(result_buttons)
	checkpoint_button = _menu_button(result_buttons, "Desde el punto de control",
		func(): main.retry_checkpoint())
	retry_button = _menu_button(result_buttons, "Reiniciar misión", _retry_result)
	result_class_button = _menu_button(result_buttons, "Cambiar clase", func(): _open_classes(false))
	_menu_button(result_buttons, "Elegir modo", show_mode_menu)


func show_mode_menu() -> void:
	if pause_overlay.visible:
		main.save_options()
	front_settings = false
	pause_overlay.hide()
	offline_overlay.hide()
	main.prepare_front_menu()
	hud_root.hide()
	front_menu.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	front_menu.duel_button.grab_focus()


func _open_front_settings() -> void:
	front_settings = true
	front_menu.hide()
	_set_paused(true)


func _retry_result() -> void:
	if team_result:
		main.start_team_match(main.team_match.zone != null, main.team_match.difficulty)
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
		mode_return_button.visible = not Net.online and not front_settings
		resume_button.text = "Volver al menú" if front_settings else "Continuar"
		resume_button.grab_focus()


func _open_classes(editing: bool) -> void:
	class_return_screen = front_menu if front_menu.visible else (offline_overlay if offline_overlay.visible else null)
	if class_return_screen != null:
		class_return_screen.hide()
	class_previous_pause = get_tree().paused
	class_previous_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	class_menu.open(main.classes, editing)


func _close_classes() -> void:
	class_menu.hide()
	if class_return_screen != null:
		class_return_screen.show()
		class_return_screen = null
	get_tree().paused = class_previous_pause
	Input.mouse_mode = class_previous_mouse
	if front_menu.visible:
		front_menu.duel_button.grab_focus()
	elif offline_overlay.visible:
		result_class_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if class_menu.visible:
		if event.is_action_pressed("pause"):
			_close_classes()
			get_viewport().set_input_as_handled()
		return
	if not Net.online and player != null and not player.alive and not pause_overlay.visible \
		and not front_menu.visible and (not offline_overlay.visible or result_class_button.visible) \
		and event is InputEventKey and event.pressed \
		and not event.echo and event.physical_keycode == KEY_C:
		_open_classes(false)
		get_viewport().set_input_as_handled()
		return
	if main == null or main.shot_path != "" or offline_overlay.visible or front_menu.visible:
		return
	if event.is_action_pressed("pause"):
		_set_paused(not pause_overlay.visible)
		get_viewport().set_input_as_handled()
	elif Net.online and not pause_overlay.visible and event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Marcador de TAB: fondo translúcido, cabecera y 8 filas fijas que se rellenan.
func _build_board(root: Control) -> void:
	board_root = Control.new()
	board_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_root.visible = false
	root.add_child(board_root)

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.04, 0.82)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.name = "BG"
	board_root.add_child(bg)

	board_title = _label(board_root, 26, Color(0.95, 0.8, 0.45))
	board_title.text = "MARCADOR"
	board_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_title.name = "Title"

	var head_row := HBoxContainer.new()
	head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.name = "Head"
	board_root.add_child(head_row)
	for j in 4:
		var l := _label(head_row, 15, Color(0.6, 0.62, 0.66))
		l.text = ["JUGADOR", "BAJAS", "MUERTES", "PING"][j]
		l.custom_minimum_size = Vector2(COL_W[j], 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if j == 0 \
			else HORIZONTAL_ALIGNMENT_RIGHT

	for i in 8:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 0)
		board_root.add_child(row)
		var cells: Array = []
		for j in 4:
			var l := _label(row, 20, Color(0.92, 0.93, 0.95))
			l.custom_minimum_size = Vector2(COL_W[j], 26)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if j == 0 \
				else HORIZONTAL_ALIGNMENT_RIGHT
			cells.append(l)
		board_rows.append({ "row": row, "cells": cells })

	# el final de partida sustituye al título del marcador: así no se pisan
	end_label = _label(root, 38, Color(1.0, 0.5, 0.22))
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.visible = false

	end_sub = _label(root, 19, Color(0.85, 0.85, 0.85))
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_sub.visible = false


func bind(p, m) -> void:
	player = p
	main = m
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
	hint_label.text += "   ·   ESC ajustes" if Net.online else "   ·   ESC pausa"
	default_hints = hint_label.text


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _panel(parent: Control) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", MainMenu.surface(Color("#101921e5"), Color("#415664")))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	parent.move_child(panel, 1)
	return panel


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var w := vp.x
	var h := vp.y

	health_panel.position = Vector2(36, h - 151)
	health_panel.size = Vector2(200, 107)
	health_cap.position = Vector2(54, h - 141)
	health_cap.size = Vector2(161, 23)
	health_num.position = Vector2(54, h - 125)
	health_num.size = Vector2(165, 61)
	hp_bar_bg.position = Vector2(54, h - 60)
	hp_bar_bg.size = Vector2(HEALTH_WIDTH, 5)
	hp_bar.position = hp_bar_bg.position
	hp_bar.size = hp_bar_bg.size

	stamina_label.position = Vector2(54, h - 52)
	stamina_label.size = Vector2(150, 17)
	stamina_track.position = Vector2(54, h - 32)
	stamina_track.size = Vector2(HEALTH_WIDTH, 4)
	stamina_bar.position = stamina_track.position
	stamina_bar.size = stamina_track.size

	ammo_panel.position = Vector2(w - 257, h - 151)
	ammo_panel.size = Vector2(221, 107)
	weapon_label.position = Vector2(w - 240, h - 143)
	weapon_label.size = Vector2(184, 23)
	ammo_cap.position = Vector2(w - 242, h - 68)
	ammo_cap.size = Vector2(186, 18)
	ammo_num.position = Vector2(w - 242, h - 130)
	ammo_num.size = Vector2(186, 62)
	reload_bar.position = Vector2(w - 236, h - 51)
	reload_bar.size = Vector2(179, 3)
	reload_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	top_panel.position = Vector2(w * 0.5 - 420, 18)
	top_panel.size = Vector2(840, 76)

	radar.position = Vector2(26, 54)
	radar.size = Vector2(168, 168)

	wave_label.position = Vector2(w * 0.5 - 250, 20)
	wave_label.size = Vector2(500, 36)
	score_label.position = Vector2(w * 0.5 - 410, 56)
	score_label.size = Vector2(820, 26)

	announce_label.position = Vector2(w * 0.5 - 450, h * 0.24)
	announce_label.size = Vector2(900, 90)

	death_label.position = Vector2(w * 0.5 - 450, h * 0.36)
	death_label.size = Vector2(900, 100)
	death_sub.position = Vector2(w * 0.5 - 450, h * 0.36 + 104)
	death_sub.size = Vector2(900, 30)

	hint_label.position = Vector2(w * 0.5 - 600, h - 40)
	hint_label.size = Vector2(1200, 24)

	var bw := 700.0
	var bh := 404.0
	board_root.position = Vector2(w * 0.5 - bw * 0.5, h * 0.5 - bh * 0.5)
	board_root.size = Vector2(bw, bh)
	var bg: ColorRect = board_root.get_node("BG")
	bg.position = Vector2.ZERO
	bg.size = Vector2(bw, bh)
	board_title.position = Vector2(0, 18)
	board_title.size = Vector2(bw, 34)
	var head: HBoxContainer = board_root.get_node("Head")
	head.position = Vector2(40, 80)
	head.size = Vector2(bw - 80, 22)
	for i in board_rows.size():
		var row: HBoxContainer = board_rows[i].row
		row.position = Vector2(40, 110 + i * 34)
		row.size = Vector2(bw - 80, 30)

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

	var hp := clampf(player.health, 0.0, player.MAX_HEALTH)
	health_num.text = str(int(round(hp)))
	hp_bar.size.x = HEALTH_WIDTH * (hp / player.MAX_HEALTH)
	hp_bar.color = MainMenu.ACCENT if hp > 35.0 else Color("#ff6e54")

	var show_stamina: bool = player.alive and (player.stamina < 0.999 or player.sprinting or player.sprint_exhausted)
	stamina_label.visible = show_stamina
	stamina_track.visible = show_stamina
	stamina_bar.visible = show_stamina
	if show_stamina:
		health_panel.size.y = 129.0
		stamina_label.text = "SUELTA SHIFT" if player.sprint_exhausted and player.stamina >= 0.25 else "STAMINA"
		stamina_bar.size.x = HEALTH_WIDTH * player.stamina
		stamina_bar.color = Color("#ff7a61") if player.sprint_exhausted else Color("#ffc87d")
	else:
		health_panel.size.y = 107.0

	var w = player.weapon
	if w != null:
		reload_bar.visible = player.alive and w.reloading
		ammo_cap.text = "RECARGANDO" if reload_bar.visible else "MUNICIÓN"
		if not Net.online and not reload_bar.visible:
			var grenade_name := "FRAG" if player.grenade_kind == 0 else "ATURD."
			ammo_cap.text = "G · %s ×%d" % [grenade_name, player.grenade_count]
		if reload_bar.visible:
			reload_bar.value = w.reload_progress()
		ammo_num.text = "—" if w.data.melee else str(w.ammo)
		var low_ammo := mini(5, maxi(1, floori(w.data.mag * 0.2)))
		ammo_num.add_theme_color_override("font_color",
			Color("#ff947b") if not w.data.melee and w.ammo <= low_ammo else MainMenu.TEXT)

	var local_team: bool = main != null and main.team_match != null and main.team_match.active
	var tab := force_board or Input.is_action_pressed("scoreboard")
	team_hud.update_match(main.team_match if main != null else null, tab, delta)
	wave_label.visible = not local_team and not Net.online
	score_label.visible = not local_team and not Net.online
	top_panel.visible = not local_team
	if local_team:
		interact_hint.hide()
	elif main != null:
		var operation = main.operation
		if main.practice != null and main.practice.active:
			wave_label.text = "CAMPO DE TIRO   ·   C clases   E accesorio   X limpiar"
			score_label.text = main.practice.status()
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
		end_label.text = "GANA J%d" % main.match_winner
		end_sub.text = "reinicio en %d s" % ceili(maxf(main.match_end_t, 0.0))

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
		if not Net.online:
			death_sub.text += "   ·   C Cambiar clase"

	if hint_t > 0.0:
		hint_t -= delta
		hint_label.modulate.a = clampf(hint_t * 0.7, 0.0, 1.0)
	else:
		hint_label.modulate.a = 0.0

	crosshair.queue_redraw()

	# radar del UAV: visible solo mientras dura la racha del jugador local
	var uav_on: bool = main != null and main.uav_active(player.net_id)
	radar.visible = uav_on
	if uav_on:
		radar.modulate.a = 1.0
		var rem: float = main.uav_remaining(player.net_id)
		if rem < 3.0:
			radar.modulate.a = 0.45 + 0.55 * absf(sin(rem * 6.0))
		radar.queue_redraw()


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


func reset_round_ui(duel: bool) -> void:
	for item in killfeed_box.get_children():
		killfeed_box.remove_child(item)
		item.queue_free()
	hint_label.text = "TAB marcador   ·   ESC pausa" if duel else default_hints
	hint_t = 6.0 if duel else 11.0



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
	ids.sort_custom(func(a, b):
		var ea: Dictionary = data[a]
		var eb: Dictionary = data[b]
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
		cells[0].text = "J%d" % id
		cells[1].text = str(int(e.get("k", 0)))
		cells[2].text = str(int(e.get("d", 0)))
		cells[3].text = ping
		var mine: bool = player != null and id == player.net_id
		var col := Color(1.0, 0.85, 0.4) if mine else Color(0.92, 0.93, 0.95)
		for c in cells:
			c.add_theme_color_override("font_color", col)


## Modo online: oculta el marcador de oleadas y muestra el número de jugadores.
func set_online(count: int) -> void:
	online_count = count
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
	var label := _label(killfeed_box, 18, TeamHud.COLORS[team])
	label.text = "%s   ›   %s" % [killer, victim]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var tween := label.create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.35)
	tween.tween_callback(label.queue_free)


func killfeed(killer: int, victim: int) -> void:
	var l := _label(killfeed_box, 20, Color(0.88, 0.92, 0.96))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.text = "J%d   ▸   J%d" % [killer, victim]
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	var tw := l.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.tween_callback(l.queue_free)


## Radar circular del UAV: puntos rojos para los rivales vivos dentro del
## alcance, orientado como la cámara (arriba = hacia donde miras).
func render_radar(rc: Control) -> void:
	var s: Vector2 = rc.size
	var center := s * 0.5
	var radius: float = minf(s.x, s.y) * 0.5 - 8.0

	rc.draw_circle(center, radius, Color(0.02, 0.06, 0.055, 0.72))
	for i in range(1, 4):
		rc.draw_arc(center, radius * float(i) / 3.0, 0.0, TAU, 40,
			Color(0.35, 0.85, 0.70, 0.16), 1.0)
	for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		rc.draw_line(center, center + Vector2(cos(ang), sin(ang)) * radius,
			Color(0.35, 0.85, 0.70, 0.14), 1.0)
	rc.draw_arc(center, radius, 0.0, TAU, 48, Color(0.40, 0.95, 0.78, 0.9), 2.0)

	# barrido giratorio, solo decorativo
	var sweep: float = fmod(Time.get_ticks_msec() * 0.0018, TAU)
	rc.draw_line(center, center + Vector2(cos(sweep), sin(sweep)) * radius,
		Color(0.55, 1.0, 0.85, 0.5), 2.0)

	# el jugador local, siempre en el centro mirando arriba
	rc.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -8.0),
		center + Vector2(6.0, 7.0),
		center + Vector2(0.0, 3.5),
		center + Vector2(-6.0, 7.0),
	]), Color(0.82, 1.0, 0.9, 0.95))

	if player == null or main == null or main.peers == null:
		return
	var yaw: float = player.rotation.y
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	for id in main.peers.keys():
		if id == player.net_id:
			continue
		var p = main.peers[id]
		if p == null or not p.alive:
			continue
		var rel: Vector3 = p.global_position - player.global_position
		var f: float = rel.dot(fwd)
		var r: float = rel.dot(right)
		if Vector2(r, f).length() > RADAR_RANGE:
			continue
		var pt := center + Vector2(r, -f) / RADAR_RANGE * radius
		rc.draw_circle(pt, 3.0, Color(1.0, 0.32, 0.22, 0.30))
		rc.draw_circle(pt, 5.5, Color(1.0, 0.28, 0.18, 0.95))
		rc.draw_arc(pt, 5.5, 0.0, TAU, 14, Color(1.0, 0.62, 0.42, 0.55), 1.0)

	var font := ThemeDB.fallback_font
	rc.draw_string(font, Vector2(12, 22), "UAV", HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
		Color(0.62, 1.0, 0.82, 0.95))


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
