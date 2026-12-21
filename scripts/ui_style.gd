extends RefCounted

const INK := Color("#14201d")
const TEXT := Color("#f4ebd9")
const MUTED := Color("#b6c1b5")
const ACCENT := Color("#a9e8d5")
const GOLD := Color("#eac48a")
const DANGER := Color("#ff9782")
const PANEL := Color("#172320f5")
const STROKE := Color("#475850")
const TRACK := Color("#405049")


static func theme() -> Theme:
	var result := Theme.new()
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Segoe UI", "DejaVu Sans"])
	result.default_font = body
	result.default_font_size = 19
	result.set_color("font_color", "Label", TEXT)
	result.set_color("font_color", "PopupMenu", TEXT)
	result.set_color("font_hover_color", "PopupMenu", INK)
	result.set_color("font_disabled_color", "PopupMenu", Color("#859489"))
	result.set_stylebox("panel", "PopupMenu", surface(PANEL, STROKE))
	result.set_stylebox("hover", "PopupMenu", surface(ACCENT, ACCENT, 2, 8))
	result.set_stylebox("normal", "LineEdit", surface(Color("#26352f"), STROKE))
	var edit_focus := surface(Color.TRANSPARENT, GOLD, 4, 0)
	edit_focus.set_border_width_all(2)
	result.set_stylebox("focus", "LineEdit", edit_focus)
	result.set_color("font_color", "LineEdit", TEXT)
	result.set_color("font_placeholder_color", "LineEdit", MUTED)
	result.set_stylebox("background", "HSlider", surface(TRACK, Color.TRANSPARENT, 2, 4))
	result.set_stylebox("slider", "HSlider", surface(TRACK, Color.TRANSPARENT, 2, 4))
	result.set_stylebox("grabber_area", "HSlider", surface(ACCENT, Color.TRANSPARENT, 2, 4))
	result.set_stylebox("grabber_area_highlight", "HSlider", surface(TEXT, Color.TRANSPARENT, 2, 4))
	return result


static func text(parent: Control, value: String, font_size: int, color := TEXT, display := false) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if display:
		set_display_font(label)
	parent.add_child(label)
	return label


static func set_display_font(control: Control) -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Bahnschrift", "Arial Narrow", "DejaVu Sans"])
	font.font_weight = 700
	control.add_theme_font_override("font", font)


static func surface(bg: Color, stroke: Color, radius := 4, padding := 17.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding * 0.55
	style.content_margin_bottom = padding * 0.55
	return style


static func style_button(button: Button, primary := false) -> void:
	button.add_theme_stylebox_override("normal", surface(ACCENT if primary else Color("#26352f"), ACCENT if primary else STROKE))
	button.add_theme_stylebox_override("hover", surface(Color("#d3f5e9") if primary else Color("#384d42"), ACCENT))
	button.add_theme_stylebox_override("pressed", surface(Color("#93d9c3"), ACCENT))
	button.add_theme_stylebox_override("disabled", surface(Color("#25302c"), Color("#38453e")))
	var focus := surface(Color.TRANSPARENT, GOLD, 4, 0)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	for key in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(key, INK if primary else TEXT)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_disabled_color", Color("#88978c"))


static func section_rule(parent: Control, color := STROKE) -> void:
	var rule := ColorRect.new()
	rule.color = color
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)
