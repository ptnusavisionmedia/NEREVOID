"""Data rangka tiap makhluk: pose ikat, tulang, mata. Koordinat = koordinat pahat (Y atas, depan -Z, meter pahat).
Tulang: dict(n nama, i induk, b bagian kulit, k kepala, e ekor, r jari peralihan bobot, seg ruas tambahan, bobot False = tidak menarik kulit)."""
import numpy as np
from medan import V, satuan, basis, putar

RUPA = {}


def ikatan(rp, bagian):
    """transformasi pahat -> pose ikat per bagian"""
    X = {}

    def hit(n):
        if n in X:
            return X[n]
        induk, s = bagian[n]
        M = np.eye(4)
        R = putar(*rp.get("ikat", {}).get(n, (0, 0, 0)))
        M[:3, :3] = R
        M[:3, 3] = s - R @ s
        X[n] = (hit(induk) @ M) if induk else M
        return X[n]
    for n in bagian:
        hit(n)
    return X


def T(n, i, b, k, e, r, seg=None, bobot=True):
    return dict(n=n, i=i, b=b if isinstance(b, (list, tuple)) else [b], k=V(k), e=V(e), r=r, seg=[(V(p), V(q)) for p, q in seg] if seg else None, bobot=bobot)


def titik_jari(w, maju, telapak, s=1.0, tekuk=0.5, sisi=1, jari=4, pjg=1.0, buka=0.0):
    """ruas jari sama persis dengan tubuh.tangan"""
    w, f = V(w), satuan(maju)
    n = satuan(V(telapak) - f * np.dot(telapak, f))
    t = np.cross(f, n) * sisi
    out = []
    for i in range(jari):
        u = (0.5 - i / (jari - 1)) if jari > 1 else 0
        p = w + f * (0.094 - abs(u - 0.12) * 0.02) * s + t * u * 0.066 * s
        d = satuan(f + t * u * (0.25 + buka))
        L = V(0.044, 0.028, 0.022) * s * pjg * (1 - abs(u - 0.1) * 0.34)
        a, q = 0.0, [p]
        tk = tekuk * (0.85 + 0.3 * ((i * 7) % 3) / 2)
        for j in range(3):
            a += tk * (0.6, 0.9, 0.7)[j]
            p = p + satuan(d * np.cos(a) + n * np.sin(a)) * L[j]
            q.append(p)
        out.append(q)
    p = w + f * 0.03 * s + t * 0.03 * s
    d = satuan(f * 0.75 + t * 0.7 + n * 0.35)
    ibu = [p]
    for L in (0.036, 0.028, 0.022):
        p = p + d * L * s * pjg
        ibu.append(p)
        d = satuan(d + n * 0.3 * tekuk + f * 0.25)
    return out, ibu


