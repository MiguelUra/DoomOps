"""Modelo decorativo del Quiebre y sus variantes para DoomOps."""

import FreeCAD as App
import Part

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from freecad_asset import add_piece, bezel, box, export_glb, profile, shell


# Proporciones artísticas del viewmodel de Godot.
MAGAZINE_SEAT = (0, -.231, -.253)
SPARE_OFFSET = .152
MUZZLE = (0, .011, -.595)
SAND = "968674"
CHAMFER = "b3a18a"
GRAY = "3f4645"
DARK = "2e3536"
RUBBER = "353a37"
STEEL = "5e6764"
INK = "20292b"
NOTE = "c39251"


def add_body(document, parts):
    def add(label, shape, color, finish=.65):
        add_piece(document, parts, "Cuerpo", label, shape, color, finish)

    add("Viga superior", shell(
        (-.530, .038, -.022, .082, .008), (-.514, .046, -.031, .095, .010),
        (.065, .046, -.036, .095, .010), (.100, .034, -.022, .080, .008)), SAND)
    add("Morro corto", shell(
        (-.540, .037, -.057, .066, .009), (-.524, .046, -.074, .077, .010),
        (-.385, .045, -.076, .075, .008)), SAND)
    add("Frente achaflanado", shell(
        (-.552, .031, -.054, .071, .009), (-.536, .043, -.066, .080, .011)), STEEL)
    add("Terminal de grafito", bezel(*MUZZLE[:2], -.548, -.594, .041, .036), DARK, 0)
    add("Cara oscura del terminal", bezel(*MUZZLE[:2], -.593, MUZZLE[2], .025, .022), INK, 0)
    add("Panel lateral oscuro", profile([(.055, -.395), (.062, -.369), (.061, -.304),
                                         (.030, -.304), (.030, -.392)], .044, .049), INK, 0)

    belly = [(.013, -.432), (.035, -.286), (.027, -.183), (-.017, -.145),
             (-.105, -.106), (-.200, -.062), (-.218, -.082), (-.235, -.194),
             (-.238, -.270), (-.225, -.297), (-.185, -.320), (-.092, -.375),
             (-.070, -.403), (-.068, -.432)]
    add("Carcasa descendente", profile(belly, -.040, .040), SAND)
    flank = [(.013, -.397), (.021, -.277), (.013, -.188), (-.027, -.160),
             (-.125, -.115), (-.203, -.084), (-.218, -.105), (-.223, -.191),
             (-.222, -.265), (-.207, -.285), (-.158, -.307), (-.089, -.349),
             (-.061, -.377)]
    lip = [(-.177, -.323), (-.221, -.299), (-.239, -.272), (-.240, -.209),
           (-.231, -.174), (-.222, -.211), (-.222, -.269), (-.207, -.287)]
    for side in (-1, 1):
        add("Panel lateral descendente", profile(flank, side * .036, side * .044), SAND)
        add("Refuerzo inferior", profile(lip, side * .036, side * .044), CHAMFER)
        ribbon = [(.080, -.511), (.081, .054), (.067, .080), (.049, .063),
                  (.047, -.159), (.056, -.192), (.051, -.360), (.056, -.510)]
        add("Banda superior", profile(ribbon, side * .039, side * .047), CHAMFER)
        panel = [(-.041, -.326), (-.034, -.297), (-.060, -.275), (-.190, -.206),
                 (-.203, -.209), (-.210, -.228), (-.193, -.249), (-.072, -.312)]
        add("Acento largo", profile(panel, side * .043, side * .046), GRAY)
        for y, z in ((.032, -.470), (.026, -.319), (.038, -.115), (-.190, -.138), (-.213, -.254)):
            cap = [(y + .009 * math.cos(i * math.tau / 8), z + .009 * math.sin(i * math.tau / 8))
                   for i in range(8)]
            add("Inserto lateral", profile(cap, side * .039, side * .048), STEEL, 0)
        add("Marca de cobre", profile([(-.052, -.235), (-.049, -.217), (-.061, -.201),
                                        (-.074, -.219), (-.067, -.237)], side * .043, side * .047),
            NOTE, 0)

    grip = [(-.021, -.024), (-.027, .066), (-.058, .062), (-.112, .075),
            (-.180, .106), (-.204, .076), (-.217, .037), (-.203, .014),
            (-.154, -.001), (-.072, -.035)]
    add("Empuñadura trasera", profile(grip, -.026, .026), RUBBER)
    for side in (-1, 1):
        insert = [(-.055, .020), (-.047, .048), (-.067, .059), (-.158, .085),
                  (-.183, .067), (-.189, .034), (-.169, .020), (-.086, -.005)]
        add("Cacha trasera", profile(insert, side * .023, side * .030), GRAY)
    add("Puente inferior inclinado", profile(
        [(-.192, -.099), (-.207, -.062), (-.195, .043), (-.192, .083),
         (-.216, .057), (-.234, -.053), (-.226, -.108)], -.026, .026), SAND)
    add("Arco central", profile([(-.039, -.153), (-.093, -.128), (-.103, -.096),
                                 (-.093, -.040), (-.083, -.033), (-.082, -.052),
                                 (-.090, -.098), (-.083, -.117), (-.039, -.137)],
                                -.012, .012), GRAY, 0)
    add("Detalle central", profile([(-.026, -.087), (-.027, -.062), (-.064, -.062),
                                    (-.081, -.080), (-.071, -.090)], -.006, .006), DARK)

    add("Soporte de cadera delantera", box(0, -.069, -.426, .072, .022, .149), GRAY)
    for z in (-.486, -.463, -.440, -.417, -.394, -.371):
        add("Listón inferior", box(0, -.081, z, .072, .010, .014), DARK, 0)
    add("Riel superior", box(0, .092, -.220, .057, .013, .599), DARK, 0)
    for index in range(24):
        z = .057 - .024 * index
        tooth = [(.097, z - .008), (.107, z - .005), (.107, z + .005), (.097, z + .009)]
        add("Tramo superior", profile(tooth, -.030, .030), GRAY, 0)

    add("Arranque de culata", shell((.069, .036, -.018, .073, .007),
                                   (.123, .035, -.022, .070, .007)), GRAY)
    add("Lomo de culata", profile([(.062, .107), (.066, .292), (.046, .323),
                                  (-.008, .350), (-.026, .321), (.010, .281),
                                  (.018, .119)], -.025, .025), SAND)
    add("Puntal de culata", profile([(-.013, .294), (-.029, .326), (-.159, .364),
                                    (-.182, .338), (-.156, .310), (-.038, .276)],
                                   -.021, .021), GRAY)
    add("Marco trasero", profile([(.009, .338), (-.009, .369), (-.167, .379),
                                  (-.198, .356), (-.194, .329), (-.169, .342),
                                  (-.035, .335)], -.033, .033), SAND)
    add("Cantonera", profile([(.014, .364), (.000, .385), (-.183, .389),
                               (-.201, .371), (-.193, .352), (-.170, .366),
                               (-.010, .356)], -.037, .037), RUBBER)
    for y in (-.019, -.049, -.079, -.109, -.139, -.169):
        add("Textura posterior", box(0, y, .381, .061, .008, .010), DARK)


