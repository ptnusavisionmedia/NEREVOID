"""Bingkai VFX selain asap: kilat laras, busur listrik, darah, cipratan air, bekas tembakan. Dirender Cycles.
  blender -b --factory-startup --python tools/vfx/buat_lembar.py -- <folder kerja> <folder render> [kilat listrik darah air bekas]"""
import bpy, os, sys, math, random
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim_asap import bersih

ARG = sys.argv[sys.argv.index("--") + 1:]
KERJA, RENDER = ARG[0], ARG[1]
PILIH = ARG[2:] or ["kilat", "listrik", "darah", "air", "bekas"]


# ------------------------------------------------------------------ alat
def derau(titik, benih):
    """Derau nilai halus 3D pada larik (...,3)."""
    r = np.random.default_rng(benih).random((32, 32, 32)).astype(np.float32)
    i = np.floor(titik).astype(int)
    f = titik - i
    f = f * f * (3 - 2 * f)
    h = 0.0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
                h = h + w * r[(i[..., 0] + a) % 32, (i[..., 1] + b) % 32, (i[..., 2] + c) % 32]
    return h * 2 - 1


def fbm(t, benih, okt=4):
    s, a, h = 1.0, 0.5, 0.0
    for o in range(okt):
        h = h + a * derau(t * s + 7.3 * o, benih + o)
        s *= 2.03
        a *= 0.5
    return h


def kamera(skala, arah="depan"):
    s = bpy.context.scene
    c = bpy.data.cameras.new("C")
    c.type = "ORTHO"
    c.ortho_scale = skala
    o = bpy.data.objects.new("C", c)
    s.collection.objects.link(o)
    if arah == "depan":
        o.location, o.rotation_euler = (0, -10, 0), (math.pi / 2, 0, 0)
    elif arah == "atas":
        o.location, o.rotation_euler = (0, 0, 10), (0, 0, 0)
    else:
        o.location, o.rotation_euler = (10, 0, 0), (math.pi / 2, 0, math.pi / 2)
    s.camera = o
    return o


def lampu(loc, e, uk):
    l = bpy.data.lights.new("L", "AREA")
    l.energy, l.size = e, uk
    o = bpy.data.objects.new("L", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()


def simpan(nama):
    s = bpy.context.scene
    s.render.filepath = os.path.join(RENDER, nama + ".png")
    bpy.ops.render.render(write_still=True)


def bahan(nama, warna, kasar=0.2, logam=0.0, pancar=None, kuat=0.0):
    m = bpy.data.materials.new(nama)
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*warna, 1)
    p.inputs["Roughness"].default_value = kasar
    p.inputs["Metallic"].default_value = logam
    if pancar:
        p.inputs["Emission Color"].default_value = (*pancar, 1)
        p.inputs["Emission Strength"].default_value = kuat
    return m


