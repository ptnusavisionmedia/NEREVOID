"""Alat bersama benda V3 (k3_*): bahan bersekala kecil, pembuat bentuk bersegi terkendali, tangan, dan poros bagian.
Benda bermuka ditulis menghadap +Z lalu diputar 180 derajat (kontrak V3: depan = -Z Godot).
POROS[benda][bagian] = daftar titik poros pada badan 'utuh', koordinat Godot."""
import math, functools
import bpy, bmesh
from mathutils import Matrix, Vector, noise
import alat, hp
from hp import N, srgb, _trs

POROS = {}
_nama = [None]
_sudut = [0]
_kaya = [False]      # True: hampir semua bevel dan lebih banyak sisi ikut ke mesh game (senjata)


def benda(batas, tekstur, wilayah, ulur=0.003, balik=True, renggang=(0.00085, 0.0011), kaya=False, bobot=""):
    def f(fn):
        nm = fn.__name__

        @functools.wraps(fn)
        def jalan(m):
            _nama[0], _sudut[0], _kaya[0] = nm, 180 if balik else 0, kaya
            POROS[nm] = {}
            with m.grup((0, 0, 0), (0, _sudut[0], 0)):
                fn(m)
        alat.ITEM[nm] = (jalan, batas, tekstur, wilayah)
        alat.ULUR[nm] = ulur
        if bobot:      # muka, atas, dua (depan-belakang); muka benda = +Y Blender
            alat.BOBOT[nm] = {"muka": [(0, 1, 0)], "atas": [(0, 0, 1)], "dua": [(0, 1, 0), (0, -1, 0)], "muka-atas": [(0, 1, 0), (0, 0, 1)]}[bobot]
        alat.RENGGANG[nm] = renggang
        return fn
    return f


class bg:
    """bagian bergerak; poros = letak titik asalnya pada badan (boleh beberapa)"""
    def __init__(self, m, nama, *poros):
        self.m, self.b = m, m.bagian(nama)
        t = -1 if _sudut[0] else 1
        POROS[_nama[0]][nama] = [[round(t * p[0], 4), round(p[1], 4), round(t * p[2], 4)] for p in poros]

    def __enter__(self):
        self.b.__enter__()
        self.g = self.m.grup((0, 0, 0), (0, _sudut[0], 0))
        self.g.__enter__()

    def __exit__(self, *a):
        self.g.__exit__()
        self.b.__exit__()


# ------------------------------------------------------------------ bahan
WARNA = {"hitam": 0x1B1C1E, "arang": 0x222427, "abu": 0x5E656A, "muda": 0xA2A8A8, "putih": 0xD2CFC4, "krem": 0xB9AD8C, "olive": 0x4E5636,
         "merah": 0x97201A, "oranye": 0xC95A17, "kuning": 0xCB961A, "biru": 0x24508A, "hijau": 0x2F6B45, "toska": 0x3F6E66, "papan": 0x1B434D, "coklat": 0x5A3218,
         "baja": 0x9DA0A3, "gelap": 0x45484C, "parker": 0x3A3D41, "krom": 0xCDD1D5, "kuningan": 0xB9923F, "tembaga": 0xAE6238, "timah": 0x5A5D60,
         "seragam": 0x2E3B47, "sarung": 0x33342F, "sarung2": 0x34362F, "kain": 0xC9C4B4, "kanvas": 0x5B5A3E, "tali": 0x9A8456}


def _aus(n, d, aus, karat, s, r, logam):
    """warna dasar + noda, rusuk terkelupas, karat halus, debu celah. balik: warna, kelupas, karat"""
    w = n.campur(n.ramp(n.noise(11 * s), 0.3, 0.72), d, tuple(c * 0.7 for c in d[:3]) + (1,))
    pecah = n.noise(95 * s, 9, 0.7)
    kel = n.ramp(n.math("ADD", n.math("MULTIPLY", n.tepi(r), 0.6 * aus), pecah, False), 0.80, 0.86)
    kr = n.ramp(n.math("MULTIPLY", n.ramp(n.noise(9 * s), 0.45, 0.72), n.noise(75 * s, 10, 0.74)), 0.40 / max(karat, 0.05), 0.45 / max(karat, 0.05))
    kw = n.campur(n.ramp(n.noise(130 * s), 0.35, 0.65), srgb(0x34190D), srgb(0x7A3A17))
    w = n.campur(kel, w, logam)
    w = n.campur(kr, w, kw)
    w = n.campur(n.math("MULTIPLY", n.celah(0.012 / s), 0.7), w, srgb(0x14100B))
    return w, kel, kr


