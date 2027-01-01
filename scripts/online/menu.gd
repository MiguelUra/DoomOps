extends MarginContainer

signal back
signal classes

const UI := preload("res://scripts/ui_style.gd")
const MAPS := ["pueblo", "colonial", "orbital"]
const FreeForAll := preload("res://scripts/free_for_all.gd")
const MODES := ["duel", "zone", FreeForAll.ID]
const MAP_NAMES := ["Santa Jacinta", "Zona Colonial", "Estación Espacial"]
const MODE_NAMES := ["Duelo", "Zona Rotatoria", FreeForAll.TITLE]
const ANY_MODE := "any"
const EDGE_MARGIN := 24
const PANEL_WIDTH := 650
const PANEL_PADDING := 22.0

var endpoint: LineEdit
var code: LineEdit
var map_pick: OptionButton
var mode_pick: OptionButton
var queue_mode_pick: OptionButton
var status: Label
var lobby: VBoxContainer
var setup: VBoxContainer
var leave_button: Button
var state := "idle"
var busy := false
var pending_match := false

var _panel: PanelContainer
var _stack: VBoxContainer
var _header: VBoxContainer
var _scroll: ScrollContainer
var _body: VBoxContainer
var _footer: HBoxContainer
var _notice: Label
var _classes_button: Button
var _back_on_error: Button
var _copy_button: Button
var _start_button: Button
var _vote_buttons: Array[Button] = []
var _room_code := ""
var _vote := -1
var _elapsed := 0.0
var _leave_queued := false
var _leaving := false
var _return_after_leave := false
var _poll_error := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		add_theme_constant_override("margin_" + side, EDGE_MARGIN)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UI.surface(Color("#101817fc"), UI.STROKE, 7, PANEL_PADDING))
	center.add_child(_panel)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 12)
	_panel.add_child(_stack)
	_header = VBoxContainer.new()
	_header.add_theme_constant_override("separation", 4)
	_stack.add_child(_header)
	UI.text(_header, "Multijugador", 34, UI.TEXT, true)
	status = UI.text(_header, "Elige cómo jugar.", 18, UI.MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice = UI.text(_header, "", 18, UI.ACCENT)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.hide()

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_stack.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)
	setup = VBoxContainer.new()
	setup.add_theme_constant_override("separation", 7)
	_body.add_child(setup)
	UI.text(setup, "Servidor", 18)
	endpoint = _field(setup, "https://juego.tudominio.com")
	endpoint.text = Online.endpoint
	UI.section_rule(setup)
	UI.text(setup, "Partida pública", 21)
	queue_mode_pick = _picker(setup, "Modo de búsqueda", ["Cualquier modo"] + MODE_NAMES)
	_button(setup, "Buscar partida", _search, true)
	UI.section_rule(setup)
	UI.text(setup, "Sala privada", 21)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	setup.add_child(options)
	map_pick = _picker(options, "Mapa", MAP_NAMES)
	mode_pick = _picker(options, "Modo", MODE_NAMES)
	_button(setup, "Crear partida privada", func(): _act("/create", {
		"map": MAPS[map_pick.selected], "mode": MODES[mode_pick.selected]}))
	UI.section_rule(setup)
	UI.text(setup, "Unirse a una sala", 21)
	UI.text(setup, "Código de invitación", 18)
	code = _field(setup, "Introduce el código de la sala")
	code.max_length = 8
	code.text_submitted.connect(func(_value: String): _join_room())
	_button(setup, "Unirse por código", _join_room)
	lobby = VBoxContainer.new()
	_body.add_child(lobby)
	lobby.hide()

	_footer = HBoxContainer.new()
	_footer.add_theme_constant_override("separation", 10)
	_stack.add_child(_footer)
	leave_button = _button(_footer, "Volver", _leave)
	leave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_classes_button = _button(_footer, "Armero y clases", _open_classes)
	_classes_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back_on_error = _button(_footer, "Volver al menú", func(): back.emit())
	_back_on_error.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back_on_error.hide()
	_header.minimum_size_changed.connect(_fit_panel.call_deferred)
	_body.minimum_size_changed.connect(_fit_panel.call_deferred)
	_footer.minimum_size_changed.connect(_fit_panel.call_deferred)
	get_viewport().size_changed.connect(_fit_panel.call_deferred)
	_fit_panel.call_deferred()


