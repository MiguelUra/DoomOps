extends Node3D
## Un solo par de brazos rígidos, animado por clips o por los contactos del arma.
const MODEL := preload("res://assets/first_person/m4_arms.glb")
var animation: AnimationPlayer
var skeleton: Skeleton3D
var left_bone: int
var right_bone: int

func _ready() -> void:
	var asset := MODEL.instantiate()
	add_child(asset)
	for mesh: MeshInstance3D in asset.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 2
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton = asset.find_children("*", "Skeleton3D", true, false)[0]
	left_bone = skeleton.find_bone("Brazo.L")
	right_bone = skeleton.find_bone("Brazo.R")
	animation = asset.get_node("AnimationPlayer")
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func sample(model: Node3D, clip: StringName, phase: float) -> void:
	_attach_to(model)
	if not animation.is_playing() or animation.assigned_animation != clip:
		animation.play(clip)
		animation.advance(0.0)
	animation.seek(clampf(phase, 0, 1) * animation.current_animation_length, true)


func sample_contacts(model: Node3D, left: Vector3, left_elbow: Vector3,
		right: Vector3, right_elbow: Vector3) -> void:
	_attach_to(model)
	if animation.is_playing():
		animation.stop(true)
	_pose_contact(left_bone, left, left_elbow)
	_pose_contact(right_bone, right, right_elbow)


func _pose_contact(bone: int, wrist: Vector3, elbow: Vector3) -> void:
	# El eje Y del hueso importado recorre el antebrazo desde la muñeca.
	var forearm := (elbow - wrist).normalized()
	var side := forearm.cross(Vector3.UP).normalized()
	var orientation := Basis(side, forearm, side.cross(forearm))
	skeleton.set_bone_pose_position(bone, wrist)
	skeleton.set_bone_pose_rotation(bone, orientation.get_rotation_quaternion())
	skeleton.set_bone_pose_scale(bone, Vector3.ONE)


func _attach_to(model: Node3D) -> void:
	if get_parent() != model:
		reparent(model, false)
		transform = Transform3D.IDENTITY
