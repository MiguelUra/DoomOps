extends Node3D
## Arma y manos en el espacio de la cámara de primera persona. La mira que
## se ve al apuntar pertenece a la misma malla que se ve desde la cadera.

const BlockArms := preload("res://scripts/viewmodel_arms.gd")
const ProcGen := preload("res://scripts/procgen.gd")
const HIP_POS := Vector3(0.118, -0.126, -0.55)
const HIP_AIM_DEPTH := 3.0

const STEEL := Color("#424950")
const EDGE := Color("#626b70")
const DARK := Color("#252b30")
const POLYMER := Color("#363937")
const SHELL_DARK := Color("#292f30")
const RUBBER := Color("#222724")

const BOX_FACES := [
	[Vector3(0.5, -0.5, -0.5), Vector3(0.5, 0.5, -0.5), Vector3(0.5, 0.5, 0.5), Vector3(0.5, -0.5, 0.5)],
	[Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, 0.5, 0.5), Vector3(-0.5, 0.5, -0.5), Vector3(-0.5, -0.5, -0.5)],
	[Vector3(-0.5, 0.5, -0.5), Vector3(-0.5, 0.5, 0.5), Vector3(0.5, 0.5, 0.5), Vector3(0.5, 0.5, -0.5)],
	[Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5), Vector3(0.5, -0.5, 0.5)],
	[Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5), Vector3(0.5, 0.5, -0.5), Vector3(-0.5, 0.5, -0.5)],
	[Vector3(0.5, -0.5, 0.5), Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, 0.5, 0.5), Vector3(0.5, 0.5, 0.5)],
]
const FACE_SHADE := [0.88, 0.76, 1.13, 0.55, 0.91, 1.0]
const TRIANGLES := [0, 1, 2, 0, 2, 3]

const MAG_OUT := 0.39
const MAG_RETURN := 0.48
const MAG_SEATED := 0.66
const AK_LATCH := 0.16
const AK_MAG_OUT := 0.39
const AK_MAG_RETURN := 0.48
const AK_MAG_SEATED := 0.67
const AK_PULL_START := 0.77
const AK_PULL_BACK := 0.85
const AK_PULL_RETURN := 0.90
const SNIPER_BOLT_CONTACT := Vector3(0.078, 0.021, -0.109)
const AK_HANDLE := Vector3(0.058, 0.038, -0.111)
const PISTOL_HAND := Vector3(0.017, -0.045, 0.024)
const PISTOL_SUPPORT := Vector3(-0.027, -0.059, 0.041)

var smg := false
var pistol := false
var shotgun := false
var ak := false
var sniper := false
var knife := false
var top_mag := false
var weapon_id := "rifle"
var flash: Sprite3D
var body: MeshInstance3D
var mag: MeshInstance3D
var standard_mag_mesh: Mesh
var extended_mag_mesh: Mesh
var optic: MeshInstance3D
var installed_optic := -1
var bolt: MeshInstance3D
var primary_grip: Marker3D
var support_grip_target: Marker3D
var reload_grip_target: Marker3D
var moving_grip_target: Marker3D
var left_hand: MeshInstance3D
var right_hand: MeshInstance3D
var arms: BlockArms
var left_sleeve: MeshInstance3D
var right_sleeve: MeshInstance3D
var sight_point: Vector3
var rear_sight: Vector3
var hand_rest: Vector3
var support_angle := Vector3(0.10, -0.12, -0.57)
var firing_grip := Vector3(0.027, -0.082, 0.002)
var mag_seat: Vector3
var mag_grip: Vector3

var _mat: StandardMaterial3D
var _finish: ShaderMaterial
var _st: SurfaceTool
var _reload_previous := -1.0


func bind_arms(rig: BlockArms) -> void:
	arms = rig
	left_hand = rig.left_hand
	right_hand = rig.right_hand
	left_sleeve = rig.left_sleeve
	right_sleeve = rig.right_sleeve


func setup(id: String) -> void:
	weapon_id = id
	smg = id == "smg"
	pistol = id in ["pistol", "condor"]
	top_mag = id == "arista"
	shotgun = id == "shotgun"
	ak = id == "ak"
	sniper = id == "sniper"
	knife = id == "knife"
	_finish = ShaderMaterial.new()
	_finish.shader = preload("res://shaders/viewmodel_finish.gdshader")

	_begin()
	match id:
		"smg": _build_mp5()
		"pistol": _build_1911()
		"shotgun": _build_shotgun()
		"ak": _build_ak()
		"sniper": _build_sniper()
		"knife": _build_knife()
		"arista": _build_arista()
		"condor": _build_condor()
		"sierra": _build_sierra()
		_: _build_m4()
	body = _part("Arma")
	if knife:
		primary_grip = _grip_marker(body, "AgarreDominante", Vector3(0.025, -0.016, 0.021),
			Vector3(-0.09, -0.10, -0.41))
		flash = Sprite3D.new()
		add_child(flash)
		flash.hide()
		pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)
		return
	if id == "rifle":
		set_optic(0)

	_begin()
	_build_magazine()
	mag = _part("Cargador")
	standard_mag_mesh = mag.mesh

	_begin()
	if weapon_id == "condor":
		_beveled_piece(Vector3(0, 0.044, -0.054), Vector3(0.059, 0.043, 0.166), Color("#9f8872"))
		for side in [-1.0, 1.0]:
			for index in 5:
				_box(Vector3(side * 0.029, 0.048, -0.001 - index * 0.013),
					Vector3(0.004, 0.022, 0.005), SHELL_DARK)
		_notched_rear_sight(0.022, 0.029)
	elif pistol:
		_build_1911_slide()
	elif shotgun:
		_beveled_piece(Vector3(0, -0.025, -0.395), Vector3(0.073, 0.057, 0.204), Color("#604534"))
		for i in 7:
			_round(Vector3(0, -0.023, -0.476 + i * 0.027), Vector2(0.038, 0.030), 0.008, Color("#40332b"))
		for side in [-1.0, 1.0]:
			_box(Vector3(side * 0.030, -0.026, -0.387), Vector3(0.013, 0.035, 0.169), Color("#795b43"))
			for i in 5:
				_box(Vector3(side * 0.038, -0.026, -0.456 + i * 0.032),
					Vector3(0.004, 0.022, 0.008), Color("#4f392a"))
		for end in [-0.490, -0.300]:
			_round(Vector3(0, -0.023, end), Vector2(0.037, 0.028), 0.013, Color("#86654b"))
	elif top_mag or weapon_id == "sierra":
		_box(Vector3(-0.035, 0.032, -0.296), Vector3(0.033, 0.014, 0.032), EDGE)
	elif smg:
		_box(Vector3(-0.038, 0.047, -0.357), Vector3(0.024, 0.013, 0.025), EDGE)
	elif sniper:
		_round(Vector3(0.014, 0.026, -0.108), Vector2(0.014, 0.012), 0.133, STEEL)
		_box(Vector3(0.043, 0.019, -0.109), Vector3(0.046, 0.012, 0.018), STEEL, Vector3(0, 0, -0.24))
		_beveled_piece(Vector3(0.069, 0.014, -0.109), Vector3(0.025, 0.021, 0.031), DARK)
	elif ak:
		_box(Vector3(0.036, 0.032, -0.118), Vector3(0.032, 0.014, 0.034), STEEL)
		_box(Vector3(0.053, 0.030, -0.111), Vector3(0.018, 0.020, 0.019), EDGE)
	else:
		_box(Vector3(0.0, 0.052, 0.023), Vector3(0.057, 0.012, 0.022), DARK)
	bolt = _part("PiezaMovil")
	_setup_grip_targets()

	flash = Sprite3D.new()
	flash.texture = ProcGen.muzzle_flash_texture()
	flash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flash.pixel_size = 0.00145 if smg else 0.00165
	flash.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	flash.shaded = false
	flash.position = Vector3(0, 0.018, -0.605 if smg else -0.825)
	if weapon_id == "condor":
		flash.position = Vector3(0, 0.032, -0.303)
		flash.pixel_size = 0.0018
	elif top_mag:
		flash.position = Vector3(0, 0.014, -0.474)
	elif weapon_id == "sierra":
		flash.position = Vector3(0, 0.028, -0.854)
	elif pistol:
		flash.position = Vector3(0, 0.037, -0.237)
	elif shotgun:
		flash.position = Vector3(0, 0.035, -0.776)
		flash.pixel_size = 0.0020
	if ak:
		flash.position = Vector3(0, 0.036, -0.793)
	elif sniper:
		flash.position = Vector3(0, 0.026, -1.001)
		flash.pixel_size = 0.002
	flash.hide()
	add_child(flash)
	pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)


func _setup_grip_targets() -> void:
	var dominant_position := PISTOL_HAND if pistol else firing_grip
	var dominant_rotation := Vector3.ZERO if pistol else Vector3(-0.08, 0.02, 0.03)
	primary_grip = _grip_marker(body, "AgarreDominante", dominant_position, dominant_rotation)
	var support_parent := bolt if shotgun else body
	support_grip_target = _grip_marker(support_parent, "AgarreApoyo", hand_rest, support_angle)
	if pistol:
		support_grip_target.basis = Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN).rotated(Vector3.FORWARD, 0.2)

	var reload_rotation := Vector3(-0.43, 0.0, -0.85)
	if top_mag:
		reload_rotation = Vector3(-0.10, -0.08, 0.83)
	elif smg:
		reload_rotation += Vector3(0.08, 0.13, -0.11)
	elif pistol:
		reload_rotation += Vector3(-0.16, -0.14, 0.13)
	elif sniper:
		reload_rotation += Vector3(0.10, 0.09, 0.06)
	elif shotgun:
		reload_rotation = Vector3(-0.32, 0.12, -0.5)
	reload_grip_target = _grip_marker(mag, "AgarreRecarga", mag_grip, reload_rotation)

	if ak:
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", AK_HANDLE)
	elif sniper:
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", SNIPER_BOLT_CONTACT)
	elif shotgun:
		moving_grip_target = _grip_marker(mag, "ContactoGuante", Vector3.ZERO)


func _grip_marker(parent: Node3D, label: String, offset: Vector3, angles := Vector3.ZERO) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = label
	marker.position = offset
	marker.rotation = angles
	parent.add_child(marker)
	return marker


# Los marcadores son hijos directos de las piezas animadas del viewmodel.
func _grip_in_viewmodel(marker: Marker3D) -> Transform3D:
	return (marker.get_parent() as Node3D).transform * marker.transform


var accessory: MeshInstance3D
var installed_attachment := 0