# ------------------------------------------------------------------ kilat laras (medan suhu -> VDB -> Cycles)
def medan_kilat(jenis, benih):
    """Sumbu semburan +X, x 0..1 dari ujung laras; balikan suhu 0..1."""
    N = 112
    x = np.linspace(-0.08, 1.0, N, dtype=np.float32)
    y = np.linspace(-0.54, 0.54, N, dtype=np.float32)
    X, Y, Z = np.meshgrid(x, y, y, indexing="ij")
    P = np.stack([X * 5.0 - 2.0, Y * 7.0, Z * 7.0], -1)
    lekuk = np.stack([fbm(P, benih + 10), fbm(P, benih + 20), fbm(P, benih + 30)], -1)
    X2, Y2, Z2 = X + 0.05 * lekuk[..., 0], Y + 0.075 * lekuk[..., 1] * (0.3 + X), Z + 0.075 * lekuk[..., 2] * (0.3 + X)
    R = np.sqrt(Y2 ** 2 + Z2 ** 2) + 1e-5
    A = np.arctan2(Z2, Y2)
    panjang, lebar, cuping, dalam = {"p9": (0.62, 0.135, 3, 0.35), "sg4": (0.88, 0.27, 5, 0.22), "ar7a": (0.66, 0.12, 5, 0.3), "ar7b": (0.60, 0.13, 4, 0.3)}[jenis]
    u = np.clip(X2 / panjang, 0, 1.2)
    prof = lebar * (np.clip(u, 0.0004, 1) ** 0.42) * np.clip(1 - u, 0, 1) ** 0.75 * 1.9
    prof = prof * (1 + dalam * np.cos(A * cuping + benih))
    T = np.clip(1.25 * (1 - R / np.maximum(prof, 1e-3)), 0, 1) * (X2 > -0.01)
    # bola pijar tepat di mulut laras dan lidah samping dari peredam kilat
    T = np.maximum(T, np.clip(1.2 - np.sqrt((X2 - 0.035) ** 2 + R ** 2) / (0.10 if jenis != "sg4" else 0.15), 0, 1))
    if jenis.startswith("ar7") or jenis == "p9":
        jl = 5 if jenis == "ar7a" else (4 if jenis == "ar7b" else 3)
        rg = np.random.default_rng(benih)
        for i in range(jl):
            a = i * math.tau / jl + rg.uniform(-0.2, 0.2)
            pj = rg.uniform(0.24, 0.42) * (0.75 if jenis == "p9" else 1.0)
            d = np.array([0.45, math.cos(a), math.sin(a)])
            d /= np.linalg.norm(d)
            t = (X2 - 0.03) * d[0] + Y2 * d[1] + Z2 * d[2]
            jr = np.sqrt(np.maximum(0, (X2 - 0.03) ** 2 + Y2 ** 2 + Z2 ** 2 - t ** 2))
            v = np.clip(t / pj, 0, 1)
            T = np.maximum(T, np.clip(1 - jr / (0.052 * v ** 0.4 * (1 - v) ** 0.8 * 1.8 + 1e-4), 0, 1) * (t > 0) * 0.85)
    T *= np.clip(0.78 + (1.15 if jenis == "sg4" else 0.9) * fbm(P * 1.7, benih + 40, 5), 0.0, 1.25)
    return np.clip(T, 0, 1).astype(np.float32), (x[0], y[0], float(x[1] - x[0]), float(y[1] - y[0]))


def kilat():
    import openvdb
    for i, (j, b) in enumerate((("p9", 3), ("sg4", 11), ("ar7a", 23), ("ar7b", 41))):
        T, (x0, y0, dx, dy) = medan_kilat(j, b)
        g = openvdb.FloatGrid()
        g.copyFromArray(T)
        g.transform = openvdb.createLinearTransform([[dx, 0, 0, 0], [0, dy, 0, 0], [0, 0, dy, 0], [x0 - 0.42, y0, y0, 1]])
        g.name = "suhu"
        jalur = os.path.join(KERJA, "kilat_%s.vdb" % j)
        openvdb.write(jalur, grids=[g])
        s = bersih()
        s.cycles.use_denoising = False
        s.render.film_transparent = False          # hanya nyala: latar hitam = nilai tambah
        s.cycles.samples = 32
        s.world.node_tree.nodes[0].inputs[1].default_value = 0.0
        for n in s.world.node_tree.nodes:
            if n.type == "BACKGROUND":
                n.inputs[1].default_value = 0.0
        v = bpy.data.volumes.new("V")
        v.filepath = jalur
        o = bpy.data.objects.new("V", v)
        s.collection.objects.link(o)
        m = bpy.data.materials.new("api")
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        em = nt.nodes.new("ShaderNodeEmission")
        at = nt.nodes.new("ShaderNodeAttribute")
        at.attribute_name = "suhu"
        rp = nt.nodes.new("ShaderNodeValToRGB")
        e = rp.color_ramp.elements
        e[0].position, e[0].color = 0.0, (0, 0, 0, 1)
        e[1].position, e[1].color = 0.95, (1.0, 0.80, 0.45, 1)
        for pos, w in ((0.10, (0.10, 0.010, 0.001, 1)), (0.35, (0.65, 0.13, 0.015, 1)), (0.65, (1.0, 0.42, 0.09, 1))):
            e.new(pos).color = w
        pw = nt.nodes.new("ShaderNodeMath")
        pw.operation = "MULTIPLY"
        pw.inputs[1].default_value = 13.0 if j != "sg4" else 8.0
        nt.links.new(at.outputs["Fac"], rp.inputs[0])
        nt.links.new(rp.outputs[0], em.inputs[0])
        nt.links.new(at.outputs["Fac"], pw.inputs[0])
        nt.links.new(pw.outputs[0], em.inputs[1])
        nt.links.new(em.outputs[0], out.inputs["Volume"])
        v.materials.append(m)
        kamera(1.06)
        simpan("kilat_%02d" % i)            # samping: laras di kiri
        kamera(1.0, "sumbu")
        simpan("kilat_%02d" % (i + 4))      # dari depan laras