def tulang_tangan(d, S, b, w, maju, telapak, cakar=0.0, r=0.007, **kw):
    """tangan + dua kelompok jari berbuku dua + ibu jari"""
    kw.setdefault("sisi", 1 if S == "R" else -1)
    jr, ibu = titik_jari(w, maju, telapak, **kw)
    bagi = [jr[:len(jr) // 2 + len(jr) % 2], jr[len(jr) // 2 + len(jr) % 2:]]
    pk = np.mean([q[0] for q in jr], 0)
    f_ = satuan(maju)
    n_ = satuan(V(telapak) - f_ * np.dot(telapak, f_))
    awal = len(d)
    d.append(T("tangan" + S, "hasta" + S, b, w, pk, r * 1.8, [(w, q[0]) for q in jr] + [(w, ibu[0])]))
    for i, g in enumerate(bagi):
        a, m, e = np.mean([q[0] for q in g], 0), np.mean([q[1] for q in g], 0), np.mean([q[3] for q in g], 0)
        ar = [satuan(q[3] - q[2]) for q in g]
        d.append(T("jari%d%s" % (i + 1, S), "tangan" + S, b, a, m, r, [(q[0], q[1]) for q in g]))
        d.append(T("ruas%d%s" % (i + 1, S), "jari%d%s" % (i + 1, S), b, m, e, r, [(q[1], q[2]) for q in g] + [(q[2], q[3] + u * cakar) for q, u in zip(g, ar)]))
    d.append(T("ibu" + S, "tangan" + S, b, ibu[0], ibu[-1], r, [(ibu[0], ibu[1]), (ibu[1], ibu[2]), (ibu[2], ibu[3] + satuan(ibu[3] - ibu[2]) * cakar)]))
    for t in d[awal:]:                # sumbu tekuk: x+ = mengepal pada kedua sisi
        t["sb"] = np.stack([np.cross(f_, n_), f_, n_], 1)


def manusia(J, dada, kepala, puncak, rahang, tangan, kaki, r=1.0, bobot_kepala=None, bobot_rahang=None, tapak=0.10):
    """rangka dua kaki. J titik sendi; dada = titik tekuk tengah punggung; kepala = pangkal tengkorak; rahang = (engsel, dagu) atau None;
    tangan[S] = argumen tulang_tangan; kaki[S] = (mata kaki, bola kaki, ujung)"""
    d = [T("akar", None, "pinggul", (0, 0, 0), (0, 0.15, 0), 0.05, bobot=False),
         T("pinggul", "akar", "pinggul", J["pinggul"], J["badan"], 0.05 * r),
         T("perut", "pinggul", "badan", J["badan"], dada, 0.06 * r),
         T("dada", "perut", "badan", dada, J["kepala"], 0.055 * r),
         T("leher", "dada", "kepala", J["kepala"], kepala, 0.03 * r),
         T("kepala", "leher", "kepala", kepala, puncak, 0.014 * r, bobot_kepala)]
    if rahang:
        d.append(T("rahang", "kepala", "kepala", rahang[0], rahang[1], 0.008 * r, bobot_rahang))
    for S, x in (("L", -1), ("R", 1)):
        a = J["lengan" + S]
        d.append(T("bahu" + S, "dada", "badan", V(a[0] * 0.3, a[1], a[2]), a, 0.05 * r))
        d.append(T("lengan" + S, "bahu" + S, "lengan" + S, a, J["hasta" + S], 0.035 * r))
        d.append(T("hasta" + S, "lengan" + S, "hasta" + S, J["hasta" + S], J["pgl" + S], 0.03 * r))
        if "ujung" in tangan[S]:                  # kepalan utuh tanpa jari
            d.append(T("tangan" + S, "hasta" + S, "hasta" + S, J["pgl" + S], tangan[S]["ujung"], tangan[S]["r"]))
        else:
            tulang_tangan(d, S, "hasta" + S, J["pgl" + S], **tangan[S])
        m, bl, uj = kaki[S]
        d.append(T("paha" + S, "pinggul", "paha" + S, J["paha" + S], J["betis" + S], 0.045 * r))
        d.append(T("betis" + S, "paha" + S, "betis" + S, J["betis" + S], m, 0.035 * r))
        d.append(T("kaki" + S, "betis" + S, "betis" + S, m, bl, 0.022 * r, [(m, bl), (m, V(m[0], 0.02, m[2] + tapak * 0.5))]))
        d.append(T("ujung" + S, "kaki" + S, "betis" + S, bl, uj, 0.015 * r))
    return d


# ---------------------------------------------------------------- awak
def rangka_awak(g, bungkuk, tl, tr, C, RK, s, buka, tg, kk, sbot=1.0, tambah=None):
    def f():
        from m_awak import rangka
        J = rangka(g, bungkuk, tl, tr)
        C_ = V(C)

        def P(*p):
            return C_ + RK @ (V(*p) * s)
        kaki = {}
        for S in "LR":
            m = J["mata" + S]
            fz = putar(y=kk[S]) @ V(0, 0, -1)
            kaki[S] = (m, V(m[0], 0.03, m[2]) + fz * 0.10 * sbot, V(m[0], 0.03, m[2]) + fz * 0.19 * sbot)
        dg = -0.106 - 0.022 * buka
        d = manusia(J, V(0, 1.25, 0.03 - bungkuk * 0.012), P(0, -0.045, 0.03), P(0, 0.12, 0.0),
                    (P(0, -0.035, 0.0), P(0, dg, -0.075)), tg(J), kaki,
                    bobot_kepala=[(P(0, 0.05, 0.05), P(0, 0.05, -0.05)), (P(-0.03, -0.02, -0.08), P(0.03, -0.02, -0.08)), (P(0, -0.044, -0.098), P(0, -0.044, -0.06)),
                                  (P(-0.05, -0.04, -0.03), P(-0.06, 0.02, 0.0)), (P(0.05, -0.04, -0.03), P(0.06, 0.02, 0.0)), (P(0, -0.04, 0.05), P(0, 0.02, 0.09))],
                    bobot_rahang=[(P(-0.05, -0.088, -0.02), P(-0.014, dg, -0.075)), (P(0.05, -0.088, -0.02), P(0.014, dg, -0.075)), (P(-0.02, dg + 0.014, -0.09), P(0.02, dg + 0.014, -0.09))])
        if tambah:
            d += tambah(J)
        mata = [("kepala", P(x * 0.0315, -0.0005, -0.0745), 0.0131 * s) for x in (-1, 1)]
        return d, mata
    return f


def tangan_awak(g, kw):
    def f(J):
        out = {}
        for S, x in (("L", -1), ("R", 1)):
            w, e = J["pgl" + S], J["hasta" + S]
            k = kw[S]
            mj = k.get("maju")
            out[S] = dict(maju=satuan(satuan(w - e) + V(0, -0.35, 0)) if mj is None else satuan(mj), telapak=k.get("telapak", (-x, 0, 0.35)),
                          s=k.get("s", 1.03) * g, tekuk=k["tekuk"], pjg=1.12, buka=k["buka"], cakar=0.01)
        return out
    return f


IK_LENGAN = {"lenganL": (0, 0, -34), "lenganR": (0, 0, 34)}
RUPA["awak_a"] = dict(batas=9000, h_satu=0.0042, ikat=IK_LENGAN, tulang=rangka_awak(
    1.0, 1.0, (0.0, 0.02), (0.05, 0.1), (0.006, 1.588, -0.205), putar(z=-10) @ putar(x=-4, y=8), 1.0, 1.0,
    tangan_awak(1.0, {"L": dict(tekuk=0.62, buka=0.35), "R": dict(tekuk=0.45, buka=0.35)}), {"L": 24, "R": -8}))
RUPA["awak_b"] = dict(batas=9000, h_satu=0.0044, ikat=IK_LENGAN, tulang=rangka_awak(
    1.17, 1.2, (0.02, 0.05), (0.0, 0.03), (0.012, 1.588, -0.215), putar(z=9) @ putar(x=2, y=-6), 1.05, 0.55,
    tangan_awak(1.17, {"L": dict(tekuk=0.6, buka=0.2, telapak=(1, 0, 0.4)), "R": dict(tekuk=0.6, buka=0.2, s=1.12, telapak=(-1, 0, 0.4))}), {"L": 14, "R": -14}, 1.1))


def jas_c(J):
    """ekor jas: dua tulang ayun, belakang"""
    return [T("jasL", "pinggul", "pinggul", (-0.10, 1.0, 0.10), (-0.15, 0.68, 0.16), 0.05, [((-0.12, 0.90, 0.12), (-0.17, 0.66, 0.14)), ((-0.19, 0.86, 0.0), (-0.22, 0.68, -0.02))]),
            T("jasR", "pinggul", "pinggul", (0.10, 1.0, 0.10), (0.15, 0.68, 0.16), 0.05, [((0.12, 0.90, 0.12), (0.17, 0.66, 0.14)), ((0.19, 0.86, 0.0), (0.22, 0.68, -0.02))])]


RUPA["awak_c"] = dict(batas=9500, h_satu=0.004, ikat=IK_LENGAN, tulang=rangka_awak(
    0.88, 1.5, (0.0, 0.0), (0.08, 0.17), (-0.012, 1.58, -0.235), putar(z=14) @ putar(x=6, y=-4), 0.965, 1.25,
    tangan_awak(0.88, {"L": dict(tekuk=0.5, buka=0.45, telapak=(1, 0, 0.4)), "R": dict(tekuk=0.5, buka=0.45, telapak=(-0.4, -1, 0.2), maju=(0, -0.5, -1))}), {"L": 6, "R": -26}, 0.93, jas_c))


# ---------------------------------------------------------------- selam berat
def _selam():
    J = {"pinggul": V(0, 1.0, 0.03), "badan": V(0, 1.10, 0.03), "kepala": V(0, 1.58, -0.07)}
    tg, kaki = {}, {}
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S] = V(x * 0.272, 1.475 - (0.02 if x > 0 else 0), -0.005)
        J["hasta" + S] = V(x * 0.352, 1.15, 0.02 - (0.05 if x > 0 else 0))
        J["pgl" + S] = V(x * 0.335, 0.895, -0.10 - (0.06 if x > 0 else 0))
        J["paha" + S] = V(x * 0.128, 0.955, 0.03)
        J["betis" + S] = V(x * 0.150, 0.525, -0.02)
        m = V(x * 0.158, 0.125, 0.04)
        d = satuan(J["pgl" + S] - J["hasta" + S])
        tg[S] = dict(maju=satuan(d + V(0, -0.4, 0.05)), telapak=(-x, 0, 0.35), s=1.62, tekuk=0.6, jari=3, buka=0.15, r=0.011, cakar=0.02)
        f = putar(y=-x * 12) @ V(0, 0, -1)
        kaki[S] = (m, V(m[0], 0.03, m[2]) + f * 0.13, V(m[0], 0.03, m[2]) + f * 0.22)
    HC = V(0, 1.785, -0.12)
    d = manusia(J, V(0, 1.30, 0.02), V(0, 1.62, -0.08), V(0, 1.97, -0.12), None, tg, kaki, 1.15, bobot_kepala=[(HC, HC + V(0, 0.1, 0)), (HC, HC + V(0, -0.1, -0.1))])
    for t in d:
        if t["n"] == "kepala":
            t["b"] = ["kepala", "lampu"]
    return d, []


RUPA["selam_berat"] = dict(batas=10500, h_satu=0.005, ikat={"lenganL": (0, 0, -26), "lenganR": (0, 0, 26)}, tulang=_selam, menyala=["lampu"], grup={"lampu": "lampu"})


# ---------------------------------------------------------------- pemburu
def _pemburu():
    J = {"pinggul": V(0, 1.19, 0.07), "badan": V(0, 1.27, 0.06), "kepala": V(0, 1.80, -0.13)}
    tg, kaki = {}, {}
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S] = V(x * 0.235, 1.735 + (0.015 if x < 0 else 0), -0.03)
        J["hasta" + S] = V(x * 0.350, 1.315, 0.075)
        J["pgl" + S] = V(x * 0.325, 0.905, -0.10)
        J["paha" + S] = V(x * 0.105, 1.15, 0.06)
        J["betis" + S] = V(x * 0.150, 0.655, -0.085)
        d = satuan(J["pgl" + S] - J["hasta" + S])
        tg[S] = dict(maju=satuan(d + V(0, -0.5, 0.1)), telapak=(-x, 0, 0.3), s=1.28, tekuk=0.42, pjg=1.75, buka=0.2, cakar=0.09, r=0.009)
        t, q = V(x * 0.150, 0.285, 0.135), V(x * 0.158, 0.045, -0.005)
        kaki[S] = (t, q, q + putar(y=-x * 6) @ V(0, 0, -0.2))
    d = manusia(J, V(0, 1.50, 0.04), V(0, 1.915, -0.17), V(0, 2.12, -0.19), (V(0, 1.885, -0.19), V(0, 1.778, -0.375)), tg, kaki, 1.0, tapak=0.0,
                bobot_kepala=[(V(0, 1.98, -0.13), V(0, 1.98, -0.24)), (V(0, 1.96, -0.26), V(0, 1.89, -0.42)), (V(-0.05, 2.1, -0.15), V(0.05, 2.1, -0.15)), (V(0, 1.875, -0.26), V(0, 1.875, -0.38))],
                bobot_rahang=[(V(0, 1.845, -0.23), V(0, 1.795, -0.33)), (V(0, 1.795, -0.33), V(0, 1.778, -0.38)), (V(-0.03, 1.835, -0.27), V(0.03, 1.835, -0.27))])
    for S, x in (("L", -1), ("R", 1)):      # kaki jari: tulang telapak dari tumit ke bola
        for t in d:
            if t["n"] == "kaki" + S:
                t["seg"] = [(t["k"], t["e"])]
            if t["n"] == "ujung" + S:
                q = t["k"]
                t["seg"] = [(q, q + putar(y=-x * 6 + a) @ V(0, 0, -0.2)) for a in (-26, 2, 30)] + [(q, q + V(0, -0.02, 0.08))]
    d.append(T("kainD", "pinggul", "pinggul", (0, 1.16, -0.06), (0, 0.80, -0.10), 0.035, [((0, 1.06, -0.07), (0, 0.78, -0.10))]))
    d.append(T("kainB", "pinggul", "pinggul", (0, 1.14, 0.17), (0, 0.72, 0.23), 0.035, [((0, 1.04, 0.19), (0, 0.70, 0.23))]))
    return d, []


