"""Modelo decorativo de la Cóndor 50 para el arsenal de DoomOps."""

import FreeCAD as App
import Part

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from freecad_asset import add_piece, bezel, box, cad, export_glb, profile, shell


# Proporciones del viewmodel de Godot, con el pivote del cargador original.
MAGAZINE_SEAT = (0, -.034, .012)
SPARE_OFFSET = .105
MUZZLE = (0, .035, -.318)
STEEL = "667581"
LIGHT_STEEL = "8c9aa4"
GUNMETAL = "3d4c58"
RAIL = "26343e"
GRIP = "33393d"
GRIP_EDGE = "49545c"
SHADOW = "1b252b"
AMBER = "c29755"


def add_body(document, parts):
    def add(label, shape, color, finish=0.0):
        add_piece(document, parts, "Cuerpo", label, shape, color, finish)

    add("Armazón inferior", shell(
        (-.296, .019, -.010, .013, .005), (-.273, .025, -.020, .023, .007),
        (-.054, .028, -.024, .021, .006), (.046, .028, -.032, .024, .006),
        (.083, .019, -.018, .014, .006)), GUNMETAL)
    add("Cubierta delantera", shell(
        (-.318, .021, -.004, .052, .014), (-.305, .029, -.004, .064, .015),
        (-.169, .028, .006, .065, .013), (-.131, .024, .016, .055, .009)),
        LIGHT_STEEL)
    add("Puente visual oscuro", shell(
        (-.159, .014, .025, .052, .005), (-.108, .017, .024, .060, .006),
        (-.045, .016, .025, .054, .005)), RAIL)
    add("Acento frontal", bezel(*MUZZLE[:2], -.313, MUZZLE[2], .032, .031), STEEL)
    add("Sombra frontal", bezel(*MUZZLE[:2], -.317, MUZZLE[2] - .002, .021, .020), SHADOW)
    add("Superficie superior", box(0, .064, -.242, .026, .006, .135), RAIL)
    for z in (-.285, -.260, -.235, -.210, -.185):
        add("Tramo superior", shell((z - .008, .012, .063, .071, .002),
                                    (z + .008, .013, .063, .070, .002)), STEEL)
    add("Base de mira delantera", box(0, .072, -.281, .020, .007, .020), RAIL)
    add("Punto delantero", profile([(.072, -.290), (.083, -.288), (.083, -.279),
                                    (.072, -.270)], -.004, .004), RAIL)
    add("Inserto ámbar", box(0, .081, -.277, .005, .004, .003), AMBER, .65)

    guard = [(-.017, -.147), (-.056, -.136), (-.073, -.115), (-.073, -.027),
             (-.062, -.007), (-.047, -.009), (-.058, -.034), (-.059, -.112),
             (-.020, -.130)]
    add("Arco inferior", profile(guard, -.013, .013), GUNMETAL)
    add("Detalle del arco", profile([(-.017, -.071), (-.017, -.044), (-.043, -.053),
                                     (-.058, -.071), (-.048, -.078)], -.006, .006), STEEL)

    grip_outline = [(-.022, -.029), (-.034, .041), (-.030, .060), (-.058, .047),
                    (-.111, .059), (-.108, .011), (-.079, -.006), (-.048, -.023)]
    add("Empuñadura de grafito", profile(grip_outline, -.022, .022), GRIP, .65)
    add("Labio inferior de agarre", profile([(-.094, .000), (-.111, .010),
                                             (-.111, .059), (-.096, .055)], -.024, .024),
        GUNMETAL, .65)
    panel = [(-.043, -.007), (-.036, .024), (-.053, .039), (-.099, .049),
             (-.101, .017), (-.079, .004)]
    front_plate = [(.003, -.269), (.013, -.146), (.000, -.123), (-.012, -.153), (-.009, -.274)]
    for side in (-1, 1):
        add("Panel lateral frontal", profile(front_plate, side * .022, side * .028), STEEL)
        add("Panel del agarre", profile(panel, side * .018, side * .025), GRIP_EDGE, .65)
        for index in range(5):
            add("Relieve diagonal", profile([
                (-.053 - index * .009, .006 + index * .003),
                (-.049 - index * .009, .010 + index * .003),
                (-.055 - index * .009, .030 + index * .003),
                (-.059 - index * .009, .026 + index * .003)],
                side * .024, side * .026), GRIP, .65)
        add("Marca ámbar", profile([(-.047, .017), (-.047, .024), (-.055, .028),
                                    (-.055, .022)], side * .025, side * .027), AMBER)
    add("Montura inferior", box(0, -.021, -.192, .037, .008, .117), RAIL)
    for z in (-.234, -.214, -.194, -.174, -.154):
        add("Ranura de montura", box(0, -.025, z, .043, .004, .010), GUNMETAL)


