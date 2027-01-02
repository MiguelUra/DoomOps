extends Node3D
## Arma y manos en el espacio de la cámara de primera persona. La mira que
## se ve al apuntar pertenece a la misma malla que se ve desde la cadera.

const MP5_MODEL := preload("res://assets/weapons/mp5.glb")
const MP5_RELOAD := preload("res://assets/weapons/mp5_reload_motion.gd")
const M4_MODEL := preload("res://assets/weapons/m4a1.glb")
const PISTOL_MODEL := preload("res://assets/weapons/1911.glb")
const SHOTGUN_MODEL := preload("res://assets/weapons/escopeta.glb")
const CENZONTLE_MODEL := preload("res://assets/weapons/cenzontle.glb")
const AK_MODEL := preload("res://assets/weapons/ak47.glb")
const KNIFE_MODEL := preload("res://assets/weapons/cuchillo.glb")
const GRENADE_MODELS := preload("res://assets/weapons/granadas.glb")
const CONDOR_MODEL := preload("res://assets/weapons/condor50.glb")
const SIERRA_MODEL := preload("res://assets/weapons/sierra.glb")
const SNIPER_MODEL := preload("res://assets/weapons/francotirador.glb")
const SVD_MODEL := preload("res://assets/weapons/svd.glb")
const VERTICE_MODEL := preload("res://assets/weapons/vertice.glb")
const RELAMPAGO_MODEL := preload("res://assets/weapons/relampago.glb")
const QUIEBRE_MODEL := preload("res://assets/weapons/quiebre.glb")
const ARISTA_MODEL := preload("res://assets/weapons/arista90.glb")
const M4_RELOAD := preload("res://assets/weapons/m4a1_reload_motion.gd")
const SHOTGUN_RELOAD := preload("res://assets/weapons/escopeta_reload_motion.gd")
const SNIPER_RELOAD := preload("res://assets/weapons/francotirador_reload_motion.gd")
const ARISTA_RELOAD := preload("res://assets/weapons/arista90_reload_motion.gd")
const AK_RELOAD := preload("res://assets/weapons/ak_reload_motion.gd")
const SIERRA_RELOAD := preload("res://assets/weapons/sierra_reload_motion.gd")
const RELOAD_MOTIONS := {
	"smg": MP5_RELOAD,
	"rifle": M4_RELOAD,
	"shotgun": SHOTGUN_RELOAD,
	"cenzontle": SHOTGUN_RELOAD,
	"sniper": SNIPER_RELOAD,
	"arista": ARISTA_RELOAD,
	"ak": AK_RELOAD,
	"sierra": SIERRA_RELOAD,
}
const BlockArms := preload("res://scripts/viewmodel_arms.gd")
const ARMS_VISUAL_LAYER := 1 << 1
const WEAPON_VISUAL_LAYER := 1 << 2
const VISUAL_LAYER := ARMS_VISUAL_LAYER | WEAPON_VISUAL_LAYER
const FINISH_SHADER := preload("res://shaders/viewmodel_finish.gdshader")
const ProcGen := preload("res://scripts/procgen.gd")
const Classes := preload("res://scripts/loadout_classes.gd")
const Armory := preload("res://scripts/armory.gd")
const OPTIC_MODELS := preload("res://assets/weapons/optic_library.glb")
const ATTACHMENT_MODELS := preload("res://assets/weapons/attachment_library.glb")
const SVD_ACCESSORIES := preload("res://assets/weapons/svd_accessories.glb")
const HIP_POS := Vector3(0.118, -0.126, -0.55)
const M4_HIP_POS := Vector3(0.147, -0.122, -0.515)
const MP5_HIP_RIGHT_OFFSET := 0.0254
const HIP_AIM_DEPTH := 3.0
const CONDOR_BARREL_FACE := Vector3(0, 0.039, -0.3255)
const RELAMPAGO_BARREL_FACE := Vector3(0, 0.018, -0.561)
const QUIEBRE_BARREL_FACE := Vector3(0, 0.011, -0.595)
const FLUSH_COMPENSATOR_MOUNTS := {
	"condor": CONDOR_BARREL_FACE, "relampago": RELAMPAGO_BARREL_FACE, "quiebre": QUIEBRE_BARREL_FACE,
}
const COMPENSATOR_DEPTH := 0.058

const STEEL := Color("#424950")
const EDGE := Color("#626b70")
const DARK := Color("#252b30")
const POLYMER := Color("#363937")
const SHELL_DARK := Color("#292f30")
const RUBBER := Color("#222724")
const FINISH_WOOD := 0.25
const FINISH_POLYMER := 0.65
const FINISH_EDGE := 0.0

# Retroceso lineal, giro lateral y punto del ciclo en que termina el impulso.
const SHOT_MOTION := {
	"rifle": Vector3(0.016, 0.024, 0.45),
	"vertice": Vector3(0.018, 0.029, 0.44),
	"smg": Vector3(0.010, 0.015, 0.35),
	"relampago": Vector3(0.011, -0.018, 0.36),
	"quiebre": Vector3(0.017, 0.013, 0.45),
	"pistol": Vector3(0.014, 0.036, 0.39),
	"shotgun": Vector3(0.033, 0.062, 0.41),
	"cenzontle": Vector3(0.030, 0.050, 0.37),
	"ak": Vector3(0.026, 0.051, 0.51),
	"sniper": Vector3(0.041, 0.064, 0.40),
	"svd": Vector3(0.032, 0.039, 0.38),
	"arista": Vector3(0.011, -0.016, 0.37),
	"condor": Vector3(0.033, 0.041, 0.53),
	"sierra": Vector3(0.024, 0.038, 0.46),
}

const DRAW_TURN := {
	"rifle": Vector3(-0.10, -0.04, 0.08),
	"vertice": Vector3(-0.11, -0.05, 0.11),
	"smg": Vector3(-0.07, -0.03, 0.06),
	"relampago": Vector3(-0.09, -0.07, 0.09),
	"quiebre": Vector3(-0.11, -0.04, 0.10),
	"pistol": Vector3(-0.19, 0.055, -0.11),
	"shotgun": Vector3(-0.18, 0.09, -0.16),
	"cenzontle": Vector3(-0.15, 0.08, -0.13),
	"ak": Vector3(-0.12, -0.12, 0.13),
	"sniper": Vector3(-0.23, 0.05, -0.19),
	"svd": Vector3(-0.19, 0.05, -0.14),
	"arista": Vector3(-0.11, -0.09, -0.07),
	"condor": Vector3(-0.24, 0.07, -0.15),
	"sierra": Vector3(-0.15, -0.06, 0.11),
}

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

const MAG_GRAB := 0.16
const MAG_OUT := 0.39
const MAG_RETURN := 0.48
const MAG_SEATED := 0.66
const AK_MAG_SEATED := 0.67
const AK_PULL_START := 0.77
const AK_PULL_RETURN := 0.90
const SNIPER_BOLT_CONTACT := Vector3(0.078, 0.021, -0.109)
const AK_HANDLE := Vector3(0.058, 0.038, -0.111)
const PISTOL_HAND := Vector3(0.017, -0.045, 0.024)
const PISTOL_SUPPORT := Vector3(-0.027, -0.059, 0.041)

