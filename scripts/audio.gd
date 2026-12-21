extends Node
## Audio 100% procedural (sin assets). Sintetiza cada efecto al arrancar y los
## reproduce desde pools de reproductores 2D (interfaz/jugador) y 3D (mundo).

const RATE := 22050
const POOL_2D := 8
const POOL_3D := 14

var streams := {}

var _p2d: Array[AudioStreamPlayer] = []
var _p3d: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--dedicated-manifest="):
			return
	_rng.seed = 90210

	streams["shot"] = _gen_shot()
	streams["shot_far"] = _gen_shot_far()
	streams["hit"] = _gen_hit()
	streams["headshot"] = _gen_headshot()
	streams["empty"] = _gen_click(0.10, 1400.0)
	streams["reload_out"] = _gen_click(0.12, 900.0)
	# clics de la animación: liberar cargador, encajarlo y montar el cerrojo
	streams["mag_out"] = _gen_click(0.09, 520.0)
	streams["mag_in"] = _gen_click(0.11, 760.0)
	streams["bolt"] = _gen_click(0.13, 1150.0)
	streams["hurt"] = _gen_hurt()
	streams["enemy_shot"] = _gen_enemy_shot()
	streams["enemy_die"] = _gen_enemy_die()
	streams["runner"] = _gen_runner()
	streams["step"] = _gen_step()
	streams["pickup"] = _gen_pickup()
	streams["pistol_shot"] = _gen_shot(1.52, 36.0, 0.58)
	streams["shotgun_shot"] = _gen_shot(0.78, 16.0, 1.05)
	streams["sniper_shot"] = _gen_shot(0.63, 14.0, 1.1)
	streams["frag"] = _gen_shot(0.45, 9.0, 1.12)
	streams["stun"] = _gen_click(0.18, 1800.0)
	streams["knife_swing"] = _wav(func(t: float) -> float:
		var wave := sin(PI * t / 0.19)
		return _rng.randf_range(-1.0, 1.0) * wave * wave * 0.25,
		0.19)
	streams["suppressed_shot"] = _gen_suppressed_shot()

	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_p2d.append(p)

	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		p.max_distance = 55.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_p3d.append(p)


# ---------------------------------------------------------------- API

func play(sound: String, volume_db := -4.0, pitch := 1.0) -> void:
	if not streams.has(sound):
		return
	var p := _free_2d()
	if p == null:
		return
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_at(sound: String, pos: Vector3, volume_db := -6.0, pitch := 1.0) -> void:
	if not streams.has(sound):
		return
	var p := _free_3d()
	if p == null:
		return
	p.stream = streams[sound]
	p.global_position = pos
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _free_2d() -> AudioStreamPlayer:
	for p in _p2d:
		if not p.playing:
			return p
	return _p2d[0]


func _free_3d() -> AudioStreamPlayer3D:
	for p in _p3d:
		if not p.playing:
			return p
	return _p3d[0]


# ---------------------------------------------------------------- síntesis

