"""Model papan rambu, label ukir, lampu tulisan, bingkai denah, dan layar dinding (Blender 5.x, tanpa antarmuka).
blender -b --factory-startup -P tools/papan_hd/bangun.py -- <papan.glb> <bentuk.json> [<papan.blend> <atlas.json> <cetak_a.png> <cetak_e.png> <catat.json...>]
Koordinat game: X kanan, Y atas, Z ke arah pembaca (meter). Titik di luar tengah boleh digeser generator supaya
satu bentuk pas untuk semua ukuran papan tanpa melarkan bingkai dan baut."""
import bpy, json, math, sys

arg = sys.argv[sys.argv.index("--") + 1:]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
G = lambda p: (p[0], -p[2], p[1])
BENTUK = {}


class M:
    def __init__(s, w, h):
        s.w, s.h, s.v, s.f = w, h, [], []          # f: (indeks, uv, bahan)

    def cincin(s, w, h, r, d, z, cx=0.0, cy=0.0, n=2):
        """garis tepi persegi bersudut bulat, menyusut d"""
        a, b, r = w / 2 - d, h / 2 - d, max(r - d, 0.0025)
        i = len(s.v)
        for sx, sy, t0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
            for k in range(n + 1):
                t = math.radians(t0 + 90 * k / n)
                s.v.append((cx + sx * (a - r) + r * math.cos(t), cy + sy * (b - r) + r * math.sin(t), z))
        return list(range(i, len(s.v)))

    def profil(s, w, h, r, prof, bahan, muka=None, cx=0.0, cy=0.0, alas=True, n=2):
        """prof: [(susut, z), ...] dari belakang ke depan; cincin terakhir ditutup bahan `muka`"""
        c = [s.cincin(w, h, r, d, z, cx, cy, n) for d, z in prof]
        for a, b in zip(c, c[1:]):
            for i in range(len(a)):
                j = (i + 1) % len(a)
                q = (a[i], a[j], b[j], b[i])
                s.f.append((q, [(s.v[k][0] / w + .5, s.v[k][1] / h + .5) for k in q], bahan))
        if alas:
            q = tuple(reversed(c[0]))
            s.f.append((q, [(s.v[k][0] / w + .5, s.v[k][1] / h + .5) for k in q], bahan))
        q = tuple(c[-1])
        x0, x1 = min(s.v[k][0] for k in q), max(s.v[k][0] for k in q)
        y0, y1 = min(s.v[k][1] for k in q), max(s.v[k][1] for k in q)
        s.f.append((q, [((s.v[k][0] - x0) / (x1 - x0), 1 - (s.v[k][1] - y0) / (y1 - y0)) for k in q], muka or bahan))

    def putar(s, cx, cy, prof, bahan, n=6, tutup=True):
        """benda putar bersumbu Z: prof [(r, z), ...] belakang ke depan"""
        c = []
        for r, z in prof:
            i = len(s.v)
            s.v += [(cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n), z) for k in range(n)]
            c.append(list(range(i, i + n)))
        for a, b in zip(c, c[1:]):
            for i in range(n):
                j = (i + 1) % n
                s.f.append(((a[i], a[j], b[j], b[i]), [(i / n, 0), (j / n if j else 1, 0), (j / n if j else 1, 1), (i / n, 1)], bahan))
        if tutup:
            s.f.append((tuple(c[-1]), [(.5 + .5 * math.cos(2 * math.pi * k / n), .5 + .5 * math.sin(2 * math.pi * k / n)) for k in range(n)], bahan))

    def baut(s, cx, cy, z, r, t=None):
        t = t or r * .5
        s.putar(cx, cy, [(r, z - .001), (r, z + t * .4), (r * .62, z + t)], "baut", 6)

    def pipa_y(s, x, z, r, y0, y1, bahan, n=8):
        i = len(s.v)
        for y in (y0, y1):
            s.v += [(x + r * math.cos(2 * math.pi * k / n), y, z - r * math.sin(2 * math.pi * k / n)) for k in range(n)]
        for k in range(n):
            j = (k + 1) % n
            s.f.append(((i + k, i + j, i + n + j, i + n + k), [(k / n, 0), ((k + 1) / n, 0), ((k + 1) / n, 1), (k / n, 1)], bahan))

    def simpan(s, nama):
        me = bpy.data.meshes.new(nama)
        me.from_pydata([G(p) for p in s.v], [], [f[0] for f in s.f])
        uv = me.uv_layers.new(name="UVMap")
        mats = []
        for f, p in zip(s.f, me.polygons):
            if f[2] not in mats:
                mats.append(f[2])
                me.materials.append(bpy.data.materials.get(f[2]) or bpy.data.materials.new(f[2]))
            p.material_index = mats.index(f[2])
            p.use_smooth = True
            for li, t in zip(p.loop_indices, f[1]):
                uv.data[li].uv = (t[0], 1 - t[1])       # glTF membalik V: di Godot v = 0 berada di atas
        me.set_sharp_from_angle(angle=math.radians(38))
        me.validate()
        o = bpy.data.objects.new(nama, me)
        bpy.context.scene.collection.objects.link(o)
        BENTUK[nama] = {"w": s.w, "h": s.h, "segitiga": sum(len(p.vertices) - 2 for p in me.polygons)}
        return o


