extends RefCounted
## Generador de texturas y sprites placeholder, 100% procedural.
## La idea: texels grandes (64 px) + filtro nearest con mipmaps + luz moderna.
## Nada de arte final aquí; sustituir por PNGs cuando exista pipeline real.

const RNG_SEED := 1337

const FLAT_SHADER := preload("res://shaders/flat_level.gdshader")


# ---------------------------------------------------------------- materiales

## Sombreado plano: la geometría del nivel no depende de luces en runtime.
## Motivo: en el renderer de compatibilidad de este Mac las luces dinámicas
## sobre superficies grandes devuelven negro (bug de driver) y los colores por
## vértice se ignoran. El sombreado por cara se hace en el shader.
## Pon esto en false en una máquina con Forward+ sano para tener luz dinámica.
const FLAT_SHADING := true


static func _material(tex: Texture2D, roughness: float, texel_scale: float, tint := Color.WHITE) -> Material:
	if FLAT_SHADING:
		var sm := ShaderMaterial.new()
		sm.shader = FLAT_SHADER
		sm.set_shader_parameter("albedo_tex", tex)
		sm.set_shader_parameter("uv_scale", texel_scale)
		sm.set_shader_parameter("tint", tint)
		sm.set_shader_parameter("debug_mode", 0)
		return sm

	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = roughness
	m.metallic = 0.0
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(texel_scale, texel_scale, texel_scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


static func wall_material() -> Material:
	return _material(wall_texture(), 0.92, 0.5, Color(0.82, 0.85, 0.90))


static func floor_material() -> Material:
	return _material(floor_texture(), 0.85, 0.45, Color(0.55, 0.58, 0.64))


static func metal_material() -> Material:
	return _material(metal_texture(), 0.55, 0.6)


## Charco de luz "horneado": quad aditivo en el suelo que simula la luz de una
## luminaria. Barato y consistente sin depender de luces dinámicas.
static func light_pool_texture() -> ImageTexture:
	var s := 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	for y in range(s):
		for x in range(s):
			var d := Vector2(float(x) - s * 0.5, float(y) - s * 0.5).length() / (s * 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			a = pow(a, 1.6)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


static func crate_material() -> Material:
	return _material(metal_texture(), 0.7, 0.9, Color(1.0, 0.82, 0.58))


## Caja con sombreado por cara horneado en los vértices.
## Arriba claro, caras laterales medias, base oscura y un degradado vertical
## sutil que imita oclusión ambiental junto al suelo. Sin luces ni GI.
static var _box_count := 0

static func shaded_box(size: Vector3, jitter := 0.07) -> ArrayMesh:
	_box_count += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED + _box_count * 7919
	var j := 1.0 + rng.randf_range(-jitter, jitter)
	var h := size * 0.5

	var faces := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.76],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), 0.56],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), 0.68],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), 0.62],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), 1.0],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.26],
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var tone: float = f[3]
		var hn: float = absf(n.x) * h.x + absf(n.y) * h.y + absf(n.z) * h.z
		var hu: float = absf(u.x) * h.x + absf(u.y) * h.y + absf(u.z) * h.z
		var hv: float = absf(v.x) * h.x + absf(v.y) * h.y + absf(v.z) * h.z
		var c := n * hn

		var corners := [
			c - u * hu - v * hv,
			c + u * hu - v * hv,
			c + u * hu + v * hv,
			c - u * hu + v * hv,
		]
		var uvs := [
			Vector2(0.0, 0.0),
			Vector2(2.0 * hu, 0.0),
			Vector2(2.0 * hu, 2.0 * hv),
			Vector2(0.0, 2.0 * hv),
		]

		for idx in [0, 2, 1, 0, 3, 2]:
			var p: Vector3 = corners[idx]
			var grad := 1.0
			if absf(n.y) < 0.5:
				grad = lerp(0.60, 1.0, clampf((p.y + h.y) / maxf(size.y, 0.001), 0.0, 1.0))
			var k := tone * j * grad
			st.set_color(Color(k, k, k, 1.0))
			st.set_normal(n)
			st.set_uv(uvs[idx])
			st.add_vertex(p)

	return st.commit()


static func emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if FLAT_SHADING:
		# Sin luces en runtime: el panel se pinta plano con su propio color.
		# Los valores >1 disparan el glow, que es justo lo que queremos.
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
		return m
	m.albedo_color = Color(0.02, 0.02, 0.02)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


# ---------------------------------------------------------------- texturas