# Desplazamientos localizados de la malla y de su punto de agarre.
# Cada perfil define despeje, salida, entrada y giros de las dos piezas.
const MAG_PATHS := {
	"rifle": [Vector3(0, -0.084, 0.005), Vector3(-0.14, -0.43, 0.15),
		Vector3(-0.17, -0.29, 0.10), Vector3(0.18, 0.24, -0.31), Vector3(-0.15, -0.14, 0.16)],
	"vertice": [Vector3(0, -0.087, -0.015), Vector3(-0.17, -0.40, 0.13),
		Vector3(-0.15, -0.26, 0.055), Vector3(0.26, 0.20, -0.32), Vector3(-0.13, -0.15, 0.19)],
	"relampago": [Vector3(0, -0.074, 0.020), Vector3(-0.13, -0.34, 0.14),
		Vector3(-0.12, -0.23, 0.09), Vector3(-0.21, 0.16, -0.22), Vector3(0.12, -0.09, 0.13)],
	"quiebre": [Vector3(0, -0.086, 0.029), Vector3(-0.14, -0.31, 0.13),
		Vector3(-0.15, -0.24, 0.10), Vector3(-0.20, 0.15, -0.27), Vector3(0.18, -0.09, 0.14)],
	"pistol": [Vector3(0, -0.061, 0.016), Vector3(-0.125, -0.36, 0.16),
		Vector3(-0.13, -0.23, 0.055), Vector3(-0.19, 0.18, -0.21), Vector3(0.12, -0.09, 0.14)],
	"condor": [Vector3(0, -0.078, 0.022), Vector3(-0.15, -0.40, 0.15),
		Vector3(-0.15, -0.255, 0.065), Vector3(-0.29, 0.26, -0.30), Vector3(0.14, -0.18, 0.19)],
}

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
var stock_optic: MeshInstance3D
var stock_flash_position: Vector3
var installed_optic := -1
var bolt: MeshInstance3D
var primary_grip: Marker3D
var support_grip_target: Marker3D
var reload_grip_target: Marker3D
var moving_grip_target: Marker3D
var arms: BlockArms
var sight_point: Vector3
var rear_sight: Vector3
var hand_rest: Vector3
var support_angle := Vector3(0.10, -0.12, -0.57)
var firing_grip := Vector3(0.027, -0.082, 0.002)
var mag_seat: Vector3
var mag_grip: Vector3

var _finish: ShaderMaterial
var _linear_finish: ShaderMaterial
var _atlas_finish: ShaderMaterial
var _pistol_hammer: MeshInstance3D
static var armory_meshes: Dictionary = {}
var installed_optic_id := "uninitialized"
var original_sights: Array[Vector3]
var _st: SurfaceTool
var _reload_previous := -1.0
var _reload_motion: GDScript
var _shotgun_reload_presentation := 0.0


func bind_arms(rig: BlockArms) -> void:
	arms = rig


func setup(id: String) -> void:
	weapon_id = id
	_reload_motion = RELOAD_MOTIONS.get(id)
	smg = id == "smg"
	pistol = id in ["pistol", "condor"]
	top_mag = id == "arista"
	shotgun = id in ["shotgun", "cenzontle"]
	ak = id == "ak"
	sniper = id == "sniper"
	knife = id == "knife"
	_linear_finish = ShaderMaterial.new()
	_linear_finish.shader = FINISH_SHADER
	_finish = _linear_finish.duplicate()
	_finish.set_shader_parameter("vertex_color_srgb", true)
	# La luz base del viewmodel levanta las superficies oscuras sin aclarar de más el metal.
	_linear_finish.set_shader_parameter("vertex_exposure", 0.56)

	var imported_model: Node3D
	if smg:
		imported_model = MP5_MODEL.instantiate()
	elif id == "rifle":
		imported_model = M4_MODEL.instantiate()
	elif id == "pistol":
		imported_model = PISTOL_MODEL.instantiate()
	elif id == "condor":
		imported_model = CONDOR_MODEL.instantiate()
	elif id == "sierra":
		imported_model = SIERRA_MODEL.instantiate()
	elif ak:
		imported_model = AK_MODEL.instantiate()
	elif id == "cenzontle":
		imported_model = CENZONTLE_MODEL.instantiate()
	elif shotgun:
		imported_model = SHOTGUN_MODEL.instantiate()
	elif sniper:
		imported_model = SNIPER_MODEL.instantiate()
	elif id == "svd":
		imported_model = SVD_MODEL.instantiate()
	elif id == "vertice":
		imported_model = VERTICE_MODEL.instantiate()
	elif id == "relampago":
		imported_model = RELAMPAGO_MODEL.instantiate()
	elif id == "quiebre":
		imported_model = QUIEBRE_MODEL.instantiate()
	elif top_mag:
		imported_model = ARISTA_MODEL.instantiate()
	elif knife:
		imported_model = KNIFE_MODEL.instantiate()
	_begin()
	match id:
		"smg": _configure_mp5_grips()
		"rifle": _configure_m4_grips()
		"pistol": _configure_1911_grips()
		"shotgun", "cenzontle": _configure_shotgun_grips()
		"ak": _configure_ak_grips()
		"sniper": _configure_sniper_grips()
		"svd": _configure_svd_grips()
		"vertice": _configure_vertice_grips()
		"relampago": _configure_relampago_grips()
		"quiebre": _configure_quiebre_grips()
		"knife": pass
		"arista": _configure_arista_grips()
		"condor": _configure_condor_grips()
		"sierra": _configure_sierra_grips()
		_: _build_m4()
	body = _part("Arma", (imported_model.get_node("Cuerpo") as MeshInstance3D).mesh if imported_model else null)
	if id in ["svd", "vertice", "relampago", "condor", "quiebre"]:
		stock_optic = _part("Mira de serie", (imported_model.get_node("MiraSerie") as MeshInstance3D).mesh, _linear_finish)
	if knife:
		imported_model.free()
		var grip_rotation := Vector3(-0.11, -1.17, -0.22)
		var handle_center := Vector3(0.0, 0.005, 0.008)
		var palm_center := Vector3(-0.010, -0.009, -0.016)
		var wrist_origin := handle_center - Basis.from_euler(grip_rotation) * palm_center
		primary_grip = _grip_marker(body, "AgarreDominante", wrist_origin, grip_rotation)
		flash = Sprite3D.new()
		flash.layers = WEAPON_VISUAL_LAYER
		add_child(flash)
		flash.hide()
		pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)
		return
	if imported_model and not smg:
		# MP5 y cuchillo conservan los colores sRGB de los primeros exportadores.
		body.material_override = _linear_finish
		var imported_finish := body.mesh.surface_get_material(0) as BaseMaterial3D
		if imported_finish and imported_finish.albedo_texture:
			_atlas_finish = _linear_finish.duplicate()
			_atlas_finish.set_shader_parameter("vertex_exposure", 1.0)
			_atlas_finish.set_shader_parameter("finish_atlas", imported_finish.albedo_texture)
			_atlas_finish.set_shader_parameter("use_finish_atlas", true)
			body.material_override = _atlas_finish
	original_sights = [rear_sight, sight_point]

	_begin()
	if not imported_model:
		_build_magazine()
	var ammo_part := "Cartucho" if shotgun else "Cargador"
	mag = _part("Cargador", (imported_model.get_node(ammo_part) as MeshInstance3D).mesh if imported_model else null)
	if imported_model and not shotgun:
		extended_mag_mesh = (imported_model.get_node("CargadorAmpliado") as MeshInstance3D).mesh
	standard_mag_mesh = mag.mesh

	_begin()
	if not imported_model:
		_box(Vector3(0.0, 0.052, 0.023), Vector3(0.057, 0.012, 0.022), DARK)
	bolt = _part("PiezaMovil", (imported_model.get_node("PiezaMovil") as MeshInstance3D).mesh if imported_model else null)
	if id == "condor":
		stock_optic.reparent(bolt, false)
	mag.material_override = body.material_override
	bolt.material_override = body.material_override
	if id == "pistol":
		var hammer_source := imported_model.get_node("Martillo") as MeshInstance3D
		_pistol_hammer = _part("Martillo", hammer_source.mesh)
		_pistol_hammer.position = hammer_source.position
		_pistol_hammer.material_override = body.material_override
	if imported_model:
		imported_model.free()
	_mount_optic(Armory.default_optic(id))
	_setup_grip_targets()

	flash = Sprite3D.new()
	flash.layers = WEAPON_VISUAL_LAYER
	flash.texture = ProcGen.muzzle_flash_texture()
	flash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flash.pixel_size = 0.00145 if smg else 0.00165
	flash.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	flash.shaded = false
	flash.position = Vector3(0, 0.018, -0.605 if smg else -0.903)
	if weapon_id == "condor":
		flash.position = CONDOR_BARREL_FACE + Vector3.FORWARD * 0.006
		flash.pixel_size = 0.0018
	elif top_mag:
		flash.position = Vector3(0, 0.014, -0.474)
	elif weapon_id == "sierra":
		flash.position = Vector3(0, 0.028, -0.854)
	elif weapon_id == "vertice":
		flash.position = Vector3(0, 0.024, -0.682)
	elif weapon_id == "relampago":
		flash.position = RELAMPAGO_BARREL_FACE + Vector3.FORWARD * 0.006
		flash.pixel_size = 0.00145
	elif weapon_id == "quiebre":
		flash.position = QUIEBRE_BARREL_FACE + Vector3.FORWARD * 0.006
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
	elif id == "svd":
		flash.position = Vector3(0, 0.028, -1.116)
		flash.pixel_size = 0.0019
	stock_flash_position = flash.position
	flash.hide()
	add_child(flash)
	pose(0.0, Vector2.ZERO, 0.0, 0.0, false, 0.0)


