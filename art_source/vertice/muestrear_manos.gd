extends SceneTree
## Muestrea los contactos del Vértice para hornear los clips del rig en Blender.

const CONTACTS := "res://art_source/first_person_arms/contactos.json"
const CLIPS := ["Apuntar", "Esprint", "Desenfundar", "Disparo", "Recarga", "RecargaVacia"]


func _initialize() -> void:
	_sample.call_deferred()


func _sample() -> void:
	var contacts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTACTS))
	var model = load("res://scripts/viewmodel.gd").new()
	root.add_child(model)
	model.setup("vertice")
	for clip in CLIPS:
		var frames := []
		for frame in range(61):
			var phase := frame / 60.0
			var reload: bool = clip.begins_with("Recarga")
			var empty: bool = clip == "RecargaVacia"
			model.pose(phase if clip == "Apuntar" else 0.0, Vector2.ZERO, 0.0,
				1.0 - phase if clip == "Desenfundar" else 0.0, reload, phase, empty,
				phase if clip == "Esprint" else 0.0, phase if clip == "Disparo" else 1.0, empty, false)
			var support: Vector3 = model.hand_rest
			if reload:
				var grip_weight := smoothstep(0.06, 0.16, phase) * (1.0 - smoothstep(0.66, 0.75, phase))
				support = support.lerp(model.mag.transform * model.mag_grip, grip_weight)
				if empty:
					var handle_weight := smoothstep(0.69, 0.80, phase) * (1.0 - smoothstep(0.88, 0.98, phase))
					support = support.lerp(model._grip_in_viewmodel(model.moving_grip_target).origin, handle_weight)
			var reference: Array = contacts["sierra_" + clip][frame]
			var left_elbow := _vector(reference[1]) + (support - _vector(reference[0])) * 0.35
			var right_elbow: Vector3 = _vector(reference[3]) + (model.firing_grip - _vector(reference[2])) * 0.35
			frames.append([_array(support), _array(left_elbow), _array(model.firing_grip), _array(right_elbow)])
		contacts["vertice_" + clip] = frames
	model.queue_free()
	var output := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	output.store_line(JSON.stringify(contacts))
	quit()


func _vector(row: Array) -> Vector3:
	return Vector3(row[0], row[1], row[2])


func _array(value: Vector3) -> Array:
	return [snappedf(value.x, .00001), snappedf(value.y, .00001), snappedf(value.z, .00001)]