# ------------------------------------------------------------------ busur listrik
def _petir(a, b, kasar, rg, dalam=6):
    t = [a, b]
    for _ in range(dalam):
        n = [t[0]]
        for p, q in zip(t, t[1:]):
            g = (q - p)
            m = (p + q) / 2 + Vector((rg.gauss(0, 1), rg.gauss(0, 1) * 0.3, rg.gauss(0, 1))) * g.length * kasar
            n += [m, q]
        t = n
    return t


def listrik():
    for i in range(8):
        s = bersih()
        s.cycles.samples = 24
        s.cycles.use_denoising = False
        s.render.film_transparent = False          # hanya nyala: latar hitam = nilai tambah
        for n in s.world.node_tree.nodes:
            if n.type == "BACKGROUND":
                n.inputs[1].default_value = 0.0
        rg = random.Random(100 + i * 7)
        k = [1.0, 0.95, 0.7, 0.85, 0.5, 0.65, 0.35, 0.25][i]
        inti = bahan("inti", (0, 0, 0), pancar=(0.55, 0.80, 1.0), kuat=9.0)
        tepi = bahan("tepi", (0, 0, 0), pancar=(0.12, 0.42, 1.0), kuat=2.2)

        def garis(t, tebal, m):
            c = bpy.data.curves.new("c", "CURVE")
            c.dimensions = "3D"
            c.bevel_depth = tebal
            c.bevel_resolution = 1
            sp = c.splines.new("POLY")
            sp.points.add(len(t) - 1)
            for j, p in enumerate(t):
                sp.points[j].co = (*p, 1)
                sp.points[j].radius = 1.0 - 0.75 * j / len(t)
            c.materials.append(m)
            s.collection.objects.link(bpy.data.objects.new("c", c))

        for _ in range(max(2, int(5 * k))):
            a = rg.uniform(0, math.tau)
            pj = rg.uniform(0.5, 0.88) * (0.45 + 0.55 * k)
            t = _petir(Vector((0, 0, 0)), Vector((math.cos(a) * pj, 0, math.sin(a) * pj)), 0.17, rg)
            garis(t, 0.011 * k + 0.004, inti)
            for _ in range(rg.randint(1, 3)):
                j = rg.randrange(8, len(t) - 12)
                a2 = a + rg.choice((-1, 1)) * rg.uniform(0.5, 1.1)
                p2 = rg.uniform(0.12, 0.32) * k
                garis(_petir(t[j], t[j] + Vector((math.cos(a2) * p2, 0, math.sin(a2) * p2)), 0.2, rg, 5), 0.005, tepi)
        kamera(2.0)
        simpan("listrik_%02d" % i)


# ------------------------------------------------------------------ cairan (metaball)
def _cairan(nama, i, titik, m):
    s = bersih()
    s.cycles.samples = 64
    s.render.film_transparent = True
    mb = bpy.data.metaballs.new("mb")
    mb.resolution = mb.render_resolution = 0.018
    mb.threshold = 0.5
    o = bpy.data.objects.new("mb", mb)
    s.collection.objects.link(o)
    for p, r in titik:
        if r > 0.008:
            e = mb.elements.new()
            e.co = p
            e.radius = r * 1.75
    mb.materials.append(m())
    lampu((-3, -4, 5), 420, 1.2)
    lampu((4, -3, 1), 120, 2.5)
    kamera(2.0)
    simpan("%s_%02d" % (nama, i))


