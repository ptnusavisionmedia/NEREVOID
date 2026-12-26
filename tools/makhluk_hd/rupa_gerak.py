"""Mesin gerak: FK di sumbu pahat, IK dua ruas, kunci pose dengan susulan (lag), langkah tanpa selip.
Sudut derajat (x, y, z) di sumbu game: tulang punggung x- = membungkuk; lengan/paha x+ = ke depan; hasta x+ = siku menekuk;
betis x- = lutut menekuk; tangan/jari x+ = mengepal ke telapak; kepala x+ = mendongak; y+ = menoleh kiri; lengan kanan z+ / kiri z- = membuka ke samping."""
import numpy as np
from medan import V, satuan, putar

TAU = 2 * np.pi
SUSUL = {"pinggul": 0.0, "perut": 0.015, "dada": 0.03, "bahu": 0.035, "leher": 0.05, "kepala": 0.07, "rahang": 0.03, "lengan": 0.03, "hasta": 0.055,
         "tangan": 0.085, "jari": 0.10, "ruas": 0.125, "ibu": 0.10, "telinga": 0.09, "jas": 0.10, "kain": 0.10, "sulur": 0.12}


def dasar(n):
    return n[:-1] if n[-1] in "LR" else n.rstrip("0123456789_")


def dua(n, a):
    """cermin kiri-kanan dari nilai sisi kanan"""
    return {n + "R": tuple(a), n + "L": (a[0], -a[1], -a[2])}


def cermin(p):
    """pose dicerminkan"""
    o = {}
    for k, a in p.items():
        a = np.asarray(a, float)
        nk = k[:-1] + ("L" if k[-1] == "R" else "R") if k[-1] in "LR" else k
        if k == "gp":
            o[nk] = a * (-1, 1, 1)
        elif k in ("tL", "tR", "gL", "gR"):
            o[nk] = a * np.array([-1, 1, 1, -1, 1][:len(a)])
        elif k in ("fkL", "fkR"):
            o[nk] = a
        else:
            o[nk] = a * (1, -1, -1)
    return o


def jumlah(*ps):
    o = {}
    for p in ps:
        for k, a in p.items():
            a = np.asarray(a, float)
            o[k] = o[k] + a if k in o else a
    return o


def kali(p, f):
    return {k: np.asarray(a, float) * f for k, a in p.items()}


# ---------------------------------------------------------------- kunci
def _mulus(u, e):
    if e == "io":
        return u * u * (3 - 2 * u)
    if e == "in":
        return u ** 2.4
    if e == "out":
        return 1 - (1 - u) ** 2.4
    if e == "lebih":                       # melewati sasaran lalu kembali
        c = 1.6
        return 1 + (c + 1) * (u - 1) ** 3 + c * (u - 1) ** 2
    if e == "pantul":
        return 1 - abs(np.cos(u * np.pi * 1.5)) * (1 - u) ** 1.2
    return u


class Kunci:
    """daftar (detik, pose, mulus). Saluran yang tidak disebut pada satu kunci dilewati; kunci pertama bernilai 0 bila kosong"""

    def __init__(self, daftar, susul=1.0):
        self.sal, self.susul = {}, susul
        akhir = daftar[-1][0]
        for t, p, *e in daftar:
            for k, a in p.items():
                self.sal.setdefault(k, []).append((t, np.asarray(a, float), e[0] if e else "io"))
        for k, l in self.sal.items():
            if l[0][0] > daftar[0][0]:
                l.insert(0, (daftar[0][0], l[0][1] * 0, "io"))
        self.lama = akhir

    def __call__(self, t):
        o = {}
        for k, l in self.sal.items():
            tt = t - SUSUL.get(dasar(k), 0.0) * self.susul
            if tt <= l[0][0]:
                o[k] = l[0][1]
                continue
            for (a, va, _), (b, vb, e) in zip(l[:-1], l[1:]):
                if tt <= b:
                    o[k] = va + (vb - va) * _mulus((tt - a) / max(b - a, 1e-6), e)
                    break
            else:
                o[k] = l[-1][1]
        return o


def desah(t, T, saluran, benih=0):
    """derau halus yang berulang mulus tiap T detik: {nama: (ax, ay, az)}"""
    o = {}
    for i, (k, a) in enumerate(sorted(saluran.items())):
        f = np.zeros(3)
        for j in range(3):
            for m, w in ((1, 0.55), (2, 0.3), (3, 0.15)):
                f[j] += w * np.sin(TAU * m * t / T + benih * 1.7 + i * 2.39 + j * 1.31 + m * 0.7)
        o[k] = f * np.asarray(a, float)
    return o