def m_catk(nama, hx, aus=1.0, karat=0.8, s=1.0, rough=0.42):
    n = N(nama)
    w, kel, kr = _aus(n, srgb(hx), aus, karat, s, 0.0016 / s, srgb(0x6A6864))
    rg = n.math("ADD", n.math("MULTIPLY", n.noise(28 * s, 5), 0.3), n.math("ADD", n.math("MULTIPLY", kr, 0.35), rough - 0.12))
    nor = n.bump(n.noise(420 * s, 2), 0.08, 0.0005)
    nor = n.bump(n.math("SUBTRACT", kr, kel, False), 0.4, 0.0006, nor)
    return n.pakai(w, rg, n.math("MULTIPLY", kel, 0.8), nor)


def m_logamk(nama, hx, rough=0.35, aus=1.0, karat=0.5, s=1.0, sikat=0.15):
    n = N(nama)
    d = srgb(hx)
    terang = tuple(min(0.75, c * 1.7 + 0.10) for c in d[:3]) + (1,)
    w, kel, kr = _aus(n, d, aus, karat, s, 0.0013 / s, terang)
    gores = n.noise(60 * s, 6, 0.6, n.koordinat((1, 9, 9)))
    rg = n.math("ADD", n.math("MULTIPLY", gores, sikat), n.math("ADD", n.math("MULTIPLY", kr, 0.45), rough - 0.05))
    rg = n.math("ADD", rg, n.math("MULTIPLY", n.ramp(n.noise(17 * s), 0.45, 0.7), 0.14))
    mt = n.math("SUBTRACT", 1.0, n.math("MULTIPLY", kr, 0.8))
    return n.pakai(w, rg, mt, n.bump(n.noise(380 * s, 3), 0.07, 0.0005))


def m_poli(nama, hx, rough=0.55, bintik=False, s=1.0):
    n = N(nama)
    d = srgb(hx)
    w = n.campur(n.ramp(n.noise(13 * s), 0.3, 0.7), d, tuple(c * 0.75 for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.tepi(0.0018 / s), 0.35), w, tuple(min(1, c * 1.9 + 0.05) for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.celah(0.01 / s), 0.7), w, srgb(0x0D0B08))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(6 * s, 9, 0.7), 0.52, 0.75), 0.25), w, srgb(0x5C5546))
    nor = n.bump(n.noise(500 * s, 2), 0.12, 0.0004)
    if bintik:
        v = n.node("ShaderNodeTexVoronoi")
        n.link(n.koordinat(), v.inputs["Vector"])
        v.inputs["Scale"].default_value = 520 * s
        nor = n.bump(n.math("SUBTRACT", 1.0, v.outputs["Distance"]), 0.7, 0.0008, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(30 * s), 0.25), rough - 0.12), 0.0, nor)


def m_kaink(nama, hx, s=1.0, kerut=0.35, tenun=900, rough=0.85):
    n = N(nama)
    d = srgb(hx)
    w = n.campur(n.ramp(n.noise(16 * s), 0.3, 0.7), d, tuple(c * 0.62 for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.tepi(0.003 / s), 0.4), w, tuple(min(1, c * 1.7 + 0.03) for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.celah(0.015 / s), 0.8), w, srgb(0x0C0A08))
    w = n.campur(n.math("MULTIPLY", n.ramp(n.noise(7 * s, 9, 0.7), 0.5, 0.72), 0.35), w, srgb(0x3B3022))
    nor = n.bump(n.noise(48 * s, 5, 0.6), kerut, 0.004)
    for a in ("X", "Z"):
        g = n.node("ShaderNodeTexWave", bands_direction=a)
        n.link(n.koordinat(), g.inputs["Vector"])
        g.inputs["Scale"].default_value = tenun * s / 6.28
        nor = n.bump(g.outputs["Fac"], 0.25, 0.0004, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(25 * s), 0.2), rough - 0.1), 0.0, nor)


