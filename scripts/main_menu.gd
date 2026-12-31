extends Control
## Portada del juego sobre la cámara de Santa Jacinta.

signal duel(difficulty: int, map_id: String)
signal rotating_zone(difficulty: int, map_id: String)
signal free_for_all(difficulty: int, map_id: String)
signal town_mission(route: int)
signal shooting_range
signal mission
signal waves
signal explore
signal settings
signal classes
signal online

const UI := preload("res://scripts/ui_style.gd")

var duel_button: Button
var online_button: Button
var settings_button: Button
var team_maps: Dictionary
var navigation: ScrollContainer
var location: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_backdrop()
	navigation = ScrollContainer.new()
	navigation.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	navigation.follow_focus = true
	add_child(navigation)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	navigation.add_child(column)

	UI.text(column, "DOOM//OPS", 80, UI.TEXT, true)
	UI.section_rule(column, UI.GOLD)
	online_button = _button(column, "Multijugador online", true, func(): online.emit())
	UI.text(column, "Partidas contra bots", 26, UI.TEXT, true)
	var setup := _row(column)
	var map_ids := team_maps.keys()
	var map_names: Array[String] = []
	map_names.assign(team_maps.values())
	var map_picker := _filter(setup, "Mapa", map_names, 0)
	var difficulty := _filter(setup, "Dificultad", ["Fácil", "Normal", "Difícil"], 1)
	var matches := _row(column)
	duel_button = _button(matches, "Duelo por equipos", false,
		func(): duel.emit(difficulty.selected, map_ids[map_picker.selected]))
	_button(matches, "Zona rotatoria", false,
		func(): rotating_zone.emit(difficulty.selected, map_ids[map_picker.selected]))
	_button(column, "Todos contra todos", false,
		func(): free_for_all.emit(difficulty.selected, map_ids[map_picker.selected]))

	UI.section_rule(column)
	UI.text(column, "Misiones", 25, UI.TEXT, true)
	var missions := _row(column)
	var town := _mission_column(missions, "Recupera la baliza en Santa Jacinta.")
	var route_row := _row(town)
	var route_title := UI.text(route_row, "Entrada de la misión", 17, UI.MUTED)
	route_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var route := _options(["Mercado", "Calle Alta"], 0)
	route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_row.add_child(route)
	_button(town, "Última baliza", false, func(): town_mission.emit(route.selected))
	var base := _mission_column(missions, "Recupera el módulo en Instalación.")
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	base.add_child(spacer)
	_button(base, "Corte de señal", false, func(): mission.emit())

	UI.text(column, "Práctica y otros modos", 25, UI.TEXT, true)
	var mode_list := GridContainer.new()
	mode_list.columns = 2
	mode_list.add_theme_constant_override("h_separation", 10)
	mode_list.add_theme_constant_override("v_separation", 8)
	column.add_child(mode_list)
	_button(mode_list, "Supervivencia", false, func(): waves.emit())
	_button(mode_list, "Campo de tiro", false, func(): shooting_range.emit())
	_button(mode_list, "Explorar Santa Jacinta", false, func(): explore.emit())

	UI.section_rule(column)
	var actions := _row(column)
	_button(actions, "Clases", false, func(): classes.emit())
	settings_button = _button(actions, "Ajustes", false, func(): settings.emit())
	_button(actions, "Salir", false, func(): get_tree().quit())

	location = PanelContainer.new()
	location.mouse_filter = Control.MOUSE_FILTER_IGNORE
	location.add_theme_stylebox_override("panel", UI.surface(Color("#14201de8"), UI.STROKE, 5, 22))
	add_child(location)
	var caption := VBoxContainer.new()
	caption.add_theme_constant_override("separation", 3)
	location.add_child(caption)
	UI.text(caption, "Santa Jacinta", 29, UI.TEXT, true)
	UI.text(caption, "Mercado · Plaza · Calle Alta", 17, UI.MUTED)
	resized.connect(_layout_menu)
	_layout_menu()


func _add_backdrop() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.59, 0.82, 1.0])
	gradient.colors = PackedColorArray([
		Color("#101b18"), Color("#14211dfd"), Color("#15251ecc"), Color("#16251d42"), Color("#14201933")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2.RIGHT
	texture.width = 512
	texture.height = 4
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _layout_menu() -> void:
	var margin := clampf(size.x * 0.05, 26.0, 80.0)
	navigation.position = Vector2(margin, 30)
	navigation.size = Vector2(minf(640.0, size.x - margin * 2), maxf(0.0, size.y - 60.0))
	location.visible = size.x >= 1050.0
	var caption_size := location.get_combined_minimum_size()
	location.size = caption_size
	location.position = size - caption_size - Vector2(margin, 44.0)


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	return row


func _mission_column(parent: Control, description: String) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("separation", 5)
	parent.add_child(group)
	var context := UI.text(group, description, 17, UI.MUTED)
	context.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return group


func _filter(parent: Control, title: String, labels: Array[String], index: int) -> OptionButton:
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(group)
	UI.text(group, title, 16, UI.MUTED)
	var option := _options(labels, index)
	group.add_child(option)
	return option


func _options(labels: Array[String], index: int) -> OptionButton:
	var option := OptionButton.new()
	for label in labels:
		option.add_item(label)
	option.select(index)
	option.custom_minimum_size = Vector2(132, 41)
	option.add_theme_font_size_override("font_size", 17)
	UI.style_button(option)
	return option


func _button(parent: Control, title: String, primary: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 47.0
	button.add_theme_font_size_override("font_size", 18)
	UI.style_button(button, primary)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
