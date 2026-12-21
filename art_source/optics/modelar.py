"""Genera la biblioteca de miras low-poly. Ejecutar con Blender en segundo plano."""
from pathlib import Path
from math import cos, sin, tau
import sys

import bmesh
import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
OUTPUT = Path(sys.argv[-1])

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.view_settings.view_transform = "Standard"

palette = {
    "graphite": ("586261", .65), "edge": ("89968f", .08),
    "dark": ("373f42", 1.), "olive": ("6a7457", .65),
    "rubber": ("494f4c", .65), "amber": ("b98b47", .08),
    "reticle": ("ff6147", 1.), "micro_red": ("ff4135", 1.), "reticle_border": ("1d080b", 1.),
}
finish = bpy.data.materials.new("Acabado por vértice")
finish.use_nodes = True
shader = finish.node_tree.nodes.get("Principled BSDF")
vertex_color = finish.node_tree.nodes.new("ShaderNodeVertexColor")
vertex_color.layer_name = "Finish"
finish.node_tree.links.new(vertex_color.outputs["Color"], shader.inputs["Base Color"])
collections = {}
for name in ("Alza", "PuntoRojo", "PuntoRojoReticula", "Reflex", "ReflexReticula",
             "Micro", "MicroReticula", "MicroBorde", "Visor"):
    collection = bpy.data.collections.new(name)
    scene.collection.children.link(collection)
    collections[name] = collection


def active(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def color_mesh(obj, tone):
    hex_value, finish_code = palette[tone]
    channels = [int(hex_value[i:i+2], 16) / 255 for i in (0, 2, 4)]
    rgb = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in channels]
    attr = obj.data.color_attributes.new(name="Finish", type="FLOAT_COLOR", domain="CORNER")
    light = Vector((.37, -.31, .88)).normalized()
    for face in obj.data.polygons:
        shade = 1. if tone in ("reticle", "micro_red", "reticle_border") else .73 + .37 * max(0., face.normal.dot(light))
        for index in face.loop_indices:
            attr.data[index].color = (*[v * shade for v in rgb], finish_code)
    obj.data.materials.append(finish)
    obj.data.color_attributes.active_color = attr


def mesh(group, label, vertices, faces, tone, bevel=0.):
    data = bpy.data.meshes.new(label)
    data.from_pydata(vertices, [], faces)
    data.update()
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(label, data)
    collections[group].objects.link(obj)
    if bevel:
        active(obj)
        chamfer = obj.modifiers.new("Bisel", "BEVEL")
        chamfer.width = bevel
        chamfer.segments = 1
        bpy.ops.object.modifier_apply(modifier=chamfer.name)
    color_mesh(obj, tone)
    return obj


def box(group, label, center, size, tone, bevel=.0013):
    x, y, z = center
    dx, dy, dz = (side / 2 for side in size)
    vertices = [(x + a * dx, y + b * dy, z + c * dz)
                for c in (-1, 1) for a, b in ((-1,-1), (1,-1), (1,1), (-1,1))]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5),
             (2, 3, 7, 6), (3, 0, 4, 7)]
    return mesh(group, label, vertices, faces, tone, bevel)


def ring(group, label, sections, height, tone, sides=14, oval=1., hollow=True):
    vertices = [(r * cos(tau * i / sides), y, height + r * oval * sin(tau * i / sides))
                for y, r in sections for i in range(sides)]
    faces = [] if hollow else [tuple(range(sides)), tuple(range(len(vertices) - sides, len(vertices)))]
    for k in range(len(sections) if hollow else len(sections) - 1):
        next_k = (k + 1) % len(sections)
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((k*sides+i, k*sides+j, next_k*sides+j, next_k*sides+i))
    return mesh(group, label, vertices, faces, tone)


def side(group, label, outer, inner, x, width):
    count = len(outer)
    vertices = [(x + s * width / 2, y, z) for s in (-1, 1)
                for outline in (outer, inner) for y, z in outline]
    faces = []
    for i in range(count):
        j = (i + 1) % count
        faces += [(i,j,j+count,i+count), (i+2*count,j+2*count,j+3*count,i+3*count),
                  (i,j,j+2*count,i+2*count), (i+count,j+count,j+3*count,i+3*count)]
    return mesh(group, label, vertices, faces, "graphite", .001)


for x in (-.017, .017):
    side("Alza", "Costilla biselada",
         [(.075,.075),(.087,.104),(.103,.112),(.218,.110),(.249,.099),(.259,.075)],
         [(.107,.083),(.110,.092),(.124,.101),(.208,.099),(.230,.094),(.235,.083)],
         x, .010)
for y in (.094, .244):
    box("Alza", "Anclaje", (0,y,.0748), (.047,.024,.010), "dark")
ring("Alza", "Apertura de hierro", [(.099,.014),(.109,.014),(.109,.007),(.099,.007)],
     .090, "edge", 12)
box("Alza", "Base de apertura", (0,.106,.081), (.021,.013,.009), "dark")

box("PuntoRojo", "Montura", (0,.003,.006), (.052,.089,.014), "dark", .002)
box("PuntoRojo", "Elevador", (0,.006,.017), (.036,.056,.016), "graphite")
ring("PuntoRojo", "Tubo corto", [(-.041,.024),(-.029,.026),(.032,.028),(.047,.027),
     (.047,.019),(.036,.018),(-.039,.017)], .042, "graphite", 16)
