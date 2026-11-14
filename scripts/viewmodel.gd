extends Node3D
## Viewmodel 3D del arma en primera persona.
## Se construye con cajas facetadas y color plano por cara (look Doom), así el
## cañón apunta de verdad hacia el frente, la mira queda sobre el cajón y todo
## el conjunto tiene perspectiva real. Va colgado de una cámara propia en un
## SubViewport con FOV de arma, así no lo deforma el gran angular del mundo.

const ProcGen := preload("res://scripts/procgen.gd")

## Posición y giro de cadera (en espacio de la cámara). El cañón converge al
## centro de la pantalla: el arma está a la derecha y apunta a la izquierda.
const HIP_POS := Vector3(0.160, -0.200, -0.550)
const HIP_ROT := Vector3(0.230, 0.190, 0.035)
const HIP_SCALE := 0.95
## Al apuntar se baja fuera de cuadro mientras entra la vista por la óptica.
const ADS_DROP := 0.30

## Caras del cubo unitario: +X, -X, +Y, -Y, -Z (frente), +Z (culata).
var _faces := [
	[Vector3(0.5, -0.5, -0.5), Vector3(0.5, 0.5, -0.5),
		Vector3(0.5, 0.5, 0.5), Vector3(0.5, -0.5, 0.5)],
	[Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, 0.5, 0.5),
		Vector3(-0.5, 0.5, -0.5), Vector3(-0.5, -0.5, -0.5)],
	[Vector3(-0.5, 0.5, -0.5), Vector3(-0.5, 0.5, 0.5),
		Vector3(0.5, 0.5, 0.5), Vector3(0.5, 0.5, -0.5)],
	[Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, -0.5, -0.5),
		Vector3(0.5, -0.5, -0.5), Vector3(0.5, -0.5, 0.5)],
	[Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5),
		Vector3(0.5, 0.5, -0.5), Vector3(-0.5, 0.5, -0.5)],
	[Vector3(0.5, -0.5, 0.5), Vector3(-0.5, -0.5, 0.5),
		Vector3(-0.5, 0.5, 0.5), Vector3(0.5, 0.5, 0.5)],
]
## Luz horneada por cara: lomo, flancos, panza, frente y trasera.
var _shade := [0.88, 0.76, 1.12, 0.42, 1.00, 0.86]

var smg := false
## QA: VM_ARMS=0 construye el arma sin manos ni mangas.
var show_arms := OS.get_environment("VM_ARMS") != "0"
var flash: Sprite3D
var _st: SurfaceTool


func setup(is_smg: bool) -> void:
	smg = is_smg
	for c in get_children():
		c.queue_free()

	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_gun(is_smg)
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)

	flash = Sprite3D.new()
	flash.texture = ProcGen.muzzle_flash_texture()
	flash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flash.pixel_size = 0.0045
	flash.shaded = false
	flash.no_depth_test = true
	flash.render_priority = 2
	flash.position = Vector3(0.0, 0.004, -0.655 if is_smg else -0.845)
	flash.visible = false
	add_child(flash)

	position = HIP_POS
	rotation = HIP_ROT
	scale = Vector3.ONE * HIP_SCALE


