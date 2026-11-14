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

const SPRITE_W := 96
const SPRITE_H := 128

## Soldado aliado (jugador remoto).
static func marine_texture() -> ImageTexture:
	var img := _soldier_image(false)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Soldado enemigo: mismo esqueleto de dibujo que el aliado, paleta desértica
## y parche rojo en el hombro para distinguirlo de un vistazo.
static func enemy_texture() -> ImageTexture:
	var img := _soldier_image(true)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Silueta de soldado a 96x128 (el doble que los antiguos 48x64 para que el
## texel sea más pequeño en pantalla sin perder el look 2.5D).
## Origen de coordenadas: arriba-izquierda, botas apoyadas en y≈126.
static func _soldier_image(hostile: bool) -> Image:
	var img := Image.create_empty(SPRITE_W, SPRITE_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var outline := Color(0.02, 0.025, 0.03, 1.0)
	var uni := Color(0.30, 0.26, 0.18, 1.0) if hostile else Color(0.20, 0.24, 0.27, 1.0)
	var uni_hi := Color(0.42, 0.37, 0.25, 1.0) if hostile else Color(0.31, 0.37, 0.41, 1.0)
	var uni_lo := Color(0.18, 0.15, 0.10, 1.0) if hostile else Color(0.12, 0.15, 0.17, 1.0)
	var vest := Color(0.21, 0.19, 0.14, 1.0) if hostile else Color(0.16, 0.19, 0.21, 1.0)
	var vest_hi := Color(0.29, 0.26, 0.19, 1.0) if hostile else Color(0.23, 0.27, 0.30, 1.0)
	var helm := Color(0.27, 0.25, 0.18, 1.0) if hostile else Color(0.23, 0.28, 0.31, 1.0)
	var helm_hi := Color(0.40, 0.37, 0.27, 1.0) if hostile else Color(0.35, 0.41, 0.45, 1.0)
	var lens := Color(0.88, 0.44, 0.10, 1.0) if hostile else Color(0.36, 0.78, 0.95, 1.0)
	var lens_hi := Color(1.0, 0.72, 0.30, 1.0) if hostile else Color(0.75, 0.95, 1.0, 1.0)
	var skin := Color(0.56, 0.41, 0.29, 1.0) if hostile else Color(0.64, 0.47, 0.34, 1.0)
	var mask := Color(0.11, 0.10, 0.08, 1.0) if hostile else Color(0.10, 0.12, 0.14, 1.0)
	var patch := Color(0.46, 0.09, 0.07, 1.0) if hostile else Color(0.10, 0.28, 0.55, 1.0)
	var gun := Color(0.09, 0.10, 0.11, 1.0)
	var gun_hi := Color(0.31, 0.32, 0.34, 1.0)
	var boot := Color(0.07, 0.07, 0.07, 1.0)
	var glove := Color(0.17, 0.17, 0.16, 1.0)

	# --- silueta / contorno
	_rect(img, 41, 42, 14, 12, outline)           # cuello
	_ellipse(img, 48, 31, 20, 20, outline)        # cabeza + casco
	_ellipse(img, 48, 60, 27, 15, outline)        # hombros
	_rect(img, 22, 58, 52, 30, outline)           # torso
	_line(img, 30, 61, 23, 78, 13, outline)       # brazo izq
	_line(img, 23, 78, 31, 88, 12, outline)
	_line(img, 66, 61, 73, 78, 13, outline)       # brazo der
	_line(img, 73, 78, 65, 73, 12, outline)
	_rect(img, 28, 86, 18, 32, outline)           # pierna izq
	_rect(img, 50, 86, 18, 32, outline)           # pierna der
	_rect(img, 24, 116, 22, 10, outline)          # bota izq
	_rect(img, 50, 116, 22, 10, outline)          # bota der

	# --- piernas
	_rect(img, 30, 88, 14, 30, uni)
	_rect(img, 52, 88, 14, 30, uni)
	_rect(img, 30, 100, 14, 18, uni_lo)           # sombra bajo la rodilla
	_rect(img, 52, 100, 14, 18, uni_lo)
	_rect(img, 31, 88, 5, 30, uni_hi)             # luz lateral
	_rect(img, 53, 88, 5, 30, uni_hi)
	_rect(img, 31, 98, 12, 5, vest)               # rodilleras
	_rect(img, 53, 98, 12, 5, vest)
	_rect(img, 31, 98, 12, 1, vest_hi)
	_rect(img, 53, 98, 12, 1, vest_hi)

	# --- botas (separadas y con brillo en la caña para que no sean un bloque)
	_rect(img, 27, 118, 18, 8, boot)
	_rect(img, 51, 118, 18, 8, boot)
	_rect(img, 27, 118, 18, 3, Color(0.15, 0.14, 0.13, 1.0))
	_rect(img, 51, 118, 18, 3, Color(0.15, 0.14, 0.13, 1.0))
	_rect(img, 28, 119, 4, 2, Color(0.24, 0.22, 0.19, 1.0))
	_rect(img, 52, 119, 4, 2, Color(0.24, 0.22, 0.19, 1.0))
	_rect(img, 27, 124, 18, 2, Color(0.03, 0.03, 0.03, 1.0))
	_rect(img, 51, 124, 18, 2, Color(0.03, 0.03, 0.03, 1.0))

	# --- torso y chaleco
	_rect(img, 24, 58, 48, 30, uni)
	_ellipse(img, 48, 61, 26, 11, uni)
	_rect(img, 26, 84, 44, 5, uni_lo)             # cinturón
	_rect(img, 44, 84, 8, 5, vest_hi)             # hebilla
	_rect(img, 27, 60, 42, 22, vest)
	_rect(img, 27, 60, 42, 2, vest_hi)
	_rect(img, 34, 60, 2, 22, uni_lo)             # tirantes
	_rect(img, 60, 60, 2, 22, uni_lo)
	_rect(img, 30, 72, 13, 10, vest_hi)           # portacargadores
	_rect(img, 46, 72, 13, 10, vest_hi)
	_rect(img, 31, 73, 11, 8, vest)
	_rect(img, 47, 73, 11, 8, vest)

	# flancos en sombra: redondean la silueta sin estrechar el volumen
	_rect(img, 24, 58, 5, 30, uni_lo)
	_rect(img, 67, 58, 5, 30, uni_lo)

	# --- cabeza
	_ellipse(img, 48, 33, 12, 13, skin)
	_ellipse(img, 48, 42, 9, 6, mask)             # braga / máscara
	_rect(img, 40, 40, 16, 7, mask)
	_rect(img, 37, 43, 3, 3, skin.darkened(0.25))  # mandíbula
	_rect(img, 56, 43, 3, 3, skin.darkened(0.25))
	_line(img, 39, 34, 44, 47, 1, mask)           # correa del mentón
	_line(img, 57, 34, 52, 47, 1, mask)

	# --- casco
	_ellipse(img, 48, 22, 17, 13, helm)
	_ellipse(img, 48, 17, 14, 8, helm_hi)
	_line(img, 34, 27, 36, 18, 1, helm_hi)
	_rect(img, 30, 31, 36, 4, helm)               # ala
	_rect(img, 30, 34, 36, 2, uni_lo)

	# --- gafas
	_rect(img, 34, 34, 28, 8, Color(0.04, 0.05, 0.06, 1.0))
	_rect(img, 36, 35, 10, 5, lens)
	_rect(img, 50, 35, 10, 5, lens)
	_rect(img, 37, 36, 4, 2, lens_hi)
	_rect(img, 51, 36, 4, 2, lens_hi)
	_rect(img, 34, 36, 2, 4, Color(0.10, 0.11, 0.12, 1.0))

	# --- brazos
	_line(img, 30, 61, 23, 78, 11, uni)
	_line(img, 23, 78, 31, 88, 10, uni)
	_line(img, 66, 61, 73, 78, 11, uni)
	_line(img, 73, 78, 65, 73, 10, uni)
	_line(img, 35, 60, 27, 79, 1, uni_lo.darkened(0.35))   # sombra del brazo
	_line(img, 61, 60, 69, 79, 1, uni_lo.darkened(0.35))
	_line(img, 30, 63, 25, 76, 2, uni_hi)
	_line(img, 66, 63, 71, 76, 2, uni_hi)
	_rect(img, 70, 59, 6, 5, patch)               # brazalete de unidad
	_rect(img, 71, 60, 4, 3, patch.lightened(0.18))

	# --- rifle cruzado al pecho
	_rect(img, 22, 87, 11, 9, gun)                # culata
	_rect(img, 23, 87, 9, 1, gun_hi)
	_line(img, 28, 89, 64, 76, 6, gun)            # cuerpo
	_line(img, 64, 76, 88, 66, 3, gun)            # cañón
	_line(img, 30, 87, 62, 75, 1, gun_hi)         # brillo
	_rect(img, 48, 78, 8, 11, gun)                # cargador
	_rect(img, 49, 79, 6, 9, gun_hi.darkened(0.45))
	_rect(img, 60, 71, 8, 5, gun)                 # guardamanos
	_rect(img, 61, 72, 6, 1, gun_hi)
	_rect(img, 84, 65, 5, 2, gun_hi)              # bocacha
	_rect(img, 33, 85, 9, 3, gun)                 # empuñadura

	# --- guantes sobre el arma
	_ellipse(img, 37, 86, 6, 5, glove)
	_ellipse(img, 65, 74, 6, 5, glove)
	_rect(img, 35, 83, 4, 2, Color(0.28, 0.27, 0.26, 1.0))
	_rect(img, 63, 71, 4, 2, Color(0.28, 0.27, 0.26, 1.0))

	# --- camuflaje (manchas opacas, sin alpha para no abrir agujeros al sprite)
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x5EED if hostile else 0xF22D
	var camo_hi := uni_hi if hostile else uni_hi.darkened(0.35)
	_camo(img, 30, 88, 15, 26, uni_lo, camo_hi, rng, 5)
	_camo(img, 51, 88, 15, 26, camo_hi, uni_lo, rng, 5)
	_camo(img, 24, 58, 14, 18, camo_hi, uni_lo, rng, 3)
	_camo(img, 58, 58, 14, 18, uni_lo, camo_hi, rng, 3)

	return img


## Vista de puntería: se mira a través de la óptica de punto rojo. El cristal
## va translúcido para no tapar al objetivo y el punto rojo queda en el centro
## de la pantalla, sustituyendo al crosshair.
static var _ads_tex: ImageTexture
static var _smg_ads_tex: ImageTexture

static func ads_texture() -> ImageTexture:
	if _ads_tex != null:
		return _ads_tex
	var img := Image.create_empty(480, 360, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var metal := Color(0.18, 0.19, 0.21, 1.0)
	var metal_hi := Color(0.34, 0.35, 0.38, 1.0)
	var metal_lo := Color(0.075, 0.08, 0.09, 1.0)
	var sleeve := Color(0.255, 0.275, 0.235, 1.0)
	var sleeve_hi := Color(0.325, 0.345, 0.30, 1.0)
	var sleeve_lo := Color(0.145, 0.165, 0.13, 1.0)
	var glove := Color(0.28, 0.24, 0.19, 1.0)
	var glove_hi := Color(0.40, 0.35, 0.28, 1.0)
	var glove_lo := Color(0.16, 0.14, 0.11, 1.0)
	var cx := 240
	var cy := 116

	# --- culata y cuerpo (abajo a la derecha, detrás de todo)
	_line(img, 336, 296, 476, 352, 62, metal_lo)
	_line(img, 344, 292, 474, 344, 40, Color(0.10, 0.11, 0.12, 1.0))
	_rect(img, 300, 232, 34, 70, metal_lo)

	# --- mangas
	_line(img, 4, 360, 152, 308, 70, sleeve)
	_line(img, 20, 362, 148, 310, 44, sleeve_lo)
	_line(img, 34, 342, 146, 306, 12, sleeve_hi)
	_line(img, 478, 360, 356, 306, 64, sleeve)
	_line(img, 470, 358, 352, 306, 40, sleeve_lo)
	_line(img, 448, 336, 350, 302, 12, sleeve_hi)

	# --- receptor bajo la óptica
	_rect(img, 150, 224, 190, 76, metal)
	_rect(img, 154, 226, 182, 3, metal_hi)
	_rect(img, 150, 282, 190, 18, Color(0.11, 0.12, 0.13, 1.0))
	_rect(img, 264, 242, 44, 14, metal_lo)          # ventana de expulsión
	_rect(img, 266, 244, 40, 4, metal_hi)
	_rect(img, 300, 230, 26, 10, metal_lo)          # manivela de carga
	_rect(img, 196, 202, 84, 24, metal_lo)          # montura
	_rect(img, 204, 200, 68, 5, metal_hi)

	# --- mano de apoyo (izquierda) y mano del gatillo (derecha)
	_ellipse(img, 168, 304, 34, 28, glove)
	_ellipse(img, 168, 298, 26, 13, glove_hi)
	for i in range(4):
		var lx: int = 146 + i * 13
		_rect(img, lx, 270, 10, 30, glove)
		_rect(img, lx, 270, 10, 3, glove_hi)
		_ellipse(img, lx + 5, 270, 5, 4, glove)
		_ellipse(img, lx + 5, 270, 4, 3, glove_hi)
		_rect(img, lx, 296, 10, 3, glove_lo)
	_line(img, 124, 330, 152, 314, 16, sleeve_lo)      # puño de la manga

	_ellipse(img, 322, 300, 34, 28, glove)
	_ellipse(img, 322, 294, 26, 13, glove_hi)
	for i in range(4):
		var rx: int = 300 + i * 13
		_rect(img, rx, 266, 10, 30, glove)
		_rect(img, rx, 266, 10, 3, glove_hi)
		_ellipse(img, rx + 5, 266, 5, 4, glove)
		_ellipse(img, rx + 5, 266, 4, 3, glove_hi)
		_rect(img, rx, 292, 10, 3, glove_lo)
	_line(img, 344, 326, 318, 310, 16, sleeve_lo)

	# --- anillo de la óptica
	_ellipse(img, cx, cy, 100, 100, metal_lo)
	_ellipse(img, cx, cy, 95, 95, metal)
	_ellipse(img, cx, cy, 91, 91, metal_hi)
	_ellipse(img, cx, cy, 87, 87, metal_lo)
	_ellipse(img, cx, cy, 82, 82, Color(0.045, 0.05, 0.06, 1.0))
	for sx in [-62, 62]:
		for sy in [-62, 62]:
			_ellipse(img, cx + sx, cy + sy, 4, 4, metal_hi)
	_rect(img, cx + 70, cy - 12, 14, 26, metal_lo)   # torreta
	_rect(img, cx + 70, cy - 12, 14, 4, metal_hi)

	# --- cristal translúcido: viñeta y reflejo tenue
	_ellipse(img, cx, cy, 78, 78, Color(0.20, 0.50, 0.64, 0.13))
	_ellipse(img, cx, cy, 68, 68, Color(0.16, 0.42, 0.56, 0.05))
	_line(img, cx - 40, cy - 30, cx - 14, cy - 44, 5, Color(1.0, 1.0, 1.0, 0.09))
	_line(img, cx - 48, cy - 12, cx - 34, cy - 24, 3, Color(1.0, 1.0, 1.0, 0.07))

	# --- punto rojo
	_ellipse(img, cx, cy, 7, 7, Color(1.0, 0.16, 0.08, 0.16))
	_ellipse(img, cx, cy, 4, 4, Color(1.0, 0.14, 0.07, 0.5))
	_ellipse(img, cx, cy, 2, 2, Color(1.0, 0.42, 0.26, 1.0))

	_ads_tex = ImageTexture.create_from_image(img)
	return _ads_tex


## Vista de puntería de la SMG: punto rojo compacto, con más cristal visible que
## la óptica del rifle. El centro sigue en (240, 116) para que coincida con el
## crosshair.
static func smg_ads_texture() -> ImageTexture:
	if _smg_ads_tex != null:
		return _smg_ads_tex
	var img := Image.create_empty(480, 360, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var metal := Color(0.17, 0.18, 0.20, 1.0)
	var metal_hi := Color(0.35, 0.36, 0.39, 1.0)
	var metal_lo := Color(0.075, 0.08, 0.09, 1.0)
	var sleeve := Color(0.255, 0.275, 0.235, 1.0)
	var sleeve_hi := Color(0.325, 0.345, 0.30, 1.0)
	var sleeve_lo := Color(0.145, 0.165, 0.13, 1.0)
	var glove := Color(0.28, 0.24, 0.19, 1.0)
	var glove_hi := Color(0.40, 0.35, 0.28, 1.0)
	var glove_lo := Color(0.16, 0.14, 0.11, 1.0)
	var cx := 240
	var cy := 116

	# --- culata plegable y cuerpo, detrás de la óptica
	_line(img, 330, 292, 472, 344, 46, metal_lo)
	_line(img, 338, 290, 468, 338, 26, Color(0.10, 0.11, 0.12, 1.0))
	_rect(img, 308, 246, 24, 62, metal_lo)

	# --- mangas
	_line(img, 34, 360, 172, 314, 62, sleeve)
	_line(img, 48, 358, 168, 316, 40, sleeve_lo)
	_line(img, 62, 340, 166, 312, 11, sleeve_hi)
	_line(img, 452, 360, 344, 316, 58, sleeve)
	_line(img, 444, 356, 342, 316, 36, sleeve_lo)
	_line(img, 424, 338, 342, 312, 11, sleeve_hi)

	# --- receptor compacto bajo la óptica
	_rect(img, 168, 236, 142, 66, metal)
	_rect(img, 172, 238, 134, 3, metal_hi)
	_rect(img, 168, 286, 142, 16, Color(0.11, 0.12, 0.13, 1.0))
	_rect(img, 258, 250, 38, 12, metal_lo)          # ventana de expulsión
	_rect(img, 260, 252, 34, 3, metal_hi)
	_rect(img, 286, 240, 22, 9, metal_lo)           # manivela

	# --- mano de apoyo (izquierda) y del gatillo (derecha)
	_ellipse(img, 190, 308, 32, 26, glove)
	_ellipse(img, 190, 302, 24, 12, glove_hi)
	for i in range(4):
		var lx: int = 170 + i * 12
		_rect(img, lx, 276, 9, 28, glove)
		_rect(img, lx, 276, 9, 3, glove_hi)
		_ellipse(img, lx + 4, 276, 4, 4, glove)
		_ellipse(img, lx + 4, 276, 3, 3, glove_hi)
		_rect(img, lx, 300, 9, 3, glove_lo)
	_line(img, 150, 332, 176, 318, 14, sleeve_lo)

	_ellipse(img, 316, 304, 32, 26, glove)
	_ellipse(img, 316, 298, 24, 12, glove_hi)
	for i in range(4):
		var rx: int = 298 + i * 12
		_rect(img, rx, 272, 9, 28, glove)
		_rect(img, rx, 272, 9, 3, glove_hi)
		_ellipse(img, rx + 4, 272, 4, 4, glove)
		_ellipse(img, rx + 4, 272, 3, 3, glove_hi)
		_rect(img, rx, 296, 9, 3, glove_lo)
	_line(img, 338, 328, 314, 312, 14, sleeve_lo)

	# --- montura de la óptica: cuello + base atornillada al receptor
	_rect(img, 218, 176, 44, 62, metal_lo)
	_rect(img, 222, 178, 36, 4, metal_hi)
	_rect(img, 202, 212, 76, 28, metal)
	_rect(img, 202, 212, 76, 3, metal_hi)
	_rect(img, 202, 236, 76, 4, metal_lo)
	_rect(img, 230, 230, 20, 9, metal_lo)
	_rect(img, 232, 231, 16, 2, metal_hi)

	# --- anillo compacto: más cristal, menos tubo
	_ellipse(img, cx, cy, 72, 72, metal_lo)
	_ellipse(img, cx, cy, 68, 68, metal)
	_ellipse(img, cx, cy, 64, 64, metal_hi)
	_ellipse(img, cx, cy, 60, 60, metal_lo)
	_ellipse(img, cx, cy, 55, 55, Color(0.045, 0.05, 0.06, 1.0))
	for sx in [-44, 44]:
		for sy in [-44, 44]:
			_ellipse(img, cx + sx, cy + sy, 3, 3, metal_hi)
	_rect(img, cx + 52, cy - 9, 11, 20, metal_lo)    # torreta
	_rect(img, cx + 52, cy - 9, 11, 3, metal_hi)

	# --- cristal y reflejo
	_ellipse(img, cx, cy, 52, 52, Color(0.20, 0.48, 0.62, 0.11))
	_ellipse(img, cx, cy, 42, 42, Color(0.16, 0.40, 0.54, 0.045))
	_line(img, cx - 30, cy - 20, cx - 8, cy - 32, 4, Color(1.0, 1.0, 1.0, 0.08))

	# --- punto rojo con halo
	_ellipse(img, cx, cy, 6, 6, Color(1.0, 0.16, 0.08, 0.14))
	_ellipse(img, cx, cy, 3, 3, Color(1.0, 0.14, 0.07, 0.5))
	_ellipse(img, cx, cy, 2, 2, Color(1.0, 0.42, 0.26, 1.0))

	_smg_ads_tex = ImageTexture.create_from_image(img)
	return _smg_ads_tex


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




## Manchas de camuflaje: rectángulos pequeños dentro de una región.
## Colores opacos (no alpha) para que el sprite no se vuelva translúcido.
static func _camo(img: Image, x: int, y: int, w: int, h: int, a: Color, b: Color,
		rng: RandomNumberGenerator, count: int) -> void:
	for i in range(count):
		var bw := rng.randi_range(2, 5)
		var bh := rng.randi_range(2, 3)
		var bx := rng.randi_range(x, maxi(x, x + w - bw))
		var by := rng.randi_range(y, maxi(y, y + h - bh))
		_rect(img, bx, by, bw, bh, a if i % 2 == 0 else b)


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