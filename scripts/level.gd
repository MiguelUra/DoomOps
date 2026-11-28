extends RefCounted
## Generador original del mapa. El mapa que se usa y edita está en
## res://scenes/level.tscn.

const ProcGen := preload("res://scripts/procgen.gd")

const HALL := Vector3(30, 7, 24)      # x, alto, z
const HALL_CENTER := Vector3(0, 0, 0)
const CORRIDOR_LEN := 14.0
const ROOM_B := Vector3(20, 7, 20)
## Ala CQB al norte del hall: pasillo corto y sala con coberturas juntas.
const ANNEX := Vector3(16, 7, 14)
const ANNEX_Z := -27.0
## Ancho del hueco de paso (y del pasillo): 3 m, como la puerta del pasillo este.
const ANNEX_DOOR := 3.0
const ANNEX_DOOR_H := 3.5


static func build(root: Node3D) -> Dictionary:
	var wall := ProcGen.wall_material()
	var floor_m := ProcGen.floor_material()
	var metal := ProcGen.metal_material()
	var crate := ProcGen.crate_material()
	wall.resource_name = "Muro"
	floor_m.resource_name = "Piso"
	metal.resource_name = "Metal"
	crate.resource_name = "Cobertura"

	_build_hall(_zone(root, "Central"), wall, floor_m, metal, crate)
	_build_corridor(_zone(root, "PasilloEste"), wall, floor_m, metal)
	_build_room_b(_zone(root, "SalaB"), wall, floor_m, metal, crate)
	_build_annex(_zone(root, "AlaCQB"), wall, floor_m, metal, crate)
	_build_pools(root)
	_build_lights(root)

	return {
		"player_spawn": Vector3(0.0, 0.2, 8.0),
		"spawn_points": [
			Vector3(-11.0, 0.2, 9.0),
			Vector3(11.0, 0.2, 9.0),
			Vector3(-11.0, 0.2, -1.5),
			Vector3(11.0, 0.2, -3.0),
			Vector3(0.0, 0.2, 10.0),
			Vector3(-6.5, 0.2, -3.0),
			Vector3(6.5, 0.2, -3.5),
			Vector3(-3.5, 0.2, -24.0),
			Vector3(1.5, 0.2, -28.0),
			Vector3(-2.5, 0.2, -28.5),
		],
	}


# ---------------------------------------------------------------- hall

