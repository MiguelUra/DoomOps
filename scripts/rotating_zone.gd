extends Node3D
## Un objetivo activo por vez, compartido por el HUD y los bots del duelo.

const DURATION := 42.0
const SCORE_LIMIT := 90
const RADIUS := 6.0
const COLORS := [Color("#75e4de"), Color("#ff9a7e")]
const NEUTRAL := Color("#ffd083")
var locations: Array[Marker3D] = []
var index := 0
var remaining := DURATION
var controlling_team := -1
var contested := false
var credit := 0.0
var ring_material: StandardMaterial3D
var marker: Label3D


func _ready() -> void:
	var circle := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = RADIUS - 0.13
	mesh.outer_radius = RADIUS
	mesh.rings = 32
	mesh.ring_segments = 5
	circle.mesh = mesh
	circle.position.y = -0.15
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_material = StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	circle.material_override = ring_material
	add_child(circle)

	marker = Label3D.new()
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 56
	marker.outline_size = 12
	marker.pixel_size = 0.008
	marker.position.y = 2.9
	add_child(marker)
	_set_zone(0)


func _set_zone(next: int) -> void:
	index = next
	remaining = DURATION
	controlling_team = -1
	contested = false
	credit = 0.0
	global_position = locations[index].global_position
	marker.text = "◆  " + _location_name().to_upper()
	_refresh_color()


func contains(point: Vector3) -> bool:
	var offset := point - global_position
	return absf(offset.y) < 2.6 and Vector2(offset.x, offset.z).length_squared() <= RADIUS * RADIUS


func advance(delta: float, members: Array, points: Array[int]) -> void:
	remaining -= delta
	if remaining <= 0.0:
		_set_zone((index + 1) % locations.size())
		return

	var occupied := [false, false]
	for member in members:
		if is_instance_valid(member.unit) and member.unit.alive and contains(member.unit.global_position):
			occupied[member.team] = true
	var next_owner := -1
	if occupied[0] != occupied[1]:
		next_owner = 0 if occupied[0] else 1
	var next_contested: bool = occupied[0] and occupied[1]
	if next_owner != controlling_team or next_contested != contested:
		controlling_team = next_owner
		contested = next_contested
		credit = 0.0
		_refresh_color()
	if controlling_team >= 0:
		credit += delta
		var gain := int(credit)
		points[controlling_team] = mini(points[controlling_team] + gain, SCORE_LIMIT)
		credit -= gain


func _refresh_color() -> void:
	var tint: Color = COLORS[controlling_team] if controlling_team >= 0 else NEUTRAL
	ring_material.albedo_color = tint
	marker.modulate = tint


func status(camera: Camera3D) -> String:
	var control: String = "En disputa" if contested else ("Libre" if controlling_team < 0 else ["Alfa", "Bravo"][controlling_team])
	var summary := "%s  ·  %s  ·  %d s" % [_location_name(), control, ceili(remaining)]
	var offset := global_position - camera.global_position
	offset.y = 0.0
	if offset.length_squared() > RADIUS * RADIUS:
		var forward := -camera.global_basis.z
		forward.y = 0.0
		var angle := atan2(offset.dot(camera.global_basis.x), offset.dot(forward.normalized()))
		var arrow: String = ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"][posmod(roundi(angle / (PI / 4.0)), 8)]
		summary += "  ·  %s %d m" % [arrow, roundi(offset.length())]
	return summary


func _location_name() -> String:
	var location := locations[index]
	return str(location.get_meta("nombre", str(location.name).capitalize()))
