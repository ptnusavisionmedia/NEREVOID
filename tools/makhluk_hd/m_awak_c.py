"""awak_c: gurita penguntit. Mantel besar, pupil huruf W, tentakel wajah mengelilingi paruh, berjalan di atas enam lengan berbatil."""
import numpy as np
from medan import V, satuan, putar, lengkung, fbm, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip
from laut import cermin, urat, gumpal, kutil, dekat_ruas, kelopak, batil, gigi, segitiga, rangka_enam, rantai_tulang

MATA = (V(0.142, 1.262, -0.128), satuan(V(0.60, 0.10, -0.80)), 0.049)
PARUH = V(0, 1.075, -0.175)
LEHER, KEPALA = V(0, 1.08, 0.02), V(0, 1.16, 0.02)
CLUB = [V(0.372, 0.50, -0.215), V(0.350, 0.375, -0.350), V(0.305, 0.330, -0.500), V(0.245, 0.375, -0.610)]


def titik():
    J = {"badan": V(0, 0.93, 0.05), "dada": V(0, 1.00, 0.03)}
    kaki = []
    for x in (-1, 1):
        for k in range(3):
            z = (-0.105, 0.05, 0.195)[k]
            kaki.append([V(x * (0.135, 0.175, 0.135)[k], 0.915, z), V(x * (0.335, 0.405, 0.330)[k], 0.800, z + (-0.150, 0.01, 0.160)[k]), V(x * (0.455, 0.525, 0.445)[k], 0.42, z + (-0.215, 0.01, 0.235)[k]),
                         V(x * (0.385, 0.455, 0.375)[k], 0.035, z + (-0.235, 0.015, 0.265)[k]), V(x * (0.425, 0.560, 0.430)[k], 0.030, z + (-0.345, 0.020, 0.385)[k]), V(x * (0.505, 0.655, 0.520)[k], 0.045, z + (-0.400, -0.045, 0.440)[k]),
                         V(x * (0.545, 0.670, 0.575)[k], 0.080, z + (-0.350, -0.115, 0.395)[k])])
    J["kaki"] = kaki
    for S, x in (("L", -1), ("R", 1)):
        J["lengan" + S], J["hasta" + S], J["pgl" + S] = V(x * 0.185, 1.03, -0.055), V(x * 0.385, 0.76, -0.020), cermin(CLUB[0], x)
    s = []
    for i, a in enumerate((-158, -118, -84, -34, 34, 84, 118, 158)):          # sulur wajah: sudut di sekeliling paruh (0 = bawah)
        q = np.radians(a)
        o = V(np.sin(q), -np.cos(q), 0)
        L = (0.24, 0.34, 0.42, 0.50, 0.46, 0.44, 0.32, 0.26)[i]
        p = PARUH + o * 0.070 + V(0, 0, 0.012)
        g = 1 if i % 2 else -1
        s.append([p, p + o * L * 0.25 + V(0, -L * 0.03, -0.085), p + o * L * 0.36 + V(0.02 * g, -L * 0.36, -0.105), p + o * L * 0.32 + V(0.035 * g, -L * 0.72, -0.075), p + o * L * 0.30 + V(-0.02 * g, -L * 0.98, -0.120)])
    J["sulur"] = s
    return J