static func _build_hall(root: Node3D, wall: Material, floor_m: Material, metal: Material, crate: Material) -> void:
	var hw := HALL.x * 0.5
	var hd := HALL.z * 0.5
	var hh := HALL.y

	_box(root, Vector3(0, -0.25, 0), Vector3(HALL.x, 0.5, HALL.z), floor_m)
	_box(root, Vector3(hw + 0.25, -0.25, 0), Vector3(0.5, 0.5, 4.0), floor_m)
	_box(root, Vector3(0, -0.25, -hd - 0.25), Vector3(ANNEX_DOOR, 0.5, 0.5), floor_m)
	_box(root, Vector3(0, hh + 0.25, 0), Vector3(HALL.x, 0.5, HALL.z), metal)

	# muro oeste
	_box(root, Vector3(-hw - 0.25, hh * 0.5, 0), Vector3(0.5, hh, HALL.z), wall)
	# muro norte con puerta al ala CQB (hueco 3x3.5 en x=0)
	var side_w := (HALL.x - ANNEX_DOOR) * 0.5
	_box(root, Vector3(-(ANNEX_DOOR * 0.5 + side_w * 0.5), hh * 0.5, -hd - 0.25),
		Vector3(side_w, hh, 0.5), wall)
	_box(root, Vector3(ANNEX_DOOR * 0.5 + side_w * 0.5, hh * 0.5, -hd - 0.25),
		Vector3(side_w, hh, 0.5), wall)
	_box(root, Vector3(0.0, ANNEX_DOOR_H + (hh - ANNEX_DOOR_H) * 0.5, -hd - 0.25),
		Vector3(ANNEX_DOOR, hh - ANNEX_DOOR_H, 0.5), wall)
	# muro sur
	_box(root, Vector3(0, hh * 0.5, hd + 0.25), Vector3(HALL.x, hh, 0.5), wall)

	# muro este con puerta al pasillo (hueco 4x3.5 en z=0)
	_box(root, Vector3(hw + 0.25, hh * 0.5, -7.0), Vector3(0.5, hh, 10.0), wall)
	_box(root, Vector3(hw + 0.25, hh * 0.5, 7.0), Vector3(0.5, hh, 10.0), wall)
	_box(root, Vector3(hw + 0.25, 5.25, 0), Vector3(0.5, 3.5, 4.0), wall)

	# plataforma elevada + escaleras (verticalidad)
	_box(root, Vector3(-11.0, 1.0, -6.0), Vector3(6.0, 2.0, 6.0), metal)
	for i in range(5):
		var h := 0.4 * float(i + 1)
		var x := -4.8 - float(i) * 0.7
		_box(root, Vector3(x, h * 0.5, -6.0), Vector3(0.7, h, 4.0), metal)

	# barandilla de la plataforma
	for i in range(4):
		_box(root, Vector3(-8.0, 2.35, -8.6 + float(i) * 1.7), Vector3(0.12, 0.7, 0.12), metal, false)

	# pilares
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(sx * 9.0, hh * 0.5, sz * 6.0), Vector3(1.1, hh, 1.1), wall)
			# tira emisiva en el pilar
			_box(root, Vector3(sx * 9.0, 3.4, sz * 6.0 + (0.58 if sz > 0 else -0.58)),
				Vector3(0.12, 3.6, 0.06), ProcGen.emissive_material(Color(0.9, 0.45, 0.15), 1.3), false)

	# cajas de cobertura
	_box(root, Vector3(6.0, 1.0, 4.5), Vector3(2.0, 2.0, 2.0), crate)
	_box(root, Vector3(8.0, 0.75, 4.5), Vector3(1.5, 1.5, 1.5), crate)
	_box(root, Vector3(-4.0, 1.0, 3.5), Vector3(2.0, 2.0, 2.0), crate)
	_box(root, Vector3(10.0, 1.0, -7.0), Vector3(2.0, 2.0, 2.0), crate)
	_box(root, Vector3(-2.0, 0.6, -9.5), Vector3(3.0, 1.2, 1.4), crate)

	# paneles de techo con luz
	for pos in [Vector3(-8, 0, -6), Vector3(0, 0, 0), Vector3(9, 0, 6)]:
		_box(root, pos + Vector3(0, hh - 0.06, 0), Vector3(2.2, 0.08, 0.9),
			ProcGen.emissive_material(Color(1.0, 0.86, 0.62), 0.82), false)


# ---------------------------------------------------------------- pasillo

static func _build_corridor(root: Node3D, wall: Material, floor_m: Material, metal: Material) -> void:
	var x0 := HALL.x * 0.5 + 0.5
	var x1 := x0 + CORRIDOR_LEN
	var cx := (x0 + x1) * 0.5
	var h := 3.5

	_box(root, Vector3(cx, -0.25, 0), Vector3(CORRIDOR_LEN, 0.5, 4.0), floor_m)
	_box(root, Vector3(cx, h + 0.25, 0), Vector3(CORRIDOR_LEN, 0.5, 4.0), metal)
	_box(root, Vector3(cx, h * 0.5, -2.25), Vector3(CORRIDOR_LEN, h, 0.5), wall)
	_box(root, Vector3(cx, h * 0.5, 2.25), Vector3(CORRIDOR_LEN, h, 0.5), wall)

	# tuberías y una luz de emergencia
	for i in range(3):
		var px := x0 + 2.0 + float(i) * 4.5
		_box(root, Vector3(px, 2.95, -1.85), Vector3(0.18, 0.18, 0.18),
			ProcGen.emissive_material(Color(1.0, 0.35, 0.1), 4.0), false)