def m_kulitk(nama, hx, rough=0.55):
    n = N(nama)
    d = srgb(hx)
    w = n.campur(n.ramp(n.noise(18), 0.3, 0.7), d, tuple(c * 0.6 for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.tepi(0.004), 0.5), w, tuple(min(1, c * 2.4 + 0.02) for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.celah(0.012), 0.85), w, srgb(0x060505))
    v = n.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
    n.link(n.koordinat(), v.inputs["Vector"])
    v.inputs["Scale"].default_value = 620
    nor = n.bump(n.noise(70, 5, 0.6), 0.45, 0.002)
    nor = n.bump(n.ramp(v.outputs[0], 0.0, 0.16), 0.22, 0.0003, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(32), 0.28), rough - 0.12), 0.0, nor)


def m_karang(nama, a, b, c, basah=0.45):
    """jaringan karang: dasar gelap, puncak pucat, pori"""
    n = N(nama)
    t = n.noise(3.4, 10, 0.68)
    w = n.campur(n.ramp(t, 0.35, 0.62), srgb(a), srgb(b))
    w = n.campur(n.tepi(0.02), w, srgb(c))
    v = n.node("ShaderNodeTexVoronoi")
    n.link(n.koordinat(), v.inputs["Vector"])
    v.inputs["Scale"].default_value = 75
    pori = n.math("MAXIMUM", n.ramp(v.outputs["Distance"], 0.05, 0.40), n.ramp(n.noise(4), 0.40, 0.55))
    w = n.campur(n.math("MULTIPLY", n.math("SUBTRACT", 1.0, pori), 0.75), w, srgb(0x160B0C))
    w = n.campur(n.math("MULTIPLY", n.celah(0.09), 0.9), w, srgb(0x0E0809))
    nor = n.bump(n.noise(38, 9, 0.65), 0.5, 0.008)
    nor = n.bump(pori, 0.8, 0.006, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(14), 0.4), basah - 0.15), 0.0, nor)


KAYU = {"": 0x8A6238, "tua": 0x5C3C22}


def _bahan(spec):
    """c=cat, l=logam, p=plastik/polimer, b=polimer berbintik, k=kain, s=kulit sarung; contoh 'k3c:merah'"""
    j, _, b = spec.partition(":")
    nm = "nv_" + spec.replace(":", "_")
    j = j[2:]
    if j == "c":
        return m_catk(nm, WARNA[b])
    if j == "C":          # benda besar: noda lebih lebar, karat lebih banyak
        return m_catk(nm, WARNA[b], 1.0, 1.05, 0.32, 0.46)
    if j == "l":
        g = {"krom": (0.16, 0.5, 0.15), "parker": (0.42, 1.0, 0.18), "kuningan": (0.27, 0.8, 0.25), "tembaga": (0.32, 0.8, 0.2), "gelap": (0.4, 1.0, 0.4)}
        r, a, k = g.get(b, (0.32, 0.8, 0.5))
        return m_logamk(nm, WARNA[b], r, a, k)
    if j == "t":          # logam tua berkarat
        return m_logamk(nm, WARNA[b], 0.5, 1.0, 1.15)
    if j == "p":
        return m_poli(nm, WARNA[b])
    if j == "P":
        return m_poli(nm, WARNA[b], 0.32)
    if j == "b":
        return m_poli(nm, WARNA[b], 0.62, True)
    if j == "k":
        return m_kaink(nm, WARNA[b])
    if j == "s":
        return m_kulitk(nm, WARNA[b])
    if j == "karang":
        return {"": lambda: m_karang(nm, 0x3A1F22, 0x6E4640, 0xB99A7E), "pucat": lambda: m_karang(nm, 0x6B5145, 0xA58B70, 0xD8CBAE),
                "daging": lambda: m_karang(nm, 0x3B0F12, 0x6A2320, 0x9C5546, 0.3)}[b]()
    raise KeyError(spec)


_mat_lama = hp.mat


def _mat(spec):
    if not spec.startswith("k3"):
        return _mat_lama(spec)
    if spec not in hp._MAT:
        hp._MAT[spec] = _bahan(spec)
    return hp._MAT[spec]


hp.mat = _mat