func set_attachment(id: int) -> void:
	if id == installed_attachment:
		return
	installed_attachment = id
	if is_instance_valid(accessory):
		accessory.hide()
		accessory.queue_free()
		accessory = null
	if id == 3 and not shotgun and extended_mag_mesh == null:
		_begin()
		_build_magazine(true)
		extended_mag_mesh = _st.commit()
	mag.mesh = extended_mag_mesh if id == 3 and not shotgun else standard_mag_mesh
	match id:
		1:
			_begin()
			var muzzle := flash.position + Vector3(0, 0, 0.043)
			_box(muzzle, Vector3(0.050, 0.043, 0.058), STEEL)
			_round(muzzle - Vector3(0, 0, 0.030), Vector2(0.025, 0.021), 0.006, EDGE, 0.013)
			_round(muzzle - Vector3(0, 0, 0.029), Vector2(0.013, 0.013), 0.004, DARK)
			for vent in range(3):
				_box(muzzle + Vector3(0, 0.022, 0.017 - vent * 0.016),
					Vector3(0.031, 0.003, 0.006), RUBBER)
				_box(muzzle + Vector3(0.026, 0.004, 0.017 - vent * 0.016),
					Vector3(0.003, 0.016, 0.006), RUBBER)
			accessory = _part("Compensador")
		2:
			_begin()
			var mount := Vector3(0.048, 0.015, hand_rest.z - 0.075)
			if pistol:
				mount = Vector3(0.010, -0.019, -0.132)
			_box(mount, Vector3(0.032, 0.027, 0.065), DARK)
			_box(mount + Vector3(0.013, 0.009, 0.01), Vector3(0.008, 0.014, 0.028), EDGE)
			_round(mount - Vector3(0, 0, 0.033), Vector2(0.009, 0.009), 0.012, EDGE)
			_round(mount - Vector3(0, 0, 0.040), Vector2(0.004, 0.004), 0.004, Color("#ff514b"))
			accessory = _part("Láser")
			var beam := MeshInstance3D.new()
			var ray := BoxMesh.new()
			ray.size = Vector3(0.002, 0.002, 0.65)
			beam.mesh = ray
			beam.position = mount - Vector3(0, 0, 0.365)
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color = Color(1.0, 0.06, 0.04, 0.48)
			beam.material_override = material
			accessory.add_child(beam)
		3:
			if shotgun:
				_begin()
				_round(Vector3(0, -0.020, -0.696), Vector2(0.017, 0.017), 0.089, STEEL)
				accessory = _part("Tubo ampliado")


func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _part(label: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = _st.commit()
	mesh.material_override = _finish if _finish != null else _mat
	add_child(mesh)
	return mesh


func _build_m4() -> void:
	hand_rest = Vector3(-0.037, -0.046, -0.414)
	support_angle = Vector3(0.08, -0.10, 0.19)
	mag_seat = Vector3(0.0, -0.043, -0.210)
	mag_grip = Vector3(-0.040, -0.116, 0.010)
	sight_point = Vector3(0.0, 0.119, -0.255)
	rear_sight = Vector3(0.0, sight_point.y, -0.148)

	# Cajón superior, brocal, ventana lateral y pistolete.
	_beveled_piece(Vector3(0, 0.021, -0.145), Vector3(0.059, 0.059, 0.328), Color("#565e5e"))
	_beveled_piece(Vector3(0, -0.025, -0.133), Vector3(0.051, 0.035, 0.286), DARK)
	_box(Vector3(0, 0.048, -0.153), Vector3(0.050, 0.008, 0.327), EDGE)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.030, 0.002, -0.135), Vector3(0.004, 0.005, 0.250), Color("#737b76"))
		_box(Vector3(side * 0.026, -0.012, -0.079), Vector3(0.004, 0.010, 0.018), DARK)
	_box(Vector3(0.031, 0.022, -0.192), Vector3(0.007, 0.022, 0.082), DARK)
	_box(Vector3(0.035, 0.020, -0.174), Vector3(0.003, 0.010, 0.042), EDGE)
	_box(Vector3(0, -0.022, -0.214), Vector3(0.057, 0.051, 0.077), STEEL)
	_box(Vector3(0, -0.091, -0.019), Vector3(0.036, 0.117, 0.048), POLYMER, Vector3(-0.29, 0, 0))
	_box(Vector3(0, -0.061, -0.091), Vector3(0.019, 0.009, 0.071), STEEL)

	_box(Vector3(0.031, 0.000, -0.123), Vector3(0.004, 0.009, 0.025), EDGE)
	_box(Vector3(0.030, -0.012, 0.015), Vector3(0.006, 0.019, 0.014), DARK)
	_round(Vector3(0, 0.011, 0.092), Vector2(0.017, 0.017), 0.178, DARK)
	_beveled_piece(Vector3(0, 0.017, 0.156), Vector3(0.054, 0.044, 0.127), Color("#4c524a"))
	_box(Vector3(0, 0.036, 0.154), Vector3(0.040, 0.006, 0.111), EDGE)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.027, 0.010, 0.167), Vector3(0.004, 0.013, 0.084), DARK)
	_box(Vector3(0, -0.010, 0.192), Vector3(0.026, 0.017, 0.095), DARK, Vector3(0.25, 0, 0))
	_beveled_piece(Vector3(0, 0.001, 0.223), Vector3(0.051, 0.067, 0.019), RUBBER)

	_beveled_piece(Vector3(0, 0.013, -0.424), Vector3(0.072, 0.065, 0.25), Color("#454947"))
	for side in [-1.0, 1.0]:
		for i in 6:
			var z := -0.336 - i * 0.036
			_box(Vector3(side * 0.035, 0.008, z), Vector3(0.005, 0.013, 0.021), RUBBER)
			_box(Vector3(side * 0.036, 0.017, z), Vector3(0.005, 0.003, 0.021), EDGE)
	for end in [-0.305, -0.544]:
		_round(Vector3(0, 0.014, end), Vector2(0.034, 0.032), 0.013, DARK)
	for i in 15:
		_box(Vector3(0, 0.054, -0.006 - i * 0.035), Vector3(0.043, 0.010, 0.022), EDGE)

	_round(Vector3(0, 0.018, -0.635), Vector2(0.012, 0.012), 0.224, STEEL)
	_round(Vector3(0, 0.018, -0.749), Vector2(0.018, 0.018), 0.045, DARK, 0.010)
	_box(Vector3(0, 0.043, -0.561), Vector3(0.028, 0.026, 0.038), DARK)
	_box(Vector3(-0.013, 0.065, -0.555), Vector3(0.007, 0.041, 0.013), STEEL, Vector3(-0.30, 0, -0.35))
	_box(Vector3(0.013, 0.065, -0.555), Vector3(0.007, 0.041, 0.013), STEEL, Vector3(-0.30, 0, 0.35))

func set_optic(id: int) -> void:
	if weapon_id != "rifle" or installed_optic == id:
		return
	installed_optic = id
	if optic != null:
		optic.hide()
		optic.queue_free()
	_begin()
	match id:
		1:
			sight_point = Vector3(0, 0.110, -0.255)
			rear_sight = Vector3(0, sight_point.y, -0.148)
			_box(Vector3(0, 0.076, -0.207), Vector3(0.052, 0.040, 0.092), DARK)
			_round(Vector3(0, sight_point.y, -0.219), Vector2(0.035, 0.033), 0.090, STEEL, 0.026)
			_round(sight_point, Vector2(0.013, 0.013), 0.001, Color("#ea9e55"), 0.011)
			_round(sight_point, Vector2(0.0016, 0.0016), 0.001, Color("#ff754f"))
		2:
			sight_point = Vector3(0, 0.090, -0.555)
			rear_sight = Vector3(0, sight_point.y, -0.104)
			_box(rear_sight - Vector3(0, 0.020, 0), Vector3(0.036, 0.028, 0.040), DARK)
			_round(rear_sight, Vector2(0.020, 0.020), 0.018, STEEL, 0.013)
			_box(sight_point - Vector3(0, 0.012, 0), Vector3(0.005, 0.024, 0.009), EDGE)
		_:
			sight_point = Vector3(0, 0.119, -0.255)
			rear_sight = Vector3(0, sight_point.y, -0.148)
			_box(Vector3(0, 0.074, -0.193), Vector3(0.061, 0.030, 0.077), DARK)
			_box(Vector3(0, 0.089, -0.199), Vector3(0.076, 0.012, 0.063), STEEL)
			for side in [-1.0, 1.0]:
				_box(Vector3(side * 0.037, 0.120, -0.202), Vector3(0.011, 0.064, 0.058), STEEL)
			_box(Vector3(0, 0.154, -0.202), Vector3(0.078, 0.012, 0.058), DARK)
			_box(Vector3(0, 0.148, -0.170), Vector3(0.075, 0.004, 0.008), EDGE)
			_round(sight_point, Vector2(0.00175, 0.00175), 0.0015, Color("#ff5844"))
	optic = _part("Mira")


func _build_mp5() -> void:
	hand_rest = Vector3(-0.036, -0.062, -0.349)
	support_angle = Vector3(0.12, -0.08, 0.13)
	firing_grip = Vector3(0.028, -0.088, 0.005)
	mag_seat = Vector3(0.0, -0.048, -0.235)
	mag_grip = Vector3(-0.029, -0.146, 0.000)
	sight_point = Vector3(0.0, 0.088, -0.469)
	rear_sight = Vector3(0.0, sight_point.y, -0.068)

	_round(Vector3(0, 0.009, -0.152), Vector2(0.032, 0.039), 0.320, Color("#475961"))
	_beveled_piece(Vector3(0, 0.041, -0.163), Vector3(0.021, 0.014, 0.273), EDGE)
	_box(Vector3(0.033, 0.017, -0.177), Vector3(0.004, 0.019, 0.061), DARK)
	_box(Vector3(0.035, 0.027, -0.177), Vector3(0.003, 0.003, 0.063), EDGE)
	_box(Vector3(0, -0.026, -0.128), Vector3(0.053, 0.045, 0.258), POLYMER)
	_box(Vector3(0, -0.097, -0.021), Vector3(0.039, 0.122, 0.050), POLYMER, Vector3(-0.33, 0, 0))
	_box(Vector3(0, -0.065, -0.100), Vector3(0.018, 0.008, 0.062), DARK)
	_box(Vector3(0, -0.031, -0.234), Vector3(0.047, 0.047, 0.046), STEEL)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.031, 0.008, -0.144), Vector3(0.005, 0.009, 0.257), EDGE)
		_box(Vector3(side * 0.025, 0.011, 0.103), Vector3(0.012, 0.014, 0.205), DARK)
	_beveled_piece(Vector3(0, -0.010, 0.204), Vector3(0.058, 0.085, 0.024), RUBBER)

	_round(Vector3(0, -0.008, -0.362), Vector2(0.034, 0.036), 0.177, POLYMER)
	for i in 3:
		_box(Vector3(-0.031, -0.013, -0.405 + i * 0.035), Vector3(0.008, 0.015, 0.016), DARK)
	_box(Vector3(0.030, -0.003, -0.215), Vector3(0.005, 0.019, 0.045), DARK)
	_round(Vector3(0, 0.045, -0.374), Vector2(0.014, 0.017), 0.176, DARK)
	_round(Vector3(0, 0.018, -0.483), Vector2(0.013, 0.012), 0.128, STEEL)
	_round(Vector3(0, 0.018, -0.542), Vector2(0.019, 0.019), 0.028, DARK, 0.011)

	# Tambor trasero y aro delantero. Ambos dejan ver el poste central.
	_box(Vector3(0, 0.051, rear_sight.z), Vector3(0.054, 0.035, 0.041), DARK)
	_round(rear_sight, Vector2(0.031, 0.031), 0.027, DARK, 0.022)
	_box(Vector3(0, 0.048, sight_point.z), Vector3(0.032, 0.031, 0.027), DARK)
	_round(sight_point, Vector2(0.025, 0.025), 0.016, STEEL, 0.019)
	_box(sight_point - Vector3(0, 0.011, 0), Vector3(0.005, 0.022, 0.010), EDGE)


