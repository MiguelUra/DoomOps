extends RefCounted

const CONTACT := preload("res://shaders/contact_shadow.gdshader")
# El horneado proyecta la sombra en +X/+Z. La luz viene del lado opuesto.
const SUN_DIRECTION := Vector3(-0.74, 1.0, -0.48)
const SUN_DIRECTION_XZ := Vector2(-0.84, -0.54)
const GROUND_SHADOW_AREAS := {
	"base": Vector4(-16, -35, 67, 48),
	"pueblo": Vector4(-34, -38, 68, 76),
	"colonial": Vector4(-45, -53, 90, 106),
}
static var contact_mesh: PlaneMesh
static var contact_material: ShaderMaterial


static func shadow_mask(map_id: String) -> Texture2D:
	if not GROUND_SHADOW_AREAS.has(map_id) or OS.get_cmdline_user_args().has("--no-shadows"):
		return null
	return load("res://scenes/%s_ground_shadows.res" % map_id) as Texture2D


static func apply(level: Node3D, map_id: String, first_person_layers: int) -> void:
	for light: Light3D in level.find_children("*", "Light3D", true, false):
		light.layers |= first_person_layers
	var outdoors := map_id in ["pueblo", "colonial"]
	if outdoors:
		var sunlight := DirectionalLight3D.new()
		sunlight.name = "SolPrimeraPersona"
		sunlight.layers = first_person_layers
		sunlight.light_cull_mask = first_person_layers
		sunlight.light_color = Color("#fff2dc")
		sunlight.light_energy = 0.23
		level.add_child(sunlight)
		sunlight.look_at_from_position(SUN_DIRECTION, Vector3.ZERO)
	if not GROUND_SHADOW_AREAS.has(map_id):
		return
	var mask := shadow_mask(map_id)
	var area: Vector4 = GROUND_SHADOW_AREAS[map_id]
	var copies := {}
	for item in level.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		var original := mesh.material_override as ShaderMaterial
		if original == null or original.shader.resource_path != "res://shaders/flat_level.gdshader":
			continue
		if not copies.has(original):
			var material := original.duplicate() as ShaderMaterial
			material.set_shader_parameter("ground_shadow_mask", mask)
			material.set_shader_parameter("ground_shadow_area", area)
			var strength := 0.35 if outdoors else 0.23
			material.set_shader_parameter("ground_shadow_strength", strength if mask else 0.0)
			material.set_shader_parameter("light_direction_xz", SUN_DIRECTION_XZ)
			copies[original] = material
		mesh.material_override = copies[original]


static func contact(actor: Node3D) -> void:
	if OS.get_cmdline_user_args().has("--no-shadows"):
		return
	if contact_mesh == null:
		contact_mesh = PlaneMesh.new()
		contact_mesh.size = Vector2(1.65, 1.26)
		contact_material = ShaderMaterial.new()
		contact_material.shader = CONTACT
	var shadow := MeshInstance3D.new()
	shadow.name = "SombraContacto"
	shadow.mesh = contact_mesh
	shadow.material_override = contact_material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position = Vector3(0, 0.022, 0)
	actor.add_child(shadow)