def add_sights(document, parts):
    def add(label, shape, color):
        add_piece(document, parts, "MiraSerie", label, shape, color, 0)

    for z in (.041, -.471):
        add("Base de mira", box(0, .110, z, .058, .012, .048), DARK)
    for side in (-1, 1):
        add("Marco de alza", box(side * .018, .133, .041, .010, .036, .015), GRAY)
        add("Protección frontal", box(side * .017, .131, -.471, .008, .025, .023), GRAY)
    add("Travesaño de alza", box(0, .147, .041, .041, .008, .015), GRAY)
    add("Punto delantero", box(0, .127, -.471, .007, .020, .013), STEEL)
    add("Referencia ámbar", box(0, .132, -.464, .005, .004, .002), NOTE)


def add_magazine(document, parts, group, length, display_x):
    _, y, z = MAGAZINE_SEAT
    end = z + .34 * length
    contour = [(y + .016, z - .025), (y + .016, z + .028), (y - length + .010, end + .034),
               (y - length, end + .023), (y - length + .001, end - .024),
               (y - length + .014, end - .031)]
    add_piece(document, parts, group, "Cargador inclinado",
              profile(contour, display_x - .021, display_x + .021), GRAY, .65)
    add_piece(document, parts, group, "Talón facetado",
              box(display_x, y - length + .003, end + .003, .051, .013, .065), DARK, .65)
    for side in (-1, 1):
        add_piece(document, parts, group, "Banda del cargador",
                  profile([(y - .035, z + .008), (y - .036, z + .022),
                           (y - length + .023, end + .029), (y - length + .023, end + .016)],
                          display_x + side * .020, display_x + side * .023), STEEL, 0)


def main():
    root = Path(__file__).resolve().parents[2]
    document = App.newDocument("Quiebre")
    parts = {}
    add_body(document, parts)
    add_sights(document, parts)
    add_magazine(document, parts, "Cargador", .118, 0)
    add_magazine(document, parts, "CargadorAmpliado", .169, SPARE_OFFSET)
    add_piece(document, parts, "PiezaMovil", "Detalle móvil",
              box(-.046, .021, -.377, .014, .026, .060), DARK, 0)
    add_piece(document, parts, "PiezaMovil", "Tope visual",
              box(-.052, .021, -.350, .016, .019, .021), STEEL, 0)
    document.recompute()
    if App.GuiUp:
        import FreeCADGui as Gui
        view = Gui.activeDocument().activeView()
        view.viewAxonometric()
        view.fitAll()
    document.saveAs(str(root / "art_source/quiebre/quiebre.FCStd"))
    export_glb(root / "assets/weapons/quiebre.glb", parts, {
        "Cargador": MAGAZINE_SEAT,
        "CargadorAmpliado": (SPARE_OFFSET, MAGAZINE_SEAT[1], MAGAZINE_SEAT[2]),
    })
    return 0


if __name__ == "__main__":
    sys.exit(main())
