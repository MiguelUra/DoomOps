"""Modelo decorativo de la Cóndor 50 para el arsenal de DoomOps."""

import FreeCAD as App
import Part

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from freecad_asset import add_piece, bezel, box, cad, export_glb, profile, shell, wire


# Escala artística para el viewmodel. Los dos cargadores comparten pivote.
MAGAZINE_SEAT = (0, -.034, .012)
SPARE_OFFSET = .111
MUZZLE = (0, .039, -.325)
STEEL = "7f8487"
SATIN = "9b9fa1"
FRAME = "666e71"
DECK = "535b60"
RAIL = "333b3e"
GRIP = "292e30"
FLAT = "3a4143"
SHADOW = "181f22"
AMBER = "caa56c"


def front_cover(*stations):
    """Punta trapezoidal, con un plano superior estrecho y costados anchos."""
    sections = []
    for z, top, bottom, crown, shoulder, foot in stations:
        sections.append([
            (-crown, top, z), (crown, top, z),
            (shoulder, top - .025, z), (shoulder, bottom + .013, z), (foot, bottom, z),
            (-foot, bottom, z), (-shoulder, bottom + .013, z), (-shoulder, top - .025, z),
        ])
    faces = [Part.Face(wire(list(reversed(sections[0])))), Part.Face(wire(sections[-1]))]
    for front, rear in zip(sections, sections[1:]):
        for index in range(len(front)):
            following = (index + 1) % len(front)
            faces.append(Part.Face(wire([front[index], front[following], rear[following]])))
            faces.append(Part.Face(wire([front[index], rear[following], rear[index]])))
    solid = Part.makeSolid(Part.makeShell(faces))
    if solid.Volume < 0:
        solid.reverse()
    return solid.removeSplitter()


def add_body(document, parts):
    def add(label, shape, color, finish=0.0):
        add_piece(document, parts, "Cuerpo", label, shape, color, finish)

    # La franja inferior une el frente, el arco y la cola en un solo perfil.
    add("Armazón longitudinal", shell(
        (-.318, .019, -.016, .017, .003), (-.297, .027, -.022, .018, .005),
        (-.115, .027, -.023, .018, .005), (-.027, .027, -.028, .018, .005),
        (.066, .025, -.023, .016, .005), (.085, .019, -.015, .012, .005)), FRAME)
    front = front_cover(
        (MUZZLE[2], .070, .000, .014, .025, .020),
        (-.313, .073, -.004, .015, .028, .023),
        (-.119, .073, -.003, .015, .028, .023),
        (-.100, .070, -.002, .015, .027, .022),
        (-.079, .057, .004, .013, .022, .020))
    channel = [(.051, -.306), (.064, -.306), (.064, -.153), (.061, -.126),
               (.054, -.108), (.049, -.126), (.048, -.295)]
    recess = [(.052, -.303), (.063, -.303), (.063, -.153), (.060, -.126),
              (.054, -.112), (.050, -.126), (.049, -.294)]
    for side in (-1, 1):
        front = front.cut(profile(channel, side * .0176, side * .032))
        add("Fondo del rebaje lateral", profile(recess, side * .0168, side * .0178), DECK)
    add("Plano delantero", front, STEEL)
    add("Transición central", front_cover(
        (-.105, .053, .004, .013, .019, .016),
        (-.048, .053, .005, .013, .018, .016)), DECK)
    add("Marco del terminal", bezel(*MUZZLE[:2], -.324, MUZZLE[2], .035, .034), SATIN)
    add("Sombra del terminal", bezel(*MUZZLE[:2], -.3245, MUZZLE[2] - .0005, .025, .024), SHADOW)

    # El borde satinado recorre el costado frontal y mantiene plana la lectura.
    lip = [(.020, -.309), (.024, -.129), (.018, -.112), (.013, -.129), (.012, -.309)]
    for side in (-1, 1):
        add("Borde de acero", profile(lip, side * .0255, side * .0285), SATIN)
    add("Base superior", box(0, .072, -.233, .027, .006, .145), DECK)
    for z in (-.290, -.269, -.248, -.227, -.206, -.185):
        add("Resalte superior", profile([(.073, z - .007), (.078, z - .004),
                                          (.078, z + .003), (.073, z + .007)],
                                         -.014, .014), STEEL)
    add("Punto de mira", profile([(.073, -.303), (.089, -.298), (.089, -.288),
                                 (.074, -.278)], -.0045, .0045), RAIL)
    add("Inserto delantero", box(0, .086, -.285, .005, .004, .003), AMBER, .65)

    guard = [(-.020, -.122), (-.056, -.116), (-.075, -.102), (-.075, -.035),
             (-.062, -.018), (-.042, -.014), (-.038, -.022), (-.054, -.028),
             (-.064, -.041), (-.064, -.097), (-.055, -.105), (-.020, -.108)]
    add("Guardamonte", profile(guard, -.014, .014), FRAME)
    add("Detalle del guardamonte", profile([(-.019, -.062), (-.021, -.050), (-.038, -.051),
                                             (-.051, -.057), (-.062, -.067), (-.058, -.071),
                                             (-.047, -.064), (-.035, -.061)], -.006, .006), STEEL)

    grip = [(-.019, -.026), (-.019, .049), (-.041, .049), (-.064, .047),
            (-.132, .069), (-.145, .066), (-.147, .009), (-.128, .005),
            (-.089, -.003), (-.056, -.015)]
    panel = [(-.046, -.013), (-.032, .031), (-.063, .039), (-.129, .061),
             (-.139, .054), (-.139, .014), (-.118, .009), (-.074, -.002)]
    add("Empuñadura de grafito", profile(grip, -.022, .022), GRIP, .65)
    for side in (-1, 1):
        add("Cacha lateral", profile(panel, side * .019, side * .025), FLAT, .65)
        badge = [(-.107 + .006 * math.cos(i * math.tau / 8), .025 + .006 * math.sin(i * math.tau / 8))
                 for i in range(8)]
        add("Inserto de la cacha", profile(badge, side * .024, side * .026), RAIL)
    add("Borde de la empuñadura", profile([(-.136, .004), (-.148, .009), (-.147, .067),
                                          (-.137, .070)], -.024, .024), RAIL, .65)

    add("Riel inferior", box(0, -.028, -.198, .037, .007, .120), RAIL)
    for z in (-.242, -.221, -.200, -.179, -.158):
        add("Tramo inferior", box(0, -.031, z, .043, .005, .011), DECK)