# ------------------------------------------------------------------ rambu
m = M(1.0, 0.4)                          # pelat baja lipat: bibir timbul, muka cetak sedikit masuk, empat baut
m.profil(1.0, .4, .016, [(.004, -.009), (0, -.006), (0, .011), (.003, .015), (.009, .015), (.0115, .0125)], "cat_tepi", "muka")
for sx in (-1, 1):
    for sy in (-1, 1):
        m.baut(sx * (.5 - .026), sy * (.2 - .026), .0125, .008)
m.simpan("pelat")
for nama, titik in (("dudukan4", [(-1, -1), (1, -1), (1, 1), (-1, 1)]), ("dudukan2", [(-1, 0), (1, 0)])):
    m = M(1.0, 0.4)                      # selongsong jarak antara pelat dan dinding; z -1 ditarik sampai dinding
    for sx, sy in titik:
        m.putar(sx * (.5 - .055), sy * (.2 - .055), [(.021, -1.0), (.013, -.007), (.013, -.004)], "baja", 8, False)
    m.simpan(nama)
m = M(.3, .08)                           # label ukir dua lapis
m.profil(.3, .08, .006, [(0, -.010), (0, -.0008), (.0014, .0008)], "karet", "muka", n=2)
for sx in (-1, 1):
    m.baut(sx * (.15 - .010), 0, .0008, .0042, .0018)
m.simpan("tag")
m = M(.4, .12)                           # lampu tulisan: rumah karet, kaca gelap masuk 4 mm
m.profil(.4, .12, .012, [(.002, -.014), (0, -.010), (0, .004), (.003, .008), (.009, .008), (.0115, .0035)], "karet", "muka")
m.simpan("led")
m = M(1.0, .5)                           # panel lantai antiselip, tepi landai sampai lantai
m.profil(1.0, .5, .03, [(0, -.014), (.018, -.001)], "cat_tepi", "muka", alas=False)
m.simpan("lantai")
m = M(1.0, 1.0)
m.profil(1.0, 1.0, .004, [(0, -.006), (0, 0)], "karet", "muka", n=1)
m.simpan("rata")
m = M(0.0, 1.0)                          # batang gantung / kaki papan bebas, dengan flens di kedua ujung
i = len(m.v)
for y, r in ((-.5, .026), (-.488, .026), (-.488, .0085), (.488, .0085), (.488, .026), (.5, .026)):
    m.v += [(r * math.cos(math.pi * k / 4), y, -r * math.sin(math.pi * k / 4)) for k in range(8)]
for a in range(5):
    for k in range(8):
        j = (k + 1) % 8
        m.f.append(((i + a * 8 + k, i + a * 8 + j, i + a * 8 + 8 + j, i + a * 8 + 8 + k), [(k / 8, a / 5), ((k + 1) / 8, a / 5), ((k + 1) / 8, (a + 1) / 5), (k / 8, (a + 1) / 5)], "baja"))
m.simpan("batang")
m = M(1.0, 1.0)                          # tanda pipa: busur jari-jari satu
n = 8
for i in range(n + 1):
    t = -.97 + 1.94 * i / n
    m.v += [(-.5, math.sin(t), math.cos(t)), (.5, math.sin(t), math.cos(t))]
for i in range(n):
    m.f.append(((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2), [(0, 1 - i / n), (1, 1 - i / n), (1, 1 - (i + 1) / n), (0, 1 - (i + 1) / n)], "muka"))
m.simpan("pipa")