RUPA["pemburu"] = dict(batas=11500, h_satu=0.0045, ikat={"lenganL": (0, 0, -30), "lenganR": (0, 0, 30)}, tulang=_pemburu)


# ---------------------------------------------------------------- anakan
def _anakan():
    d = [T("akar", None, "badan", (0, 0, 0), (0, 0.08, 0), 0.02, bobot=False),
         T("badan", "akar", "badan", (0, 0.24, 0.10), (0, 0.255, -0.12), 0.03, [((0, 0.24, 0.12), (0, 0.24, -0.14))]),
         T("ekor1", "badan", "badan", (0, 0.265, 0.17), (0, 0.268, 0.27), 0.022, [((0, 0.265, 0.21), (0, 0.268, 0.28))]),
         T("ekor2", "ekor1", "badan", (0, 0.268, 0.28), (0, 0.352, 0.352), 0.016, [((0, 0.285, 0.31), (0, 0.352, 0.352)), ((0, 0.352, 0.352), (0, 0.41, 0.268))]),
         T("kepala", "badan", "kepala", (0, 0.255, -0.14), (0, 0.27, -0.26), 0.014, [((0, 0.265, -0.15), (0, 0.268, -0.23)), ((-0.05, 0.31, -0.28), (0.05, 0.31, -0.28)), ((-0.05, 0.25, -0.22), (0.05, 0.25, -0.22))])]
    for S, x in (("L", -1), ("R", 1)):
        d.append(T("capit" + S, "kepala", "kepala", (x * 0.048, 0.225, -0.215), (x * 0.03, 0.188, -0.33), 0.006,
                   [((x * 0.06, 0.216, -0.235), (x * 0.082, 0.205, -0.262)), ((x * 0.082, 0.205, -0.262), (x * 0.062, 0.19, -0.318)), ((x * 0.062, 0.19, -0.318), (x * 0.01, 0.188, -0.335)),
                    ((x * 0.02, 0.205, -0.25), (x * 0.012, 0.168, -0.268))]))
        d.append(T("sungut" + S, "kepala", "kepala", (x * 0.035, 0.292, -0.245), (x * 0.18, 0.335, -0.43), 0.006,
                   [((x * 0.045, 0.31, -0.262), (x * 0.075, 0.355, -0.30)), ((x * 0.075, 0.355, -0.30), (x * 0.135, 0.375, -0.375)), ((x * 0.135, 0.375, -0.375), (x * 0.18, 0.335, -0.43))]))
    for i in range(6):
        x, k = (-1 if i < 3 else 1), i % 3
        a = V(x * (0.108 + 0.012 * (k == 1)), 0.225, (-0.10, 0.015, 0.125)[k])
        L, dz = (1.0, 0.94, 1.04)[k], (-0.105, 0.012, 0.135)[k]
        c = a + V(x * 0.055 * L, -0.012, dz * 0.25)
        p = a + V(x * 0.155 * L, 0.128 + 0.018 * (k == 2), dz * 0.7)
        e = a + V(x * 0.245 * L, 0.008, dz * 1.15)
        t = V(a[0] + x * 0.272 * L, 0.0, a[2] + dz * 1.42)
        n = str(i + 1)
        d.append(T("kaki" + n, "badan", "kaki" + n, a, p, 0.012, [(a, c), (c, p)]))
        d.append(T("betis" + n, "kaki" + n, "kaki" + n, p, t, 0.010, [(p, e), (e, t)]))
    from m_anakan import MATA
    u, v, w, r = MATA
    mata = [("kepala", V(x * u, v, w), r * 1.03) for x in (-1, 1)]
    return d, mata