func _build_gun(is_smg: bool) -> void:
	var steel := Color(0.34, 0.36, 0.40)
	var steel_dk := Color(0.19, 0.20, 0.23)
	var poly := Color(0.24, 0.26, 0.22)
	var poly_dk := Color(0.16, 0.17, 0.15)
	var glove := Color(0.46, 0.38, 0.29)
	var sleeve := Color(0.26, 0.29, 0.23)
	var lens_c := Color(0.09, 0.24, 0.31)
	var dot_c := Color(1.0, 0.16, 0.08)

	# ---- cañón, freno de boca y punto de mira
	if is_smg:
		_box(Vector3(0, 0.004, -0.53), Vector3(0.016, 0.016, 0.16), steel_dk)
		_box(Vector3(0, 0.004, -0.62), Vector3(0.026, 0.028, 0.04), steel)
	else:
		_box(Vector3(0, 0.004, -0.68), Vector3(0.018, 0.018, 0.26), steel_dk)
		_box(Vector3(0, 0.004, -0.82), Vector3(0.030, 0.032, 0.05), steel)
	var fs_z := -0.44 if is_smg else -0.555
	_box(Vector3(0, 0.070, fs_z), Vector3(0.010, 0.050, 0.014), steel_dk)
	_box(Vector3(-0.017, 0.058, fs_z), Vector3(0.012, 0.028, 0.014), steel_dk)
	_box(Vector3(0.017, 0.058, fs_z), Vector3(0.012, 0.028, 0.014), steel_dk)

	# ---- guardamanos con raíl superior
	var gz := -0.40 if is_smg else -0.43
	var gl := 0.20 if is_smg else 0.24
	_box(Vector3(0, 0.002, gz), Vector3(0.052, 0.056, gl), poly)
	_box(Vector3(0, 0.034, gz), Vector3(0.038, 0.014, gl), steel_dk)
	for i in 3:
		_box(Vector3(-0.028, 0.004, gz - gl * 0.32 + i * gl * 0.32),
			Vector3(0.004, 0.030, 0.030), poly_dk)

	# ---- cajón de mecanismos + raíl
	_box(Vector3(0, 0, -0.16), Vector3(0.058, 0.076, 0.32), steel)
	_box(Vector3(0, 0.042, -0.14), Vector3(0.040, 0.014, 0.36), steel_dk)
	_box(Vector3(-0.030, 0.006, -0.11), Vector3(0.006, 0.026, 0.075), poly_dk)
	_box(Vector3(-0.030, 0.030, -0.05), Vector3(0.008, 0.011, 0.032), steel_dk)
	# palanca de montar
	_box(Vector3(0, 0.040, -0.005), Vector3(0.026, 0.014, 0.028), steel_dk)

	# ---- pistola, guardamonte y cargador
	_box(Vector3(0, -0.088, -0.02), Vector3(0.040, 0.125, 0.052), poly,
		Vector3(-0.26, 0, 0))
	_box(Vector3(0, -0.055, -0.105), Vector3(0.020, 0.012, 0.075), poly_dk)
	_box(Vector3(0, -0.072, -0.190), Vector3(0.040, 0.115, 0.058),
		steel_dk, Vector3(-0.08, 0, 0))
	_box(Vector3(0, -0.145, -0.208),
		Vector3(0.038, 0.075 if is_smg else 0.060, 0.052), steel_dk,
		Vector3(-0.30, 0, 0))

	# ---- culata
	if is_smg:
		_box(Vector3(0, 0.004, 0.045), Vector3(0.020, 0.020, 0.090), steel_dk)
		_box(Vector3(0, 0.006, 0.115), Vector3(0.044, 0.070, 0.024), steel_dk)
		_box(Vector3(0, 0.040, 0.070), Vector3(0.014, 0.014, 0.090), steel_dk)
	else:
		_box(Vector3(0, 0.012, 0.040), Vector3(0.028, 0.028, 0.090), steel_dk)
		_box(Vector3(0, 0.010, 0.112), Vector3(0.044, 0.052, 0.140), poly_dk)
		_box(Vector3(0, 0.044, 0.108), Vector3(0.046, 0.020, 0.130), poly)
		_box(Vector3(0, -0.002, 0.188), Vector3(0.048, 0.082, 0.022), poly_dk)

	# ---- óptica de punto rojo, alineada con el ánima
	_box(Vector3(0, 0.048, -0.225), Vector3(0.022, 0.016, 0.090), steel_dk)
	_box(Vector3(0, 0.074, -0.225), Vector3(0.044, 0.045, 0.100), steel)
	_box(Vector3(0, 0.074, -0.172), Vector3(0.034, 0.035, 0.008), lens_c)
	_box(Vector3(0, 0.074, -0.166), Vector3(0.0035, 0.0035, 0.003), dot_c)

	if show_arms:
		# manos: derecha en la empuñadura, izquierda en el guardamanos
		_box(Vector3(-0.004, -0.092, -0.020), Vector3(0.074, 0.108, 0.086), glove)
		_box(Vector3(-0.030, -0.104, -0.056), Vector3(0.028, 0.052, 0.038), glove)
		_box(Vector3(-0.002, -0.004, gz), Vector3(0.076, 0.086, 0.092), glove)
		_box(Vector3(-0.028, 0.012, gz + 0.034), Vector3(0.030, 0.036, 0.064), glove)
		# mangas (salen por abajo, fuera de cuadro)
		_box(Vector3(0.048, -0.300, 0.070), Vector3(0.076, 0.360, 0.086),
			sleeve, Vector3(-0.26, 0, 0))
		_box(Vector3(0.034, -0.270, gz + 0.200), Vector3(0.072, 0.430, 0.084),
			sleeve, Vector3(-0.56, 0, 0))


## Añade una caja con las caras sombreadas al mesh en construcción.
func _box(c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	var b := Basis.from_euler(rot)
	for fi in _faces.size():
		var f: Array = _faces[fi]
		var sh: float = _shade[fi]
		var cc := Color(col.r * sh, col.g * sh, col.b * sh, 1.0)
		for tri in [[0, 1, 2], [0, 2, 3]]:
			for idx in tri:
				_st.set_color(cc)
				_st.add_vertex(c + b * (f[idx] * s))


## Animación del viewmodel: bob al andar, retroceso y subida al cambiar de arma.
func pose(ads_k: float, bob: Vector2, kick: float, raise_k: float) -> void:
	position = HIP_POS + Vector3(bob.x, bob.y, 0.0) \
		+ Vector3(0.0, -ADS_DROP * ads_k + 0.26 * raise_k, 0.0) \
		+ Vector3(0.0, kick * 0.020, kick * 0.030)
	rotation = HIP_ROT + Vector3(-kick * 0.070, kick * 0.010, 0.0)
