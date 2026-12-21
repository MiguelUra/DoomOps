"""Exporta las curvas de una escena de recarga de Blender para Godot.

blender -b art_source/escopeta/escopeta_recarga.blend --python art_source/exportar_recarga.py
"""

from math import asin, atan2
from pathlib import Path

import bpy
from mathutils import Matrix


TO_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
TO_GODOT = TO_BLENDER.transposed()


def sample(obj, rest):
    position = TO_GODOT @ (obj.location - rest)
    rotation = TO_GODOT @ obj.rotation_quaternion.normalized().to_matrix() @ TO_BLENDER
    # Basis.from_euler en Godot usa el orden YXZ.
    angles = (asin(max(-1, min(1, -rotation[1][2]))),
              atan2(rotation[0][2], rotation[2][2]),
              atan2(rotation[1][0], rotation[1][1]))
    return position, angles


def export():
    scene = bpy.context.scene
    source = Path(bpy.data.filepath).resolve()
    project = source.parents[2]
    piece = bpy.data.objects.get("Cartucho") or bpy.data.objects["Cargador"]
    parts = {"ARM": bpy.data.objects["Pose de recarga"], "MAG": piece}
    bolt = bpy.data.objects["PiezaMovil"]
    if bolt.animation_data and bolt.animation_data.action:
        parts["BOLT"] = bolt

    previous_frame = scene.frame_current
    scene.frame_set(scene.frame_start)
    rest = {label: obj.location.copy() for label, obj in parts.items()}
    tracks = {label + suffix: [] for label in parts for suffix in ("_SHIFT", "_TURN")}
    for frame in range(scene.frame_start, scene.frame_end + 1):
        scene.frame_set(frame)
        for label, obj in parts.items():
            position, angles = sample(obj, rest[label])
            tracks[label + "_SHIFT"].append(position)
            tracks[label + "_TURN"].append(angles)
    scene.frame_set(previous_frame)

    lines = [f"# Exportado de {source.relative_to(project).as_posix()}. Editar en Blender."]
    for label, track in tracks.items():
        lines.append(f"const {label} := [")
        for value in track:
            lines.append("\tVector3(" + ", ".join(f"{axis:.6f}" for axis in value) + "),")
        lines.extend(("]", ""))
    weapon = source.stem.removesuffix("_recarga")
    (project / "assets" / "weapons" / f"{weapon}_reload_motion.gd").write_text(
        "\n".join(lines), encoding="utf-8"
    )


if __name__ == "__main__":
    export()