# ---------------------------------------------------------------- sala B

static func _build_room_b(root: Node3D, wall: Material, floor_m: Material, metal: Material, crate: Material) -> void:
	var x0 := HALL.x * 0.5 + 0.5 + CORRIDOR_LEN
	var cx := x0 + ROOM_B.x * 0.5
	var hw := ROOM_B.x * 0.5
	var hd := ROOM_B.z * 0.5
	var hh := ROOM_B.y

	_box(root, Vector3(cx, -0.25, 0), Vector3(ROOM_B.x, 0.5, ROOM_B.z), floor_m)
	_box(root, Vector3(cx, hh + 0.25, 0), Vector3(ROOM_B.x, 0.5, ROOM_B.z), metal)
	_box(root, Vector3(cx, hh * 0.5, -hd - 0.25), Vector3(ROOM_B.x, hh, 0.5), wall)
	_box(root, Vector3(cx, hh * 0.5, hd + 0.25), Vector3(ROOM_B.x, hh, 0.5), wall)
	_box(root, Vector3(cx + hw + 0.25, hh * 0.5, 0), Vector3(0.5, hh, ROOM_B.z), wall)

	# muro de entrada con puerta
	_box(root, Vector3(cx - hw - 0.25, hh * 0.5, -5.5), Vector3(0.5, hh, 9.0), wall)
	_box(root, Vector3(cx - hw - 0.25, hh * 0.5, 5.5), Vector3(0.5, hh, 9.0), wall)
	_box(root, Vector3(cx - hw - 0.25, 5.25, 0), Vector3(0.5, 3.5, 2.0), wall)

	# altar / estructura central
	_box(root, Vector3(cx, 0.3, 0), Vector3(6.0, 0.6, 6.0), metal)
	_box(root, Vector3(cx, 1.2, 0), Vector3(3.0, 1.8, 3.0), crate)
	_box(root, Vector3(cx, 2.4, 0), Vector3(1.0, 0.8, 1.0),
		ProcGen.emissive_material(Color(1.0, 0.15, 0.08), 5.0), false)

	# cajas
	_box(root, Vector3(cx - 6.0, 1.0, -6.0), Vector3(2.0, 2.0, 2.0), crate)
	_box(root, Vector3(cx - 4.4, 0.6, -6.2), Vector3(1.2, 1.2, 1.2), crate)
	_box(root, Vector3(cx + 6.0, 1.0, 6.0), Vector3(2.0, 2.0, 2.0), crate)

	# panel de techo
	_box(root, Vector3(cx, hh - 0.06, 0), Vector3(3.0, 0.08, 3.0),
		ProcGen.emissive_material(Color(0.55, 0.7, 1.0), 1.6), false)


# ---------------------------------------------------------------- ala CQB

