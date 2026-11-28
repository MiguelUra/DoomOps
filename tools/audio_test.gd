extends SceneTree
## Valida la síntesis procedural: cada sonido debe existir, tener muestras y
## un pico razonable (ni silencio ni clipping duro).

func _initialize() -> void:
	var A := load("res://scripts/audio.gd")
	var node: Node = A.new()
	root.add_child(node)
	if node.streams.is_empty():
		node._ready()

	var names := ["shot", "shot_far", "hit", "headshot", "empty", "reload_out",
		"mag_out", "mag_in", "bolt", "hurt", "enemy_shot", "enemy_die",
		"runner", "step", "pickup", "pistol_shot", "shotgun_shot"]
	var bad := 0
	for n in names:
		var s = node.streams.get(n)
		if s == null:
			print("[FAIL] falta ", n)
			bad += 1
			continue
		var data: PackedByteArray = s.data
		var count := data.size() / 2
		var peak := 0
		var rms := 0.0
		for i in range(0, count, maxi(1, count / 4000)):
			var v := absi(data.decode_s16(i * 2))
			peak = maxi(peak, v)
			rms += float(v) * float(v)
		rms = sqrt(rms / float(maxi(1, count / maxi(1, count / 4000))))
		var secs := float(count) / float(s.mix_rate)
		var flag := ""
		if peak < 200:
			flag = "  <-- MUY BAJO"
			bad += 1
		elif peak >= 32700:
			flag = "  <-- clipping"
		print("%-11s %5.2fs  peak=%5d  rms=%7.0f%s" % [n, secs, peak, rms, flag])

	print("[audio] streams=", node.streams.size(), " bad=", bad)
	quit()