# ------------------------------------------------------------------ bingkai denah 2,1 x 1,4 (aluminium jepit)
m = M(2.1, 1.4)
m.profil(2.1, 1.4, .012, [(0, -.050), (0, .010), (.005, .018), (.014, .021), (.026, .018), (.034, .009), (.036, .006)], "alu", "muka")
for sx in (-1, 1):
    for sy in (-1, 1):
        m.profil(.085, .085, .014, [(0, -.045), (0, .019), (.004, .0245)], "baja", cx=sx * (1.05 - .036), cy=sy * (.7 - .036), alas=False)
        m.baut(sx * (1.05 - .036), sy * (.7 - .036), .0245, .011)
m.simpan("bingkai")

# ------------------------------------------------------------------ layar dinding ruang kontrol 3,5 x 2,1
m = M(3.5, 2.1)
m.profil(3.5, 2.1, .05, [(.02, -.03), (0, -.02), (0, .070), (.016, .088), (.062, .088), (.082, .058)], "cat_tepi", "muka", n=3)
for sx in (-1, 1):
    for y in (-.95, 0, .95):
        m.baut(sx * (1.75 - .036), y, .088, .012)
    for x in (.55, 1.15):
        for y in (-1.014, 1.014):
            m.baut(sx * x, y, .088, .012)
    # gagang angkat di sisi rumah
    x = sx * 1.765
    m.profil(.05, .34, .012, [(0, .012), (0, .046), (.006, .052)], "baja", cx=x, cy=0)
for i in range(18):                       # kisi buang panas di atas
    m.profil(.085, .018, .006, [(0, .020), (0, .060), (.004, .064)], "karet", cx=-1.02 + i * .12, cy=1.053, alas=False, n=1)
m.profil(.46, .036, .006, [(0, .08), (0, .092), (.002, .094)], "baja", cx=0, cy=-1.014, alas=False)   # pelat nama + tombol
for i in range(4):
    m.putar(-.17 + i * .052, -1.014, [(.012, .092), (.012, .100), (.009, .102)], "karet" if i else "merah", 10)
m.putar(.18, -1.014, [(.008, .092), (.006, .098)], "hijau", 8)
m.profil(.56, .20, .014, [(0, -.02), (0, .058), (.006, .066)], "cat_tepi", cx=-1.1, cy=-1.27)         # kotak sambung dan kabel
for dx in (-.23, .23):
    for dy in (-.07, .07):
        m.baut(-1.1 + dx, -1.27 + dy, .066, .009)
for dx in (-.14, 0, .14):
    m.pipa_y(-1.1 + dx, .024, .016, -1.18, -1.045, "karet")
    m.pipa_y(-1.1 + dx, .024, .024, -1.18, -1.150, "baja")
    m.pipa_y(-1.1 + dx, .024, .024, -1.075, -1.045, "baja")
m.simpan("layar_dinding")

# ------------------------------------------------------------------ panel status 1,1 x 0,9
m = M(1.1, .9)
m.profil(1.1, .9, .02, [(0, -.026), (0, .050), (.006, .060), (.026, .060), (.031, .0545)], "cat_tepi", "muka")
for sx in (-1, 1):
    for sy in (-1, 1):
        m.baut(sx * (.55 - .052), sy * (.45 - .052), .0545, .010)
    m.pipa_y(sx * .3, .025, .017, .445, .80, "karet")
    m.pipa_y(sx * .3, .025, .026, .445, .485, "baja")
    m.profil(.09, .03, .008, [(0, -.02), (0, .044), (.003, .047)], "baja", cx=sx * .3, cy=.72)
m.simpan("panel_alat")

# ------------------------------------------------------------------ lambang perisai 0,5 x 0,56 (timbul)
m = M(.5, .56)
m.profil(.5, .56, .03, [(0, -.004), (0, .012), (.004, .016), (.012, .016), (.015, .013)], "cat_tepi", "muka")


def perisai(k):
    kiri = [(0, .215), (-.075, .185), (-.165, .175), (-.168, .03), (-.140, -.075), (-.085, -.155), (0, -.215)]
    p = kiri + [(-x, y) for x, y in reversed(kiri[1:-1])]
    return [(x * k, y * k) for x, y in p]


def sisi(A, B, z0, z1, b):               # sabuk di antara dua garis perisai
    n = len(A); i = len(m.v)
    m.v += [(x, y, z0) for x, y in A] + [(x, y, z1) for x, y in B]
    for a in range(n):
        c = (a + 1) % n
        m.f.append(((i + a, i + c, i + n + c, i + n + a), [(0, 0), (1, 0), (1, 1), (0, 1)], b))
    return i + n