## Zona cerrada al norte del hall, pensada para la SMG: distancias cortas,
## coberturas a media altura y una pasarela que rompe la línea de tiro larga.
## Se entra por una puerta de 3 m en el muro norte del hall.
static func _build_annex(root: Node3D, wall: Material, floor_m: Material, metal: Material, crate: Material) -> void:
	var hw := ANNEX.x * 0.5
	var hd := ANNEX.z * 0.5
	var hh := ANNEX.y
	var cz := ANNEX_Z
	var front := cz + hd                      # cara sur de la sala (-20)
	var back := cz - hd                       # cara norte (-34)
	var hall_wall := -HALL.z * 0.5 - 0.5      # cara exterior del muro norte (-12.5)
	var link_len := hall_wall - front
	var lz := (hall_wall + front) * 0.5

	# --- pasillo de enlace (3.5 de ancho interior, 3.5 de alto)
	var lhw := ANNEX_DOOR * 0.5 + 0.25
	_box(root, Vector3(0, -0.25, lz), Vector3(ANNEX_DOOR + 1.0, 0.5, link_len), floor_m)
	_box(root, Vector3(0, ANNEX_DOOR_H + 0.25, lz), Vector3(ANNEX_DOOR + 1.0, 0.5, link_len), metal)
	_box(root, Vector3(-lhw, ANNEX_DOOR_H * 0.5, lz), Vector3(0.5, ANNEX_DOOR_H, link_len), wall)
	_box(root, Vector3(lhw, ANNEX_DOOR_H * 0.5, lz), Vector3(0.5, ANNEX_DOOR_H, link_len), wall)
	_box(root, Vector3(0, ANNEX_DOOR_H - 0.06, lz), Vector3(1.4, 0.08, 1.6),
		ProcGen.emissive_material(Color(1.0, 0.42, 0.14), 1.4), false)

	# --- suelo, techo y muros de la sala
	_box(root, Vector3(0, -0.25, cz), Vector3(ANNEX.x, 0.5, ANNEX.z), floor_m)
	_box(root, Vector3(0, hh + 0.25, cz), Vector3(ANNEX.x, 0.5, ANNEX.z), metal)
	_box(root, Vector3(-hw - 0.25, hh * 0.5, cz), Vector3(0.5, hh, ANNEX.z), wall)
	_box(root, Vector3(hw + 0.25, hh * 0.5, cz), Vector3(0.5, hh, ANNEX.z), wall)
	_box(root, Vector3(0, hh * 0.5, back - 0.25), Vector3(ANNEX.x, hh, 0.5), wall)

	# muro sur con la puerta de entrada
	var sw := (ANNEX.x - ANNEX_DOOR) * 0.5
	_box(root, Vector3(-(ANNEX_DOOR * 0.5 + sw * 0.5), hh * 0.5, front + 0.25),
		Vector3(sw, hh, 0.5), wall)
	_box(root, Vector3(ANNEX_DOOR * 0.5 + sw * 0.5, hh * 0.5, front + 0.25),
		Vector3(sw, hh, 0.5), wall)
	_box(root, Vector3(0, ANNEX_DOOR_H + (hh - ANNEX_DOOR_H) * 0.5, front + 0.25),
		Vector3(ANNEX_DOOR, hh - ANNEX_DOOR_H, 0.5), wall)

	# --- pilares con tira emisiva (cortan la diagonal de la sala)
	for sx in [-4.8, 4.8]:
		_box(root, Vector3(sx, hh * 0.5, cz + 3.0), Vector3(0.9, hh, 0.9), wall)
		_box(root, Vector3(sx, 3.4, cz + 3.0 + 0.48), Vector3(0.1, 3.6, 0.06),
			ProcGen.emissive_material(Color(1.0, 0.45, 0.14), 1.2), false)

	# --- pasarela al fondo, con barandilla y escalera
	_box(root, Vector3(0, 2.0, back + 1.3), Vector3(ANNEX.x - 1.0, 0.4, 2.6), metal)
	for sx in [-5.5, 5.5]:
		_box(root, Vector3(sx, 1.0, back + 1.3), Vector3(0.5, 2.0, 0.5), metal)
	for i in range(5):
		_box(root, Vector3(-6.0 + float(i) * 3.0, 2.7, back + 2.55),
			Vector3(0.12, 1.0, 0.12), metal, false)
	_box(root, Vector3(0, 3.15, back + 2.55), Vector3(12.0, 0.1, 0.12), metal, false)
	for i in range(5):
		var sh := 0.4 * float(i + 1)
		_box(root, Vector3(4.2, sh * 0.5, -28.8 - float(i) * 0.55),
			Vector3(2.2, sh, 0.55), metal)

	# --- coberturas: cajas altas en las esquinas y barreras bajas al centro
	_box(root, Vector3(-6.5, 1.0, cz), Vector3(2.0, 2.0, 2.0), crate)
	_box(root, Vector3(6.5, 1.0, cz + 2.5), Vector3(2.0, 2.0, 2.0), crate)
	_box(root, Vector3(0, 0.55, cz + 3.8), Vector3(4.0, 1.1, 0.7), crate)
	_box(root, Vector3(-6.0, 0.7, cz + 5.5), Vector3(1.4, 1.4, 1.4), crate)
	_box(root, Vector3(6.0, 0.7, cz + 5.2), Vector3(1.4, 1.4, 1.4), crate)
	_box(root, Vector3(-3.0, 0.6, cz - 2.8), Vector3(2.0, 1.2, 1.0), crate)

	# --- panel de techo
	_box(root, Vector3(0, hh - 0.06, cz + 2.0), Vector3(2.4, 0.08, 1.0),
		ProcGen.emissive_material(Color(1.0, 0.86, 0.62), 1.1), false)
	_box(root, Vector3(0, hh - 0.06, cz - 4.0), Vector3(1.2, 0.08, 3.0),
		ProcGen.emissive_material(Color(0.6, 0.75, 1.0), 1.2), false)


