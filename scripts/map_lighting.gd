extends RefCounted

const CONTACT := preload("res://shaders/contact_shadow.gdshader")
static var contact_mesh: PlaneMesh
static var contact_material: ShaderMaterial


static func apply(level: Node3D, outdoors: bool) -> void:
	if OS.get_cmdline_user_args().has("--no-shadows"):
		return
	var mask := load("res://scenes/%s_ground_shadows.res" % ("pueblo" if outdoors else "base")) as Texture2D
	var area := Vector4(-34, -38, 68, 76) if outdoors else Vector4(-16, -35, 67, 48)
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
			material.set_shader_parameter("ground_shadow_strength", 0.35 if outdoors else 0.23)
			if outdoors:
				material.set_shader_parameter("light_direction_xz", Vector2(-0.84, -0.54))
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