def darah():
    """Semburan darah makhluk: benang dan gumpalan yang putus menjadi tetes selama delapan bingkai, lalu empat bentuk tetes diam."""
    rg = random.Random(5)
    lidah = []
    pusat = [rg.uniform(0, math.tau) for _ in range(7)]
    for _ in range(58):                                      # benang berkumpul ke beberapa arah, tebalnya tidak rata
        a = rg.choice(pusat) + rg.gauss(0, 0.30)
        lidah.append((a, rg.uniform(0.25, 1.0), 0.007 + 0.034 * rg.random() ** 2.6, rg.uniform(0, 9), rg.randint(6, 13)))
    m = lambda: bahan("darah", (0.004, 0.050, 0.048), 0.16)
    for i in range(8):
        t = (i + 0.6) / 8.0
        maju = 1 - (1 - t) ** 2.4
        q = []
        for a, laju, r, f, n in lidah:
            for j in range(n * 2):
                u = j / (n * 2 - 1)
                d = 0.84 * laju * maju * (0.18 + 0.82 * u ** (1.0 - 0.45 * t))
                putus = 1.0 if t < 0.35 else max(0.0, 1 - (t - 0.35) * 1.7 * (0.6 + 0.8 * math.sin(u * 19 + f) ** 2))
                jr = r * (0.35 + 0.5 * u + 0.75 * max(0.0, math.sin(u * (6 + f) + f)) ** 3) * putus * (1 - 0.30 * t)
                bengkok = (0.13 * math.sin(u * 4 + f) + 0.05 * math.sin(u * 13 + 2 * f)) * d
                x, z = math.cos(a) * d - math.sin(a) * bengkok, math.sin(a) * d + math.cos(a) * bengkok - 0.16 * t * t
                q.append(((x, 0.12 * math.sin(f + u), z), jr))
        for j in range(12):
            a = j * 2.4
            q.append(((0.10 * maju * math.cos(a), 0, 0.10 * maju * math.sin(a)), 0.10 * max(0, 1 - t * 1.9)))
        _cairan("darah", i, q, m)
    for i in range(4):                                       # tetes: bulat, ekor, dua, benang
        q = {0: [((0, 0, 0), 0.40)], 1: [((0, 0, 0.62 - 0.17 * j), 0.10 + 0.036 * j) for j in range(8)],
            2: [((-0.05, 0, 0.42), 0.20), ((0.02, 0, 0.1), 0.10), ((0.06, 0, -0.35), 0.29)],
            3: [((0.10 * math.sin(j * 0.7), 0, 0.75 - 0.11 * j), 0.055 + 0.05 * abs(math.sin(j * 1.1))) for j in range(14)]}[i]
        _cairan("tetes", i, q, m)


def air():
    def m():
        # air: tepi terang, tengah hampir bening; dirender sebagai pantulan supaya alfa tetap tipis
        k = bpy.data.materials.new("air")
        k.use_nodes = True
        nt = k.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        mx = nt.nodes.new("ShaderNodeMixShader")
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        gl = nt.nodes.new("ShaderNodeBsdfGlossy")
        gl.inputs["Roughness"].default_value = 0.12
        lw = nt.nodes.new("ShaderNodeLayerWeight")
        lw.inputs[0].default_value = 0.42
        nt.links.new(lw.outputs["Facing"], mx.inputs[0])
        nt.links.new(tr.outputs[0], mx.inputs[1])
        nt.links.new(gl.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], out.inputs[0])
        return k
    rg = random.Random(9)
    duri = [(j * math.tau / 11 + rg.uniform(-0.2, 0.2), rg.uniform(0.55, 1.0)) for j in range(11)]
    for i in range(6):                                       # mahkota cipratan setetes air: dinding tipis lalu duri yang putus
        t = (i + 0.7) / 6.0
        naik = math.sin(min(1.0, t * 1.08) * math.pi)
        q = []
        r0 = 0.14 + 0.44 * t ** 0.7
        for j in range(44):
            a = j * math.tau / 44
            d = max(k * math.exp(-(math.atan2(math.sin(a - b), math.cos(a - b)) / 0.11) ** 2) for b, k in duri)
            h = naik * (0.26 + 0.62 * d)
            for l in range(12):
                u = l / 11.0
                if u * h > naik * 0.30 and d < 0.35:
                    continue
                z = u * h
                r = r0 * (1 + 0.45 * z)
                tipis = (1 - 0.55 * u) * (1 - 0.70 * t)
                if t > 0.55 and l % 3 == 1:
                    tipis *= 0.3
                q.append(((math.cos(a) * r, math.sin(a) * r, -0.62 + z - 0.05 * t), 0.043 * tipis + (0.026 if l == 11 and d > 0.7 else 0) * (1 - 0.6 * t)))
        _cairan("cipratan", i, q, m)
    # gelembung: bola dengan pantulan tepi dan kilap kecil
    for i in range(2):
        s = bersih()
        for l, r in ([((0, 0, 0), 0.82)] if i == 0 else [((-0.3, 0, -0.25), 0.50), ((0.36, 0.1, 0.12), 0.34), ((-0.1, 0, 0.55), 0.22), ((0.5, 0, -0.5), 0.13)]):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=l, segments=64, ring_count=32)
            b = bpy.context.object
            bpy.ops.object.shade_smooth()
            b.scale.z = 0.93
            b.data.materials.append(m())
        lampu((-3, -4, 5), 700, 0.9)
        lampu((3, -2, -4), 160, 1.5)
        kamera(2.0)
        simpan("gelembung_%02d" % i)