func _fit_panel() -> void:
	if not is_inside_tree():
		return
	var viewport_size := get_viewport_rect().size
	var vertical_padding := EDGE_MARGIN * 2 + PANEL_PADDING * 1.1
	var fixed_height := _header.get_combined_minimum_size().y + _footer.get_combined_minimum_size().y
	fixed_height += _stack.get_theme_constant("separation") * 2
	_panel.custom_minimum_size.x = minf(PANEL_WIDTH, viewport_size.x - EDGE_MARGIN * 2)
	var available_height := maxf(0.0, viewport_size.y - vertical_padding - fixed_height)
	_scroll.custom_minimum_size.y = minf(_body.get_combined_minimum_size().y, available_height)


func open() -> void:
	show()
	if _leaving:
		leave_button.grab_focus()
		return
	endpoint.text = Online.endpoint
	_apply({"state": "idle"})
	if not Online.notice.is_empty():
		_show_notice(Online.notice, true)
		Online.notice = ""
	endpoint.grab_focus()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not event.is_action_pressed("pause") and not event.is_action_pressed("ui_cancel"):
		return
	if map_pick.get_popup().visible or mode_pick.get_popup().visible or queue_mode_pick.get_popup().visible:
		return
	get_viewport().set_input_as_handled()
	_leave()


func _button(parent: Control, title: String, action: Callable, primary := false) -> Button:
	var item := Button.new()
	item.text = title
	item.custom_minimum_size.y = 42
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UI.style_button(item, primary)
	item.pressed.connect(action)
	parent.add_child(item)
	return item


func _field(parent: Control, placeholder: String) -> LineEdit:
	var item := LineEdit.new()
	item.placeholder_text = placeholder
	item.custom_minimum_size.y = 42
	parent.add_child(item)
	return item


func _picker(parent: Control, title: String, names: Array) -> OptionButton:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	UI.text(column, title, 17, UI.MUTED)
	var item := OptionButton.new()
	item.custom_minimum_size.y = 42
	item.fit_to_longest_item = false
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UI.style_button(item)
	for option in names:
		item.add_item(option)
	column.add_child(item)
	return item


func _join_room() -> void:
	if busy or _leaving:
		return
	var entered_code := code.text.strip_edges()
	if entered_code.is_empty():
		_show_notice("Introduce el código de invitación.", true)
		code.grab_focus()
		return
	_act("/join", {"code": entered_code.to_upper(), "ffa": true})


func _search() -> void:
	var mode: String = ANY_MODE if queue_mode_pick.selected <= 0 else MODES[queue_mode_pick.selected - 1]
	_act("/queue", {"mode": mode})


func _open_classes() -> void:
	if not busy:
		classes.emit()


func _show_notice(message: String, error := false) -> void:
	_notice.text = message
	_notice.visible = not message.is_empty()
	_notice.add_theme_color_override("font_color", UI.DANGER if error else UI.ACCENT)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or busy or _leaving or state == "idle" or pending_match:
		return
	_elapsed += delta
	if _elapsed >= 1.0:
		_elapsed = 0.0
		_act("/status")


func _leave() -> void:
	if pending_match:
		return
	if busy:
		if not _leaving:
			_leave_queued = true
			leave_button.text = "Cancelando…"
		return
	if _leaving:
		_confirm_leave(_return_after_leave)
	elif state == "idle":
		back.emit()
	else:
		_confirm_leave(false)