func _setup_grip_targets() -> void:
	var dominant_position := PISTOL_HAND if pistol else firing_grip
	var dominant_rotation := Vector3.ZERO if pistol else Vector3(-0.08, 0.02, 0.03)
	primary_grip = _grip_marker(body, "AgarreDominante", dominant_position, dominant_rotation)
	var support_parent := bolt if weapon_id == "shotgun" else body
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
	elif weapon_id == "svd":
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", Vector3(-0.061, 0.047, -0.192))
	elif weapon_id == "vertice":
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", Vector3(-0.066, 0.039, -0.230))
	elif weapon_id == "relampago":
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", Vector3(-0.065, 0.063, 0.101))
	elif weapon_id == "quiebre":
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", Vector3(-0.078, 0.035, -0.354))
	elif shotgun:
		moving_grip_target = _grip_marker(mag, "ContactoGuante", Vector3.ZERO)
	elif pistol:
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", Vector3(-0.021, 0.058, -0.032))
	elif weapon_id == "rifle":
		moving_grip_target = _grip_marker(body, "ContactoGuante", Vector3(-0.036, 0.005, -0.148))
	else:
		var handle := Vector3(-0.047, 0.050, -0.357) if smg else Vector3(-0.047, 0.038, -0.296)
		moving_grip_target = _grip_marker(bolt, "ContactoGuante", handle)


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


var mounted_parts: Dictionary = {}
var attachments: Dictionary = {}


func set_build(parts: Dictionary) -> void:
	if knife:
		return
	_mount_optic(parts.get("optic", Armory.default_optic(weapon_id)))
	for slot in ["muzzle", "magazine", "aux"]:
		var id: String = parts.get(slot, "")
		if id == mounted_parts.get(slot, ""):
			continue
		if slot == "muzzle":
			flash.position = stock_flash_position
		if attachments.has(slot):
			var piece: MeshInstance3D = attachments[slot]
			piece.hide()
			piece.queue_free()
			attachments.erase(slot)
		if slot == "magazine" and not shotgun:
			if id == "light_mag":
				_load_armory_meshes()
				mag.mesh = armory_meshes[Armory.PARTS[id].meshes[weapon_id]]
				mag.material_override = _linear_finish
			else:
				mag.mesh = extended_mag_mesh if id == "extended" else standard_mag_mesh
				mag.material_override = body.material_override
			continue
		if not id.is_empty():
			var piece := _build_attachment(id)
			if piece:
				attachments[slot] = piece
	mounted_parts = parts.duplicate()


func _build_attachment(id: String) -> MeshInstance3D:
	var piece: MeshInstance3D
	match id:
		"compensator":
			_begin()
			var muzzle := flash.position + Vector3(0, 0, 0.043)
			if FLUSH_COMPENSATOR_MOUNTS.has(weapon_id):
				# La boca del GLB se asienta 3 mm dentro de la pieza.
				var face: Vector3 = FLUSH_COMPENSATOR_MOUNTS[weapon_id]
				muzzle = face + Vector3.FORWARD * (COMPENSATOR_DEPTH * 0.5 - 0.003)
				flash.position = muzzle + Vector3.FORWARD * 0.039
			_box(muzzle, Vector3(0.050, 0.043, COMPENSATOR_DEPTH), STEEL)
			_round(muzzle - Vector3(0, 0, 0.030), Vector2(0.025, 0.021), 0.006, EDGE, 0.013)
			_round(muzzle - Vector3(0, 0, 0.029), Vector2(0.013, 0.013), 0.004, DARK)
			for vent in range(3):
				_box(muzzle + Vector3(0, 0.022, 0.017 - vent * 0.016),
					Vector3(0.031, 0.003, 0.006), RUBBER)
				_box(muzzle + Vector3(0.026, 0.004, 0.017 - vent * 0.016),
					Vector3(0.003, 0.016, 0.006), RUBBER)
			piece = _part("Compensador")
		"laser":
			_begin()
			var mount := Vector3(0.048, 0.015, hand_rest.z - 0.075)
			if weapon_id == "condor":
				mount = Vector3(0, -0.045, -0.198)
			elif weapon_id == "relampago":
				mount = Vector3(0.065, -0.009, -0.375)
			elif weapon_id == "quiebre":
				mount = Vector3(0.057, -0.043, -0.465)
			elif pistol:
				mount = Vector3(0.010, -0.019, -0.132)
			_box(mount, Vector3(0.032, 0.027, 0.065), DARK)
			_box(mount + Vector3(0.013, 0.009, 0.01), Vector3(0.008, 0.014, 0.028), EDGE)
			_round(mount - Vector3(0, 0, 0.033), Vector2(0.009, 0.009), 0.012, EDGE)
			_round(mount - Vector3(0, 0, 0.040), Vector2(0.004, 0.004), 0.004, Color("#ff514b"))
			piece = _part("Láser")
			var beam := MeshInstance3D.new()
			beam.layers = WEAPON_VISUAL_LAYER
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ray := BoxMesh.new()
			ray.size = Vector3(0.002, 0.002, 0.65)
			beam.mesh = ray
			beam.position = mount - Vector3(0, 0, 0.365)
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color = Color(1.0, 0.06, 0.04, 0.48)
			beam.material_override = material
			piece.add_child(beam)
		"extended":
			if shotgun:
				_begin()
				var mount := Vector3(0, -0.015, -0.754) if weapon_id == "cenzontle" else Vector3(0, -0.020, -0.696)
				_round(mount, Vector2(0.017, 0.017), 0.089, STEEL)
				piece = _part("Tubo ampliado")
		"choke":
			if shotgun:
				_begin()
				var collar := flash.position + Vector3(0, 0, 0.012)
				_round(collar, Vector2(0.023, 0.023), 0.017, DARK, 0.014)
				_round(collar - Vector3(0, 0, 0.006), Vector2(0.024, 0.024), 0.003, EDGE, 0.014)
				piece = _part("Choke")
		"foregrip":
			_load_armory_meshes()
			piece = _part("Empuñadura", armory_meshes[Armory.PARTS[id].mesh], _linear_finish)
			piece.position = Armory.GRIP_MOUNTS[weapon_id]
		"suppressor":
			_load_armory_meshes()
			piece = _part("Silenciador", armory_meshes[Armory.PARTS[id].mesh], _linear_finish)
			piece.position = Armory.SUPPRESSOR_MOUNTS[weapon_id]
			flash.position = piece.position + Vector3(0, 0, -0.162)
	return piece