# ------------------------------------------------------------------ bekas pada permukaan: medan tinggi numpy -> permukaan Blender
def _medan(jenis, benih):
    """Balikan: tinggi (m relatif), warna (N,N,3), alfa. Bidang -1..1."""
    N = 384
    v = np.linspace(-1, 1, N, dtype=np.float32)
    X, Y = np.meshgrid(v, v, indexing="xy")
    P = np.stack([X * 4 + 40, Y * 4 + 40, np.full_like(X, benih * 1.7)], -1)
    f1, f2, f3 = fbm(P, benih, 5), fbm(P * 3.1, benih + 5, 4), fbm(P * 0.6, benih + 9, 3)
    A = np.arctan2(Y, X)
    R = np.sqrt(X ** 2 + Y ** 2)
    sudut = np.stack([np.cos(A) * 2.2 + 9, np.sin(A) * 2.2 + 9, np.full_like(A, benih * 0.77)], -1)
    gerigi = fbm(sudut, benih + 13, 4)
    halus = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
    abu = lambda k: np.repeat(np.asarray(k, np.float32)[..., None], 3, -1) if np.ndim(k) else np.full((N, N, 3), k, np.float32)
    if jenis == "logam":
        r = R / (0.30 * (1 + 0.16 * gerigi))
        tinggi = -0.30 * (1 - halus(0.0, 1.0, r)) + 0.10 * np.exp(-((r - 1.15) / 0.22) ** 2)
        lecet = np.exp(-((r - 1.25) / 0.45) ** 2)
        gores = np.clip(fbm(np.stack([np.cos(A) * 14 + 20, np.sin(A) * 14 + 20, np.zeros_like(A)], -1), benih + 3, 2) * 2.2, 0, 1) * np.clip(1.9 - R * 2.1, 0, 1)
        W = abu(0.035 * np.ones_like(R)) * (1 - lecet[..., None]) + np.array([0.62, 0.60, 0.56]) * lecet[..., None] * (0.7 + 0.5 * f2[..., None])
        a = np.maximum(1 - halus(1.35, 1.9, r + 0.25 * f1), 0.55 * gores)
        a = np.maximum(a, 0.45 * np.clip(1 - R / 0.85 + 0.5 * f1, 0, 1))
    elif jenis == "beton":
        r = R / (0.52 * (1 + 0.55 * gerigi))
        tinggi = -0.26 * (1 - halus(0.0, 1.0, r)) * (1 + 0.6 * f1) - 0.24 * (1 - halus(0, 0.32, r)) + 0.035 * f2 * (r < 1.1)
        W = np.array([0.50, 0.49, 0.46]) * (0.85 + 0.5 * f2[..., None]) * (0.45 + 0.55 * halus(0.05, 0.6, r))[..., None]
        a = np.maximum(1 - halus(0.92, 1.05, r), 0.5 * np.clip(1.15 - R / 0.85 + 0.7 * f1, 0, 1) * 0.6)
    elif jenis == "kaca":
        rg = np.random.default_rng(benih)
        g = np.zeros_like(R)
        for i in range(17):
            a0 = i * math.tau / 17 + rg.uniform(-0.13, 0.13)
            d = np.angle(np.exp(1j * (A - a0 - 0.10 * fbm(np.stack([R * 5 + i, R * 0 + 3, R * 0], -1), benih + i, 3))))
            g = np.maximum(g, np.clip(1 - np.abs(d) * R / (0.011 + 0.004 * R), 0, 1) * (R < rg.uniform(0.45, 0.98)))
        for r0 in (0.17, 0.30, 0.47, 0.68):
            g = np.maximum(g, np.clip(1 - np.abs(R - r0 * (1 + 0.10 * np.sign(np.sin(A * 8.5)) * gerigi)) / 0.011, 0, 1) * (derau(np.stack([A * 2.7 + 5, R * 0 + r0 * 20, R * 0], -1), benih) > -0.15))
        lub = 1 - halus(0.055, 0.085, R * (1 + 0.3 * gerigi))
        serbuk = np.clip(0.75 - R / 0.28 + 0.6 * f2, 0, 1)
        tinggi = 0.05 * g - 0.3 * lub
        W = np.ones((N, N, 3), np.float32) * np.array([0.72, 0.85, 0.86]) * (1 - 0.95 * lub[..., None])
        a = np.clip(np.maximum(np.maximum(g * 0.85, serbuk * 0.7), lub), 0, 1)
    elif jenis == "karang":
        r = R / (0.45 * (1 + 0.6 * gerigi))
        pori = np.clip(fbm(P * 2.3, benih + 4, 3) * 2.4, 0, 1)
        tinggi = -0.24 * (1 - halus(0, 1, r)) - 0.10 * pori * (r < 1.1)
        W = np.array([0.55, 0.40, 0.33]) * (0.55 + 0.45 * halus(0, 0.9, r))[..., None] * (1 - 0.6 * pori[..., None])
        a = 1 - halus(0.92, 1.08, r)
        basah = np.clip(1.0 - R / 0.8 + 0.8 * f1, 0, 1)
        W = W * (a[..., None] > 0.5) + np.array([0.01, 0.07, 0.065]) * (a[..., None] <= 0.5)
        a = np.maximum(a, 0.75 * halus(0.2, 0.5, basah))
    elif jenis == "gosong":
        k = np.clip(1.05 - R / (0.80 * (1 + 0.35 * gerigi)) + 0.45 * f1, 0, 1)
        jari = np.clip(fbm(np.stack([np.cos(A) * 9 + 20, np.sin(A) * 9 + 20, R * 0.7], -1), benih + 8, 3) * 1.8, 0, 1) * np.clip(1.15 - R * 1.15, 0, 1)
        tinggi = 0.02 * f2
        W = abu(0.018 + 0.03 * np.clip(f2, 0, 1))
        a = np.clip(np.maximum(halus(0, 0.6, k), jari), 0, 1) * 0.92
    elif jenis == "retak":
        rg = np.random.default_rng(benih)
        g = np.zeros_like(R)
        for i in range(15):
            a0 = i * math.tau / 15 + rg.uniform(-0.17, 0.17)
            d = np.angle(np.exp(1j * (A - a0 - 0.32 * fbm(np.stack([R * 3.4 + i * 3, R * 0 + 3, R * 0], -1), benih + i, 4))))
            pj = rg.uniform(0.55, 0.98)
            g = np.maximum(g, np.clip(1 - np.abs(d) * R / (0.034 * np.clip(1 - R / pj, 0, 1) + 1e-4), 0, 1))
        for r0 in (0.24, 0.45, 0.66):
            g = np.maximum(g, np.clip(1 - np.abs(R - r0 * (1 + 0.32 * gerigi)) / (0.016 * (1.2 - r0)), 0, 1) * (derau(np.stack([A * 1.9 + 5, R * 0 + r0 * 20, R * 0], -1), benih) > 0.0))
        pusat = 1 - halus(0.10, 0.24, R * (1 + 0.6 * gerigi))
        serbuk = np.clip(0.85 - R / 0.62 + 0.75 * f1, 0, 1)
        tinggi = -0.20 * np.maximum(g, pusat) + 0.05 * f1 * (R < 0.7)
        W = np.array([0.36, 0.35, 0.33]) * (1 - 0.93 * np.maximum(g, pusat * 0.7))[..., None] * (0.8 + 0.4 * f2[..., None])
        a = np.clip(np.maximum(halus(0.1, 0.6, g), np.maximum(pusat, serbuk * 0.6)), 0, 1)
    else:                                                   # noda darah: genangan tidak rata dengan tetes dan jari
        rg = np.random.default_rng(benih)
        d = R - 0.36 * (1 + 0.95 * gerigi + 0.25 * f1)
        for i in range(34):
            a0, r0 = rg.uniform(0, math.tau), 0.36 + 0.56 * rg.random() ** 0.8
            uk = rg.uniform(0.012, 0.055) * (1.25 - r0)  + 0.006
            cx, cy = math.cos(a0) * r0, math.sin(a0) * r0
            u = (X - cx) * math.cos(a0) + (Y - cy) * math.sin(a0)
            w = -(X - cx) * math.sin(a0) + (Y - cy) * math.cos(a0)
            pjg = rg.uniform(1.2, 3.4)
            d = np.minimum(d, np.sqrt((u / pjg) ** 2 + w ** 2) - uk)
        isi = halus(0.012, -0.012, d) if False else np.clip(0.5 - d / 0.022, 0, 1)
        dalam_ = np.clip(-d / 0.16, 0, 1)
        tinggi = 0.075 * np.sqrt(dalam_) * (1 + 0.5 * f1) * isi
        W = np.array([0.012, 0.115, 0.105]) * (1.05 - 0.80 * dalam_[..., None] + 0.25 * f2[..., None])
        a = isi * (0.80 + 0.2 * dalam_)
    tepi = np.clip((1 - np.maximum(np.abs(X), np.abs(Y))) / 0.06, 0, 1)
    return tinggi.astype(np.float32), np.clip(W, 0, 1).astype(np.float32), np.clip(a * tepi, 0, 1).astype(np.float32)


