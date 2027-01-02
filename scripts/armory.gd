extends RefCounted

const SLOTS := {"optic": "Óptica", "muzzle": "Boca", "magazine": "Cargador / tubo",
	"aux": "Montura auxiliar"}
const LEGACY_PARTS := ["", "compensator", "laser", "extended", "choke"]
const LEGACY_OPTICS := ["red_dot", "reflex", "iron"]
const OPTIC_MOUNTS := {
	"rifle": Vector3(0.0, 0.073, -0.20),
	"smg": Vector3(0.0, 0.094, -0.174),
	"ak": Vector3(0.0, 0.084, -0.183),
	"arista": Vector3(0.0, 0.123, 0.042),
	"shotgun": Vector3(0.0, 0.056, -0.135),
	"cenzontle": Vector3(0.0, 0.052, -0.157),
	"pistol": Vector3(0.0, 0.052, -0.024),
	"condor": Vector3(0.0, 0.075, -0.023),
	"sierra": Vector3(0.0, 0.100, -0.177),
	"svd": Vector3(0.0, 0.079, -0.236),
	"vertice": Vector3(0.0, 0.081, -0.231),
	"relampago": Vector3(0.0, 0.086, -0.182),
	"quiebre": Vector3(0.0, 0.107, -0.190),
}
const OPTIC_RISERS := {"smg": 0.045, "ak": 0.065, "arista": 0.077, "sierra": 0.056}
const GRIP_MOUNTS := {
	"rifle": Vector3(0.0, -0.030, -0.453),
	"ak": Vector3(0.0, -0.035, -0.405),
	"sierra": Vector3(0.0, -0.051, -0.410),
	"vertice": Vector3(0.0, -0.076, -0.424),
}
const SUPPRESSOR_MOUNTS := {
	"rifle": Vector3(0.0, 0.018, -0.896),
	"smg": Vector3(0.0, 0.018, -0.565),
	"svd": Vector3(0.0, 0.028, -1.106),
	"relampago": Vector3(0.0, 0.018, -0.558),
}
const PARTS := {
	"iron": {"slot": "optic", "label": "Hierro original", "weapons": ["rifle"],
		"mesh": "Alza", "rear": Vector3(0, 0.090, -0.104), "front": Vector3(0, 0.090, -0.644)},
	"red_dot": {"slot": "optic", "label": "Punto rojo", "weapons": ["rifle", "smg", "ak", "arista", "sierra", "vertice", "relampago", "quiebre"],
		"mesh": "PuntoRojo", "center": Vector3(0, 0.042, -0.044), "rear_z": 0.038},
	"reflex": {"slot": "optic", "label": "Réflex de anillo",
		"weapons": ["rifle", "smg", "ak", "arista", "sierra", "shotgun", "cenzontle", "vertice", "relampago", "quiebre"],
		"mesh": "Reflex", "center": Vector3(0, 0.034, -0.019), "rear_z": 0.025},
	"holographic": {"slot": "optic", "label": "Holográfica de ventana ancha", "weapons": ["rifle", "smg", "vertice", "relampago", "quiebre"],
		"mesh": "Holografica", "center": Vector3(0, 0.045, -0.018), "rear_z": 0.023,
		"reticle_color": Color("#ff4a39"), "border": "HolograficaBorde"},
	"micro": {"slot": "optic", "label": "Punto rojo compacto", "weapons": ["pistol", "condor"],
		"mesh": "Micro", "center": Vector3(0, 0.028, -0.012), "rear_z": 0.020,
		"reticle_color": Color("#ff4135"), "border": "MicroBorde"},
	"compact_scope": {"slot": "optic", "label": "Visor de aumento bajo", "weapons": ["rifle", "ak", "sierra"],
		"mesh": "Visor", "center": Vector3(0, 0.041, -0.067), "rear_z": 0.051, "cost": 1,
		"effect": {"ads_fov": 42.0, "ads_rate": 0.84, "scoped": true, "scope_style": 1}},
	"svd_compact": {"slot": "optic", "label": "Visor compacto SVD", "weapons": ["svd"],
		"mesh": "VisorSVDCompacto", "center": Vector3(0, 0.046, -0.065), "rear_z": 0.074, "cost": 1,
		"effect": {"ads_fov": 42.0, "ads_rate": 1.13, "scope_style": 2}},
	"compensator": {"slot": "muzzle", "label": "Compensador", "cost": 1,
		"effect": {"recoil_pitch": 0.78, "recoil_yaw": 0.78, "view_kick": 0.78}},
	"suppressor": {"slot": "muzzle", "label": "Silenciador", "cost": 1,
		"weapons": ["rifle", "smg", "svd", "relampago"], "mesh": "Silenciador",
		"effect": {"suppressed": true, "ads_rate": 0.88}},
	"choke": {"slot": "muzzle", "label": "Choke", "cost": 1,
		"weapons": ["shotgun", "cenzontle"], "effect": {"spread_hip": 0.73, "spread_ads": 0.73},
		"weapon_effects": {"cenzontle": {"spread_hip": 0.84, "spread_ads": 0.84}}},
	"extended": {"slot": "magazine", "label": "Ampliado", "cost": 1,
		"effect": {"reload_time": 1.15}},
	"light_mag": {"slot": "magazine", "label": "Cargador ligero", "cost": 1,
		"weapons": ["rifle", "smg"], "meshes": {"rifle": "LigeroM4", "smg": "LigeroMP5"},
		"capacity_scale": 0.80, "effect": {"reload_time": 0.84}},
	"laser": {"slot": "aux", "label": "Láser", "cost": 1,
		"effect": {"spread_hip": 0.70}},
	"foregrip": {"slot": "aux", "label": "Empuñadura delantera", "cost": 1,
		"weapons": ["rifle", "ak", "sierra", "vertice"], "mesh": "Empunadura",
		"effect": {"ads_movement_spread": 0.8125, "ads_rate": 0.92}},
}