func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _part(label: String, geometry: Mesh = null, finish: ShaderMaterial = null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	if geometry == null:
		_st.generate_normals()
	mesh.mesh = geometry if geometry != null else _st.commit()
	mesh.material_override = finish if finish else _finish
	mesh.layers = WEAPON_VISUAL_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh


func _configure_m4_grips() -> void:
	hand_rest = Vector3(-0.047, -0.047, -0.478)
	support_angle = Vector3(0.12, -0.13, 0.33)
	firing_grip = Vector3(0.031, -0.085, -0.006)
	mag_seat = Vector3(0.0, -0.043, -0.210)
	mag_grip = Vector3(-0.040, -0.116, 0.010)
	sight_point = Vector3(0.0, 0.119, -0.255)
	rear_sight = Vector3(0.0, sight_point.y, -0.148)


func _build_m4() -> void:
	_configure_m4_grips()
	# Cajón superior, brocal, ventana lateral y pistolete.
	_beveled_piece(Vector3(0, 0.021, -0.145), Vector3(0.066, 0.065, 0.328), Color("#565e5e"))
	_beveled_piece(Vector3(0, -0.025, -0.133), Vector3(0.058, 0.041, 0.286), DARK)
	_box(Vector3(0, 0.048, -0.153), Vector3(0.050, 0.008, 0.327), EDGE)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.034, 0.002, -0.135), Vector3(0.004, 0.005, 0.250), Color("#737b76"))
		_box(Vector3(side * 0.030, -0.012, -0.079), Vector3(0.004, 0.010, 0.018), DARK)
	_box(Vector3(0.035, 0.022, -0.192), Vector3(0.007, 0.022, 0.082), DARK)
	_box(Vector3(-0.035, 0.005, -0.148), Vector3(0.006, 0.016, 0.028), EDGE)
	_box(Vector3(0, -0.022, -0.214), Vector3(0.057, 0.051, 0.077), STEEL)
	_box(Vector3(0, -0.091, -0.019), Vector3(0.042, 0.117, 0.053), POLYMER, Vector3(-0.29, 0, 0))
	_box(Vector3(0, -0.061, -0.091), Vector3(0.019, 0.009, 0.071), STEEL)

	_box(Vector3(0.031, 0.000, -0.123), Vector3(0.004, 0.009, 0.025), EDGE)
	_box(Vector3(0.030, -0.012, 0.015), Vector3(0.006, 0.019, 0.014), DARK)
	_round(Vector3(0, 0.011, 0.104), Vector2(0.017, 0.017), 0.204, DARK)
	_beveled_piece(Vector3(0, 0.017, 0.179), Vector3(0.059, 0.049, 0.153), Color("#4c524a"))
	_box(Vector3(0, 0.039, 0.169), Vector3(0.042, 0.006, 0.123), EDGE)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 0.030, 0.010, 0.182), Vector3(0.004, 0.013, 0.097), DARK)
	_box(Vector3(0, -0.012, 0.210), Vector3(0.026, 0.017, 0.095), DARK, Vector3(0.25, 0, 0))
	_beveled_piece(Vector3(0, 0.001, 0.260), Vector3(0.057, 0.073, 0.021), RUBBER)

	_beveled_piece(Vector3(0, 0.011, -0.474), Vector3(0.079, 0.074, 0.314),
		Color("#454947"), Vector3.ZERO, FINISH_POLYMER)
	for side in [-1.0, 1.0]:
		for i in 8:
			var z := -0.346 - i * 0.036
			_box(Vector3(side * 0.040, 0.006, z), Vector3(0.005, 0.015, 0.023), RUBBER)
			_box(Vector3(side * 0.040, 0.017, z), Vector3(0.005, 0.004, 0.023), EDGE)
	for end in [-0.323, -0.622]:
		_round(Vector3(0, 0.014, end), Vector2(0.038, 0.036), 0.014, DARK)
	for i in 18:
		_box(Vector3(0, 0.054, -0.006 - i * 0.035), Vector3(0.043, 0.010, 0.022), EDGE)

	_round(Vector3(0, 0.018, -0.721), Vector2(0.012, 0.012), 0.245, STEEL)
	_round(Vector3(0, 0.018, -0.858), Vector2(0.018, 0.018), 0.045, DARK, 0.010)
	_box(Vector3(0, 0.043, -0.647), Vector3(0.028, 0.026, 0.038), DARK)
	_box(Vector3(-0.013, 0.065, -0.644), Vector3(0.007, 0.041, 0.013), STEEL, Vector3(-0.30, 0, -0.35))
	_box(Vector3(0.013, 0.065, -0.644), Vector3(0.007, 0.041, 0.013), STEEL, Vector3(-0.30, 0, 0.35))

func set_optic(id: int) -> void:
	if id >= 0 and id < Armory.LEGACY_OPTICS.size() and weapon_id == "rifle":
		_mount_optic(Armory.LEGACY_OPTICS[id])


func _load_armory_meshes() -> void:
	if not armory_meshes.is_empty():
		return
	for scene: PackedScene in [OPTIC_MODELS, ATTACHMENT_MODELS, SVD_ACCESSORIES]:
		var library := scene.instantiate()
		for item: MeshInstance3D in library.find_children("*", "MeshInstance3D", true, false):
			armory_meshes[item.name] = item.mesh
		library.free()


func _mount_optic(id: String) -> void:
	if id == installed_optic_id:
		return
	installed_optic_id = id
	installed_optic = Armory.LEGACY_OPTICS.find(id)
	if is_instance_valid(optic):
		optic.hide()
		optic.queue_free()
	optic = null
	rear_sight = original_sights[0]
	sight_point = original_sights[1]
	if stock_optic:
		stock_optic.visible = id.is_empty()
	if id.is_empty():
		return
	_load_armory_meshes()
	var profile: Dictionary = Armory.PARTS[id]
	var model_name: String = profile.mesh
	optic = _part("Mira", armory_meshes[model_name], _linear_finish)
	if id == "iron":
		rear_sight = profile.rear
		sight_point = profile.front
		return
	var mount: Vector3 = Armory.OPTIC_MOUNTS[weapon_id]
	optic.position = mount
	if pistol:
		optic.reparent(bolt, false)
	if Armory.OPTIC_RISERS.has(weapon_id):
		var foot: float = Armory.OPTIC_RISERS[weapon_id] - mount.y
		_begin()
		_beveled_piece(Vector3(0, foot * 0.5, 0), Vector3(0.040, -foot, 0.042), DARK)
		_box(Vector3(0, -0.003, 0), Vector3(0.049, 0.008, 0.060), STEEL)
		_part("Montura").reparent(optic, false)
	sight_point = mount + profile.center
	rear_sight = mount + Vector3(0.0, profile.center.y, profile.rear_z)
	var reticle_name := model_name + "Reticula"
	if armory_meshes.has(reticle_name):
		_mount_reticle("Reticula", reticle_name, profile.get("reticle_color", Color("#ff6147")))
	if profile.has("border"):
		_mount_reticle("Contorno", profile.border, Color("#1d080b"))


