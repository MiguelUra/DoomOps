extends Control
## Portada del juego sobre una cámara del mapa.

signal duel(difficulty: int)
signal rotating_zone(difficulty: int)
signal town_mission(route: int)
signal shooting_range
signal mission
signal waves
signal explore
signal settings
signal classes

const INK := Color("#0d151d")
const TEXT := Color("#e8eeef")
const MUTED := Color("#a8bcc3")
const ACCENT := Color("#78e2df")

var duel_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.64, 1.0])
	gradient.colors = PackedColorArray([
		Color("#0d151dfb"), Color("#0d151df3"), Color("#10202b8b"), Color("#10202b29")])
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

	var head := _place(Vector2(0, 0), Vector2(64, 41), Vector2(560, 85))
	_text(head, "DOOM//OPS", 42, TEXT)
	var rule := ColorRect.new()
	rule.color = ACCENT
	rule.custom_minimum_size = Vector2(54, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	head.add_child(rule)

	var column := _place(Vector2(0, 0.42), Vector2(64, -137), Vector2(520, 386))
	column.add_theme_constant_override("separation", 9)
	_text(column, "Jugar", 47, TEXT)

	var teams := HBoxContainer.new()
	teams.add_theme_constant_override("separation", 9)
	column.add_child(teams)
	var difficulty := _options(["Fácil", "Normal", "Difícil"], 1)
	duel_button = _button(teams, "Duelo 6v6", true, func(): duel.emit(difficulty.selected))
	duel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var zone := _button(teams, "Zona rotatoria", false, func(): rotating_zone.emit(difficulty.selected))
	zone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	teams.add_child(difficulty)

	var missions := HBoxContainer.new()
	missions.add_theme_constant_override("separation", 9)
	column.add_child(missions)
	var route := _options(["Mercado", "Calle Alta"], 0)
	var town := _button(missions, "Misión · Última baliza", false, func(): town_mission.emit(route.selected))
	town.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions.add_child(route)

	var mode_list := GridContainer.new()
	mode_list.columns = 2
	mode_list.add_theme_constant_override("h_separation", 9)
	mode_list.add_theme_constant_override("v_separation", 7)
	column.add_child(mode_list)
	_button(mode_list, "Corte de señal", false, func(): mission.emit())
	_button(mode_list, "Campo de tiro", false, func(): shooting_range.emit())
	_button(mode_list, "Supervivencia", false, func(): waves.emit())
	_button(mode_list, "Explorar Santa Jacinta", false, func(): explore.emit())
	for item in mode_list.get_children():
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var actions_holder := _place(Vector2(0, 1), Vector2(64, -82), Vector2(445, 46))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 9)
	actions_holder.add_child(actions)
	_button(actions, "Clases", false, func(): classes.emit())
	_button(actions, "Ajustes", false, func(): settings.emit())
	_button(actions, "Salir", false, func(): get_tree().quit())
	for item in actions.get_children():
		item.custom_minimum_size = Vector2(135, 42)

	var location := _place(Vector2(1, 1), Vector2(-385, -112), Vector2(321, 78))
	_text(location, "Santa Jacinta", 34, TEXT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_text(location, "Mercado · Plaza · Calle Alta", 17, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _options(labels: Array[String], index: int) -> OptionButton:
	var option := OptionButton.new()
	for label in labels:
		option.add_item(label)
	option.select(index)
	option.custom_minimum_size.x = 119
	option.add_theme_font_size_override("font_size", 17)
	style_button(option)
	return option


func _place(anchor: Vector2, origin: Vector2, extent: Vector2) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.anchor_left = anchor.x
	column.anchor_right = anchor.x
	column.anchor_top = anchor.y
	column.anchor_bottom = anchor.y
	column.offset_left = origin.x
	column.offset_right = origin.x + extent.x
	column.offset_top = origin.y
	column.offset_bottom = origin.y + extent.y
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	return column


static func _text(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var title := Label.new()
	title.text = value
	title.add_theme_font_size_override("font_size", font_size)
	title.add_theme_color_override("font_color", color)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(title)
	return title


static func surface(bg: Color, stroke: Color, radius := 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 17
	style.content_margin_right = 17
	return style


static func style_button(button: Button, primary := false) -> void:
	button.add_theme_stylebox_override("normal", surface(ACCENT if primary else Color("#172630ec"), Color("#425e69")))
	button.add_theme_stylebox_override("hover", surface(Color("#a2f1e9") if primary else Color("#243e46"), ACCENT))
	button.add_theme_stylebox_override("pressed", surface(Color("#5dacb0"), ACCENT))
	var focus := surface(Color.TRANSPARENT, Color("#e5fff9"))
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(key, INK if primary else TEXT)


func _button(parent: Control, title: String, primary: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 61.0 if primary else 48.0
	button.add_theme_font_size_override("font_size", 24 if primary else 20)
	style_button(button, primary)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
