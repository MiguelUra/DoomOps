"""Construye las mallas low-poly del visor compacto y del silenciador."""
from math import cos, sin, tau
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.view_settings.view_transform = "Standard"

PALETTE = {
    "gunmetal": ("576970", .08), "polymer": ("3d4848", .65),
    "dark": ("263735", .72), "edge": ("889b99", .08),
    "amber": ("c79752", .08), "glass": ("456d64", .08),
}
material = bpy.data.materials.new("Acabado de juego")
material.use_nodes = True
nodes = material.node_tree.nodes
vertex_color = nodes.new("ShaderNodeVertexColor")
vertex_color.layer_name = "Finish"
material.node_tree.links.new(vertex_color.outputs["Color"], nodes.get("Principled BSDF").inputs["Base Color"])

groups = {}
for name in ("VisorSVDCompacto", "Silenciador"):
    groups[name] = bpy.data.collections.new(name)
    scene.collection.children.link(groups[name])


def select_only(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def mesh(group, name, loops, tone, hollow=False, bevel=0):
    count = len(loops[0])
    first = tuple(range(count))
    last = tuple(range((len(loops) - 1) * count, len(loops) * count))
    faces = [] if hollow else [first, last]
    for row in range(len(loops) if hollow else len(loops) - 1):
        a = row * count
        b = ((row + 1) % len(loops)) * count
        for side in range(count):
            following = (side + 1) % count
            faces.append((a + side, a + following, b + following, b + side))
    data = bpy.data.meshes.new(name)
    data.from_pydata([v for loop in loops for v in loop], [], faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    groups[group].objects.link(obj)
    if bevel:
        select_only(obj)
        mod = obj.modifiers.new("Bisel de arista", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        bpy.ops.object.modifier_apply(modifier=mod.name)
    hex_value, roughness = PALETTE[tone]
    srgb = [int(hex_value[i:i+2], 16) / 255 for i in (0, 2, 4)]
    linear = [value / 12.92 if value <= .04045 else ((value + .055) / 1.055) ** 2.4 for value in srgb]
    colors = data.color_attributes.new(name="Finish", type="FLOAT_COLOR", domain="CORNER")
    light = Vector((.48, -.37, .8)).normalized()
    for face in data.polygons:
        shade = .78 + .30 * max(face.normal.dot(light), 0)
        for vertex in face.loop_indices:
            colors.data[vertex].color = (*[v * shade for v in linear], roughness)
    data.color_attributes.active_color = colors
    data.materials.append(material)


def box(group, name, center, size, tone, width=.0015):
    x, y, z = center
    a, b, c = (length / 2 for length in size)
    rings = [[(x + dx, y + dy, z + height) for dx, dy in ((-a, -b), (a, -b), (a, b), (-a, b))]
             for height in (-c, c)]
    mesh(group, name, rings, tone, bevel=width)


def turned(group, name, profile, height, tone, sides, hollow=False, vertical_scale=1.0):
    loops = [[(radius * cos((i + .5) * tau / sides), depth,
               height + radius * vertical_scale * sin((i + .5) * tau / sides))
              for i in range(sides)] for depth, radius in profile]
    mesh(group, name, loops, tone, hollow=hollow)


optic = "VisorSVDCompacto"
box(optic, "Zapatas del cajón", (-.013, .009, -.005), (.053, .132, .028), "dark", .003)
box(optic, "Riel de apoyo", (0, .006, .016), (.059, .118, .019), "gunmetal", .003)
turned(optic, "Carcasa prismática", [(-.062, .032), (-.047, .036), (.038, .034),
       (.070, .039), (.079, .036), (.079, .025), (.062, .024), (-.060, .022)],
       .046, "gunmetal", 8, hollow=True, vertical_scale=.87)
turned(optic, "Aro ocular", [(-.074, .030), (-.068, .033), (-.052, .033),
       (-.052, .024), (-.074, .023)], .046, "polymer", 12, hollow=True)
turned(optic, "Inserto óptico trasero", [(-.057, .023), (-.054, .024)],
       .046, "glass", 16)
turned(optic, "Inserto óptico delantero", [(.062, .025), (.065, .025)],
       .046, "glass", 16, vertical_scale=.87)
box(optic, "Selector biselado", (.029, .016, .049), (.018, .028, .021), "edge", .0034)
box(optic, "Panel de identificación", (-.028, -.014, .055), (.011, .034, .016), "polymer", .002)
box(optic, "Índice ámbar", (-.034, -.018, .056), (.002, .014, .004), "amber", .0005)

shell = "Silenciador"
turned(shell, "Carcasa exterior facetada", [(-.012, .019), (.002, .024), (.026, .028),
       (.123, .028), (.151, .025), (.160, .022)], 0, "gunmetal", 12)
turned(shell, "Franja trasera", [(.014, .023), (.019, .0275), (.037, .029),
       (.040, .028), (.038, .026), (.018, .0245)], 0, "dark", 12, hollow=True)
turned(shell, "Franja delantera", [(.119, .027), (.125, .029), (.140, .027),
       (.145, .0255), (.143, .024), (.123, .025)], 0, "polymer", 12, hollow=True)
turned(shell, "Cara exterior oscura", [(.158, .021), (.162, .021)], 0, "dark", 12)
for side in (-1, 1):
    box(shell, "Estría de color", (side*.026, .080, .003), (.0036, .065, .010), "polymer", .0013)
    box(shell, "Marca de identificación", (side*.028, .101, .003), (.0023, .014, .003), "amber", .0006)

for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "VERTEX"
            space.region_3d.view_distance = .39
            space.region_3d.view_location = (0, .01, .04)
            space.region_3d.view_rotation = Vector((.68, -.74, .52)).to_track_quat("Z", "Y")
for item in groups[shell].objects:
    item.hide_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source/attachments/svd_accessories.blend"))

export = []
for name, group in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for item in group.objects:
        item.hide_set(False)
        item.select_set(True)
    bpy.context.view_layer.objects.active = next(iter(group.objects))
    bpy.ops.object.join()
    item = bpy.context.object
    item.name = name
    export.append(item)
for item in export:
    item.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/weapons/svd_accessories.glb"),
                         export_format="GLB", use_selection=True, export_animations=False,
                         export_vertex_color="ACTIVE")

if "--" in sys.argv:
    export[0].location.x = -.088
    export[1].location.x = .088
    camera = bpy.data.objects.new("Vista de las piezas", bpy.data.cameras.new("Vista de las piezas"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    direction = Vector((.30, -.70, .57)).normalized()
    camera.location = Vector((0, .040, .022)) + direction
    camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = .34
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "BOTH"
    scene.world = bpy.data.worlds.new("Fondo")
    scene.world.color = (.085, .105, .109)
    scene.render.filepath = str(Path(sys.argv[-1]) / "piezas.png")
    bpy.ops.render.render(write_still=True)
