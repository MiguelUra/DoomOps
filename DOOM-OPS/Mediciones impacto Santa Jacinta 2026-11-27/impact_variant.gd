extends "res://scripts/weapon.gd"

var variant: String
var impacts := 0
var particles := 0
var marks := 0

func _spawn_impact(pos: Vector3, normal: Vector3, mark_surface: bool) -> void:
	if normal.length_squared() < 0.1:
		return
	impacts += 1
	var include_mark := mark_surface and variant != "particles"
	if include_mark:
		marks += 1
	super._spawn_impact(pos, normal, include_mark)

func _sparks(pos: Vector3, normal: Vector3) -> void:
	if variant != "mark":
		particles += 1
		super._sparks(pos, normal)