# ------------------------------------------------------------------ bentuk
def jadi(m, spec, bm, xf=Matrix(), bev=0.0, sudut=40, lo=False, arah=True):
    """lo=True: bevel satu ruas ikut ada pada mesh game"""
    if m._lewati():
        bm.free()
        return None
    if arah:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(m.nama)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    ada = bev > 0 and (lo or not m.ringan or (_kaya[0] and bev >= 0.0007))
    if not ada:
        me.set_sharp_from_angle(angle=math.radians(sudut))
    ob = m._obj(spec, me, xf)
    if ada:
        md = ob.modifiers.new("b", "BEVEL")
        md.width, md.segments, md.limit_method, md.angle_limit = bev, 1 if m.ringan else 3, "ANGLE", math.radians(34)
        md.harden_normals = not m.ringan
        md.use_clamp_overlap = True
    return ob


def sisi(m, lo, hi):
    if not m.ringan:
        return hi
    return min(hi, int(lo * 1.5)) if _kaya[0] and lo >= 7 else lo


def kt(m, spec, pos, size, bev=0.001, rot=(0, 0, 0), lo=False, lancip=None):
    """balok; lancip=(sx, sz) skala muka atas"""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        if lancip and v.co.y > 0:
            v.co.x *= lancip[0]
            v.co.z *= lancip[1]
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return jadi(m, spec, bm, _trs(pos, rot), min(bev, min(size) * 0.45), 40, lo)


def pr(m, spec, pts, lebar, sumbu="x", pos=(0, 0, 0), bev=0.001, rot=(0, 0, 0), lo=False):
    """prisma: x: pts (z,y); z: pts (x,y); y: pts (x,z)"""
    def v3(u, v, w):
        return {"x": (w, v, u), "z": (u, v, w), "y": (u, w, v)}[sumbu]
    bm = bmesh.new()
    a = [bm.verts.new(v3(u, v, -lebar / 2)) for u, v in pts]
    b = [bm.verts.new(v3(u, v, lebar / 2)) for u, v in pts]
    bm.faces.new(a)
    bm.faces.new(b)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((a[i], a[j], b[j], b[i]))
    return jadi(m, spec, bm, _trs(pos, rot), bev, 34, lo)


PUTAR = {"z": Matrix(), "y": Matrix.Rotation(-math.pi / 2, 4, "X"), "x": Matrix.Rotation(math.pi / 2, 4, "Y")}


def sl(m, spec, pos, r, h, sumbu="y", bev=0.0008, lo=10, hi=40, r2=None, rot=(0, 0, 0), lob=False):
    """silinder dengan jumlah sisi versi ringan yang ditentukan"""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sisi(m, lo, hi), radius1=r, radius2=r if r2 is None else r2, depth=h)
    return jadi(m, spec, bm, _trs(pos, rot) @ PUTAR[sumbu], min(bev, r * 0.45, h * 0.45), 46, lob)