static func wall_texture() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED
	img.fill(Color(0.075, 0.065, 0.06))
	var bw := 16
	var bh := 8
	for row in range(8):
		var offset := 0 if row % 2 == 0 else bw / 2
		for col in range(-1, 5):
			var x: int = col * bw + offset
			var y: int = row * bh
			var v := rng.randf_range(0.20, 0.30)
			var c := Color(v * 1.02, v * 1.06, v * 1.18)
			_rect(img, x + 1, y + 1, bw - 2, bh - 2, c)
			_rect(img, x + 1, y + 1, bw - 2, 1, c.lightened(0.16))
			_rect(img, x + 1, y + bh - 2, bw - 2, 1, c.darkened(0.35))
			_rect(img, x + 1, y + 1, 1, bh - 2, c.lightened(0.06))
			_rect(img, x + bw - 2, y + 1, 1, bh - 2, c.darkened(0.22))
	# suciedad y grietas
	for i in range(700):
		var px := rng.randi_range(0, 63)
		var py := rng.randi_range(0, 63)
		var base := img.get_pixel(px, py)
		var k := rng.randf_range(-0.05, 0.05)
		img.set_pixel(px, py, Color(
			clampf(base.r + k, 0.0, 1.0),
			clampf(base.g + k, 0.0, 1.0),
			clampf(base.b + k, 0.0, 1.0),
			1.0))
	_boost(img, 1.75)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func floor_texture() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED + 7
	img.fill(Color(0.055, 0.055, 0.06))
	for ty in range(4):
		for tx in range(4):
			var v := rng.randf_range(0.12, 0.17)
			var c := Color(v * 0.95, v * 1.0, v * 1.05)
			_rect(img, tx * 16 + 1, ty * 16 + 1, 14, 14, c)
			_rect(img, tx * 16 + 1, ty * 16 + 1, 14, 1, c.lightened(0.10))
			_rect(img, tx * 16 + 1, ty * 16 + 14, 14, 1, c.darkened(0.3))
	for i in range(900):
		var px := rng.randi_range(0, 63)
		var py := rng.randi_range(0, 63)
		var base := img.get_pixel(px, py)
		var k := rng.randf_range(-0.035, 0.035)
		img.set_pixel(px, py, Color(
			clampf(base.r + k, 0.0, 1.0),
			clampf(base.g + k, 0.0, 1.0),
			clampf(base.b + k, 0.0, 1.0), 1.0))
	# rejilla de desagüe
	_rect(img, 28, 28, 8, 8, Color(0.03, 0.03, 0.035))
	for g in range(4):
		_rect(img, 29, 29 + g * 2, 6, 1, Color(0.12, 0.12, 0.13))
	_boost(img, 2.4)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func metal_texture() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED + 13
	img.fill(Color(0.11, 0.115, 0.13))
	for ty in range(2):
		for tx in range(2):
			var v := rng.randf_range(0.13, 0.18)
			var c := Color(v * 0.9, v * 0.95, v * 1.1)
			_rect(img, tx * 32 + 2, ty * 32 + 2, 28, 28, c)
			_rect(img, tx * 32 + 2, ty * 32 + 2, 28, 1, c.lightened(0.18))
			_rect(img, tx * 32 + 2, ty * 32 + 29, 28, 1, c.darkened(0.35))
			# remaches
			for ry in range(2):
				for rx in range(2):
					var px := tx * 32 + 6 + rx * 20
					var py := ty * 32 + 6 + ry * 20
					_rect(img, px, py, 2, 2, Color(0.28, 0.28, 0.30))
					_rect(img, px, py, 2, 1, Color(0.4, 0.4, 0.43))
	# arañazos
	for i in range(40):
		var x0 := rng.randi_range(0, 63)
		var y0 := rng.randi_range(0, 63)
		_line(img, x0, y0, x0 + rng.randi_range(-6, 6), y0 + rng.randi_range(-2, 2), 1, Color(0.05, 0.05, 0.06))
	_boost(img, 3.2)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- sprites