func _build_1911() -> void:
	var walnut := Color("#6d432f")
	hand_rest = PISTOL_SUPPORT
	mag_seat = Vector3(0, -0.034, 0.012)
	mag_grip = Vector3(-0.035, -0.064, 0.003)
	rear_sight = Vector3(0, 0.061, 0.024)
	sight_point = Vector3(0, 0.061, -0.182)
	_beveled_piece(Vector3(0, 0.004, -0.073), Vector3(0.038, 0.027, 0.212), Color("#555753"))
	_round(Vector3(0, 0.032, -0.176), Vector2(0.010, 0.010), 0.076, EDGE, 0.006)
	_beveled_piece(Vector3(0, -0.058, 0.022), Vector3(0.037, 0.102, 0.050), DARK, Vector3(-0.28, 0, 0))
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.019, -0.061, 0.024), Vector3(0.008, 0.085, 0.042), walnut, Vector3(-0.28, 0, 0))
	for side in [-1.0, 1.0]:
		for groove in 5:
			_box(Vector3(side * 0.024, -0.055 - groove * 0.006, 0.028),
				Vector3(0.003, 0.002, 0.025), walnut.lightened(0.16), Vector3(-0.28, 0, 0))
		for screw in [Vector2(-0.047, 0.013), Vector2(-0.081, 0.030)]:
			_box(Vector3(side * 0.023, screw.x, screw.y), Vector3(0.003, 0.006, 0.006), EDGE)
	_box(Vector3(0, -0.043, -0.047), Vector3(0.018, 0.010, 0.066), DARK)
	_box(Vector3(0, -0.020, -0.079), Vector3(0.017, 0.038, 0.010), DARK)
	_box(Vector3(0, -0.020, -0.031), Vector3(0.008, 0.032, 0.009), EDGE)



func _build_1911_slide() -> void:
	# Las secciones comparten el perfil para mantener continuos los biseles del metal.
	const PROFILE := [
		Vector2(-0.015, 0.013), Vector2(-0.021, 0.019), Vector2(-0.021, 0.034),
		Vector2(-0.017, 0.044), Vector2(-0.011, 0.049), Vector2(0.011, 0.049),
		Vector2(0.017, 0.044), Vector2(0.021, 0.034), Vector2(0.021, 0.019), Vector2(0.015, 0.013),
	]
	const TONES := [
		Color("#696962"), Color("#737570"), Color("#878985"), Color("#a2a49a"),
		Color("#858982"), Color("#a2a49a"), Color("#878985"), Color("#737570"),
		Color("#696962"), Color("#42443f"),
	]
	for i in PROFILE.size():
		var a: Vector2 = PROFILE[i]
		var b: Vector2 = PROFILE[(i + 1) % PROFILE.size()]
		var front_a := Vector3(a.x * 0.89, a.y, -0.195)
		var front_b := Vector3(b.x * 0.89, b.y, -0.195)
		var rear_a := Vector3(a.x, a.y, 0.031)
		var rear_b := Vector3(b.x, b.y, 0.031)
		_quad(front_a, front_b, rear_b, rear_a, TONES[i])
		_quad(rear_a, rear_b, Vector3(0, 0.031, 0.031), Vector3(0, 0.031, 0.031), Color("#626763"))
	_round(Vector3(0, 0.031, -0.198), Vector2(0.012, 0.012), 0.010, Color("#a3a39a"), 0.007)
	_round(Vector3(0, 0.031, -0.192), Vector2(0.008, 0.008), 0.004, DARK)
	_box(Vector3(0.012, 0.048, -0.099), Vector3(0.010, 0.002, 0.041), Color("#3a3b38"))
	_beveled_piece(Vector3(0, 0.030, 0.033), Vector3(0.027, 0.028, 0.006), Color("#575d58"))
	_box(Vector3(0, 0.034, 0.037), Vector3(0.010, 0.010, 0.002), Color("#747a70"))
	_round(Vector3(0, 0.034, 0.038), Vector2(0.0032, 0.0032), 0.002, DARK)
	_beveled_piece(Vector3(0, 0.053, rear_sight.z), Vector3(0.038, 0.009, 0.017), DARK)
	for side in [-1.0, 1.0]:
		for i in 6:
			_box(Vector3(side * 0.021, 0.026, 0.016 - i * 0.006),
				Vector3(0.0018, 0.018, 0.0026), Color("#53554f"), Vector3(0.13, 0, 0))
		_box(Vector3(side * 0.013, 0.057, rear_sight.z),
			Vector3(0.009, 0.008, 0.012), DARK)
	_box(sight_point - Vector3(0, 0.006, 0), Vector3(0.005, 0.013, 0.008), DARK)


func _build_shotgun() -> void:
	var wood := Color("#71533a")
	hand_rest = Vector3(-0.041, -0.073, -0.387)
	support_angle = Vector3(0.14, -0.14, 0.14)
	firing_grip = Vector3(0.029, -0.069, -0.002)
	mag_seat = Vector3(-0.026, -0.061, -0.164)
	mag_grip = Vector3(-0.043, -0.045, 0.032)
	rear_sight = Vector3(0, 0.070, -0.060)
	sight_point = Vector3(0, 0.070, -0.690)
	_beveled_piece(Vector3(0, 0.003, -0.136), Vector3(0.060, 0.082, 0.249), Color("#546673"))
	_box(Vector3(0, 0.043, -0.144), Vector3(0.035, 0.006, 0.227), Color("#637681"))
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.030, -0.024, -0.148), Vector3(0.003, 0.005, 0.192), EDGE)
		for z in [-0.081, -0.196]:
			_box(Vector3(side * 0.031, -0.014, z), Vector3(0.004, 0.009, 0.009), DARK)
	_box(Vector3(-0.032, -0.019, -0.151), Vector3(0.004, 0.022, 0.090), DARK)
	_box(Vector3(0.0, -0.068, -0.024), Vector3(0.045, 0.119, 0.057), wood, Vector3(-0.35, 0, 0))
	_beveled_piece(Vector3(0, -0.013, 0.129), Vector3(0.057, 0.081, 0.210), wood)
	_beveled_piece(Vector3(0, -0.029, 0.191), Vector3(0.053, 0.069, 0.112), wood.darkened(0.13))
	_box(Vector3(0, -0.057, -0.095), Vector3(0.023, 0.009, 0.068), DARK)
	_box(Vector3(0, -0.041, -0.126), Vector3(0.025, 0.035, 0.011), DARK)
	_box(Vector3(0.031, 0.014, -0.152), Vector3(0.006, 0.023, 0.087), DARK)
	_box(Vector3(0.033, 0.004, -0.154), Vector3(0.006, 0.004, 0.092), EDGE)
	_beveled_piece(Vector3(0, -0.026, 0.227), Vector3(0.057, 0.080, 0.022), RUBBER)
	_round(Vector3(0, 0.032, -0.483), Vector2(0.015, 0.015), 0.547, Color("#424f5b"))
	_round(Vector3(0, 0.032, -0.749), Vector2(0.019, 0.019), 0.018, EDGE, 0.012)
	_round(Vector3(0, -0.020, -0.447), Vector2(0.017, 0.017), 0.400, STEEL)
	_round(Vector3(0, -0.020, -0.649), Vector2(0.020, 0.019), 0.016, DARK)
	_box(Vector3(0, 0.005, -0.585), Vector3(0.029, 0.038, 0.018), STEEL)
	_round(sight_point, Vector2(0.003, 0.003), 0.006, Color("#ffc67d"))
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.014, rear_sight.y - 0.009, rear_sight.z), Vector3(0.007, 0.018, 0.022), EDGE)


func _build_ak() -> void:
	var wood := Color("#845237")
	hand_rest = Vector3(-0.032, -0.045, -0.393)
	support_angle = Vector3(0.11, -0.09, 0.16)
	firing_grip = Vector3(0.034, -0.091, 0.006)
	mag_seat = Vector3(0.0, -0.046, -0.205)
	mag_grip = Vector3(-0.036, -0.136, 0.002)
	sight_point = Vector3(0.0, 0.104, -0.687)
	rear_sight = Vector3(0.0, sight_point.y, -0.294)
	_beveled_piece(Vector3(0, 0.009, -0.138), Vector3(0.060, 0.092, 0.343), Color("#535750"))
	_round(Vector3(0, 0.042, -0.144), Vector2(0.031, 0.025), 0.279, Color("#464d4e"))
	for groove in 5:
		var z := -0.235 + groove * 0.039
		_box(Vector3(0, 0.065, z), Vector3(0.041, 0.005, 0.009), EDGE)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.031, -0.022, -0.139), Vector3(0.004, 0.006, 0.270), EDGE)
		for z in [-0.272, -0.035, 0.008]:
			_box(Vector3(side * 0.032, -0.011, z), Vector3(0.004, 0.008, 0.008), DARK)
	_box(Vector3(0.032, 0.033, -0.125), Vector3(0.005, 0.019, 0.164), RUBBER)
	_box(Vector3(0, -0.087, -0.015), Vector3(0.037, 0.110, 0.061), wood, Vector3(-0.31, 0, 0))
	_box(Vector3(0, -0.053, -0.088), Vector3(0.018, 0.010, 0.070), DARK)
	_beveled_piece(Vector3(0, -0.025, 0.143), Vector3(0.055, 0.074, 0.253), wood, Vector3(0.16, 0, 0))
	_beveled_piece(Vector3(0, -0.045, 0.27), Vector3(0.057, 0.068, 0.018), DARK)
	_box(Vector3(0.033, 0.008, -0.047), Vector3(0.004, 0.008, 0.095), EDGE, Vector3(-0.12, 0, 0))
	_round(Vector3(0, 0.036, -0.543), Vector2(0.012, 0.012), 0.462, STEEL)
	_round(Vector3(0, 0.036, -0.771), Vector2(0.017, 0.017), 0.036, DARK, 0.010)
	_round(Vector3(0, 0.064, -0.470), Vector2(0.014, 0.014), 0.236, DARK)
	_beveled_piece(Vector3(0, 0.012, -0.402), Vector3(0.056, 0.056, 0.218), wood)
	_box(Vector3(0, 0.055, -0.411), Vector3(0.047, 0.024, 0.168), wood)
	_box(Vector3(0, 0.070, rear_sight.z), Vector3(0.039, 0.036, 0.058), DARK)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.028, 0.015, -0.406), Vector3(0.005, 0.013, 0.116), Color("#653d2a"))
		_box(rear_sight + Vector3(side * 0.012, -0.007, 0), Vector3(0.013, 0.017, 0.033), DARK)
		_box(sight_point + Vector3(side * 0.014, -0.017, 0), Vector3(0.006, 0.039, 0.013), STEEL)
	_box(sight_point - Vector3(0, 0.035, 0), Vector3(0.028, 0.051, 0.020), DARK)
	_box(sight_point - Vector3(0, 0.013, 0), Vector3(0.005, 0.028, 0.009), EDGE)


