"""Genera el adorno digital Relámpago y tesela sus caras de FreeCAD para Godot."""

import FreeCAD as App
import Part

import json
import math
import struct
import sys
from pathlib import Path


# Coordenadas artísticas de Godot. La escena de CAD usa Z arriba.
MAGAZINE_SEAT = (0, -.174, .022)
SPARE_OFFSET = .15
SHELL = "535a64"
PLATE = "69737a"
DARK = "343c43"
RUBBER = "343a39"
TRIM = "8e9b9e"
TEAL = "4e8d86"
INK = "21292f"

document = App.newDocument("Relampago")
parts = {}


def cad(point):
    x, up, depth = point
    return App.Vector(x * 1000, -depth * 1000, up * 1000)


def game(point):
    return (point.x * .001, point.z * .001, -point.y * .001)


def wire(points):
    vectors = [cad(point) for point in points]
    return Part.makePolygon([*vectors, vectors[0]])


def profile(points, inner, outer):
    return Part.Face(wire([(inner, y, z) for y, z in points])).extrude(cad((outer - inner, 0, 0)))


def box(x, y, z, width, height, length):
    return Part.makeBox(width * 1000, length * 1000, height * 1000,
                        cad((x - width * .5, y - height * .5, z + length * .5)))


def shell(*stations):
    """Secciones octogonales unidas con caras planas en la dirección de la vista."""
    sections = []
    for z, half_width, bottom, top, bevel in stations:
        sections.append(wire([
            (-half_width + bevel, bottom, z), (half_width - bevel, bottom, z),
            (half_width, bottom + bevel, z), (half_width, top - bevel, z),
            (half_width - bevel, top, z), (-half_width + bevel, top, z),
            (-half_width, top - bevel, z), (-half_width, bottom + bevel, z),
        ]))
    return Part.makeLoft(sections, True, True)


def bezel(x, y, near, far, width, height):
    def section(z):
        return wire([(x + width * .5 * math.cos(i * math.tau / 8),
                      y + height * .5 * math.sin(i * math.tau / 8), z)
                     for i in range(8)])
    return Part.makeLoft([section(near), section(far)], True, True)