## Placeholder del jugador remoto: soldado con casco y rifle, misma resolución
## y paleta que los enemigos para que el mundo se lea coherente.
static func marine_texture() -> ImageTexture:
	var img := Image.create_empty(48, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline := Color(0.03, 0.04, 0.05, 1.0)
	var suit := Color(0.20, 0.25, 0.24, 1.0)
	var suit_hi := Color(0.32, 0.39, 0.36, 1.0)
	var suit_lo := Color(0.10, 0.13, 0.13, 1.0)
	var vest := Color(0.26, 0.29, 0.21, 1.0)
	var helm := Color(0.30, 0.34, 0.30, 1.0)
	var helm_hi := Color(0.45, 0.50, 0.44, 1.0)
	var visor := Color(0.35, 0.75, 0.95, 1.0)
	var gun := Color(0.13, 0.14, 0.16, 1.0)
	var gun_hi := Color(0.28, 0.30, 0.33, 1.0)
	var skin := Color(0.62, 0.45, 0.32, 1.0)

	# --- silueta
	_ellipse(img, 24, 42, 12, 14, outline)
	_ellipse(img, 24, 18, 8, 9, outline)
	_line(img, 14, 36, 10, 50, 6, outline)
	_line(img, 34, 36, 38, 50, 6, outline)
	_line(img, 19, 54, 18, 63, 7, outline)
	_line(img, 29, 54, 30, 63, 7, outline)

	# --- torso y chaleco
	_ellipse(img, 24, 42, 10, 12, suit)
	_rect(img, 21, 24, 6, 8, suit_lo)
	_rect(img, 22, 24, 4, 6, skin)
	_rect(img, 15, 33, 18, 6, suit_hi)
	_rect(img, 16, 39, 16, 10, vest)
	_rect(img, 16, 39, 16, 2, Color(0.36, 0.40, 0.25))
	_rect(img, 18, 43, 4, 4, Color(0.20, 0.22, 0.16))
	_rect(img, 26, 43, 4, 4, Color(0.20, 0.22, 0.16))
	_rect(img, 22, 52, 4, 5, suit_lo)

	# --- casco y visor
	_ellipse(img, 24, 17, 8, 8, helm)
	_ellipse(img, 24, 14, 7, 5, helm_hi)
	_rect(img, 17, 17, 14, 5, Color(0.05, 0.07, 0.09))
	_rect(img, 18, 18, 5, 3, visor)
	_rect(img, 24, 18, 4, 3, Color(0.18, 0.45, 0.60))
	_rect(img, 21, 23, 6, 3, skin)
	_rect(img, 22, 25, 4, 1, Color(0.40, 0.28, 0.21))

	# --- brazos
	_line(img, 14, 36, 10, 49, 4, suit)
	_line(img, 10, 49, 12, 54, 3, skin)
	_line(img, 34, 36, 38, 47, 4, suit)
	_line(img, 38, 47, 36, 52, 3, skin)

	# --- rifle cruzado
	_line(img, 8, 47, 40, 41, 4, gun)
	_line(img, 8, 45, 40, 39, 1, gun_hi)
	_rect(img, 30, 38, 7, 6, gun)
	_rect(img, 20, 46, 6, 6, gun)
	_rect(img, 37, 40, 4, 2, gun_hi)

	# --- piernas y botas
	_line(img, 19, 54, 18, 62, 5, suit)
	_line(img, 29, 54, 30, 62, 5, suit)
	_rect(img, 15, 61, 6, 3, outline)
	_rect(img, 28, 61, 6, 3, outline)
	_rect(img, 16, 61, 4, 2, suit_lo)
	_rect(img, 29, 61, 4, 2, suit_lo)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func imp_texture() -> ImageTexture:
	var img := Image.create_empty(48, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline := Color(0.04, 0.02, 0.02, 1.0)
	var skin := Color(0.68, 0.20, 0.11, 1.0)
	var skin_hi := Color(0.95, 0.36, 0.15, 1.0)
	var skin_lo := Color(0.38, 0.09, 0.06, 1.0)
	var bone := Color(0.78, 0.72, 0.56, 1.0)
	var eye := Color(1.0, 0.78, 0.15, 1.0)
	var dark := Color(0.06, 0.02, 0.02, 1.0)

	# --- silueta / contorno
	_ellipse(img, 24, 40, 13, 15, outline)
	_ellipse(img, 24, 19, 10, 9, outline)
	_line(img, 18, 14, 12, 3, 5, outline)
	_line(img, 30, 14, 36, 3, 5, outline)
	_line(img, 14, 34, 7, 48, 6, outline)
	_line(img, 34, 34, 41, 48, 6, outline)
	_line(img, 19, 52, 17, 63, 7, outline)
	_line(img, 29, 52, 31, 63, 7, outline)

	# --- cuerpo
	_ellipse(img, 24, 40, 11, 13, skin)
	_ellipse(img, 24, 44, 8, 8, skin_hi)
	_ellipse(img, 20, 47, 5, 6, skin_lo)
	_ellipse(img, 24, 36, 7, 5, skin_hi)

	# --- cabeza
	_ellipse(img, 24, 19, 8, 7, skin)
	_ellipse(img, 24, 16, 6, 4, skin_hi)
	# cuernos
	_line(img, 18, 13, 12, 3, 3, bone)
	_line(img, 30, 13, 36, 3, 3, bone)
	_line(img, 12, 4, 10, 1, 2, bone)
	_line(img, 36, 4, 38, 1, 2, bone)
	# ojos
	_rect(img, 19, 17, 3, 3, dark)
	_rect(img, 26, 17, 3, 3, dark)
	_rect(img, 20, 18, 2, 2, eye)
	_rect(img, 27, 18, 2, 2, eye)
	# boca y dientes
	_rect(img, 19, 23, 10, 3, dark)
	_rect(img, 20, 23, 1, 2, bone)
	_rect(img, 23, 23, 1, 2, bone)
	_rect(img, 26, 23, 1, 2, bone)
	# ceño
	_line(img, 18, 15, 22, 16, 1, skin_lo)
	_line(img, 30, 15, 26, 16, 1, skin_lo)

	# --- brazos y garras
	_line(img, 14, 34, 7, 47, 4, skin)
	_line(img, 34, 34, 41, 47, 4, skin)
	_line(img, 7, 47, 4, 53, 2, bone)
	_line(img, 7, 47, 8, 54, 2, bone)
	_line(img, 7, 47, 11, 52, 2, bone)
	_line(img, 41, 47, 44, 53, 2, bone)
	_line(img, 41, 47, 40, 54, 2, bone)
	_line(img, 41, 47, 37, 52, 2, bone)

	# --- piernas y pies
	_line(img, 19, 52, 17, 62, 5, skin)
	_line(img, 29, 52, 31, 62, 5, skin)
	_rect(img, 14, 61, 5, 2, dark)
	_rect(img, 29, 61, 5, 2, dark)

	# --- cicatrices / venas
	_line(img, 16, 30, 20, 38, 1, skin_lo)
	_line(img, 31, 32, 28, 40, 1, skin_lo)
	_line(img, 24, 45, 24, 50, 1, skin_lo)

	return ImageTexture.create_from_image(img)


static func gun_texture() -> ImageTexture:
	var img := Image.create_empty(192, 120, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dark := Color(0.06, 0.065, 0.075, 1.0)
	var metal := Color(0.20, 0.21, 0.24, 1.0)
	var metal_hi := Color(0.38, 0.39, 0.42, 1.0)
	var metal_lo := Color(0.10, 0.10, 0.12, 1.0)
	var wood := Color(0.32, 0.19, 0.10, 1.0)
	var wood_hi := Color(0.48, 0.31, 0.16, 1.0)
	var glove := Color(0.10, 0.09, 0.09, 1.0)
	var knuckle := Color(0.22, 0.20, 0.19, 1.0)

	# contorno general
	_line(img, 10, 42, 74, 34, 15, dark)
	_rect(img, 66, 28, 74, 30, dark)
	_rect(img, 55, 30, 30, 22, dark)
	_rect(img, 92, 56, 22, 38, dark)
	_rect(img, 118, 54, 20, 34, dark)
	_line(img, 132, 30, 190, 38, 36, dark)

	# cañón
	_line(img, 12, 42, 74, 34, 10, metal)
	_line(img, 12, 38, 74, 31, 3, metal_hi)
	_line(img, 12, 46, 74, 39, 2, metal_lo)
	_rect(img, 4, 36, 12, 12, metal)
	_rect(img, 3, 35, 4, 3, metal_hi)
	# punto de mira
	_rect(img, 44, 22, 7, 10, metal_lo)
	_rect(img, 44, 21, 7, 2, metal_hi)

	# guardamanos de madera
	_rect(img, 58, 32, 24, 18, wood)
	_rect(img, 58, 32, 24, 3, wood_hi)
	_rect(img, 58, 47, 24, 3, Color(0.18, 0.10, 0.05))
	for g in range(4):
		_rect(img, 61 + g * 5, 36, 2, 10, Color(0.24, 0.14, 0.07))

	# receptor
	_rect(img, 66, 28, 72, 30, metal)
	_rect(img, 66, 28, 72, 3, metal_hi)
	_rect(img, 66, 55, 72, 3, metal_lo)
	_rect(img, 80, 34, 30, 4, metal_lo)
	# marcas y remaches
	_rect(img, 118, 33, 3, 3, metal_hi)
	_rect(img, 128, 33, 3, 3, metal_hi)
	_rect(img, 96, 40, 18, 2, Color(0.5, 0.45, 0.2))

	# cargador curvo
	_rect(img, 92, 56, 22, 34, metal_lo)
	_rect(img, 92, 56, 22, 3, metal)
	_rect(img, 96, 62, 14, 3, metal)
	_rect(img, 100, 70, 10, 3, metal)
	_rect(img, 104, 78, 6, 3, metal)

	# empuñadura
	_rect(img, 118, 54, 20, 34, dark)
	_rect(img, 118, 54, 3, 34, metal_lo)
	_rect(img, 122, 58, 12, 26, Color(0.14, 0.13, 0.12))

	# culata
	_line(img, 132, 30, 190, 38, 36, wood)
	_line(img, 132, 30, 190, 36, 4, wood_hi)
	_line(img, 132, 64, 190, 70, 4, Color(0.20, 0.11, 0.05))

	# manos
	_ellipse(img, 124, 82, 14, 11, glove)
	_ellipse(img, 124, 78, 10, 5, knuckle)
	_rect(img, 112, 76, 4, 10, knuckle)
	_rect(img, 120, 74, 4, 8, knuckle)
	_rect(img, 128, 74, 4, 8, knuckle)
	_ellipse(img, 70, 54, 12, 9, glove)
	_ellipse(img, 68, 51, 8, 4, knuckle)
	_rect(img, 62, 48, 4, 8, knuckle)
	_rect(img, 70, 47, 4, 6, knuckle)

	# brillos
	_line(img, 70, 30, 138, 30, 1, Color(0.55, 0.55, 0.58))
	_line(img, 14, 39, 70, 32, 1, Color(0.5, 0.5, 0.55))

	return ImageTexture.create_from_image(img)


static func muzzle_flash_texture() -> ImageTexture:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var core := Color(1.0, 0.98, 0.8, 1.0)
	var mid := Color(1.0, 0.62, 0.12, 1.0)
	var outer := Color(0.9, 0.25, 0.03, 0.9)
	for i in range(9):
		var a := float(i) / 9.0 * TAU
		var len := 26.0 if i % 2 == 0 else 16.0
		_line(img, 32, 32, 32 + int(cos(a) * len), 32 + int(sin(a) * len), 5, outer)
	for i in range(9):
		var a := float(i) / 9.0 * TAU
		var len := 16.0 if i % 2 == 0 else 10.0
		_line(img, 32, 32, 32 + int(cos(a) * len), 32 + int(sin(a) * len), 3, mid)
	_ellipse(img, 32, 32, 9, 9, mid)
	_ellipse(img, 32, 32, 5, 5, core)
	return ImageTexture.create_from_image(img)


static func bullet_hole_texture() -> ImageTexture:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_ellipse(img, 16, 16, 9, 9, Color(0.02, 0.02, 0.02, 0.95))
	_ellipse(img, 16, 16, 6, 6, Color(0.0, 0.0, 0.0, 1.0))
	_ellipse(img, 16, 16, 11, 11, Color(0.18, 0.16, 0.14, 0.35))
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		_line(img, 16 + int(cos(a) * 7), 16 + int(sin(a) * 7),
			16 + int(cos(a) * 13), 16 + int(sin(a) * 13), 1,
			Color(0.22, 0.2, 0.18, 0.5))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- helpers

## Sube el albedo base de las texturas de nivel. Con texels oscuros (~0.15) y
## pocas luces, todo se veía negro; esto lo deja en un rango legible.
static func _boost(img: Image, k: float) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(
				clampf(c.r * k, 0.0, 1.0),
				clampf(c.g * k, 0.0, 1.0),
				clampf(c.b * k, 0.0, 1.0),
				c.a))


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < img.get_width() and yy < img.get_height():
				img.set_pixel(xx, yy, c)


static func _ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var dx := float(x - cx) / float(rx)
			var dy := float(y - cy) / float(ry)
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, c)


static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, thickness: int, c: Color) -> void:
	var steps := int(max(abs(x1 - x0), abs(y1 - y0))) + 1
	var half := int(thickness / 2.0)
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var x := int(round(lerp(float(x0), float(x1), t)))
		var y := int(round(lerp(float(y0), float(y1), t)))
		_rect(img, x - half, y - half, thickness, thickness, c)