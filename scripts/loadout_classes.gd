extends RefCounted

const Weapon := preload("res://scripts/weapon.gd")
const SAVE_PATH := "user://classes.cfg"
const COUNT := 3
const PRIMARY := [0, 1, 3, 4, 5, Weapon.ARISTA_SLOT, Weapon.SIERRA_SLOT]
const SECONDARY := [2, 1, Weapon.CONDOR_SLOT]
const ATTACHMENTS := ["Sin accesorio", "Compensador", "Láser", "Cargador ampliado"]
const OPTICS := ["Punto rojo", "Anillo réflex", "Miras de hierro"]
const GRENADES := ["Fragmentación", "Aturdidora"]

var save_path: String
var selected := -1
var presets: Array[Dictionary] = []


func _init(path := SAVE_PATH) -> void:
	save_path = path
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	for index in COUNT:
		var section := "class_%d" % index
		var fallback := "Clase %d" % (index + 1)
		var name := str(cfg.get_value(section, "name", fallback)).strip_edges().left(24)
		var primary := int(cfg.get_value(section, "primary", PRIMARY[index]))
		var secondary := int(cfg.get_value(section, "secondary", 2))
		presets.append({
			"name": fallback if name.is_empty() else name,
			"primary": primary if primary in PRIMARY else 0,
			"secondary": secondary if secondary in SECONDARY and secondary != primary else 2,
			"primary_mod": clampi(int(cfg.get_value(section, "primary_mod", 0)), 0, ATTACHMENTS.size() - 1),
			"secondary_mod": clampi(int(cfg.get_value(section, "secondary_mod", 0)), 0, ATTACHMENTS.size() - 1),
			"optic": clampi(int(cfg.get_value(section, "optic", 0)), 0, OPTICS.size() - 1),
			"grenade": clampi(int(cfg.get_value(section, "grenade", 0)), 0, GRENADES.size() - 1),
		})
	selected = clampi(int(cfg.get_value("classes", "selected", -1)), -1, COUNT - 1)


func save() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("classes", "selected", selected)
	for index in COUNT:
		for key in presets[index]:
			cfg.set_value("class_%d" % index, key, presets[index][key])
	return cfg.save(save_path)


func active() -> Dictionary:
	return {} if selected < 0 else presets[selected]


static func configure(data: Weapon.Data, attachment: int) -> void:
	match attachment:
		1:
			data.recoil_pitch *= 0.78
			data.recoil_yaw *= 0.78
			data.ads_fov += 3.0
			data.view_kick *= 0.78
		2:
			data.spread_hip *= 0.70
		3:
			data.mag += maxi(2, roundi(data.mag * 0.35))
			data.reload_time *= 1.15
