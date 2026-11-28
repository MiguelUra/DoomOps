extends Node
## Prueba de clases y accesorios con ajustes temporales.

const Target := preload("res://scripts/range_target.gd")
const Classes := preload("res://scripts/loadout_classes.gd")

var game
var gallery: Node3D
var targets: Array[Target] = []
var active := false
var selected_class := -1
var mods := {}
var shots := 0
var on_target := 0
var hit_this_shot := false
var total_damage := 0.0


func start(main) -> void:
	game = main
	active = true
	gallery = Node3D.new()
	gallery.name = "Galeria"
	game.level.add_child(gallery)
	for marker in game.level.get_node("Blancos").get_children():
		var target := Target.new()
		target.station = self
		gallery.add_child(target)
		target.global_position = marker.global_position
		targets.append(target)
		var label := Label3D.new()
		label.position = Vector3.UP * 2.45
		label.text = "%d m" % roundi(game.offline_spawn.distance_to(marker.global_position))
		label.font_size = 60
		label.outline_size = 12
		label.pixel_size = 0.013
		label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		label.modulate = Color("#9de6dc")
		target.add_child(label)
	selected_class = game.classes.selected
	_equip_class()


func stop() -> void:
	active = false
	if is_instance_valid(gallery):
		gallery.hide()
		for target in targets:
			target.collision_layer = 0
		gallery.queue_free()
	gallery = null
	targets.clear()
	mods.clear()


func _unhandled_input(event: InputEvent) -> void:
	if not active or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or game.player.grenade_busy() \
		or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_C:
			selected_class = -1 if selected_class == game.classes.presets.size() - 1 else selected_class + 1
			_equip_class()
		KEY_E:
			_cycle_attachment()
		KEY_X:
			clear_results()
		_:
			return
	get_viewport().set_input_as_handled()


func _equip_class() -> void:
	var preset: Dictionary = {} if selected_class < 0 else game.classes.presets[selected_class]
	mods.clear()
	if not preset.is_empty():
		mods[preset.primary] = preset.primary_mod
		mods[preset.secondary] = preset.secondary_mod
	game.player._apply_class(preset)
	for weapon in game.player.weapons:
		weapon.reset()
	clear_results()


func _cycle_attachment() -> void:
	var player = game.player
	if player.weapon.data.melee or player.grenade_busy():
		return
	var slot: int = player.slot
	var next := (int(mods.get(slot, 0)) + 1) % Classes.ATTACHMENTS.size()
	mods[slot] = next
	var data := Classes.Weapon.loadout()[slot]
	Classes.configure(data, next)
	player.weapon.data = data
	player.viewmodel.set_attachment(next)
	player.weapon.reset()


func record_shot() -> void:
	shots += 1
	hit_this_shot = false


func record_hit(amount: float) -> void:
	if shots > 0 and not hit_this_shot and not game.player.weapon.data.melee:
		on_target += 1
		hit_this_shot = true
	total_damage += amount


func clear_results() -> void:
	shots = 0
	on_target = 0
	hit_this_shot = false
	total_damage = 0.0
	for target in targets:
		target.clear_marks()


func status() -> String:
	var class_name_text: String = "Arsenal original" if selected_class < 0 else game.classes.presets[selected_class].name
	var accessory: String = Classes.ATTACHMENTS[mods.get(game.player.slot, 0)]
	return "%s  ·  %s  ·  %d/%d tiros al blanco  ·  %.0f daño" % [
		class_name_text, accessory, on_target, shots, total_damage]