BEKAS = [("logam", 3), ("logam", 17), ("beton", 5), ("beton", 29), ("kaca", 7), ("kaca", 31), ("karang", 9), ("karang", 37),
    ("darah", 11), ("darah", 41), ("darah", 53), ("darah", 67), ("retak", 13), ("retak", 43), ("gosong", 19), ("gosong", 47)]


def bekas():
    """Permukaan nyata di Blender: warna diterangi merata (AO), arah permukaan dari tinggi; alfa disimpan terpisah."""
    for i, (j, b) in enumerate(BEKAS):
        H, W, A = _medan(j, b)
        N = H.shape[0]
        np.savez_compressed(os.path.join(KERJA, "bekas_%02d.npz" % i), H=H, A=A)
        s = bersih()
        s.cycles.samples = 48
        for n in s.world.node_tree.nodes:
            if n.type == "BACKGROUND":
                n.inputs[1].default_value = 1.0
        v = np.linspace(-1, 1, N)
        X, Y = np.meshgrid(v, v, indexing="xy")
        me = bpy.data.meshes.new("p")
        idx = np.arange(N * N).reshape(N, N)
        F = np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 4)
        me.from_pydata(np.stack([X, Y, H], -1).reshape(-1, 3).tolist(), [], F.tolist())
        me.polygons.foreach_set("use_smooth", np.ones(len(F), bool))
        ca = me.color_attributes.new("w", "FLOAT_COLOR", "POINT")
        ca.data.foreach_set("color", np.concatenate([W, np.ones((N, N, 1), np.float32)], -1).ravel())
        o = bpy.data.objects.new("p", me)
        s.collection.objects.link(o)
        m = bpy.data.materials.new("m")
        m.use_nodes = True
        p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        at = m.node_tree.nodes.new("ShaderNodeVertexColor")
        at.layer_name = "w"
        m.node_tree.links.new(at.outputs[0], p.inputs["Base Color"])
        p.inputs["Roughness"].default_value = 0.9
        me.materials.append(m)
        kamera(2.0, "atas")
        simpan("bekas_%02d" % i)


if __name__ == "__main__":
    os.makedirs(RENDER, exist_ok=True)
    for n in PILIH:
        print("MULAI", n, flush=True)
        globals()[n]()
    print("SELESAI", flush=True)