def sentak(t, pusat, lebar, T=None):
    """sentakan tajam: naik cepat, turun lambat"""
    d = t - pusat
    if T:
        d = (d + T / 2) % T - T / 2
    if d < 0:
        return float(np.exp(-(d / (lebar * 0.35)) ** 2))
    return float(np.exp(-d / lebar) * np.cos(d / lebar * 2.2))


# ---------------------------------------------------------------- rangka
class Rangka:
    def __init__(self, tulang, X, skala, y0):
        o = np.array([0, y0, 0])
        self.urut = [t["n"] for t in tulang]
        self.t = {t["n"]: t for t in tulang}
        self.k = {t["n"]: (t["k"] - o) * skala for t in tulang}
        self.e = {t["n"]: (t["e"] - o) * skala for t in tulang}
        self.i = {t["n"]: t["i"] for t in tulang}
        self.sb = {t["n"]: t["sb"] for t in tulang if t.get("sb") is not None}
        self.X = {}
        for t in tulang:
            M = np.array(X[t["b"][0]], float)
            M[:3, 3] = skala * (M[:3, 3] + M[:3, :3] @ o - o)
            self.X[t["n"]] = M

    def fk(self, rot, geser=None, paksa=None, skala=None):
        """rot: nama -> derajat (3) atau matriks; paksa: nama -> matriks global. hasil nama -> (R, t kepala)"""
        G = {}
        for n in self.urut:
            r = rot.get(n)
            R = np.eye(3) if r is None else (r if getattr(r, "ndim", 1) == 2 else putar(*r))
            if r is not None and n in self.sb:
                R = self.sb[n] @ R @ self.sb[n].T
            p = self.i[n]
            if p is None:
                Rg, tg = R, self.k[n].copy()
            else:
                Rp, tp = G[p]
                Rg, tg = Rp @ R, tp + Rp @ (self.k[n] - self.k[p])
            if geser and n in geser:
                tg = tg + geser[n]
            if paksa and n in paksa:
                Rg = paksa[n]
            G[n] = (Rg, tg)
        return G

    def ik(self, G, a, b, c, tujuan, kutub):
        """dua ruas a-b berakhir di kepala c (c None: di ekor b). kembali: (Ra, Rb, kekurangan jangkau)"""
        ha, hb, hc = self.k[a], self.k[b], self.e[b] if c is None else self.k[c]
        H = G[a][1]
        l1, l2 = np.linalg.norm(hb - ha), np.linalg.norm(hc - hb)

        def bidang(ujung, dekat):
            u = satuan(ujung)
            w = dekat - u * np.dot(dekat, u)
            return u, satuan(w)
        e1, e2 = bidang(hc - ha, hb - ha)
        d = tujuan - H
        L = np.linalg.norm(d)
        maks = (l1 + l2) * 0.9985
        kurang = max(0.0, L - maks)
        Lc = np.clip(L, abs(l1 - l2) * 1.02 + 1e-4, maks)
        f1, f2 = bidang(d, np.asarray(kutub, float))
        ca = (l1 * l1 + Lc * Lc - l2 * l2) / (2 * l1 * Lc)
        lt = f1 * ca * l1 + f2 * np.sqrt(max(0, 1 - ca * ca)) * l1

        def putaran(asal, baru, n0, n1):
            a0, b0 = satuan(asal), satuan(baru)
            A = np.stack([a0, np.cross(n0, a0), n0], 1)
            B = np.stack([b0, np.cross(n1, b0), n1], 1)
            return B @ A.T
        n0, n1 = np.cross(e1, e2), np.cross(f1, f2)
        n0, n1 = satuan(n0), satuan(n1)
        return putaran(hb - ha, lt, n0, n1), putaran(hc - hb, f1 * Lc - lt, n0, n1), kurang


def campur_rot(A, B, w):
    """slerp matriks"""
    if w <= 0:
        return A
    if w >= 1:
        return B
    D = A.T @ B
    c = np.clip((np.trace(D) - 1) / 2, -1, 1)
    s = np.arccos(c)
    if s < 1e-5:
        return B
    ax = V(D[2, 1] - D[1, 2], D[0, 2] - D[2, 0], D[1, 0] - D[0, 1])
    if np.linalg.norm(ax) < 1e-6:
        return B if w > 0.5 else A
    k = satuan(ax)
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    s *= w
    return A @ (np.eye(3) + np.sin(s) * K + (1 - np.cos(s)) * K @ K)


# anggota gerak: (pangkal, tengah, ujung, anak ujung, kutub awal)
KAKI = {"L": ("pahaL", "betisL", "kakiL", "ujungL"), "R": ("pahaR", "betisR", "kakiR", "ujungR")}
TANGAN = {"L": ("lenganL", "hastaL", "tanganL"), "R": ("lenganR", "hastaR", "tanganR")}


