"""Tahap B: rangka, bobot halus, klip, GLB dan .blend. Cepat, bisa diulang tanpa memanggang lagi.
pakai: blender -b --factory-startup -P rupa_ekspor.py -- folder_kerja hanya=a,b [blend=folder sumber]"""
import bpy, sys, os, json, time
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ekspor_makhluk as em
from rupa_data import RUPA
from rupa_gerak import Rangka, selesaikan
from rupa_klip import KLIP
from tubuh import MAKHLUK

C = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]])       # game -> blender
Ci = C.T
FPS = {"anakan": 60}


def jarak_ruas(P, a, b):
    ab = b - a
    t = np.clip(((P - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
    return np.linalg.norm(P - a - t[:, None] * ab, axis=1)


def bobot(z, tulang, X, pisah=()):
    """tiap titik ditarik ruas terdekat dalam bagiannya, lalu bobot dirambatkan di permukaan kulit"""
    nb = [str(n) for n in z["nb"]]
    P, L, Q = z["pv"].astype(np.float32), z["pl"], z["pq"]
    n, B = len(P), len(tulang)
    pilih = np.zeros(n, np.int32)
    for i, b in enumerate(nb):
        ix = np.nonzero(L == i)[0]
        if not len(ix):
            continue
        kand = [j for j, t in enumerate(tulang) if b in t["b"] and t["bobot"]]
        assert kand, "bagian tanpa tulang: " + b
        M = X[b]
        D = []
        for j in kand:
            seg = tulang[j]["seg"] or [(tulang[j]["k"], tulang[j]["e"])]
            D.append(np.min([jarak_ruas(P[ix], M[:3, :3] @ a + M[:3, 3], M[:3, :3] @ c + M[:3, 3]) for a, c in seg], 0))
        pilih[ix] = np.array(kand)[np.argmin(D, 0)]
    # kulit padat diringkas ke simpul sel (per tulang, supaya jari berdekatan tidak menyatu)
    sel = float(z["h_sel"]) if "h_sel" in z else (P[:, 1].max() - P[:, 1].min()) * 0.0045
    kunci = np.concatenate([np.floor(P / sel).astype(np.int64), pilih[:, None]], 1)
    kunci -= kunci.min(0)
    ruas = kunci.max(0) + 1
    _, balik = np.unique(np.ravel_multi_index(kunci.T, ruas), return_inverse=True)
    m = balik.max() + 1
    c = np.bincount(balik, minlength=m).astype(np.float32)
    P = np.stack([np.bincount(balik, P[:, i], m) / c for i in range(3)], 1).astype(np.float32)
    pb = np.zeros(m, np.int32)
    pb[balik] = pilih
    pilih, Q, n = pb, balik[Q], m
    W = np.zeros((n, B), np.float32)
    W[np.arange(n), pilih] = 1
    r = np.array([t["r"] for t in tulang])[pilih]
    e = np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    e = e[e[:, 0] != e[:, 1]]
    nm = [t["n"] for t in tulang]
    gr = np.zeros(n, np.int32)                 # 0 badan, 1.. anggota yang tak boleh menyatu dengannya
    dekat = np.zeros(n, bool)                  # sekitar sendi pangkal: di sini menyambung wajar
    for g, (pangkal, anggota, rad) in enumerate(pisah):
        gr[np.isin(pilih, [nm.index(q) for q in anggota])] = g + 1
        t = tulang[nm.index(pangkal)]
        M = X[t["b"][0] if not isinstance(t["b"], str) else t["b"]]
        dekat |= np.linalg.norm(P - (M[:3, :3] @ np.asarray(t["k"], float) + M[:3, 3]), axis=1) < rad
    e = e[(gr[e[:, 0]] == gr[e[:, 1]]) | (dekat[e[:, 0]] & dekat[e[:, 1]])]
    ku = np.unique(e[:, 0].astype(np.int64) * n + e[:, 1])
    e = np.stack([ku // n, ku % n], 1)
    pj = np.linalg.norm(P[e[:, 0]] - P[e[:, 1]], axis=1)
    mulai = np.searchsorted(e[:, 0], np.arange(n))
    jml = np.bincount(e[:, 0], minlength=n).astype(np.float32)
    ada = jml > 0
    rata = np.where(ada, np.add.reduceat(pj, np.minimum(mulai, len(e) - 1)) / np.maximum(jml, 1), 1)
    ulang = int(np.clip(np.max((r / rata) ** 2) * 1.1, 20, 160))
    al = np.clip((r / rata) ** 2 / ulang, 0, 0.9)[:, None].astype(np.float32)
    # radius peralihan diratakan dulu supaya tidak ada batas kasar antarbagian
    for _ in range(12):
        al = al * 0.5 + 0.5 * np.where(ada[:, None], np.add.reduceat(al[e[:, 1]], np.minimum(mulai, len(e) - 1), 0) / np.maximum(jml, 1)[:, None], al)
    for _ in range(ulang):
        rt = np.add.reduceat(W[e[:, 1]], np.minimum(mulai, len(e) - 1), 0) / np.maximum(jml, 1)[:, None]
        W += al * np.where(ada[:, None], rt - W, 0)
    # pindah ke kulit ringan
    from mathutils.kdtree import KDTree
    kd = KDTree(n)
    for i, p in enumerate(P):
        kd.insert(p, i)
    kd.balance()
    V_ = z["v"]
    O = np.zeros((len(V_), B), np.float32)
    vg, vd = np.zeros(len(V_), np.int32), np.zeros(len(V_), bool)
    for i, p in enumerate(V_):
        tt = kd.find_n(p, 4)
        vg[i], vd[i] = gr[tt[0][1]], dekat[tt[0][1]]
        for _, j, d in tt:
            if gr[j] == vg[i] or vd[i]:
                O[i] += W[j] / (d + 1e-3)
    ix = np.argsort(-O, 1)[:, :4]
    w = np.take_along_axis(O, ix, 1)
    w[w < w[:, :1] * 0.02] = 0
    return ix, w / w.sum(1, keepdims=True), vg, vd


def pisah_lengan(rig, rad):
    """lengan yang menempel ke rusuk pada pose dasar tidak boleh menyeret kulit rusuk"""
    o = []
    for S in "LR":
        if "lengan" + S in rig.t:
            ang = []
            for n in rig.t:
                m = n
                while m and m != "lengan" + S:
                    m = rig.i[m]
                if m:
                    ang.append(n)
            o.append(("lengan" + S, tuple(ang), rad))
    return o


def potong(v, f, uv, fl, vg, vd):
    """buang muka yang menjembatani anggota dan badan jauh dari sendi, lalu tutup lubangnya"""
    from mathutils.geometry import tessellate_polygon
    G, D = vg[f], vd[f]
    buang = (G.max(1) != G.min(1)) & ~D.all(1)
    if not buang.any():
        return f, uv, fl

    def rusuk(q):
        return {(int(a), int(b)) for t in q for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}
    lama = rusuk(f)
    uvl = uv.reshape(-1, 3, 2)
    f2, uv2, fl2 = f[~buang], uvl[~buang], fl[~buang]
    sisa = rusuk(f2)
    tepi = [(a, b) for a, b in sisa if (b, a) not in sisa and (b, a) in lama]
    lanjut = {}
    for a, b in tepi:
        lanjut.setdefault(a, []).append(b)
    uvv = {}
    flv = {}
    for t, u, l in zip(f2, uv2, fl2):
        for k in range(3):
            uvv[int(t[k])], flv[int(t[k])] = u[k], l
    bf, bu, bl, terbuka = [], [], [], 0
    while lanjut:
        a0 = next(iter(lanjut))
        jl = [a0]
        while True:
            c = lanjut.get(jl[-1])
            if not c:
                terbuka += 1
                jl = []
                break
            b = c.pop()
            if not c:
                del lanjut[jl[-1]]
            if b in jl:
                jl = jl[jl.index(b):]
                break
            jl.append(b)
        if len(jl) < 3:
            continue
        for t in tessellate_polygon([[Vector(v[q]) for q in jl]]):
            q = [jl[k] for k in t]
            if any((q[k], q[(k + 1) % 3]) in sisa for k in range(3)):
                q = q[::-1]
            bf.append(q)
            bu.append([uvv[k] for k in q])
            bl.append(flv[q[0]])
    print("  pisah: %d muka dibuang, %d penutup, %d tepi terbuka" % (buang.sum(), len(bf), terbuka), flush=True)
    if bf:
        f2, uv2, fl2 = np.concatenate([f2, bf]), np.concatenate([uv2, np.array(bu, uv2.dtype)]), np.concatenate([fl2, np.array(bl, fl2.dtype)])
    return f2, uv2.reshape(-1, 2), fl2


def bola_mata(P, r, c, pipih=1.0, celah=1.0, seg=10, rg=5):
    """kubah menghadap c; UV jari-jari dari pusat (pupil) ke tepi"""
    from medan import basis
    B = basis(c)
    v, tx = [P + B[:, 2] * r * pipih], [(0.5, 0.5)]
    f = []
    for i in range(1, rg):
        a = i / (rg - 1) * np.pi * 0.52
        for j in range(seg):
            b = j / seg * 2 * np.pi
            v.append(P + r * (B[:, 2] * np.cos(a) * pipih + np.sin(a) * (B[:, 0] * np.cos(b) + B[:, 1] * np.sin(b))))
            tx.append((0.5 + 0.5 * celah * i / (rg - 1) * np.cos(b), 0.5 + 0.5 * i / (rg - 1) * np.sin(b)))
    for j in range(seg):
        f.append((0, 1 + j, 1 + (j + 1) % seg))
    for i in range(rg - 2):
        for j in range(seg):
            a, b = 1 + i * seg + j, 1 + i * seg + (j + 1) % seg
            f += [(a, a + seg, b + seg), (a, b + seg, b)]
    f = np.array(f)
    return np.array(v), f, np.array(tx, np.float32)[f.ravel()]


def rebahkan(tinggi_, p, tulang):
    """cari koreksi sudut supaya pose akhir benar-benar rebah: rata-rata tinggi kulit di atas titik terendahnya sekecil mungkin"""
    sal = [(n, 0) for n in ("pinggul", "perut", "dada", "leher", "kepala")] + [(n + S, a) for S in "LR" for n in ("paha", "betis", "lengan", "hasta") for a in (0, 2)] + [("pinggul", 2)]
    sal = [q for q in sal if q[0] in tulang]
    d = {}

    def nilai(x):
        q = dict(p)
        for (n, a), v in x.items():
            b = np.array(q.get(n, (0, 0, 0)), float)
            b[a] += v
            q[n] = b
        y = tinggi_(q)
        return y.mean() - y.min() + 1.2e-5 * sum(v * v for v in x.values())
    c = nilai(d)
    for lk in (14, 7, 3):
        for _ in range(3):
            for k in sal:
                for tanda in (1, -1):
                    e = dict(d)
                    e[k] = np.clip(e.get(k, 0) + tanda * lk, -42, 42)
                    ce = nilai(e)
                    if ce < c - 1e-5:
                        d, c = e, ce
                        break
    o = {}
    for (n, a), v in d.items():
        o.setdefault(n, np.zeros(3))[a] = v
    return o


def buat(nama, kerja, dblend):
    t0 = time.time()
    rp = RUPA[nama]
    z = dict(np.load(os.path.join(kerja, "kulit", nama + ".npz")))
    nb = [str(n) for n in z["nb"]]
    X = {n: z["X"][i] for i, n in enumerate(nb)}
    s, y0 = float(z["skala"]), float(z["y0"])
    tulang, mata = rp["tulang"]()
    rig = Rangka(tulang, X, s, y0)
    B = [t["n"] for t in tulang]
    assert len(B) <= 45, "%s: %d tulang" % (nama, len(B))
    em.kosongkan()
    sc = bpy.context.scene
    fps = FPS.get(nama, 30)
    sc.render.fps = fps
    o = np.array([0, y0, 0])
    # ---- rangka
    ad = bpy.data.armatures.new("Rangka")
    ar = bpy.data.objects.new("Rangka", ad)
    sc.collection.objects.link(ar)
    em.aktifkan([ar])
    bpy.ops.object.mode_set(mode="EDIT")

    def ikat(n, p):
        M = rig.X[n]
        return M[:3, :3] @ p + M[:3, 3]
    for t in tulang:
        b = ad.edit_bones.new(t["n"])
        b.head = Vector(C[:3, :3] @ ikat(t["n"], rig.k[t["n"]]))
        b.tail = Vector(C[:3, :3] @ ikat(t["n"], rig.e[t["n"]]))
        b.use_connect = False
        if t["i"]:
            b.parent = ad.edit_bones[t["i"]]
    bpy.ops.object.mode_set(mode="OBJECT")
    M0 = {n: np.array(ad.bones[n].matrix_local) for n in B}
    # ---- kulit
    ix, w, vg_, vd_ = bobot(z, tulang, X, rp.get("pisah") or pisah_lengan(rig, MAKHLUK[nama]["tinggi"] * 0.1))
    print("  bobot %.0fs" % (time.time() - t0), flush=True)
    v = (z["v"] - o) * s
    f, uv, fl = potong(v, z["f"], z["uv"], z["fl"], vg_, vd_)
    bahan = np.isin(fl, [nb.index(q) for q in rp.get("menyala", [])]).astype(np.int32)
    for bn, p, r, *ar_ in mata:
        p_ = ikat(bn, (np.asarray(p) - o) * s)
        depan = rig.X[bn][:3, :3] @ np.array([0, 0, -1.0]) + np.array([np.sign(p[0]) * 0.25, 0, 0])
        if ar_:
            depan = rig.X[bn][:3, :3] @ np.asarray(ar_[0], float)
        mv, mf, mu = bola_mata(p_, r * s, depan, *ar_[1:3])
        f = np.concatenate([f, mf + len(v)])
        v = np.concatenate([v, mv])
        uv = np.concatenate([uv, mu])
        bahan = np.concatenate([bahan, np.ones(len(mf), np.int32)])
        ix = np.concatenate([ix, np.tile([[B.index(bn), 0, 0, 0]], (len(mv), 1))])
        w = np.concatenate([w, np.tile([[1.0, 0, 0, 0]], (len(mv), 1))])
    me = bpy.data.meshes.new("Kulit")
    me.from_pydata([tuple(C[:3, :3] @ p) for p in v], [], [tuple(int(i) for i in q) for q in f])
    me.uv_layers.new(name="UVMap")
    me.uv_layers[0].data.foreach_set("uv", uv.astype(np.float32).ravel())
    m1 = bpy.data.materials.new(nama + "_bahan")
    m1.use_nodes = True
    me.materials.append(m1)
    gbr = {k: bpy.data.images.load(os.path.join(kerja, "tex", "%s_%s.png" % (nama, k))) for k in "anoe"}
    if bahan.any():
        m2 = bpy.data.materials.new(nama + "_menyala")
        m2.use_nodes = True
        me.materials.append(m2)
    me.polygons.foreach_set("material_index", bahan)
    if me.validate():
        print("  mesh dirapikan: %d -> %d muka" % (len(f), len(me.polygons)), flush=True)
    me.shade_smooth()
    ob = bpy.data.objects.new("Kulit", me)
    sc.collection.objects.link(ob)
    for j, n in enumerate(B):
        vg = ob.vertex_groups.new(name=n)
        for k in range(4):
            q = np.nonzero((ix[:, k] == j) & (w[:, k] > 0))[0]
            for i in q:
                vg.add([int(i)], float(w[i, k]), "REPLACE")
    ob.parent = ar
    md = ob.modifiers.new("Rangka", "ARMATURE")
    md.object = ar
    # ---- klip
    ar.animation_data_create()
    ld = {n: (np.linalg.inv(M0[rig.i[n]]) @ M0[n] if rig.i[n] else M0[n]) for n in B}
    ldi = {n: np.linalg.inv(ld[n]) for n in B}
    Xi = {n: np.linalg.inv(rig.X[n]) for n in B}
    v4 = np.concatenate([v, np.ones((len(v), 1))], 1)
    laporan = {}

    def kulit_y(p):
        G, kr = selesaikan(rig, p, **rp.get("kutub", {}))
        y = {}
        for n in B:
            R, th = G[n]
            M = np.eye(4)
            M[:3, :3] = R
            M[:3, 3] = th - R @ rig.k[n]
            y[n] = M @ Xi[n]
        S = np.array([y[n] for n in B])
        ym = np.zeros(len(v))
        for k in range(4):
            ym += w[:, k] * np.einsum("ij,ij->i", S[ix[:, k], 1], v4)
        return ym, y, kr
    for kn, kl in KLIP[nama](rig).items():
        if kn == "mati" and "pinggul" in rig.t and nama != "induk":
            f0, L0 = kl["f"], kl["lama"]
            kor = rebahkan(lambda q: kulit_y(q)[0], f0(L0), rig.t)

            def f1(t):
                u = np.clip((t / L0 - 0.50) / 0.17, 0, 1)
                o_ = dict(f0(t))
                for n, a in kor.items():
                    o_[n] = np.asarray(o_.get(n, (0, 0, 0)), float) + a * u * u * (3 - 2 * u)
                return o_
            kl["f"] = f1
        N = max(2, int(round(kl["lama"] * fps)))
        Y, kurang, bawah = [], 0.0, []
        for i in range(N + 1):
            t = kl["lama"] * ((i % N if kl["ulang"] else i) / N)
            p = kl["f"](t)
            ym, y, kr = kulit_y(p)
            kurang = max(kurang, kr)
            bawah.append(ym.min())
            Y.append(y)
        bawah = np.array(bawah)
        naik = np.maximum(0, -bawah)
        if kl["lantai"] == "mati":             # tubuh yang tumbang selalu menyentuh lantai
            u = np.linspace(0, 1, N + 1)
            naik = naik + np.where(u > 0.72, -np.maximum(0, bawah), 0) * np.clip((u - 0.72) / 0.12, 0, 1)
        if kl["lantai"]:
            for _ in range(2):                 # ratakan supaya tidak bergetar, tetap tidak tembus
                h = np.convolve(np.pad(naik, 2, mode="wrap" if kl["ulang"] else "edge"), np.ones(5) / 5, "valid")
                naik = np.maximum(h, naik)
        act = bpy.data.actions.new(kn)
        slot = act.slots.new("OBJECT", "Rangka")
        lay = act.layers.new("L")
        st = lay.strips.new(type="KEYFRAME")
        cb = st.channelbag(slot, ensure=True)
        nilai = {n: np.zeros((N + 1, 7)) for n in B}
        lalu = {}
        for i, y in enumerate(Y):
            P = {}
            for n in B:
                T_ = np.eye(4)
                T_[1, 3] = naik[i]
                P[n] = C @ (T_ @ y[n]) @ Ci @ M0[n]
            for n in B:
                L_ = ldi[n] @ ((np.linalg.inv(P[rig.i[n]]) @ P[n]) if rig.i[n] else P[n])
                q = Matrix(L_[:3, :3]).to_quaternion()
                if n in lalu and lalu[n].dot(q) < 0:
                    q.negate()
                lalu[n] = q
                nilai[n][i, :3] = L_[:3, 3]
                nilai[n][i, 3:] = q[:]
        fr = np.arange(N + 1, dtype=np.float32)
        for n in B:
            pb = ar.pose.bones[n]
            pb.rotation_mode = "QUATERNION"
            a = nilai[n]
            sal = [("rotation_quaternion", j, a[:, 3 + j]) for j in range(4)]
            if np.abs(a[:, :3]).max() > 1e-4:
                sal += [("location", j, a[:, j]) for j in range(3)]
            for jalur, j, d in sal:
                fc = cb.fcurves.new('pose.bones["%s"].%s' % (n, jalur), index=j)
                fc.keyframe_points.add(N + 1)
                fc.keyframe_points.foreach_set("co", np.stack([fr, d.astype(np.float32)], 1).ravel())
                fc.keyframe_points.foreach_set("interpolation", [1] * (N + 1))
                fc.update()
        act.use_fake_user = True
        ar.animation_data.action = act
        ar.animation_data.action_slot = slot
        laporan[kn] = dict(lama=round(N / fps, 4), ulang=kl["ulang"], kena=None if kl["kena"] is None else round(kl["kena"] / (N / fps), 4), laju=kl["laju"],
                           kurang=round(float(kurang), 3), lantai=[round(float((bawah + naik).min()), 3), round(float((bawah + naik).max()), 3)])
        print("  %-8s %.2fs  kaki kurang %.3f  lantai %s  mentah %.3f" % (kn, N / fps, kurang, laporan[kn]["lantai"], bawah.min()), flush=True)
    print("  klip %.0fs" % (time.time() - t0), flush=True)
    ar.animation_data.action = bpy.data.actions["diam"]
    ar.animation_data.action_slot = bpy.data.actions["diam"].slots[0]
    glb = os.path.join(kerja, "glb", nama + ".glb")
    em.aktifkan([ar, ob], ar)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_materials="EXPORT", export_tangents=True, export_yup=True,
                              export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_range=False, export_anim_slide_to_zero=True,
                              export_optimize_animation_size=True, export_influence_nb=4, export_all_influences=False, export_def_bones=False, export_rest_position_armature=True,
                              export_morph=False)
    tri = len(f)
    json.dump(dict(tri=tri, tulang=len(B), tinggi=MAKHLUK[nama]["tinggi"], klip=laporan), open(os.path.join(kerja, "laporan", nama + ".json"), "w"), indent=1)
    if dblend:
        em.pasang_tekstur(m1, gbr)
        if bahan.any() and rp.get("menyala"):
            em.pasang_tekstur(m2, gbr)
        for im in gbr.values():
            im.scale(1024, 1024) if im.size[0] > 1024 else None
            im.pack()
        os.makedirs(dblend, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(dblend, nama + "_rangka.blend"), compress=True)
    print("RUPA %s tri %d tulang %d %.0fs" % (nama, tri, len(B), time.time() - t0), flush=True)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    opsi = dict(a.split("=", 1) for a in argv[1:])
    for d in ("glb", "laporan"):
        os.makedirs(os.path.join(argv[0], d), exist_ok=True)
    for nm in opsi["hanya"].split(","):
        buat(nm, argv[0], opsi.get("blend"))
    print("SELESAI")
