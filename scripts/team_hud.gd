extends Control

const TeamMatch := preload("res://scripts/team_match.gd")
const FreeForAll := preload("res://scripts/free_for_all.gd")
const UI := preload("res://scripts/ui_style.gd")
const COLORS := [UI.ACCENT, UI.DANGER]

var clock: Label
var goal: Label
var ticker: PanelContainer
var objective: Label
var objective_panel: Panel
var digits: Array[Label] = []
var team_names: Array[Label] = []
var meters: Array[ProgressBar] = []
var board: PanelContainer
var entries: Array[Label] = []
var roster_headings: Array[Label] = []
var individual_score := false
var refresh_in := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticker = PanelContainer.new()
	ticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticker.add_theme_stylebox_override("panel", UI.surface(UI.PANEL, UI.STROKE, 4, 14))
	add_child(ticker)
	_place(ticker, Vector2(0.5, 0), Vector2(-242, 24), Vector2(484, 86))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 19)
	ticker.add_child(line)
	_score(line, TeamMatch.TEAM_NAMES[0], COLORS[0])
	var timing := VBoxContainer.new()
	timing.custom_minimum_size.x = 80
	timing.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(timing)
	clock = _label(timing, "08:00", 26, UI.TEXT)
	UI.set_display_font(clock)
	goal = _label(timing, "Meta %d" % TeamMatch.SCORE_LIMIT, 18, UI.MUTED)
	_score(line, TeamMatch.TEAM_NAMES[1], COLORS[1])
	objective_panel = Panel.new()
	objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_panel.add_theme_stylebox_override("panel", UI.surface(UI.PANEL, UI.STROKE, 4, 0))
	add_child(objective_panel)
	_place(objective_panel, Vector2(0.5, 0), Vector2(-280, 119), Vector2(560, 42))
	objective = Label.new()
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	objective.add_theme_font_size_override("font_size", 18)
	objective.add_theme_color_override("font_color", UI.GOLD)
	objective.add_theme_color_override("font_shadow_color", Color.BLACK)
	objective.add_theme_constant_override("shadow_offset_y", 2)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(objective)
	_place(objective, Vector2(0.5, 0), Vector2(-270, 119), Vector2(540, 42))

	board = PanelContainer.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel", UI.surface(UI.PANEL, UI.STROKE, 5, 20))
	add_child(board)
	_place(board, Vector2(0.5, 0.5), Vector2(-371, -186), Vector2(742, 372))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	board.add_child(content)
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 30)
	content.add_child(rows)
	for team in 2:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 1)
		rows.add_child(column)
		roster_headings.append(_label(column, TeamMatch.TEAM_NAMES[team], 25, COLORS[team]))
		for i in 7:
			var background := PanelContainer.new()
			background.mouse_filter = Control.MOUSE_FILTER_IGNORE
			background.custom_minimum_size.y = 36
			background.add_theme_stylebox_override("panel",
				UI.surface(Color("#36463c7a") if i % 2 == 1 else Color.TRANSPARENT, Color.TRANSPARENT, 0, 8))
			column.add_child(background)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 5)
			background.add_child(row)
			for col in 3:
				var value: String = ["JUGADOR", "BAJAS", "MUERTES"][col] if i == 0 else ""
				var cell := _label(row, value, 14 if i == 0 else 19,
					UI.MUTED if i == 0 else UI.TEXT)
				cell.custom_minimum_size.x = 58 if col == 1 else 76 if col == 2 else 118
				if col == 0:
					cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				if i != 0:
					entries.append(cell)
	board.hide()
	set_text_scale(1.0)
	hide()


func _score(row: HBoxContainer, team: String, tint: Color) -> void:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 1)
	row.add_child(column)
	team_names.append(_label(column, team, 17, tint))
	var score := _label(column, "0", 34, UI.TEXT)
	UI.set_display_font(score)
	digits.append(score)
	var meter := ProgressBar.new()
	meter.max_value = TeamMatch.SCORE_LIMIT
	meter.custom_minimum_size.y = 4
	meter.show_percentage = false
	meter.add_theme_stylebox_override("background", UI.surface(UI.TRACK, Color.TRANSPARENT, 0, 0))
	meter.add_theme_stylebox_override("fill", UI.surface(tint, Color.TRANSPARENT, 0, 0))
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(meter)
	meters.append(meter)