def selesaikan(rig, p, kutub_kaki=(0.12, 0.0, -1.0), kutub_tangan=(0.5, 0.3, 1.0)):
    """pose (saluran) -> transformasi global.
    gp = geser pinggul (m); tL/tR = telapak kaki (dx, dy, dz, yaw, pitch) dari tempat diam, tumpu bola kaki; fkL/fkR = 1 kaki lepas dari IK;
    gL/gR = tangan ke titik dunia (x, y, z, bobot): IK lengan"""
    rot = {k: a for k, a in p.items() if k in rig.t}
    ge = {"pinggul": np.asarray(p.get("gp", (0, 0, 0)), float)}
    for k in rig.t:
        if k + ".g" in p:
            ge[k] = np.asarray(p[k + ".g"], float)
    G = rig.fk(rot, ge)
    paksa, kurang = {}, 0.0
    yaw = p.get("pinggul", (0, 0, 0))[1]
    for S, x in (("L", -1), ("R", 1)):
        a, b, c, u = KAKI[S]
        if a in rig.t:
            w = float(np.clip(np.asarray(p.get("fk" + S, 0.0)).ravel()[0], 0, 1))
            if w < 1:
                d = np.asarray(p.get("t" + S, (0, 0, 0, 0, 0)), float)
                bola = rig.k[u] if u in rig.t else rig.e[c]
                Rf = putar(y=d[3]) @ putar(x=d[4])
                tuj = bola + d[:3] + Rf @ (rig.k[c] - bola)
                if d[4] > 0:                                        # tumpu tumit
                    tm = V(rig.k[c][0], 0, rig.k[c][2] + 0.04)
                    tuj = putar(y=d[3]) @ (tm - bola) + bola + d[:3] + Rf @ (rig.k[c] - tm)
                kt = putar(y=yaw * 0.6 + d[3] * 0.7) @ V(x * kutub_kaki[0], kutub_kaki[1], kutub_kaki[2])
                Ra, Rb, kr = rig.ik(G, a, b, c, tuj, kt)
                kurang = max(kurang, kr)
                paksa[a], paksa[b], paksa[c] = campur_rot(Ra, G[a][0], w), campur_rot(Rb, G[b][0], w), campur_rot(Rf, G[c][0], w)
                if u in rig.t:                                      # jari kaki tetap rata saat tumit terangkat
                    lent = putar(y=d[3]) @ putar(x=max(d[4], 0) if d[4] > 0 else d[4] * 0.12)
                    ru = p.get(u)
                    paksa[u] = campur_rot(lent if ru is None else lent @ putar(*ru), G[u][0], w)
        a, b, c = TANGAN[S]
        if "g" + S in p and a in rig.t:
            d = np.asarray(p["g" + S], float)
            if d[3] > 0:
                Ra, Rb, kr = rig.ik(G, a, b, c, d[:3], V(x * kutub_tangan[0], kutub_tangan[1], kutub_tangan[2]))
                w = min(1.0, d[3])
                paksa[a], paksa[b] = campur_rot(G[a][0], Ra, w), campur_rot(G[b][0], Rb, w)
                if len(d) > 4:
                    paksa[c] = campur_rot(G[c][0], putar(x=d[4], y=-x * d[5] if len(d) > 5 else 0), w)
    w = float(np.clip(np.asarray(p.get("sfk", 0.0)).ravel()[0], 0, 1))
    for i in range(1, 7):                                           # kaki serangga: ujung betis menapak
        a, b = "kaki%d" % i, "betis%d" % i
        if a in rig.t and w < 1:
            tj = rig.e[b] + np.asarray(p.get("s%d" % i, (0, 0, 0)), float)
            Ra, Rb, kr = rig.ik(G, a, b, None, tj, V(np.sign(rig.e[b][0]) * 0.35, 1.0, 0))
            kurang = max(kurang, kr)
            paksa[a], paksa[b] = campur_rot(Ra, G[a][0], w), campur_rot(Rb, G[b][0], w)
    if paksa:
        G = rig.fk(rot, ge, paksa)
    return G, kurang


