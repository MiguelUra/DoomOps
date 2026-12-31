extends RefCounted

const PATH := "user://game_options.cfg"
const DEFAULTS := {"sensitivity": 1.0, "volume": 100.0, "fov": 80.0, "scale": 75.0, "hud_text": 100.0}
const LIMITS := {
	"sensitivity": Vector2(0.25, 2.5),
	"volume": Vector2(0.0, 100.0),
	"fov": Vector2(65.0, 100.0),
	"scale": Vector2(50.0, 100.0),
	"hud_text": Vector2(100.0, 150.0),
}

var values := DEFAULTS.duplicate()


func load_saved(path := PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) == OK:
		for key in DEFAULTS:
			var value: Variant = config.get_value("game", key, DEFAULTS[key])
			if (value is float or value is int) and is_finite(float(value)):
				set_value(key, float(value))


func set_value(key: String, value: float) -> void:
	var limits: Vector2 = LIMITS[key]
	values[key] = clampf(value, limits.x, limits.y)


func apply(player, viewport: Viewport) -> void:
	player.mouse_sensitivity_scale = values.sensitivity
	player.base_fov = values.fov
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(values.volume / 100.0, 0.0001)))
	AudioServer.set_bus_mute(bus, values.volume == 0.0)
	viewport.scaling_3d_scale = values.scale / 100.0


func save(path := PATH) -> Error:
	var config := ConfigFile.new()
	for key in values:
		config.set_value("game", key, values[key])
	return config.save(path)
