extends ColorRect

signal closed

const Classes := preload("res://scripts/loadout_classes.gd")
const OnlineLoadout := preload("res://scripts/online/loadout.gd")
const UI := preload("res://scripts/ui_style.gd")
const Preview := preload("res://scripts/weapon_gallery_preview.gd")
const Armory := Classes.Armory

const CATEGORIES := {
	"Fusiles": ["rifle", "ak", "sierra", "vertice"],
	"Subfusiles": ["smg"],
	"Escopetas": ["shotgun", "cenzontle"],
	"Precisión": ["sniper", "svd"],
	"Apoyo": ["arista"],
	"Pistolas": ["pistol", "condor"],
}
const PART_LABELS := {"optic": "Óptica", "muzzle": "Boca", "magazine": "Cargador", "aux": "Auxiliar"}
const BACKGROUND := Color("#111815")
const SURFACE := Color("#192421")
const CARD := Color("#23322c")
const HEADER := Color("#f1e9d8")

enum Page { WEAPONS, ATTACHMENTS, EQUIPMENT }

var store: Classes
var weapons: Array[Classes.Weapon.Data]
var draft: Dictionary = {}
var slot := -1
var applied_slot := -1
var editing := true
var online_context := false
var side := "primary"
var page := Page.WEAPONS
var category := ""
var attachment_slot := "optic"

var title: Label
var transition: Label
var classes_bar := HBoxContainer.new()
var slot_buttons: Dictionary = {}
var class_name_field: LineEdit
var equipment_summary: Label
var equipment_button: Button
var preview: Preview
var weapon_group: Label
var weapon_title: Label
var weapon_role: Label
var stats: Dictionary = {}
var stats_detail: Label
var parts_label: Label
var browser: VBoxContainer
var browse_tabs: HBoxContainer
var weapons_tab: Button
var attachments_tab: Button
var filter_bar: HFlowContainer
var catalog_title: Label
var catalog_scroll: ScrollContainer
var catalog: VBoxContainer
var catalog_grid: GridContainer
var feedback: Label
var confirm: Button


func _ready() -> void:
	color = BACKGROUND
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + edge, 34)
	for edge in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 23)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	margin.add_child(layout)
	title = UI.text(layout, "Clases", 43, HEADER, true)
	transition = UI.text(layout, "", 17, UI.MUTED)
	classes_bar.add_theme_constant_override("separation", 8)
	layout.add_child(classes_bar)
	UI.section_rule(layout, UI.GOLD)

	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation", 13)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(main)
	_build_rail(main)
	_build_preview(main)
	_build_browser(main)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	layout.add_child(footer)
	var back := _button(footer, "Volver", func(): closed.emit())
	back.custom_minimum_size = Vector2(140, 44)
	feedback = UI.text(footer, "", 17, UI.ACCENT)
	feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feedback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	confirm = _button(footer, "Guardar y equipar", _confirm, true)
	confirm.custom_minimum_size = Vector2(230, 44)
	hide()


