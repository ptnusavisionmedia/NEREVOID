"""Cari bagian yang melayang: tiap pulau mesh harus menyentuh pulau lain dalam bagian yang sama.
pakai: blender -b --factory-startup -P cek_layang.py -- folder_glb [hanya=a,b]"""
import bpy, bmesh, sys, os, glob
from mathutils.bvhtree import BVHTree
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
hanya = [a.split("=")[1].split(",") for a in argv[1:] if a.startswith("hanya=")]
TOL = 0.006


def pulau(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.transform(o.matrix_world)
    # gltf memecah verteks di sambungan UV: satukan dulu
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bm.verts.ensure_lookup_table()
    sudah = set()
    for v in bm.verts:
        if v in sudah:
            continue
        tumpuk, isi = [v], [v]
        sudah.add(v)
        while tumpuk:
            a = tumpuk.pop()
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in sudah:
                    sudah.add(b)
                    tumpuk.append(b)
                    isi.append(b)
        faces = {f for a in isi for f in a.link_faces}
        if not faces:
            continue
        idx = {a: i for i, a in enumerate(isi)}
        co = [a.co.copy() for a in isi]
        yield co, BVHTree.FromPolygons(co, [[idx[a] for a in f.verts] for f in faces]), \
            [f.calc_center_median() for f in faces]
    bm.free()


def nempel(a, b):
    lo = [max(min(p[i] for p in a[0]), min(p[i] for p in b[0])) for i in range(3)]
    hi = [min(max(p[i] for p in a[0]), max(p[i] for p in b[0])) for i in range(3)]
    if any(lo[i] - hi[i] > TOL for i in range(3)):
        return False
    if a[1].overlap(b[1]):
        return True
    for x, y in ((a, b), (b, a)):
        for p in x[0] + x[2]:
            h = y[1].find_nearest(p, TOL)
            if h[0] is not None:
                return True
    return False


for f in sorted(glob.glob(os.path.join(argv[0], "*.glb"))):
    nama = os.path.basename(f)[:-4]
    if hanya and nama not in hanya[0]:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    grup = {}
    for o in bpy.data.objects:
        if o.type == "MESH":
            grup.setdefault(o.name.split("__")[0], []).extend(pulau(o))
    for bg, isi in grup.items():
        induk = list(range(len(isi)))

        def akar(i):
            while induk[i] != i:
                induk[i] = induk[induk[i]]
                i = induk[i]
            return i
        for i in range(len(isi)):
            for j in range(i + 1, len(isi)):
                if akar(i) != akar(j) and nempel(isi[i], isi[j]):
                    induk[akar(i)] = akar(j)
        kel = {}
        for i in range(len(isi)):
            kel.setdefault(akar(i), []).extend(isi[i][0])
        if len(kel) > 1:
            k = sorted(kel.values(), key=len, reverse=True)
            info = []
            for pts in k[1:5]:
                c = sum(pts, Vector()) / len(pts)
                info.append("(%.3f %.3f %.3f)n%d" % (c.x, c.z, -c.y, len(pts)))
            print("LAYANG", nama, bg, len(kel), "kelompok; lepas:", " ".join(info), flush=True)
print("CEK SELESAI")