func _mount_reticle(label: String, mesh_name: String, color: Color) -> void:
	var reticle := _part(label, armory_meshes[mesh_name])
	reticle.reparent(optic, false)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	reticle.material_override = material


func _configure_mp5_grips() -> void:
	hand_rest = Vector3(-0.040, -0.062, -0.349)
	support_angle = Vector3(0.12, -0.08, 0.13)
	firing_grip = Vector3(0.028, -0.088, 0.005)
	mag_seat = Vector3(0.0, -0.048, -0.235)
	mag_grip = Vector3(-0.029, -0.146, -0.016)
	sight_point = Vector3(0.0, 0.088, -0.469)
	rear_sight = Vector3(0.0, sight_point.y, -0.068)


func _configure_1911_grips() -> void:
	hand_rest = PISTOL_SUPPORT
	mag_seat = Vector3(0, -0.034, 0.012)
	mag_grip = Vector3(-0.035, -0.064, 0.003)
	rear_sight = Vector3(0, 0.061, 0.024)
	sight_point = Vector3(0, 0.061, -0.182)


func _configure_shotgun_grips() -> void:
	hand_rest = Vector3(-0.041, -0.073, -0.387)
	support_angle = Vector3(0.14, -0.14, 0.14)
	firing_grip = Vector3(0.029, -0.069, -0.002)
	mag_seat = Vector3(-0.026, -0.061, -0.164)
	mag_grip = Vector3(-0.043, -0.045, 0.032)
	rear_sight = Vector3(0, 0.070, -0.060)
	sight_point = Vector3(0, 0.070, -0.690)


func _configure_ak_grips() -> void:
	hand_rest = Vector3(-0.032, -0.045, -0.393)
	support_angle = Vector3(0.11, -0.09, 0.16)
	firing_grip = Vector3(0.034, -0.091, 0.006)
	mag_seat = Vector3(0.0, -0.046, -0.205)
	mag_grip = Vector3(-0.036, -0.136, 0.002)
	sight_point = Vector3(0.0, 0.104, -0.687)
	rear_sight = Vector3(0.0, sight_point.y, -0.294)


func _configure_sniper_grips() -> void:
	hand_rest = Vector3(-0.035, -0.068, -0.414)
	support_angle = Vector3(0.09, -0.19, 0.15)
	firing_grip = Vector3(0.028, -0.086, 0.013)
	mag_seat = Vector3(0, -0.040, -0.201)
	mag_grip = Vector3(-0.025, -0.052, -0.008)
	sight_point = Vector3(0, 0.119, -0.341)
	rear_sight = Vector3(0, sight_point.y, -0.052)


func _configure_svd_grips() -> void:
	hand_rest = Vector3(-0.038, -0.062, -0.462)
	support_angle = Vector3(0.11, -0.13, 0.15)
	firing_grip = Vector3(0.031, -0.094, -0.023)
	mag_seat = Vector3(0, -0.038, -0.238)
	mag_grip = Vector3(-0.036, -0.052, 0.003)
	sight_point = Vector3(0, 0.127, -0.403)
	rear_sight = Vector3(0, sight_point.y, -0.019)


func _configure_vertice_grips() -> void:
	hand_rest = Vector3(-0.045, -0.069, -0.422)
	support_angle = Vector3(0.10, -0.12, 0.27)
	firing_grip = Vector3(0.029, -0.103, 0.013)
	mag_seat = Vector3(0, -0.082, -0.246)
	mag_grip = Vector3(-0.035, -0.103, -0.011)
	sight_point = Vector3(0, 0.103, -0.526)
	rear_sight = Vector3(0, sight_point.y, -0.043)


func _configure_relampago_grips() -> void:
	hand_rest = Vector3(-0.037, -0.104, -0.375)
	support_angle = Vector3(0.14, -0.17, 0.19)
	firing_grip = Vector3(0.032, -0.102, 0.058)
	mag_seat = Vector3(0, -0.174, 0.022)
	mag_grip = Vector3(-0.039, -0.045, 0.044)
	sight_point = Vector3(0, 0.117, -0.442)
	rear_sight = Vector3(0, sight_point.y, 0.026)


func _configure_quiebre_grips() -> void:
	hand_rest = Vector3(-0.043, -0.079, -0.417)
	support_angle = Vector3(0.11, -0.15, 0.23)
	firing_grip = Vector3(0.032, -0.113, 0.053)
	mag_seat = Vector3(0, -0.231, -0.253)
	mag_grip = Vector3(-0.039, -0.055, 0.021)
	sight_point = Vector3(0, 0.133, -0.471)
	rear_sight = Vector3(0, sight_point.y, 0.041)


func _configure_arista_grips() -> void:
	hand_rest = Vector3(-0.033, -0.056, -0.282)
	support_angle = Vector3(0.10, -0.10, 0.18)
	firing_grip = Vector3(0.029, -0.075, -0.023)
	mag_seat = Vector3(0, 0.058, -0.163)
	mag_grip = Vector3(-0.021, 0.028, -0.067)
	rear_sight = Vector3(0, 0.110, 0.038)
	sight_point = Vector3(0, 0.110, -0.346)


func _configure_condor_grips() -> void:
	hand_rest = PISTOL_SUPPORT + Vector3(-0.003, 0, -0.004)
	mag_seat = Vector3(0, -0.034, 0.012)
	mag_grip = Vector3(-0.035, -0.064, 0.003)
	rear_sight = Vector3(0, 0.089, 0.039)
	sight_point = Vector3(0, 0.089, -0.290)


func _configure_sierra_grips() -> void:
	hand_rest = Vector3(-0.034, -0.059, -0.406)
	support_angle = Vector3(0.11, -0.12, 0.18)
	firing_grip = Vector3(0.029, -0.085, 0.001)
	mag_seat = Vector3(0, -0.047, -0.232)
	mag_grip = Vector3(-0.031, -0.082, 0.006)
	rear_sight = Vector3(0, 0.094, -0.054)
	sight_point = Vector3(0, 0.094, -0.566)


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
	var width := 0.041
	var depth := 0.066
	var step := 0.043
	var segments := 5 if extended else 4
	for i in segments:
		var bend := float(i * i) * (0.0045 if ak else 0.0024)
		var center := Vector3(0.0, -step * (i + 0.42), -bend)
		var angle := Vector3(i * (0.129 if ak else 0.06), 0, 0)
		var finish := Color("#424843")
		_beveled_piece(center, Vector3(width, step + 0.012, depth), finish, angle)
		if i == segments - 1:
			_box(center - Vector3(0, step * 0.43, 0), Vector3(width + 0.006, 0.011, depth + 0.004), STEEL, angle)
		else:
			for side in [-1.0, 1.0]:
				for rail in [-0.018, 0.018]:
					_box(center + Vector3(side * width * 0.5, 0, rail),
						Vector3(0.004, step, 0.007), STEEL, angle)


func _beveled_piece(center: Vector3, size: Vector3, tint: Color, angles := Vector3.ZERO,
		finish := -1.0) -> void:
	# Chaflanes gruesos para que la silueta se lea con el visor pixelado.
	const OUTLINE := [
		Vector2(-0.32, -0.5), Vector2(0.32, -0.5), Vector2(0.5, -0.32), Vector2(0.5, 0.32),
		Vector2(0.32, 0.5), Vector2(-0.32, 0.5), Vector2(-0.5, 0.32), Vector2(-0.5, -0.32),
	]
	var basis := Basis.from_euler(angles)
	var finish_code := _finish_code(tint, finish)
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
		_quad(a_front, b_front, b_near, a_near, tint * (tone * 0.93), finish_code)
		_quad(a_near, b_near, b_far, a_far, tint * tone, finish_code)
		_quad(a_far, b_far, b_back, a_back, tint * (tone * 1.12), finish_code)
		_quad(a_front, front, front, b_front, tint * 0.78, finish_code)
		_quad(a_back, back, back, b_back, tint * 0.90, finish_code)