func _build_sniper() -> void:
	var stock := Color("#77765c")
	hand_rest = Vector3(-0.035, -0.068, -0.414)
	support_angle = Vector3(0.09, -0.19, 0.15)
	firing_grip = Vector3(0.028, -0.086, 0.013)
	mag_seat = Vector3(0, -0.040, -0.201)
	mag_grip = Vector3(-0.025, -0.052, -0.008)
	sight_point = Vector3(0, 0.119, -0.341)
	rear_sight = Vector3(0, sight_point.y, -0.052)
	_beveled_piece(Vector3(0, -0.022, -0.176), Vector3(0.059, 0.060, 0.305), stock)
	_beveled_piece(Vector3(0, 0.021, -0.177), Vector3(0.055, 0.044, 0.296), Color("#68736e"))
	_box(Vector3(0, 0.044, -0.205), Vector3(0.039, 0.008, 0.234), DARK)
	for tooth in 8:
		_box(Vector3(0, 0.050, -0.102 - tooth * 0.028), Vector3(0.042, 0.005, 0.013), EDGE)
	_box(Vector3(0, -0.088, -0.005), Vector3(0.037, 0.118, 0.053), DARK, Vector3(-0.25, 0, 0))
	_beveled_piece(Vector3(0, -0.051, 0.159), Vector3(0.051, 0.076, 0.268), stock)
	_beveled_piece(Vector3(0, -0.004, 0.168), Vector3(0.045, 0.030, 0.131), POLYMER)
	_box(Vector3(0, -0.063, -0.093), Vector3(0.018, 0.009, 0.066), DARK)
	_box(Vector3(0, -0.045, -0.124), Vector3(0.018, 0.034, 0.009), DARK)
	_box(Vector3(0.029, 0.025, -0.165), Vector3(0.004, 0.017, 0.104), DARK)
	_box(Vector3(0, -0.042, 0.298), Vector3(0.051, 0.091, 0.026), RUBBER)
	_beveled_piece(Vector3(0, -0.019, -0.426), Vector3(0.061, 0.052, 0.246), stock)
	for side in [-1.0, 1.0]:
		for i in 3:
			_box(Vector3(side * 0.030, -0.013, -0.462 + 0.035 * i),
				Vector3(0.005, 0.008, 0.021), stock.darkened(0.28))
	_round(Vector3(0, 0.026, -0.641), Vector2(0.014, 0.014), 0.657, STEEL)
	_round(Vector3(0, 0.026, -0.975), Vector2(0.023, 0.020), 0.042, DARK, 0.013)
	for mount in [-0.135, -0.298]:
		_box(Vector3(0, 0.071, mount), Vector3(0.042, 0.051, 0.022), EDGE)
	_round(Vector3(0, sight_point.y, -0.205), Vector2(0.028, 0.028), 0.223, DARK, 0.024)
	_round(sight_point, Vector2(0.045, 0.043), 0.075, Color("#626958"), 0.035)
	_round(Vector3(0, sight_point.y, -0.295), Vector2(0.035, 0.034), 0.057, Color("#7d806a"), 0.026)
	_round(rear_sight - Vector3(0, 0, 0.034), Vector2(0.033, 0.033), 0.015, EDGE, 0.027)
	_round(rear_sight, Vector2(0.038, 0.038), 0.050, DARK, 0.029)
	_round(rear_sight - Vector3(0, 0, 0.015), Vector2(0.028, 0.028), 0.003, Color("#243f40"))
	_box(rear_sight + Vector3(-0.010, 0.013, -0.012), Vector3(0.014, 0.004, 0.002),
		Color("#638481"), Vector3(0, 0, 0.28))
	_round(rear_sight + Vector3(0, 0, 0.021), Vector2(0.032, 0.032), 0.011, Color("#55736e"), 0.026)
	_round(sight_point - Vector3(0, 0, 0.031), Vector2(0.039, 0.039), 0.011, Color("#55736e"), 0.031)
	_box(Vector3(0, 0.151, -0.197), Vector3(0.028, 0.017, 0.027), EDGE)
	_box(Vector3(0, 0.162, -0.197), Vector3(0.022, 0.008, 0.024), DARK)
	_box(Vector3(0.032, 0.117, -0.197), Vector3(0.016, 0.029, 0.031), EDGE)


func _build_arista() -> void:
	var shell := Color("#4d5c55")
	hand_rest = Vector3(-0.033, -0.056, -0.282)
	support_angle = Vector3(0.10, -0.10, 0.18)
	firing_grip = Vector3(0.029, -0.075, -0.023)
	mag_seat = Vector3(0, 0.058, -0.163)
	mag_grip = Vector3(-0.021, 0.028, -0.067)
	rear_sight = Vector3(0, 0.110, 0.038)
	sight_point = Vector3(0, 0.110, -0.346)
	_beveled_piece(Vector3(0, 0.003, -0.175), Vector3(0.072, 0.077, 0.406), shell)
	_beveled_piece(Vector3(0, -0.018, 0.059), Vector3(0.067, 0.101, 0.142), Color("#627363"))
	_box(Vector3(0, -0.076, -0.012), Vector3(0.044, 0.086, 0.046), SHELL_DARK)
	_box(Vector3(0, -0.102, -0.141), Vector3(0.027, 0.025, 0.217), shell)
	_beveled_piece(Vector3(0, -0.058, -0.235), Vector3(0.060, 0.073, 0.074), shell, Vector3(0.42, 0, 0))
	_beveled_piece(Vector3(0, -0.028, -0.293), Vector3(0.063, 0.056, 0.088), RUBBER)
	_beveled_piece(Vector3(0, -0.022, 0.126), Vector3(0.067, 0.099, 0.022), RUBBER)
	# El cargador reposa sobre una cuna fija entre las torres de las miras.
	_beveled_piece(Vector3(0, 0.045, -0.163), Vector3(0.057, 0.026, 0.261), Color("#3a4741"))
	_beveled_piece(Vector3(0, 0.057, 0.038), Vector3(0.059, 0.048, 0.050), STEEL)
	_beveled_piece(Vector3(0, 0.061, -0.346), Vector3(0.055, 0.060, 0.046), STEEL)
	_round(Vector3(0, 0.014, -0.395), Vector2(0.013, 0.013), 0.086, STEEL)
	_round(Vector3(0, 0.014, -0.451), Vector2(0.020, 0.016), 0.030, SHELL_DARK, 0.009)
	for side in [-1.0, 1.0]:
		for index in 5:
			_box(Vector3(side * 0.036, 0.016, -0.275 + index * 0.035),
				Vector3(0.003, 0.012, 0.018), SHELL_DARK, Vector3(0.2, 0, 0))
		_box(Vector3(side * 0.031, 0.031, -0.324), Vector3(0.010, 0.043, 0.055), STEEL)
	_notched_rear_sight(0.023, 0.034)
	_front_sight_post(0.034)


func _build_condor() -> void:
	var dark_bronze := Color("#706350")
	hand_rest = PISTOL_SUPPORT + Vector3(-0.003, 0, -0.004)
	mag_seat = Vector3(0, -0.034, 0.012)
	mag_grip = Vector3(-0.035, -0.064, 0.003)
	rear_sight = Vector3(0, 0.082, 0.029)
	sight_point = Vector3(0, 0.082, -0.260)
	_beveled_piece(Vector3(0, -0.004, -0.119), Vector3(0.052, 0.031, 0.313), SHELL_DARK)
	_box(Vector3(0, 0.017, -0.083), Vector3(0.050, 0.023, 0.222), STEEL)
	_beveled_piece(Vector3(0, 0.033, -0.196), Vector3(0.058, 0.047, 0.188), dark_bronze)
	_round(Vector3(0, 0.032, -0.282), Vector2(0.0145, 0.0145), 0.023, SHELL_DARK, 0.009)
	_beveled_piece(Vector3(0, -0.058, 0.022), Vector3(0.039, 0.102, 0.052), DARK, Vector3(-0.28, 0, 0))
	for side in [-1.0, 1.0]:
		_beveled_piece(Vector3(side * 0.019, -0.061, 0.024), Vector3(0.009, 0.085, 0.041),
			Color("#383c37"), Vector3(-0.28, 0, 0))
		for index in 3:
			_box(Vector3(side * 0.029, 0.032, -0.174 - index * 0.028), Vector3(0.004, 0.010, 0.017), SHELL_DARK)
	_box(Vector3(0, -0.055, -0.059), Vector3(0.022, 0.012, 0.084), SHELL_DARK)
	_box(Vector3(0, -0.028, -0.098), Vector3(0.020, 0.054, 0.021), SHELL_DARK)
	_beveled_piece(Vector3(0, -0.047, -0.017), Vector3(0.024, 0.029, 0.035), SHELL_DARK, Vector3(0.26, 0, 0))
	_box(Vector3(0, -0.026, -0.043), Vector3(0.008, 0.038, 0.009), STEEL)
	_front_sight_post(0.033)