RUPA["anakan"] = dict(batas=6000, h_satu=0.0026, ikat={}, tulang=_anakan, jaga={"kepala": 0.5, "kaki": 0.4})


# ---------------------------------------------------------------- induk
BENT = [  # salinan m_induk: (keluar, samping, tinggi) lintasan tiap tentakel
    [(0.45, -0.05, -0.12), (0.95, -0.12, 0.02), (1.25, 0.02, 0.62), (1.10, 0.22, 1.18), (0.72, 0.30, 1.30)],
    [(0.50, 0.06, -0.10), (1.05, 0.10, 0.12), (1.38, -0.04, 0.80), (1.62, -0.20, 1.35), (2.00, -0.22, 1.42)],
    [(0.45, 0.05, -0.18), (1.00, 0.16, -0.22), (1.50, 0.02, 0.10), (1.72, -0.22, 0.62), (1.50, -0.38, 0.98)],
    [(0.45, 0.05, -0.10), (0.98, 0.16, 0.10), (1.30, 0.06, 0.75), (1.52, -0.12, 1.28), (1.88, -0.16, 1.30)],
    [(0.50, -0.06, -0.16), (1.08, -0.16, -0.16), (1.55, 0.02, 0.22), (1.70, 0.26, 0.78), (1.42, 0.38, 1.08)],
    [(0.45, -0.05, -0.12), (0.98, -0.12, 0.04), (1.32, 0.06, 0.66), (1.24, 0.28, 1.22), (0.88, 0.36, 1.38)]]