func _label(parent: Control, value: String, pixels: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _place(node: Control, anchor: Vector2, origin: Vector2, extent: Vector2) -> void:
	node.anchor_left = anchor.x
	node.anchor_right = anchor.x
	node.anchor_top = anchor.y
	node.anchor_bottom = anchor.y
	node.offset_left = origin.x
	node.offset_right = origin.x + extent.x
	node.offset_top = origin.y
	node.offset_bottom = origin.y + extent.y


func set_text_scale(amount: float) -> void:
	clock.add_theme_font_size_override("font_size", roundi(27 * amount))
	goal.add_theme_font_size_override("font_size", roundi(18 * amount))
	objective.add_theme_font_size_override("font_size", roundi(22 * amount))
	for label in team_names:
		label.add_theme_font_size_override("font_size", roundi(17 * amount))
	for label in digits:
		label.add_theme_font_size_override("font_size", roundi(34 * amount))
	var ticker_width := 484.0 * amount
	var ticker_height := 35.0 + 69.0 * amount
	_place(ticker, Vector2(0.5, 0), Vector2(-ticker_width * 0.5, 24),
		Vector2(ticker_width, ticker_height))
	var objective_width := 650.0 * amount
	var objective_height := 42.0 * amount
	var objective_top := 32.0 + ticker_height
	_place(objective_panel, Vector2(0.5, 0), Vector2(-objective_width * 0.5, objective_top),
		Vector2(objective_width, objective_height))
	_place(objective, Vector2(0.5, 0), Vector2(-objective_width * 0.5 + 12.0, objective_top),
		Vector2(objective_width - 24.0, objective_height))


func show_round(points: Array[int], remaining: float, limit: int, own_team: int,
		objective_text: String, individual := false) -> void:
	show()
	if individual_score != individual:
		individual_score = individual
		var tint := UI.GOLD if individual else COLORS[1]
		team_names[1].add_theme_color_override("font_color", tint)
		meters[1].add_theme_stylebox_override("fill", UI.surface(tint, Color.TRANSPARENT, 0, 0))
	goal.text = "Meta %d" % limit
	objective.visible = not objective_text.is_empty()
	objective_panel.visible = objective.visible
	objective.text = objective_text
	for i in 2:
		team_names[i].text = TeamMatch.TEAM_NAMES[i] + (" · TÚ" if i == own_team else "")
		meters[i].max_value = limit
		digits[i].text = str(points[i])
		meters[i].value = points[i]
	var seconds := ceili(maxf(remaining, 0.0))
	clock.text = "%02d:%02d" % [seconds / 60, seconds % 60]


func _show_free_for_all(points: Array[int], remaining: float, own: int, leading: int) -> void:
	var personal := points[own] if own >= 0 else 0
	var score: Array[int] = [personal, leading]
	show_round(score, remaining, FreeForAll.SCORE_LIMIT, -1, FreeForAll.TITLE, true)
	team_names[0].text = "TÚ"
	team_names[1].text = "LÍDER"


func update_online(round_state, camera: Camera3D, show_roster: bool) -> void:
	board.hide()
	visible = round_state.started and not round_state.game.match_over
	if not visible:
		return
	var own_team: int = round_state.teams.get(round_state.game.player.net_id, -1)
	if round_state.is_free_for_all():
		_show_free_for_all(round_state.points, round_state.display_time(), own_team, round_state.leading_score())
		return
	var objective_text: String = round_state.zone.status(camera) if round_state.zone != null and not show_roster else ""
	show_round(round_state.points, round_state.display_time(), round_state.score_limit(), own_team, objective_text)


func update_match(match_state, show_roster: bool, delta: float) -> void:
	visible = match_state != null and match_state.active
	if not visible:
		return
	var objective_text: String = match_state.zone.status(match_state.game.player.camera) \
			if match_state.zone != null and not show_roster else ""
	if match_state.free_for_all:
		_show_free_for_all(match_state.points, match_state.remaining, 0, match_state.points.max())
	else:
		show_round(match_state.points, match_state.remaining, match_state.score_limit(), 0, objective_text)
	if show_roster and not board.visible:
		refresh_in = 0.0
	board.visible = show_roster
	if not show_roster:
		return
	refresh_in -= delta
	if refresh_in > 0.0:
		return
	refresh_in = 0.18
	var roster: Array = match_state.members.duplicate()
	if match_state.free_for_all:
		roster.sort_custom(func(a, b):
			if a.kills != b.kills:
				return a.kills > b.kills
			if a.deaths != b.deaths:
				return a.deaths < b.deaths
			return a.label < b.label)
	for i in roster.size():
		var member = roster[i]
		var mine: bool = member == match_state.members[0]
		entries[i * 3].text = member.label
		entries[i * 3 + 1].text = str(member.kills)
		entries[i * 3 + 2].text = str(member.deaths)
		var tint: Color = (UI.ACCENT if mine else UI.TEXT) if match_state.free_for_all else COLORS[member.team]
		entries[i * 3].add_theme_color_override("font_color", tint)
	for i in 2:
		roster_headings[i].text = (["Puestos 1–6", "Puestos 7–12"][i] if match_state.free_for_all
			else TeamMatch.TEAM_NAMES[i])
		roster_headings[i].add_theme_color_override("font_color", UI.GOLD if match_state.free_for_all else COLORS[i])
