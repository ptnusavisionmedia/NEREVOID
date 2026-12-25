"""Satu .blend berisi semua makhluk (tekstur dikemas di dalam), berjajar.
pakai: blender -b --factory-startup -P gabung_blend.py -- folder_keluaran berkas.blend"""
import bpy, sys, os
D, tujuan = sys.argv[sys.argv.index("--") + 1:]
if os.path.exists(tujuan) and "makhluk_v3" not in os.path.basename(tujuan):
    raise SystemExit("berkas sudah ada: " + tujuan)
bpy.ops.wm.read_factory_settings(use_empty=True)
x = 0.0
for nama, lebar in (("awak_a", 1.4), ("awak_b", 1.4), ("awak_c", 1.4), ("selam_berat", 1.7), ("pemburu", 1.7), ("anakan", 1.6), ("induk", 7.0)):
    with bpy.data.libraries.load(os.path.join(D, "blend", nama + ".blend")) as (a, b):
        b.collections = [nama]
    kol = b.collections[0]
    bpy.context.scene.collection.children.link(kol)
    x += lebar / 2
    akar = bpy.data.objects.new(nama, None)
    kol.objects.link(akar)
    akar.location.x = x
    for o in list(kol.objects):
        if o.parent is None and o is not akar:
            o.parent = akar
    x += lebar / 2
for im in bpy.data.images:
    if im.packed_file is None and im.source == "FILE":
        im.pack()
os.makedirs(os.path.dirname(tujuan), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=tujuan, compress=True)
print("BLEND", tujuan, len(bpy.data.objects), [i.name for i in bpy.data.images if not i.packed_file])
