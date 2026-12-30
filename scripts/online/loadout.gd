extends RefCounted

const Classes := preload("res://scripts/loadout_classes.gd")
const Weapon := Classes.Weapon
const Armory := Classes.Armory


static func arsenal() -> Array[Weapon.Data]:
	return Weapon.loadout()


static func request(classes: Classes, base: Array[Weapon.Data]) -> Dictionary:
	var preset := classes.active()
	if preset.is_empty():
		return {}
	return {
		"primary": base[preset.primary].id, "secondary": base[preset.secondary].id,
		"primary_parts": preset.primary_parts, "secondary_parts": preset.secondary_parts,
		"grenade": preset.grenade, "bonuses": preset.bonuses,
	}


static func validate(raw: Dictionary, base: Array[Weapon.Data]) -> Dictionary:
	var primary := _slot(raw.get("primary"), Classes.PRIMARY, base)
	var secondary := _slot(raw.get("secondary"), Classes.SECONDARY, base)
	if primary < 0 or secondary < 0 or primary == secondary:
		return {}
	var grenade := int(raw.get("grenade", 0) == 1)
	return {
		"primary": base[primary].id, "secondary": base[secondary].id,
		"primary_parts": Armory.validate(base[primary].id, _part_ids(raw.get("primary_parts")), 2),
		"secondary_parts": Armory.validate(base[secondary].id, _part_ids(raw.get("secondary_parts")), 1),
		"grenade": grenade, "bonuses": Classes.Bonuses.valid_selection(raw.get("bonuses"), grenade),
	}


static func slots(profile: Dictionary, base: Array[Weapon.Data]) -> Array[int]:
	var result: Array[int] = []
	if profile.is_empty():
		result.assign(range(base.size()))
	else:
		result.assign([_slot(profile.primary, Classes.PRIMARY, base),
			_slot(profile.secondary, Classes.SECONDARY, base), Weapon.KNIFE_SLOT])
	return result


static func build(profile: Dictionary, base: Array[Weapon.Data]) -> Dictionary:
	var resolved := {}
	var allowed := slots(profile, base)
	for i in allowed.size():
		var slot := allowed[i]
		var side: String = ["primary", "secondary", "knife"][mini(i, 2)]
		resolved[slot] = Classes.resolve(base[slot], profile.get(side + "_parts", {}), 2 if i == 0 else 1)
	return resolved


static func _slot(id: Variant, allowed: Array, base: Array[Weapon.Data]) -> int:
	if not id is String or id.length() > 32:
		return -1
	for slot: int in allowed:
		if base[slot].id == id:
			return slot
	return -1


static func _part_ids(raw: Variant) -> Dictionary:
	var result := {}
	if raw is Dictionary:
		for slot: String in Armory.SLOTS:
			var id: Variant = raw.get(slot, "")
			if id is String and id.length() <= 32:
				result[slot] = id
	return result