func _build_sierra() -> void:
	var polymer := Color("#647258")
	hand_rest = Vector3(-0.034, -0.059, -0.406)
	support_angle = Vector3(0.11, -0.12, 0.18)
	firing_grip = Vector3(0.029, -0.085, 0.001)
	mag_seat = Vector3(0, -0.047, -0.232)
	mag_grip = Vector3(-0.031, -0.082, 0.006)
	rear_sight = Vector3(0, 0.094, -0.054)
	sight_point = Vector3(0, 0.094, -0.566)
	_beveled_piece(Vector3(0, 0.004, -0.163), Vector3(0.062, 0.085, 0.340), Color("#4d565a"))
	_round(Vector3(0, 0.034, -0.172), Vector2(0.030, 0.027), 0.317, SHELL_DARK)
	_beveled_piece(Vector3(0, -0.009, 0.018), Vector3(0.055, 0.067, 0.071), STEEL)
	_beveled_piece(Vector3(0, -0.006, -0.332), Vector3(0.068, 0.071, 0.048), STEEL)
	_beveled_piece(Vector3(0, -0.037, -0.232), Vector3(0.055, 0.033, 0.087), STEEL)
	_beveled_piece(Vector3(0, -0.009, -0.447), Vector3(0.071, 0.069, 0.234), polymer)
	_beveled_piece(Vector3(0, -0.016, 0.141), Vector3(0.059, 0.079, 0.241), polymer)
	_box(Vector3(0, -0.093, -0.019), Vector3(0.038, 0.112, 0.045), SHELL_DARK, Vector3(-0.28, 0, 0))
	_box(Vector3(0, -0.062, -0.087), Vector3(0.017, 0.010, 0.082), DARK)
	_box(Vector3(0, -0.046, -0.124), Vector3(0.019, 0.038, 0.014), DARK)
	_beveled_piece(Vector3(0, -0.017, 0.262), Vector3(0.064, 0.084, 0.020), RUBBER)
	_round(Vector3(0, 0.028, -0.686), Vector2(0.012, 0.012), 0.270, STEEL)
	_round(Vector3(0, 0.028, -0.813), Vector2(0.017, 0.017), 0.069, SHELL_DARK, 0.009)
	for side in [-1.0, 1.0]:
		for index in 7:
			var z := -0.351 - index * 0.028
			_box(Vector3(side * 0.035, 0.006, z), Vector3(0.005, 0.014, 0.013),
				polymer.darkened(0.3), Vector3(0.20, 0, -0.08))
	_box(Vector3(0, 0.061, rear_sight.z), Vector3(0.050, 0.028, 0.042), STEEL)
	_round(rear_sight, Vector2(0.023, 0.023), 0.022, SHELL_DARK, 0.014)
	_round(Vector3(0, 0.028, sight_point.z), Vector2(0.020, 0.019), 0.040, STEEL)
	_box(Vector3(0, 0.054, sight_point.z), Vector3(0.022, 0.059, 0.028), DARK)
	_round(sight_point, Vector2(0.020, 0.020), 0.012, STEEL, 0.014)
	_box(sight_point - Vector3(0, 0.009, 0), Vector3(0.004, 0.018, 0.010), SHELL_DARK)


func _notched_rear_sight(width: float, base_height: float) -> void:
	_box(rear_sight - Vector3(0, base_height * 0.55, 0), Vector3(width * 2, base_height, 0.021), SHELL_DARK)
	for side in [-1.0, 1.0]:
		_box(rear_sight + Vector3(side * width * 0.52, 0.002, 0), Vector3(0.007, 0.018, 0.019), DARK)


func _front_sight_post(base_height: float) -> void:
	_box(sight_point - Vector3(0, base_height * 0.36, 0), Vector3(0.007, base_height, 0.020), SHELL_DARK)
	_box(sight_point - Vector3(0, 0.002, 0.004), Vector3(0.006, 0.004, 0.004), Color("#bdd19e"))


func _build_knife() -> void:
	_beveled_piece(Vector3(0, 0.005, 0.009), Vector3(0.033, 0.027, 0.106), POLYMER)
	for side in [-1.0, 1.0]:
		_beveled_piece(Vector3(side * 0.015, 0.005, 0.013),
			Vector3(0.006, 0.020, 0.087), Color("#535a50"))
		for rivet in [-0.013, 0.045]:
			_box(Vector3(side * 0.018, 0.007, rivet), Vector3(0.003, 0.007, 0.006), EDGE)
	for groove in 5:
		_box(Vector3(0, 0.019, -0.034 + groove * 0.019), Vector3(0.024, 0.003, 0.008), DARK)
	_beveled_piece(Vector3(0, 0.004, 0.064), Vector3(0.033, 0.026, 0.015), STEEL)
	_beveled_piece(Vector3(0, 0.002, -0.050), Vector3(0.055, 0.019, 0.018), DARK)
	var spine := [Vector3(-0.020, 0, -0.059), Vector3(-0.020, 0, -0.161), Vector3(0.003, 0, -0.213)]
	var center := [Vector3(-0.006, 0, -0.059), Vector3(-0.005, 0, -0.158), spine[2]]
	var edge := [Vector3(0.019, 0, -0.059), Vector3(0.016, 0, -0.150), spine[2]]
	for side in [-1.0, 1.0]:
		var ridge: Vector3 = Vector3.UP * side * 0.005
		for i in 2:
			var next := i + 1
			var tip_offset := ridge if i == 0 else Vector3.ZERO
			_quad(spine[i], spine[next], center[next] + tip_offset, center[i] + ridge,
				Color("#5e7376") if side > 0 else DARK)
			_quad(center[i] + ridge, center[next] + tip_offset, edge[next], edge[i],
				Color("#a5bfbe") if side > 0 else STEEL)
		_quad(Vector3(-0.011, 0.004 * side, -0.075), Vector3(-0.010, 0.004 * side, -0.143),
			Vector3(-0.005, 0.0055 * side, -0.141), Vector3(-0.006, 0.0055 * side, -0.075),
			Color("#52696d"))


func _build_magazine(extended := false) -> void:
	if top_mag:
		var length := 0.276 if extended else 0.244
		_beveled_piece(Vector3(0, 0.007, 0), Vector3(0.045, 0.024, length), Color("#868265"))
		_box(Vector3(0.017, 0.018, 0), Vector3(0.009, 0.003, length * 0.83), Color("#b7a370"))
		_box(Vector3(0, 0.008, -length * 0.45), Vector3(0.048, 0.025, 0.018), DARK)
		for index in 6:
			_box(Vector3(-0.013, 0.019, -0.075 + index * 0.025), Vector3(0.013, 0.002, 0.015), Color("#5a604d"))
		return
	if pistol:
		var extra := 0.041 if extended else 0.0
		_box(Vector3(0, -0.033 - extra * 0.5, 0.005), Vector3(0.022, 0.082 + extra, 0.034), STEEL)
		_box(Vector3(0, -0.075 - extra, 0.006), Vector3(0.033, 0.009, 0.044), DARK)
		if extended:
			_box(Vector3(0, -0.092, 0.006), Vector3(0.027, 0.027, 0.038), POLYMER)
		return
	if shotgun:
		_round(Vector3.ZERO, Vector2(0.009, 0.009), 0.055, Color("#be3935"))
		_round(Vector3(0, 0, 0.025), Vector2(0.0095, 0.0095), 0.008, Color("#d4a453"))
		return
	if sniper or weapon_id == "sierra":
		var height := 0.106 if extended else 0.076
		if weapon_id == "sierra":
			height += 0.041
		_beveled_piece(Vector3(0, -height * 0.5, 0), Vector3(0.040, height, 0.069), STEEL)
		for side in [-1.0, 1.0]:
			_box(Vector3(side * 0.019, -height * 0.46, 0), Vector3(0.004, height * 0.52, 0.017), EDGE)
		_box(Vector3(0, -height, 0), Vector3(0.044, 0.012, 0.073), DARK)
		return
	var width := 0.026 if smg else 0.041
	var depth := 0.038 if smg else 0.066
	var step := 0.052 if smg else 0.043
	var segments := 5 if extended else 4
	for i in segments:
		var bend := float(i * i) * (0.0045 if ak else (0.0033 if smg else 0.0024))
		var center := Vector3(0.0, -step * (i + 0.42), -bend)
		var angle := Vector3(i * (0.129 if ak else (0.105 if smg else 0.06)), 0, 0)
		var finish := Color("#414c53") if smg else Color("#424843")
		_beveled_piece(center, Vector3(width, step + 0.012, depth), finish, angle)
		if i == segments - 1:
			_box(center - Vector3(0, step * 0.43, 0), Vector3(width + 0.006, 0.011, depth + 0.004), STEEL, angle)
		elif not smg:
			for side in [-1.0, 1.0]:
				for rail in [-0.018, 0.018]:
					_box(center + Vector3(side * width * 0.5, 0, rail),
						Vector3(0.004, step, 0.007), STEEL, angle)


func _beveled_piece(center: Vector3, size: Vector3, tint: Color, angles := Vector3.ZERO) -> void:
	# Chaflanes gruesos para que la silueta se lea con el visor pixelado.
	const OUTLINE := [
		Vector2(-0.32, -0.5), Vector2(0.32, -0.5), Vector2(0.5, -0.32), Vector2(0.5, 0.32),
		Vector2(0.32, 0.5), Vector2(-0.32, 0.5), Vector2(-0.5, 0.32), Vector2(-0.5, -0.32),
	]
	var basis := Basis.from_euler(angles)
	var front := center + basis * Vector3(0, 0, -size.z * 0.5)
	var back := center + basis * Vector3(0, 0, size.z * 0.5)
	for index in OUTLINE.size():
		var a: Vector2 = OUTLINE[index] * Vector2(size.x, size.y)
		var b: Vector2 = OUTLINE[(index + 1) % OUTLINE.size()] * Vector2(size.x, size.y)
		var chamfer := minf(0.12 * size.z, 0.009)
		var depth := size.z * 0.5 - chamfer
		var a_near := center + basis * Vector3(a.x, a.y, -depth)
		var b_near := center + basis * Vector3(b.x, b.y, -depth)
		var a_far := center + basis * Vector3(a.x, a.y, depth)
		var b_far := center + basis * Vector3(b.x, b.y, depth)
		var a_front := front + basis * Vector3(a.x * 0.72, a.y * 0.72, 0)
		var b_front := front + basis * Vector3(b.x * 0.72, b.y * 0.72, 0)
		var a_back := back + basis * Vector3(a.x * 0.80, a.y * 0.80, 0)
		var b_back := back + basis * Vector3(b.x * 0.80, b.y * 0.80, 0)
		var tone := 0.82 + ((a.y + b.y) / size.y + 1.0) * 0.16
		_quad(a_front, b_front, b_near, a_near, tint * (tone * 0.93))
		_quad(a_near, b_near, b_far, a_far, tint * tone)
		_quad(a_far, b_far, b_back, a_back, tint * (tone * 1.12))
		_quad(a_front, front, front, b_front, tint * 0.78)
		_quad(a_back, back, back, b_back, tint * 0.90)


func _box(center: Vector3, size: Vector3, color: Color, angles := Vector3.ZERO) -> void:
	var basis := Basis.from_euler(angles)
	for face in BOX_FACES.size():
		_st.set_color(Color(color * FACE_SHADE[face], 1.0))
		for i in TRIANGLES:
			_st.add_vertex(center + basis * (BOX_FACES[face][i] * size))


## Prisma facetado sobre el eje del arma. Con abertura genera un aro hueco.
func _round(center: Vector3, radii: Vector2, depth: float, color: Color, aperture := 0.0) -> void:
	const SIDES := 12
	var half := Vector3(0, 0, depth * 0.5)
	for i in SIDES:
		var dir_a := Vector2.from_angle(TAU * float(i) / SIDES)
		var dir_b := Vector2.from_angle(TAU * float(i + 1) / SIDES)
		var a := center + Vector3(dir_a.x * radii.x, dir_a.y * radii.y, 0.0)
		var b := center + Vector3(dir_b.x * radii.x, dir_b.y * radii.y, 0.0)
		_quad(a - half, b - half, b + half, a + half, color * (0.82 + 0.24 * dir_a.y))
		var inner_a := center + Vector3(dir_a.x * aperture, dir_a.y * aperture, 0.0)
		var inner_b := center + Vector3(dir_b.x * aperture, dir_b.y * aperture, 0.0)
		_quad(a + half, b + half, inner_b + half, inner_a + half, color)
		_quad(b - half, a - half, inner_a - half, inner_b - half, color * 0.8)
		if aperture > 0.0:
			_quad(inner_b - half, inner_a - half, inner_a + half, inner_b + half, color * 0.62)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_st.set_color(Color(color, 1.0))
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)
	_st.add_vertex(a)
	_st.add_vertex(c)
	_st.add_vertex(d)


