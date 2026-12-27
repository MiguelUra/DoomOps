extends RefCounted
## Catálogo y valores de balance de las bonificaciones de clase.

const BASE_SPRINT_SECONDS := 5.0
const BASE_STAMINA_DELAY := 0.9
const BASE_GRENADE_PREP := 0.40
const BASE_SHOT_NOTICE := 3.0
const TITLES := {"mobility": "Movilidad", "handling": "Manejo", "equipment": "Equipo"}
const REQUIRED_GRENADE := {"reserva": 1}

enum Display { NUMBER, PERCENT_CHANGE, PERCENT_OF_TOTAL }

# Nombre, descripción, modificadores y, si hay cifras visibles, su formato.
# Los multiplicadores se expresan respecto al valor normal (1,0).
const CATALOG := {
	"mobility": {
		"fondo": ["Fondo", "Sprint continuo de %s s", {"sprint_seconds": 6.0}, Display.NUMBER],
		"respiro": ["Respiro", "Recuperación de estamina tras %s s", {"stamina_delay": 0.65}, Display.NUMBER],
		"zancada": ["Zancada corta", "%s de velocidad al correr", {"sprint_speed": 1.06}, Display.PERCENT_CHANGE],
		"lateral": ["Paso lateral", "%s de velocidad lateral desde cadera", {"lateral_speed": 1.08}, Display.PERCENT_CHANGE],
		"repliegue": ["Repliegue", "%s de velocidad al retroceder desde cadera", {"backward_speed": 1.10}, Display.PERCENT_CHANGE],
		"impulso": ["Segundo impulso", "Vuelve a correr al recuperar el %s de estamina", {"sprint_restart": 0.20}, Display.PERCENT_OF_TOTAL],
		"aereo": ["Control aéreo", "%s de control direccional en el aire", {"air_acceleration": 1.15}, Display.PERCENT_CHANGE],
	},
	"handling": {
		"cambio": ["Cambio ágil", "%s de tiempo al cambiar de arma", {"draw_time": 0.85}, Display.PERCENT_CHANGE],
		"entrada": ["Entrada lista", "%s de espera para disparar tras correr", {"sprint_recovery": 0.85}, Display.PERCENT_CHANGE],
		"encare": ["Encare rápido", "%s de tiempo para apuntar", {"aim_time": 0.88}, Display.PERCENT_CHANGE],
		"paso": ["Paso apuntado", "%s de velocidad al caminar apuntando", {"aim_speed": 1.08}, Display.PERCENT_CHANGE],
		"tactica": ["Recarga táctica", "%s de tiempo de recarga parcial con cargador", {"partial_reload": 0.78}, Display.PERCENT_CHANGE],
		"vuelta": ["Vuelta al combate", "%s del tiempo extra de recarga en vacío con cargador", {"empty_reload_extra": 0.70}, Display.PERCENT_CHANGE],
		"cartucho": ["Primer cartucho", "%s de tiempo para cargar el primer cartucho en vacío", {"first_shell": 0.85}, Display.PERCENT_CHANGE],
	},
	"equipment": {
		"preparacion": ["Preparación rápida", "Prepara la granada en %s s", {"grenade_prep": 0.34}, Display.NUMBER],
		"reserva": ["Reserva táctica", "+%s aturdidora por vida. Requiere aturdidora", {"extra_stuns": 1}, Display.NUMBER],
		"guia": ["Guía de lanzamiento", "Muestra el arco y el recorrido tras el primer rebote", {"grenade_guide": true}],
		"corto": ["Lanzamiento corto", "Mantén y suelta H para lanzar cerca", {"short_throw_speed": 7.5}],
		"reten": ["Retén", "V cancela el lanzamiento antes de soltar la granada", {"cancel_throw": true}],
		"radar": ["Radar atento", "Los contactos por disparo duran %s s", {"shot_notice": 4.0}, Display.NUMBER],
		"marca": ["Marca de impacto", "Fija una posición durante %s s. Recarga de %s s",
			{"impact_duration": 1.5, "impact_cooldown": 10.0}, Display.NUMBER],
	},
}


class Modifiers extends RefCounted:
	var sprint_seconds := BASE_SPRINT_SECONDS
	var stamina_delay := BASE_STAMINA_DELAY
	var sprint_speed := 1.0
	var lateral_speed := 1.0
	var backward_speed := 1.0
	var sprint_restart := 0.25
	var air_acceleration := 1.0
	var draw_time := 1.0
	var sprint_recovery := 1.0
	var aim_time := 1.0
	var aim_speed := 1.0
	var partial_reload := 1.0
	var empty_reload_extra := 1.0
	var first_shell := 1.0
	var grenade_prep := BASE_GRENADE_PREP
	var extra_stuns := 0
	var grenade_guide := false
	var short_throw_speed := 0.0
	var cancel_throw := false
	var shot_notice := BASE_SHOT_NOTICE
	var impact_duration := 0.0
	var impact_cooldown := 0.0


static func is_available(id: String, grenade: int) -> bool:
	return REQUIRED_GRENADE.get(id, grenade) == grenade


static func valid_selection(value: Variant, grenade: int) -> Dictionary:
	var selection := {}
	if not value is Dictionary:
		return selection
	for category: String in CATALOG:
		var id: Variant = value.get(category, "")
		if id is String and CATALOG[category].has(id) and is_available(id, grenade):
			selection[category] = id
	return selection


static func resolve(value: Variant, grenade: int) -> Modifiers:
	var profile := Modifiers.new()
	var selection := valid_selection(value, grenade)
	for category: String in selection:
		var modifiers: Dictionary = CATALOG[category][selection[category]][2]
		for property: String in modifiers:
			profile.set(property, modifiers[property])
	return profile


static func description(entry: Array) -> String:
	var template: String = entry[1]
	if entry.size() < 4:
		return template
	var modifiers: Dictionary = entry[2]
	var values := []
	for value: Variant in modifiers.values():
		var amount := float(value)
		match entry[3]:
			Display.PERCENT_CHANGE:
				var percent := roundi((amount - 1.0) * 100.0)
				values.append(("%s%d %%" % ["+" if percent >= 0 else "−", absi(percent)]))
			Display.PERCENT_OF_TOTAL:
				values.append("%d %%" % roundi(amount * 100.0))
			_:
				values.append(String.num(amount, 2).trim_suffix(".0").replace(".", ","))
	return template % values
