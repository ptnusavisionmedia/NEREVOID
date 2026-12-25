"""Induk: bos arena M06. Badan berlabuh di lantai; dua cangkang berengsel tegak di sisi menutup inti menyala di dada.
Buka cangkang: cangkangL.rotation.y positif, cangkangR.rotation.y negatif (sampai +-75 derajat).
tentakel1..3 = kiri depan ke belakang, tentakel4..6 = kanan depan ke belakang."""
import numpy as np
from medan import V, satuan, basis, putar, lengkung, fbm, derau, punggung, halus
from tubuh import makhluk, Bagian, taburan, teritip, tumbuh_karang, selubung, tempel


@makhluk("induk", 4.5, 20000, h=0.017, jarak=9.0, pita=0.13, ulur=0.07)
def induk():
    J = {"badan": V(0, 0, 0.3), "kepala": V(0, 3.30, -0.05), "inti": V(0, 2.02, -0.42)}
    for s, x in (("L", -1), ("R", 1)):
        J["cangkang" + s] = V(x * 1.03, 2.0, 0.12)
        J["lengan" + s] = V(x * 1.02, 2.98, 0.22)
        J["hasta" + s] = V(x * (1.86 if x > 0 else 1.78), 2.10, -0.02)
    akar = [(-1, -0.95, -0.42), (-1, -1.22, 0.35), (-1, -0.85, 1.05), (1, 0.95, -0.42), (1, 1.22, 0.35), (1, 0.85, 1.05)]
    for i, (x, px, pz) in enumerate(akar):
        J["tentakel%d" % (i + 1)] = V(px, 0.50, pz)
    KL, TL, CK = "licin_induk", "tulang_induk", "cangkang"

    def otot(F, ax, benih, a=0.05):
        B = basis(ax, (0.2, 0.1, 1))

        def f(P):
            u, v, t = (P[0] * B[0, i] + P[1] * B[1, i] + P[2] * B[2, i] for i in range(3))
            w = 0.5 * fbm(P, 1.6, 2, benih + 9)
            return a * (punggung((u * 3.2 + w, v * 3.2 + w, t * 0.55), 1.0, 3, benih) - 0.45)
        F.riak(f, detail=False)
        F.riak(lambda P: 0.018 * (punggung(P, 9, 4, benih) - 0.45))
        F.riak(lambda P: 0.012 * (fbm(P, 24, 3, benih) - 0.5))
        return F

    def pelat(G, benih=1, a=0.03):
        G.riak(lambda P: a * (fbm(P, 3.2, 3, benih) - 0.5) * 2, detail=False)
        G.riak(lambda P: 0.022 * (punggung(P, 8, 4, benih) - 0.45))
        return G

    def f_badan(b):
        F = b.lapis(KL, 0.35)
        F.el((0, 0.42, 0.35), (1.32, 0.62, 1.15))
        F.rc((0, 0.6, 0.38), (0, 1.9, 0.42), 1.0, 0.86)
        F.el((0, 2.35, 0.36), (1.0, 0.95, 0.72))
        F.el((0, 2.95, 0.34), (0.92, 0.48, 0.58))
        F.rc((-0.85, 2.98, 0.26), (0.85, 2.98, 0.26), 0.36, k=0.25)
        F.rc((0, 3.0, 0.2), J["kepala"] + V(0, -0.02, 0.02), 0.52, 0.36, k=0.3)
        # rongga dada tempat inti
        F.el((0, 2.02, -0.52), (0.80, 1.02, 0.62), k=0.14, op="-")
        # akar pencengkeram menjalar di lantai
        rng = np.random.default_rng(2)
        for i in range(13):
            a = i / 13 * 6.283 + rng.normal(0, 0.1)
            u = V(np.sin(a), 0, np.cos(a))
            t = np.cross(u, (0, 1, 0)) * rng.uniform(-0.35, 0.35)
            R = rng.uniform(1.65, 2.05) * (0.9 if u[2] < -0.3 else 1)
            c = V(0, 0, 0.35)
            F.rantai([c + u * 0.85 + V(0, 0.42, 0), c + u * 1.25 + V(0, 0.24, 0) + t * 0.4, c + u * R + V(0, 0.07, 0) + t], (0.24, 0.15, 0.045), k=0.16, n=6)
        otot(F, (0, 1, 0), 3, 0.075)
        F.riak(lambda P: 0.05 * (np.abs(np.sin(P[1] * 7.5 + 1.2 * fbm(P, 2, 2, 5))) - 0.6) * (1 - halus(P[1], 0.9, 1.5)), detail=False)
        F.potong(lambda P: -P[1])

        def rongga(P):
            d = np.sqrt((P[0] / 0.80) ** 2 + ((P[1] - 2.02) / 1.02) ** 2 + ((P[2] + 0.52) / 0.62) ** 2)
            g = 1 - halus(np.abs(((P[1] + 0.25 * np.abs(P[0])) / 0.17) % 1 - 0.5), 0.05, 0.2)
            return 0.0 * d + 0.55 * g * (1 - halus(d, 0.98, 1.22)) * (P[2] < 0.12)
        F.tanda(rongga)
        # rusuk melingkari rongga
        T = b.lapis(TL, 0.06)
        for x in (-1, 1):
            for i in range(5):
                y = 2.78 - i * 0.36
                lb = 0.86 - 0.05 * abs(i - 1.5)
                T.rantai([(x * 0.94, y + 0.10, 0.25), (x * (lb + 0.08), y + 0.03, -0.18), (x * lb * 0.86, y - 0.03, -0.46), (x * lb * 0.60, y - 0.10, -0.60)],
                         (0.075, 0.085, 0.062, 0.018), n=6, pipih=((0, 1, 0), 1.25))
        for i in range(8):                   # duri punggung
            y = 1.1 + i * 0.29
            z = 1.12 - 0.05 * i + 0.10 * np.sin(i * 0.9)
            pj = 0.30 + 0.25 * np.sin(i / 7 * 3.14)
            T.rantai([(0, y, z - 0.16), (0, y + pj * 0.35, z + pj * 0.5), (0, y + pj * 1.05, z + pj * 0.7)], (0.13, 0.085, 0.015), k=0.1, n=5, pipih=((1, 0, 0), 0.7))
        for x in (-1, 1):                    # pelat bahu dan leher
            T.el((x * 0.62, 3.22, 0.30), (0.42, 0.20, 0.42), putar(z=x * -20))
            T.rantai([(x * 0.5, 3.30, 0.45), (x * 0.72, 3.62, 0.62), (x * 0.70, 3.98, 0.82)], (0.13, 0.08, 0.012), k=0.08, n=6)
            T.rantai([(x * 0.82, 3.16, 0.52), (x * 1.10, 3.40, 0.75), (x * 1.16, 3.68, 0.98)], (0.11, 0.07, 0.012), k=0.08, n=6)
        pelat(T, 5)
        X = b.lapis("karang_induk", 0.07)     # hutan karang di punggung
        for q, ar, rd, n, pj, jr in (((0.45, 2.7, 0.9), (0.4, 0.6, 1), 0.55, 40, 0.30, 0.075), ((-0.6, 1.7, 0.95), (-0.6, 0.3, 1), 0.5, 34, 0.26, 0.07), ((0.8, 0.8, 0.9), (0.8, 0.5, 0.6), 0.5, 26, 0.22, 0.06)):
            tk = taburan(F, rng, q, ar, rd, n, 1.2)
            selubung(X, rng, tk[:n // 2], 0.12)
            tumbuh_karang(X, rng, tk[n // 2:n // 2 + 11], pj, jr, 1, 0.7, 0.5)
        teritip(b.lapis("teritip"), rng, taburan(F, rng, (-0.7, 0.75, -0.4), (-0.5, 0.5, -1), 0.6, 22, 1.2) + taburan(F, rng, (0.7, 0.7, -0.3), (0.6, 0.5, -1), 0.5, 16, 1.2)
                + taburan(F, rng, (-0.5, 2.9, 0.8), (-0.3, 0.7, 1), 0.5, 20, 1.2), 0.035, 0.085)

    def f_inti(b):
        F = b.lapis("inti", 0.16)
        c = J["inti"]
        F.el(c + V(0, 0.03, 0.06), (0.40, 0.55, 0.32))
        F.el(c + V(-0.12, 0.26, -0.05), (0.25, 0.27, 0.23))
        F.el(c + V(0.14, -0.20, -0.06), (0.25, 0.29, 0.23))
        F.el(c + V(0.17, 0.20, -0.02), (0.19, 0.21, 0.20))
        F.el(c + V(-0.16, -0.24, 0.0), (0.18, 0.21, 0.20))
        F.riak(lambda P: 0.055 * (punggung(P, 3.6, 3, 4) - 0.5), detail=False)
        F.riak(lambda P: 0.016 * (punggung(P, 13, 3, 5) - 0.5))
        U = b.lapis(KL, 0.05)                 # tali pengikat inti ke dinding rongga
        for i in range(9):
            a = i / 9 * 6.283 + 0.3
            u = V(np.cos(a), np.sin(a) * 1.25, 0)
            U.rantai([c + u * 0.30 + V(0, 0, -0.10 if i % 2 else 0.02), c + u * 0.46 + V(0, 0, 0.08), c + u * 0.66 + V(0, 0, 0.34)], (0.022, 0.045, 0.08), n=6)

    def f_cangkang(b, s):
        x = 1 if s == "R" else -1
        C = b.lapis(CK, 0.05)
        c = V(0, 2.0, 0.02)
        r = V(1.13, 1.32, 1.06)

        def tepi(P):                          # tepi tengah bergerigi yang saling mengunci
            return 0.05 * np.sin((P[1] - 2.0) * 15) + 0.018 * np.sin(P[1] * 41)

        def kulit(P):
            q = [P[i] - c[i] for i in range(3)]
            k0 = np.sqrt(sum((q[i] / r[i]) ** 2 for i in range(3)))
            k1 = np.sqrt(sum((q[i] / r[i] ** 2) ** 2 for i in range(3)))
            d = k0 * (k0 - 1) / np.maximum(k1, 1e-6)
            # sudut mengelilingi engsel samping: rusuk memancar
            a = np.arctan2(q[1], np.abs(q[0] - x * 1.35))
            rus = 0.050 * np.abs(np.sin(a * 9)) ** 0.7
            jauh = np.sqrt((q[0] - x * 1.15) ** 2 + q[1] ** 2 + q[2] ** 2)
            tumbuh = 0.030 * (((jauh * 4.2) % 1.0) ** 2)
            return np.abs(d - rus - tumbuh + 0.03) - 0.062 - 0.03 * halus(jauh, 0.2, 1.5)
        C.pakai(kulit, c + V(-0.09 if x > 0 else -1.25, -1.42, -1.16), c + V(1.25 if x > 0 else 0.09, 1.42, 0.16))
        C.potong(lambda P: np.maximum(0.003 - x * (P[0] - tepi(P)), P[2] - 0.13 - 0.10 * np.cos((P[1] - 2.0) * 1.2)), 0.6, 0.012)
        for y in (-0.62, -0.2, 0.25, 0.66):     # buku engsel
            C.rc((x * 1.04, 2.0 + y - 0.13, 0.12), (x * 1.04, 2.0 + y + 0.13, 0.12), 0.105, k=0.05)
        for y, zz, pj in ((0.80, -0.62, 0.34), (0.35, -0.86, 0.42), (-0.15, -0.90, 0.40), (-0.62, -0.72, 0.32)):        # duri depan
            p = V(x * 0.50, 2.0 + y, zz)
            C.rantai([p + V(0, 0, 0.10), p + V(x * 0.10, pj * 0.18, -pj * 0.55), p + V(x * 0.12, pj * 0.62, -pj)], (0.12, 0.07, 0.012), k=0.07, n=6)
        C.riak(lambda P: 0.05 * (fbm(P, 2.6, 3, 3 + x) - 0.5), detail=False)
        C.riak(lambda P: 0.020 * (punggung(P, 8, 4, 6) - 0.45))
        rng = np.random.default_rng(20 + x)
        arah = (x * 0.6, 0.1, -1)
        teritip(b.lapis("teritip"), rng, taburan(C, rng, (x * 0.62, 1.45, -0.6), arah, 0.42, 20, 0.7) + taburan(C, rng, (x * 0.72, 2.6, -0.4), arah, 0.35, 12, 0.7), 0.035, 0.08)
        X = b.lapis("karang_induk", 0.06)
        tk = taburan(C, rng, (x * 0.75, 2.45, -0.45), (x, 0.4, -0.7), 0.34, 26, 0.7)
        selubung(X, rng, tk[:15], 0.12)
        tumbuh_karang(X, rng, tk[15:23], 0.16, 0.046, 1, 0.7, 0.5)

    def f_kepala(b):
        a = J["kepala"]
        F = b.lapis(KL, 0.14)
        F.rantai([a, (0, 3.50, -0.16), (0, 3.62, -0.30)], (0.36, 0.33, 0.36), n=5)
        F.el((0, 3.66, -0.34), (0.36, 0.33, 0.40))
        F.el((0, 3.33, -0.52), (0.30, 0.30, 0.34))                      # kantong mulut
        F.el((0, 3.27, -0.86), (0.15, 0.20, 0.30), k=0.05, op="-")
        otot(F, (0, 1, 0.3), 7, 0.05)

        def insang(P):
            return ((1 - halus(np.abs(((P[1] + 0.3 * P[2]) / 0.11) % 1 - 0.5), 0.06, 0.19)) * (1 - halus(np.abs(P[1] - 3.46), 0.06, 0.17))
                    * (P[2] > -0.34) * (P[2] < 0.1))
        F.riak(lambda P: -0.035 * insang(P))
        F.tanda(insang)
        T = b.lapis(TL, 0.045)
        G = b.bantu(0.12)                      # topeng tulang meruncing ke bawah, tanpa moncong
        G.el((0, 3.76, -0.40), (0.40, 0.34, 0.43), putar(x=-10))
        G.rc((0, 3.72, -0.64), (0, 3.33, -0.90), 0.21, 0.045, k=0.18)
        T.salin(G, 0.0, lambda P: 0.8 * ((3.52 + 0.55 * np.abs(P[0]) + 0.35 * np.clip(P[2] + 0.62, 0, 1) - 0.62 * np.clip(0.16 - np.abs(P[0]), 0, 1) * 2.2 * (P[2] < -0.5)) - P[1]))
        T.rantai([(0, 4.02, -0.52), (0, 3.80, -0.84), (0, 3.52, -0.94), (0, 3.27, -0.92)], (0.05, 0.06, 0.045, 0.012), n=6)      # bubungan tengah
        for x in (-1, 1):
            for i, (u, v, w, r) in enumerate(((0.165, 3.735, -0.80, 0.062), (0.275, 3.80, -0.68, 0.046), (0.150, 3.590, -0.86, 0.040))):
                T.el((x * u, v, w), (r * 1.7, r * 1.15, r * 1.6), putar(z=x * 24), k=0.035, op="-")
            # alis tulang tajam menaungi mata
            T.rantai([(x * 0.05, 3.76, -0.89), (x * 0.20, 3.83, -0.84), (x * 0.36, 3.95, -0.66), (x * 0.47, 4.06, -0.46)], (0.035, 0.056, 0.058, 0.010), k=0.03, n=6)
            T.rantai([(x * 0.08, 3.64, -0.91), (x * 0.24, 3.69, -0.80), (x * 0.40, 3.76, -0.56)], (0.018, 0.034, 0.024), k=0.03, n=5)
            # dua pasang rahang samping seperti kaki kepiting
            T.rantai([(x * 0.33, 3.58, -0.36), (x * 0.53, 3.36, -0.66), (x * 0.45, 3.06, -0.98), (x * 0.13, 2.93, -1.10)], (0.105, 0.105, 0.075, 0.010), n=8, pipih=((0, 0.5, 1), 0.8))
            T.rantai([(x * 0.20, 3.46, -0.60), (x * 0.31, 3.27, -0.82), (x * 0.23, 3.09, -0.98), (x * 0.05, 3.05, -1.02)], (0.07, 0.066, 0.045, 0.008), n=7)
            for p0, p1 in (((0.51, 3.27, -0.78), (0.37, 3.24, -0.84)), ((0.47, 3.12, -0.92), (0.33, 3.12, -0.98)), ((0.37, 3.01, -1.03), (0.25, 3.06, -1.06)), ((0.29, 3.20, -0.88), (0.19, 3.20, -0.92))):
                T.rc((x * p0[0], p0[1], p0[2]), (x * p1[0], p1[1], p1[2]), 0.045, 0.006, k=0.03)
            T.rantai([(x * 0.53, 3.38, -0.62), (x * 0.68, 3.36, -0.62), (x * 0.80, 3.46, -0.56)], (0.06, 0.04, 0.008), k=0.04, n=4)
        # mahkota duri tidak beraturan, menyapu ke belakang
        for sd, pj, r in ((-86, 0.50, 0.065), (-63, 0.86, 0.08), (-41, 0.58, 0.07), (-19, 0.92, 0.09), (4, 0.62, 0.075), (24, 1.00, 0.09), (45, 0.46, 0.085), (66, 0.80, 0.08), (87, 0.55, 0.065)):
            q = np.radians(sd)
            ar = satuan(V(np.sin(q) * 1.1, 0.62 * np.cos(q) + 0.14, 0.85))
            pk = V(np.sin(q) * 0.30, 3.86 + np.cos(q) * 0.12, -0.20)
            patah = sd == 45
            T.rantai([pk, pk + ar * pj * 0.5 + V(0, -0.05, 0.05), pk + ar * pj + V(0, 0.16, -0.04)], (r, r * 0.82, r * 0.6 if patah else 0.010), k=0.05, n=7)
        pelat(T, 9, 0.022)
        M = b.lapis("mata_induk")
        for x in (-1, 1):
            for u, v, w, r in ((0.160, 3.733, -0.765, 0.055), (0.268, 3.798, -0.645, 0.040), (0.145, 3.588, -0.825, 0.034)):
                M.el((x * u, v, w), (r,) * 3)
        D = b.lapis("gigi_induk", 0.004)       # gigi jarum mengelilingi rongga mulut
        for i in range(15):
            q = i / 15 * 6.283
            c = V(np.cos(q) * 0.165, 3.265 + np.sin(q) * 0.21, -0.80 - 0.03 * np.sin(q))
            e = V(np.cos(q) * 0.055, 3.265 + np.sin(q) * 0.075, -0.90 - 0.05 * (i % 2))
            D.rc(c, e, 0.030, 0.005)
        U = b.lapis(KL, 0.03)                  # sulur dagu
        rng = np.random.default_rng(6)
        for i in range(9):
            xx = (i - 4) * 0.055
            L = rng.uniform(0.45, 0.85)
            U.rantai([(xx, 3.16, -0.62 - 0.05 * (i % 2)), (xx * 1.3, 3.00, -0.80), (xx * 1.7 + 0.05 * rng.normal(), 3.10 - L, -0.98 - 0.08 * rng.random())], (0.055, 0.042, 0.010), n=6)

    def f_lengan(b, s):
        x = 1 if s == "R" else -1
        a, e = J["lengan" + s], J["hasta" + s]
        F = b.lapis(KL, 0.14)
        F.rc(a, e, 0.38, 0.27)
        F.el(a, (0.46, 0.44, 0.42))
        F.otot(a + V(0, 0, -0.1), e, 0.34)
        F.el(e, (0.31, 0.31, 0.31))
        otot(F, e - a, 12, 0.055)
        T = b.lapis(TL, 0.05)
        ar = satuan(e - a)
        n = satuan(V(x * 0.75, 0.66, 0))
        for i in range(4):
            c = a + (e - a) * (0.0 + 0.25 * i) + n * (0.24 - 0.02 * i)
            r = 0.40 - 0.035 * i
            T.el(c, (r * 0.95, r * 0.46, r * 0.72), np.stack([satuan(ar), n, np.cross(ar, n)], 1), k=0.02)
            T.rantai([c + n * 0.12, c + n * 0.36 + ar * -0.02, c + n * (0.60 - 0.07 * i) - ar * 0.10], (0.10, 0.06, 0.010), k=0.07, n=5)
        pelat(T, 13)
        rng = np.random.default_rng(30 + x)
        teritip(b.lapis("teritip"), rng, taburan(T, rng, a + n * 0.4, n, 0.4, 16, 0.6), 0.03, 0.07)

    def f_hasta(b, s):
        x = 1 if s == "R" else -1
        e = J["hasta" + s]
        F = b.lapis(KL, 0.12)
        w = e + V(x * -0.02, -0.80, -0.62)
        d = satuan(w - e)
        F.rc(e, w, 0.28, 0.27)
        F.el(e, (0.30, 0.30, 0.30))
        F.otot(e, w, 0.36, puncak=0.5)
        otot(F, d, 14, 0.05)
        T = b.lapis(TL, 0.06)
        ns = satuan(np.cross(d, (1, 0, 0)))            # arah punggung lengan
        if ns[1] < 0:
            ns = -ns
        if s == "R":                                   # capit penghancur
            p = w + d * 0.10
            T.el(p, (0.36, 0.42, 0.30), basis(ns, d))
            T.rantai([p + d * 0.1 + V(0.14, 0, 0) , p + d * 0.52 + V(0.30, 0, 0) - ns * 0.05, p + d * 0.95 + V(0.10, 0, 0) - ns * 0.10], (0.23, 0.19, 0.03), n=8, pipih=(ns, 1.15))
            T.rantai([p + d * 0.1 - V(0.16, 0, 0), p + d * 0.46 - V(0.31, 0, 0) - ns * 0.05, p + d * 0.84 - V(0.13, 0, 0) - ns * 0.10], (0.19, 0.145, 0.025), n=8, pipih=(ns, 1.15))
            for i in range(4):
                for sg in (-1, 1):
                    q = p + d * (0.34 + 0.13 * i) + V(sg * (0.17 - 0.018 * i), 0, 0) - ns * 0.05
                    T.rc(q, q - V(sg * 0.10, 0, 0) + d * 0.02, 0.055, 0.012, k=0.02)
        else:                                          # cakar bercabang tiga
            p = w + d * 0.04
            F.el(p, (0.30, 0.30, 0.26))
            for i, u in enumerate((-0.30, 0.0, 0.30, 0.0)):
                bl = i == 3
                o = V(u * 0.62, 0, 0) + (ns * -0.22 if bl else ns * 0.06)
                L = 0.62 if bl else 0.98
                k1 = p + o + d * 0.30 * L + V(u * 0.35, 0, 0) + (-ns * 0.20 if bl else ns * 0.10)
                T.rantai([p + o * 0.7, k1, p + o * 1.3 + d * 0.85 * L + V(u * 0.30, 0, 0) + (ns * 0.02 if bl else -ns * 0.16)], (0.145, 0.125, 0.014), n=8)
        for i in range(3):                             # pelat dan taji lengan bawah
            c = e + d * (0.18 + 0.27 * i) + ns * 0.23
            T.el(c, (0.27, 0.12, 0.23), np.stack([V(1, 0, 0), ns, np.cross(V(1, 0, 0), ns)], 1), k=0.02)
            T.rantai([c + ns * 0.04, c + ns * 0.22 - d * 0.10, c + ns * (0.44 - 0.06 * i) - d * 0.32], (0.10, 0.07, 0.010), k=0.05, n=5)
        pelat(T, 15)
        rng = np.random.default_rng(40 + x)
        teritip(b.lapis("teritip"), rng, taburan(T, rng, e + d * 0.4 + ns * 0.3, ns, 0.35, 12, 0.6), 0.028, 0.06)

    BENT = [  # (keluar, samping, tinggi) lintasan tiap tentakel
        [(0.45, -0.05, -0.12), (0.95, -0.12, 0.02), (1.25, 0.02, 0.62), (1.10, 0.22, 1.18), (0.72, 0.30, 1.30)],
        [(0.50, 0.06, -0.10), (1.05, 0.10, 0.12), (1.38, -0.04, 0.80), (1.62, -0.20, 1.35), (2.00, -0.22, 1.42)],
        [(0.45, 0.05, -0.18), (1.00, 0.16, -0.22), (1.50, 0.02, 0.10), (1.72, -0.22, 0.62), (1.50, -0.38, 0.98)],
        [(0.45, 0.05, -0.10), (0.98, 0.16, 0.10), (1.30, 0.06, 0.75), (1.52, -0.12, 1.28), (1.88, -0.16, 1.30)],
        [(0.50, -0.06, -0.16), (1.08, -0.16, -0.16), (1.55, 0.02, 0.22), (1.70, 0.26, 0.78), (1.42, 0.38, 1.08)],
        [(0.45, -0.05, -0.12), (0.98, -0.12, 0.04), (1.32, 0.06, 0.66), (1.24, 0.28, 1.22), (0.88, 0.36, 1.38)]]

    def f_tentakel(b, i):
        a = J["tentakel%d" % (i + 1)]
        ar = satuan(V(a[0], 0, (a[2] - 0.32) * 1.15))
        sm = np.cross((0, 1, 0), ar)
        pts = [a] + [a + ar * u + sm * v + V(0, h, 0) for u, v, h in BENT[i]]
        jr = (0.27, 0.225, 0.175, 0.13, 0.085, 0.022)
        F = b.lapis(KL, 0.06)
        F.rantai(pts, jr, n=9)
        F.riak(lambda P: 0.03 * (punggung(P, 2.8, 3, i) - 0.45), detail=False)
        F.riak(lambda P: 0.014 * (punggung(P, 10, 4, i) - 0.45))
        q, r = lengkung(pts, 9, jr)
        bintik_ = []
        S = b.lapis("teritip", 0.0)            # batil isap di sisi bawah/dalam
        for k in range(5, len(q) - 3, 2):
            t = satuan(q[k + 1] - q[k - 1])
            bw = satuan(np.cross(np.cross(t, V(0, -1, 0) * 0.9 + ar * 0.45), t))
            sp = np.cross(t, bw)
            for sg in (-1, 1):
                nn = satuan(bw + sp * sg * 0.42)
                p = q[k] + nn * r[k] * 0.93
                S.tr(p, nn, r[k] * 0.25, r[k] * 0.10)
                S.el(p, (r[k] * 0.22,) * 3)
                S.el(p + nn * r[k] * 0.17, (r[k] * 0.17,) * 3, op="-", k=0.004)
            bintik_.append((q[k] - bw * r[k] * 0.95, r[k] * 0.34))

        def m(P):
            o = np.zeros(len(P[0]), np.float32)
            for c, rr in bintik_:
                o = np.maximum(o, 1 - halus(np.sqrt(sum((P[j] - c[j]) ** 2 for j in range(3))), rr * 0.5, rr))
            return o
        F.tanda(m)
        T = b.lapis(TL, 0.03)                  # pelat punggung di pangkal
        for k in range(2, 26, 4):
            t = satuan(q[k + 1] - q[k - 1])
            up = satuan(np.cross(np.cross(t, V(0, 1, 0) - ar * 0.45), t))
            c = q[k] + up * r[k] * 0.62
            T.el(c, (r[k] * 0.72, r[k] * 0.50, r[k] * 0.85), np.stack([np.cross(up, t), up, t], 1), k=0.01)
            T.rantai([c + up * r[k] * 0.3, c + up * r[k] * 0.95 - t * r[k] * 0.1, c + up * r[k] * 1.4 - t * r[k] * 0.6], (r[k] * 0.3, r[k] * 0.18, 0.006), k=0.03, n=4)
        pelat(T, 17, 0.012)

    d = [Bagian("badan", None, J["badan"], f_badan, 5.0), Bagian("kepala", "badan", J["kepala"], f_kepala, 3.4, h=0.013),
         Bagian("inti", "badan", J["inti"], f_inti, 0.75, h=0.011, bahan="menyala")]
    for s in "LR":
        d += [Bagian("cangkang" + s, "badan", J["cangkang" + s], lambda b, s=s: f_cangkang(b, s), 1.6, h=0.014),
              Bagian("lengan" + s, "badan", J["lengan" + s], lambda b, s=s: f_lengan(b, s), 1.0),
              Bagian("hasta" + s, "lengan" + s, J["hasta" + s], lambda b, s=s: f_hasta(b, s), 1.25, h=0.015)]
    d += [Bagian("tentakel%d" % (i + 1), "badan", J["tentakel%d" % (i + 1)], lambda b, i=i: f_tentakel(b, i), 0.85, h=0.014) for i in range(6)]
    return d
