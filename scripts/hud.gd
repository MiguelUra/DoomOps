extends CanvasLayer
## HUD minimalista: vida, munición, oleada, score, crosshair dinámico,
## hitmarker, flash de daño y pantalla de muerte.

var player
var main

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
var ammo_num: Label
var ammo_cap: Label
var wave_label: Label
var score_label: Label
var announce_label: Label
var death_label: Label
var death_sub: Label
var hint_label: Label
var net_label: Label
var score_line: Label
var killfeed_box: VBoxContainer
var damage_rect: ColorRect
var health_panel: TextureRect
var ammo_panel: TextureRect
var top_panel: TextureRect
var crosshair: Control
var radar: Control
## Alcance del radar del UAV, en metros.
const RADAR_RANGE := 45.0

var hit_alpha := 0.0
var hit_headshot := false
var damage_alpha := 0.0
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


func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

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
	health_num = _label(root, 62, Color(0.95, 0.96, 0.94))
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

	weapon_label = _label(root, 15, Color(0.72, 0.75, 0.7))
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_label.text = "AR-15"

	ammo_cap = _label(root, 16, Color(0.75, 0.78, 0.82))
	ammo_cap.text = "MUNICIÓN"
	ammo_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_num = _label(root, 62, Color(0.98, 0.82, 0.42))
	ammo_num.text = "30"
	ammo_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	ammo_panel = _panel(root)

	top_panel = _panel(root, false)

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
	hint_label.text = "WASD mover   ·   SHIFT sprint   ·   CLIC IZQ disparar   ·   CLIC DER apuntar   ·   R recargar   ·   1/2/Q armas   ·   ESPACIO saltar   ·   ESC ratón"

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

	get_viewport().size_changed.connect(_layout)
	_layout()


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
	player.ammo_changed.connect(_on_ammo_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	weapon_label.text = player.weapon.display_name()


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Degradado oscuro para que los números se lean sobre el arma o el suelo.
## `from_bottom` = true oscurece abajo y se desvanece hacia arriba.
func _panel(parent: Control, from_bottom := true) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.0, 0.0, 0.55))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_LINEAR
	t.fill_from = Vector2(0.0, 1.0 if from_bottom else 0.0)
	t.fill_to = Vector2(0.0, 0.0 if from_bottom else 1.0)
	t.width = 8
	t.height = 64

	var tr := TextureRect.new()
	tr.texture = t
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr)
	parent.move_child(tr, 0)
	return tr


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var w := vp.x
	var h := vp.y

	health_cap.position = Vector2(44, h - 172)
	health_cap.size = Vector2(220, 24)
	health_num.position = Vector2(40, h - 156)
	health_num.size = Vector2(240, 80)

	health_panel.position = Vector2(0, h - 240)
	health_panel.size = Vector2(380, 240)

	hp_bar_bg.position = Vector2(44, h - 78)
	hp_bar_bg.size = Vector2(250, 10)
	hp_bar.position = Vector2(44, h - 78)
	hp_bar.size = Vector2(250, 10)

	weapon_label.position = Vector2(w - 284, h - 198)
	weapon_label.size = Vector2(240, 20)

	ammo_cap.position = Vector2(w - 284, h - 172)
	ammo_cap.size = Vector2(240, 24)
	ammo_num.position = Vector2(w - 284, h - 156)
	ammo_num.size = Vector2(240, 80)

	ammo_panel.position = Vector2(w - 380, h - 240)
	ammo_panel.size = Vector2(380, 240)

	top_panel.position = Vector2(0, 0)
	top_panel.size = Vector2(w, 130)

	radar.position = Vector2(26, 54)
	radar.size = Vector2(168, 168)

	wave_label.position = Vector2(w * 0.5 - 250, 20)
	wave_label.size = Vector2(500, 36)
	score_label.position = Vector2(w * 0.5 - 250, 56)
	score_label.size = Vector2(500, 26)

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


func _process(delta: float) -> void:
	if player == null:
		return

	var hp := clampf(player.health, 0.0, player.MAX_HEALTH)
	health_num.text = str(int(round(hp)))
	hp_bar.size.x = 250.0 * (hp / player.MAX_HEALTH)
	hp_bar.color = Color(0.85, 0.22, 0.12) if hp > 35.0 else Color(1.0, 0.15, 0.08)

	var w = player.weapon
	if w != null:
		ammo_num.text = str(w.ammo)
		ammo_num.add_theme_color_override("font_color",
			Color(1.0, 0.25, 0.15) if w.ammo <= 5 else Color(0.98, 0.82, 0.42))

	if main != null:
		wave_label.text = "OLEADA %d" % main.wave
		score_label.text = "SCORE %d" % main.score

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

	# el aviso grande se oculta con el marcador: si no, se pisa con el título
	announce_label.visible = not show_board
	if announce_t > 0.0:
		announce_t -= delta
		announce_label.modulate.a = clampf(announce_t * 1.5, 0.0, 1.0)

	death_label.visible = not player.alive
	death_sub.visible = not player.alive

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


func _on_damaged(amount: float) -> void:
	damage_alpha = clampf(damage_alpha + 0.18 + amount * 0.006, 0.0, 0.6)


func _on_hit(headshot: bool) -> void:
	hit_alpha = 1.0
	hit_headshot = headshot
	Sfx.play("headshot" if headshot else "hit", -11.0,
		randf_range(1.6, 1.75) if headshot else randf_range(0.96, 1.06))


func _on_weapon_changed(_index: int) -> void:
	weapon_label.text = player.weapon.display_name()


func _on_ammo_changed(_mag: int, _reserve: int) -> void:
	pass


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
	var c := Vector2(40, 40)
	var ads: float = player.ads if player != null else 0.0
	var gap := 5.0
	if player != null and player.weapon != null:
		gap = clampf(4.0 + player.weapon.get_spread() * 850.0, 4.0, 26.0)
	var ln := 7.0
	var col := Color(1, 1, 1, 0.85 * (1.0 - ads * 0.9))

	ci.draw_line(c + Vector2(-gap - ln, 0), c + Vector2(-gap, 0), col, 2.0)
	ci.draw_line(c + Vector2(gap, 0), c + Vector2(gap + ln, 0), col, 2.0)
	ci.draw_line(c + Vector2(0, -gap - ln), c + Vector2(0, -gap), col, 2.0)
	ci.draw_line(c + Vector2(0, gap), c + Vector2(0, gap + ln), col, 2.0)
	ci.draw_circle(c, 1.4, Color(1, 1, 1, 0.7 * (1.0 - ads * 0.9)))

	if hit_alpha > 0.01:
		var hc := Color(1.0, 0.35, 0.2, hit_alpha) if hit_headshot else Color(1.0, 0.92, 0.45, hit_alpha)
		ci.draw_line(c + Vector2(-15, -15), c + Vector2(-6, -6), hc, 2.5)
		ci.draw_line(c + Vector2(15, -15), c + Vector2(6, -6), hc, 2.5)
		ci.draw_line(c + Vector2(-15, 15), c + Vector2(-6, 6), hc, 2.5)
		ci.draw_line(c + Vector2(15, 15), c + Vector2(6, 6), hc, 2.5)