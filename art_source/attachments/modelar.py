"""Construye las piezas del armero y exporta sus mallas con pivotes de juego."""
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
    "graphite": ("596266", .66), "rubber": ("414b4b", .82), "edge": ("8c9a99", .08),
    "steel": ("586b72", .08), "olive": ("606d56", .66), "amber": ("d19c58", .08),
    "red": ("ff4a39", 1.), "outline": ("1d080b", 1.),
}
material = bpy.data.materials.new("Acabado por vértice")
material.use_nodes = True
shader = material.node_tree.nodes.get("Principled BSDF")
vertex_color = material.node_tree.nodes.new("ShaderNodeVertexColor")
vertex_color.layer_name = "Finish"
material.node_tree.links.new(vertex_color.outputs["Color"], shader.inputs["Base Color"])
groups = {}
for name in ("Holografica", "HolograficaReticula", "HolograficaBorde",
             "LigeroM4", "LigeroMP5", "Empunadura"):
    collection = bpy.data.collections.new(name)
    scene.collection.children.link(collection)
    groups[name] = collection


def select(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def mesh(group, name, vertices, faces, tone, bevel=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    groups[group].objects.link(obj)
    if bevel:
        select(obj)
        modifier = obj.modifiers.new("Bisel", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    rgb_hex, finish = PALETTE[tone]
    srgb = [int(rgb_hex[i:i+2], 16) / 255 for i in (0, 2, 4)]
    linear = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in srgb]
    light = Vector((.35, -.30, .88)).normalized()
    colors = obj.data.color_attributes.new(name="Finish", type="FLOAT_COLOR", domain="CORNER")
    for face in obj.data.polygons:
        shade = 1 if tone in ("red", "outline") else .77 + .32 * max(face.normal.dot(light), 0)
        for corner in face.loop_indices:
            colors.data[corner].color = (*[channel * shade for channel in linear], finish)
    obj.data.color_attributes.active_color = colors
    obj.data.materials.append(material)
    return obj


def sections(group, name, rings, tone, closed=False, bevel=0):
    size = len(rings[0])
    faces = [] if closed else [tuple(range(size)), tuple(range(size * (len(rings) - 1), size * len(rings)))]
    for i in range(len(rings) if closed else len(rings) - 1):
        next_ring = (i + 1) % len(rings)
        for j in range(size):
            next_side = (j + 1) % size
            faces.append((i*size+j, i*size+next_side, next_ring*size+next_side, next_ring*size+j))
    return mesh(group, name, [v for ring in rings for v in ring], faces, tone, bevel)


def box(group, name, center, size, tone, bevel=.001):
    x, y, z = center
    a, b, c = (value / 2 for value in size)
    rings = [[(x + dx, y + dy, z + height) for dx, dy in ((-a, -b), (a, -b), (a, b), (-a, b))]
             for height in (-c, c)]
    return sections(group, name, rings, tone, bevel=bevel)


def hood_outline(depth, half_width, half_height, corner):
    return [(x, depth, .045 + z) for x, z in (
        (-half_width + corner, -half_height), (half_width - corner, -half_height),
        (half_width, -half_height + corner), (half_width, half_height - corner),
        (half_width - corner, half_height), (-half_width + corner, half_height),
        (-half_width, half_height - corner), (-half_width, -half_height + corner),
    )]


holo = "Holografica"
box(holo, "Base biselada", (0, -.004, .005), (.056, .077, .013), "steel", .002)
box(holo, "Cuerpo del emisor", (0, .005, .016), (.059, .053, .019), "graphite", .003)
sections(holo, "Carcasa de ventana ancha", [
    hood_outline(-.023, .0355, .0245, .006),
    hood_outline(-.013, .0360, .0250, .007),
    hood_outline(.027, .0370, .0260, .008),
    hood_outline(.029, .0320, .0210, .005),
    hood_outline(-.023, .0310, .0200, .004),
], "graphite", closed=True)
for side in (-1, 1):
    box(holo, "Aleta del emisor", (side * .031, .004, .019), (.010, .031, .016), "rubber", .002)
    box(holo, "Inserto ámbar", (side * .0356, -.0005, .020), (.002, .011, .004), "amber", .00055)


def hologram(group, depth, radius, stroke, tone):
    for label, segments in (("Anillo", 24), ("Punto", 14)):
        outer = radius if label == "Anillo" else .00185 + (stroke - .0011) / 2
        if label == "Anillo":
            rings = [[(r * cos(tau * i / segments), y, .045 + r * sin(tau * i / segments))
                      for i in range(segments)]
                     for y, r in ((depth, outer), (depth + .0007, outer),
                                  (depth + .0007, outer - stroke), (depth, outer - stroke))]
        else:
            rings = [[(outer * cos(tau * i / segments), y, .045 + outer * sin(tau * i / segments))
                      for i in range(segments)] for y in (depth, depth + .0007)]
        sections(group, label, rings, tone, closed=label == "Anillo")


hologram("HolograficaReticula", .018, .0090, .0011, "red")
hologram("HolograficaBorde", .020, .00965, .0024, "outline")


def magazine(group, levels, style):
    def outline(level, width, center, depth):
        a, b = width / 2, depth / 2
        cut = min(a, b) * .24
        return [(x, y + center, level) for x, y in (
            (-a + cut, -b), (a - cut, -b), (a, -b + cut), (a, b - cut),
            (a - cut, b), (-a + cut, b), (-a, b - cut), (-a, -b + cut),
        )]

    sections(group, "Cuerpo compacto", [outline(*level) for level in levels], style)
    low, width, center, depth = levels[-1]
    box(group, "Base de alto contraste", (0, center, low + .001),
        (width + .003, depth + .005, .012), "steel", .002)
    box(group, "Inserción ámbar frontal", (0, center + depth / 2 + .002, low + .002),
        (width * .52, .0025, .006), "amber", .0007)
    for side in (-1, 1):
        for height in (.027, .044, .061):
            box(group, "Textura de agarre", (side * (width / 2 - .0002), center, low + height),
                (.0034, depth * .65, .006), "rubber", .00085)


magazine("LigeroM4", [(.015, .058, .000, .084), (-.029, .058, .004, .086),
                      (-.070, .056, .011, .085), (-.117, .055, .021, .081)], "olive")
magazine("LigeroMP5", [(.006, .029, .001, .033), (-.035, .031, .005, .036),
                       (-.086, .030, .014, .037), (-.145, .029, .026, .035)], "graphite")

grip = "Empunadura"
box(grip, "Montura inferior", (0, 0, .0005), (.045, .093, .010), "steel", .002)
profile = [(-.046, -.004), (.044, -.004), (.047, -.020), (.032, -.029),
           (-.012, -.032), (-.036, -.043), (-.046, -.042), (-.049, -.026)]
sections(grip, "Empuñadura angulada", [[(x, y, z) for y, z in profile] for x in (-.0215, .0215)],
         "rubber", bevel=.004)
for side in (-1, 1):
    for index in range(4):
        box(grip, "Nervadura lateral", (side * .021, -.027 + index * .014, -.017),
            (.004, .005, .014), "olive", .001)
    box(grip, "Marca de montura", (side * .022, .022, .001),
        (.002, .009, .003), "amber", .00055)

for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "VERTEX"
            space.region_3d.view_distance = .27
            space.region_3d.view_location = (0, 0, .03)
            space.region_3d.view_rotation = Vector((.82, -.9, .54)).to_track_quat("Z", "Y")
for name, collection in groups.items():
    for obj in collection.objects:
        obj.hide_set(not name.startswith("Holografica"))
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source/attachments/attachment_library.blend"))

export = []
for name, collection in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for obj in collection.objects:
        obj.hide_set(False)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = next(iter(collection.objects))
    if len(collection.objects) > 1:
        bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    export.append(obj)
for obj in export:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/weapons/attachment_library.glb"),
                         export_format="GLB", use_selection=True, export_animations=False,
                         export_vertex_color="ACTIVE")

if "--" in sys.argv:
    placements = {"Holografica": -.187, "LigeroM4": -.050, "LigeroMP5": .066, "Empunadura": .180}
    for obj in export:
        name = obj.name.removesuffix("Reticula").removesuffix("Borde")
        obj.location.x += placements[name]
    camera = bpy.data.objects.new("Vista de revisión", bpy.data.cameras.new("Vista de revisión"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    direction = Vector((.18, -.90, .39)).normalized()
    camera.location = Vector((0, 0, -.034)) + direction
    camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = .59
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 720
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "BOTH"
    scene.world = bpy.data.worlds.new("Fondo")
    scene.world.color = (.073, .091, .097)
    scene.render.filepath = str(Path(sys.argv[-1]) / "accesorios.png")
    bpy.ops.render.render(write_still=True)
