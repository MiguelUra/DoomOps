"""Exporta las curvas de m4a1_recarga.blend para Godot.

    blender -b art_source/m4a1/m4a1_recarga.blend --python art_source/m4a1/exportar_recarga.py
"""

from pathlib import Path

import bpy
from mathutils import Matrix


scene = bpy.context.scene
receiver = bpy.data.objects["Pose de recarga"]
magazine = bpy.data.objects["Cargador"]
to_blender = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
to_godot = to_blender.transposed()


def sample(obj, rest_position):
    position = to_godot @ (obj.location - rest_position)
    rotation = to_godot @ obj.rotation_quaternion.normalized().to_matrix() @ to_blender
    return position, rotation.to_euler("YXZ")


def export():
    previous_frame = scene.frame_current
    scene.frame_set(scene.frame_start)
    receiver_rest = receiver.location.copy()
    magazine_rest = magazine.location.copy()
    tracks = {name: [] for name in ("ARM_SHIFT", "ARM_TURN", "MAG_SHIFT", "MAG_TURN")}
    for frame in range(scene.frame_start, scene.frame_end + 1):
        scene.frame_set(frame)
        values = (*sample(receiver, receiver_rest), *sample(magazine, magazine_rest))
        for track, value in zip(tracks.values(), values):
            track.append("Vector3(" + ", ".join(f"{x:.6f}" for x in value) + ")")
    scene.frame_set(previous_frame)

    lines = ["# Exportado de art_source/m4a1/m4a1_recarga.blend. Editar las curvas en Blender."]
    for name, track in tracks.items():
        lines.extend([f"const {name} := [", *["\t" + key + "," for key in track], "]", ""])
    project_root = Path(bpy.data.filepath).resolve().parents[2]
    destination = project_root / "assets" / "weapons" / "m4a1_reload_motion.gd"
    destination.write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    export()
