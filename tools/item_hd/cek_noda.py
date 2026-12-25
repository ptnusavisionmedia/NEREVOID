"""Cari muka berimpit pada model DETAIL (sumber panggang): dua bahan berbeda pada bidang yang sama membuat noda di tekstur.
pakai: blender -b --factory-startup -P cek_noda.py -- [bagi=i/n] [hanya=a,b]"""
import bpy, sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import alat, hp
import i_a, i_b, i_c, i_d
import k3_a, k3_b, k3_c
from mathutils.bvhtree import BVHTree

opsi = dict(a.split("=") for a in sys.argv[sys.argv.index("--") + 1:])
daftar = opsi["hanya"].split(",") if "hanya" in opsi else sorted(alat.ITEM)
if "bagi" in opsi:
    i, n = map(int, opsi["bagi"].split("/"))
    daftar = daftar[i::n]
TITIK = ((1/3, 1/3), (.7, .15), (.15, .7), (.15, .15), (.45, .45))
for nama in daftar:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hp._MAT.clear()
    col = bpy.data.collections.new("c")
    bpy.context.scene.collection.children.link(col)
    alat.bangun(nama, col, False)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    v, p, pem = [], [], []
    for k, o in enumerate(col.all_objects):
        if o.type not in ("MESH", "CURVE", "FONT"):
            continue
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        bahan = o.material_slots[0].material.name if o.material_slots and o.material_slots[0].material else "-"
        d = len(v)
        v += [o.matrix_world @ a.co for a in me.vertices]
        for q in me.polygons:
            p.append([i + d for i in q.vertices])
            pem.append((k, bahan))
        e.to_mesh_clear()
    t = BVHTree.FromPolygons(v, p)
    luas, contoh = 0.0, {}
    for i, q in enumerate(p):
        for s in range(1, len(q) - 1):
            a, b, c = v[q[0]], v[q[s]], v[q[s + 1]]
            n = (b - a).cross(c - a)
            if n.length < 2e-5:
                continue
            ar = n.length / 2
            n.normalize()
            kena = 0
            for u, w in TITIK:
                x = a + (b - a) * u + (c - a) * w
                for loc, nn, j, dist in t.find_nearest_range(x, 0.0003):
                    if pem[j][0] != pem[i][0] and pem[j][1] != pem[i][1] and nn.dot(n) > 0.999 \
                            and ((loc - x) - n * (loc - x).dot(n)).length < 0.00005 and t.ray_cast(x + n * 0.0008, n, 0.03)[0] is None:
                        kena += 1
                        contoh.setdefault((pem[i][1], pem[j][1]), x.copy())
                        break
            luas += ar * kena / 5
    if luas > 0.0001:
        print("NODA %s %.1f cm2 %s" % (nama, luas * 1e4, ["%s~%s (%.3f %.3f %.3f)" % (a, b, x.x, x.z, -x.y) for (a, b), x in list(contoh.items())[:4]]), flush=True)
print("CEK SELESAI", len(daftar))
