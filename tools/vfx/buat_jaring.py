"""Jaring kecil VFX: selongsong, pecahan, potongan daging dan karang. Satu berkas GLB, tiga jaring gabungan.
Warna di vertex color (alfa = logam), nomor varian di UV2.x supaya satu MultiMesh memuat semua varian.
  blender -b --factory-startup --python tools/vfx/buat_jaring.py -- <blend> <glb>"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, noise, Matrix

BLEND, GLB = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)


def putar(profil, seg):
    """Benda putar sumbu X. profil: [(x, r, warna rgba)]"""
    bm = bmesh.new()
    L = bm.loops.layers.float_color.new("Color")
    cincin = []
    for x, r, w in profil:
        cincin.append([bm.verts.new((x, r * math.cos(i * math.tau / seg), r * math.sin(i * math.tau / seg))) for i in range(seg)] if r > 0 else [bm.verts.new((x, 0, 0))])
    for (a, b, p) in zip(cincin, cincin[1:], profil[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            v = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            u = []
            for q in v:
                if q not in u:
                    u.append(q)
            if len(u) > 2:
                f = bm.faces.new(u)
                for l in f.loops:
                    l[L] = p[2]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


KUNINGAN, GELAP, PRIMER = (0.62, 0.40, 0.13, 1), (0.05, 0.035, 0.02, 1), (0.55, 0.36, 0.20, 1)
PLASTIK = (0.33, 0.018, 0.012, 0)


def selongsong(p, r, leher=None, plastik=False):
    h = p / 2
    b = PLASTIK if plastik else KUNINGAN
    k = [(-h, 0, PRIMER), (-h, r * 0.42, PRIMER), (-h, r * 1.03, KUNINGAN), (-h + 0.0013, r * 1.03, KUNINGAN), (-h + 0.0018, r * 0.86, KUNINGAN), (-h + 0.003, r, KUNINGAN)]
    if plastik:
        k += [(-h + p * 0.24, r, KUNINGAN), (-h + p * 0.245, r * 0.965, PLASTIK)]
    if leher:
        k += [(h - p * 0.24, r * 0.95, KUNINGAN), (h - p * 0.14, leher, KUNINGAN), (h, leher, KUNINGAN)]
        r = leher
    else:
        k += [(h, r * 0.97, b)]
    k += [(h, r * 0.82, b), (h - p * 0.35, r * 0.80, GELAP), (h - p * 0.35, 0, GELAP)]
    return putar(k, 10)


def batu(uk, gepeng, benih, warna, lubang=0.0, sub=2):
    rg = random.Random(benih)
    bm = bmesh.new()
    if sub == 0:
        q = [bm.verts.new(Vector((rg.gauss(0, 1), rg.gauss(0, 1), rg.gauss(0, 1))).normalized() * rg.uniform(0.7, 1.1)) for _ in range(9)]
        bmesh.ops.convex_hull(bm, input=q)
    else:
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
        for v in bm.verts:
            n = noise.fractal(v.co * 1.3 + Vector((benih, 0, 0)), 1.0, 2.0, 3)
            c = noise.cell(v.co * 2.4 + Vector((benih, 3, 0)))
            v.co *= 1 + 0.42 * n - lubang * c
    for v in bm.verts:
        v.co = Vector((v.co.x * uk * gepeng[0], v.co.y * uk * gepeng[1], v.co.z * uk * gepeng[2]))
    L = bm.loops.layers.float_color.new("Color")
    for f in bm.faces:
        k = rg.uniform(0.72, 1.12)
        for l in f.loops:
            l[L] = (warna[0] * k, warna[1] * k, warna[2] * k, warna[3])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def sulur(pjg, r, benih):
    """Potongan tentakel melengkung dengan sisi bawah pucat dan bintil pengisap."""
    rg = random.Random(benih)
    bm = bmesh.new()
    L = bm.loops.layers.float_color.new("Color")
    N, S = 9, 7
    ps, cin = Vector((0, 0, 0)), []
    a = rg.uniform(-0.5, 0.5)
    titik = []
    for i in range(N):
        titik.append((ps.copy(), a))
        a += rg.uniform(0.16, 0.40)
        ps = ps + Vector((math.cos(a), 0, math.sin(a))) * pjg / N
    tengah = sum((t[0] for t in titik), Vector()) / N
    for i, (p, a) in enumerate(titik):
        u = i / (N - 1)
        jr = r * (1 - u) ** 0.75 + r * 0.05
        T = Vector((math.cos(a), 0, math.sin(a)))
        B = Vector((0, 1, 0))
        U = T.cross(B)
        cin.append([bm.verts.new(p - tengah + (B * math.cos(s * math.tau / S) + U * math.sin(s * math.tau / S)) * jr * (1.16 if s == 2 and i % 2 else 1.0)) for s in range(S)])
    for i in range(N - 1):
        for s in range(S):
            f = bm.faces.new((cin[i][s], cin[i][(s + 1) % S], cin[i + 1][(s + 1) % S], cin[i + 1][s]))
            w = (0.34, 0.30, 0.25, 0) if s in (1, 2) else (0.045, 0.115, 0.115, 0)
            for l in f.loops:
                l[L] = w
    for c, w in ((cin[0], (0.10, 0.20, 0.19, 0)), (cin[-1], (0.05, 0.1, 0.1, 0))):
        f = bm.faces.new(c)
        for l in f.loops:
            l[L] = w
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def gabung(nama, daftar, halus):
    me = bpy.data.meshes.new(nama)
    semua = bmesh.new()
    for i, bm in enumerate(daftar):
        t = bpy.data.meshes.new("t")
        u0, u1 = bm.loops.layers.uv.new("UVMap"), bm.loops.layers.uv.new("Varian")
        for f in bm.faces:
            f.smooth = halus[i]
            for l in f.loops:
                l[u0].uv = (0.5, 0.5)
                l[u1].uv = (i, 1.0 - 0.0)
        bm.to_mesh(t)
        semua.from_mesh(t)
        bm.free()
    semua.to_mesh(me)
    m = bpy.data.materials.new("efek")
    me.materials.append(m)
    o = bpy.data.objects.new(nama, me)
    bpy.context.scene.collection.objects.link(o)
    me.calc_loop_triangles()
    print("JARING", nama, len(daftar), "varian", len(me.loop_triangles), "segitiga", [tuple(round(x, 3) for x in o.dimensions)])


gabung("selongsong", [selongsong(0.0192, 0.0049), selongsong(0.060, 0.0101, plastik=True), selongsong(0.0447, 0.0047, leher=0.0031)], [True, True, True])
gabung("pecahan", [
    batu(0.011, (1.4, 0.8, 0.28), 1, (0.38, 0.37, 0.36, 1), sub=0),                 # 0 serpih logam
    batu(0.020, (1.1, 0.9, 0.8), 2, (0.40, 0.39, 0.36, 0), sub=0),                  # 1 beton
    batu(0.013, (1.0, 1.2, 0.7), 3, (0.33, 0.32, 0.30, 0), sub=0),                  # 2 beton kecil
    batu(0.022, (1.5, 0.8, 0.10), 4, (0.42, 0.58, 0.60, 1), sub=0)], [False] * 4)   # 3 kaca
gabung("daging", [
    sulur(0.17, 0.017, 3), sulur(0.11, 0.013, 8),                                   # 0,1 potongan tentakel
    batu(0.055, (1.2, 0.9, 0.8), 5, (0.42, 0.24, 0.17, 0), 0.18, 2),                # 2 karang besar
    batu(0.032, (1.0, 1.3, 0.8), 6, (0.50, 0.32, 0.22, 0), 0.16, 1),                # 3 karang kecil
    batu(0.040, (1.5, 1.0, 0.25), 7, (0.055, 0.13, 0.125, 0), 0.0, 1)],             # 4 serpih selaput
    [True, True, False, False, True])
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", export_yup=True, export_materials="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False)