func _wav(build: Callable, seconds: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in count:
		buf[i] = build.call(float(i) / float(RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	return s


func _gen_shot(tone := 1.0, decay := 26.0, weight := 0.8) -> AudioStreamWAV:
	var state := { "lp": 0.0 }
	var cb := func(t: float) -> float:
		var env: float = exp(-t * decay)
		var crack: float = exp(-t * 220.0)
		var n := _rng.randf_range(-1.0, 1.0)
		state.lp = lerpf(state.lp, n, 0.55)
		var f: float = lerpf(170.0, 52.0, minf(t / 0.16, 1.0))
		var body: float = sin(TAU * f * t * tone)
		return tanh((state.lp * env * 0.9 + body * env * weight + n * crack * 0.7) * 2.2)
	return _wav(cb, 0.30)


func _gen_shot_far() -> AudioStreamWAV:
	var state := { "lp": 0.0 }
	var cb := func(t: float) -> float:
		var env: float = exp(-t * 14.0)
		state.lp = lerpf(state.lp, _rng.randf_range(-1.0, 1.0), 0.12)
		return tanh((state.lp * env + sin(TAU * 90.0 * t) * env * 0.35) * 1.6)
	return _wav(cb, 0.55)


func _gen_suppressed_shot() -> AudioStreamWAV:
	var state := {"noise": 0.0}
	return _wav(func(t: float) -> float:
		state.noise = lerpf(state.noise, _rng.randf_range(-1.0, 1.0), 0.24)
		var body := sin(TAU * 130.0 * t) * exp(-t * 54.0) * 0.48
		var click := sin(TAU * 860.0 * t) * exp(-t * 190.0) * 0.20
		return tanh(body + click + state.noise * exp(-t * 75.0) * 0.50), 0.17)


func _gen_hit() -> AudioStreamWAV:
	var cb := func(t: float) -> float:
		var env: float = exp(-t * 55.0)
		return (sin(TAU * 1150.0 * t) * 0.6 + sin(TAU * 1720.0 * t) * 0.4) * env
	return _wav(cb, 0.09)


func _gen_headshot() -> AudioStreamWAV:
	var cb := func(t: float) -> float:
		var env: float = exp(-t * 40.0)
		var v: float = sin(TAU * 1900.0 * t) * 0.55 + sin(TAU * 2500.0 * t) * 0.45
		var ping: float = sin(TAU * 1300.0 * t) * exp(-t * 12.0) * 0.4
		return (v * env + ping) * 0.8
	return _wav(cb, 0.18)


func _gen_click(seconds: float, freq: float) -> AudioStreamWAV:
	var state := { "lp": 0.0 }
	var cb := func(t: float) -> float:
		var env: float = exp(-t * (60.0 / seconds))
		state.lp = lerpf(state.lp, _rng.randf_range(-1.0, 1.0), 0.5)
		return (state.lp * 0.6 + sin(TAU * freq * t) * 0.35) * env
	return _wav(cb, seconds)


func _gen_hurt() -> AudioStreamWAV:
	var state := { "lp": 0.0 }
	var cb := func(t: float) -> float:
		var env: float = exp(-t * 16.0)
		state.lp = lerpf(state.lp, _rng.randf_range(-1.0, 1.0), 0.2)
		return (sin(TAU * 95.0 * t) * 0.7 + state.lp * 0.5) * env
	return _wav(cb, 0.35)


func _gen_enemy_shot() -> AudioStreamWAV:
	var state := { "lp": 0.0 }
	var cb := func(t: float) -> float:
		# Carabina: chasquido seco y cuerpo grave muy corto (sin el aullido
		# descendente que sonaba a criatura).
		var crack: float = exp(-t * 260.0)
		var env: float = exp(-t * 42.0)
		var n := _rng.randf_range(-1.0, 1.0)
		state.lp = lerpf(state.lp, n, 0.6)
		var f: float = lerpf(210.0, 95.0, minf(t / 0.05, 1.0))
		var body: float = sin(TAU * f * t) * exp(-t * 70.0)
		return tanh((state.lp * env * 0.75 + body * 0.5 + n * crack * 0.9) * 1.9)
	return _wav(cb, 0.18)


func _gen_enemy_die() -> AudioStreamWAV:
	var state := { "lp": 0.0 }
	var cb := func(t: float) -> float:
		# Quejido humano: fundamental que cae, armónicos y aire. Al final,
		# el golpe sordo del cuerpo contra el suelo.
		var f0: float = lerpf(158.0, 88.0, minf(t / 0.34, 1.0))
		var env: float = minf(t / 0.02, 1.0) * exp(-t * 6.5)
		var voice: float = sin(TAU * f0 * t) * 0.55
		voice += sin(TAU * f0 * 2.0 * t) * 0.22
		voice += sin(TAU * f0 * 3.0 * t) * 0.10
		state.lp = lerpf(state.lp, _rng.randf_range(-1.0, 1.0), 0.22)
		var thud_t: float = maxf(t - 0.30, 0.0)
		var thud: float = sin(TAU * 62.0 * thud_t) * exp(-thud_t * 22.0)
		if t < 0.30:
			thud = 0.0
		return tanh((voice * env + state.lp * env * 0.30 + thud * 0.7) * 1.4)
	return _wav(cb, 0.55)


func _gen_runner() -> AudioStreamWAV:
	var cb := func(t: float) -> float:
		var envelope := minf(t * 60.0, 1.0) * exp(-t * 8.0)
		var phase := TAU * (158.0 * t - 145.0 * t * t)
		return tanh(sin(phase) + sin(phase * 2.7) * 0.4) * envelope * 0.65
	return _wav(cb, 0.28)


func _gen_step() -> AudioStreamWAV:
	var state := { "lp": 0.0 }
	var cb := func(t: float) -> float:
		var env: float = exp(-t * 75.0)
		state.lp = lerpf(state.lp, _rng.randf_range(-1.0, 1.0), 0.35)
		return state.lp * env * 0.7
	return _wav(cb, 0.07)


func _gen_pickup() -> AudioStreamWAV:
	var cb := func(t: float) -> float:
		var env: float = exp(-t * 22.0)
		return (sin(TAU * 880.0 * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.5) * env
	return _wav(cb, 0.20)
