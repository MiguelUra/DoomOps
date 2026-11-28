extends Node
## Corte de señal. Las posiciones y los encuentros se editan en Nivel/Operacion.

enum Stage { TERMINAL, MODULE, EXTRACT }
const STOPS := ["Terminal", "Modulo", "Extraccion"]
const OBJECTIVES := [
	"Activa el terminal en Sala B",
	"Recupera el módulo en el Ala CQB",
	"Vuelve a Central y activa la extracción",
]
const ACTIONS := ["Activar terminal", "Recoger módulo", "Confirmar extracción"]
const TOWN_OBJECTIVES := [
	"Restablece el repetidor en %s",
	"Recupera la baliza en la Plaza",
	"Lleva la baliza a la salida norte",
]

var title := "Corte de señal"
var objectives: Array[String] = []
var actions: Array[String] = []

var game
var layout: Node3D
var active := false
var finished := false
var stage := Stage.TERMINAL
var elapsed := 0.0
var checkpoint_score := 0
var checkpoint_elapsed := 0.0
var beacon: Label3D
var props: Array[Node3D] = []
var can_interact := false


func configure(main, markers: Node3D, town_entry := "") -> void:
	game = main
	if is_instance_valid(beacon):
		beacon.hide()
		beacon.queue_free()
	for prop in props:
		if is_instance_valid(prop):
			prop.hide()
			prop.queue_free()
	layout = markers
	props.clear()
	beacon = null
	title = "Última baliza" if not town_entry.is_empty() else "Corte de señal"
	objectives.assign(OBJECTIVES)
	actions.assign(ACTIONS)
	if not town_entry.is_empty():
		objectives.assign(TOWN_OBJECTIVES)
		objectives[0] = objectives[0] % town_entry
		actions.assign(["Restablecer repetidor", "Recoger baliza", "Confirmar extracción"])
	if layout == null:
		return
	beacon = Label3D.new()
	beacon.name = "Objetivo"
	beacon.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	beacon.font_size = 58
	beacon.outline_size = 12
	beacon.pixel_size = 0.006
	beacon.modulate = Color("#ffcf81")
	beacon.text = "◆"
	beacon.hide()
	layout.add_child(beacon)
	_build_props()


func _build_props() -> void:
	var shell := Color("#34434a")
	var accent := Color("#ffd083")
	for stop in STOPS:
		var prop := Node3D.new()
		prop.name = "Equipo"
		layout.get_node(stop).add_child(prop)
		prop.hide()
		props.append(prop)
	_box(props[0], Vector3(0, 0.43, 0), Vector3(0.63, 1.18, 0.46), shell)
	_box(props[0], Vector3(0, 0.93, 0.24), Vector3(0.49, 0.25, 0.035), accent)
	_box(props[1], Vector3(0, 0.26, 0), Vector3(0.55, 0.46, 0.55), shell)
	_box(props[1], Vector3(0, 0.52, 0), Vector3(0.27, 0.13, 0.28), accent)
	_box(props[2], Vector3(0, -0.17, 0), Vector3(2.3, 0.07, 2.3), shell)
	for x in [-1.0, 1.0]:
		_box(props[2], Vector3(x, -0.12, 0), Vector3(0.11, 0.04, 2.0), accent)


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var material := StandardMaterial3D.new()
	mesh.size = size
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)


func stop() -> void:
	active = false
	finished = false
	can_interact = false
	if beacon != null:
		beacon.hide()
		for prop in props:
			prop.hide()


func start() -> void:
	active = true
	finished = false
	elapsed = 0.0
	checkpoint_elapsed = 0.0
	checkpoint_score = 0
	_enter_stage(Stage.TERMINAL)


func _enter_stage(next: Stage) -> void:
	stage = next
	can_interact = false
	var marker := layout.get_node(STOPS[stage]) as Marker3D
	beacon.global_position = marker.global_position + Vector3.UP * 1.65
	beacon.show()
	for i in props.size():
		props[i].visible = i == stage
	for point in layout.get_node("Encuentros/" + STOPS[stage]).get_children():
		if point is Marker3D:
			game._spawn_enemy(point.global_position, bool(point.get_meta("runner", false)))


func _process(delta: float) -> void:
	if not active or finished:
		return
	elapsed += delta
	var marker := layout.get_node(STOPS[stage]) as Marker3D
	var origin: Vector3 = game.player.camera.global_position
	var target := marker.global_position + Vector3.UP * 1.1
	can_interact = false
	if game.player.alive and origin.distance_squared_to(target) < 3.2 * 3.2:
		var query := PhysicsRayQueryParameters3D.create(origin, target, 1)
		can_interact = layout.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if not active or finished or not can_interact or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if game.alive_enemies > 0:
		game.hud.announce("Despeja la zona", 1.2)
		return

	_complete_objective()


func _complete_objective() -> void:
	Sfx.play("pickup")
	match stage:
		Stage.TERMINAL:
			_enter_stage(Stage.MODULE)
		Stage.MODULE:
			checkpoint_score = game.score
			checkpoint_elapsed = elapsed
			_enter_stage(Stage.EXTRACT)
			game.hud.announce("PUNTO DE CONTROL", 2.5)
		Stage.EXTRACT:
			finished = true
			beacon.hide()
			game.hud.show_operation_result(true, "Extracción completada", _summary(), false)


func on_player_died() -> void:
	finished = true
	beacon.hide()
	game.hud.show_operation_result(false, "Operación fallida", _summary(), stage == Stage.EXTRACT)


func resume_checkpoint() -> void:
	game.clear_offline_encounter()
	game.score = checkpoint_score
	elapsed = checkpoint_elapsed
	finished = false
	var checkpoint := layout.get_node("Control") as Marker3D
	game.reset_offline_player(checkpoint.global_position, checkpoint.rotation.y)
	_enter_stage(Stage.EXTRACT)


func _summary() -> String:
	var seconds := int(elapsed)
	return "%02d:%02d  ·  %d puntos" % [seconds / 60, seconds % 60, game.score]