func _confirm_leave(return_after_leave: bool) -> void:
	_leaving = true
	_return_after_leave = return_after_leave
	busy = true
	_back_on_error.hide()
	_classes_button.hide()
	leave_button.text = "Saliendo…"
	_show_notice("")
	leave_button.grab_focus()
	var response := await Online.request("/leave")
	if str(response.get("error", "")).begins_with("Identidad inválida"):
		Online.reset_identity()
		response = await Online.login()
		if not response.has("error"):
			response = await Online.request("/leave")
	busy = false
	if response.get("state") != "idle":
		leave_button.text = "Reintentar salida"
		_back_on_error.show()
		_show_notice("No se confirmó la salida. " + str(response.get("error", "Inténtalo de nuevo.")), true)
		return
	var was_queued := state == "queue"
	_leaving = false
	_apply({"state": "idle"})
	if return_after_leave:
		back.emit()
	else:
		_show_notice("Búsqueda cancelada." if was_queued else "Saliste de la sala.")


func _act(route: String, data := {}) -> void:
	if busy or _leaving or pending_match:
		return
	var started_idle := state == "idle"
	busy = true
	if route != "/status":
		_show_notice("")
		_poll_error = false
	var response := await _prepare_action(route, data)
	var sent_request := not response.has("error") and not _leave_queued
	if sent_request:
		response = await Online.request(route, response)
	busy = false
	if _leave_queued:
		_leave_queued = false
		if not sent_request and started_idle:
			_apply({"state": "idle"})
			back.emit()
			return
		if response.get("state") in ["queue", "private", "vote"]:
			_apply(response)
		_confirm_leave(started_idle)
		return
	if response.has("error"):
		_poll_error = route == "/status"
		if started_idle:
			status.text = str(response.error)
		else:
			_show_notice(str(response.error), true)
		return
	if _poll_error:
		_show_notice("")
		_poll_error = false
	_apply(response)


func _prepare_action(route: String, data: Dictionary) -> Dictionary:
	if state == "idle":
		if not Online.set_endpoint(endpoint.text):
			return {"error": "Introduce una dirección HTTPS para el servidor."}
		status.text = "Conectando…"
		var session := await Online.login()
		if session.has("error"):
			if str(session.error).begins_with("Identidad inválida"):
				Online.reset_identity()
				return {"error": "Se restableció la identidad de invitado. Vuelve a intentar."}
			return session
	if route != "/queue" or _leave_queued:
		return data
	status.text = "Midiendo conexión por UDP…"
	var service := await Online.request("/health", {}, true)
	if service.has("error") or _leave_queued:
		return service
	var mode: String = data.get("mode", ANY_MODE)
	var supported: Variant = service.get("queue_modes", [])
	if mode != ANY_MODE and (not supported is Array or not supported.has(mode)):
		return {"error": "Este servidor todavía no admite búsquedas por el modo seleccionado."}
	var measured := await Online.measure_connection(str(service.host), int(service.probe_port))
	if not measured.has("error"):
		measured["ffa"] = true
		measured["mode"] = mode
	return measured


func _apply(response: Dictionary) -> void:
	var previous_state := state
	state = str(response.get("state", state))
	var state_changed := previous_state != state
	if state_changed:
		_elapsed = 0.0
		_poll_error = false
		_show_notice("")
		_reset_lobby()
	setup.visible = state == "idle"
	lobby.visible = state in ["private", "vote"]
	_classes_button.visible = state == "idle"
	_back_on_error.hide()
	match state:
		"idle":
			status.text = "Elige cómo jugar."
			leave_button.text = "Volver"
			if state_changed and is_visible_in_tree():
				endpoint.grab_focus()
		"queue":
			status.text = "Buscando %s · %d ms · %d en cola" % [
				_mode_title(response.get("mode", ANY_MODE)), response.ping, response.waiting]
			leave_button.text = "Cancelar búsqueda"
			if state_changed and is_visible_in_tree():
				leave_button.grab_focus()
		"private":
			_update_private_room(response, state_changed)
		"vote":
			_update_vote(response, state_changed)
		"match":
			if not pending_match:
				pending_match = true
				Online.assignment = response
				get_tree().call_deferred("reload_current_scene")
	_fit_panel.call_deferred()


