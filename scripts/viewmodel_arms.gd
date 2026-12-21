extends Node3D
## Un solo par de brazos rígidos con clips importados desde Blender.
const MODEL := preload("res://assets/first_person/m4_arms.glb")
var animation: AnimationPlayer
var skeleton: Skeleton3D

func _ready() -> void:
	var asset := MODEL.instantiate()
	add_child(asset)
	for mesh: MeshInstance3D in asset.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 2
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton = asset.find_children("*", "Skeleton3D", true, false)[0]
	animation = asset.get_node("AnimationPlayer")
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func sample(model: Node3D, clip: StringName, phase: float) -> void:
	if get_parent() != model:
		reparent(model, false)
		transform = Transform3D.IDENTITY
	if animation.assigned_animation != clip:
		animation.play(clip)
		animation.advance(0.0)
	animation.seek(clampf(phase, 0, 1) * animation.current_animation_length, true)