@makhluk("awak_c", 1.75, 11500, h=0.0044, ulur=0.018)
def awak_c():
    J = titik()
    KL = "kulit_gurita"

    def f_badan(b):
        F = b.lapis(KL, 0.09)
        F.el((0, 0.955, 0.045), (0.215, 0.125, 0.225))
        for q in J["kaki"]:
            F.rc(q[0], q[0] + (q[1] - q[0]) * 0.35, 0.098, 0.090)
        S = b.lapis(KL, 0.03)                                  # selaput pendek di pangkal lengan
        K = J["kaki"]
        for x in (0, 3):
            for i in range(2):
                p, q = K[x + i], K[x + i + 1]
                m = lambda r, u: r[0] + (r[1] - r[0]) * u
                segitiga(S, m(p, 0.0), m(q, 0.0), m(p, 0.34), 0.012)
                segitiga(S, m(q, 0.0), m(q, 0.34), m(p, 0.34), 0.012)
        gumpal(F, 3, 0.018)
        urat(F, (0, 1, 0), 3, 0.007)

    def f_dada(b):
        F = b.lapis(KL, 0.08)
        F.el((0, 1.03, 0.03), (0.195, 0.115, 0.185))
        for S in "LR":
            F.el(J["lengan" + S], (0.082, 0.080, 0.082))
        F.rantai([(0.10, 1.10, 0.10), (0.205, 1.09, 0.03), (0.255, 1.055, -0.055)], (0.075, 0.060, 0.050), k=0.04)            # sifon
        F.el((0.272, 1.045, -0.085), (0.028,) * 3, k=0.015, op="-")
        urat(F, (0, 1, 0), 4, 0.007)

    def f_kepala(b):
        F = b.lapis(KL, 0.10)
        F.el((0, 1.19, -0.02), (0.178, 0.155, 0.170))
        F.rantai([(0, 1.26, 0.05), (0, 1.40, 0.145), (0.012, 1.53, 0.215), (0.02, 1.625, 0.290), (0.0, 1.690, 0.370)], (0.180, 0.232, 0.215, 0.145, 0.045), n=8)
        for x in (-1, 1):
            F.rantai([cermin((0.040, 1.292, -0.165), x), cermin((0.125, 1.328, -0.165), x), cermin((0.212, 1.330, -0.070), x)], (0.026, 0.045, 0.032), k=0.032)
        F.el(PARUH + V(0, 0, 0.055), (0.120, 0.115, 0.095), k=0.05)
        F.el(PARUH + V(0, 0, -0.045), (0.060, 0.060, 0.055), k=0.02, op="-")
        c, d, r = MATA
        for x in (-1, 1):
            kelopak(F, cermin(c, x), cermin(d, x), r, tebal=0.42)
        gumpal(F, 5, 0.024, 7)
        F.riak(lambda P: 0.020 * (punggung((P[0] * 5, P[1] * 2, P[2] * 5), 1.6, 3, 7) - 0.45) * halus(P[1], 1.32, 1.5), detail=False)          # lipatan mantel
        urat(F, (0, 1, 0.5), 6, 0.007)
        F.tanda(dekat_ruas((PARUH + V(0, 0, 0.0), PARUH + V(0, 0, -0.03), 0.055, 0.092)))
        rng = np.random.default_rng(5)
        kutil(b.lapis(KL, 0.012), rng, taburan(F, rng, (0, 1.48, 0.02), (0, 0.4, -1), 0.24, 46) + taburan(F, rng, (0, 1.5, 0.45), (0, 0.4, 1), 0.24, 26), 0.007, 0.019)
        H = b.lapis(KL, 0.015)                                 # tanduk papila di atas mata
        for x in (-1, 1):
            H.rantai([cermin((0.125, 1.350, -0.135), x), cermin((0.150, 1.420, -0.150), x), cermin((0.150, 1.495, -0.120), x)], (0.032, 0.018, 0.004), k=0.02)
            H.rantai([cermin((0.185, 1.330, -0.085), x), cermin((0.228, 1.375, -0.085), x), cermin((0.245, 1.425, -0.060), x)], (0.024, 0.013, 0.003), k=0.018)
        P_ = b.lapis("mata_hitam", 0.006)                      # paruh
        P_.rantai([PARUH + V(0, 0.040, 0.02), PARUH + V(0, 0.030, -0.045), PARUH + V(0, -0.022, -0.078)], (0.036, 0.029, 0.005), n=6)
        P_.rantai([PARUH + V(0, -0.045, 0.02), PARUH + V(0, -0.040, -0.035), PARUH + V(0, -0.008, -0.052)], (0.032, 0.022, 0.005), n=6)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.17, 1.46, 0.16), (-1, 0.3, 0), 0.10, 13), 0.010, 0.021)

    def f_kaki(b, i):
        q = J["kaki"][i]
        x = -1 if i < 3 else 1
        jr = (0.088, 0.070, 0.047, 0.036, 0.030, 0.020, 0.007)
        F = b.lapis(KL, 0.03)
        F.rantai(q, jr, n=8)
        F.riak(lambda P: 0.010 * (fbm(P, 14, 3, i) - 0.5), detail=False)
        urat(F, (0, 1, 0), 10 + i, 0.006)
        F.potong(lambda P: 0.001 - P[1])
        S = batil(b, q, jr, 8, lambda p: V(-x * 0.9, -0.25, 0) if p[1] > 0.10 else V(-x, 0.5, 0), 6, 4, 2, besar=0.44)
        S.potong(lambda P: 0.001 - P[1])

    def f_lengan(b, S):
        a, e = J["lengan" + S], J["hasta" + S]
        F = b.lapis(KL, 0.03)
        F.rantai([a, (a + e) / 2 + V(0, 0.035, 0), e], (0.068, 0.058, 0.047), n=6)
        F.riak(lambda P: 0.010 * (fbm(P, 14, 3, 20) - 0.5), detail=False)
        urat(F, e - a, 20)

    def f_hasta(b, S):
        x = 1 if S == "R" else -1
        e = J["hasta" + S]
        q = [cermin(p, x) for p in CLUB]
        jr = (0.047, 0.036, 0.046, 0.040, 0.009)
        F = b.lapis(KL, 0.02)
        F.rantai([e] + q, jr, n=8)
        F.riak(lambda P: 0.008 * (fbm(P, 16, 3, 22) - 0.5), detail=False)
        urat(F, q[0] - e, 21)
        batil(b, [e] + q, jr, 8, V(-x * 0.7, -0.4, 0.3), 4, 3, 2, besar=0.46)
        T = b.lapis("gigi_kaca", 0.002)                        # kait di gada lengan
        qq, rr = lengkung([e] + q, 8, jr)
        for k in range(18, 30, 2):
            t = satuan(qq[k + 1] - qq[k - 1])
            n = satuan(V(-x * 0.7, -0.4, 0.3) - t * (V(-x * 0.7, -0.4, 0.3) @ t))
            gigi(T, [qq[k] + n * rr[k] * 0.8], n - t * 0.3, 0.055, 0.0095, t)

    def f_sulur(b):
        F = b.lapis(KL, 0.018)
        for i, q in enumerate(J["sulur"]):
            jr = tuple(r * (0.85 if i in (0, 7) else 1.0) for r in (0.036, 0.034, 0.025, 0.016, 0.005))
            F.rantai(q, jr, n=6)
        urat(F, (0, 1, 0), 24)
        for i, q in enumerate(J["sulur"]):
            c = PARUH + V(0, 0, -0.05)
            batil(b, q, (0.036, 0.034, 0.025, 0.016, 0.005), 6, lambda p, c=c: V(0, 0, 1) * 0.6 + (c - p) * 3, 5, 5, 2, besar=0.44)

    d = [Bagian("badan", None, J["badan"], f_badan, 1.0), Bagian("dada", "badan", J["dada"], f_dada, 0.7), Bagian("kepala", "dada", LEHER, f_kepala, 3.4, h=0.0036), Bagian("sulur", "dada", PARUH, f_sulur, 1.9, h=0.0032)]
    for S in "LR":
        d += [Bagian("lengan" + S, "dada", J["lengan" + S], lambda b, S=S: f_lengan(b, S), 0.4), Bagian("hasta" + S, "lengan" + S, J["hasta" + S], lambda b, S=S: f_hasta(b, S), 1.0, h=0.0036)]
    d += [Bagian("kaki%d" % (i + 1), "badan", J["kaki"][i][0], lambda b, i=i: f_kaki(b, i), 0.95, h=0.0038) for i in range(6)]
    return d