func _reset_lobby() -> void:
	for child in lobby.get_children():
		lobby.remove_child(child)
		child.queue_free()
	_copy_button = null
	_start_button = null
	_vote_buttons.clear()
	_vote = -1


func _update_private_room(response: Dictionary, state_changed: bool) -> void:
	_room_code = str(response.code)
	var count := int(response.count)
	var owner := bool(response.owner)
	status.text = "Sala %s · %d/12 jugadores\n%s" % [_room_code, count, _title(response.map, response.mode)]
	leave_button.text = "Salir de la sala"
	if _copy_button == null:
		_copy_button = _button(lobby, "Copiar código", _copy_room_code)
		_start_button = _button(lobby, "Iniciar partida", func(): _act("/start"), true)
	var needs_pair := str(response.mode) != FreeForAll.ID and count % 2 != 0
	var can_start := count >= 2 and not needs_pair
	var move_focus := _start_button.has_focus() and (not owner or not can_start)
	_start_button.visible = owner
	_start_button.disabled = not can_start
	if count < 2:
		status.text += "\nEspera a que se una otro jugador para iniciar."
	elif needs_pair:
		status.text += "\nHace falta un número par de jugadores para iniciar."
	elif not owner:
		status.text += "\nEl anfitrión iniciará la partida."
	if (state_changed or move_focus) and is_visible_in_tree():
		_copy_button.grab_focus()


func _copy_room_code() -> void:
	DisplayServer.clipboard_set(_room_code)
	_poll_error = false
	_show_notice("Código copiado.")


func _update_vote(response: Dictionary, state_changed: bool) -> void:
	var choices: Array = response.choices
	_vote = int(response.vote)
	var mode: String = response.get("mode", ANY_MODE)
	var prompt := "Vota mapa y modo" if mode == ANY_MODE else "%s · Vota el mapa" % _mode_title(mode)
	status.text = "%s · %d jugadores · %d s" % [prompt, response.count, response.seconds]
	leave_button.text = "Salir de la votación"
	var move_focus := state_changed
	while _vote_buttons.size() > choices.size():
		var old: Button = _vote_buttons.pop_back()
		move_focus = move_focus or old.has_focus()
		lobby.remove_child(old)
		old.queue_free()
	for index in choices.size():
		if index == _vote_buttons.size():
			var added := _button(lobby, "", func(): _cast_vote(index))
			added.toggle_mode = true
			_vote_buttons.append(added)
		var pair: Array = choices[index]
		var button := _vote_buttons[index]
		var choice_title := _title(pair[0], pair[1]) if mode == ANY_MODE else _map_title(pair[0])
		button.text = ("✓ " if index == _vote else "") + choice_title
		button.set_pressed_no_signal(index == _vote)
	if move_focus and is_visible_in_tree():
		if _vote_buttons.is_empty():
			leave_button.grab_focus()
		else:
			_vote_buttons[clampi(_vote, 0, _vote_buttons.size() - 1)].grab_focus()


func _cast_vote(index: int) -> void:
	_vote_buttons[index].set_pressed_no_signal(index == _vote)
	if index != _vote:
		_act("/vote", {"choice": index})


func _title(map_id: String, mode: String) -> String:
	return _map_title(map_id) + " · " + _mode_title(mode)


func _map_title(map_id: String) -> String:
	var map_index: int = MAPS.find(map_id)
	return MAP_NAMES[map_index] if map_index >= 0 else map_id


func _mode_title(mode: String) -> String:
	if mode == ANY_MODE:
		return "cualquier modo"
	var mode_index: int = MODES.find(mode)
	return MODE_NAMES[mode_index] if mode_index >= 0 else mode