def _induk():
    d = [T("akar", None, "badan", (0, 0, 0.3), (0, 0.4, 0.3), 0.1, bobot=False),
         T("pinggul", "akar", "badan", (0, 0.1, 0.35), (0, 1.0, 0.35), 0.25, [((-0.9, 0.2, 0.35), (0.9, 0.2, 0.35)), ((0, 0.2, -0.4), (0, 0.2, 1.1))]),
         T("badan", "pinggul", "badan", (0, 1.0, 0.45), (0, 2.6, 0.45), 0.25, [((-0.6, 1.5, 0.45), (-0.6, 2.4, 0.45)), ((0.6, 1.5, 0.45), (0.6, 2.4, 0.45)), ((0, 1.5, 0.6), (0, 2.4, 0.6))]),
         T("dada", "badan", "badan", (0, 2.6, 0.4), (0, 3.25, 0.05), 0.2, [((-0.8, 3.0, 0.3), (0.8, 3.0, 0.3)), ((0, 2.9, 0.4), (0, 3.3, 0.0))]),
         T("kepala", "dada", "kepala", (0, 3.30, -0.05), (0, 3.9, -0.4), 0.09, [((0, 3.4, -0.1), (0, 3.7, -0.35)), ((-0.25, 3.8, -0.5), (0.25, 3.8, -0.5)), ((0, 3.75, -0.7), (0, 3.4, -0.92)), ((0, 4.0, -0.2), (0, 4.0, 0.2))]),
         T("umpan1", "kepala", "kepala", (0, 3.98, -0.46), (0, 4.50, -0.80), 0.04, [((0, 4.20, -0.49), (0, 4.34, -0.52)), ((0, 4.34, -0.52), (0, 4.50, -0.80))]),
         T("umpan2", "umpan1", "kepala", (0, 4.50, -0.80), (0, 3.90, -1.22), 0.05, [((0, 4.50, -0.80), (0, 4.42, -1.08)), ((0, 4.42, -1.08), (0, 4.20, -1.22)), ((0, 4.20, -1.22), (0, 3.80, -1.22))]),
         T("sulur", "kepala", "kepala", (0, 3.16, -0.65), (0, 2.5, -1.0), 0.05, [((-0.25, 2.95, -0.85), (0.25, 2.95, -0.85)), ((-0.3, 2.6, -1.0), (0.3, 2.6, -1.0))]),
         T("inti", "badan", "inti", (0, 2.02, -0.42), (0, 2.5, -0.42), 0.05)]
    for S, x in (("L", -1), ("R", 1)):
        q = [V(x * 0.50, 3.52, -0.32), V(x * 0.57, 3.30, -0.64), V(x * 0.43, 3.07, -0.96), V(x * 0.22, 2.97, -1.11), V(x * 0.035, 2.95, -1.15)]
        d.append(T("rahang" + S, "kepala", "kepala", q[0], q[-1], 0.05, list(zip(q[1:-1], q[2:]))))
        d.append(T("cangkang" + S, "badan", "cangkang" + S, (x * 1.03, 2.0, 0.12), (x * 0.4, 2.0, -0.8), 0.02))
        a, e = V(x * 1.02, 2.98, 0.22), V(x * (1.86 if x > 0 else 1.78), 2.10, -0.02)
        w = e + V(x * -0.02, -0.80, -0.62)
        dr = satuan(w - e)
        d.append(T("lengan" + S, "dada", "lengan" + S, a, e, 0.16))
        d.append(T("hasta" + S, "lengan" + S, "hasta" + S, e, w, 0.14, [(e, w - dr * 0.1)]))
        if S == "R":                      # capit: dua rahang
            p = w + dr * 0.10
            d.append(T("tanganR", "hastaR", "hastaR", w, p + dr * 0.3, 0.09, [(w, p + dr * 0.15)]))
            d.append(T("jepit1R", "tanganR", "hastaR", p + V(0.14, 0, 0), p + dr * 0.95 + V(0.1, 0, 0), 0.06, [(p + dr * 0.22 + V(0.2, 0, 0), p + dr * 0.52 + V(0.3, 0, 0)), (p + dr * 0.52 + V(0.3, 0, 0), p + dr * 0.95 + V(0.1, 0, 0))]))
            d.append(T("jepit2R", "tanganR", "hastaR", p - V(0.16, 0, 0), p + dr * 0.84 - V(0.13, 0, 0), 0.06, [(p + dr * 0.22 - V(0.22, 0, 0), p + dr * 0.46 - V(0.31, 0, 0)), (p + dr * 0.46 - V(0.31, 0, 0), p + dr * 0.84 - V(0.13, 0, 0))]))
        else:
            p = w + dr * 0.04
            d.append(T("tanganL", "hastaL", "hastaL", w, p + dr * 0.25, 0.09, [(w, p + dr * 0.1)]))
            d.append(T("jepit1L", "tanganL", "hastaL", p + dr * 0.18, p + dr * 0.85, 0.06, [(p + dr * 0.25 + V(u, 0, 0), p + dr * 0.85 + V(u * 2.2, 0, 0)) for u in (-0.22, 0.0, 0.22)]))
    akar = [(-0.95, -0.42), (-1.22, 0.35), (-0.85, 1.05), (0.95, -0.42), (1.22, 0.35), (0.85, 1.05)]
    for i, (px, pz) in enumerate(akar):
        a = V(px, 0.50, pz)
        ar = satuan(V(a[0], 0, (a[2] - 0.32) * 1.15))
        sm = np.cross((0, 1, 0), ar)
        pt = [a] + [a + ar * u + sm * v + V(0, h, 0) for u, v, h in BENT[i]]
        b = "tentakel%d" % (i + 1)
        for k, (p, q) in enumerate(((pt[0], pt[1]), (pt[1], pt[2]), (pt[2], pt[3]))):
            seg = [(p, q)] if k < 2 else [(p, q), (q, pt[4]), (pt[4], pt[5])]
            d.append(T("%s_%d" % (b, k + 1), "pinggul" if k == 0 else "%s_%d" % (b, k), b, p, q if k < 2 else pt[4], 0.12, seg))
    return d, []