func _build_rail(parent: HBoxContainer) -> void:
	var rail := _panel(parent, SURFACE, 15)
	rail.get_parent().custom_minimum_size.x = 225
	UI.text(rail, "Equipamiento", 25, HEADER, true)
	UI.section_rule(rail)
	class_name_field = LineEdit.new()
	class_name_field.custom_minimum_size.y = 38
	class_name_field.max_length = 24
	class_name_field.placeholder_text = "Nombre de la clase"
	class_name_field.text_changed.connect(func(value: String): draft.name = value)
	rail.add_child(class_name_field)
	for key in ["primary", "secondary"]:
		var label := _side_label(key)
		UI.text(rail, label, 15, UI.MUTED)
		var choice := _button(rail, "", _select_side.bind(key))
		choice.custom_minimum_size.y = 48
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		slot_buttons[key] = choice
	UI.section_rule(rail)
	equipment_button = _button(rail, "Granada y bonificaciones", _show_equipment)
	equipment_button.custom_minimum_size.y = 50
	equipment_summary = UI.text(rail, "", 15, UI.MUTED)
	equipment_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_preview(parent: HBoxContainer) -> void:
	var showcase := _panel(parent, Color("#202d27"), 18)
	showcase.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	showcase.get_parent().size_flags_stretch_ratio = 1.5
	showcase.get_parent().custom_minimum_size.x = 375
	weapon_group = UI.text(showcase, "", 16, UI.GOLD)
	weapon_title = UI.text(showcase, "", 41, HEADER, true)
	weapon_role = UI.text(showcase, "", 16, UI.MUTED)
	weapon_role.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.surface(Color("#2a3b32"), Color("#4b6155"), 4, 0))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size.y = 180
	showcase.add_child(frame)
	preview = Preview.new()
	preview.interactive = true
	frame.add_child(preview)
	preview.tooltip_text = "Arrastra para girar el modelo"
	var instruction := UI.text(preview, "Arrastra para girar", 14, UI.MUTED)
	instruction.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	instruction.position = Vector2(11, -27)

	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 7)
	showcase.add_child(stat_row)
	for key in ["Daño", "Cadencia", "Capacidad"]:
		var stat := _panel(stat_row, BACKGROUND, 11)
		stat.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats[key] = UI.text(stat, "", 24, HEADER, true)
		UI.text(stat, key, 14, UI.MUTED)
	parts_label = UI.text(showcase, "", 16, UI.GOLD)
	parts_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.custom_minimum_size.y = 97
	showcase.add_child(detail_scroll)
	stats_detail = UI.text(detail_scroll, "", 15, UI.MUTED)
	stats_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_browser(parent: HBoxContainer) -> void:
	browser = _panel(parent, SURFACE, 15)
	browser.get_parent().custom_minimum_size.x = 430
	browser.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	browse_tabs = HBoxContainer.new()
	browser.add_child(browse_tabs)
	weapons_tab = _button(browse_tabs, "Armas", _set_page.bind(Page.WEAPONS))
	attachments_tab = _button(browse_tabs, "Accesorios", _set_page.bind(Page.ATTACHMENTS))
	for tab in [weapons_tab, attachments_tab]:
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 42
	filter_bar = HFlowContainer.new()
	filter_bar.add_theme_constant_override("h_separation", 6)
	filter_bar.add_theme_constant_override("v_separation", 6)
	browser.add_child(filter_bar)
	catalog_title = UI.text(browser, "", 22, HEADER, true)
	catalog_scroll = ScrollContainer.new()
	catalog_scroll.follow_focus = true
	catalog_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	catalog_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	browser.add_child(catalog_scroll)
	catalog = VBoxContainer.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.add_theme_constant_override("separation", 8)
	catalog_scroll.add_child(catalog)


func open(classes: Classes, can_edit: bool, active_slot := -1, online := false) -> void:
	store = classes
	editing = can_edit
	applied_slot = active_slot
	online_context = online
	weapons = OnlineLoadout.arsenal() if online else Classes.Weapon.loadout()
	title.text = "Editor de clases" if editing else "Clase para la próxima vida"
	show()
	_load_class(maxi(0, store.selected) if editing else store.selected)
	var active: Control = classes_bar.get_child(slot + 1)
	active.grab_focus()


func _load_class(index: int) -> void:
	slot = index
	draft = store.presets[slot].duplicate(true) if slot >= 0 else {}
	side = "primary"
	category = _category_for(_weapon().id)
	page = Page.WEAPONS
	attachment_slot = "optic"
	feedback.text = ""
	_refresh_classes()
	_refresh()


func _refresh_classes() -> void:
	_clear(classes_bar)
	for index in range(-1, store.presets.size()):
		var name := store.slot_name(index)
		if not editing and index == applied_slot:
			name += " · En uso"
		elif not editing and index == store.selected:
			name += " · Programada"
		var button := _button(classes_bar, name, _switch_class.bind(index), index == slot)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 44
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = name


func _switch_class(index: int) -> void:
	if index == slot:
		return
	_load_class(index)
	(classes_bar.get_child(slot + 1) as Button).grab_focus()


func _select_side(key: String) -> void:
	side = key
	category = _category_for(_weapon().id)
	if page == Page.EQUIPMENT:
		page = Page.WEAPONS
	_refresh()


func _show_equipment() -> void:
	_set_page(Page.EQUIPMENT)


func _set_page(next: Page) -> void:
	page = next
	_refresh()


func _refresh() -> void:
	if not editing:
		transition.text = "En uso · %s     |     Próxima vida · %s" % [
			store.slot_name(applied_slot), store.slot_name(store.selected)]
	else:
		transition.text = "Armamento y accesorios para partidas online" if online_context else "Armas, accesorios y equipo de tus clases"
	for key: String in slot_buttons:
		var button: Button = slot_buttons[key]
		button.text = weapons[int(draft.get(key, 0 if key == "primary" else 2))].display
		UI.style_button(button, key == side and page != Page.EQUIPMENT)
	class_name_field.visible = editing and slot >= 0
	class_name_field.text = draft.get("name", "")
	equipment_button.visible = editing and slot >= 0
	UI.style_button(equipment_button, page == Page.EQUIPMENT)
	_refresh_equipment_summary()
	confirm.text = ("Equipar arsenal" if slot < 0 else "Guardar y equipar") if editing else "Programar clase"
	_refresh_preview()
	_refresh_catalog()


