"""Genera la malla exterior del Vértice y exporta sus piezas de primera persona."""
from pathlib import Path
import math
import sys

import bmesh
import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art_source/vertice/vertice.blend"
TARGET = ROOT / "assets/weapons/vertice.glb"
SEAT = Vector((0, .246, -.082))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
groups = {}
for name in ("Cuerpo", "PiezaMovil", "Cargador", "CargadorAmpliado", "MiraSerie"):
    groups[name] = bpy.data.collections.new(name)
    scene.collection.children.link(groups[name])


def linear(component):
    return ((component + .055) / 1.055) ** 2.4 if component > .04045 else component / 12.92


def material(name, code, finish):
    color = tuple(linear(int(code[i:i + 2], 16) / 255) for i in (0, 2, 4))
    item = bpy.data.materials.new(name)
    item.diffuse_color = (*color, 1)
    item.use_nodes = True
    surface = item.node_tree.nodes.get("Principled BSDF")
    surface.inputs["Base Color"].default_value = item.diffuse_color
    surface.inputs["Roughness"].default_value = .68 if finish > .3 else .37
    surface.inputs["Metallic"].default_value = .30 if finish < .3 else 0
    return item, (*color, finish)


blue = material("Acero azul petróleo", "46666e", .10)
edge = material("Aristas azul grisáceo", "68858b", .11)
black = material("Polímero grafito", "363d45", .64)
rubber = material("Goma negra", "222c34", .90)
steel = material("Acero satinado", "7d8c88", .09)
amber = material("Marcas ocres", "d89c52", .66)


def finish_object(obj, name, paint, group, bevel):
    obj.name = name
    for source in list(obj.users_collection):
        source.objects.unlink(obj)
    groups[group].objects.link(obj)
    obj.data.materials.append(paint[0])
    color = obj.data.color_attributes.new(name="Acabado", type="FLOAT_COLOR", domain="CORNER")
    for corner in color.data:
        corner.color = paint[1]
    if bevel:
        modifier = obj.modifiers.new("Bisel de silueta", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
    return obj


def prism(name, outline, width, paint, *, side=0, bevel=.003, group="Cuerpo"):
    verts = [(side + sign * width / 2, along, up) for sign in (-1, 1) for along, up in outline]
    n = len(outline)
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    faces += [(i, j, n + j, n + i) for i in range(n) for j in [(i + 1) % n]]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return finish_object(bpy.data.objects.new(name, mesh), name, paint, group, bevel)


def block(name, at, size, paint, *, bevel=.002, group="Cuerpo"):
    x, y, z = at
    width, length, height = size
    return prism(name, [(y - length / 2, z - height / 2), (y + length / 2, z - height / 2),
                        (y + length / 2, z + height / 2), (y - length / 2, z + height / 2)],
                 width, paint, side=x, bevel=bevel, group=group)


def cylinder(name, at, radius, length, paint, *, axis="Y", group="Cuerpo"):
    rotation = (math.pi / 2, 0, 0) if axis == "Y" else (0, math.pi / 2, 0)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=length, location=at, rotation=rotation)
    return finish_object(bpy.context.object, name, paint, group, .0016)


# El lomo bajo y el faldón diagonal forman el perfil distintivo del arma.
prism("Cajón superior", [(-.055, -.031), (.287, -.042), (.349, -.012), (.337, .051),
                         (.266, .065), (-.032, .065), (-.069, .029)], .075, blue, bevel=.008)
prism("Carcasa diagonal", [(-.035, -.021), (.052, -.067), (.133, -.129), (.196, -.137),
                           (.200, -.094), (.291, -.102), (.332, -.053), (.284, -.030)], .091, black, bevel=.008)
prism("Boca del cargador", [(.183, -.071), (.315, -.071), (.305, -.103), (.180, -.103)], .085, blue, bevel=.005)
prism("Guardamanos recortado", [(.279, -.041), (.363, -.073), (.493, -.064), (.557, -.019),
                               (.543, .042), (.493, .061), (.325, .059)], .085, blue, bevel=.008)
prism("Revestimiento inferior", [(.319, -.052), (.364, -.077), (.489, -.070), (.525, -.044),
                                 (.494, -.035), (.353, -.036)], .078, black, bevel=.006)
prism("Empuñadura", [(-.047, -.047), (.015, -.048), (.040, -.084), (.005, -.178),
                     (-.018, -.194), (-.077, -.179), (-.079, -.160)], .051, black, bevel=.008)
prism("Guardamonte", [(.016, -.096), (.041, -.121), (.130, -.130), (.151, -.121),
                      (.162, -.105), (.169, -.103), (.158, -.128), (.136, -.141),
                      (.031, -.133), (.013, -.106)], .020, blue, bevel=.002)
prism("Detalle interior fijo", [(.070, -.069), (.087, -.076), (.076, -.105), (.064, -.108),
                                (.064, -.102)], .010, steel, bevel=.001)

# Culata hueca y cantonera con nervaduras. El hueco se forma con tres perfiles.
prism("Culata lomo", [(-.305, .047), (-.039, .050), (-.039, .006), (-.288, .012)], .062, black, bevel=.006)
prism("Culata diagonal", [(-.296, -.081), (-.214, -.040), (-.085, .016), (-.057, .012),
                         (-.180, -.056), (-.289, -.098)], .046, blue, bevel=.004)
prism("Cantonera", [(-.319, .036), (-.294, .046), (-.278, -.081), (-.295, -.105),
                    (-.317, -.105), (-.327, -.087)], .066, rubber, bevel=.005)
for index in range(5):
    block("Estría cantonera", (0, -.321, -.073 + index * .022), (.064, .010, .006), black)