RUPA["induk"] = dict(batas=20000, pisah=[("lengan" + S, ("lengan" + S, "hasta" + S, "tangan" + S, "jepit1" + S) + (("jepit2R",) if S == "R" else ()), 0.62) for S in "LR"],
                      h_satu=0.017, ikat={"cangkangL": (0, 85, 0), "cangkangR": (0, -85, 0), "lenganL": (28, 0, -38), "lenganR": (28, 0, 38)}, tulang=_induk,
                     menyala=["inti"], grup={"cangkangL": "ckL", "cangkangR": "ckR", "inti": "inti"}, jaga={"kepala": 0.5, "cangkang": 0.2, "tentakel": 0.3})


# ---------------------------------------------------------------- perayap
def _telapak(J, S, arah, s, pjg=1.0):
    m = J["mata" + S]
    f = putar(y=arah) @ V(0, 0, -1)
    return (m, V(m[0], 0.022 * s, m[2]) + f * 0.118 * s, V(m[0], 0.012 * s, m[2]) + f * (0.128 + 0.045 * pjg) * s)


# ---------------------------------------------------------------- pendengar
# ---------------------------------------------------------------- penyelam
# ---------------------------------------------------------------- penghantam
# ================================================================ makhluk laut (rangka ditulis di berkas pahatnya)
def _dari(modul):
    def f():
        import importlib
        return importlib.import_module(modul).rangka()
    return f