func _refresh_preview() -> void:
	var base := _weapon()
	var mounted := _parts()
	var data: Classes.Weapon.Data = Classes.resolve(base, mounted, _limit()).data
	preview.show_build(base.id, mounted)
	weapon_group.text = "%s  /  %s" % [_side_label(side), _category_for(base.id)]
	weapon_title.text = base.display
	weapon_role.text = base.role
	weapon_role.visible = not base.role.is_empty()
	stats["Daño"].text = "%s × %d" % [String.num(data.damage + data.close_pellet_bonus, 1), data.pellets] \
		if data.pellets > 1 else String.num(data.damage, 1)
	stats["Cadencia"].text = "%d dpm" % roundi(data.rpm)
	stats["Capacidad"].text = "%d" % data.mag
	var labels := PackedStringArray()
	for key in Armory.SLOTS:
		if mounted.has(key):
			labels.append(Armory.PARTS[mounted[key]].label)
	parts_label.text = " · ".join(labels) if not labels.is_empty() else "Configuración de serie"
	parts_label.tooltip_text = parts_label.text
	var bonuses := Classes.Bonuses.resolve({} if online_context else draft.get("bonuses", {}), draft.get("grenade", 0))
	var range_detail := "Alcance máx. %.0f m" % data.range
	if data.far_damage > 0.0:
		range_detail = "Caída de daño %.0f–%.0f m · %.1f de daño lejano" % [
			data.falloff_range.x, data.falloff_range.y, data.far_damage]
	if data.burst_size > 1:
		range_detail += " · Ráfagas de %d" % data.burst_size
	stats_detail.text = range_detail + "\n" + Armory.description(base, data, mounted, bonuses)


func _refresh_equipment_summary() -> void:
	equipment_summary.visible = not online_context
	equipment_summary.text = "Cuchillo · %s" % Classes.GRENADES[draft.get("grenade", 0)]


func _refresh_catalog() -> void:
	_clear(filter_bar)
	_clear(catalog)
	catalog_scroll.scroll_vertical = 0
	var can_modify := editing and slot >= 0
	browse_tabs.visible = can_modify
	filter_bar.visible = can_modify and page != Page.EQUIPMENT
	UI.style_button(weapons_tab, page == Page.WEAPONS)
	UI.style_button(attachments_tab, page == Page.ATTACHMENTS)
	if not can_modify:
		_show_summary()
		return
	match page:
		Page.WEAPONS:
			_browse_weapons()
		Page.ATTACHMENTS:
			_browse_parts()
		Page.EQUIPMENT:
			_edit_equipment()


func _browse_weapons() -> void:
	var available := Classes.PRIMARY if side == "primary" else Classes.SECONDARY
	var categories: Array[String] = []
	for index: int in available:
		var group := _category_for(weapons[index].id)
		if group not in categories:
			categories.append(group)
	for group: String in CATEGORIES.keys() + ["Otras"]:
		if group in categories:
			_filter(group, category == group, _set_category.bind(group))
	catalog_title.text = "%s · %s" % [_side_label(side), category]
	_grid()
	for index: int in available:
		var data := weapons[index]
		if _category_for(data.id) != category:
			continue
		var selected: bool = draft[side] == index
		var occupied: bool = draft["secondary" if side == "primary" else "primary"] == index
		var detail := "En la otra ranura" if occupied else ("Equipada" if selected else "%d dpm  ·  %d cartuchos" % [roundi(data.rpm), data.mag])
		_card(data.display, detail, data.id, _parts() if selected else {}, "", selected, occupied,
			_choose_weapon.bind(index))


func _set_category(group: String) -> void:
	category = group
	_refresh_catalog()
	_focus_selected(filter_bar, group)


func _choose_weapon(index: int) -> void:
	if draft[side] != index:
		draft[side] = index
		draft[side + "_parts"] = {}
		feedback.text = ""
		_refresh()
		_focus_selected(catalog_grid, weapons[index].display)