ring("PuntoRojo", "Aro delantero biselado", [(.037,.029),(.050,.029),(.054,.026),
     (.054,.021),(.041,.021)], .042, "edge", 16)
box("PuntoRojo", "Tapa de torreta", (.020,-.007,.051), (.022,.020,.020), "dark", .003)
box("PuntoRojo", "Marca", (.032,-.007,.053), (.003,.012,.003), "amber", .0005)
ring("PuntoRojoReticula", "Punto", [(.043,.0015),(.045,.0015)], .042, "reticle", 8, hollow=False)

box("Reflex", "Placa inferior", (0, -.005, .006), (.056, .060, .014), "dark", .0018)
box("Reflex", "Soporte facetado", (0, .013, .034 - .027 * .64),
    (.056 * .81, .023, .019), "olive", .002)
ring("Reflex", "Ventana abierta", [(.012,.027*.94),(.019,.027),(.028,.027*.97),
     (.028,.027*.74),(.012,.027*.73)], .034, "graphite", 10, .78)
box("Reflex", "Selector lateral", (.056*.465,-.006,.010), (.007,.012,.011), "edge", .0012)
ring("ReflexReticula", "Anillo de puntería", [(.019,.0064),(.020,.0064),
     (.020,.0053),(.019,.0053)], .034, "reticle", 18)
ring("ReflexReticula", "Punto", [(.018,.00125),(.019,.00125)], .034, "reticle", 8, hollow=False)

box("Micro", "Placa inferior", (0,-.005,.005), (.035,.041,.012), "dark", .0018)
box("Micro", "Apoyo de la ventana", (0,.009,.010), (.034,.021,.009), "olive", .0015)
ring("Micro", "Ventana de perfil delgado", [(.005,.020),(.012,.021),(.021,.0204),
     (.021,.0178),(.005,.0174)], .028, "graphite", 12, .86)
box("Micro", "Selector lateral", (.017,-.006,.009), (.007,.011,.010), "edge", .0012)
ring("MicroReticula", "Punto rojo", [(.011,.00182),(.012,.00182)],
     .028, "micro_red", 14, hollow=False)
ring("MicroBorde", "Contorno oscuro", [(.013,.00238),(.014,.00238)],
     .028, "reticle_border", 14, hollow=False)

box("Visor", "Montura extendida", (0,.012,.008), (.051,.123,.018), "dark", .002)
for y in (-.024,.030):
    box("Visor", "Alza de montura", (0,y,.023), (.039,.026,.020), "graphite", .0018)
ring("Visor", "Cuerpo acampanado", [(-.053,.028),(-.038,.029),(-.021,.021),
     (.024,.020),(.051,.032),(.071,.031),(.071,.024),(.052,.023),(-.047,.020)],
     .041, "graphite", 16)
ring("Visor", "Aro de goma", [(-.057,.028),(-.049,.030),(-.034,.030),(-.034,.026),
     (-.044,.023),(-.057,.021)], .041, "rubber", 16)
box("Visor", "Torreta superior", (0,.018,.068), (.032,.029,.022), "edge", .004)
box("Visor", "Marca de aumento", (-.011,.018,.080), (.011,.011,.003), "amber", .0007)

for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "VERTEX"
            space.region_3d.view_distance = .15
            space.region_3d.view_location = (0, .005, .026)
            space.region_3d.view_rotation = Vector((1, -.71, .55)).to_track_quat("Z", "Y")

for name, collection in collections.items():
    for obj in collection.objects:
        obj.hide_set(not name.startswith("Micro"))
        obj.hide_render = not name.startswith("Micro")
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "art_source/optics/optic_library.blend"))

export = []
for name, collection in collections.items():
    bpy.ops.object.select_all(action="DESELECT")
    for obj in collection.objects:
        obj.hide_set(False)
        obj.hide_render = False
        obj.select_set(True)
    bpy.context.view_layer.objects.active = next(iter(collection.objects))
    if len(collection.objects) > 1:
        bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    export.append(obj)
for obj in export:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/weapons/optic_library.glb"),
                         export_format="GLB", use_selection=True, export_animations=False,
                         export_vertex_color="ACTIVE")

# Las piezas se separan solo para la lámina de revisión.
for obj in export:
    base_name = obj.name.removesuffix("Reticula").removesuffix("Borde")
    placement = {"Alza": (-.17,-.13), "PuntoRojo": (-.09,.04),
                 "Reflex": (.028,.02), "Micro": (.14,.015), "Visor": (.255,.02)}
    x, y = placement[base_name]
    obj.location += Vector((x, y, 0))
camera = bpy.data.objects.new("Cámara de revisión", bpy.data.cameras.new("Cámara de revisión"))
scene.collection.objects.link(camera)
scene.camera = camera
center = Vector((.048, .032, .049))
direction = Vector((.27, -.72, .66)).normalized()
camera.location = center + direction * 1.1
camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = .65
scene.render.engine = "BLENDER_WORKBENCH"
scene.render.resolution_x = 1440
scene.render.resolution_y = 690
scene.render.resolution_percentage = 100
scene.display.shading.color_type = "VERTEX"
scene.display.shading.show_cavity = True
scene.display.shading.cavity_type = "WORLD"
scene.world = bpy.data.worlds.new("Fondo de revisión")
scene.world.color = (.063,.081,.087)
scene.render.filepath = str(OUTPUT / "miras.png")
bpy.ops.render.render(write_still=True)