IK_SIRIP = {"lenganL": (0, 0, -24), "lenganR": (0, 0, 24)}
RUPA["awak_a"] = dict(batas=11500, h_satu=0.0042, ikat=IK_SIRIP, tulang=_dari("m_awak_a"), jaga={"kepala": 0.55, "rahang": 0.55, "umpan": 0.6, "hasta": 0.4}, padat={"rahang": 1.3, "umpan": 1.6})
KUTUB6 = dict(kutub_tangan=(0.8, -0.2, 0.6))


def pisah_dua(rad, *ujung):
    """potong selaput lengan-badan hanya di luar radius sendi"""
    return [("lengan" + S, tuple(n + S for n in ("lengan", "hasta", "tangan") + ujung), rad) for S in "LR"]


def pisah_kaki(rad=0.14):
    """tiap kaki berdiri sendiri: tidak boleh melebur dengan capit, tentakel, atau kaki tetangga"""
    return [("kaki%d" % i, ("kaki%d" % i, "betis%d" % i), rad) for i in range(1, 7)]


RUPA["awak_b"] = dict(batas=11800, h_satu=0.0044, pisah=pisah_dua(0.24, "jepit") + pisah_kaki(), ikat={"lenganL": (58, 0, -6), "lenganR": (58, 0, 6), "hastaL": (38, 0, 0), "hastaR": (38, 0, 0)}, tulang=_dari("m_awak_b"), jaga={"kepala": 0.5, "hasta": 0.4, "kaki": 0.25, "dada": 0.2}, kutub=KUTUB6)
RUPA["awak_c"] = dict(batas=11800, h_satu=0.0042, ikat={"lenganL": (100, 0, -6), "lenganR": (100, 0, 6), "hastaL": (24, 0, 0), "hastaR": (24, 0, 0), "sulur": (52, 0, 0)}, pisah=pisah_dua(0.2, "jari1") + pisah_kaki(0.16), tulang=_dari("m_awak_c"), jaga={"kepala": 0.4, "sulur": 0.5, "hasta": 0.4, "kaki": 0.3}, padat={"sulur": 1.3}, kutub=KUTUB6)
RUPA["pemburu"] = dict(batas=12000, h_satu=0.0044, ikat={"lenganL": (0, 0, -26), "lenganR": (0, 0, 26)}, tulang=_dari("m_pemburu"), jaga={"kepala": 0.55, "rahang": 0.6, "hasta": 0.4, "ekor": 0.2}, padat={"rahang": 1.3})
RUPA["selam_berat"] = dict(batas=12000, h_satu=0.0048, pisah=pisah_dua(0.24, "jepit") + pisah_kaki(), ikat={"lenganL": (58, 0, -6), "lenganR": (58, 0, 6), "hastaL": (36, 0, 0), "hastaR": (36, 0, 0), "sulur": (44, 0, 0)}, tulang=_dari("m_selam"),
                           jaga={"kepala": 0.5, "sulur": 0.5, "hasta": 0.4, "kaki": 0.25, "dada": 0.2}, kutub=KUTUB6)