func _browse_parts() -> void:
	var base := _weapon()
	var equipped := _parts()
	for part_slot: String in Armory.SLOTS:
		_filter(PART_LABELS[part_slot], attachment_slot == part_slot, _set_part_slot.bind(part_slot))
	catalog_title.text = "%s · %d/%d funcionales" % [
		Armory.SLOTS[attachment_slot], Armory.budget(equipped), _limit()]
	_grid()
	var current: String = equipped.get(attachment_slot, "")
	var stock := equipped.duplicate()
	stock.erase(attachment_slot)
	var stock_label := Armory.optic_name(base.id, Armory.default_optic(base.id)) 		if attachment_slot == "optic" else "Sin pieza"
	_card(stock_label, "Equipada" if current.is_empty() else "De serie", base.id, stock,
		attachment_slot if attachment_slot == "optic" or attachment_slot == "magazine" else "", current.is_empty(),
		false, _choose_part.bind(""))

	for id: String in Armory.PARTS:
		var part: Dictionary = Armory.PARTS[id]
		if part.slot != attachment_slot or id == Armory.default_optic(base.id) or not Armory.supports(base.id, id):
			continue
		var candidate := stock.duplicate()
		candidate[attachment_slot] = id
		var blocked := Armory.budget(candidate) > _limit()
		var detail := "Equipada" if id == current else ("Sin cupo libre" if blocked else (
			"Sin coste" if int(part.get("cost", 0)) == 0 else "1 cupo funcional"))
		_card(part.label, detail, base.id, candidate, attachment_slot, id == current, blocked, _choose_part.bind(id))


func _set_part_slot(part_slot: String) -> void:
	attachment_slot = part_slot
	_refresh_catalog()
	_focus_selected(filter_bar, PART_LABELS[part_slot])


func _choose_part(id: String) -> void:
	var candidate := _parts().duplicate()
	if id.is_empty():
		candidate.erase(attachment_slot)
	else:
		candidate[attachment_slot] = id
	var validated := Armory.validate(_weapon().id, candidate, _limit())
	if validated != candidate or candidate == _parts():
		return
	draft[side + "_parts"] = validated
	_refresh()
	var chosen: String = Armory.PARTS[id].label if not id.is_empty() else (
		Armory.optic_name(_weapon().id, Armory.default_optic(_weapon().id)) if attachment_slot == "optic" else "Sin pieza")
	_focus_selected(catalog_grid, chosen)