def add(group, label, shape, color, finish=0.0):
    if not shape.isValid() or not shape.Solids or shape.Volume <= 0:
        raise ValueError(label)
    if group not in parts:
        parts[group] = (document.addObject("App::DocumentObjectGroup", group), [])
    parent, features = parts[group]
    obj = document.addObject("Part::Feature", label)
    obj.Shape = shape
    obj.addProperty("App::PropertyColor", "ColorDoomOps", "DoomOps")
    rgb = tuple(int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    obj.ColorDoomOps = rgb
    if App.GuiUp:
        obj.ViewObject.ShapeColor = rgb
        obj.ViewObject.DisplayMode = "Flat Lines"
    parent.addObject(obj)
    linear = tuple(value / 12.92 if value <= .04045 else ((value + .055) / 1.055) ** 2.4
                   for value in rgb)
    features.append((obj, (*linear, finish)))


def body(label, shape, color, finish=0.0):
    add("Cuerpo", label, shape, color, finish)


def build_body():
    body("Carcasa facetada", shell(
        (-.505, .037, -.030, .054, .012), (-.473, .046, -.039, .073, .011),
        (.066, .045, -.041, .073, .010), (.105, .037, -.029, .063, .009)), SHELL)
    body("Faldón inferior", shell(
        (-.449, .031, -.055, -.027, .006), (-.328, .037, -.062, -.027, .007),
        (.048, .037, -.055, -.028, .007), (.085, .028, -.038, -.021, .007)), DARK, .65)
    # Relieves superficiales que dejan el perfil legible en primera persona.
    shoulder = [(.058, -.464), (.064, -.281), (.047, -.233), (.030, -.260), (.032, -.438)]
    cheek = [(.055, -.195), (.061, .052), (.042, .087), (.010, .055),
             (.007, -.072), (-.016, -.117), (-.012, -.205)]
    for side in (-1, 1):
        inner, outer = sorted((side * .029, side * .049))
        body("Banda superior", profile(shoulder, inner, outer), PLATE)
        body("Placa lateral", profile(cheek, inner, outer), PLATE)
        for z, span in [(-.395, .051), (-.324, .035), (.031, .039)]:
            body("Panel oscuro", box(side * .049, .038, z, .003, .013, span), INK, .65)
        body("Listón de accesorios", box(side * .045, -.010, -.376, .014, .026, .174), DARK)
        for z in (-.447, -.425, -.403, -.381, -.359, -.337, -.315):
            body("Tramo lateral", box(side * .053, -.011, z, .009, .026, .013), SHELL)
        for z, y in [(-.452, .025), (-.285, -.019), (.063, .015)]:
            contour = [(y + .006 * math.cos(i * math.tau / 8), z + .006 * math.sin(i * math.tau / 8))
                       for i in range(8)]
            cap = profile(contour, side * .044, side * .051)
            body("Remache decorativo", cap, TRIM)
        for i, length in enumerate((.012, .017, .009)):
            body("Marca turquesa", box(side * .0488, -.003, -.076 - .023 * i,
                                      .004, .007, length), TEAL, .65)
    body("Remate delantero", shell(
        (-.519, .043, -.041, .046, .013), (-.498, .046, -.054, .060, .010),
        (-.481, .045, -.057, .062, .010)), DARK)
    body("Terminal facetado", bezel(0, .018, -.508, -.558, .044, .040), SHELL)
    body("Cara del terminal", bezel(0, .018, -.557, -.561, .026, .025), INK)

    body("Riel superior", box(0, .072, -.211, .043, .015, .536), DARK)
    for i in range(22):
        body("Tramo superior", box(0, .081, .035 - .023 * i, .050, .010, .014), SHELL)

    handle = [(-.038, -.031), (-.049, -.006), (-.078, .004), (-.169, .022),
              (-.177, .045), (-.173, .092), (-.154, .096), (-.056, .052), (-.038, .046)]
    body("Empuñadura principal", profile(handle, -.030, .030), RUBBER, .65)
    body("Base de empuñadura", profile(
        [(-.150, .020), (-.178, .025), (-.180, .092), (-.159, .093)], -.033, .033), DARK, .65)
    for side in (-1, 1):
        for i in range(5):
            body("Textura del agarre", box(side * .030, -.080 - i * .014,
                                           .033 + i * .008, .004, .006, .047), SHELL, .65)
    guard = [(-.040, -.226), (-.081, -.201), (-.092, -.172), (-.092, -.050),
             (-.067, -.024), (-.047, -.025), (-.074, -.058), (-.074, -.176), (-.039, -.201)]
    body("Arco exterior", profile(guard, -.018, .018), DARK)
    body("Detalle del arco", profile([(-.042, -.086), (-.042, -.035), (-.072, -.061),
                                      (-.066, -.077)], -.007, .007), PLATE)
    body("Anclaje frontal", box(0, -.052, -.381, .057, .026, .068), DARK)
    body("Agarre anterior", profile(
        [(-.053, -.421), (-.054, -.357), (-.085, -.359), (-.167, -.347),
         (-.181, -.356), (-.180, -.404), (-.166, -.418)], -.025, .025), RUBBER, .65)
    body("Base anterior", box(0, -.174, -.381, .058, .015, .071), DARK, .65)
    for i in range(4):
        body("Relieve anterior", box(0, -.086 - .022 * i, -.415, .042, .007, .011), SHELL, .65)

    for side in (-1, 1):
        body("Barra posterior", box(side * .029, .026, .159, .015, .020, .180), PLATE)
    body("Tope posterior", profile(
        [(.053, .225), (.031, .254), (-.091, .243), (-.111, .221), (-.080, .202),
         (.002, .199), (.047, .197)], -.044, .044), DARK, .65)
    body("Cantonera exterior", profile(
        [(.035, .249), (.029, .260), (-.089, .252), (-.105, .233), (-.087, .230)],
        -.043, .043), RUBBER, .65)


def build_sights():
    group = "MiraSerie"
    for z in (.026, -.442):
        add(group, "Base de mira", box(0, .091, z, .055, .018, .036), DARK)
    for side in (-1, 1):
        add(group, "Oreja trasera", box(side * .020, .108, .026, .014, .025, .021), PLATE)
        add(group, "Aleta frontal", box(side * .019, .102, -.442, .010, .016, .025), PLATE)
    add(group, "Punto frontal", box(0, .104, -.442, .009, .021, .016), PLATE)
    add(group, "Inserto de mira", box(0, .110, -.433, .006, .006, .004), TEAL, .65)


def build_magazine(group, length, display_x):
    x, y, z = MAGAZINE_SEAT
    rib = .031 if length > .14 else .021
    outline = [(y + .009, z), (y + .008, z + .059), (y - length, z + .077 + rib),
               (y - length - .010, z + .065 + rib), (y - length - .005, z + rib),
               (y - .038, z + .005)]
    add(group, "Cuerpo del cargador", profile(outline, x + display_x - .022, x + display_x + .022), SHELL)
    add(group, "Talón del cargador",
        box(x + display_x, y - length + .002, z + .039 + rib, .051, .013, .091), DARK, .65)
    for side in (-1, 1):
        add(group, "Banda lateral", box(x + display_x + side * .022, y - length * .54,
                                        z + .052, .004, length * .52, .019), DARK, .65)
        add(group, "Índice lateral", box(x + display_x + side * .023, y - length * .73,
                                          z + .055, .004, .008, .018), TEAL, .65)


def build_moving_trim():
    add("PiezaMovil", "Corredera visual", box(0, .044, .089, .065, .026, .062), DARK)
    add("PiezaMovil", "Apoyo izquierdo", box(-.040, .040, .097, .022, .022, .031), SHELL)
    add("PiezaMovil", "Apoyo derecho", box(.040, .040, .097, .022, .022, .031), SHELL)


def export_glb(target):
    """Hornea el acabado por vértice y el pivote de cada grupo que anima Godot."""
    content = bytearray()
    scene = {"asset": {"version": "2.0", "generator": "DoomOps / FreeCAD"},
             "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [],
             "accessors": [], "bufferViews": [], "buffers": [], "materials": [{"name": "Acabado"}]}

    def attribute(values, dimensions, bounds=False):
        offset = len(content)
        for value in values:
            content.extend(struct.pack("<" + "f" * dimensions, *value))
        scene["bufferViews"].append({"buffer": 0, "byteOffset": offset,
                                     "byteLength": len(content) - offset, "target": 34962})
        accessor = {"bufferView": len(scene["bufferViews"]) - 1, "componentType": 5126,
                    "count": len(values), "type": f"VEC{dimensions}"}
        if bounds:
            accessor.update(min=list(map(min, zip(*values))), max=list(map(max, zip(*values))))
        scene["accessors"].append(accessor)
        return len(scene["accessors"]) - 1

    for name, (_, features) in parts.items():
        positions, normals, colors = [], [], []
        origin = (0, 0, 0)
        if name.startswith("Cargador"):
            origin = MAGAZINE_SEAT
            if name == "CargadorAmpliado":
                origin = (SPARE_OFFSET, origin[1], origin[2])
        for feature, color in features:
            for face in feature.Shape.Faces:
                points, triangles = face.tessellate(.22)
                for indexes in triangles:
                    corners = [points[index] for index in indexes]
                    normal = (corners[1] - corners[0]).cross(corners[2] - corners[0])
                    if normal.Length < 1e-8:
                        continue
                    u, v = face.Surface.parameter((corners[0] + corners[1] + corners[2]) * (1 / 3))
                    if normal.dot(face.normalAt(u, v)) < 0:
                        corners.reverse()
                        normal = -normal
                    for point in corners:
                        positions.append(tuple(value - offset for value, offset in zip(game(point), origin)))
                        normals.append(tuple(value * 1000 for value in game(normal.normalize())))
                        colors.append(color)
        attributes = {"POSITION": attribute(positions, 3, bounds=True), "NORMAL": attribute(normals, 3),
                      "COLOR_0": attribute(colors, 4)}
        index = len(scene["nodes"])
        scene["nodes"].append({"name": name, "mesh": index})
        scene["meshes"].append({"name": name, "primitives": [{"attributes": attributes, "material": 0}]})
        scene["scenes"][0]["nodes"].append(index)
        print(f"{name}: {len(positions) // 3} triángulos")
    scene["buffers"].append({"byteLength": len(content)})
    metadata = json.dumps(scene, separators=(",", ":")).encode()
    metadata += b" " * (-len(metadata) % 4)
    target.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(metadata) + len(content)) +
                       struct.pack("<I4s", len(metadata), b"JSON") + metadata +
                       struct.pack("<I4s", len(content), b"BIN\0") + content)


def main():
    root = Path(__file__).resolve().parents[2]
    build_body()
    build_sights()
    build_magazine("Cargador", .103, 0)
    build_magazine("CargadorAmpliado", .164, SPARE_OFFSET)
    build_moving_trim()
    document.recompute()
    document.saveAs(str(root / "art_source/relampago/relampago.FCStd"))
    export_glb(root / "assets/weapons/relampago.glb")
    return 0


if __name__ == "__main__":
    sys.exit(main())