def add_slide(document, parts):
    def add(label, shape, color, finish=0.0):
        add_piece(document, parts, "PiezaMovil", label, shape, color, finish)

    add("Corredera facetada", shell(
        (-.126, .024, .015, .049, .008), (-.097, .030, .014, .071, .010),
        (.035, .030, .015, .071, .008), (.063, .022, .016, .058, .007)), STEEL)
    for side in (-1, 1):
        add("Franja de acero", profile([
            (.024, -.113), (.039, -.098), (.039, .041), (.024, .053), (.019, .036), (.019, -.104)],
            side * .025, side * .031), LIGHT_STEEL)
        for index in range(7):
            depth = -.069 + index * .014
            add("Estría de corredera", profile([
                (.024, depth), (.024, depth + .004), (.058, depth - .001), (.058, depth - .005)],
                side * .028, side * .032), GUNMETAL)
        add("Pestaña lateral", profile([(.054, .013), (.053, .045), (.043, .048),
                                        (.037, .032), (.042, .017)],
                                        side * .027, side * .036), RAIL)
        add("Acento lateral", box(side * .035, .043, .028, .004, .005, .012), AMBER)
    add("Asiento de óptica", box(0, .070, -.018, .042, .004, .049), STEEL)
    add("Remate posterior", profile([(.039, .052), (.035, .073), (.027, .079), (.023, .057)],
                                    -.008, .008), RAIL)


def add_rear_sight(document, parts):
    group = "MiraSerie"
    add_piece(document, parts, group, "Base de alza", box(0, .070, .028, .036, .006, .025), RAIL, 0)
    for side in (-1, 1):
        add_piece(document, parts, group, "Oreja de alza", box(side * .012, .078, .029,
                                                              .010, .015, .014), RAIL, 0)
        add_piece(document, parts, group, "Punto de alza", box(side * .012, .081, .036,
                                                              .003, .003, .002), AMBER, .65)


def add_magazine(document, parts, group, length, display_x):
    _, y, z = MAGAZINE_SEAT
    add_piece(document, parts, group, "Silueta del cargador",
              box(display_x, y + (.008 - length) * .5, z + .006, .024, length + .008, .032), STEEL, 0)
    add_piece(document, parts, group, "Talón facetado",
              box(display_x, y - length + .003, z + .006, .035, .009, .043), GRIP, .65)
    for side in (-1, 1):
        add_piece(document, parts, group, "Franja lateral",
                  box(display_x + side * .012, y - length * .53, z + .008,
                      .002, length * .60, .010), GUNMETAL, 0)


def main():
    root = Path(__file__).resolve().parents[2]
    document = App.newDocument("Condor50")
    parts = {}
    add_body(document, parts)
    add_slide(document, parts)
    add_rear_sight(document, parts)
    add_magazine(document, parts, "Cargador", .080, 0)
    add_magazine(document, parts, "CargadorAmpliado", .120, SPARE_OFFSET)
    spare = (SPARE_OFFSET, MAGAZINE_SEAT[1], MAGAZINE_SEAT[2])
    document.recompute()

    export_glb(root / "assets/weapons/condor50.glb", parts,
               {"Cargador": MAGAZINE_SEAT, "CargadorAmpliado": spare})
    # Solo la vista del documento muestra los cargadores inclinados. Godot
    # conserva el eje de animación y aplica la inclinación en el viewmodel.
    for group, origin in (("Cargador", MAGAZINE_SEAT), ("CargadorAmpliado", spare)):
        for piece, _ in parts[group][1]:
            placement = piece.Placement
            placement.rotate(cad(origin), App.Vector(1, 0, 0), math.degrees(-.28))
            piece.Placement = placement
    document.recompute()
    if App.GuiUp:
        import FreeCADGui as Gui
        Gui.activeDocument().activeView().viewAxonometric()
        Gui.activeDocument().activeView().fitAll()
    document.saveAs(str(root / "art_source/condor50/condor50.FCStd"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
