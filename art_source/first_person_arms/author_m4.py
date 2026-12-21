"""Build the editable arms and the initial M4 actions in Blender 5.3.

Run with Blender in background mode using --factory-startup --python.
The saved blend is the art source. Export its actions together as a GLB.
"""

from math import cos, pi, sin
from pathlib import Path
from random import Random
import json
import re

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector


HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
TO_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
FRAME_COUNT = 60
GLOVE_PROFILE = (
    (1, .78), (.78, 1), (-.78, 1), (-1, .78),
    (-1, -.78), (-.78, -1), (.78, -1), (1, -.78),
)
HANDS = {
    "L": (Vector((-.044, -.063, -.467)), Vector((-.24, -.28, .03)), .365),
    "R": (Vector((.034, -.110, .034)), Vector((.17, -.30, .26)), .270),
}


def material(name, color, roughness, weave=0):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    result.diffuse_color = (*color, 1)
    shader = next(node for node in result.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    if weave:
        size = 128
        grain = Random(1705)
        texture = bpy.data.images.new(name + " tejido", size, size)
        pixels = []
        for row in range(size):
            for column in range(size):
                rib = (1 if row % 4 < 2 else -1) * (.50 if column % 4 < 2 else -.35)
                mottling = .16 * sin(column * .29 + row * .07) * cos(row * .31)
                value = 1 + weave * (rib + mottling + grain.uniform(-.38, .38))
                # Blender's generated color image stores the encoded sRGB values.
                pixels.extend((*(min(1, channel * value) ** (1 / 2.2) for channel in color), 1))
        texture.pixels.foreach_set(pixels)
        texture.pack()
        image_node = result.node_tree.nodes.new("ShaderNodeTexImage")
        image_node.image = texture
        result.node_tree.links.new(image_node.outputs["Color"], shader.inputs["Base Color"])
    return result


def bone_matrix(position, direction):
    orientation = (TO_BLENDER @ direction).to_track_quat("Y", "Z")
    return Matrix.Translation(TO_BLENDER @ position) @ orientation.to_matrix().to_4x4()


def add_bone(armature, name, origin, end, parent=None):
    bone = armature.edit_bones.new(name)
    bone.head = TO_BLENDER @ origin
    bone.tail = TO_BLENDER @ end
    if parent:
        bone.parent = parent
    return bone


def skin_mesh(name, sections, profile, arm, materials, face_materials):
    """Make a capped, weighted mesh from successive cross-sections."""
    sides = len(profile)
    points, groups = [], []
    for center, axis_a, axis_b, weights in sections:
        for width, depth in profile:
            points.append(TO_BLENDER @ (center + width * axis_a + depth * axis_b))
            groups.append(weights)
    faces = [tuple(reversed(range(sides)))]
    for ring in range(len(sections) - 1):
        start = ring * sides
        for side in range(sides):
            nxt = (side + 1) % sides
            faces.append((start + side, start + nxt, start + nxt + sides, start + side + sides))
    faces.append(tuple(range(len(points) - sides, len(points))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = arm
    for item in materials:
        mesh.materials.append(item)
    uv = mesh.uv_layers.new(name="UVMap")
    for face in mesh.polygons:
        face.use_smooth = profile != GLOVE_PROFILE and len(face.vertices) == 4
        face.material_index = face_materials(face.index)
        # A longitudinal unwrap with a seam along the tube.
        indices = [mesh.loops[loop].vertex_index % sides for loop in face.loop_indices]
        for loop in face.loop_indices:
            vertex = mesh.loops[loop].vertex_index
            side = vertex % sides
            if len(face.vertices) == 4:
                if side == 0 and sides - 1 in indices:
                    side = sides
                uv.data[loop].uv = (side / sides, .72 * (vertex // sides) / (len(sections) - 1))
            else:
                angle = side * 2 * pi / sides
                center = .25 if vertex < sides else .75
                uv.data[loop].uv = (center + .108 * cos(angle), .86 + .108 * sin(angle))
    vertex_groups = {}
    for index, weights in enumerate(groups):
        for bone, weight in weights.items():
            if bone not in vertex_groups:
                vertex_groups[bone] = obj.vertex_groups.new(name=bone)
            vertex_groups[bone].add([index], weight, "REPLACE")
    deform = obj.modifiers.new("Deformacion", "ARMATURE")
    deform.object = arm
    caps = obj.modifiers.new("Triangulacion de tapas", "TRIANGULATE")
    caps.min_vertices = 5


def arm_material(face):
    # The glove, cuff and sleeve share one continuous surface.
    if face == 0:
        return 0
    ring, side = divmod(face - 1, len(GLOVE_PROFILE))
    if ring >= 5:
        return 3
    if ring == 4:
        return 1
    return 2 if side == 5 and ring in (1, 2) else 0


def build():
    scene = bpy.context.scene
    scene.render.fps = 30
    scene.frame_start, scene.frame_end = 0, FRAME_COUNT
    scene.unit_settings.system = "METRIC"

    canvas = material("Lona oliva", (.048, .066, .035), .91, .60)
    cuff = material("Punera carbon", (.030, .037, .033), .87)
    seams = material("Cinta de refuerzo", (.108, .114, .078), .83)
    glove = material("Guante grafito", (.036, .044, .039), .80, .40)
    armature = bpy.data.armatures.new("Esqueleto de brazos")
    arm = bpy.data.objects.new("Brazos", armature)
    bpy.context.collection.objects.link(arm)
    arm.show_in_front = True
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for side, (_, _, length) in HANDS.items():
        origin = Vector((-.21 if side == "L" else .21, 0, 0))
        add_bone(armature, f"Brazo.{side}", origin, origin + Vector((0, 0, length)))
    bpy.ops.object.mode_set(mode="OBJECT")

    for side, (_, _, length) in HANDS.items():
        origin = Vector((-.21 if side == "L" else .21, 0, 0))
        sections = []
        for z, width, depth in (
            (length + .16, .053, .050), (length, .052, .049),
            (.20, .050, .047), (.095, .049, .046),
            (.075, .050, .047), (.064, .049, .046),
            (-.025, .048, .045), (-.031, .044, .041),
        ):
            sections.append((origin + Vector((0, 0, z)), Vector((width, 0, 0)),
                             Vector((0, depth, 0)), {f"Brazo.{side}": 1}))
        skin_mesh(f"Brazo.{side}", sections, GLOVE_PROFILE, arm,
                  [canvas, cuff, seams, glove], arm_material)

    return arm


def smooth(start, end, value):
    weight = max(0, min(1, (value - start) / (end - start)))
    return weight * weight * (3 - 2 * weight)


def weapon_tracks():
    path = PROJECT / "assets/weapons/m4a1_reload_motion.gd"
    result = {}
    for name in ("MAG_SHIFT", "MAG_TURN"):
        payload = path.read_text(encoding="utf-8").split(f"const {name} := [")[1].split("]")[0]
        result[name] = [Vector(tuple(map(float, parts.split(","))))
                        for parts in re.findall(r"Vector3\(([^)]+)\)", payload)]
    return result


def weapon_sample(track, progress):
    frame = progress * (len(track) - 1)
    before = int(frame)
    return track[before].lerp(track[min(before + 1, len(track) - 1)], frame - before)


def pose_for(clip, t, tracks):
    left_position, right_position = (HANDS[side][0].copy() for side in ("L", "R"))
    elbow_spread, elbow_drop = 0., 0.
    if clip == "Apuntar":
        elbow_spread, elbow_drop = -.045 * t, .016 * t
    elif clip == "Esprint":
        elbow_spread, elbow_drop = .035 * t, -.050 * t
    elif clip == "Desenfundar":
        elbow_drop = -.049 * (1 - t)
    elif clip == "Disparo":
        compression = 1 - smooth(.10, .69, t)
        elbow_drop = -.014 * compression
    elif clip in ("Recarga", "RecargaVacia"):
        mag_position = Vector((0, -.043, -.210)) + weapon_sample(tracks["MAG_SHIFT"], t)
        mag_rotation = Euler(weapon_sample(tracks["MAG_TURN"], t), "YXZ").to_matrix()
        grasp = smooth(.04, .16, t) * (1 - smooth(.665, .83, t))
        left_position = left_position.lerp(mag_position + mag_rotation @ Vector((-.045, -.115, .019)), grasp)
        clear = smooth(.04, .11, t) * (1 - smooth(.11, .17, t))
        return_arc = smooth(.67, .75, t) * (1 - smooth(.83, .98, t))
        left_position += Vector((-.049, -.045, .012)) * (clear + return_arc)
        elbow_drop = -.060 * grasp
        if clip == "RecargaVacia":
            release = smooth(.685, .819, t) * (1 - smooth(.86, .985, t))
            left_position = left_position.lerp(Vector((-.076, -.031, -.185)), release)
    return [(tip, HANDS[side][1] + Vector((elbow_spread * sign, elbow_drop, 0)))
            for tip, side, sign in ((left_position, "L", -1), (right_position, "R", 1))]


def set_pose(arm, side, values, frame):
    wrist, elbow = values
    direction = (wrist - elbow).normalized()
    bone = arm.pose.bones[f"Brazo.{side}"]
    pose = bone_matrix(wrist, -direction)
    bone.matrix_basis = bone.bone.convert_local_to_pose(pose, bone.bone.matrix_local, invert=True)
    bone.keyframe_insert("location", frame=frame)
    bone.keyframe_insert("rotation_quaternion", frame=frame)


def animate(arm):
    from bpy_extras.anim_utils import action_get_channelbag_for_slot

    tracks = weapon_tracks()
    animation = arm.animation_data_create()
    samples = json.loads((HERE / "contactos.json").read_text())
    rifle_clips = ("Apuntar", "Esprint", "Desenfundar", "Disparo", "Recarga", "RecargaVacia")
    for clip in (*rifle_clips, *samples):
        action = bpy.data.actions.new(clip)
        action.use_fake_user = True
        animation.action = action
        for sample in range(FRAME_COUNT + 1):
            if clip in samples:
                left, left_elbow, right, right_elbow = map(Vector, samples[clip][sample])
                poses = ((left, left_elbow), (right, right_elbow))
            else:
                poses = pose_for(clip, sample / FRAME_COUNT, tracks)
            for side, pose in zip(("L", "R"), poses):
                set_pose(arm, side, pose, sample)
        channelbag = action_get_channelbag_for_slot(action, animation.action_slot)
        for curve in channelbag.fcurves:
            for keyframe in curve.keyframe_points:
                keyframe.interpolation = "LINEAR"
        action.use_frame_range = True
        action.frame_start, action.frame_end = 0, FRAME_COUNT
    animation.action = bpy.data.actions["Apuntar"]


def export(arm):
    scene = bpy.context.scene
    scene.frame_set(0)
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    arm.select_set(True)
    for child in arm.children:
        child.select_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "brazos_primera_persona.blend"))
    bpy.ops.export_scene.gltf(
        filepath=str(PROJECT / "assets/first_person/m4_arms.glb"),
        export_format="GLB", use_selection=True, export_animation_mode="ACTIONS",
        export_anim_single_armature=True, export_optimize_animation_size=True,
    )
    print(f"ARMS: {len(arm.data.bones)} bones, {len(arm.children)} meshes, {len(bpy.data.actions)} actions")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    export_arm = build()
    animate(export_arm)
    export(export_arm)