RUPA["perayap"] = dict(batas=11500, h_satu=0.0045, pisah=pisah_dua(0.17) + pisah_kaki(0.12), tulang=_dari("m_perayap"), jaga={"kepala": 0.6, "rahang": 0.4, "hasta": 0.45, "kaki": 0.3}, kutub=KUTUB6)

RUPA["pendengar"] = dict(batas=11500, h_satu=0.0042, ikat=IK_SIRIP, pisah=pisah_dua(0.14, "jari1", "jari2"), tulang=_dari("m_pendengar"), jaga={"kepala": 0.55, "rahang": 0.5, "telinga": 0.5, "hasta": 0.4}, padat={"rahang": 1.3})

RUPA["penyelam"] = dict(batas=11500, h_satu=0.0042, tulang=_dari("m_penyelam"), jaga={"kepala": 0.6, "rahang": 0.6, "faring": 0.6}, padat={"rahang": 1.3, "faring": 1.3})

RUPA["penghantam"] = dict(batas=12200, h_satu=0.0068, ikat={"lenganL": (0, 0, -12), "lenganR": (0, 0, 12)}, tulang=_dari("m_penghantam"),
                          pisah=[("lenganL", ("lenganL", "hastaL", "tanganL", "jari1L", "jari2L"), 0.34), ("lenganR", ("lenganR", "hastaR", "tanganR"), 0.34)],
                          jaga={"kepala": 0.5, "rahang": 0.4, "hasta": 0.35}, padat={"kepala": 1.35, "rahang": 1.3}, kutub=dict(kutub_kaki=(0.3, 0.0, -1.0)))
