"""Exporta el SVD con la mira de serie como malla intercambiable."""
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
stock_names = {
    "Puente de óptica", "Montura", "Tubo de mira", "Ocular engomado", "Reflejo ocular",
    "Reflejo frontal", "Anillo de mira", "Torreta superior", "Corona superior",
    "Torreta lateral", "Marca de óptica",
}
body = bpy.data.collections["Cuerpo"]
stock = bpy.data.collections.get("MiraSerie")
if stock is None:
    stock = bpy.data.collections.new("MiraSerie")
    bpy.context.scene.collection.children.link(stock)
    for item in list(body.objects):
        if item.name.split(".")[0] in stock_names:
            stock.objects.link(item)
            body.objects.unlink(item)
    assert len(stock.objects) == 15
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)

seat = Vector((0, .238, -.038))
export = []
for name in ("Cuerpo", "MiraSerie", "PiezaMovil", "Cargador", "CargadorAmpliado"):
    group = bpy.data.collections[name]
    bpy.ops.object.select_all(action="DESELECT")
    for item in group.objects:
        if name in ("Cargador", "CargadorAmpliado"):
            item.location -= seat
        item.hide_set(False)
        item.hide_render = False
        item.select_set(True)
    bpy.context.view_layer.objects.active = next(iter(group.objects))
    bpy.ops.object.join()
    item = bpy.context.object
    item.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    export.append(item)
for item in export:
    item.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ROOT / "assets/weapons/svd.glb"),
                         export_format="GLB", use_selection=True, export_animations=False,
                         export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
