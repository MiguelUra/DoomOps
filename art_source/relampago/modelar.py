"""Genera el adorno digital Relámpago y tesela sus caras de FreeCAD para Godot."""

import FreeCAD as App
import Part

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from freecad_asset import add_piece, bezel, box, export_glb, profile, shell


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


def add(group, label, shape, color, finish=0.0):
    add_piece(document, parts, group, label, shape, color, finish)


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


def main():
    root = Path(__file__).resolve().parents[2]
    build_body()
    build_sights()
    build_magazine("Cargador", .103, 0)
    build_magazine("CargadorAmpliado", .164, SPARE_OFFSET)
    build_moving_trim()
    document.recompute()
    document.saveAs(str(root / "art_source/relampago/relampago.FCStd"))
    export_glb(root / "assets/weapons/relampago.glb", parts, {
        "Cargador": MAGAZINE_SEAT,
        "CargadorAmpliado": (SPARE_OFFSET, MAGAZINE_SEAT[1], MAGAZINE_SEAT[2]),
    })
    return 0


if __name__ == "__main__":
    sys.exit(main())