func pose(ads: float, bob: Vector2, kick: float, raise_k: float,
		reloading: bool, progress: float, empty_reload := false, sprint := 0.0,
		fire_cycle := 1.0, empty_weapon := false, update_arms := true, sway := Vector2.ZERO) -> void:
	if knife:
		_pose_knife(bob, raise_k, sprint, fire_cycle, update_arms)
		return
	var aim := smoothstep(0.0, 1.0, ads)
	var side_reload := smg or weapon_id in ["rifle", "sierra"]
	if reloading and side_reload:
		aim *= 1.0 - smoothstep(0.0, 0.060, progress)
	var hip := HIP_POS if not smg else HIP_POS + Vector3(-0.010, 0.009, 0.030)
	# Ambos puntos de la línea de mira quedan sobre el mismo eje óptico.
	var aimed := Vector3(-sight_point.x, -sight_point.y, -0.290 if smg else -0.240)
	if top_mag:
		hip = Vector3(0.114, -0.143, -0.47)
		aimed.z = -0.29
	elif pistol:
		hip = Vector3(0.071, -0.097, -0.49)
		aimed.z = -0.424
	elif sniper:
		hip = Vector3(0.128, -0.140, -0.55)
	elif shotgun:
		hip = Vector3(0.118, -0.129, -0.57)
		aimed.z = -0.29
	var t := clampf(progress, 0.0, 1.0)
	var lift := 0.0
	if reloading:
		lift = smoothstep(0.03, 0.22, t) * (1.0 - smoothstep(0.78, 1.0, t))
		if not shotgun:
			_reload_clicks(t, empty_reload)
	else:
		_reload_previous = -1.0

	var reload_shift := Vector3(-0.022, 0.044, 0.025)
	var reload_angles := Vector3(0.20, 0.11, -0.25)
	if ak or side_reload or top_mag:
		reload_shift = Vector3.ZERO
	elif sniper:
		reload_shift = Vector3(0.015, 0.078, -0.045)
		reload_angles = Vector3(0.11, -0.11, -0.34)
	elif pistol:
		reload_shift = Vector3(0.041, 0.042, -0.022)
		reload_angles = Vector3(0.14, 0.20, -0.35)
	elif shotgun:
		reload_shift = Vector3(0.048, 0.057, -0.025)
		reload_angles = Vector3(0.15, -0.08, -0.36)
	position = hip.lerp(aimed, aim) + Vector3(bob.x, bob.y, 0.0) * (1.0 - aim) \
		+ Vector3(0.0, -0.28 * raise_k, kick * 0.027) + reload_shift * lift
	# La línea del cañón cruza el eje de la cámara a la distancia de referencia.
	var lateral_offset := Vector3(flash.position.x, flash.position.y, 0)
	var forward := (Vector3.FORWARD * HIP_AIM_DEPTH - hip - lateral_offset).normalized()
	var hip_rotation := Basis.looking_at(forward).get_euler()
	rotation = hip_rotation.lerp(Vector3.ZERO, aim) \
		+ Vector3(0.0, kick * 0.008, 0.10 * raise_k) * (1.0 - aim)
	if reloading:
		if top_mag:
			_apply_top_reload_motion(t)
		elif ak:
			_apply_ak_reload_motion(t)
		elif side_reload:
			_apply_compact_reload_motion(t, empty_reload)
		else:
			_apply_reload_motion(t, lift, reload_angles, empty_reload)
	else:
		_apply_shot_motion(fire_cycle, aim, kick)
	var draw_turn := sin(clampf(raise_k, 0.0, 1.0) * PI)
	if side_reload:
		position.x += 0.029 * draw_turn
		rotation += Vector3(-0.10, -0.04, 0.08) * draw_turn
	else:
		rotation += Vector3(-0.12, 0.07, -0.10) * draw_turn
	var handling := (1.0 - aim) * (1.0 - sprint * 0.65) * (1.0 - lift)
	position += Vector3(-0.013 * sway.x, 0.010 * sway.y, 0.0) * handling
	rotation += Vector3(0.039 * sway.y, 0.044 * sway.x, -0.025 * sway.x) * handling
	position += Vector3(0.034, -0.135, 0.035) * sprint
	rotation += Vector3(-0.40, -0.13, -0.22) * sprint
	_pose_hands(t, reloading, empty_reload, fire_cycle, empty_weapon, update_arms)


func _pose_knife(bob: Vector2, raise_k: float, sprint: float, cycle: float, update_arms: bool) -> void:
	var prep := smoothstep(0.0, 0.12, cycle) * (1.0 - smoothstep(0.12, 0.24, cycle))
	var sweep := smoothstep(0.11, 0.30, cycle) * (1.0 - smoothstep(0.46, 0.88, cycle))
	position = Vector3(0.137 + bob.x, -0.120 + bob.y - 0.25 * raise_k, -0.43)
	position += Vector3(0.071, -0.005, 0.058) * prep + Vector3(-0.25, 0.083, -0.14) * sweep
	position.y -= sprint * 0.084
	rotation = Vector3(0.53, 0.61, -0.24) + Vector3(-0.20, -0.60, -0.34) * prep \
		+ Vector3(-0.24, 0.93, -0.36) * sweep
	var settle := smoothstep(0.54, 0.77, cycle) * (1.0 - smoothstep(0.79, 1.0, cycle))
	position += Vector3(0.025, -0.024, 0.012) * settle
	rotation += Vector3(-0.063, -0.11, 0.09) * settle
	if arms == null or not update_arms:
		return
	# La mano dominante sigue la empuñadura. La de apoyo hace contrapeso.
	arms.transform = Transform3D.IDENTITY
	right_hand.transform = transform * _grip_in_viewmodel(primary_grip)
	left_hand.position = Vector3(-0.163, -0.212 - sprint * 0.075, -0.42)
	left_hand.position += Vector3(0.019, 0.020, -0.012) * prep
	left_hand.position += Vector3(-0.046, -0.017, 0.068) * sweep
	left_hand.rotation = Vector3(-0.26, 0.43, -0.17) + Vector3(0.12, -0.25, -0.25) * sweep
	_fit_sleeve(left_sleeve, Vector3(-0.22, -0.38, -0.10), left_hand, 1.0)
	_fit_sleeve(right_sleeve, Vector3(0.23, -0.37, -0.05), right_hand, -1.0)


func _apply_shot_motion(cycle: float, aim: float, kick: float) -> void:
	if cycle >= 1.0:
		return
	var recoil := 1.0 - smoothstep(0.0, 0.57 if shotgun or sniper else 0.42, cycle)
	var return_motion := smoothstep(0.29, 0.58, cycle) * (1.0 - smoothstep(0.60, 0.94, cycle))
	var travel := 0.017
	var roll := 0.028
	match weapon_id:
		"arista":
			travel = 0.012
			roll = -0.012
		"condor":
			travel = 0.026
			roll = 0.066
		"sierra":
			travel = 0.024
			roll = 0.037
		"pistol":
			travel = 0.013
			roll = 0.046
		"smg":
			travel = 0.011
			roll = 0.017
		"ak":
			travel = 0.021
			roll = 0.037
		"shotgun":
			travel = 0.030
			roll = 0.055
		"sniper":
			travel = 0.038
			roll = 0.066
	position.z += travel * recoil - travel * 0.16 * return_motion
	# En Godot el cañón apunta a -Z. Un giro positivo en X levanta su punta.
	var rise := (0.017 + travel * 0.45) * recoil + kick * 0.030
	rotation.x += rise * lerpf(1.0, 0.19, aim)
	rotation.z += (roll * recoil - roll * 0.32 * return_motion) * (1.0 - aim)
	if shotgun:
		var pump_motion := smoothstep(0.26, 0.49, cycle) * (1.0 - smoothstep(0.54, 0.84, cycle))
		position.y -= 0.015 * pump_motion * (1.0 - aim)
		rotation.x -= 0.038 * pump_motion * (1.0 - aim)
	elif sniper:
		var bolt_motion := smoothstep(0.19, 0.35, cycle) * (1.0 - smoothstep(0.73, 0.92, cycle))
		rotation.z += 0.095 * bolt_motion * (1.0 - aim)


func _apply_top_reload_motion(t: float) -> void:
	var expose := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.77, 1.0, t))
	var seat := smoothstep(0.57, MAG_SEATED, t) * (1.0 - smoothstep(MAG_SEATED, 0.76, t))
	position += Vector3(0.156, -0.076, -0.069) * expose + Vector3(0.009, -0.017, 0.004) * seat
	rotation += Vector3(0.11, -0.13, 0.35) * expose + Vector3(0.09, 0.0, -0.04) * seat


func _apply_compact_reload_motion(t: float, empty: bool) -> void:
	var lift := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.90, 1.0, t))
	var seat := smoothstep(0.60, 0.66, t) * (1.0 - smoothstep(0.67, 0.75, t))
	var rack := smoothstep(0.72, 0.81, t) * (1.0 - smoothstep(0.84, 0.93, t)) if empty else 0.0
	var lower := smoothstep(0.88, 0.96, t) * (1.0 - smoothstep(0.97, 1.0, t))
	var offset := Vector3(0.102, -0.019, -0.084) if smg else Vector3(0.128, -0.010, -0.090)
	var angle := Vector3(0.09, -0.16, 0.24) if smg else Vector3(0.087, -0.19, 0.18)
	if weapon_id == "sierra":
		offset = Vector3(0.145, -0.039, -0.117)
		angle = Vector3(0.11, -0.22, 0.28)
	var present := smoothstep(0.46, 0.56, t) * (1.0 - smoothstep(0.61, 0.66, t))
	rotation += Vector3(0.023, -0.044, 0.041 if smg else -0.032) * present
	position += offset * lift + Vector3(0.005, 0.014, 0.006) * seat
	position += Vector3(0.017, -0.016, -0.006) * rack
	position.y -= 0.032 * lower
	rotation += angle * lift + Vector3(-0.035, -0.026, 0.035) * seat
	rotation += Vector3(0.042, -0.075, -0.23) * rack


func _apply_ak_reload_motion(t: float) -> void:
	var lift := smoothstep(0.00, 0.16, t) * (1.0 - smoothstep(0.91, 1.0, t))
	var turn := smoothstep(AK_MAG_SEATED, AK_PULL_START, t) * (1.0 - smoothstep(AK_PULL_RETURN, 1.0, t))
	var seat := smoothstep(0.63, AK_MAG_SEATED, t) * (1.0 - smoothstep(AK_MAG_SEATED, 0.74, t))
	position += Vector3(0.112, 0.042, -0.092) * lift
	var side_entry := smoothstep(0.0, 0.075, t) * (1.0 - smoothstep(0.13, 0.25, t))
	position += Vector3(0.026, -0.018, 0.0) * side_entry
	position += Vector3(0.060, -0.039, -0.018) * turn
	position.y += 0.012 * seat
	position.z += 0.010 * seat
	rotation.x -= 0.026 * seat
	var lower := smoothstep(0.90, 0.95, t) * (1.0 - smoothstep(0.97, 1.0, t))
	position.y -= 0.034 * lower
	rotation += Vector3(0.075, -0.11, 0.19) * lift
	rotation += Vector3(-0.045, -0.095, -0.43) * turn


