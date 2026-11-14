extends SceneTree
## Comprueba la elección de host por mejor peor RTT sin abrir sockets.

const NetScript := preload("res://scripts/net.gd")


func _initialize() -> void:
	var fail := 0

	# 1 y 2 se ven bien; 3 está lejos de los dos → gana 1 (peor caso 30 ms)
	var m := {
		1: { 2: 20, 3: 30 },
		2: { 1: 20, 3: 120 },
		3: { 1: 30, 2: 120 },
	}
	fail += _check("peor-caso", NetScript.pick_host(m), 1)

	# empate: se decide por id para que todos los peers coincidan
	fail += _check("empate-id", NetScript.pick_host({ 2: { 3: 120 }, 3: { 2: 120 } }), 2)

	# el host actual se queda si no hay una mejora clara
	fail += _check("actual-gana", NetScript.pick_host(m, 1), 1)
	fail += _check("actual-margen", NetScript.pick_host(m, 3, 200), 3)

	# sin margen suficiente, migra al mejor
	fail += _check("migra", NetScript.pick_host(m, 3, 15), 1)

	# matriz asimétrica: 2 tiene un enlace horrible, no debe ganar
	var a := {
		1: { 2: 90, 3: 10 },
		2: { 1: 90, 3: 200 },
		3: { 1: 10, 2: 200 },
	}
	fail += _check("asimetrica", NetScript.pick_host(a), 1)

	# 4 peers con un nodo central bueno
	var q := {
		1: { 2: 15, 3: 18, 4: 22 },
		2: { 1: 15, 3: 60, 4: 70 },
		3: { 1: 18, 2: 60, 4: 65 },
		4: { 1: 22, 2: 70, 3: 65 },
	}
	fail += _check("cuatro", NetScript.pick_host(q), 1)

	print("[election] fallos=%d" % fail)
	quit(1 if fail > 0 else 0)


func _check(name: String, got: int, want: int) -> int:
	if got == want:
		print("[election] ok   %-14s -> J%d" % [name, got])
		return 0
	print("[election] MAL  %-14s -> J%d (esperaba J%d)" % [name, got, want])
	return 1