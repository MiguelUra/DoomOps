extends ColorRect

signal closed

const Classes := preload("res://scripts/loadout_classes.gd")
const OnlineLoadout := preload("res://scripts/online/loadout.gd")
const Menu := preload("res://scripts/ui_style.gd")
const ArmoryPanel := preload("res://scripts/armory_panel.gd")

var store: Classes
var editing := true
var rows := VBoxContainer.new()
var heading: Label
var scroll := ScrollContainer.new()
var picker := OptionButton.new()
var editor := VBoxContainer.new()
var summary: Label
var preview_title: Label
var feedback: Label
var transition_label: Label
var equip_action: Button
var applied_slot := -1
var online_context := false
var class_name_field := LineEdit.new()
var options: Dictionary = {}
var bonus_options: Dictionary = {}
var armory_panels: Dictionary = {}


func _ready() -> void:
	color = Color("#101915ed")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	center.add_child(scroll)
	get_viewport().size_changed.connect(_resize_scroll)
	_resize_scroll()
	rows.add_theme_constant_override("separation", 14)
	scroll.add_child(rows)
	heading = Menu.text(rows, "", 49, Menu.TEXT, true)
	transition_label = Menu.text(rows, "", 19, Menu.GOLD)
	Menu.section_rule(rows, Menu.GOLD)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	rows.add_child(columns)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.size_flags_stretch_ratio = 1.7
	controls.add_theme_constant_override("separation", 8)
	columns.add_child(controls)
	picker.custom_minimum_size.y = 45
	Menu.style_button(picker)
	controls.add_child(picker)
	picker.item_selected.connect(func(_index): _show_preset())
	controls.add_child(editor)
	editor.add_theme_constant_override("separation", 4)
	class_name_field.custom_minimum_size.y = 34
	class_name_field.max_length = 24
	class_name_field.placeholder_text = "Nombre de la clase"
	editor.add_child(class_name_field)
	_add_option("primary", "Principal", Classes.PRIMARY)
	_add_armory("primary", "Personalizar arma principal")
	_add_option("secondary", "Secundaria", Classes.SECONDARY)
	_add_armory("secondary", "Personalizar arma secundaria")
	var melee_row := HBoxContainer.new()
	editor.add_child(melee_row)
	var melee_label := Menu.text(melee_row, "Cuerpo a cuerpo", 16, Menu.MUTED)
	melee_label.custom_minimum_size.x = 185
	Menu.text(melee_row, "Cuchillo · 3", 16, Menu.TEXT)
	_add_option("grenade", "Granada", range(Classes.GRENADES.size()))
	Menu.section_rule(editor)
	Menu.text(editor, "Bonificaciones", 22, Menu.ACCENT, true)
	for category: String in Classes.Bonuses.TITLES:
		_add_bonus_option(category)
	var summary_panel := PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", Menu.surface(Menu.PANEL, Menu.STROKE, 5, 21))
	summary_panel.custom_minimum_size.x = 335
	summary_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	columns.add_child(summary_panel)
	var preview := VBoxContainer.new()
	preview.add_theme_constant_override("separation", 10)
	summary_panel.add_child(preview)
	preview_title = Menu.text(preview, "Equipamiento", 26, Menu.TEXT, true)
	Menu.section_rule(preview)
	summary = Menu.text(preview, "", 16, Menu.MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback = Menu.text(controls, "", 16, Menu.ACCENT)
	feedback.hide()
	var button := Button.new()
	button.text = "Guardar y equipar"
	button.custom_minimum_size.y = 36
	Menu.style_button(button, true)
	editor.add_child(button)
	button.pressed.connect(_save_edits)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	controls.add_child(actions)
	equip_action = Button.new()
	equip_action.custom_minimum_size.y = 44
	Menu.style_button(equip_action, true)
	equip_action.pressed.connect(_equip_saved)
	actions.add_child(equip_action)
	var back := Button.new()
	back.text = "Volver"
	back.custom_minimum_size.y = 44
	Menu.style_button(back)
	back.pressed.connect(func(): closed.emit())
	actions.add_child(back)
	hide()


func _resize_scroll() -> void:
	var available := get_viewport_rect().size - Vector2(28, 24)
	scroll.custom_minimum_size = available.min(Vector2(1100, 800))
	rows.custom_minimum_size.x = scroll.custom_minimum_size.x - 20.0


func _add_option(key: String, title: String, ids: Array) -> void:
	var row := HBoxContainer.new()
	editor.add_child(row)
	var label := Menu.text(row, title, 17, Menu.MUTED)
	label.custom_minimum_size.x = 185
	var choice := OptionButton.new()
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.custom_minimum_size.y = 32
	Menu.style_button(choice)
	row.add_child(choice)
	var weapons := Classes.Weapon.loadout()
	for id in ids:
		var item: String
		if key == "grenade":
			item = Classes.GRENADES[id]
		else:
			item = weapons[id].display
		choice.add_item(item, id)
	options[key] = choice
	choice.item_selected.connect(func(_index):
		if armory_panels.has(key):
			_load_armory(key, {})
		_refresh_stats())


func _add_armory(side: String, label: String) -> void:
	var button := Button.new()
	button.text = label
	Menu.style_button(button)
	editor.add_child(button)
	var panel := ArmoryPanel.new()
	editor.add_child(panel)
	panel.details.hide()
	panel.hide()
	armory_panels[side] = panel
	button.pressed.connect(func(): panel.visible = not panel.visible)
	panel.changed.connect(_refresh_stats)


func _load_armory(side: String, parts: Dictionary) -> void:
	var slot: int = options[side].get_selected_id()
	var panel: ArmoryPanel = armory_panels[side]
	var base := OnlineLoadout.arsenal() if online_context else Classes.Weapon.loadout()
	panel.configure(base[slot], parts, 2 if side == "primary" else 1)


func open(classes: Classes, can_edit: bool, active_slot := -1, online := false) -> void:
	store = classes
	editing = can_edit
	applied_slot = active_slot
	online_context = online
	heading.text = "Personalizar clases" if editing else "Clase para la próxima vida"
	equip_action.text = "Equipar arsenal" if editing else "Programar clase"
	_refresh_picker(maxi(0, store.selected) if editing else store.selected)
	_show_preset()
	show()
	_resize_scroll()
	picker.grab_focus()


func _add_bonus_option(category: String) -> void:
	var row := HBoxContainer.new()
	editor.add_child(row)
	var label := Menu.text(row, Classes.Bonuses.TITLES[category], 17, Menu.MUTED)
	label.custom_minimum_size.x = 185
	var choice := OptionButton.new()
	choice.custom_minimum_size.y = 32
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.fit_to_longest_item = false
	choice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Menu.style_button(choice)
	row.add_child(choice)
	choice.add_item("Sin bonificación")
	choice.set_item_metadata(0, "")
	for id: String in Classes.Bonuses.CATALOG[category]:
		var bonus: Array = Classes.Bonuses.CATALOG[category][id]
		var detail := Classes.Bonuses.description(bonus)
		choice.add_item("%s · %s" % [bonus[0], detail])
		choice.set_item_metadata(choice.item_count - 1, id)
		choice.get_popup().set_item_tooltip(choice.item_count - 1, detail)
	bonus_options[category] = choice
	choice.item_selected.connect(func(_index): _refresh_stats())


func _refresh_picker(slot: int) -> void:
	picker.clear()
	for index in range(-1, store.presets.size()):
		var status := ""
		if editing and index == store.selected:
			status = " · Seleccionada"
		elif not editing:
			if index == applied_slot:
				status = " · En uso"
			elif index == store.selected:
				status = " · Próxima vida"
		picker.add_item(store.slot_name(index) + status)
	picker.select(slot + 1)


func _show_preset() -> void:
	feedback.text = ""
	feedback.hide()
	transition_label.visible = not editing
	if editing and online_context:
		transition_label.visible = true
		transition_label.text = "El servidor aplica las armas y accesorios de esta clase."
	if not editing:
		var scheduled := "Programada · " + store.slot_name(store.selected)
		if store.selected == applied_slot:
			scheduled = "Sin cambio programado"
		transition_label.text = "En uso · %s    |    %s" % [store.slot_name(applied_slot), scheduled]
	editor.visible = editing and picker.selected > 0
	equip_action.visible = not editor.visible
	preview_title.text = store.slot_name(picker.selected - 1)
	if picker.selected > 0:
		var preset := store.presets[picker.selected - 1]
		class_name_field.text = preset.name
		for key in options:
			var choice: OptionButton = options[key]
			choice.select(choice.get_item_index(preset[key]))
		for side: String in armory_panels:
			_load_armory(side, preset.get(side + "_parts", {}))
		for category: String in bonus_options:
			var choice: OptionButton = bonus_options[category]
			choice.select(0)
			for index in range(1, choice.item_count):
				if choice.get_item_metadata(index) == preset.get("bonuses", {}).get(category, ""):
					choice.select(index)
					break
	_refresh_stats()


func _refresh_stats() -> void:
	if picker.selected == 0:
		summary.text = "M4A1, MP5, 1911 y escopeta de serie." if online_context else \
			"Armas disponibles por ranura.\nCuchillo · 7\nGranada de fragmentación · G"
		return
	var lines := PackedStringArray()
	var grenade_id: int = options.grenade.get_selected_id()
	var selected_bonuses := {}
	for category: String in bonus_options:
		var bonus: OptionButton = bonus_options[category]
		selected_bonuses[category] = bonus.get_item_metadata(bonus.selected)
	var bonus_values := Classes.Bonuses.resolve({} if online_context else selected_bonuses, grenade_id)
	for key in ["primary", "secondary"]:
		var panel: ArmoryPanel = armory_panels[key]
		var data: Classes.Weapon.Data = Classes.resolve(panel.base, panel.parts, panel.limit).data
		var equipment_names := PackedStringArray()
		for slot in ["muzzle", "magazine", "aux"]:
			if panel.parts.has(slot):
				equipment_names.append(Classes.Armory.PARTS[panel.parts[slot]].label)
		if not lines.is_empty():
			lines.append("")
		if data.burst_size > 1:
			lines.append("%s · Ráfagas de %d · %d dpm dentro de la ráfaga" % [data.display, data.burst_size, data.rpm])
		else:
			lines.append("%s · %d dpm" % [data.display, data.rpm])
		if data.shell_reload:
			lines.append("Hasta %.2f × %d por disparo" % [data.damage + data.close_pellet_bonus, data.pellets])
		elif data.far_damage > 0.0:
			lines.append("%.1f → %.1f daño · caída %.0f–%.0f m" %
				[data.damage, data.far_damage, data.falloff_range.x, data.falloff_range.y])
		else:
			lines.append("%.1f daño · %.0f m alcance máx." % [data.damage, data.range])
		if not equipment_names.is_empty():
			lines.append(" · ".join(equipment_names))
		if editing:
			lines.append(Classes.Armory.description(panel.base, data, panel.parts, bonus_values))
		else:
			lines.append(Classes.Armory.optic_name(data.id, panel.parts.get("optic", "")))
			lines.append("%d cartuchos" % data.mag)
	if online_context:
		summary.text = "\n".join(lines)
		return
	if not editing:
		lines.append("\nCuerpo a cuerpo · Cuchillo")
	var grenade: OptionButton = options.grenade
	var equipment: OptionButton = bonus_options.equipment
	for index in range(1, equipment.item_count):
		var allowed := Classes.Bonuses.is_available(equipment.get_item_metadata(index), grenade.get_selected_id())
		equipment.set_item_disabled(index, not allowed)
		if equipment.selected == index and not allowed:
			equipment.select(0)
	if not editing:
		for category: String in bonus_options:
			var choice: OptionButton = bonus_options[category]
			if choice.selected > 0:
				lines.append(Classes.Bonuses.TITLES[category] + " · " + choice.get_item_text(choice.selected))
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
	for side: String in armory_panels:
		var panel: ArmoryPanel = armory_panels[side]
		preset[side + "_parts"] = panel.parts.duplicate()
	var bonuses := {}
	for category: String in bonus_options:
		var choice: OptionButton = bonus_options[category]
		bonuses[category] = choice.get_item_metadata(choice.selected)
	preset.bonuses = Classes.Bonuses.valid_selection(bonuses, preset.grenade)
	if preset.primary == preset.secondary:
		feedback.text = "Elige una secundaria distinta del arma principal."
		feedback.show()
		return
	store.presets[slot] = preset
	if _select(slot):
		_refresh_picker(slot)
		_show_preset()
		feedback.text = "Clase guardada y equipada."
		feedback.show()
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
	feedback.show()
	return false