func _apply_reload_motion(t: float, lift: float, carry_angles: Vector3, empty: bool) -> void:
	var inspect := smoothstep(0.04, 0.17, t) * (1.0 - smoothstep(0.22, 0.39, t))
	var present := smoothstep(0.40, 0.53, t) * (1.0 - smoothstep(0.62, 0.76, t))
	var seat_time := MAG_SEATED
	var seat := smoothstep(seat_time - 0.045, seat_time, t) * (1.0 - smoothstep(seat_time, seat_time + 0.075, t))
	var recover := smoothstep(0.85, 0.94, t) * (1.0 - smoothstep(0.95, 1.0, t))
	rotation += carry_angles * lift
	position += Vector3(-0.021, 0.025, 0.024) * inspect
	position += Vector3(0.015, -0.014, 0.017) * present
	rotation += Vector3(0.06, -0.07, -0.10) * inspect
	rotation += Vector3(-0.085, 0.095, 0.10) * present
	if pistol:
		position.x += 0.022 * present
		rotation.y -= (0.09 if weapon_id == "condor" else 0.047) * present
	elif sniper:
		position.z -= 0.016 * present
		rotation.z -= 0.049 * present
	if shotgun:
		var insertion := smoothstep(0.24, 0.48, t) * (1.0 - smoothstep(0.77, 0.96, t))
		position += Vector3(0.022, 0.004, -0.013) * insertion
		rotation += Vector3(-0.06, -0.10, 0.095) * insertion
		rotation.x -= 0.046 * seat
	else:
		position += Vector3(0, 0.021, 0.017) * seat
		rotation += Vector3(-0.055, 0.030, 0.025) * seat
	if empty and not shotgun:
		var rack := smoothstep(0.74, 0.81, t) * (1.0 - smoothstep(0.84, 0.91, t))
		var side := 0.044 if weapon_id == "condor" else -0.022
		position += Vector3(side, -0.008, 0.029) * rack
		rotation += Vector3(0.045, 0.075, -0.025) * rack
	position.y -= 0.012 * recover
	rotation.x -= 0.055 * recover


func _pose_hands(t: float, reloading: bool, empty_reload: bool, fire_cycle: float, empty_weapon: bool, update_arms: bool) -> void:
	var grab_at := 0.21 if top_mag else (0.19 if smg else 0.16)
	var release := 0.0
	var action := 0.0
	if reloading:
		release = smoothstep(grab_at, MAG_OUT, t) * (1.0 - smoothstep(MAG_RETURN, MAG_SEATED, t))
		if empty_reload:
			action = smoothstep(0.72, 0.82, t) * (1.0 - smoothstep(0.82, 0.87, t))
	var travel := Vector3(-0.12, -0.41, 0.045) if smg else Vector3(-0.09, -0.41, 0.072)
	var tilt := Vector3(-0.10, 0.10, -0.24) if smg else Vector3(-0.23, 0.06, -0.11)
	if reloading and (smg or weapon_id == "rifle"):
		var present_travel := Vector3(-0.144, -0.28, 0.045) if smg else Vector3(-0.166, -0.26, 0.061)
		travel = travel.lerp(present_travel, smoothstep(MAG_OUT + 0.018, MAG_RETURN + 0.01, t))
	if sniper:
		travel = Vector3(-0.172, -0.20, 0.035)
		tilt = Vector3(-0.13, 0.19, -0.27)
	elif pistol:
		travel = Vector3(-0.172, -0.22, 0.026)
		if reloading:
			var present := smoothstep(MAG_OUT + 0.018, MAG_RETURN + 0.03, t)
			travel = travel.lerp(Vector3(-0.105, -0.10, 0.038), present)
		tilt = Vector3(-0.18, 0.14, -0.24)
	elif weapon_id == "sierra":
		travel = Vector3(-0.126, -0.31, 0.042)
		tilt = Vector3(-0.22, -0.17, -0.39)
	if top_mag:
		travel = Vector3(-0.109, 0.125, 0.088)
		tilt = Vector3(0.18, -0.49, 0.30)
	if top_mag and reloading:
		# El cargador superior sale primero del alojamiento y describe un arco.
		var clear_rail := smoothstep(grab_at, 0.29, t) * (1.0 - smoothstep(0.57, MAG_SEATED, t))
		var side := smoothstep(0.27, MAG_OUT, t) * (1.0 - smoothstep(MAG_RETURN, 0.62, t))
		mag.position = mag_seat + Vector3(0, 0.055, 0) * clear_rail + travel * side
		mag.rotation = tilt * side
	else:
		mag.position = mag_seat + travel * release
		mag.rotation = tilt * release
	mag.visible = not reloading or t < MAG_OUT or t >= MAG_RETURN
	bolt.position.z = action * (0.064 if smg else 0.026)

	if smg and not reloading:
		bolt.position.z = 0.018 * (1.0 - smoothstep(0.0, 0.39, fire_cycle))
	if ak:
		_pose_ak_magazine(t, reloading)
		var pull := smoothstep(AK_PULL_START, AK_PULL_BACK, t) * (1.0 - smoothstep(AK_PULL_BACK, AK_PULL_RETURN, t))
		bolt.position.z = 0.066 * pull if reloading else 0.027 * (1.0 - smoothstep(0.0, 0.43, fire_cycle))
	if sniper:
		var cycle := smoothstep(0.30, 0.52, fire_cycle) * (1.0 - smoothstep(0.60, 0.82, fire_cycle))
		var lift_bolt := smoothstep(0.18, 0.32, fire_cycle) * (1.0 - smoothstep(0.79, 0.88, fire_cycle))
		bolt.position.z = maxf(cycle * 0.088, action * 0.055)
		bolt.position.y = maxf(lift_bolt * 0.028, action * 0.022)
	if pistol:
		mag.rotation.x -= 0.28
		var slide := 0.037 * (1.0 - smoothstep(0.0, 0.48, fire_cycle))
		var locked := empty_weapon and (not reloading or t < 0.82)
		bolt.position.z = 0.037 if locked else maxf(slide, action * 0.032)
	elif shotgun:
		var pump := smoothstep(0.24, 0.52, fire_cycle) * (1.0 - smoothstep(0.53, 0.85, fire_cycle))
		bolt.position.z = 0.092 * pump
		mag.visible = reloading and t > 0.16 and t < 0.87
		var insertion := smoothstep(0.18, 0.8, t)
		mag.position = mag_seat + Vector3(-0.09, -0.21, 0.035) * (1.0 - insertion)
		mag.rotation = Vector3(-0.22, 0.0, -0.20)

	if arms == null or not update_arms:
		return
	arms.transform = transform
	var part_contact := 0.0
	var pistol_support := 0.0
	if pistol:
		pistol_support = 1.0 if not reloading else 1.0 - smoothstep(0.0, 0.14, t) + smoothstep(0.89, 1.0, t)
	var support_mount := _grip_in_viewmodel(support_grip_target)
	var wrist := support_mount.origin
	var wrist_angle := support_mount.basis.get_euler()
	if pistol:
		wrist_angle = Vector3(-0.38, -0.25, -0.35)
	if reloading:
		var grip := _grip_in_viewmodel(reload_grip_target)
		var seat_at := AK_MAG_SEATED if ak else MAG_SEATED
		var to_mag := smoothstep(0.04, grab_at, t) * (1.0 - smoothstep(seat_at, 0.93, t))
		wrist = wrist.lerp(grip.origin, to_mag)
		wrist_angle = Basis.from_euler(wrist_angle).slerp(grip.basis, to_mag).get_euler()

		if not shotgun:
			# Al ocultarse el cargador, la muñeca pasa por una misma posición de intercambio.
			# Esto une la salida y la entrada aunque las mallas sigan trayectorias distintas.
			var stow := smoothstep(MAG_OUT - 0.04, MAG_OUT, t) \
				* (1.0 - smoothstep(MAG_RETURN, MAG_RETURN + 0.06, t))
			var offscreen := Vector3(-0.14, -0.58, -0.14) if ak else Vector3(-0.19, -0.49, -0.14)
			var stow_angle := Vector3(-0.63, 0.17, -0.67)
			if top_mag:
				offscreen = Vector3(0.108, -0.35, -0.13)
				stow_angle = Vector3(-0.35, -0.48, 0.42)
				stow = smoothstep(0.35, MAG_OUT, t) * (1.0 - smoothstep(MAG_RETURN, 0.54, t))
			wrist = wrist.lerp(offscreen, stow)
			wrist_angle = wrist_angle.lerp(stow_angle, stow)
			var return_arc := smoothstep(seat_at, seat_at + 0.09, t) \
				* (1.0 - smoothstep(0.86, 1.0, t))
			if not ak:
				wrist += Vector3(-0.034, -0.048, 0.014) * return_arc
				wrist_angle += Vector3(0.13, -0.10, -0.12) * return_arc

		if ak:
			var reach := smoothstep(AK_MAG_SEATED, AK_PULL_START, t) \
				* (1.0 - smoothstep(AK_PULL_RETURN, 0.99, t))
			# Rodear el cargador por debajo antes de ascender por el lado exterior.
			var outside := Vector3(0.122, -0.112, -0.070)
			var low := Vector3(wrist.x, -0.34, -0.065)
			var cross_under := Vector3(outside.x, low.y, outside.z)
			var palm := _grip_in_viewmodel(moving_grip_target).origin + Vector3(0.032, 0.004, 0.006)
			if reach < 0.24:
				wrist = wrist.lerp(low, smoothstep(0.0, 0.24, reach))
			elif reach < 0.52:
				wrist = low.lerp(cross_under, smoothstep(0.24, 0.52, reach))
			elif reach < 0.80:
				wrist = cross_under.lerp(outside, smoothstep(0.52, 0.80, reach))
			else:
				wrist = outside.lerp(palm, smoothstep(0.80, 1.0, reach))
			wrist_angle = wrist_angle.lerp(Vector3(-0.15, 0.18, 2.88), reach)
			part_contact = smoothstep(0.76, 0.98, reach)
			var leave_support := smoothstep(0.0, 0.022, t) * (1.0 - smoothstep(0.045, 0.10, t))
			var leave_mag := smoothstep(AK_MAG_SEATED, 0.696, t) * (1.0 - smoothstep(0.707, 0.739, t))
			wrist.y -= 0.042 * leave_support + 0.02 * leave_mag
		elif empty_reload and not sniper:
			var reach := smoothstep(MAG_SEATED, 0.80, t) * (1.0 - smoothstep(0.87, 1.0, t))
			var gesture := Vector3(-0.064, 0.054, -0.356 + bolt.position.z) if smg \
				else Vector3(-0.043, -0.016, -0.153)
			if weapon_id == "rifle":
				gesture = Vector3(-0.034, 0.061, 0.040 + bolt.position.z)
			elif pistol:
				gesture = Vector3(-0.032, 0.056, -0.023 + 0.30 * bolt.position.z)
			elif top_mag or weapon_id == "sierra":
				gesture = Vector3(-0.050, 0.032, -0.286 + bolt.position.z)
			wrist = wrist.lerp(gesture, reach)
			wrist_angle = wrist_angle.lerp(Vector3(0.10, 0.25, -0.26), reach)
	if shotgun:
		wrist = support_mount.origin
		if reloading:
			var reach := smoothstep(0.04, 0.25, t) * (1.0 - smoothstep(0.83, 1.0, t))
			var shell_grip_target := _grip_in_viewmodel(reload_grip_target)
			wrist = wrist.lerp(shell_grip_target.origin, reach)
			wrist_angle = wrist_angle.lerp(shell_grip_target.basis.get_euler(), reach)
			var approach := reach * (1.0 - smoothstep(0.16, 0.28, t))
			var leave := smoothstep(0.74, 0.88, t) * (1.0 - smoothstep(0.89, 1.0, t))
			wrist += Vector3(-0.028, -0.047, 0.014) * (approach + leave)
			part_contact = smoothstep(0.15, 0.27, t) * (1.0 - smoothstep(0.74, 0.86, t))
	var left_basis := Basis.from_euler(wrist_angle)
	if pistol:
		wrist = wrist.lerp(support_mount.origin, pistol_support)
		left_basis = left_basis.slerp(support_mount.basis, pistol_support)
	left_hand.transform = Transform3D(left_basis, wrist)
	right_hand.transform = _grip_in_viewmodel(primary_grip)
	var bolt_grip := 0.0
	if sniper:
		if reloading and empty_reload:
			bolt_grip = smoothstep(0.68, 0.78, t) * (1.0 - smoothstep(0.86, 0.97, t))
		elif not reloading:
			bolt_grip = smoothstep(0.13, 0.31, fire_cycle) * (1.0 - smoothstep(0.83, 0.99, fire_cycle))
		var handle := _grip_in_viewmodel(moving_grip_target).origin
		var outside := Vector3(0.103, -0.057, -0.035)
		var reach_out := smoothstep(0.0, 0.5, bolt_grip)
		var reach_in := smoothstep(0.45, 1.0, bolt_grip)
		right_hand.position = right_hand.position.lerp(outside, reach_out).lerp(handle, reach_in)
		right_hand.rotation = right_hand.rotation.lerp(Vector3(-0.18, 0.15, -0.20), reach_in)

	if part_contact > 0.0:
		var target := _grip_in_viewmodel(moving_grip_target).origin
		var palm := target - left_hand.basis * arms.left_contact.position
		left_hand.position = left_hand.position.lerp(palm, part_contact * (0.70 if ak else 1.0))
	if bolt_grip > 0.52:
		var contact_weight := smoothstep(0.52, 0.97, bolt_grip)
		var target := _grip_in_viewmodel(moving_grip_target).origin
		var palm := target - right_hand.basis * arms.right_contact.position
		right_hand.position = right_hand.position.lerp(palm, contact_weight)

	var camera_to_weapon := transform.affine_inverse()
	var elbow := camera_to_weapon * Vector3(-0.205, -0.405, -0.10)
	if ak and reloading:
		var swing := smoothstep(AK_MAG_SEATED, AK_PULL_START, t) * (1.0 - smoothstep(AK_PULL_RETURN, 0.99, t))
		elbow = elbow.lerp(Vector3(0.164, -0.44, 0.01), smoothstep(0.13, 0.60, swing))
	elbow = elbow.lerp(camera_to_weapon * Vector3(-0.165, -0.352, -0.10), pistol_support)
	var left_cuff := Vector3(-0.007, -0.016, 0.026)
	left_cuff = left_cuff.lerp(Vector3(-0.019, -0.010, 0.019), pistol_support)
	_fit_sleeve(left_sleeve, elbow, left_hand, 1.0, left_cuff)
	var right_cuff := Vector3(0.004, -0.017, 0.027)
	var right_elbow := Vector3(0.248, -0.365, -0.04)
	if pistol:
		right_cuff = Vector3(0.002, -0.022, 0.027)
		right_elbow = Vector3(0.180, -0.355, -0.05)
	_fit_sleeve(right_sleeve, camera_to_weapon * right_elbow, right_hand, -1.0, right_cuff)


