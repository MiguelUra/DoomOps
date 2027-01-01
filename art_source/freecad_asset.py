"""Piezas facetadas y exportación de modelos de FreeCAD para DoomOps."""

import FreeCAD as App
import Part

import json
import math
import struct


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


def add_piece(document, parts, group, label, shape, color, finish):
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


def export_glb(target, parts, origins):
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
        origin = origins.get(name, (0, 0, 0))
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