def bb(m, spec, pos, pts, lo=12, hi=48, sumbu="y", rot=(0, 0, 0), sudut=40, tutup=True):
    """benda bubut [(radius, tinggi)]"""
    seg = sisi(m, lo, hi)
    bm = bmesh.new()
    ring = [[bm.verts.new((r * math.cos(math.tau * i / seg), h, r * math.sin(math.tau * i / seg))) for i in range(seg)] for r, h in pts]
    for a, b in zip(ring, ring[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if tutup:
        bm.faces.new(ring[0])
        bm.faces.new(ring[-1])
    putar = {"y": Matrix(), "z": Matrix.Rotation(math.pi / 2, 4, "X"), "x": Matrix.Rotation(-math.pi / 2, 4, "Z")}[sumbu]
    return jadi(m, spec, bm, _trs(pos, rot) @ putar, 0, sudut)


def halus_jalur(pts, bagi):
    """Catmull-Rom"""
    P = [Vector(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for k in range(bagi):
            t = k / bagi
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(P[-2])
    return out


def tb(m, spec, pts, r, lo=6, hi=16, tutup=True, cincin=False, pipih=1.0, atas=(0, 1, 0), geser=None, sudut=60):
    """tabung sepanjang titik; r angka atau daftar; pipih = perbandingan sumbu 'atas'; geser(i, sudut) -> pengali radius"""
    P = [Vector(p) for p in pts]
    n = len(P)
    seg = lo if m.ringan else hi
    R = r if isinstance(r, (list, tuple)) else [r] * n
    bm = bmesh.new()
    ring = []
    u = Vector(atas)
    for i in range(n):
        a, b = (P[i - 1], P[(i + 1) % n]) if cincin else (P[max(i - 1, 0)], P[min(i + 1, n - 1)])
        t = (b - a).normalized()
        u = (u - t * u.dot(t))
        if u.length < 1e-4:
            u = t.orthogonal()
        u.normalize()
        w = t.cross(u)
        ring.append([bm.verts.new(P[i] + (u * math.cos(math.tau * k / seg) * pipih + w * math.sin(math.tau * k / seg))
                                  * R[i] * (geser(i, math.tau * k / seg) if geser else 1)) for k in range(seg)])
    for i in range(n if cincin else n - 1):
        a, b = ring[i], ring[(i + 1) % n]
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if tutup and not cincin:
        bm.faces.new(ring[0])
        bm.faces.new(ring[-1])
    return jadi(m, spec, bm, Matrix(), 0, sudut)


def cincin(m, spec, pos, R, r, sumbu="y", lo=(12, 4), hi=(56, 14), rot=(0, 0, 0), busur=None):
    n = lo[0] if m.ringan else hi[0]
    a0, a1 = (math.radians(x) for x in (busur or (0, 360)))
    k = n if busur is None else n + 1
    e = {"y": lambda c, s: (c, 0, s), "z": lambda c, s: (c, s, 0), "x": lambda c, s: (0, c, s)}[sumbu]
    with m.grup(pos, rot):
        return tb(m, spec, [tuple(R * v for v in e(math.cos(a0 + (a1 - a0) * i / n), math.sin(a0 + (a1 - a0) * i / n))) for i in range(k)],
                  r, lo[1], hi[1], True, busur is None, 1.0, {"y": (0, 1, 0), "z": (0, 0, 1), "x": (1, 0, 0)}[sumbu])


def pegas(m, spec, a, b, R, r, n, lo=(9, 4), hi=(32, 10)):
    """pegas ulir dari a ke b"""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = d.orthogonal().normalized()
    w = d.cross(u)
    k = int(n * (lo[0] if m.ringan else hi[0]))
    P = [a + (b - a) * (i / k) + (u * math.cos(math.tau * n * i / k) + w * math.sin(math.tau * n * i / k)) * R for i in range(k + 1)]
    return tb(m, spec, P, r, lo[1], hi[1], True, False, 1.0, tuple(d))


def oval(w, h, r, n=5):
    """persegi bersudut bulat sebagai titik prisma"""
    r = min(r, w / 2 - 1e-5, h / 2 - 1e-5)
    p = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            p.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return p


def lingkar(r, n, a0=0):
    return [(r * math.cos(a0 + math.tau * i / n), r * math.sin(a0 + math.tau * i / n)) for i in range(n)]


def ukir(m, isi, pos, tinggi, rot=(0, 0, 0), tinta="tinta:putih"):
    m.teks(tinta, isi, pos, tinggi, rot, 0.00025)


# ------------------------------------------------------------------ tangan
def daging(m, spec, kapsul, voxel, target, acak=0.0):
    """gabungan kapsul meruncing -> satu kulit mulus (voxel remesh). kapsul = (p0, r0, p1, r1)"""
    bm = bmesh.new()
    for p0, r0, p1, r1 in kapsul:
        lok = bmesh.new()
        for p, r in ((Vector(p0), r0), (Vector(p1), r1)):
            bmesh.ops.create_icosphere(lok, subdivisions=2 if m.ringan else 3, radius=r, matrix=Matrix.Translation(p))
        for f in lok.faces[:]:
            lok.faces.remove(f)
        for e in lok.edges[:]:
            lok.edges.remove(e)
        h = bmesh.ops.convex_hull(lok, input=lok.verts[:])
        bmesh.ops.delete(lok, geom=[v for v in lok.verts if not v.link_faces], context="VERTS")
        bmesh.ops.recalc_face_normals(lok, faces=lok.faces[:])
        me = bpy.data.meshes.new("k")
        lok.to_mesh(me)
        lok.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new("t")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("t", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("r", "REMESH")
    md.mode, md.voxel_size = "VOXEL", voxel
    sm = ob.modifiers.new("s", "SMOOTH")
    sm.factor, sm.iterations = 0.5, max(2, int(0.0045 / voxel))
    if acak:       # permukaan tak rata, sama pada kedua tingkat
        tx = bpy.data.textures.new("t", "CLOUDS")
        tx.noise_scale, tx.noise_depth = 0.11, 3
        dp = ob.modifiers.new("n", "DISPLACE")
        dp.texture, dp.strength, dp.mid_level = tx, acak * 2, 0.5
    if m.ringan:
        bpy.context.view_layer.update()
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        jml = sum(len(p.vertices) - 2 for p in ev.data.polygons)
        d = ob.modifiers.new("d", "DECIMATE")
        d.ratio = min(1.0, target / jml)
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    hasil = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), depsgraph=dg)
    bpy.data.objects.remove(ob)
    bm = bmesh.new()
    bm.from_mesh(hasil)
    bpy.data.meshes.remove(hasil)
    sudah = set()              # serpihan sisa penyederhanaan dibuang, tinggal kulit utama
    pulau = []
    for v in bm.verts:
        if v in sudah:
            continue
        tumpuk, isi = [v], [v]
        sudah.add(v)
        while tumpuk:
            for e in tumpuk.pop().link_edges:
                for w in e.verts:
                    if w not in sudah:
                        sudah.add(w)
                        tumpuk.append(w)
                        isi.append(w)
        pulau.append(isi)
    besar = max(pulau, key=len)
    bmesh.ops.delete(bm, geom=[v for p in pulau if p is not besar for v in p], context="VERTS")
    return jadi(m, spec, bm, Matrix(), 0, 80, arah=False)


def genggam(m, M, sx, a, b, ys, wrist, siku, jempol, telunjuk=None, r=0.0093, target=1750, pj=(0.040, 0.027, 0.021), buka=0.0):
    """tangan menggenggam batang: sumbu batang = Y lokal, punggung/pangkal jari di sisi +X*sx, jari menyeberang di -Z, pangkal ibu jari di +Z.
    a, b = setengah lebar (X) dan setengah tebal (Z) batang; ys = tinggi 4 jari; wrist, siku dalam ruang benda; jempol, telunjuk titik lokal."""
    L = lambda p: M @ Vector((p[0] * sx, p[1], p[2]))
    kap, pad = [], []
    wrist, siku = Vector(wrist), Vector(siku)
    tengah = sum(ys) / 4
    naik = (M.to_3x3() @ Vector((0, 1, 0))).normalized()
    mcp = []
    for i, y in enumerate(ys):
        ri = r * (1.0, 1.04, 1.0, 0.9)[i]
        k = (0.97, 1.05, 1.0, 0.82)[i]
        lengk = (0.000, -0.003, 0.0, 0.005)[i]
        P0 = Vector((a + r * 1.75, y, 0.012 + lengk))
        if i == 0 and telunjuk:
            T = [P0] + [Vector(p) for p in telunjuk]
        else:
            P1 = Vector((a + r * 1.0 + 0.001, y - 0.001, max(-b - r * 0.8, P0.z - pj[0] * k)))
            P2 = Vector((max(-a * 0.75, P1.x - pj[1] * k), y - 0.002, -b - r * 0.98))
            P3 = Vector((-a - r * 0.92, y - 0.003, min(P2.z + pj[2] * k, b)))
            T = [P0, P1, P2, P3]
        rr = [ri * 1.16, ri * 1.03, ri * 0.98, ri * 0.86]
        W = [L(p) for p in T]
        for j in range(3):
            kap.append((W[j], rr[j], W[j + 1], rr[j + 1]))
        mcp.append(W[0])
        pad.append((T, ri))
    pang = [wrist + naik * ((y - tengah) * 0.55) for y in ys]
    for i in range(4):
        kap.append((pang[i], 0.0165, mcp[i], r * 1.32))
    J = [L(p) for p in jempol]
    kap += [(wrist + naik * 0.012, 0.017, J[0], 0.0145), (J[0], 0.0145, J[1], 0.0112), (J[1], 0.0112, J[2], 0.0093),
            (J[0], 0.013, mcp[0], 0.0105), (J[0], 0.013, (mcp[0] + mcp[1]) / 2, 0.011)]
    d = (siku - wrist).normalized()
    kap.append((wrist - d * 0.004, 0.0235, wrist + d * 0.05, 0.027))
    daging(m, "k3s:sarung", kap, 0.0024 if m.ringan else 0.0014, target)
    # pelindung buku jari, ruas, dan punggung tangan
    Rm = M.to_3x3()
    for i, (T, ri) in enumerate(pad):
        p0, p1 = L(T[0]), L(T[1])
        luar = (Rm @ Vector((sx, 0, 0))).normalized()
        _bantalan(m, "k3b:arang", p0 + luar * ri * 0.72, p1 - p0, luar, (0.0095, 0.0085, 0.0062))
        if not (i == 0 and telunjuk):
            depan = (Rm @ Vector((0, 0, -1))).normalized()
            q1, q2 = L(T[1]), L(T[2])
            _bantalan(m, "k3b:arang", (q1 + q2) / 2 + depan * ri * 0.72, q2 - q1, depan, (0.0095, 0.0068, 0.0042))
        else:
            _bantalan(m, "k3b:arang", (p0 * 0.35 + p1 * 0.65) + luar * ri * 0.75, p1 - p0, luar, (0.011, 0.0068, 0.004))
        with m.halus():      # jahitan ujung jari
            for t in (0.25, 0.4):
                q = L(T[2]).lerp(L(T[3]), t)
                _gelang(m, "k3k:sarung2", q, L(T[3]) - L(T[2]), ri * 0.96, 0.0007)
    return wrist, d


def _bantalan(m, spec, pos, arah, atas, uk):
    x = Vector(arah).normalized()
    z = Vector(atas)
    z = (z - x * z.dot(x)).normalized()
    y = z.cross(x)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=8 if m.ringan else 24, v_segments=4 if m.ringan else 14, radius=1.0)
    for v in bm.verts:   # kotak membulat
        c = v.co
        v.co = Vector([math.copysign(abs(k) ** 0.7, k) for k in c])
        v.co = Vector((v.co.x * uk[0], v.co.y * uk[1], v.co.z * uk[2]))
    R = Matrix((x, y, z)).transposed().to_4x4()
    return jadi(m, spec, bm, Matrix.Translation(pos) @ R, 0, 70)


def _gelang(m, spec, pos, arah, R, r):
    q = Vector((0, 1, 0)).rotation_difference(Vector(arah)).to_matrix().to_4x4()
    P = [pos + (q @ Vector((math.cos(a) * R, 0, math.sin(a) * R))) for a in [math.tau * i / 24 for i in range(24)]]
    return tb(m, spec, P, r, 4, 6, False, True, 1.0, tuple(arah))


def lengan(m, wrist, siku, putar=0.0, panjang=0.34):
    """manset sarung, tali perekat, dan lengan seragam berlipat dari pergelangan ke siku"""
    w, d = Vector(wrist), (Vector(siku) - Vector(wrist)).normalized()
    f = lambda t: tuple(w + d * t)
    at = d.orthogonal().normalized()
    kel = lambda i, s: 1 + 0.018 * math.sin(3 * s + i)
    tb(m, "k3s:sarung", [f(t) for t in (0.012, 0.022, 0.05, 0.078, 0.084)], [0.026, 0.0305, 0.0325, 0.0365, 0.034], 14, 40, True, False, 0.86, tuple(at), kel)
    tb(m, "k3b:arang", [f(t) for t in (0.030, 0.032, 0.050, 0.052)], [0.0315, 0.0337, 0.0349, 0.0325], 14, 40, True, False, 0.86, tuple(at), kel)
    with m.halus():
        for t in (0.0775, 0.0725):
            _gelang(m, "k3k:sarung2", w + d * t, d, 0.0335, 0.0008)
    n = 13 if m.ringan else 60
    P, R = [], []
    for i in range(n):
        t = i / (n - 1)
        P.append(f(0.066 + (panjang - 0.066) * t))
        g = 0.0385 + 0.017 * min(1, t * 1.15)
        g += 0.0014 * math.sin(t * 29 + putar) * (1 - 0.7 * t)
        R.append(g if 0 < i < n - 1 else g - 0.006)

    def lipat(i, s):
        t = i / (n - 1)
        q = Vector((math.cos(s) * 1.3 + t * 2.0, math.sin(s) * 1.3 + putar, t * 7.5 + math.cos(s) * 1.1))
        return 1 + 0.075 * noise.noise(q) + (0 if m.ringan else 0.02 * noise.noise(q * 3.1))
    tb(m, "k3k:seragam", P, R, 16, 56, True, False, 0.92, tuple(at), lipat, 70)
    # kancing manset
    tb(m, "k3k:seragam", [f(0.072), f(0.074), f(0.097), f(0.099)], [0.038, 0.0415, 0.0425, 0.039], 16, 48, True, False, 0.92, tuple(at))
