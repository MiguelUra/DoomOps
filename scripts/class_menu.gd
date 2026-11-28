extends ColorRect

signal closed

const Classes := preload("res://scripts/loadout_classes.gd")
const Menu := preload("res://scripts/main_menu.gd")

var store: Classes
var editing := true
var rows := VBoxContainer.new()
var heading: Label
var picker := OptionButton.new()
var editor := VBoxContainer.new()
var summary: Label
var feedback: Label
var class_name_field := LineEdit.new()
var options: Dictionary = {}


func _ready() -> void:
	color = Color("#0c141dfc")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(730, 715)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)
	rows.custom_minimum_size.x = 710
	rows.add_theme_constant_override("separation", 10)
	scroll.add_child(rows)
	heading = Menu._text(rows, "", 31, Menu.TEXT)
	picker.custom_minimum_size.y = 36
	Menu.style_button(picker)
	rows.add_child(picker)
	picker.item_selected.connect(func(_index): _show_preset())
	rows.add_child(editor)
	editor.add_theme_constant_override("separation", 6)
	class_name_field.custom_minimum_size.y = 34
	class_name_field.max_length = 24
	class_name_field.placeholder_text = "Nombre de la clase"
	editor.add_child(class_name_field)
	_add_option("primary", "Principal", Classes.PRIMARY)
	_add_option("primary_mod", "Accesorio principal", range(Classes.ATTACHMENTS.size()))
	_add_option("optic", "Mira del M4A1", range(Classes.OPTICS.size()))
	_add_option("secondary", "Secundaria", Classes.SECONDARY)
	_add_option("secondary_mod", "Accesorio secundario", range(Classes.ATTACHMENTS.size()))
	var melee_row := HBoxContainer.new()
	editor.add_child(melee_row)
	var melee_label := Menu._text(melee_row, "Cuerpo a cuerpo", 16, Menu.TEXT)
	melee_label.custom_minimum_size.x = 185
	Menu._text(melee_row, "Cuchillo · 3", 16, Menu.TEXT)
	_add_option("grenade", "Granada", range(Classes.GRENADES.size()))
	summary = Menu._text(rows, "", 15, Menu.TEXT)
	feedback = Menu._text(rows, "", 14, Menu.ACCENT)
	var button := Button.new()
	button.text = "Guardar y equipar"
	button.custom_minimum_size.y = 36
	Menu.style_button(button, true)
	editor.add_child(button)
	button.pressed.connect(_save_edits)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	for text in ["Equipar clase", "Volver"]:
		var action := Button.new()
		action.text = text
		action.custom_minimum_size = Vector2(140, 34)
		Menu.style_button(action)
		actions.add_child(action)
		action.pressed.connect(_equip_saved if text == "Equipar clase" else func(): closed.emit())
	hide()


func _add_option(key: String, title: String, ids: Array) -> void:
	var row := HBoxContainer.new()
	editor.add_child(row)
	var label := Menu._text(row, title, 16, Menu.TEXT)
	label.custom_minimum_size.x = 185
	var choice := OptionButton.new()
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.custom_minimum_size.y = 32
	Menu.style_button(choice)
	row.add_child(choice)
	var weapons := Classes.Weapon.loadout()
	for id in ids:
		var item: String
		if key.ends_with("_mod"):
			item = Classes.ATTACHMENTS[id]
		elif key == "optic":
			item = Classes.OPTICS[id]
		elif key == "grenade":
			item = Classes.GRENADES[id]
		else:
			item = weapons[id].display
		choice.add_item(item, id)
	options[key] = choice
	choice.item_selected.connect(func(_index): _refresh_stats())


func open(classes: Classes, can_edit: bool) -> void:
	store = classes
	editing = can_edit
	heading.text = "Personalizar clases" if editing else "Clase para la próxima vida"
	_refresh_picker(maxi(0, store.selected) if editing else store.selected)
	_show_preset()
	show()
	picker.grab_focus()


func _refresh_picker(slot: int) -> void:
	picker.clear()
	picker.add_item("Arsenal original" + (" · equipado" if store.selected < 0 else ""))
	for index in store.presets.size():
		picker.add_item(store.presets[index].name + (" · equipada" if index == store.selected else ""))
	picker.select(slot + 1)


func _show_preset() -> void:
	feedback.text = ""
	editor.visible = editing and picker.selected > 0
	if picker.selected > 0:
		var preset := store.presets[picker.selected - 1]
		class_name_field.text = preset.name
		for key in options:
			var choice: OptionButton = options[key]
			choice.select(choice.get_item_index(preset[key]))
	_refresh_stats()


func _refresh_stats() -> void:
	if picker.selected == 0:
		summary.text = "M4A1 · MP5 · 1911 · Escopeta · AK-47 · Francotirador\nCuchillo · 7\nGranada de fragmentación · G"
		return
	var optic_choice: OptionButton = options.optic
	var is_m4: bool = options.primary.get_selected_id() == 0
	optic_choice.get_parent().visible = is_m4
	var lines := PackedStringArray()
	for key in ["primary", "secondary"]:
		var choice: OptionButton = options[key]
		var mod_choice: OptionButton = options[key + "_mod"]
		var data := Classes.Weapon.loadout()[choice.get_selected_id()]
		Classes.configure(data, mod_choice.get_selected_id())
		var damage := "%.1f × %d" % [data.damage, data.pellets] if data.pellets > 1 else str(data.damage)
		lines.append("%s   ·   %s daño   ·   %d dpm   ·   %d m   ·   %d cart.   ·   %.2f s%s" % [
			data.display, damage, data.rpm, data.range, data.mag, data.reload_time,
			"/cart." if data.shell_reload else ""])
		lines.append("   %s · Dispersión %.2f° cadera / %.2f° mira   ·   retroceso %.2f°   ·   FOV %d°" % [
			Classes.ATTACHMENTS[mod_choice.get_selected_id()], rad_to_deg(data.spread_hip), rad_to_deg(data.spread_ads), rad_to_deg(data.recoil_pitch), data.ads_fov])
	if is_m4:
		lines.append("Mira del M4A1 · " + Classes.OPTICS[optic_choice.get_selected_id()])
	if not editing:
		lines.append("Cuerpo a cuerpo · Cuchillo · 3")
	var grenade: OptionButton = options.grenade
	lines.append("Mantén y suelta G · Fragmentación: daño en área" if grenade.get_selected_id() == 0
		else "Mantén y suelta G · Aturdidora: ralentiza e interrumpe ataques")
	summary.text = "\n".join(lines)


func _save_edits() -> void:
	var slot := picker.selected - 1
	var original := store.presets[slot]
	var preset := original.duplicate()
	var name := class_name_field.text.strip_edges()
	preset.name = "Clase %d" % (slot + 1) if name.is_empty() else name
	for key in options:
		preset[key] = options[key].get_selected_id()
	if preset.primary == preset.secondary:
		feedback.text = "Elige una secundaria distinta del arma principal."
		return
	store.presets[slot] = preset
	if _select(slot):
		_refresh_picker(slot)
		_show_preset()
		feedback.text = "Clase guardada y equipada."
	else:
		store.presets[slot] = original


func _equip_saved() -> void:
	if _select(picker.selected - 1):
		closed.emit()


func _select(slot: int) -> bool:
	var previous := store.selected
	store.selected = slot
	if store.save() == OK:
		return true
	store.selected = previous
	feedback.text = "No se pudo guardar la configuración."
	return false