def isi(B, z, b):                        # muka penutup
    i = len(m.v); m.v += [(x, y, z) for x, y in B]
    m.f.append((tuple(range(i, i + len(B))), [(x / .4 + .5, y / .5 + .5) for x, y in B], b))


sisi(perisai(1), perisai(.95), .012, .026, "kuning")
sisi(perisai(.95), perisai(.84), .026, .026, "kuning")        # bibir kuning
sisi(perisai(.84), perisai(.80), .026, .019, "cat_tepi")      # parit gelap
isi(perisai(.80), .019, "cat_tepi")
sisi(perisai(.66), perisai(.60), .018, .032, "kuning")        # perisai dalam timbul
isi(perisai(.60), .032, "kuning")
for sx in (-1, 1):
    for sy in (-1, 1):
        m.baut(sx * .215, sy * .245, .013, .008)
m.simpan("perisai")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=arg[0], export_format="GLB", export_yup=True, export_materials="EXPORT", export_apply=False, export_animations=False)
json.dump(BENTUK, open(arg[1], "w"), indent=1)
print("SEGITIGA", {k: v["segitiga"] for k, v in BENTUK.items()})

# ------------------------------------------------------------------ berkas kerja .blend: seluruh papan dengan cetakannya
if len(arg) > 2:
    at = json.load(open(arg[3], encoding="utf8"))
    mat = bpy.data.materials.new("papan_atlas"); mat.use_nodes = True
    nt = mat.node_tree; bs = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
    for berkas, soket in ((arg[4], "Base Color"), (arg[5], "Emission Color")):
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(berkas); t.image.pack()
        nt.links.new(t.outputs[0], bs.inputs[soket])
    bs.inputs["Emission Strength"].default_value = 1.0
    bs.inputs["Roughness"].default_value = .5
    dasar = {o.name: o for o in bpy.data.objects}
    peta = {"led": "led", "lantai": "lantai", "pelat": "pelat", "stensil": "pelat", "dek": "pelat", "mistar": "pelat", "tag": "tag", "nomor": "tag"}
    gbr = {"skema": "layar_dinding", "denah": "bingkai", "bengkel": "bingkai", "status": "panel_alat", "perisai": "perisai"}
    x = y = tinggi = 0.0
    lihat = set()
    for c in arg[6:]:
        for k, e in json.load(open(c, encoding="utf8")).items():
            if k in lihat or k not in at["cetak"] or e["gaya"] == "pipa":
                continue
            lihat.add(k)
            nm = peta.get(e["gaya"]) or gbr.get(e["teks"].split("_")[0], "rata")
            me = dasar[nm].data.copy(); inf = BENTUK[nm]
            dx, dy = (e["w"] - inf["w"]) / 2, (e["h"] - inf["h"]) / 2
            for v in me.vertices:
                if abs(v.co.x) > .02: v.co.x += math.copysign(dx, v.co.x)
                if abs(v.co.z) > .02: v.co.z += math.copysign(dy, v.co.z)
            uv = me.uv_layers[0].data
            for p in me.polygons:
                b = me.materials[p.material_index].name
                r = at["cetak"][k] if b == "muka" else at["warna"][b]
                for li in p.loop_indices:
                    u, w = uv[li].uv[0], 1 - uv[li].uv[1]
                    uv[li].uv = (r[0] + (r[2] - r[0]) * min(max(u, 0), 1), 1 - (r[1] + (r[3] - r[1]) * min(max(w, 0), 1)))
            me.materials.clear(); me.materials.append(mat)
            for p in me.polygons: p.material_index = 0
            o = bpy.data.objects.new((e["teks"].split("\n")[0])[:40], me)
            if x + e["w"] > 16:
                x, y, tinggi = 0.0, y - tinggi - .15, 0.0
            o.location = (x + e["w"] / 2, 0, y - e["h"] / 2); x += e["w"] + .15; tinggi = max(tinggi, e["h"])
            bpy.context.scene.collection.objects.link(o)
    for i, o in enumerate(dasar.values()):
        o.location = (-3 - (i % 2) * 4, 0, -i * 1.4)
    for a in bpy.data.screens:
        for ar in a.areas:
            for sp in ar.spaces:
                if sp.type == "VIEW_3D": sp.shading.type = "MATERIAL"
    bpy.ops.wm.save_as_mainfile(filepath=arg[2], compress=True)