func _edit_equipment() -> void:
	catalog_title.text = "Equipo de la clase"
	if online_context:
		var note := UI.text(catalog, "La granada y las bonificaciones se aplican en partidas locales.", 15, UI.MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.text(catalog, "Granada", 17, UI.MUTED)
	for index in Classes.GRENADES.size():
		_button(catalog, Classes.GRENADES[index], _choose_grenade.bind(index), draft.grenade == index)
	UI.section_rule(catalog)
	for key: String in Classes.Bonuses.TITLES:
		UI.text(catalog, Classes.Bonuses.TITLES[key], 16, UI.GOLD)
		var options := OptionButton.new()
		options.fit_to_longest_item = false
		options.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		options.custom_minimum_size.y = 39
		UI.style_button(options)
		options.add_item("Sin bonificación")
		options.set_item_metadata(0, "")
		for id: String in Classes.Bonuses.CATALOG[key]:
			var bonus: Array = Classes.Bonuses.CATALOG[key][id]
			var index := options.item_count
			options.add_item(bonus[0])
			options.set_item_metadata(index, id)
			options.set_item_disabled(index, not Classes.Bonuses.is_available(id, draft.grenade))
			if draft.bonuses.get(key, "") == id:
				options.select(index)
		catalog.add_child(options)
		var hint := UI.text(catalog, _bonus_detail(key, draft.bonuses.get(key, "")), 15, UI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.visible = not hint.text.is_empty()
		options.item_selected.connect(_choose_bonus.bind(options, key, hint))


func _choose_grenade(index: int) -> void:
	draft.grenade = index
	draft.bonuses = Classes.Bonuses.valid_selection(draft.bonuses, index)
	_refresh_equipment_summary()
	_refresh_catalog()
	_focus_selected(catalog, Classes.GRENADES[index])


func _choose_bonus(index: int, options: OptionButton, key: String, hint: Label) -> void:
	var id: String = options.get_item_metadata(index)
	if id.is_empty():
		draft.bonuses.erase(key)
	else:
		draft.bonuses[key] = id
	hint.text = _bonus_detail(key, id)
	hint.visible = not hint.text.is_empty()
	_refresh_preview()


func _bonus_detail(key: String, id: String) -> String:
	return "" if id.is_empty() else Classes.Bonuses.description(Classes.Bonuses.CATALOG[key][id])


func _show_summary() -> void:
	catalog_title.text = store.slot_name(slot)
	if slot < 0:
		var original := "M4A1, MP5, 1911 y escopeta de serie." if online_context else "Arsenal de serie y dispositivos de equipo."
		_summary_line("Arsenal original", original)
	else:
		for key in ["primary", "secondary"]:
			var labels := PackedStringArray()
			var installed: Dictionary = draft[key + "_parts"]
			for accessory in installed.values():
				labels.append(Armory.PARTS[accessory].label)
			_summary_line(weapons[draft[key]].display, " · ".join(labels) if not labels.is_empty() else "De serie")
	if not online_context:
		_summary_line("Equipo", "Cuchillo · " + Classes.GRENADES[draft.get("grenade", 0)])
		for key: String in draft.get("bonuses", {}):
			var entry: Array = Classes.Bonuses.CATALOG[key][draft.bonuses[key]]
			_summary_line(entry[0], Classes.Bonuses.description(entry))


func _summary_line(heading: String, detail: String) -> void:
	var row := _panel(catalog, CARD, 13)
	UI.text(row, heading, 21, HEADER, true)
	var description := UI.text(row, detail, 16, UI.MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _confirm() -> void:
	var previous_selection := store.selected
	var previous_class: Dictionary
	if editing and slot >= 0:
		previous_class = store.presets[slot]
		var name := String(draft.name).strip_edges()
		draft.name = "Clase %d" % (slot + 1) if name.is_empty() else name
		draft.bonuses = Classes.Bonuses.valid_selection(draft.bonuses, draft.grenade)
		store.presets[slot] = draft.duplicate(true)
	store.selected = slot
	if store.save() != OK:
		store.selected = previous_selection
		if editing and slot >= 0:
			store.presets[slot] = previous_class
		feedback.text = "No se pudo guardar la clase."
		return
	if editing and slot >= 0:
		_refresh_classes()
		class_name_field.text = draft.name
		feedback.text = "Clase guardada y equipada."
	else:
		closed.emit()


func _weapon() -> Classes.Weapon.Data:
	return weapons[int(draft.get(side, 0 if side == "primary" else 2))]


func _parts() -> Dictionary:
	return draft.get(side + "_parts", {})


func _limit() -> int:
	return 2 if side == "primary" else 1


func _side_label(key: String) -> String:
	return "Principal" if key == "primary" else "Secundaria"


func _category_for(id: String) -> String:
	for group: String in CATEGORIES:
		if id in CATEGORIES[group]:
			return group
	return "Otras"


func _panel(parent: Control, fill: Color, padding: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.surface(fill, UI.STROKE, 5, padding))
	parent.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 9)
	panel.add_child(rows)
	return rows


func _button(parent: Control, label: String, action: Callable, selected := false) -> Button:
	var button := Button.new()
	button.text = label
	UI.style_button(button, selected)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _filter(label: String, active: bool, action: Callable) -> void:
	var button := _button(filter_bar, label, action, active)
	button.add_theme_font_size_override("font_size", 16)
	button.custom_minimum_size.y = 34


func _grid() -> void:
	catalog_grid = GridContainer.new()
	catalog_grid.columns = 2
	catalog_grid.add_theme_constant_override("h_separation", 8)
	catalog_grid.add_theme_constant_override("v_separation", 8)
	catalog.add_child(catalog_grid)


func _card(label: String, detail: String, id: String, parts: Dictionary, part_slot: String,
		selected: bool, blocked: bool, action: Callable) -> void:
	var tile := _button(catalog_grid, "", action)
	tile.set_meta("label", label)
	tile.custom_minimum_size.y = 146
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.tooltip_text = label + " · " + detail
	tile.disabled = blocked
	var border := UI.ACCENT if selected else UI.STROKE
	var style := UI.surface(Color("#324940") if selected else CARD, border, 4, 0)
	style.set_border_width_all(2 if selected else 1)
	tile.add_theme_stylebox_override("normal", style)
	tile.add_theme_stylebox_override("hover", UI.surface(Color("#385247"), UI.GOLD, 4, 0))
	tile.add_theme_stylebox_override("pressed", style)
	tile.add_theme_stylebox_override("disabled", UI.surface(Color("#202b26"), UI.STROKE, 4, 0))

	var inset := MarginContainer.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + edge, 9)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 1)
	inset.add_child(rows)
	var model := Preview.new()
	model.custom_minimum_size.y = 70
	model.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(model)
	model.show_build(id, parts, part_slot)
	if blocked:
		model.modulate.a = 0.62
	var name := UI.text(rows, label, 18, HEADER, true)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var caption := UI.text(rows, detail, 14, UI.ACCENT if selected else UI.MUTED)
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _focus_selected(parent: Control, label: String) -> void:
	for child in parent.get_children():
		if child is Button and child.get_meta("label", child.text) == label and not child.disabled:
			child.grab_focus()
			return


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
