extends Control
## Estudio aislado para inspeccionar los mismos modelos y monturas que se usan en partida.

const Viewmodel := preload("res://scripts/viewmodel.gd")

var interactive := false
var studio := SubViewport.new()
var stage := Node3D.new()
var camera := Camera3D.new()
var model: Viewmodel
var model_id := ""
var yaw := 0.0
var dragging := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP if interactive else MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = CURSOR_DRAG if interactive else CURSOR_ARROW
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	studio.msaa_3d = Viewport.MSAA_2X if interactive else Viewport.MSAA_DISABLED
	add_child(studio)
	studio.add_child(stage)
	studio.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.cull_mask = Viewmodel.WEAPON_VISUAL_LAYER
	camera.near = 0.01
	camera.far = 12.0
	camera.current = true
	_add_light(Vector3(-44, -62, 0), 1.65, Color("#fff1dc"))
	_add_light(Vector3(-26, 121, 0), 0.95, Color("#aacfee"))
	var surface := TextureRect.new()
	surface.mouse_filter = MOUSE_FILTER_IGNORE
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.texture = studio.get_texture()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_frame)
	mouse_exited.connect(func(): dragging = false)
	visibility_changed.connect(func():
		if is_visible_in_tree() and model != null:
			_frame())
	_frame()


func show_build(id: String, parts: Dictionary, detail_slot := "") -> void:
	if model_id != id:
		if is_instance_valid(model):
			stage.remove_child(model)
			model.queue_free()
		model = Viewmodel.new()
		stage.add_child(model)
		model.setup(id)
		model.transform = Transform3D.IDENTITY
		model_id = id
		yaw = 0.0
		stage.rotation.y = yaw
	model.set_build(parts)
	if parts.get("aux") == "laser":
		var laser: MeshInstance3D = model.attachments.get("aux")
		if is_instance_valid(laser) and laser.get_child_count() > 0:
			(laser.get_child(0) as Node3D).hide()

	var detail: MeshInstance3D
	match detail_slot:
		"optic":
			detail = model.optic if is_instance_valid(model.optic) else model.stock_optic
		"magazine":
			detail = model.attachments.get(detail_slot, model.mag)
		"muzzle", "aux":
			detail = model.attachments.get(detail_slot)
	if is_instance_valid(detail):
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if part != detail and not detail.is_ancestor_of(part):
				part.hide()
	_frame()


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		yaw += event.relative.x * 0.012
		stage.rotation.y = yaw
		_frame()
		accept_event()


func _add_light(angles: Vector3, energy: float, tint: Color) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_energy = energy
	light.light_color = tint
	light.light_cull_mask = Viewmodel.WEAPON_VISUAL_LAYER
	studio.add_child(light)


func _frame() -> void:
	var ratio := minf(1.0, (720.0 if interactive else 280.0) / maxf(size.x, 1.0))
	studio.size = Vector2i((size * ratio).max(Vector2(2, 2)))
	if model == null:
		return
	var view := Basis.looking_at(Vector3(-1.0, -0.30, 0.27))
	var bounds := AABB()
	var has_mesh := false
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or part.mesh == null:
			continue
		var box: AABB = (Transform3D(view.inverse(), Vector3.ZERO) * part.global_transform) * part.get_aabb()
		bounds = bounds.merge(box) if has_mesh else box
		has_mesh = true
	if not has_mesh:
		return
	var center := view * bounds.get_center()
	camera.transform = Transform3D(view, center + view.z * 4.0)
	var aspect := float(studio.size.x) / studio.size.y
	camera.size = maxf(maxf(bounds.size.y, bounds.size.x / aspect) * 1.20, 0.06)
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
