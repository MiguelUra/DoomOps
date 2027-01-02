extends RefCounted

const Weapon := preload("res://scripts/weapon.gd")
const Armory := preload("res://scripts/armory.gd")
const SAVE_PATH := "user://classes.cfg"
const SAVE_VERSION := 2
const COUNT := 3
const PRIMARY := [0, 1, Weapon.SHOTGUN_SLOT, 4, 5, Weapon.ARISTA_SLOT, Weapon.SIERRA_SLOT,
	Weapon.CENZONTLE_SLOT, Weapon.SVD_SLOT, Weapon.VERTICE_SLOT, Weapon.RELAMPAGO_SLOT, Weapon.QUIEBRE_SLOT]
const SECONDARY := [2, 1, Weapon.CONDOR_SLOT]
const CHOKE := 4
const IRON_SIGHTS := 2
const GRENADES := ["Fragmentación", "Aturdidora"]
const Bonuses := preload("res://scripts/class_bonuses.gd")


var save_path: String
var selected := -1
var presets: Array[Dictionary] = []


func _init(path := SAVE_PATH) -> void:
	save_path = path
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	var version := int(cfg.get_value("classes", "version", 1))
	var weapons := Weapon.loadout()
	for index in COUNT:
		var section := "class_%d" % index
		var fallback := "Clase %d" % (index + 1)
		var name := str(cfg.get_value(section, "name", fallback)).strip_edges().left(24)
		var primary := _read_slot(cfg.get_value(section, "primary", PRIMARY[index]), weapons)
		var secondary := _read_slot(cfg.get_value(section, "secondary", 2), weapons)
		primary = primary if primary in PRIMARY else 0
		secondary = secondary if secondary in SECONDARY and secondary != primary else 2
		var grenade := clampi(int(cfg.get_value(section, "grenade", 0)), 0, GRENADES.size() - 1)
		var primary_parts: Variant = cfg.get_value(section, "primary_parts", {})
		var secondary_parts: Variant = cfg.get_value(section, "secondary_parts", {})
		if version < SAVE_VERSION:
			primary_parts = Armory.migrate(weapons[primary].id,
				int(cfg.get_value(section, "primary_mod", 0)), int(cfg.get_value(section, "optic", 0)))
			secondary_parts = Armory.migrate(weapons[secondary].id,
				int(cfg.get_value(section, "secondary_mod", 0)), -1)
		presets.append({
			"name": fallback if name.is_empty() else name,
			"primary": primary,
			"secondary": secondary,
			"primary_parts": Armory.validate(weapons[primary].id, primary_parts, 2),
			"secondary_parts": Armory.validate(weapons[secondary].id, secondary_parts, 1),
			"grenade": grenade,
			"bonuses": Bonuses.valid_selection(cfg.get_value(section, "bonuses", {}), grenade),
		})
	selected = clampi(int(cfg.get_value("classes", "selected", -1)), -1, COUNT - 1)


func save() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("classes", "selected", selected)
	cfg.set_value("classes", "version", SAVE_VERSION)
	var weapons := Weapon.loadout()
	for index in COUNT:
		var preset := presets[index]
		var section := "class_%d" % index
		for key in ["name", "grenade", "bonuses"]:
			cfg.set_value(section, key, preset[key])
		for side in ["primary", "secondary"]:
			var id: String = weapons[preset[side]].id
			cfg.set_value(section, side, id)
			cfg.set_value(section, side + "_parts", Armory.validate(id,
				preset.get(side + "_parts", {}), 2 if side == "primary" else 1))
	return cfg.save(save_path)


func active() -> Dictionary:
	return {} if selected < 0 else presets[selected]


func slot_name(slot: int) -> String:
	return "Arsenal original" if slot < 0 else presets[slot].name


static func _read_slot(value: Variant, weapons: Array[Weapon.Data]) -> int:
	if value is int:
		return value
	for index in weapons.size():
		if weapons[index].id == str(value):
			return index
	return -1


static func configure(data: Weapon.Data, attachment: int) -> void:
	Armory.apply(data, Armory.migrate(data.id, attachment, -1))


static func resolve(base: Weapon.Data, raw: Dictionary, limit: int) -> Dictionary:
	var parts := Armory.validate(base.id, raw, limit)
	var data := base.duplicate() as Weapon.Data
	Armory.apply(data, parts)
	return {"data": data, "parts": parts}