func _finish_code(tint: Color, finish: float) -> float:
	if finish >= 0.0:
		return finish
	return FINISH_POLYMER if tint == POLYMER or tint == RUBBER else 1.0


func _box(center: Vector3, size: Vector3, color: Color, angles := Vector3.ZERO,
		finish := -1.0) -> void:
	var basis := Basis.from_euler(angles)
	for face in BOX_FACES.size():
		_st.set_color(Color(color * FACE_SHADE[face], _finish_code(color, finish)))
		for i in TRIANGLES:
			_st.add_vertex(center + basis * (BOX_FACES[face][i] * size))


## Prisma facetado sobre el eje del arma. Con abertura genera un aro hueco.
func _round(center: Vector3, radii: Vector2, depth: float, color: Color, aperture := 0.0) -> void:
	const SIDES := 12
	var finish_code := _finish_code(color, -1.0)
	var half := Vector3(0, 0, depth * 0.5)
	for i in SIDES:
		var dir_a := Vector2.from_angle(TAU * float(i) / SIDES)
		var dir_b := Vector2.from_angle(TAU * float(i + 1) / SIDES)
		var a := center + Vector3(dir_a.x * radii.x, dir_a.y * radii.y, 0.0)
		var b := center + Vector3(dir_b.x * radii.x, dir_b.y * radii.y, 0.0)
		_quad(a - half, b - half, b + half, a + half, color * (0.82 + 0.24 * dir_a.y), finish_code)
		var inner_a := center + Vector3(dir_a.x * aperture, dir_a.y * aperture, 0.0)
		var inner_b := center + Vector3(dir_b.x * aperture, dir_b.y * aperture, 0.0)
		_quad(a + half, b + half, inner_b + half, inner_a + half, color, finish_code)
		_quad(b - half, a - half, inner_a - half, inner_b - half, color * 0.8, finish_code)
		if aperture > 0.0:
			_quad(inner_b - half, inner_a - half, inner_a + half, inner_b + half, color * 0.62, finish_code)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, finish := 1.0) -> void:
	_st.set_color(Color(color, finish))
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)
	_st.add_vertex(a)
	_st.add_vertex(c)
	_st.add_vertex(d)


func pose(ads: float, bob: Vector2, kick: float, raise_k: float,
		reloading: bool, progress: float, empty_reload := false, sprint := 0.0,
		fire_cycle := 1.0, empty_weapon := false, update_arms := true, sway := Vector2.ZERO,
		pose_delta := 0.0) -> void:
	if knife:
		_pose_knife(bob, raise_k, sprint, fire_cycle, update_arms)
		return
	var aim := smoothstep(0.0, 1.0, ads)
	var side_reload := smg or weapon_id in ["rifle", "sierra", "relampago", "quiebre"]
	if reloading and side_reload:
		aim *= 1.0 - smoothstep(0.0, 0.060, progress)
	var hip := HIP_POS if not smg else HIP_POS + Vector3(-0.010, 0.009, 0.030)
	# Ambos puntos de la línea de mira quedan sobre el mismo eje óptico.
	var aimed := Vector3(-sight_point.x, -sight_point.y, -0.290 if smg else -0.240)
	if weapon_id == "rifle":
		hip = M4_HIP_POS
	elif weapon_id == "vertice":
		hip = Vector3(0.143, -0.135, -0.475)
	elif weapon_id == "relampago":
		hip = Vector3(0.173, -0.140, -0.453)
		aimed.z = -0.326
	elif weapon_id == "quiebre":
		hip = Vector3(0.158, -0.145, -0.532)
		aimed.z = -0.450
	elif top_mag:
		hip = Vector3(0.114, -0.143, -0.47)
		aimed.z = -0.29
	elif weapon_id == "condor":
		hip = Vector3(0.097, -0.113, -0.515)
		aimed.z = -0.454
	elif pistol:
		hip = Vector3(0.071, -0.097, -0.49)
		aimed.z = -0.424
	elif sniper:
		hip = Vector3(0.128, -0.140, -0.55)
	elif weapon_id == "svd":
		hip = Vector3(0.145, -0.144, -0.63)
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
	if ak or side_reload or _reload_motion:
		reload_shift = Vector3.ZERO
	elif pistol:
		reload_shift = Vector3(0.041, 0.042, -0.022)
		reload_angles = Vector3(0.14, 0.20, -0.35)
	if weapon_id == "condor":
		reload_shift = Vector3(0.044, 0.074, -0.078)
		reload_angles = Vector3(0.15, 0.17, -0.28)
	elif weapon_id == "relampago":
		# Da espacio bajo el armazón para ver la mano y el cargador.
		reload_shift = Vector3(0.041, 0.100, -0.154)
		reload_angles = Vector3(0.13, 0.09, -0.21)
	elif weapon_id == "quiebre":
		reload_shift = Vector3(0.059, 0.115, -0.138)
		reload_angles = Vector3(0.12, 0.14, -0.25)
	position = hip.lerp(aimed, aim) + Vector3(bob.x, bob.y, 0.0) * (1.0 - aim) \
		+ Vector3(0.0, -0.28 * raise_k, kick * 0.027) + reload_shift * lift
	if smg:
		position.x += MP5_HIP_RIGHT_OFFSET * (1.0 - aim)
	# La línea del cañón cruza el eje de la cámara a la distancia de referencia.
	var lateral_offset := Vector3(flash.position.x, flash.position.y, 0)
	var forward := (Vector3.FORWARD * HIP_AIM_DEPTH - hip - lateral_offset).normalized()
	var hip_rotation := Basis.looking_at(forward).get_euler()
	rotation = hip_rotation.lerp(Vector3.ZERO, aim) \
		+ Vector3(0.0, kick * 0.008, 0.10 * raise_k) * (1.0 - aim)
	if reloading and not shotgun:
		if _reload_motion:
			_apply_authored_reload(t)
		else:
			_apply_reload_motion(t, lift, reload_angles, empty_reload)
	elif not reloading:
		_apply_shot_motion(fire_cycle, aim, kick)
	if shotgun:
		# El cuerpo se sostiene durante toda la recarga, aunque se repita la fase del cartucho.
		if pose_delta > 0.0:
			var target := 1.0 if reloading else 0.0
			_shotgun_reload_presentation = move_toward(_shotgun_reload_presentation, target, pose_delta / 0.22)
			if _shotgun_reload_presentation > 0.0:
				_apply_authored_reload(_shotgun_reload_presentation * 0.5)
		else:
			_shotgun_reload_presentation = 0.0
			if reloading:
				_apply_authored_reload(t)
	var draw_turn := sin(clampf(raise_k, 0.0, 1.0) * PI)
	var draw_angles: Vector3 = DRAW_TURN.get(weapon_id, DRAW_TURN["rifle"])
	rotation += draw_angles * draw_turn
	if side_reload:
		position.x += 0.029 * draw_turn
	var handling := (1.0 - aim) * (1.0 - sprint * 0.65) * (1.0 - lift)
	position += Vector3(-0.013 * sway.x, 0.010 * sway.y, 0.0) * handling
	rotation += Vector3(0.039 * sway.y, 0.044 * sway.x, -0.025 * sway.x) * handling
	position += Vector3(0.034, -0.135, 0.035) * sprint
	rotation += Vector3(-0.40, -0.13, -0.22) * sprint
	_pose_weapon_parts(t, reloading, empty_reload, fire_cycle, empty_weapon)
	if arms != null and update_arms:
		_sample_arms_animation(aim, raise_k, sprint, fire_cycle, reloading, empty_reload, t)


