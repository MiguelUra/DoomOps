extends PanelContainer

signal back
signal classes

const UI := preload("res://scripts/ui_style.gd")
const MAPS := ["pueblo", "colonial", "orbital"]
const MODES := ["duel", "zone"]
const MAP_NAMES := ["Santa Jacinta", "Zona Colonial", "Estación Espacial"]
const MODE_NAMES := ["Duelo", "Zona Rotatoria"]

var endpoint: LineEdit
var code: LineEdit
var map_pick: OptionButton
var mode_pick: OptionButton
var status: Label
var lobby: VBoxContainer
var setup: VBoxContainer
var leave_button: Button
var state := "idle"
var busy := false
var pending_match := false
var elapsed := 0.0
var controls: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	custom_minimum_size.x = 590
	add_theme_stylebox_override("panel", UI.surface(Color("#101817fc"), UI.STROKE, 7, 24))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	add_child(stack)
	UI.text(stack, "Multijugador", 34, UI.TEXT, true)
	status = UI.text(stack, "Elige cómo jugar.", 18, UI.MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	setup = VBoxContainer.new()
	setup.add_theme_constant_override("separation", 9)
	stack.add_child(setup)
	endpoint = _field(setup, "https://juego.tudominio.com")
	endpoint.text = Online.endpoint
	_button(setup, "Armero y clases", func(): classes.emit())
	_button(setup, "Buscar partida", func(): _act("/queue"))
	var options := HBoxContainer.new()
	setup.add_child(options)
	map_pick = _picker(options, MAP_NAMES)
	mode_pick = _picker(options, MODE_NAMES)
	_button(setup, "Crear partida privada", func(): _act("/create", {
		"map": MAPS[map_pick.selected], "mode": MODES[mode_pick.selected]}))
	code = _field(setup, "Código de invitación")
	code.max_length = 8
	_button(setup, "Unirse por código", func(): _act("/join", {"code": code.text}))
	lobby = VBoxContainer.new()
	stack.add_child(lobby)
	leave_button = _button(stack, "Volver", _leave)
	_recenter()
	resized.connect(_recenter)


func _recenter() -> void:
	position = (get_viewport_rect().size - size) * 0.5


func open() -> void:
	show()
	endpoint.text = Online.endpoint
	_apply({"state": "idle"})
	if not Online.notice.is_empty():
		status.text = Online.notice
		Online.notice = ""
	endpoint.grab_focus()


func _button(parent: Control, title: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = title
	item.custom_minimum_size.y = 42
	item.pressed.connect(action)
	parent.add_child(item)
	return item


func _field(parent: Control, placeholder: String) -> LineEdit:
	var item := LineEdit.new()
	item.placeholder_text = placeholder
	item.custom_minimum_size.y = 42
	parent.add_child(item)
	return item


func _picker(parent: Control, names: Array) -> OptionButton:
	var item := OptionButton.new()
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for title in names:
		item.add_item(title)
	parent.add_child(item)
	return item


func _process(delta: float) -> void:
	if not visible or busy or state == "idle":
		return
	elapsed += delta
	if elapsed >= 1.0:
		elapsed = 0.0
		_act("/status")


func _leave() -> void:
	if busy:
		return
	if state != "idle":
		await _act("/leave")
		_apply({"state": "idle"})
		return
	back.emit()


func _act(route: String, data := {}) -> void:
	if busy:
		return
	busy = true
	if state == "idle":
		if not Online.set_endpoint(endpoint.text):
			status.text = "Introduce una dirección HTTPS para el servidor."
			busy = false
			return
		status.text = "Conectando…"
		var session := await Online.login()
		if session.has("error"):
			status.text = str(session.error)
			if str(session.error).begins_with("Identidad inválida"):
				Online.reset_identity()
				status.text = "Se restableció la identidad de invitado. Vuelve a intentar."
			busy = false
			return
	if route == "/queue":
		status.text = "Midiendo conexión por UDP…"
		var service := await Online.request("/health", {}, true)
		if service.has("error"):
			status.text = str(service.error)
			busy = false
			return
		data = await Online.measure_connection(str(service.host), int(service.probe_port))
		if data.has("error"):
			status.text = str(data.error)
			busy = false
			return
	var response := await Online.request(route, data)
	busy = false
	if response.has("error"):
		status.text = str(response.error)
		return
	_apply(response)


func _apply(response: Dictionary) -> void:
	state = str(response.state)
	setup.visible = state == "idle"
	leave_button.text = "Volver" if state == "idle" else "Salir de la sala"
	var signature: Array = [state, response.get("owner"), response.get("code"),
		response.get("count"), response.get("choices"), response.get("vote")]
	var redraw := signature != controls
	if redraw:
		controls = signature
		for child in lobby.get_children():
			lobby.remove_child(child)
			child.queue_free()
	match state:
		"idle":
			status.text = "Elige cómo jugar."
		"queue":
			status.text = "Buscando partida · %d ms · %d en cola" % [response.ping, response.waiting]
		"private":
			status.text = "Sala %s · %d/12 jugadores\n%s" % [
				response.code, response.count, _title(response.map, response.mode)]
			if not redraw:
				return
			_button(lobby, "Copiar código", func(): DisplayServer.clipboard_set(response.code))
			if response.owner:
				var start := _button(lobby, "Iniciar partida", func(): _act("/start"))
				var count := int(response.count)
				start.disabled = count < 2 or count % 2 != 0
		"vote":
			status.text = "Vota mapa y modo · %d jugadores · %d s" % [response.count, response.seconds]
			if not redraw:
				return
			for index in response.choices.size():
				var pair: Array = response.choices[index]
				var title := _title(pair[0], pair[1])
				var selected: bool = int(response.vote) == index
				var button := _button(lobby, ("✓ " if selected else "") + title,
					func(): _act("/vote", {"choice": index}))
				button.disabled = selected
		"match":
			if not pending_match:
				pending_match = true
				Online.assignment = response
				get_tree().call_deferred("reload_current_scene")


func _title(map_id: String, mode: String) -> String:
	return MAP_NAMES[MAPS.find(map_id)] + " · " + MODE_NAMES[MODES.find(mode)]
