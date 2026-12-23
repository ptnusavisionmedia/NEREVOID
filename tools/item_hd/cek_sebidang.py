"""Cari muka yang berimpit (z-fighting) di dalam satu bagian item: searah, jarak < 0,8 mm, dan sama-sama terlihat.
pakai: blender -b --factory-startup -P cek_sebidang.py -- folder_glb [hanya=a,b]"""
import bpy, sys, os, glob
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
hanya = [a.split("=")[1].split(",") for a in argv[1:] if a.startswith("hanya=")]
GAP = 0.0008
for f in sorted(glob.glob(os.path.join(argv[0], "*.glb"))):
    nama = os.path.basename(f)[:-4]
    if hanya and nama not in hanya[0]:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    grup = {}
    for o in bpy.data.objects:
        if o.type == "MESH":
            v, p = grup.setdefault(o.name.split("__")[0], ([], []))
            d = len(v)
            v += [o.matrix_world @ a.co for a in o.data.vertices]
            p += [[i + d for i in q.vertices] for q in o.data.polygons]
    for bg, (v, p) in grup.items():
        t = BVHTree.FromPolygons(v, p)
        luas, contoh = 0.0, None
        for i, q in enumerate(p):
            a, b, c = (v[k] for k in q[:3])
            n = (b - a).cross(c - a)
            if n.length < 2e-6:
                continue
            ar = n.length / 2
            n.normalize()
            kena = 0
            # beberapa titik dalam segitiga
            for u, w in ((1/3, 1/3), (.6, .2), (.2, .6), (.2, .2), (.45, .45), (.1, .45), (.45, .1)):
                x = a + (b - a) * u + (c - a) * w
                for loc, nn, j, dist in t.find_nearest_range(x, GAP):
                    if j != i and nn.dot(n) > 0.999 and ((loc - x) - n * (loc - x).dot(n)).length < 0.00005:
                        # bukan tetangga sebidang yang bersebelahan: titik proyeksi jatuh tepat di atas segitiga lain
                        h = t.ray_cast(x + n * 0.002, n, 0.02)
                        if h[0] is None:
                            kena += 1
                            break
            if kena:
                luas += ar * kena / 7
                contoh = contoh or a
        if luas > 0.00005:
            print("SEBIDANG %s %s %.1f cm2 @(%.3f %.3f %.3f)" % (nama, bg, luas * 1e4, contoh.x, contoh.z, -contoh.y), flush=True)
print("CEK SELESAI")
