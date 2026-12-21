extends VBoxContainer

signal changed

const Classes := preload("res://scripts/loadout_classes.gd")
const Armory := Classes.Armory
const UI := preload("res://scripts/ui_style.gd")

var base: Classes.Weapon.Data
var parts: Dictionary = {}
var limit := 2
var choices: Dictionary = {}
var counter: Label
var details: Label
var bonuses: Variant


func _ready() -> void:
	add_theme_constant_override("separation", 5)
	counter = UI.text(self, "", 15, UI.GOLD)
	for slot: String in Armory.SLOTS:
		var row := HBoxContainer.new()
		add_child(row)
		var label := UI.text(row, Armory.SLOTS[slot], 16, UI.MUTED)
		label.custom_minimum_size.x = 157
		var choice := OptionButton.new()
		UI.style_button(choice)
		choice.custom_minimum_size.y = 31
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.fit_to_longest_item = false
		row.add_child(choice)
		choices[slot] = choice
		choice.item_selected.connect(_choose.bind(slot))
	details = UI.text(self, "", 15, UI.MUTED)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func configure(weapon: Classes.Weapon.Data, selected: Dictionary, cap: int,
		active_bonuses: Variant = null) -> void:
	base = weapon
	limit = cap
	bonuses = active_bonuses
	parts = Armory.validate(base.id, selected, limit)
	_refresh()


func _choose(index: int, slot: String) -> void:
	var id: String = choices[slot].get_item_metadata(index)
	if id.is_empty():
		parts.erase(slot)
	else:
		parts[slot] = id
	_refresh()
	changed.emit()


func _refresh() -> void:
	counter.text = "%s · %d de %d piezas funcionales" % [base.display, Armory.budget(parts), limit]
	for slot: String in choices:
		var choice: OptionButton = choices[slot]
		choice.clear()
		var base_label := Armory.optic_name(base.id, Armory.default_optic(base.id)) if slot == "optic" else "Sin pieza"
		choice.add_item(base_label)
		choice.set_item_metadata(0, "")
		var current: String = parts.get(slot, "")
		var other := Armory.budget(parts) - int(Armory.PARTS.get(current, {}).get("cost", 0))
		var selected := 0
		for id: String in Armory.PARTS:
			var part: Dictionary = Armory.PARTS[id]
			if part.slot != slot or id == Armory.default_optic(base.id):
				continue
			choice.add_item(part.label)
			var index := choice.item_count - 1
			choice.set_item_metadata(index, id)
			var compatible := Armory.supports(base.id, id)
			var fits := other + int(part.get("cost", 0)) <= limit
			choice.set_item_disabled(index, not compatible or not fits)
			if not compatible or not fits:
				choice.get_popup().set_item_tooltip(index, "Sin montaje compatible en esta arma."
					if not compatible else "Retira otra pieza funcional para liberar un cupo.")
			if current == id:
				selected = index
		choice.select(selected)
	details.text = Armory.description(base, Classes.resolve(base, parts, limit).data, parts, bonuses)