block("Raíl superior", (0, .254, .069), (.042, .570, .012), black)
for index in range(12):
    block("Diente del raíl", (0, -.004 + index * .045, .076), (.047, .026, .011), edge)
cylinder("Tramo frontal", (0, .579, .024), .018, .114, steel)
prism("Boca facetada", [(.602, -.002), (.652, -.005), (.677, .008), (.677, .041),
                       (.654, .052), (.611, .049)], .046, blue, bevel=.004)
cylinder("Cara frontal oscura", (0, .678, .024), .013, .003, rubber)
for side in (-1, 1):
    prism("Panel lateral", [(.029, .025), (.258, .039), (.281, .026), (.237, -.004), (.079, -.025),
                            (.035, -.012)], .007, edge, side=side * .040, bevel=.002)
    prism("Inserto diagonal", [(.055, -.056), (.126, -.105), (.164, -.109), (.168, -.095),
                               (.132, -.090), (.069, -.044)], .005, edge, side=side * .047)
    for index in range(4):
        y = .364 + index * .045
        prism("Rebaje del guardamanos", [(y, .027), (y + .024, .027), (y + .013, -.015),
                                         (y - .012, -.015)], .006, rubber, side=side * .043, bevel=.001)
    for index in range(3):
        block("Marca de ráfaga", (side * .045, .083 + index * .015, .019), (.003, .007, .010), amber)
    for y, z in [(-.007, .022), (.221, -.027), (.307, -.036), (.509, -.034)]:
        cylinder("Punto de anclaje visual", (side * .047, y, z), .007, .004, black, axis="X")

block("Ventana visual", (.040, .168, .042), (.006, .119, .029), rubber, bevel=.003)
block("Inserto móvil", (.045, .182, .044), (.009, .078, .017), steel, group="PiezaMovil")
block("Tirador lateral", (-.050, .230, .039), (.033, .032, .015), blue, group="PiezaMovil")
block("Marca del tirador", (-.066, .230, .040), (.004, .021, .009), amber, group="PiezaMovil")

for y, name in [(.043, "Alza"), (.526, "Guía delantera")]:
    block(name + " base", (0, y, .082), (.043, .046, .015), black, group="MiraSerie")
    for side in (-1, 1):
        block(name + " ala", (side * .015, y, .097), (.008, .030, .027), edge, group="MiraSerie")
block("Punto delantero", (0, .526, .093), (.006, .014, .018), steel, group="MiraSerie")
block("Marca del punto", (0, .526, .102), (.004, .014, .003), amber, bevel=0, group="MiraSerie")

for group, tail in [("Cargador", 0.0), ("CargadorAmpliado", .053)]:
    prism("Cargador curvo", [(.194, -.088), (.289, -.088), (.307, -.168), (.333 + tail * .5, -.226 - tail),
                            (.325 + tail * .5, -.239 - tail), (.242 + tail * .5, -.249 - tail),
                            (.219, -.224), (.200, -.164)], .060, black, bevel=.005, group=group)
    prism("Base del cargador", [(.234 + tail * .5, -.240 - tail), (.329 + tail * .5, -.229 - tail),
                                (.339 + tail * .5, -.241 - tail), (.333 + tail * .5, -.250 - tail),
                                (.239 + tail * .5, -.261 - tail)], .065, rubber, bevel=.003, group=group)
    for side in (-1, 1):
        for index in range(3):
            p = .215 + index * .024
            prism("Nervadura curva", [(p, -.117), (p + .009, -.116), (p + .025, -.180),
                                     (p + .045 + tail * .5, -.231 - tail),
                                     (p + .036 + tail * .5, -.234 - tail), (p + .015, -.184)],
                  .004, edge, side=side * .030, bevel=.001, group=group)
        block("Marca del cargador", (side * .033, .264, -.117), (.003, .029, .006), amber, group=group)

groups["CargadorAmpliado"].hide_render = True
groups["CargadorAmpliado"].hide_viewport = True
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))

arguments = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if arguments:
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1400
    scene.render.resolution_y = 820
    scene.world = bpy.data.worlds.new("Estudio")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.035, .051, .073, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = .46
    center = Vector((0, .17, -.060))
    for at, watts, size in [((2, -1, 3), 320, 3), ((-1, 2, 1), 190, 2), ((-2, -1, .7), 130, 2)]:
        data = bpy.data.lights.new("Luz de estudio", "AREA")
        data.energy = watts
        data.shape = "DISK"
        data.size = size
        light = bpy.data.objects.new(data.name, data)
        scene.collection.objects.link(light)
        light.location = at
        light.rotation_euler = (center - light.location).to_track_quat("-Z", "Y").to_euler()
    data = bpy.data.cameras.new("Vista del rifle")
    data.type = "ORTHO"
    data.ortho_scale = 1.24
    scene.camera = bpy.data.objects.new(data.name, data)
    scene.collection.objects.link(scene.camera)
    scene.camera.location = (1.8, -.48, .70)
    scene.camera.rotation_euler = (center - scene.camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(Path(arguments[0]).resolve())
    bpy.ops.render.render(write_still=True)

export = []
for name, collection in groups.items():
    collection.hide_viewport = False
    collection.hide_render = False
    bpy.ops.object.select_all(action="DESELECT")
    for obj in collection.objects:
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        if name.startswith("Cargador"):
            obj.location -= SEAT
        obj.select_set(True)
    bpy.context.view_layer.objects.active = collection.objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.calc_loop_triangles()
    print(name, len(obj.data.loop_triangles), "triángulos")
    export.append(obj)

for obj in export:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(TARGET), export_format="GLB", use_selection=True,
                         export_animations=False, export_materials="NONE", export_vertex_color="ACTIVE",
                         export_all_vertex_colors=False)