static func supports(weapon_id: String, id: String) -> bool:
	if not PARTS.has(id) or weapon_id == "knife":
		return false
	var part: Dictionary = PARTS[id]
	return not part.has("weapons") or weapon_id in part.weapons


static func default_optic(weapon_id: String) -> String:
	return "iron" if weapon_id == "rifle" else ""


static func optic_name(weapon_id: String, id: String) -> String:
	if not id.is_empty():
		return PARTS[id].label
	return "Visor de serie" if weapon_id in ["svd", "sniper"] else "Mira de serie"


static func budget(parts: Dictionary) -> int:
	var used := 0
	for id in parts.values():
		if PARTS.has(id):
			used += int(PARTS[id].get("cost", 0))
	return used


static func validate(weapon_id: String, raw: Variant, limit: int) -> Dictionary:
	var parts := {}
	if not raw is Dictionary:
		return parts
	# Orden estable incluso si el archivo se editó manualmente.
	for slot: String in SLOTS:
		var id := str(raw.get(slot, ""))
		if supports(weapon_id, id) and PARTS[id].slot == slot:
			if budget(parts) + int(PARTS[id].get("cost", 0)) <= limit:
				parts[slot] = id
	return parts


static func migrate(weapon_id: String, attachment: int, optic: int) -> Dictionary:
	var parts := {}
	if attachment > 0 and attachment < LEGACY_PARTS.size():
		var id: String = LEGACY_PARTS[attachment]
		parts[PARTS[id].slot] = id
	if weapon_id == "rifle" and optic >= 0 and optic < LEGACY_OPTICS.size():
		parts["optic"] = LEGACY_OPTICS[optic]
	return validate(weapon_id, parts, 2)


static func apply(data: Resource, parts: Dictionary) -> void:
	for id: String in parts.values():
		var part: Dictionary = PARTS[id]
		var effects: Dictionary = part.get("weapon_effects", {}).get(data.id, part.get("effect", {}))
		for stat: String in effects:
			if stat in ["ads_fov", "scoped", "scope_style", "suppressed"]:
				data.set(stat, effects[stat])
			else:
				data.set(stat, data.get(stat) * effects[stat])
		if id == "extended":
			data.mag += maxi(2, roundi(data.mag * 0.35))
		elif part.has("capacity_scale"):
			data.mag = maxi(1, roundi(data.mag * part.capacity_scale))


static func description(base: Resource, data: Resource, parts: Dictionary,
		bonuses: Variant = null) -> String:
	var lines := PackedStringArray()
	lines.append(optic_name(data.id, parts.get("optic", default_optic(data.id))))
	lines.append("Capacidad %d → %d" % [base.mag, data.mag])
	if data.shell_reload:
		var first: float = bonuses.first_shell if bonuses else 1.0
		lines.append("Por cartucho %.2f → %.2f s · primero en vacío %.2f s" %
			[base.reload_time, data.reload_time, data.reload_time * first])
	else:
		var partial: float = bonuses.partial_reload if bonuses else 1.0
		var empty: float = bonuses.empty_reload_extra if bonuses else 1.0
		lines.append("Recarga parcial %.2f → %.2f s · vacía %.2f → %.2f s" %
			[base.reload_time, data.reload_time * partial, base.reload_time + base.empty_reload_extra,
			data.reload_time + data.empty_reload_extra * empty])
	var aim: float = bonuses.aim_time if bonuses else 1.0
	lines.append("Encare %d → %d ms · FOV %.0f° → %.0f°" %
		[roundi(1000.0 / base.ads_rate), roundi(1000.0 * aim / data.ads_rate),
		base.ads_fov, data.ads_fov])
	if data.suppressed:
		lines.append("Aviso sonoro a bots %.0f m → %.0f m en campo abierto" %
			[base.shot_hearing_distance(), data.shot_hearing_distance()])
	lines.append("Dispersión cadera %.2f° → %.2f° · mira %.2f° → %.2f°" %
		[rad_to_deg(base.spread_hip), rad_to_deg(data.spread_hip),
		rad_to_deg(base.spread_ads), rad_to_deg(data.spread_ads)])
	if not is_equal_approx(base.ads_movement_spread, data.ads_movement_spread):
		lines.append("Dispersión al caminar apuntando %.2f° → %.2f°" %
			[rad_to_deg(base.spread_ads * base.ads_movement_spread),
			rad_to_deg(data.spread_ads * data.ads_movement_spread)])
	lines.append("Retroceso V/H %.2f° / %.2f° → %.2f° / %.2f°" %
		[rad_to_deg(base.recoil_pitch), rad_to_deg(base.recoil_yaw),
		rad_to_deg(data.recoil_pitch), rad_to_deg(data.recoil_yaw)])
	return "\n".join(lines)