func _sample_arms_animation(aim: float, draw: float, sprint: float, shot: float,
		reloading: bool, empty_reload: bool, reload_progress: float) -> void:
	if weapon_id in ["relampago", "quiebre"]:
		_pose_contact_arms(reloading, empty_reload, reload_progress)
		return
	# Los huesos se animan en Blender. El progreso del juego determina el fotograma.
	var clip := &"Apuntar"
	var phase := aim
	if reloading:
		clip = &"RecargaVacia" if empty_reload else &"Recarga"
		phase = reload_progress
	elif draw > 0.0:
		clip = &"Desenfundar"
		phase = 1.0 - draw
	elif sprint > 0.0:
		clip = &"Esprint"
		phase = sprint
	elif shot < 1.0:
		clip = &"Disparo"
		phase = shot
	if weapon_id != "rifle":
		clip = StringName(weapon_id + "_" + String(clip))
	arms.sample(self, clip, phase)


func _pose_contact_arms(reloading: bool, empty_reload: bool, phase: float) -> void:
	var support := hand_rest
	if reloading:
		var magazine_weight := smoothstep(0.04, _reload_grab_time(), phase) \
			* (1.0 - smoothstep(_reload_seat_time(), 0.75, phase))
		support = support.lerp(mag.transform * mag_grip, magazine_weight)
		if empty_reload:
			var handle_weight := smoothstep(0.70, 0.80, phase) * (1.0 - smoothstep(0.88, 0.98, phase))
			support = support.lerp(_grip_in_viewmodel(moving_grip_target).origin, handle_weight)
			# Despeja el costado al acercar y retirar la muñeca.
			support.x -= 0.11 * handle_weight * (1.0 - handle_weight)
	var left_elbow := Vector3(-0.235, -0.293, 0.104) + (support - hand_rest) * 0.32
	arms.sample_contacts(self, support, left_elbow, firing_grip, Vector3(0.17, -0.30, 0.28))


func _pose_knife(bob: Vector2, raise_k: float, sprint: float, cycle: float, update_arms: bool) -> void:
	var prep := smoothstep(0.0, 0.10, cycle) * (1.0 - smoothstep(0.10, 0.22, cycle))
	var sweep := smoothstep(0.11, 0.30, cycle) * (1.0 - smoothstep(0.46, 0.88, cycle))
	position = Vector3(0.137 + bob.x, -0.120 + bob.y - 0.25 * raise_k, -0.43)
	position += Vector3(0.058, -0.008, 0.043) * prep + Vector3(-0.22, 0.068, -0.16) * sweep
	position.y -= sprint * 0.084
	rotation = Vector3(0.53, 0.61, -0.24) + Vector3(-0.20, -0.60, -0.34) * prep \
		+ Vector3(-0.24, 0.93, -0.36) * sweep
	var settle := smoothstep(0.54, 0.77, cycle) * (1.0 - smoothstep(0.79, 1.0, cycle))
	position += Vector3(0.025, -0.024, 0.012) * settle
	rotation += Vector3(-0.063, -0.11, 0.09) * settle
	if arms != null and update_arms:
		_sample_arms_animation(0.0, raise_k, sprint, cycle, false, false, 0.0)


func _apply_shot_motion(cycle: float, aim: float, kick: float) -> void:
	if cycle >= 1.0:
		return
	var motion: Vector3 = SHOT_MOTION.get(weapon_id, SHOT_MOTION["rifle"])
	var recoil := 1.0 - smoothstep(0.0, motion.z, cycle)
	var return_motion := smoothstep(0.29, 0.58, cycle) * (1.0 - smoothstep(0.60, 0.94, cycle))
	var travel := motion.x
	var roll := motion.y
	position.z += travel * recoil - travel * 0.16 * return_motion
	# En Godot el cañón apunta a -Z. Un giro positivo en X levanta su punta.
	var rise := (0.017 + travel * 0.45) * recoil + kick * 0.030
	rotation.x += rise * lerpf(1.0, 0.19, aim)
	rotation.z += (roll * recoil - roll * 0.32 * return_motion) * (1.0 - aim)
	if weapon_id == "shotgun":
		var pump_motion := smoothstep(0.26, 0.49, cycle) * (1.0 - smoothstep(0.54, 0.84, cycle))
		position.y -= 0.015 * pump_motion * (1.0 - aim)
		rotation.x -= 0.038 * pump_motion * (1.0 - aim)
	elif sniper:
		var bolt_motion := smoothstep(0.19, 0.35, cycle) * (1.0 - smoothstep(0.73, 0.92, cycle))
		rotation.z += 0.095 * bolt_motion * (1.0 - aim)


func _apply_authored_reload(t: float) -> void:
	position += _sample_reload_track(_reload_motion.ARM_SHIFT, t)
	rotation += _sample_reload_track(_reload_motion.ARM_TURN, t)


func _sample_reload_track(track: Array, t: float) -> Vector3:
	var frame := t * (track.size() - 1)
	var before := floori(frame)
	var start: Vector3 = track[before]
	return start.lerp(track[mini(before + 1, track.size() - 1)], frame - before)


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
	position += Vector3(0, 0.021, 0.017) * seat
	rotation += Vector3(-0.055, 0.030, 0.025) * seat
	if empty:
		var rack := smoothstep(0.74, 0.81, t) * (1.0 - smoothstep(0.84, 0.91, t))
		var side := 0.044 if weapon_id == "condor" else -0.022
		position += Vector3(side, -0.008, 0.029) * rack
		rotation += Vector3(0.045, 0.075, -0.025) * rack
	position.y -= 0.012 * recover
	rotation.x -= 0.055 * recover


func _pose_weapon_parts(t: float, reloading: bool, empty_reload: bool, fire_cycle: float, empty_weapon: bool) -> void:
	var action := 0.0
	if reloading and empty_reload:
		action = smoothstep(0.73, 0.82, t) * (1.0 - smoothstep(0.82, 0.89, t))
	_pose_reload_piece(t, reloading)
	bolt.position = Vector3(0.0, 0.0, action * (0.064 if smg else 0.026))
	bolt.rotation = Vector3.ZERO

	if smg and not reloading:
		bolt.position.z = 0.018 * (1.0 - smoothstep(0.0, 0.39, fire_cycle))
	if ak:
		bolt.position.z = 0.0 if reloading else 0.027 * (1.0 - smoothstep(0.0, 0.43, fire_cycle))
	if weapon_id == "svd":
		var cycle := 1.0 - smoothstep(0.0, 0.46, fire_cycle)
		bolt.position.z = (action if reloading else cycle) * 0.040
	elif weapon_id == "vertice":
		var cycle := 1.0 - smoothstep(0.0, 0.56, fire_cycle)
		bolt.position.z = (action if reloading else cycle) * 0.024
	elif weapon_id == "quiebre":
		var cycle := 1.0 - smoothstep(0.0, 0.47, fire_cycle)
		bolt.position.z = (action if reloading else cycle) * 0.019
	if sniper:
		var firing_phase := 1.0 if reloading else fire_cycle
		var cycle := smoothstep(0.30, 0.52, firing_phase) * (1.0 - smoothstep(0.60, 0.82, firing_phase))
		var lift_bolt := smoothstep(0.18, 0.32, firing_phase) * (1.0 - smoothstep(0.79, 0.88, firing_phase))
		bolt.position = Vector3(0.0, lift_bolt * 0.028, cycle * 0.088)
	if reloading and empty_reload and (ak or sniper or weapon_id == "sierra"):
		bolt.position = _sample_reload_track(_reload_motion.BOLT_SHIFT, t)
		bolt.rotation = _sample_reload_track(_reload_motion.BOLT_TURN, t)
	if pistol:
		mag.rotation.x -= 0.28
		var heavy := weapon_id == "condor"
		var slide_travel := 0.046 if heavy else 0.035
		var slide := slide_travel * (1.0 - smoothstep(0.0, 0.56 if heavy else 0.44, fire_cycle)) if not reloading else 0.0
		var lock := 1.0 - smoothstep(0.80, 0.88, t) if reloading else 1.0
		bolt.position.z = maxf(slide, action * slide_travel * 0.86)
		if empty_weapon:
			bolt.position.z = maxf(bolt.position.z, lock * slide_travel)
		if _pistol_hammer:
			_pistol_hammer.rotation.x = deg_to_rad(58.0) * clampf(bolt.position.z / slide_travel, 0.0, 1.0)
	elif weapon_id == "shotgun":
		var pump := smoothstep(0.24, 0.52, fire_cycle) * (1.0 - smoothstep(0.53, 0.85, fire_cycle))
		bolt.position.z = 0.092 * pump
	elif weapon_id == "cenzontle":
		var cycle := smoothstep(0.0, 0.13, fire_cycle) * (1.0 - smoothstep(0.17, 0.55, fire_cycle))
		bolt.position.z = 0.0 if reloading else 0.043 * cycle