func _pose_ak_magazine(t: float, reloading: bool) -> void:
	mag.position = mag_seat
	mag.rotation = Vector3.ZERO
	mag.visible = not reloading or t < AK_MAG_OUT or t >= AK_MAG_RETURN
	if not reloading:
		return
	if t < AK_MAG_OUT:
		var rock := smoothstep(AK_LATCH, 0.245, t)
		var retreat := smoothstep(0.235, AK_MAG_OUT, t)
		mag.rotation.x = -0.48 * rock
		mag.position += Vector3(-0.103, -0.28, 0.100) * retreat + Vector3(0, -0.023, 0.013) * rock
	elif t >= AK_MAG_RETURN:
		var present := smoothstep(AK_MAG_RETURN, 0.60, t)
		var seat := smoothstep(0.59, AK_MAG_SEATED, t)
		var low_entry := smoothstep(0.49, 0.54, t) * (1.0 - smoothstep(0.55, 0.61, t))
		mag.position.y -= 0.034 * low_entry
		mag.rotation.x = 0.45 * (1.0 - seat)
		mag.position += Vector3(-0.105, -0.276, 0.045) * (1.0 - present)
		mag.position += Vector3(0, -0.024, -0.019) * (1.0 - seat)


func _fit_sleeve(sleeve: MeshInstance3D, base: Vector3, hand: MeshInstance3D, side: float, cuff_offset := Vector3.ZERO) -> void:
	if cuff_offset.is_zero_approx():
		cuff_offset = Vector3(-side * 0.005, -0.019, 0.027)
	var cuff := hand.transform * cuff_offset
	var axis := cuff - base
	sleeve.position = base + axis * 0.5
	var length := axis.length()
	var orientation := Basis(Quaternion(Vector3.UP, axis / maxf(length, 0.001)))
	sleeve.basis = orientation.scaled_local(Vector3(1.0, length, 1.0))


func _reload_clicks(t: float, empty_reload: bool) -> void:
	if _reload_previous >= 0.0:
		var out_at := AK_LATCH if ak else (0.19 if smg else 0.16)
		var seat_at := AK_MAG_SEATED if ak else MAG_SEATED
		if _reload_previous < out_at and t >= out_at:
			Sfx.play("mag_out", -12.0, 1.05 if smg else 0.95)
		if _reload_previous < seat_at and t >= seat_at:
			Sfx.play("mag_in", -9.0, 1.08 if smg else 1.0)
		var bolt_at := AK_PULL_RETURN if ak else 0.85
		if (empty_reload or ak) and _reload_previous < bolt_at and t >= bolt_at:
			Sfx.play("bolt", -11.0, 1.13 if smg else 0.93)
	_reload_previous = t


var grenade_models: Array[MeshInstance3D] = []
var grenade_pin: MeshInstance3D
var grenade_ring_grip: Marker3D


func setup_grenade() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for tint in [Color("#777d38"), Color("#579ca8")]:
		_begin()
		_box(Vector3.ZERO, Vector3(0.058, 0.080, 0.056), tint)
		_box(Vector3.ZERO, Vector3(0.074, 0.049, 0.070), tint)
		_box(Vector3(0, 0.045, 0), Vector3(0.043, 0.014, 0.041), STEEL)
		_box(Vector3(0.033, 0.025, 0), Vector3(0.010, 0.051, 0.025), EDGE, Vector3(0, 0, -0.22))
		for y in [-0.020, 0.018]:
			_box(Vector3(0, y, 0.036), Vector3(0.055, 0.004, 0.003), DARK)
		grenade_models.append(_part("GranadaEnMano"))
	_begin()
	_round(Vector3.ZERO, Vector2(0.015, 0.015), 0.004, Color("#c5c1aa"), 0.010)
	_box(Vector3(0.012, -0.006, -0.012), Vector3(0.025, 0.004, 0.021), EDGE)
	grenade_pin = _part("Pasador")
	grenade_ring_grip = _grip_marker(grenade_pin, "ContactoGuante", Vector3.ZERO)
	hide()


func pose_grenade(kind: int, prep: float, toss: float, released: bool) -> void:
	arms.transform = transform
	var lift := smoothstep(0.0, 0.45, prep)
	var pull := smoothstep(0.49, 0.90, prep)
	var reach := smoothstep(0.16, 0.49, prep)
	var throw_motion := smoothstep(0.0, 0.38, toss)
	var recovery := smoothstep(0.38, 1.0, toss)
	right_hand.position = Vector3(0.255, -0.34, -0.48).lerp(Vector3(0.142, -0.147, -0.54), lift)
	right_hand.position += Vector3(-0.13, 0.22, -0.22) * throw_motion
	right_hand.position += Vector3(0.18, -0.39, 0.13) * recovery
	right_hand.rotation = Vector3(-0.30 - throw_motion * 1.0, -0.02, -0.60 + throw_motion * 0.45)
	right_hand.rotation.z += 0.23 * recovery
	var held_grenade := right_hand.transform * arms.grenade_socket.transform
	var grenade_basis := held_grenade.basis
	var grenade_center := held_grenade.origin
	var pin_seat := grenade_center + grenade_basis * Vector3(-0.031, 0.048, 0.014)
	var pin_pull := Vector3(-0.10, 0.039, 0.022) * pull
	var touch := smoothstep(0.32, 0.47, prep)
	var withdraw := smoothstep(0.84, 1.0, prep)
	left_hand.rotation = Vector3(-0.34, 0.38, 0.36).lerp(
		Vector3(-0.21, 0.13, 0.18 - 0.27 * pull), touch)
	grenade_pin.position = pin_seat + pin_pull + Vector3(-0.044, -0.215, 0.050) * withdraw
	var ring_target := _grip_in_viewmodel(grenade_ring_grip).origin - left_hand.basis * arms.left_contact.position
	left_hand.position = Vector3(-0.23, -0.36, -0.43).lerp(ring_target, reach)
	left_hand.position += Vector3(-0.18, -0.17, 0.03) * throw_motion
	grenade_pin.visible = toss == 0.0 and prep < 0.99
	for index in grenade_models.size():
		grenade_models[index].visible = index == kind and not released
		grenade_models[index].transform = held_grenade
	_fit_sleeve(left_sleeve, Vector3(-0.235, -0.365, -0.12), left_hand, 1.0)
	_fit_sleeve(right_sleeve, Vector3(0.248, -0.365, -0.04), right_hand, -1.0)
