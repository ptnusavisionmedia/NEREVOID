"""Alat pemodelan detail tinggi. Koordinat seperti di game: Y ke atas, Z ke depan (meter)."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, noise

# game (x, y, z) -> blender (x, -z, y)
G = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def srgb(h):
    def lin(c):
        c /= 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(h >> 16 & 255), lin(h >> 8 & 255), lin(h & 255), 1.0)


# ------------------------------------------------------------------ material
WARNA_CAT = {"kuning": 0xC79212, "merah": 0x8E1B14, "olive": 0x4C5433, "toska": 0x3F6E66, "abu": 0x6A7277,
             "muda": 0x9BA29F, "gelap": 0x2A2F33, "biru": 0x24466B, "oranye": 0xC4581A, "putih": 0xCFCDC2,
             "krem": 0xB7AC8C, "hitam": 0x17181A, "hijau": 0x3F5A38}


class N:
    def __init__(self, nama):
        self.m = bpy.data.materials.new(nama)
        self.m.use_nodes = True
        self.t = self.m.node_tree
        self.bsdf = next(n for n in self.t.nodes if n.type == "BSDF_PRINCIPLED")

    def node(self, tipe, **kw):
        n = self.t.nodes.new(tipe)
        for k, v in kw.items():
            setattr(n, k, v)
        return n

    def link(self, a, b):
        self.t.links.new(a, b)

    def isi(self, soket, v):
        if isinstance(v, bpy.types.NodeSocket):
            self.link(v, soket)
        else:
            soket.default_value = v

    def math(self, op, a, b=0.5, clamp=True):
        n = self.node("ShaderNodeMath", operation=op, use_clamp=clamp)
        self.isi(n.inputs[0], a)
        self.isi(n.inputs[1], b)
        return n.outputs[0]

    def ramp(self, src, a, b):
        n = self.node("ShaderNodeMapRange", clamp=True, interpolation_type="SMOOTHSTEP")
        self.isi(n.inputs[0], src)
        n.inputs[1].default_value, n.inputs[2].default_value = a, b
        return n.outputs[0]

    def campur(self, fac, a, b, mode="MIX"):
        n = self.node("ShaderNodeMix", data_type="RGBA", blend_type=mode)
        self.isi(n.inputs[0], fac)
        self.isi(n.inputs[6], a)
        self.isi(n.inputs[7], b)
        return n.outputs[2]

    def koordinat(self, skala=(1, 1, 1)):
        c = self.node("ShaderNodeTexCoord")
        m = self.node("ShaderNodeMapping")
        self.link(c.outputs["Object"], m.inputs[0])
        m.inputs["Scale"].default_value = skala
        return m.outputs[0]

    def noise(self, skala, detail=8, rough=0.62, vec=None):
        n = self.node("ShaderNodeTexNoise")
        self.link(vec if vec else self.koordinat(), n.inputs["Vector"])
        n.inputs["Scale"].default_value = skala
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        return n.outputs["Fac"]

    def tepi(self, radius=0.012):
        """topeng rusuk (hanya Cycles): beda antara normal dibulatkan dan normal asli"""
        bv = self.node("ShaderNodeBevel", samples=6)
        bv.inputs["Radius"].default_value = radius
        ge = self.node("ShaderNodeNewGeometry")
        d = self.node("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        self.link(bv.outputs[0], d.inputs[0])
        self.link(ge.outputs["True Normal"], d.inputs[1])
        return self.ramp(self.math("SUBTRACT", 1.0, d.outputs["Value"]), 0.01, 0.14)

    def celah(self, jarak=0.12):
        ao = self.node("ShaderNodeAmbientOcclusion", samples=8)
        ao.inputs["Distance"].default_value = jarak
        return self.ramp(self.math("SUBTRACT", 1.0, ao.outputs["AO"]), 0.08, 0.7)

    def bump(self, tinggi, kuat=0.3, jarak=0.004, dasar=None):
        b = self.node("ShaderNodeBump")
        b.inputs["Strength"].default_value = kuat
        b.inputs["Distance"].default_value = jarak
        self.link(tinggi, b.inputs["Height"])
        if dasar:
            self.link(dasar, b.inputs["Normal"])
        return b.outputs[0]

    def pakai(self, warna, rough, metal=0.0, normal=None):
        self.isi(self.bsdf.inputs["Base Color"], warna)
        self.isi(self.bsdf.inputs["Roughness"], rough)
        self.isi(self.bsdf.inputs["Metallic"], metal)
        if normal:
            self.link(normal, self.bsdf.inputs["Normal"])
        return self.m


def _karat_warna(n):
    k = n.campur(n.ramp(n.noise(23), 0.35, 0.65), srgb(0x2B140B), srgb(0x6E3214))
    return n.campur(n.ramp(n.noise(61), 0.52, 0.68), k, srgb(0xA5561F))


def m_cat(nama, hx, aus=1.0):
    """cat industri: rusuk terkelupas ke besi, bercak karat, lelehan, debu di celah"""
    n = N(nama)
    dasar = srgb(hx)
    warna = n.campur(n.ramp(n.noise(2.6), 0.3, 0.72), dasar, tuple(c * 0.62 for c in dasar[:3]) + (1,))
    pecah = n.noise(19, 10, 0.72)
    kelupas = n.ramp(n.math("ADD", n.math("MULTIPLY", n.tepi(), 0.55 * aus), pecah, False), 0.78, 0.83)
    bercak = n.ramp(n.math("MULTIPLY", n.ramp(n.noise(1.7), 0.5, 0.75), n.noise(11, 12, 0.75)), 0.36 / max(aus, 0.3), 0.40 / max(aus, 0.3))
    karat = _karat_warna(n)
    halo = n.ramp(n.math("ADD", n.math("MULTIPLY", n.tepi(0.02), 0.5 * aus), pecah, False), 0.70, 0.84)
    warna = n.campur(n.math("MULTIPLY", halo, 0.6), warna, srgb(0x5A2E16))
    lelehan = n.ramp(n.noise(9, 6, 0.6, n.koordinat((1, 1, 0.09))), 0.60, 0.78)
    warna = n.campur(n.math("MULTIPLY", lelehan, 0.45 * aus), warna, srgb(0x3A1D0E))
    logam = n.campur(n.ramp(n.noise(40), 0.4, 0.6), karat, srgb(0x4C4A47))
    warna = n.campur(n.math("MAXIMUM", kelupas, bercak), warna, logam)
    warna = n.campur(n.math("MULTIPLY", n.celah(), 0.75), warna, srgb(0x17120C))
    rusak = n.math("MAXIMUM", kelupas, bercak)
    rough = n.math("ADD", n.math("MULTIPLY", n.ramp(n.noise(7), 0.3, 0.7), 0.28), n.math("ADD", n.math("MULTIPLY", rusak, 0.3), 0.33), True)
    nor = n.bump(n.noise(140, 3), 0.12, 0.002)
    nor = n.bump(n.math("SUBTRACT", n.math("MULTIPLY", n.noise(55), bercak), kelupas, False), 0.6, 0.003, nor)
    return n.pakai(warna, rough, n.math("MULTIPLY", kelupas, 0.45), nor)


def m_logam(nama, hx, rough=0.34, karat=1.0, metal=1.0):
    n = N(nama)
    dasar = srgb(hx)
    w = n.campur(n.ramp(n.noise(4), 0.35, 0.68), dasar, tuple(c * 0.55 for c in dasar[:3]) + (1,))
    r = n.ramp(n.math("MULTIPLY", n.ramp(n.noise(2.4), 0.42, 0.7), n.noise(17, 11, 0.74)), 0.34, 0.42)
    r = n.math("MULTIPLY", r, karat)
    w = n.campur(r, w, _karat_warna(n))
    w = n.campur(n.math("MULTIPLY", n.tepi(0.008), 0.5), w, tuple(min(1, c * 1.9 + 0.08) for c in dasar[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.celah(0.08), 0.8), w, srgb(0x120E0A))
    rg = n.math("ADD", n.math("MULTIPLY", n.noise(30, 6, 0.6, n.koordinat((1, 6, 6))), 0.24), n.math("ADD", n.math("MULTIPLY", r, 0.45), rough - 0.12))
    return n.pakai(w, rg, n.math("MULTIPLY", n.math("SUBTRACT", 1.0, n.math("MULTIPLY", r, 0.8)), metal), n.bump(n.noise(120, 3), 0.1, 0.002))


def m_karat(nama):
    n = N(nama)
    w = n.campur(n.math("MULTIPLY", n.celah(), 0.7), _karat_warna(n), srgb(0x140C07))
    return n.pakai(w, n.ramp(n.noise(9), 0.2, 0.8), 0.25, n.bump(n.noise(70, 12, 0.7), 0.7, 0.006))


def m_kayu(nama, hx):
    n = N(nama)
    v = n.koordinat((1.2, 14, 14))
    serat = n.noise(3.2, 9, 0.55, v)
    garis = n.ramp(n.math("PINGPONG", n.math("MULTIPLY", serat, 9.0, False), 1.0), 0.0, 1.0)
    d = srgb(hx)
    w = n.campur(garis, tuple(c * 0.45 for c in d[:3]) + (1,), d)
    w = n.campur(n.ramp(n.noise(1.9), 0.45, 0.72), w, srgb(0x2E2014))
    w = n.campur(n.math("MULTIPLY", n.tepi(0.015), 0.6), w, srgb(0xB89A70))
    w = n.campur(n.math("MULTIPLY", n.celah(), 0.7), w, srgb(0x150E08))
    return n.pakai(w, n.ramp(n.noise(6), 0.2, 0.9), 0.0, n.bump(serat, 0.5, 0.004))


def m_lunak(nama, hx, rough=0.7, anyam=0.0, kerut=0.0, kulit=False):
    n = N(nama)
    d = srgb(hx)
    w = n.campur(n.ramp(n.noise(3.4), 0.35, 0.7), d, tuple(c * 0.55 for c in d[:3]) + (1,))
    w = n.campur(n.math("MULTIPLY", n.celah(0.1), 0.8), w, srgb(0x130F0A))
    w = n.campur(n.math("MULTIPLY", n.tepi(0.02), 0.25), w, tuple(min(1, c * 1.8 + 0.04) for c in d[:3]) + (1,))
    nor = n.bump(n.noise(160, 2), 0.25, 0.002)
    if anyam:
        for sumbu in ((1, 0, 0), (0, 0, 1)):
            gel = n.node("ShaderNodeTexWave", bands_direction="X" if sumbu[0] else "Z")
            n.link(n.koordinat(), gel.inputs["Vector"])
            gel.inputs["Scale"].default_value = anyam
            nor = n.bump(gel.outputs["Fac"], 0.25, 0.0012, nor)
    if kerut:
        nor = n.bump(n.noise(14, 5, 0.6), kerut, 0.02, nor)
    if kulit:
        vr = n.node("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE")
        n.link(n.koordinat(), vr.inputs["Vector"])
        vr.inputs["Scale"].default_value = 90
        nor = n.bump(n.ramp(vr.outputs[0], 0.0, 0.12), 0.35, 0.0015, nor)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", n.noise(11), 0.3), rough - 0.15), 0.0, nor)


def m_kertas(nama, hx):
    n = N(nama)
    w = n.campur(n.ramp(n.noise(5), 0.45, 0.75), srgb(hx), srgb(0x6F5C38))
    w = n.campur(n.math("MULTIPLY", n.celah(0.05), 0.6), w, srgb(0x2A2014))
    return n.pakai(w, 0.85, 0.0, n.bump(n.noise(60, 4), 0.35, 0.003))


def m_nyala(nama, hx, kuat, isi_garis=False):
    n = N(nama)
    w = srgb(hx)
    n.isi(n.bsdf.inputs["Emission Color"], w)
    n.isi(n.bsdf.inputs["Emission Strength"], kuat)
    if isi_garis:     # layar tabung: garis pindai dan pendar tak rata
        gel = n.node("ShaderNodeTexWave", bands_direction="Z")
        n.link(n.koordinat(), gel.inputs["Vector"])
        gel.inputs["Scale"].default_value = 38
        e = n.math("MULTIPLY", n.math("ADD", n.math("MULTIPLY", gel.outputs["Fac"], 0.55), 0.45), n.ramp(n.noise(3), 0.2, 0.8), False)
        n.link(n.math("MULTIPLY", e, kuat * 1.6, False), n.bsdf.inputs["Emission Strength"])
    return n.pakai(tuple(c * 0.3 for c in w[:3]) + (1,), 0.12)


def m_kaca(nama, hx, kotor=0.3, trans=0.95):
    n = N(nama)
    d = n.ramp(n.math("MULTIPLY", n.ramp(n.noise(2.2), 0.4, 0.75), n.noise(13)), 0.2, 0.55)
    w = n.campur(d, srgb(hx), srgb(0x4A4634))
    n.isi(n.bsdf.inputs["Transmission Weight"], n.math("MULTIPLY", n.math("SUBTRACT", 1.0, n.math("MULTIPLY", d, kotor * 2)), trans))
    n.isi(n.bsdf.inputs["IOR"], 1.45)
    return n.pakai(w, n.math("ADD", n.math("MULTIPLY", d, 0.55), 0.04))


_MAT = {}
LOD = False    # True: geometri hemat untuk versi game (detail halus dipindah ke tekstur panggang)


def mat(spec):
    if spec in _MAT:
        return _MAT[spec]
    a, _, b = spec.partition(":")
    nm = "nv_" + spec.replace(":", "_")
    if a == "cat":
        m = m_cat(nm, WARNA_CAT[b or "abu"])
    elif a == "catbaik":
        m = m_cat(nm, WARNA_CAT[b], 0.45)
    elif a == "baja":
        m = {"": lambda: m_logam(nm, 0x9A9C9E, 0.34), "gelap": lambda: m_logam(nm, 0x3A3E42, 0.45),
             "tua": lambda: m_logam(nm, 0x6B6258, 0.55, 1.6), "krom": lambda: m_logam(nm, 0xD0D4D8, 0.16, 0.5),
             "kuningan": lambda: m_logam(nm, 0xB08D45, 0.3, 0.3), "tembaga": lambda: m_logam(nm, 0xA65B34, 0.34, 0.2),
             "timah": lambda: m_logam(nm, 0x55585A, 0.6, 0.6, 0.8)}[b]()
    elif a == "karat":
        m = m_karat(nm)
    elif a == "kayu":
        m = m_kayu(nm, {"": 0x8A6238, "tua": 0x5C3C22, "muda": 0xB08C58}[b])
    elif a == "karet":
        m = m_lunak(nm, {"": 0x141516, "abu": 0x34383A}[b], 0.55)
    elif a == "plastik":
        m = m_lunak(nm, WARNA_CAT[b], 0.42)
    elif a == "kanvas":
        m = m_lunak(nm, {"": 0x9C8A63, "hijau": 0x4A5A3C, "biru": 0x38485C}[b], 0.85, 130, 0.35)
    elif a == "kulit":
        m = m_lunak(nm, {"": 0x3A2517, "hijau": 0x2F4029, "hitam": 0x161514}[b], 0.48, 0, 0.12, True)
    elif a == "kardus":
        m = m_kertas(nm, 0xA9804E)
    elif a == "kertas":
        m = m_kertas(nm, 0xD5CAA8)
    elif a == "tinta":
        m = m_lunak(nm, {"": 0x101010, "merah": 0x7A130E, "putih": 0xD8D4C6}[b], 0.6)
    elif a == "beton":
        m = m_lunak(nm, 0x86837B, 0.92, 0, 0.6)
    elif a == "layar":
        m = m_nyala(nm, {"hijau": 0x39FF7A, "biru": 0x3FB4FF, "amber": 0xFFA622, "merah": 0xFF3A22}[b], 1.6, True)
    elif a == "led":
        m = m_nyala(nm, {"g": 0x30FF60, "a": 0xFFB020, "r": 0xFF2818}[b], 5.0)
    elif a == "lampu":
        m = m_nyala(nm, {"putih": 0xDDEEFF, "hangat": 0xFFC070, "sian": 0x60F0E0, "merah": 0xFF2810}[b], 6.0)
    elif a == "kaca":
        m = m_kaca(nm, {"": 0xF0FAF8, "kotor": 0x9FB4A8, "tangki": 0xA8E0DA}[b], {"": 0.03, "kotor": 0.45, "tangki": 0.25}[b], {"": 1.0, "kotor": 0.95, "tangki": 0.95}[b])
    elif a == "cairan":
        m = m_kaca(nm, 0x3FA89A, 0.1, 0.85)
    else:
        raise KeyError(spec)
    _MAT[spec] = m
    return m


# ------------------------------------------------------------------ geometri
class Modul:
    def __init__(self, nama, col):
        self.nama, self.col = nama, col
        self.stack = [Matrix()]
        self.rng = random.Random(nama)
        self.n = 0

    def grup(self, pos=(0, 0, 0), rot=(0, 0, 0)):
        m = self

        class _G:
            def __enter__(s):
                m.stack.append(m.stack[-1] @ _trs(pos, rot))

            def __exit__(s, *a):
                m.stack.pop()
        return _G()

    def _obj(self, spec, me, xf, halus=True, sudut=38):
        self.n += 1
        ob = bpy.data.objects.new("%s.%03d" % (self.nama, self.n), me)
        if me is not None:
            me.materials.clear() if hasattr(me, "materials") else None
            me.materials.append(mat(spec))
        ob.matrix_world = G @ self.stack[-1] @ xf
        self.col.objects.link(ob)
        return ob

    def _mesh(self, spec, bm, xf, sudut=38, bevel=0.0, seg=3):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        me = bpy.data.meshes.new(self.nama)
        bm.to_mesh(me)
        bm.free()
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(sudut))
        ob = self._obj(spec, me, xf)
        if LOD:
            seg = 1
            if bevel < 0.009:
                bevel = 0.0
                me.set_sharp_from_angle(angle=math.radians(38))
        if bevel > 0:
            md = ob.modifiers.new("bevel", "BEVEL")
            md.width, md.segments, md.limit_method = bevel, seg, "ANGLE"
            md.angle_limit = math.radians(34)
            md.harden_normals = False
            me.set_sharp_from_angle(angle=math.radians(62))
        return ob

    def kotak(self, spec, pos, size, r=0.006, rot=(0, 0, 0), seg=3):
        if LOD and sorted(size)[1] < 0.012 and r == 0:
            return None          # titik/lubang sangat kecil
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts[:])
        return self._mesh(spec, bm, _trs(pos, rot), 62 if r else 38, min(r, min(size) * 0.45), seg)

    def silinder(self, spec, pos, r, h, sumbu="y", bev=0.004, seg=48, r2=None, rot=(0, 0, 0)):
        if LOD:
            seg = min(seg, 6 if r < 0.012 else 8 if r < 0.035 else 12 if r < 0.12 else 20 if r < 0.5 else 28)
            if r < 0.04:
                bev = 0
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
        putar = {"z": Matrix(), "y": Matrix.Rotation(-math.pi / 2, 4, "X"), "x": Matrix.Rotation(math.pi / 2, 4, "Y")}[sumbu]
        return self._mesh(spec, bm, _trs(pos, rot) @ putar, 40, min(bev, r * 0.45, h * 0.45), 2)

    def bola(self, spec, pos, rx, ry, rz, seg=48, ring=32, rot=(0, 0, 0)):
        if LOD:
            seg, ring = (8, 5) if max(rx, ry, rz) < 0.04 else (18, 12)
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=ring, radius=1.0)
        bmesh.ops.scale(bm, vec=(rx, ry, rz), verts=bm.verts[:])
        return self._mesh(spec, bm, _trs(pos, rot), 80)

    def profil(self, spec, pos, pts, seg=72, sumbu="y", tutup=True, sudut=34, rot=(0, 0, 0)):
        """benda bubut: pts = [(radius, tinggi), ...]"""
        if LOD:
            R = max(p[0] for p in pts)
            seg = min(seg, 8 if R < 0.03 else 12 if R < 0.12 else 24 if R < 0.6 else 36)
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
        return self._mesh(spec, bm, _trs(pos, rot) @ putar, sudut)

    def torus(self, spec, pos, R, r, seg=64, sisi=16, sumbu="y", rot=(0, 0, 0)):
        if LOD:
            seg = min(seg, 8 if R < 0.03 else 14 if R < 0.1 else 22 if R < 0.4 else 40)
            sisi = min(sisi, 4 if r < 0.012 else 6)
        bm = bmesh.new()
        v = [[bm.verts.new(((R + r * math.cos(math.tau * j / sisi)) * math.cos(math.tau * i / seg), r * math.sin(math.tau * j / sisi),
                            (R + r * math.cos(math.tau * j / sisi)) * math.sin(math.tau * i / seg))) for j in range(sisi)] for i in range(seg)]
        for i in range(seg):
            for j in range(sisi):
                bm.faces.new((v[i][j], v[(i + 1) % seg][j], v[(i + 1) % seg][(j + 1) % sisi], v[i][(j + 1) % sisi]))
        putar = {"y": Matrix(), "z": Matrix.Rotation(math.pi / 2, 4, "X"), "x": Matrix.Rotation(math.pi / 2, 4, "Z")}[sumbu]
        return self._mesh(spec, bm, _trs(pos, rot) @ putar, 80)

    def prisma(self, spec, pts, lebar, sumbu="x", pos=(0, 0, 0), r=0.006, rot=(0, 0, 0)):
        """penampang diekstrusi. x: pts (z,y); z: pts (x,y); y: pts (x,z)"""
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
        return self._mesh(spec, bm, _trs(pos, rot), 62 if r else 34, r, 3)

    def pipa(self, spec, pts, r, lengkung=0.0, tutup=True):
        """selang/pipa: kurva dengan penampang bulat; lengkung = jari-jari tekukan"""
        P = [Vector(p) for p in pts]
        jalur = [P[0]]
        for i in range(1, len(P) - 1):
            a, b, c = P[i - 1], P[i], P[i + 1]
            d = min(lengkung, (b - a).length * 0.48, (c - b).length * 0.48)
            if d <= 0:
                jalur.append(b)
                continue
            p0, p1 = b + (a - b).normalized() * d, b + (c - b).normalized() * d
            langkah = 3 if LOD else 8
            for k in range(langkah + 1):
                t = k / langkah
                jalur.append(p0 * (1 - t) ** 2 + b * 2 * t * (1 - t) + p1 * t * t)
        jalur.append(P[-1])
        cu = bpy.data.curves.new(self.nama, "CURVE")
        cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.use_fill_caps = "3D", r, 6, tutup
        if LOD:
            cu.bevel_resolution = 0 if r < 0.012 else 1 if r < 0.1 else 3
        sp = cu.splines.new("POLY")
        sp.points.add(len(jalur) - 1)
        for i, p in enumerate(jalur):
            sp.points[i].co = (p.x, p.y, p.z, 1)
        sp.use_smooth = True
        return self._obj(spec, cu, Matrix())

    def teks(self, spec, isi, pos, tinggi, rot=(0, 0, 0), tebal=0.0006):
        """stensil/label yang benar-benar terbaca; menghadap +Z"""
        cu = bpy.data.curves.new(self.nama, "FONT")
        cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude = isi, tinggi, "CENTER", "CENTER", tebal
        if LOD:
            cu.resolution_u, cu.extrude = 1, 0.0
        return self._obj(spec, cu, _trs(pos, rot))

    def baut(self, spec, pos, r=0.014, sumbu="z", ring=True):
        if LOD:
            ring = False
        x, y, z = pos
        d = Vector({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[sumbu])
        p = Vector(pos)
        if ring:
            self.silinder(spec, p, r * 1.55, r * 0.3, sumbu, r * 0.08, 20)
        self.silinder(spec, p + d * r * 0.55, r, r * 0.85, sumbu, r * 0.18, 6)

    def sekrup(self, pos, r=0.008, sumbu="z", spec="baja"):
        d = Vector({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[sumbu])
        p = Vector(pos)
        self.silinder(spec, p, r, r * 0.55, sumbu, r * 0.25, 20)
        a = self.rng.uniform(0, 90)
        if LOD:
            return
        besar, kecil = r * 1.3, r * 0.22
        for k in (0, 90):
            uk = {"z": (besar, kecil, r * 0.1), "x": (r * 0.1, besar, kecil), "y": (besar, r * 0.1, kecil)}[sumbu]
            rot = {"z": (0, 0, a + k), "x": (a + k, 0, 0), "y": (0, a + k, 0)}[sumbu]
            self.kotak("karet", p + d * r * 0.3, uk, 0, rot)

    def rantai(self, spec, a, b, R, r):
        a, b = Vector(a), Vector(b)
        n = max(1, int((b - a).length / (R * 1.5)))
        arah = (b - a).normalized()
        q = Vector((0, 1, 0)).rotation_difference(arah).to_euler()
        for i in range(n):
            p = a + (b - a) * ((i + 0.5) / n)
            with self.grup(p, tuple(math.degrees(v) for v in q)):
                with self.grup((0, 0, 0), (0, 90 * (i % 2), 0)):
                    bm_pts = []
                    n_ = 8 if LOD else 16
                    for k in range(n_ + 1):
                        t = math.tau * k / n_
                        bm_pts.append((math.cos(t) * R * 0.6, math.sin(t) * R * 0.6 + (R * 0.4 if math.sin(t) >= 0 else -R * 0.4), 0))
                    self.pipa(spec, bm_pts, r, 0, False)

    def kerut(self, ob, kuat=0.01, skala=9.0, potong=4):
        """lipatan kain/penyok: bagi mesh lalu geser sepanjang normal"""
        me = ob.data
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1 if LOD else potong, use_grid_fill=True)
        bm.normal_update()
        for v in bm.verts:
            v.co += v.normal * (noise.fractal(v.co * skala, 1.0, 2.0, 3) * kuat)
        bm.to_mesh(me)
        bm.free()
        me.shade_smooth()
        return ob


def _trs(pos, rot):
    rx, ry, rz = (math.radians(a) for a in rot)
    return (Matrix.Translation(Vector(pos)) @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(rz, 4, "Z"))