def add_slide(document, parts):
    def add(label, shape, color, finish=0.0):
        add_piece(document, parts, "PiezaMovil", label, shape, color, finish)

    slide = shell(
        (-.086, .021, .007, .053, .004), (-.067, .028, .007, .074, .005),
        (.041, .028, .007, .074, .005), (.069, .022, .012, .066, .005))
    grooves = []
    for side in (-1, 1):
        for index in range(9):
            depth = -.056 + index * .009
            grooves.append(profile([
                (.019, depth + .002), (.019, depth + .006), (.063, depth - .001), (.063, depth - .005)],
                side * .0255, side * .031))
            add("Fondo de estría", profile([
                (.023, depth + .0024), (.023, depth + .005), (.060, depth - .001),
                (.060, depth - .0036)], side * .0253, side * .0257), DECK)
    add("Corredera con estrías hundidas", slide.cut(Part.makeCompound(grooves)), STEEL)
    for side in (-1, 1):
        add("Pestaña de perfil bajo", profile([(.057, .014), (.057, .043), (.052, .047),
                                               (.047, .040), (.048, .016)],
                                              side * .026, side * .031), RAIL)
    add("Asiento del punto rojo", box(0, .073, -.023, .040, .003, .048), STEEL)
    add("Remate posterior", profile([(.039, .060), (.038, .074), (.030, .077), (.028, .063)],
                                    -.007, .007), RAIL)


def add_rear_sight(document, parts):
    group = "MiraSerie"
    add_piece(document, parts, group, "Base de alza", box(0, .075, .037, .034, .005, .022), RAIL, 0)
    for side in (-1, 1):
        add_piece(document, parts, group, "Oreja de alza", box(side * .011, .083, .039,
                                                              .009, .012, .015), RAIL, 0)
        add_piece(document, parts, group, "Punto de alza", box(side * .011, .086, .047,
                                                              .003, .003, .002), AMBER, .65)


def add_magazine(document, parts, group, length, display_x):
    _, y, z = MAGAZINE_SEAT
    add_piece(document, parts, group, "Cuerpo del cargador",
              box(display_x, y + (.008 - length) * .5, z + .006, .025, length + .008, .035), FRAME, 0)
    add_piece(document, parts, group, "Talón del cargador",
              box(display_x, y - length + .002, z + .006, .046, .008, .050), GRIP, .65)
    for side in (-1, 1):
        add_piece(document, parts, group, "Franja lateral",
                  box(display_x + side * .0125, y - length * .53, z + .008,
                      .002, length * .60, .010), DECK, 0)


def main():
    root = Path(__file__).resolve().parents[2]
    document = App.newDocument("Condor50")
    parts = {}
    add_body(document, parts)
    add_slide(document, parts)
    add_rear_sight(document, parts)
    add_magazine(document, parts, "Cargador", .117, 0)
    add_magazine(document, parts, "CargadorAmpliado", .154, SPARE_OFFSET)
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