# ---------------------------------------------------------------- langkah
def telapak(p, d, A, angkat, tumit=18.0, jinjit=42.0, vT=None):
    """fase p 0..1 -> (z, y, pitch). d = bagian menapak, A = panjang geser saat menapak"""
    if p < d:
        u = p / d
        pt = tumit * max(0.0, 1 - u / 0.16) if u < 0.16 else (-jinjit * ((u - 0.52) / 0.48) ** 1.7 if u > 0.52 else 0.0)
        return -A / 2 + A * u, 0.0, pt
    u = (p - d) / (1 - d)
    m = A / d * (1 - d)
    h = (2 * u ** 3 - 3 * u ** 2 + 1) * A / 2 + (u ** 3 - 2 * u ** 2 + u) * m + (-2 * u ** 3 + 3 * u ** 2) * -A / 2 + (u ** 3 - u ** 2) * m
    y = angkat * np.sin(np.pi * u ** 0.85) ** 1.15
    pt = np.interp(u, [0, 0.2, 0.55, 0.85, 1.0], [-jinjit, -jinjit * 1.15, -12, tumit * 0.8, tumit])
    return h, y, pt


def langkah(g, T, d, v, t):
    """pose jalan/lari dua kaki. g: angkat, bob, lari(bool), tekuk, goyang, putar, gulir, condong, ayun, siku, pincang{L,R:(angkat, yaw, geser x)}, geser fase"""
    f = t / T
    A = v * d * T
    o = {}
    for S, x, ph in (("L", -1, 0.0), ("R", 1, 0.5 + g.get("selip", 0.0))):
        an, yw, gx = g.get("pincang", {}).get(S, (1.0, 6.0, 0.0))
        z, y, pt = telapak((f + ph) % 1.0, d, A, g["angkat"] * an, g.get("tumit", 18.0) * (1 if an > 0.6 else 0.2), g.get("jinjit", 42.0))
        o["t" + S] = np.array([x * gx, y, z + g.get("zk", 0.0), -x * yw, pt])
    c1, s1 = np.cos(TAU * f), np.sin(TAU * f)
    tm = np.cos(TAU * (f - d / 2))                           # +1 saat kaki kiri menumpu
    bb = -np.cos(2 * TAU * (f - (d / 2 if g.get("lari") else 0.04)))
    o["gp"] = np.array([-g["goyang"] * tm, -g["tekuk"] + g["bob"] * bb, g.get("maju", 0.0)])
    pt, cd = g["putar"], g["condong"]
    o["pinggul"] = np.array([-cd * 0.35, -pt * c1, -g["gulir"] * tm])
    o["perut"] = np.array([-cd * 0.3 + g.get("ayun_punggung", 2.0) * np.cos(2 * TAU * f - 0.8), pt * 0.9 * np.cos(TAU * f - 0.25), g["gulir"] * 0.7 * tm])
    o["dada"] = np.array([-cd * 0.35 + g.get("ayun_punggung", 2.0) * np.cos(2 * TAU * f - 1.2), pt * 1.3 * np.cos(TAU * f - 0.4), g["gulir"] * 0.6 * np.cos(TAU * (f - d / 2) - 0.3)])
    o["leher"] = np.array([cd * 0.35, -pt * 0.5 * np.cos(TAU * f - 0.5), -g["gulir"] * 0.4 * tm])
    o["kepala"] = np.array([cd * 0.45 - g.get("angguk", 3.0) * np.cos(2 * TAU * f - 1.7), -pt * 0.7 * np.cos(TAU * f - 0.6), g.get("teleng", 4.0) * np.sin(TAU * f - 0.8)])
    ay, sk = g["ayun"], g.get("siku", 10.0)
    for S, x, sg in (("L", -1, -1), ("R", 1, 1)):
        w = np.cos(TAU * f - 0.35)
        o["lengan" + S] = np.array([sg * ay * w, 0, x * 2.0 * np.sin(TAU * f)])
        o["hasta" + S] = np.array([sk + sg * sk * 0.8 * np.cos(TAU * f - 0.9), 0, 0])
        o["tangan" + S] = np.array([-sg * 10 * np.cos(TAU * f - 1.5), 0, 0])
        o["jari1" + S] = np.array([6 * np.cos(TAU * f - 1.8 + x), 0, 0])
        o["jari2" + S] = np.array([8 * np.cos(TAU * f - 2.1 + x), 0, 0])
        o["bahu" + S] = np.array([0, x * sg * -4 * w, x * 2 * np.cos(2 * TAU * f)])
    for S, x in (("L", -1), ("R", 1)):
        o["jas" + S] = np.array([-6 + 9 * np.cos(2 * TAU * f - 1.4), 0, x * 4 + 5 * np.cos(TAU * f - 1.2)])
    o["kainD"] = np.array([10 + 12 * np.cos(2 * TAU * f - 1.0), 0, 6 * np.cos(TAU * f - 1.0)])
    o["kainB"] = np.array([-12 + 12 * np.cos(2 * TAU * f - 1.6), 0, 6 * np.cos(TAU * f - 1.4)])
    return o