# ---------------------------------------------------------------- luces falsas

static func _build_pools(root: Node3D) -> void:
	var warm := Color(1.0, 0.62, 0.28)
	var cool := Color(0.42, 0.62, 1.0)
	var red := Color(1.0, 0.28, 0.14)

	# Hall: tres focos principales + relleno
	_light_pool(root, Vector3(-8, 0, -6), 8.5, warm, 0.55)
	_light_pool(root, Vector3(0, 0, 0), 9.5, warm, 0.45)
	_light_pool(root, Vector3(9, 0, 6), 8.0, warm, 0.40)
	_light_pool(root, Vector3(-8.5, 0, 7), 6.0, warm, 0.28)
	_light_pool(root, Vector3(10, 0, -7), 6.5, cool, 0.22)

	# Pasillo
	for x in [18.0, 23.0, 28.0]:
		_light_pool(root, Vector3(x, 0, 0), 4.5, warm, 0.35)

	# Sala B
	var bx := HALL.x * 0.5 + 0.5 + CORRIDOR_LEN + ROOM_B.x * 0.5
	_light_pool(root, Vector3(bx - 5, 0, -4), 7.5, cool, 0.40)
	_light_pool(root, Vector3(bx + 5, 0, 4), 6.50, red, 0.35)
	_light_pool(root, Vector3(bx, 0, 0), 4.5, red, 0.45)

	# Ala CQB: dos focos cálidos cortos, frío en la pasarela y el enlace
	_light_pool(root, Vector3(-4.5, 0, -23.5), 5.5, warm, 0.34)
	_light_pool(root, Vector3(4.5, 0, -28.0), 5.0, warm, 0.30)
	_light_pool(root, Vector3(0, 0, -32.5), 5.5, cool, 0.26)
	_light_pool(root, Vector3(0, 0, -16.2), 3.2, warm, 0.30)


# ---------------------------------------------------------------- luces reales

## Quad aditivo en el suelo que finge el charco de luz de una luminaria.
static func _light_pool(root: Node3D, center: Vector3, radius: float, color: Color, energy := 0.5) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Charco"
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	pm.orientation = PlaneMesh.FACE_Y
	mi.mesh = pm
	mi.position = Vector3(center.x, 0.02, center.z)

	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = ProcGen.light_pool_texture()
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mi.material_override = m
	root.add_child(mi, true)


# ---------------------------------------------------------------- luces reales

