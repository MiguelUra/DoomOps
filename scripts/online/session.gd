extends Node
## Identidad de invitado y asignación que sobrevive al cambio de escena.

const SAVE_PATH := "user://online.cfg"
var endpoint := ""
var assignment: Dictionary = {}
var notice := ""
var tokens := ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tokens.load(SAVE_PATH)
	endpoint = str(tokens.get_value("online", "endpoint", ""))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--online-api="):
			endpoint = arg.trim_prefix("--online-api=")


func set_endpoint(address: String) -> bool:
	var clean := address.strip_edges().trim_suffix("/")
	var local := RegEx.new()
	local.compile("^http://(localhost|127[.]0[.]0[.]1)(:[0-9]+)?$")
	if not clean.begins_with("https://") and local.search(clean) == null:
		return false
	endpoint = clean
	tokens.set_value("online", "endpoint", endpoint)
	tokens.save(SAVE_PATH)
	return true


func login() -> Dictionary:
	var result := await request("/session")
	if result.has("token"):
		tokens.set_value("tokens", endpoint, result.token)
		tokens.save(SAVE_PATH)
	return result


func reset_identity() -> void:
	if tokens.has_section_key("tokens", endpoint):
		tokens.erase_section_key("tokens", endpoint)
		tokens.save(SAVE_PATH)


func request(route: String, value := {}, read_only := false) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 4.0
	http.max_redirects = 0
	http.body_size_limit = 16384
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json"])
	var token := str(tokens.get_value("tokens", endpoint, ""))
	if not token.is_empty() and not read_only:
		headers.append("Authorization: Bearer " + token)
	var method := HTTPClient.METHOD_GET if read_only else HTTPClient.METHOD_POST
	var body := "" if read_only else JSON.stringify(value)
	if http.request(endpoint + "/v1" + route, headers, method, body) != OK:
		http.queue_free()
		return {"error": "Revisa la dirección del servidor."}
	var reply: Array = await http.request_completed
	http.queue_free()
	if reply[0] != HTTPRequest.RESULT_SUCCESS:
		return {"error": "No se pudo contactar al servidor de salas."}
	var decoded: Variant = JSON.parse_string(reply[3].get_string_from_utf8())
	if decoded is Dictionary:
		return decoded
	return {"error": "El servidor de salas devolvió una respuesta inválida."}


func measure_connection(host: String, port: int) -> Dictionary:
	var socket := PacketPeerUDP.new()
	if socket.connect_to_host(host, port) != OK:
		return {"error": "No se pudo abrir la sonda UDP."}
	var samples: Array[int] = []
	for _sample in 5:
		var probe := "DOOMOPS1".to_ascii_buffer()
		probe.append_array(Crypto.new().generate_random_bytes(8))
		var sent := Time.get_ticks_msec()
		if socket.put_packet(probe) != OK:
			continue
		while Time.get_ticks_msec() - sent < 400:
			await get_tree().process_frame
			var match_found := false
			while socket.get_available_packet_count() > 0:
				if socket.get_packet() == probe:
					samples.append(Time.get_ticks_msec() - sent)
					match_found = true
					break
			if match_found:
				break
		await get_tree().create_timer(0.06).timeout
	socket.close()
	if samples.size() < 3:
		return {"error": "La sonda UDP no respondió lo suficiente. Comprueba la conexión."}
	samples.sort()
	return {"ping": samples[samples.size() / 2], "jitter": samples.back() - samples.front(),
		"loss": (5 - samples.size()) * 20}


func leave_match(message: String) -> void:
	if assignment.is_empty():
		return
	assignment.clear()
	notice = message
	Net.leave()
	request("/leave")
	get_tree().call_deferred("reload_current_scene")