def rangka():
    from rupa_data import T
    J = titik()
    d = rangka_enam((J["badan"], V(0, 1.0, 0.04)), J["dada"], LEHER, KEPALA, V(0, 1.40, 0.10), [(q[0], q[1], q[2], q[3]) for q in J["kaki"]], None, 1.1,
                    seg_kepala=[(V(-0.1, 1.2, -0.05), V(0.1, 1.2, -0.05)), (V(0, 1.2, 0), V(0, 1.36, 0.1)), (PARUH, V(0, 1.2, 0))])
    for t in d:                                               # ujung lengan melingkar ikut betis
        if t["n"].startswith("betis"):
            q = J["kaki"][int(t["n"][5]) - 1]
            t["seg"] = [(q[j], q[j + 1]) for j in range(1, 6)]
            t["r"] = 0.05
        elif t["n"].startswith("kaki"):
            t["r"] = 0.05
    d.append(T("mantel", "kepala", "kepala", V(0, 1.42, 0.14), V(0, 1.68, 0.35), 0.06, [(V(0, 1.50, 0.20), V(0, 1.68, 0.35)), (V(-0.1, 1.52, 0.22), V(0.1, 1.52, 0.22))]))
    for g, (i, j) in enumerate(((0, 1), (2, 3), (4, 5), (6, 7))):
        a, b = J["sulur"][i], J["sulur"][j]
        m = [(p + q) / 2 for p, q in zip(a, b)]
        n = "sulur%d_" % (g + 1)
        d.append(T(n + "1", "kepala", "sulur", m[0], m[2], 0.016, [(q[k], q[k + 1]) for q in (a, b) for k in (0, 1)]))
        d.append(T(n + "2", n + "1", "sulur", m[2], m[4], 0.016, [(q[k], q[k + 1]) for q in (a, b) for k in (2, 3)]))
    for S, x in (("L", -1), ("R", 1)):
        q = [cermin(p, x) for p in CLUB]
        d.append(T("lengan" + S, "dada", "lengan" + S, J["lengan" + S], J["hasta" + S], 0.045))
        d.append(T("hasta" + S, "lengan" + S, "hasta" + S, J["hasta" + S], q[0], 0.045))
        d.append(T("tangan" + S, "hasta" + S, "hasta" + S, q[0], q[2], 0.035, [(q[0], q[1]), (q[1], q[2])]))
        d.append(T("jari1" + S, "tangan" + S, "hasta" + S, q[2], q[3], 0.025))
    c, n, r = MATA
    return d, [("kepala", cermin(c, x) + cermin(n, x) * 0.006, r, cermin(n, x), 0.9) for x in (-1, 1)]