static func _build_lights(root: Node3D) -> void:
	# Con sombreado plano las luces no aportan nada y cuestan FPS.
	if ProcGen.FLAT_SHADING:
		return
	# Hall: charcos cálidos a media altura + relleno frío al fondo.
	_omni(root, Vector3(-9.0, 5.4, -6.0), Color(1.0, 0.66, 0.34), 3.0, 14.0, true)
	_omni(root, Vector3(0.0, 5.4, -2.0), Color(1.0, 0.82, 0.62), 2.8, 15.0, true)
	_omni(root, Vector3(8.0, 5.4, 6.0), Color(1.0, 0.58, 0.26), 2.6, 13.0, false)
	_omni(root, Vector3(-8.5, 5.6, 7.0), Color(1.0, 0.72, 0.40), 2.2, 12.0, false)
	_omni(root, Vector3(10.0, 5.4, -7.0), Color(0.42, 0.60, 1.0), 1.7, 14.0, false)
	_omni(root, Vector3(0.0, 4.4, 8.0), Color(1.0, 0.80, 0.55), 1.2, 9.0, false)

	# Pasillo: tiras de emergencia naranjas.
	_omni(root, Vector3(18.0, 2.6, 0.0), Color(1.0, 0.50, 0.18), 1.7, 7.0, false)
	_omni(root, Vector3(23.0, 2.6, 0.0), Color(1.0, 0.50, 0.18), 1.7, 7.0, false)
	_omni(root, Vector3(28.0, 2.6, 0.0), Color(1.0, 0.50, 0.18), 1.7, 7.0, false)

	# Sala B: fría arriba, roja en el altar.
	var bx := HALL.x * 0.5 + 0.5 + CORRIDOR_LEN + ROOM_B.x * 0.5
	_omni(root, Vector3(bx - 5.0, 5.4, -4.0), Color(0.44, 0.62, 1.0), 2.8, 13.0, true)
	_omni(root, Vector3(bx + 5.0, 5.2, 4.0), Color(1.0, 0.28, 0.14), 2.4, 11.0, false)
	_omni(root, Vector3(bx, 3.2, 0.0), Color(1.0, 0.32, 0.16), 2.0, 8.0, false)

	# Ala CQB: cálidas bajas en la sala y fría sobre la pasarela.
	_omni(root, Vector3(-4.5, 5.6, -23.5), Color(1.0, 0.62, 0.30), 2.4, 12.0, true)
	_omni(root, Vector3(4.5, 5.6, -28.0), Color(1.0, 0.66, 0.36), 2.2, 11.0, false)
	_omni(root, Vector3(0.0, 4.0, -32.0), Color(0.46, 0.64, 1.0), 1.8, 10.0, false)
	_omni(root, Vector3(0.0, 2.6, -16.2), Color(1.0, 0.50, 0.18), 1.4, 6.0, false)


# ---------------------------------------------------------------- helpers

static func _zone(root: Node3D, label: String) -> Node3D:
	var zone := Node3D.new()
	zone.name = label
	root.add_child(zone)
	return zone


static func _box(root: Node3D, center: Vector3, size: Vector3, mat: Material, collide := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = "Malla"
	mi.mesh = mesh
	mi.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.name = mat.resource_name
		body.position = center
		body.collision_layer = 1
		body.collision_mask = 0
		root.add_child(body, true)

		var cs := CollisionShape3D.new()
		cs.name = "Colision"
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)

		body.add_child(mi)
	else:
		mi.name = "Detalle"
		mi.position = center
		root.add_child(mi, true)


static func _omni(root: Node3D, pos: Vector3, color: Color, energy: float, rng: float, shadows: bool) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	# NOTA: en el renderer de compatibilidad de este Mac, light_energy > ~1
# oscurece la escena hasta dejarla negra (driver Intel/MoltenVK). El rango
# útil medido está en ~0.25-0.6, con el pico en 0.5. Por eso escalamos.
	l.light_energy = energy * 0.18
	l.omni_range = rng * 1.3
	l.omni_attenuation = 0.9
	l.shadow_enabled = false
	l.shadow_bias = 0.05
	l.light_specular = 0.4
	root.add_child(l)