func _reload_grab_time() -> float:
	return 13.0 / 60.0 if top_mag else (11.0 / 60.0 if smg else MAG_GRAB)


func _reload_seat_time() -> float:
	if smg:
		return 39.0 / 60.0
	if weapon_id in ["rifle", "sniper", "arista", "sierra"]:
		return 40.0 / 60.0
	return AK_MAG_SEATED if ak else MAG_SEATED


func _pose_reload_piece(t: float, reloading: bool) -> void:
	mag.position = mag_seat
	mag.rotation = Vector3.ZERO
	mag.visible = not shotgun
	if not reloading:
		return
	if _reload_motion:
		mag.position += _sample_reload_track(_reload_motion.MAG_SHIFT, t)
		mag.rotation = _sample_reload_track(_reload_motion.MAG_TURN, t)
		mag.visible = (t >= 0.19 and t < 0.81) if shotgun else (t < MAG_OUT or t >= MAG_RETURN)
		return

	var path: Array = MAG_PATHS.get(weapon_id, MAG_PATHS["rifle"])
	var clearance: Vector3 = path[0]
	var outgoing: Vector3 = path[1]
	var incoming: Vector3 = path[2]
	var out_turn: Vector3 = path[3]
	var in_turn: Vector3 = path[4]
	var clear_at := 0.245
	var seat_at := MAG_SEATED
	mag.visible = t < MAG_OUT or t >= MAG_RETURN
	if t < MAG_OUT:
		var clear_weight := smoothstep(_reload_grab_time(), clear_at, t)
		var withdraw := smoothstep(clear_at - 0.008, MAG_OUT, t)
		mag.position += (clearance * clear_weight).lerp(outgoing, withdraw)
		mag.rotation = Vector3.ZERO.lerp(out_turn, withdraw)
	elif t < MAG_RETURN:
		var exchange := smoothstep(MAG_OUT, MAG_RETURN, t)
		mag.position += outgoing.lerp(incoming, exchange)
		mag.position.y -= 0.045 * sin(PI * exchange)
		mag.rotation = out_turn.lerp(in_turn, exchange)
	else:
		var align := smoothstep(MAG_RETURN, seat_at - 0.068, t)
		var insert := smoothstep(seat_at - 0.068, seat_at, t)
		mag.position += incoming.lerp(clearance, align) * (1.0 - insert)
		mag.rotation = in_turn.lerp(Vector3.ZERO, align) * (1.0 - insert)


func _reload_clicks(t: float, empty_reload: bool) -> void:
	if _reload_previous >= 0.0:
		var out_at := _reload_grab_time()
		var seat_at := _reload_seat_time()
		if _reload_previous < out_at and t >= out_at:
			Sfx.play("mag_out", -12.0, 1.05 if smg else 0.95)
		if _reload_previous < seat_at and t >= seat_at:
			Sfx.play("mag_in", -9.0, 1.08 if smg else 1.0)
		var bolt_at := AK_PULL_RETURN if ak or weapon_id == "sierra" else 0.88
		if sniper:
			bolt_at = 55.0 / 60.0
		if empty_reload and _reload_previous < bolt_at and t >= bolt_at:
			Sfx.play("bolt", -11.0, 1.13 if smg else 0.93)
	_reload_previous = t


var grenade_models: Array[MeshInstance3D] = []
var grenade_pin: MeshInstance3D
var grenade_ring_grip: Marker3D


func set_baked_shadow(mask: Texture2D, area: Vector4, strength: float) -> void:
	for material: ShaderMaterial in [_finish, _linear_finish, _atlas_finish]:
		if material == null:
			continue
		material.set_shader_parameter("ground_shadow_mask", mask)
		material.set_shader_parameter("ground_shadow_area", area)
		material.set_shader_parameter("ground_shadow_strength", strength if mask else 0.0)


func setup_grenade() -> void:
	_finish = ShaderMaterial.new()
	_finish.shader = FINISH_SHADER
	_finish.set_shader_parameter("vertex_color_srgb", true)
	var imported := GRENADE_MODELS.instantiate()
	for part_name in ["Fragmentaria", "Aturdidora"]:
		var source := imported.get_node(part_name) as MeshInstance3D
		grenade_models.append(_part(part_name, source.mesh))
	var pin_source := imported.get_node("Pasador") as MeshInstance3D
	grenade_pin = _part("Pasador", pin_source.mesh)
	imported.free()
	grenade_ring_grip = _grip_marker(grenade_pin, "ContactoGuante", Vector3.ZERO)
	hide()


func pose_grenade(kind: int, prep: float, toss: float, released: bool) -> void:
	arms.sample(self, &"granada_Lanzar" if toss > 0 else &"granada_Preparar", toss if toss > 0 else prep)
	var lift := smoothstep(0.0, 0.45, prep)
	var pull := smoothstep(0.49, 0.90, prep)
	var throw_motion := smoothstep(0.0, 0.38, toss)
	var recovery := smoothstep(0.38, 1.0, toss)
	var prop_position := Vector3(0.255, -0.34, -0.48).lerp(Vector3(0.142, -0.147, -0.54), lift)
	prop_position += Vector3(-0.13, 0.22, -0.22) * throw_motion
	prop_position += Vector3(0.18, -0.39, 0.13) * recovery
	var prop_angles := Vector3(-0.30 - throw_motion * 1.0, -0.02, -0.60 + throw_motion * 0.45)
	prop_angles.z += 0.23 * recovery
	var held_grenade := Transform3D(Basis.from_euler(prop_angles), prop_position) * Transform3D(Basis.from_euler(Vector3(0.26, 0.06, 0.42)), Vector3(-0.031, 0.006, -0.039))
	var grenade_basis := held_grenade.basis
	var grenade_center := held_grenade.origin
	var pin_seat := grenade_center + grenade_basis * Vector3(-0.031, 0.048, 0.014)
	var pin_pull := Vector3(-0.10, 0.039, 0.022) * pull
	var withdraw := smoothstep(0.84, 1.0, prep)
	grenade_pin.position = pin_seat + pin_pull + Vector3(-0.044, -0.215, 0.050) * withdraw
	grenade_pin.visible = toss == 0.0 and prep < 0.99
	for index in grenade_models.size():
		grenade_models[index].visible = index == kind and not released
		grenade_models[index].transform = held_grenade
