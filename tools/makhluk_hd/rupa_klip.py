"""Klip tiap makhluk. KLIP[nama](rig) -> dict nama klip -> dict(lama, ulang, f(t)->pose, kena=detik|None, laju=m/s|None, lantai='naik'|'lekat'|None)."""
import numpy as np
from medan import V
from rupa_gerak import Kunci, desah, sentak, langkah, jumlah, kali, dua, cermin, telapak, TAU

KLIP = {}


def klip(lama, f, ulang=False, kena=None, laju=None, lantai="naik"):
    return dict(lama=lama, f=f, ulang=ulang, kena=kena, laju=laju, lantai=lantai)


def dari_kunci(D, daftar, kena=None, susul=1.0, tambah=None, lantai="naik", ulang=False):
    """klip sekali jalan di atas pose dasar D"""
    K = Kunci(daftar, susul)
    lama = daftar[-1][0]
    return klip(lama, lambda t: jumlah(D, K(t), tambah(t) if tambah else {}), ulang, kena, None, lantai)


# ---------------------------------------------------------------- gerakan dua kaki
def cakar_atas(a, h, z, k=1.0, maju=0.2, bungkuk=1.0):
    """tebasan tangan kanan dari atas. a = puncak ancang, h = kena, z = selesai"""
    return [(0, {}),
            (a * 0.35, {"gp": (0, -0.02, -0.02), "dada": (-5 * k, 6 * k, 0), "perut": (-3 * k, 4 * k, 0)}, "out"),
            (a, {"gp": (0.02, -0.05, 0.07), "pinggul": (4 * k, -14 * k, 0), "perut": (6 * k, -12 * k, 2), "dada": (11 * k, -20 * k, 5), "leher": (-4, 18, 0), "kepala": (-8, 26 * k, 0),
                 "bahuR": (0, -10, 10), "lenganR": (138, 0, 30), "hastaR": (72, 0, 0), "tanganR": (-28, 0, 0), "jari1R": (-14, 0, -4), "jari2R": (-14, 0, 6), "ruas1R": (26, 0, 0), "ruas2R": (26, 0, 0),
                 "lenganL": (28, 0, -26), "hastaL": (46, 0, 0), "rahang": (-7, 0, 0), "tR": (0, 0, 0.03, -8, -6), "tL": (0, 0, 0, 0, 0)}, "out"),
            (a + (h - a) * 0.45, {"bahuR": (0, -8, 12), "lenganR": (146, 0, 24), "hastaR": (84, 0, 0)}, "io"),
            (h, {"gp": (-0.02, -0.12 * bungkuk, -maju), "pinggul": (-9 * k, 14 * k, 0), "perut": (-13 * k, 12 * k, 0), "dada": (-20 * k, 20 * k, -5), "leher": (10, -12, 0), "kepala": (20, -26 * k, 4),
                 "bahuR": (0, 14, -6), "lenganR": (52, 0, -6), "hastaR": (22, 0, 0), "tanganR": (16, 0, 0), "jari1R": (12, 0, 0), "jari2R": (14, 0, 0), "ruas1R": (30, 0, 0), "ruas2R": (30, 0, 0),
                 "lenganL": (-26, 0, -30), "hastaL": (36, 0, 0), "rahang": (-20, 0, 0), "tL": (0, 0, -maju * 1.5, 0, 0), "tR": (0, 0, 0.03, -10, -30)}, "in"),
            (h + (z - h) * 0.28, {"gp": (-0.03, -0.17 * bungkuk, -maju * 1.15), "pinggul": (-11 * k, 20 * k, 0), "perut": (-16 * k, 15 * k, 0), "dada": (-25 * k, 26 * k, -7), "kepala": (24, -34 * k, 5), "bahuR": (0, 18, -8),
                                  "lenganR": (6, 0, -28), "hastaR": (26, 0, 0), "tanganR": (26, 0, 0), "lenganL": (-34, 0, -34)}, "out"),
            (z, {n: (0,) * 5 if n in ("tL", "tR") else (0, 0, 0) for n in ("gp", "pinggul", "perut", "dada", "leher", "kepala", "bahuR", "lenganR", "hastaR", "tanganR", "jari1R", "jari2R", "ruas1R", "ruas2R",
                                                                       "lenganL", "hastaL", "rahang", "tL", "tR")}, "io")]


def nol(daftar, t, mulus="io"):
    """tutup daftar kunci dengan kembali ke nol"""
    ks = {k for _, p, *_ in daftar for k in p}
    n = {}
    for k in ks:
        for _, p, *_ in daftar:
            if k in p:
                n[k] = tuple(0 for _ in np.ravel(p[k]))
    return daftar + [(t, n, mulus)]


def rengkuh(a, h, z, k=1.0, maju=0.28, rahang=-22):
    """dua tangan merengkuh lalu menggigit"""
    d = [(0, {}),
         (a, {"gp": (0, -0.09, 0.10), "pinggul": (5 * k, 0, 0), "perut": (9 * k, 4, 0), "dada": (15 * k, 7, 0), "leher": (-6, -4, 0), "kepala": (-6, -5, 8), "rahang": (rahang * 0.5, 0, 0),
              **dua("bahu", (0, -10, 6)), "lenganR": (62, 0, 58), "lenganL": (74, 0, -50), "hastaR": (48, 0, 0), "hastaL": (38, 0, 0), **dua("tangan", (-24, 0, 0)), **dua("jari1", (-16, 0, -8)), **dua("jari2", (-16, 0, 8)),
              **dua("ruas1", (18, 0, 0)), **dua("ruas2", (18, 0, 0)), "tR": (0, 0, 0.05, 0, -12)}, "out"),
         (a + (h - a) * 0.4, {"gp": (0, -0.12, 0.12), "dada": (18 * k, 5, 0)}, "io"),
         (h, {"gp": (0, -0.10, -maju), "pinggul": (-10 * k, 0, 0), "perut": (-14 * k, -4, 0), "dada": (-20 * k, -7, 0), "leher": (6, 4, 0), "kepala": (22, 6, -10), "rahang": (rahang, 0, 0),
              **dua("bahu", (0, 14, -4)), "lenganR": (86, 0, 4), "lenganL": (92, 0, -2), "hastaR": (18, 0, 0), "hastaL": (12, 0, 0), **dua("tangan", (6, 0, 0)), **dua("jari1", (6, 0, 0)), **dua("jari2", (6, 0, 0)),
              **dua("ruas1", (28, 0, 0)), **dua("ruas2", (28, 0, 0)), "tL": (0, 0, -maju * 1.5, 0, 0), "tR": (0, 0, 0.02, -6, -30)}, "in"),
         (h + (z - h) * 0.22, {"gp": (0, -0.13, -maju * 1.2), "dada": (-25 * k, 6, 4), "kepala": (6, 14, 12), "rahang": (2, 0, 0), "lenganR": (74, 0, -10), "lenganL": (80, 0, 12), "hastaR": (62, 0, 0), "hastaL": (56, 0, 0),
                               **dua("jari1", (24, 0, 0)), **dua("jari2", (24, 0, 0))}, "out"),
         (h + (z - h) * 0.42, {"kepala": (12, -16, -10), "dada": (-20 * k, -8, -4), "rahang": (-10, 0, 0)}, "io")]
    return nol(d, z)


def hantam_dua(a, h, z, k=1.0, maju=0.2, turun=0.22, puncak=158):
    """kedua kepalan diangkat lalu dihantamkan ke bawah"""
    kepal = {**dua("jari1", (34, 0, 0)), **dua("jari2", (34, 0, 0)), **dua("ruas1", (44, 0, 0)), **dua("ruas2", (44, 0, 0))}
    d = [(0, {}),
         (a * 0.4, {"gp": (0, -0.08, -0.02), "perut": (-8 * k, 0, 0), "dada": (-10 * k, 0, 0), **dua("lengan", (24, 0, 14)), **dua("hasta", (30, 0, 0)), **kepal}, "io"),
         (a, {"gp": (0, 0.03, 0.09), "pinggul": (6 * k, 0, 0), "perut": (10 * k, -3, 0), "dada": (16 * k, -5, 0), "leher": (-6, 0, 0), "kepala": (-14, 5, 0), "rahang": (-10, 0, 0),
              **dua("bahu", (0, -6, 14)), **dua("lengan", (puncak, 0, 16)), **dua("hasta", (58, 0, 0)), **dua("tangan", (-10, 0, 0)), "tR": (0, 0, 0.06, 0, -8)}, "out"),
         (a + (h - a) * 0.45, {"dada": (19 * k, -5, 0), **dua("lengan", (puncak + 6, 0, 13)), **dua("hasta", (68, 0, 0))}, "io"),
         (h, {"gp": (0, -turun, -maju), "pinggul": (-14 * k, 0, 0), "perut": (-18 * k, 2, 0), "dada": (-26 * k, 3, 0), "leher": (12, 0, 0), "kepala": (26, -3, 0), "rahang": (-18, 0, 0),
              **dua("bahu", (0, 10, -8)), **dua("lengan", (56, 0, -8)), **dua("hasta", (16, 0, 0)), **dua("tangan", (4, 0, 0)), "tL": (0, 0, -maju * 1.2, 0, 0), "tR": (0, 0, 0.05, -8, -24)}, "in"),
         (h + 0.07, {"gp": (0, -turun * 1.18, -maju * 1.05), "dada": (-29 * k, 3, 0), "kepala": (32, -4, 0), **dua("lengan", (47, 0, -8))}, "out"),
         (h + (z - h) * 0.45, {"gp": (0, -turun * 0.95, -maju * 0.9), "dada": (-22 * k, -4, 0), "kepala": (20, 6, 0), **dua("lengan", (38, 0, 2))}, "io")]
    return nol(d, z)


def sapu_samping(a, h, z, k=1.0, maju=0.12):
    """punggung tangan kiri menyapu mendatar dari kanan ke kiri"""
    d = [(0, {}),
         (a, {"gp": (0.04, -0.10, 0.04), "pinggul": (-2, -20 * k, 0), "perut": (-4, -16 * k, 0), "dada": (-2, -26 * k, 0), "leher": (0, 20, 0), "kepala": (4, 34 * k, 6), "rahang": (-6, 0, 0),
              "bahuL": (0, -14, 0), "lenganL": (70, 0, 34), "hastaL": (78, 0, 0), "tanganL": (20, 0, 0), "lenganR": (-20, 0, 24), "hastaR": (40, 0, 0), "tL": (0, 0, -0.05, 0, 0), "tR": (0, 0, 0.08, -16, -10)}, "out"),
         (a + (h - a) * 0.4, {"dada": (-2, -30 * k, 0), "lenganL": (74, 0, 40)}, "io"),
         (h, {"gp": (-0.05, -0.12, -maju), "pinggul": (-6, 18 * k, 0), "perut": (-8, 16 * k, 0), "dada": (-10, 24 * k, 4), "leher": (4, -16, 0), "kepala": (12, -30 * k, -6), "rahang": (-18, 0, 0),
              "bahuL": (0, 10, 0), "lenganL": (78, 0, -30), "hastaL": (10, 0, 0), "tanganL": (-20, 0, 0), **{q: (-14, 0, 0) for q in ("jari1L", "jari2L")}, "lenganR": (30, 0, 26), "hastaR": (50, 0, 0),
              "tL": (-0.05, 0, -maju * 1.8, 14, 0), "tR": (0, 0, 0.08, -10, -26)}, "in"),
         (h + (z - h) * 0.25, {"gp": (-0.07, -0.14, -maju), "pinggul": (-6, 28 * k, 0), "perut": (-8, 22 * k, 0), "dada": (-12, 36 * k, 6), "kepala": (14, -44 * k, -6), "lenganL": (60, 0, -84), "hastaL": (18, 0, 0), "tanganL": (10, 0, 0)}, "out")]
    return nol(d, z)


def limbung(k=1.0, lama=0.95, sisi=1):
    d = [(0, {}),
         (0.09, {"gp": (0.02, -0.05, 0.10), "pinggul": (6 * k, 10 * k, 0), "perut": (10 * k, 10 * k, 3), "dada": (16 * k, 18 * k, 6), "kepala": (-18 * k, 6, 10), "rahang": (-14, 0, 0),
                 "lenganR": (30, 0, 34), "lenganL": (44, 0, -24), **dua("hasta", (46, 0, 0)), **dua("jari1", (-10, 0, -6)), **dua("jari2", (-10, 0, 6))}, "out"),
         (0.30, {"gp": (0.05, -0.14, 0.20), "pinggul": (8 * k, 16 * k, -5), "perut": (4, 12 * k, -4), "dada": (-8, 20 * k, -8), "leher": (-6, -8, 0), "kepala": (10, -10, -14), "lenganR": (-14, 0, 40), "lenganL": (60, 0, -10),
                 **dua("hasta", (30, 0, 0)), "tR": (0.05, 0, 0.30, -20, -10), "tL": (0, 0, 0.0, 0, 0)}, "io"),
         (0.55, {"gp": (0.0, -0.16, 0.16), "pinggul": (-4, 6, 4), "perut": (-10, 2, 3), "dada": (-22 * k, 0, 4), "leher": (-6, 6, 0), "kepala": (-10, 12, 12), "rahang": (-4, 0, 0), "lenganR": (16, 0, 12), "lenganL": (26, 0, -6)}, "io")]
    d = nol(d, lama)
    if sisi < 0:
        d = [(t, cermin(p), *e) for t, p, *e in d]
    return d


def jatuh_depan(rig, k=1.0, lama=1.7, putar_=10):
    """lutut runtuh, lalu badan tumbang ke depan"""
    H, L1 = rig.k["pinggul"][1], np.linalg.norm(rig.k["betisR"] - rig.k["pahaR"])
    L2 = np.linalg.norm(rig.k["kakiR"] - rig.k["betisR"])
    s = H / 0.95
    t = lama / 1.7
    lutut = -(H - L1 * 1.02)
    return [(0, {"fkL": (0,), "fkR": (0,)}),
            (0.13 * t, {"gp": (0, -0.03 * s, 0.05 * s), "pinggul": (4, 6, 0), "perut": (10 * k, 8, 0), "dada": (18 * k, 12, 4), "kepala": (16, -10, 14), "rahang": (-18, 0, 0), "lenganR": (34, 0, 36), "lenganL": (20, 0, -30), **dua("hasta", (40, 0, 0))}, "out"),
            (0.55 * t, {"gp": (0.03 * s, lutut, -L2 * 0.80), "pinggul": (6, 14, -6), "perut": (-8, 4, -6), "dada": (-16, 2, -6), "leher": (-14, 0, 0), "kepala": (-22, 6, -10), "lenganR": (6, 0, 14), "lenganL": (12, 0, -10), **dua("hasta", (12, 0, 0)),
                        "tL": (0, 0, 0.0, 6, -62), "tR": (0, 0, 0.05 * s, -6, -66), "fkL": (0,), "fkR": (0,)}, "in"),
            (0.66 * t, {"gp": (0.03 * s, lutut + 0.02, -L2 * 0.82), "dada": (-22, 2, -4), "kepala": (-30, 8, -14)}, "out"),
            (0.76 * t, {"gp": (0.02 * s, lutut, -L2 * 0.86), "fkL": (0,), "fkR": (0,), "pinggul": (-12, 12, -4), "lenganR": (30, 0, 26), "lenganL": (18, 0, -20)}, "io"),
            (1.10 * t, {"gp": (0.0, -(H - 0.13 * s), -L2 * 1.15), "pinggul": (-84, putar_, 0), "perut": (0, 0, 0), "dada": (4, 0, 0), "leher": (4, 10, 0), "kepala": (14, 50, 0), "lenganR": (0, 0, 118), "lenganL": (0, 0, -46), "hastaR": (4, 0, 34), "hastaL": (4, 0, -24),
                        "pahaR": (4, 0, 9), "pahaL": (6, 0, -14), "betisR": (-10, 0, 0), "betisL": (-24, 0, 0), "kakiR": (-50, 0, 0), "kakiL": (-44, 0, 0), "fkL": (1,), "fkR": (1,)}, "in"),
            (1.20 * t, {"dada": (10, 0, 2), "kepala": (24, 52, 0), "betisR": (-26, 0, 0), "betisL": (-40, 0, 0), "lenganR": (0, 0, 126), "hastaR": (0, 0, 44)}, "out"),
            (1.36 * t, {"dada": (2, 0, 0), "kepala": (12, 58, 0), "betisR": (-7, 0, 0), "betisL": (-20, 0, 0), "lenganR": (0, 0, 122), "hastaR": (0, 0, 40), "hastaL": (0, 0, -28), "pinggul": (-86, putar_, 0)}, "in"),
            (1.7 * t, {"kepala": (10, 62, 0), "leher": (0, 12, 0), "jari1R": (10, 0, 0), "jari2R": (14, 0, 0), "rahang": (-12, 0, 0)}, "io")]


def jatuh_belakang(rig, k=1.0, lama=1.6):
    """terhuyung mundur, tumit tersangkut, jatuh telentang"""
    H = rig.k["pinggul"][1]
    s = H / 0.95
    t = lama / 1.6
    return [(0, {"fkL": (0,), "fkR": (0,)}),
            (0.11 * t, {"gp": (0, -0.03 * s, 0.07 * s), "pinggul": (6, -8, 0), "perut": (10 * k, -8, 0), "dada": (18 * k, -14, -4), "kepala": (-20, 8, -12), "rahang": (-20, 0, 0), "lenganR": (56, 0, 30), "lenganL": (40, 0, -44), **dua("hasta", (40, 0, 0))}, "out"),
            (0.42 * t, {"gp": (-0.04 * s, -0.14 * s, 0.24 * s), "pinggul": (12, -14, 5), "perut": (4, -8, 4), "dada": (-6, -10, 6), "kepala": (6, 6, 14), "lenganR": (76, 0, 52), "lenganL": (60, 0, -64), "tL": (-0.03, 0, 0.34 * s, 14, 0), "tR": (0, 0, 0, 0, 14),
                        "fkL": (0,), "fkR": (0,)}, "io"),
            (0.62 * t, {"gp": (-0.04 * s, -0.36 * s, 0.42 * s), "pinggul": (34, -10, 5), "fkR": (0.4,), "fkL": (0,), "pahaR": (50, 0, 6), "betisR": (-30, 0, 0)}, "in"),
            (0.92 * t, {"gp": (0, -(H - 0.13 * s), 0.62 * s), "pinggul": (84, -8, 0), "perut": (0, 0, 0), "dada": (-6, 0, 0), "leher": (-14, 0, 0), "kepala": (-26, -10, 0), "lenganR": (24, 0, 76), "lenganL": (14, 0, -82), "hastaR": (14, 0, 10), "hastaL": (20, 0, -20),
                        "pahaR": (46, 0, 10), "betisR": (-34, 0, 0), "pahaL": (34, 0, -16), "betisL": (-62, 0, 0), "kakiR": (-20, 0, 0), "kakiL": (-10, 0, 0), "fkL": (1,), "fkR": (1,)}, "in"),
            (1.02 * t, {"dada": (-14, 0, 0), "kepala": (-2, -16, 0), "pahaR": (28, 0, 10), "betisR": (-22, 0, 0), "lenganR": (40, 0, 70), "lenganL": (18, 0, -78)}, "out"),
            (1.20 * t, {"dada": (2, 0, 0), "leher": (4, 0, 0), "kepala": (10, -38, 6), "pahaR": (4, 0, 14), "betisR": (-8, 0, 0), "pahaL": (16, 0, -20), "betisL": (-34, 0, 0), "lenganR": (0, 0, 66), "lenganL": (0, 0, -62), "hastaR": (4, 0, 26), "hastaL": (6, 0, -44)}, "in"),
            (1.6 * t, {"kepala": (8, -46, 8), "pahaL": (12, 0, -26), "betisL": (-30, 0, 0), "rahang": (-14, 0, 0), "jari1L": (12, 0, 0), "jari2R": (12, 0, 0), "pinggul": (86, -8, 0)}, "io")]


def teriak(k=1.0, lama=1.9, rahang=-30, buka=34):
    d = [(0, {}),
         (0.32, {"gp": (0, -0.10, 0.02), "perut": (-12 * k, 0, 0), "dada": (-22 * k, 6, 0), "leher": (-12, 0, 0), "kepala": (-18, -8, 8), **dua("bahu", (0, 10, -4)), **dua("lengan", (30, 0, 4)), **dua("hasta", (56, 0, 0)), **dua("jari1", (24, 0, 0)), **dua("jari2", (24, 0, 0))}, "io"),
         (0.58, {"gp": (0, -0.05, -0.06), "pinggul": (4, 0, 0), "perut": (8 * k, 0, 0), "dada": (14 * k, -4, 0), "leher": (2, 0, 0), "kepala": (2, 6, -5), "rahang": (rahang, 0, 0), **dua("bahu", (0, -12, 6)), "lenganR": (-10, 0, buka), "lenganL": (6, 0, -buka * 0.8),
                 **dua("hasta", (30, 0, 0)), **dua("tangan", (-20, 0, 0)), **dua("jari1", (-14, 0, -8)), **dua("jari2", (-14, 0, 8)), **dua("ruas1", (24, 0, 0)), **dua("ruas2", (24, 0, 0)), "tL": (0, 0, -0.12, 0, 0)}, "in"),
         (1.35, {"dada": (10 * k, 6, 0), "kepala": (-2, -12, 7), "rahang": (rahang * 0.92, 0, 0), "gp": (0, -0.07, -0.08)}, "io")]
    d = nol(d, lama)

    def getar(t):
        w = np.clip((t - 0.5) / 0.1, 0, 1) * np.clip((1.45 - t) / 0.3, 0, 1)
        return {"kepala": (1.6 * w * np.sin(t * 83), 2.2 * w * np.sin(t * 71), 1.4 * w * np.sin(t * 64)), "dada": (1.0 * w * np.sin(t * 77), 0, 0), "rahang": (2.5 * w * np.sin(t * 90), 0, 0)}
    return d, getar


def dua_kaki(D, jalan, lari, diam, pukul, lama_diam=4.0, tambah_langkah=None, k_teriak=1.0, rahang=-28, k_limbung=1.0, lama_limbung=0.95, jatuh=jatuh_depan, lama_mati=1.7):
    """set klip dasar. jalan/lari = (gaya, T, d, v, pose tambahan)"""
    def buat(rig):
        o = {"diam": klip(lama_diam, lambda t: jumlah(D, diam(t, lama_diam)), True)}
        for n, (g, T, d, v, p) in (("jalan", jalan), ("lari", lari)):
            def f(t, g=g, T=T, d=d, v=v, p=p):
                x = tambah_langkah(t, T) if tambah_langkah else {}
                return jumlah(D, langkah(g, T, d, v, t), p, x)
            o[n] = klip(T, f, True, laju=v)
        for n, (kunci, kena) in pukul.items():
            o[n] = dari_kunci(D, kunci, kena)
        o["limbung"] = dari_kunci(D, limbung(k_limbung, lama_limbung))
        o["mati"] = dari_kunci(D, jatuh(rig, lama=lama_mati), lantai="mati")
        kt, gt = teriak(k_teriak, rahang=rahang)
        o["teriak"] = dari_kunci(D, kt, tambah=gt)
        return o
    return buat


# ---------------------------------------------------------------- awak
def _diam_awak(benih, sentakan):
    def f(t, T):
        o = desah(t, T, {"pinggul": (1.2, 2.5, 2.0), "perut": (2.0, 2.0, 1.2), "dada": (2.4, 3.0, 1.6), "leher": (2.5, 3, 3), "kepala": (4, 7, 5), "rahang": (3, 0, 0), "lenganR": (4, 0, 2), "lenganL": (4, 0, 2),
                         "hastaR": (5, 0, 0), "hastaL": (5, 0, 0), "jari1R": (7, 0, 0), "jari2R": (7, 0, 0), "jari1L": (7, 0, 0), "jari2L": (7, 0, 0), "gp": (0.018, 0.006, 0.010), "jasL": (2, 0, 2), "jasR": (2, 0, 2)}, benih)
        n = 1.0 + np.sin(TAU * t / T * 2)
        s1, s2 = sentak(t, T * 0.37, 0.16, T), sentak(t, T * 0.81, 0.12, T)
        a = sentakan
        return jumlah(o, {"dada": (-1.5 * n, 0, 0), **dua("bahu", (0, 0, 1.5 * n)), "gp": (0, -0.012, 0),
                          "kepala": (a[0] * s1, a[1] * s1 + a[2] * s2, a[3] * s1), "leher": (0, 0.4 * a[1] * s1, 0), "bahuR": (0, 0, 5 * s2), "jari1L": (22 * s1, 0, 0), "jari2L": (18 * s1, 0, 0), "hastaR": (9 * s2, 0, 0)})
    return f


def _g(**k):
    d = dict(angkat=0.10, bob=0.018, tekuk=0.05, goyang=0.035, putar=6.0, gulir=3.0, condong=10.0, ayun=16.0, siku=10.0)
    d.update(k)
    return d


# a: operator, menyeret kaki kanan, lengan kiri terjulur
KLIP["awak_a"] = dua_kaki(
    {"gp": (0, -0.012, 0), "tR": (0.02, 0, 0, -6, 0), "kepala": (2, 0, 0), "lenganL": (4, 0, 3), "lenganR": (0, 0, -3)},
    (_g(pincang={"L": (1.0, 6, 0.0), "R": (0.35, 22, 0.02)}, selip=-0.05, goyang=0.05, gulir=4.5, tekuk=0.055, ayun=9, teleng=7, condong=13), 1.35, 0.64, 0.8, {"lenganL": (34, 0, 4), "hastaL": (34, 0, 0), "jari1L": (-6, 0, 0), "dada": (0, 5, 0)}),
    (_g(pincang={"L": (1.0, 5, 0.0), "R": (0.6, 14, 0.01)}, selip=-0.04, lari=True, angkat=0.16, bob=0.03, tekuk=0.085, goyang=0.03, condong=26, ayun=14, siku=14, putar=9, teleng=8), 0.86, 0.50, 2.1,
     {"lenganL": (62, 0, -4), "hastaL": (26, 0, 0), "lenganR": (44, 0, 8), "hastaR": (34, 0, 0), "rahang": (-10, 0, 0)}),
    _diam_awak(1, (10, 26, -14, 14)),
    {"serang": (cakar_atas(0.42, 0.62, 1.35, 1.0, 0.22), 0.62), "serang2": (rengkuh(0.46, 0.68, 1.55, 1.0, 0.26), 0.68)})
# b: teknisi kekar, berat, bahu bergoyang
KLIP["awak_b"] = dua_kaki(
    {"gp": (0, -0.015, 0), "tL": (0.0, 0, 0, 6, 0), "tR": (0, 0, 0, -8, 0), "lenganL": (2, 0, -3), "lenganR": (2, 0, 3)},
    (_g(goyang=0.065, gulir=5, putar=9, tekuk=0.06, condong=9, ayun=20, angkat=0.09, teleng=5), 1.30, 0.63, 0.8, {**dua("hasta", (10, 0, 0))}),
    (_g(lari=True, goyang=0.05, gulir=5, angkat=0.15, bob=0.032, tekuk=0.085, condong=22, ayun=26, siku=24, putar=12, teleng=5), 0.84, 0.50, 2.1, {**dua("lengan", (18, 0, 10)), **dua("hasta", (34, 0, 0)), "rahang": (-8, 0, 0)}),
    _diam_awak(4, (-8, -18, 16, 8)),
    {"serang": (hantam_dua(0.46, 0.66, 1.5, 0.9, 0.2, 0.18, 142), 0.66), "serang2": (sapu_samping(0.42, 0.62, 1.4), 0.62)}, jatuh=jatuh_belakang, lama_mati=1.6)
# c: medis kurus, terpuntir, tangan kanan meraba
KLIP["awak_c"] = dua_kaki(
    {"gp": (0.01, -0.02, 0), "tL": (0.02, 0, 0, 10, 0), "perut": (0, 5, -3), "dada": (0, 8, -4), "kepala": (0, -10, 6), "lenganR": (10, 0, 0)},
    (_g(pincang={"L": (0.55, 16, 0.02), "R": (1.1, 2, 0.0)}, selip=0.04, goyang=0.04, gulir=5, tekuk=0.06, ayun=8, teleng=10, condong=14, putar=8), 1.22, 0.62, 0.8, {"lenganR": (36, 0, 4), "hastaR": (18, 0, 0), "lenganL": (-6, 0, -4)}),
    (_g(pincang={"L": (0.8, 10, 0.0), "R": (1.1, 0, 0.0)}, selip=0.03, lari=True, angkat=0.18, bob=0.035, tekuk=0.085, goyang=0.03, condong=30, ayun=20, siku=16, putar=12, teleng=11), 0.80, 0.48, 2.1,
     {"lenganR": (74, 0, 2), "hastaR": (8, 0, 0), "lenganL": (40, 0, -14), "hastaL": (30, 0, 0), "rahang": (-10, 0, 0)}),
    _diam_awak(7, (14, -30, 20, -18)),
    {"serang": (cakar_atas(0.42, 0.62, 1.3, 1.1, 0.24, 1.1), 0.62), "serang2": (rengkuh(0.44, 0.66, 1.5, 1.1, 0.30), 0.66)}, k_teriak=1.1)


# ---------------------------------------------------------------- selam berat
def _diam_selam(t, T):
    n = np.sin(TAU * t / T * 2)
    return jumlah(desah(t, T, {"pinggul": (1, 2, 1.6), "dada": (1.4, 2.0, 1.2), "kepala": (3, 8, 3), "lenganR": (2, 0, 1.5), "lenganL": (2, 0, 1.5), "gp": (0.02, 0.004, 0.006), "jari1R": (8, 0, 0), "jari1L": (8, 0, 0)}, 3),
                  {"dada": (-1.6 * n, 0, 0), "gp": (0, -0.02 + 0.006 * n, 0), **dua("bahu", (0, 0, 1.6 * n)), **dua("lengan", (0, 0, 1.0 * n))})


KLIP["selam_berat"] = dua_kaki(
    {"gp": (0, -0.02, 0), **dua("lengan", (4, 0, 2)), "tL": (-0.01, 0, 0, 4, 0), "tR": (0.01, 0, 0, -6, 0)},
    (_g(angkat=0.11, bob=0.022, tekuk=0.05, goyang=0.085, gulir=5.5, putar=8, condong=7, ayun=13, siku=9, tumit=12, jinjit=24, teleng=3, angguk=2), 1.60, 0.66, 0.7, {**dua("hasta", (6, 0, 0))}),
    (_g(angkat=0.14, bob=0.03, tekuk=0.075, goyang=0.075, gulir=6, putar=11, condong=17, ayun=20, siku=16, tumit=12, jinjit=28, teleng=3, angguk=3), 1.05, 0.58, 1.6, {**dua("lengan", (16, 0, 5)), **dua("hasta", (24, 0, 0))}),
    _diam_selam,
    {"serang": (hantam_dua(0.62, 0.88, 1.9, 0.9, 0.22, 0.17, 140), 0.88), "serang2": (sapu_samping(0.58, 0.84, 1.8, 0.95, 0.16), 0.84)},
    lama_diam=4.6, k_limbung=0.7, lama_limbung=1.1, k_teriak=0.8, lama_mati=2.1)


# ---------------------------------------------------------------- pemburu
def _diam_pemburu(t, T):
    s1, s2 = sentak(t, T * 0.30, 0.10, T), sentak(t, T * 0.72, 0.09, T)
    n = np.sin(TAU * t / T * 2)
    return jumlah(desah(t, T, {"pinggul": (1, 3, 1), "perut": (2, 3, 1), "dada": (2.4, 4, 2), "leher": (5, 9, 5), "kepala": (5, 9, 9), "lenganR": (4, 0, 3), "lenganL": (4, 0, 3), "hastaR": (6, 0, 0), "hastaL": (6, 0, 0),
                                "jari1R": (12, 0, 0), "jari2R": (12, 0, 0), "jari1L": (12, 0, 0), "jari2L": (12, 0, 0), "ruas1R": (10, 0, 0), "ruas2L": (10, 0, 0), "gp": (0.02, 0.012, 0.012), "kainD": (3, 0, 2), "kainB": (3, 0, 2)}, 5),
                  {"kepala": (0, 24 * s1 - 18 * s2, 26 * s1 - 20 * s2), "leher": (6 * s1, 8 * s1, 0), "rahang": (-5 - 5 * n - 9 * s2, 0, 0), "gp": (0, -0.045, 0), "dada": (-2 * n, 0, 0)})


KLIP["pemburu"] = dua_kaki(
    {"gp": (0, -0.04, 0), "perut": (-5, 0, 0), "dada": (-7, 0, 0), "leher": (6, 0, 0), "kepala": (6, 0, 0), **dua("lengan", (10, 0, 4)), **dua("hasta", (14, 0, 0))},
    (_g(angkat=0.20, bob=0.03, tekuk=0.075, goyang=0.03, gulir=3, putar=9, condong=12, ayun=16, siku=14, tumit=4, jinjit=34, teleng=6, angguk=5), 1.05, 0.60, 1.8, {}),
    (_g(lari=True, angkat=0.30, bob=0.05, tekuk=0.13, goyang=0.02, gulir=4, putar=14, condong=34, ayun=32, siku=22, tumit=2, jinjit=40, teleng=4, angguk=6, ayun_punggung=5), 0.72, 0.44, 3.5,
     {**dua("lengan", (22, 0, 14)), **dua("hasta", (44, 0, 0)), "rahang": (-12, 0, 0)}),
    _diam_pemburu,
    {"serang": (cakar_atas(0.46, 0.66, 1.5, 1.15, 0.34, 1.6), 0.66), "serang2": (sapu_samping(0.44, 0.64, 1.45, 1.15, 0.26), 0.64)},
    lama_diam=4.4, k_limbung=1.1, lama_limbung=1.0, k_teriak=1.25, rahang=-34, lama_mati=1.9)


# ---------------------------------------------------------------- alat makhluk baru
def tempeli(buat, lapis, ekstra=None):
    """bungkus pembuat klip: lapis(nama, t, klip) ditambahkan ke tiap klip; ekstra(rig, o) menambah klip"""
    def f(rig):
        o = buat(rig)
        if ekstra:
            o.update(ekstra(rig, o))
        for n, k in o.items():
            k["f"] = (lambda f0, n, k: lambda t: jumlah(f0(t), lapis(n, t, k)))(k["f"], n, k)
        return o
    return f


def tahan(D, d, kena=None, getar=None):
    """ancang: bergerak ke pose lalu menahan (tidak kembali ke nol)"""
    return dari_kunci(D, d, kena, tambah=getar)


def _naik(t, a, b):
    u = np.clip((t - a) / max(b - a, 1e-6), 0, 1)
    return u * u * (3 - 2 * u)


# ---------------------------------------------------------------- pendengar
def _diam_pendengar(t, T):
    s1, s2 = sentak(t, T * 0.33, 0.16, T), sentak(t, T * 0.74, 0.14, T)
    return jumlah(desah(t, T, {"pinggul": (0.8, 1.6, 1.4), "perut": (1.2, 2, 1), "dada": (1.6, 2, 1), "leher": (3, 4, 3), "kepala": (3, 6, 4), "lenganR": (3, 0, 2), "lenganL": (3, 0, 2), "hastaR": (4, 0, 0), "hastaL": (4, 0, 0),
                               "jari1R": (9, 0, 5), "jari2R": (9, 0, 5), "jari1L": (9, 0, 5), "jari2L": (9, 0, 5), "ruas1R": (9, 0, 0), "ruas2R": (9, 0, 0), "ruas1L": (9, 0, 0), "ruas2L": (9, 0, 0), "gp": (0.018, 0.004, 0.008)}, 17),
                  {"kepala": (4 * s1, 34 * s1 - 30 * s2, 16 * s1 - 18 * s2), "leher": (2 * s2, 10 * s1 - 9 * s2, 5 * s1), "dada": (-1.2 * np.sin(TAU * t / T * 2), 0, 0), "lenganR": (16 * s2, 0, 0), "hastaR": (26 * s2, 0, 0)})


def _lapis_pendengar(n, t, k):
    """telinga hidup: menguncup, mengembang, bergetar; bibir tegak membuka saat menjerit"""
    T, o = k["lama"], {}
    for i, S in enumerate("LR"):
        x = -1 if S == "L" else 1
        bk, gt, bb = 0.0, 0.0, 0.15             # + = menguncup ke belakang
        if k["ulang"]:
            f = TAU * t / T
            m = {"diam": 1, "jalan": 1, "lari": 2}[n]
            bk = 7 * np.sin(m * f + i * 2.2) + {"diam": 0, "jalan": 4, "lari": 22}[n]
            gt = 4 * np.sin(m * f - 0.9 + i * 2.2)
            if n == "diam":
                sk = sentak(t, T * (0.27 + 0.12 * i), 0.12, T) + sentak(t, T * (0.66 + 0.10 * (1 - i)), 0.10, T)
                bk, gt, bb = bk - 20 * sk, gt - 12 * sk, 0.15 + 0.12 * np.sin(2 * f)
            if n == "lari":
                bb = 0.5
        elif n == "teriak":
            a = _naik(t, 0.42, 0.62) * (1 - _naik(t, T - 0.5, T))
            bk, gt, bb = 26 * _naik(t, 0.0, 0.32) * (1 - _naik(t, 0.42, 0.55)) - 26 * a, a * (6 * np.sin(t * 84 + i) - 10), 0.15 + 1.0 * a
        elif n == "mati":
            a = _naik(t, 0.0, 0.12) * (1 - _naik(t, 0.5, 0.9))
            bk, gt, bb = -22 * a + 12 * _naik(t, 0.9, T), 8 * a * np.sin(t * 70 + i) + 14 * _naik(t, 1.0, T), 0.15 + 0.8 * a + 0.25 * _naik(t, 1, T)
        elif n == "limbung":
            a = _naik(t, 0, 0.08) * (1 - _naik(t, 0.45, T))
            bk, gt, bb = 34 * a, 20 * a, 0.15 + 0.7 * a
        elif k["kena"]:
            a, b, c = _naik(t, 0, k["kena"] * 0.7), _naik(t, k["kena"] * 0.8, k["kena"]), 1 - _naik(t, k["kena"] * 1.4, T)
            bk, gt, bb = (24 * a * (1 - b) - 22 * b) * c, (10 * a * (1 - b) - 14 * b) * c, 0.15 + 0.85 * b * c
        o["telinga" + S] = np.array([0, -x * bk, x * bk * 0.10])
        o["daun" + S] = np.array([0, -x * (bk * 0.6 + gt), 0])
        o["bibir" + S] = np.array([0, -x * 10 * bb, 0])
        o["bibir" + S + ".g"] = np.array([x * 0.013 * bb, -0.004 * bb, 0.004 * bb])
    return o


KLIP["pendengar"] = tempeli(dua_kaki(
    {"gp": (0, -0.03, 0), "perut": (-3, 0, 0), "dada": (-3, 0, 0), "kepala": (2, 0, 0), "lenganR": (20, 0, 4), "hastaR": (42, 0, 0), "tanganR": (-22, 0, 0), "lenganL": (12, 0, -3), "hastaL": (26, 0, 0), "tanganL": (-12, 0, 0), "tR": (0, 0, 0.03, -5, 0), "tL": (0, 0, -0.02, 5, 0)},
    (_g(angkat=0.22, bob=0.022, tekuk=0.07, goyang=0.035, gulir=2.5, putar=6, condong=8, ayun=9, siku=6, tumit=4, jinjit=36, teleng=8, angguk=5), 1.12, 0.60, 1.4, {"lenganR": (14, 0, 0)}),
    (_g(lari=True, angkat=0.28, bob=0.04, tekuk=0.11, goyang=0.02, gulir=4, putar=11, condong=24, ayun=16, siku=10, tumit=4, jinjit=40, teleng=6, angguk=6), 0.78, 0.46, 2.6, {**dua("lengan", (44, 0, 10)), "hastaL": (10, 0, 0), **dua("jari1", (-10, 0, -6)), **dua("jari2", (-10, 0, 6))}),
    _diam_pendengar,
    {"serang": (rengkuh(0.40, 0.58, 1.45, 0.9, 0.32), 0.58), "serang2": (cakar_atas(0.40, 0.58, 1.35, 0.95, 0.30, 1.0), 0.58)}, lama_diam=5.0, k_teriak=1.2, jatuh=jatuh_belakang, lama_mati=1.8, k_limbung=1.0),
    _lapis_pendengar)


# ---------------------------------------------------------------- penyelam (belut moray: tanpa kaki, meliuk di lantai)
# tulang sumbu dan posisi z tengahnya; gelombang liuk dihitung dari arah tiap ruas, sudut lokal = selisih dengan induknya
_BELUT = (("badan", None, 0.14), ("perut", "badan", -0.08), ("dada", "perut", -0.26), ("leher", "dada", -0.45),
          ("ekor1", "badan", 0.36), ("ekor2", "ekor1", 0.59), ("ekor3", "ekor2", 0.82), ("ekor4", "ekor3", 1.05), ("ekor5", "ekor4", 1.28), ("ekor6", "ekor5", 1.50))
_AMP_DEPAN = {"badan": 0.55, "perut": 0.45, "dada": 0.30, "leher": 0.18}


def _liuk(f, a, k=3.6):
    """gelombang merambat kepala -> ekor, hanya memutar di sumbu tegak (tidak pernah menembus lantai)"""
    h = {n: a * _AMP_DEPAN.get(n, 0.55 + 0.45 * min(1.0, z)) * np.sin(f - k * z) for n, _, z in _BELUT}
    o = {n: (0.0, float(h[n] - (h[i] if i else 0.0)), 0.0) for n, i, _ in _BELUT}
    o["kepala"] = (0.0, float(-h["leher"] * 0.7), 0.0)
    return o


def _sirip_belut(maju, angkat=0.0):
    return {"siripL": (0, -maju, -angkat), "siripR": (0, maju, angkat)}


def _ekor(y1=0, y2=0, y3=0, y4=0, y5=0, y6=0):
    return {"ekor%d" % (i + 1): (0, a, 0) for i, a in enumerate((y1, y2, y3, y4, y5, y6))}


def _penyelam(rig):
    D = {"rahang": (-4, 0, 0)}

    def diam(t):
        T = 4.4
        f = TAU * t / T
        s1, s2 = sentak(t, T * 0.30, 0.14, T), sentak(t, T * 0.74, 0.11, T)
        n = np.sin(f * 2)
        return jumlah(D, _liuk(f, 6), desah(t, T, {"dada": (1.6, 3, 1.5), "leher": (3, 5, 3), "kepala": (4, 9, 5)}, 23), _sirip_belut(9 * np.sin(f * 2), 3 * n),
                      {"dada": (1.8 * n, 0, 0), "leher": (-1.4 * n, 8 * s1 - 6 * s2, 0), "kepala": (1.0 * n, 20 * s1 - 16 * s2, 12 * s1 - 10 * s2), "rahang": (-7 - 8 * n - 14 * s2, 0, 0)},
                      {"faring.g": (0, 0, 0.012 * n - 0.03 * s2)})

    def gerak(T, v, amp, condong):
        def f_(t):
            f = TAU * t / T
            return jumlah(D, _liuk(f, amp), {"badan.g": (0.03 * np.sin(f + 0.6), 0, 0), "dada": (-condong, 0, 0), "leher": (-condong * 0.3, 0, 0), "kepala": (condong * 1.1, 0, 3 * np.sin(f)),
                                             "rahang": (-10 - 7 * np.sin(2 * f), 0, 0)}, _sirip_belut(20 * np.sin(2 * f) - condong, 6 * np.cos(2 * f)))
        return klip(T, f_, True, laju=v)

    def k_(d, kena=None, tambah=None, lantai="naik"):
        return dari_kunci(D, d, kena, tambah=tambah, lantai=lantai)

    def kibas(t):
        return _liuk(t * 7.0, 7 * _naik(t, 0, 0.2) * (1 - _naik(t, 0.9, 1.3)))
    buka = {"rahang": (-24, 0, 0)}
    gigit = nol([(0, {}),
                 (0.38, {"badan.g": (0, 0, 0.14), "perut": (4, 0, 0), "dada": (18, -6, 0), "leher": (-6, -4, 0), "kepala": (-16, -4, 10), "rahang": (-28, 0, 0), **_sirip_belut(-16, 8)}, "out"),
                 (0.47, {"rahang": (-34, 0, 0), "dada": (20, -6, 0)}, "io"),
                 (0.60, {"badan.g": (0, 0, -0.36), "perut": (-6, 0, 0), "dada": (-30, 4, 0), "leher": (10, 2, 0), "kepala": (22, 2, -8), "rahang": (-34, 0, 0), "faring.g": (0, 0.004, -0.15), **_sirip_belut(24)}, "in"),
                 (0.68, {"rahang": (8, 0, 0), "faring.g": (0, 0, -0.06), "badan.g": (0, 0, -0.38)}, "out"),
                 (0.84, {"kepala": (14, 20, 26), "leher": (8, 12, 0), "faring.g": (0, 0, 0)}, "io"), (0.98, {"kepala": (14, -22, -26), "leher": (8, -12, 0)}, "io")], 1.35)
    sabet = nol([(0, {}),
                 (0.36, {"badan.g": (-0.06, 0, 0.10), "badan": (0, 16, 0), "perut": (0, 12, 0), "dada": (8, 22, 8), "leher": (0, 18, 6), "kepala": (-8, 14, 16), "rahang": (-30, 0, 0), **_ekor(-18, -16, -12)}, "out"),
                 (0.45, {"dada": (8, 26, 8), "kepala": (-8, 18, 20)}, "io"),
                 (0.58, {"badan.g": (0.08, 0, -0.26), "badan": (0, -20, 0), "perut": (0, -14, 0), "dada": (-22, -30, -8), "leher": (8, -26, -6), "kepala": (12, -22, -22), "rahang": (-36, 0, 0), "faring.g": (0, 0, -0.08), **_ekor(22, 20, 16, 10)}, "in"),
                 (0.72, {"dada": (-22, -40, -10), "leher": (8, -30, -6), "rahang": (4, 0, 0), "faring.g": (0, 0, 0)}, "out")], 1.3)
    limb = nol([(0, {}),
                (0.10, {"badan.g": (0.06, 0, 0.14), "dada": (20, 16, 10), "leher": (12, 14, 0), "kepala": (14, 18, 24), "rahang": (-38, 0, 0), **_ekor(-22, -18, 10, 14), **_sirip_belut(-20, 16)}, "out"),
                (0.36, {"badan.g": (0.07, 0, 0.18), "dada": (-24, -8, -14), "leher": (-10, -10, 0), "kepala": (-14, -16, -20), "rahang": (-10, 0, 0), **_ekor(14, 12, -8, -10)}, "io"),
                (0.62, {"dada": (6, 6, 4), "kepala": (8, 12, 8)}, "io")], 0.95)
    jer = nol([(0, {}),
               (0.34, {"badan.g": (0, 0, 0.08), "dada": (-24, 8, 0), "leher": (-8, 6, 0), "kepala": (10, 8, 8), "rahang": (4, 0, 0)}, "io"),
               (0.60, {"badan.g": (0, 0, -0.04), "perut": (4, 0, 0), "dada": (16, -4, 0), "leher": (4, -4, 0), "kepala": (8, -6, -6), "rahang": (-42, 0, 0), "faring.g": (0, 0.004, -0.11), **_sirip_belut(26, 18), **_ekor(18, 14, 0, -12, -18)}, "in"),
               (1.35, {"kepala": (8, 14, 8), "leher": (3, 8, 0), "rahang": (-38, 0, 0), "faring.g": (0, 0.004, -0.09)}, "io")], 1.8)

    def getar(t):
        w = _naik(t, 0.5, 0.62) * (1 - _naik(t, 1.25, 1.5))
        return jumlah(_liuk(t * 10, 6 * w), {"kepala": (1.6 * w * np.sin(t * 86), 2.0 * w * np.sin(t * 73), 0), "rahang": (3 * w * np.sin(t * 95), 0, 0)})
    mt = [(0, {}),
          (0.14, {"badan.g": (0, 0.08, 0.06), "perut": (6, 16, 0), "dada": (20, 20, 8), "leher": (10, 8, 0), "kepala": (10, 12, 20), "rahang": (-42, 0, 0), "faring.g": (0, 0, -0.12), **_ekor(26, 24, 18, 12)}, "out"),
          (0.42, {"badan.g": (0, 0.05, 0.02), "badan": (0, -6, -30), "perut": (-6, -24, 0), "dada": (-10, -26, 16), "leher": (-6, -18, 0), "kepala": (-4, -20, -18), "rahang": (-12, 0, 0), **_ekor(-28, -26, -22, -18, -12)}, "io"),
          (0.68, {"badan": (0, 4, 40), "dada": (-24, 14, 12), "kepala": (4, 16, 14), **_ekor(18, 22, 24, 20, 14)}, "io"),
          (1.05, {"badan.g": (0.02, 0.0, 0), "badan": (0, 8, 152), "perut": (-4, 12, 0), "dada": (-56, 10, 0), "leher": (-22, 6, 0), "kepala": (-8, 8, 12), "rahang": (-30, 0, 0), "faring.g": (0, 0, -0.07), **_sirip_belut(-10, -20), **_ekor(10, 14, 16, 16, 14, 10)}, "in"),
          (1.20, {"dada": (-50, 12, 0), "kepala": (-2, 10, 14), **_ekor(8, 8, 8, -6, -14, -18)}, "out"),
          (1.40, {"dada": (-56, 10, 0), "kepala": (-10, 8, 12), **_ekor(10, 12, 14, 14, 10, 16)}, "io"),
          (1.75, {"rahang": (-34, 0, 0), "dada": (-57, 10, 0), **_ekor(10, 13, 15, 15, 12, 6)}, "io")]
    anc = [(0, {}),
           (0.45, {"badan.g": (0, 0, 0.14), "badan": (0, 8, 0), "perut": (0, 14, 0), "dada": (16, -14, 0), "leher": (-8, -10, 0), "kepala": (-12, 2, 8), "rahang": (-14, 0, 0), **_ekor(-20, -30, 16, 30), **_sirip_belut(-20, 10)}, "io"),
           (0.95, {"badan.g": (0, 0, 0.24), "badan": (0, -6, 0), "perut": (0, -16, 0), "dada": (22, 18, 0), "leher": (-14, 12, 0), "kepala": (-12, -6, -6), "rahang": (-28, 0, 0), **_ekor(22, 34, -18, -34, -10), **_sirip_belut(-28, 16)}, "io"),
           (1.2, {"badan.g": (0, 0, 0.28), "dada": (24, 18, 0), "rahang": (-38, 0, 0), "faring.g": (0, 0, -0.06)}, "io")]

    def terjang(t):
        T = 0.44
        f = TAU * t / T
        return jumlah(D, _liuk(f, 20, 4.4), {"badan.g": (0, 0, -0.12), "dada": (-34, 0, 0), "leher": (8, 0, 0), "kepala": (28, 0, 0), "rahang": (-34, 0, 0), "faring.g": (0, 0.004, -0.10)}, _sirip_belut(-55, -6))
    return {"diam": klip(4.4, diam, True), "jalan": gerak(0.90, 2.5, 20, 6), "lari": gerak(0.56, 4.0, 27, 16), "serang": k_(gigit, 0.60, kibas), "serang2": k_(sabet, 0.57), "limbung": k_(limb), "mati": k_(mt, lantai="mati"),
            "teriak": k_(jer, None, getar), "ancang": k_(anc, None, lambda t: {"kepala": (0, 1.4 * _naik(t, 0.6, 1.0) * np.sin(t * 74), 0), "ekor5": (0, 16 * _naik(t, 0.5, 0.9) * np.sin(t * 44), 0), "ekor6": (0, 22 * _naik(t, 0.5, 0.9) * np.sin(t * 44 - 1), 0)}), "terjang": klip(0.44, terjang, True, laju=11.0)}


KLIP["penyelam"] = _penyelam


# ---------------------------------------------------------------- penghantam
D_BESI = {"gp": (0, -0.035, 0), "perut": (-3, 0, 0), "dada": (-3, 3, 0), "kepala": (4, 0, 0), "lenganR": (2, 0, -2), "hastaL": (14, 0, 0), "lenganL": (6, 0, -2), "tL": (-0.02, 0, -0.05, 4, 0), "tR": (0.02, 0, 0.05, -4, 0)}


def _diam_besi(t, T):
    n = np.sin(TAU * t / T * 2)
    s1 = sentak(t, T * 0.45, 0.22, T)
    return jumlah(desah(t, T, {"pinggul": (0.8, 1.6, 1.4), "perut": (1, 1.4, 1), "dada": (1.2, 2, 1.2), "kepala": (2.5, 6, 3), "lenganR": (2, 0, 1), "lenganL": (3, 0, 1.5), "hastaL": (4, 0, 0), "jari1L": (10, 0, 0), "jari2L": (10, 0, 0), "gp": (0.02, 0.003, 0.006), "kainD": (2, 0, 1), "kainB": (2, 0, 1)}, 31),
                  {"dada": (-2.2 * n, 0, 0), "perut": (1.0 * n, 0, 0), **dua("bahu", (0, 0, 2.2 * n)), "gp": (0, 0.008 * n, 0), "rahang": (-4 - 3 * n, 0, 0), "kepala": (3 * s1, 12 * s1, 5 * s1), "bahuR": (0, 0, 5 * s1)})


def _ekstra_besi(rig, o):
    a = [(0, {}),
         (0.40, {"gp": (0, 0.02, 0.06), "pinggul": (4, 0, 0), "perut": (6, 0, 0), "dada": (13, -8, 0), "leher": (4, 0, 0), "kepala": (8, 0, 0), "rahang": (-20, 0, 0), "lenganR": (-26, 0, 20), "lenganL": (-18, 0, -26), **dua("hasta", (30, 0, 0))}, "out"),
         (0.85, {"gp": (0.03, -0.13, 0.10), "pinggul": (-10, -8, 0), "perut": (-14, -4, 0), "dada": (-20, -8, 4), "leher": (-6, 0, 0), "kepala": (2, 8, -4), "rahang": (-8, 0, 0), **dua("bahu", (0, -12, 4)), "lenganR": (-30, 0, 22), "hastaR": (44, 0, 0), "lenganL": (10, 0, -24), "hastaL": (40, 0, 0),
                 "tR": (0.03, 0, 0.26, -8, -14), "tL": (0, 0, -0.06, 0, 0)}, "io"),
         (1.02, {"tR": (0.03, 0.14, 0.10, -8, -24)}, "io"), (1.18, {"tR": (0.03, 0, 0.34, -10, -20)}, "in"),              # mengais lantai
         (1.36, {"tR": (0.03, 0.14, 0.12, -8, -24), "gp": (0.03, -0.17, 0.14)}, "io"), (1.52, {"tR": (0.03, 0, 0.38, -10, -26)}, "in"),
         (1.80, {"gp": (0.02, -0.22, 0.20), "pinggul": (-14, -4, 0), "perut": (-17, -2, 0), "dada": (-24, -4, 2), "leher": (6, 0, 0), "kepala": (18, 4, -2), "rahang": (-18, 0, 0), "lenganR": (-42, 0, 26), "hastaR": (56, 0, 0), "lenganL": (-26, 0, -26)}, "io")]

    def g(t):
        w = _naik(t, 1.2, 1.7)
        return {"dada": (0.8 * w * np.sin(t * 66), 0, 0.5 * w * np.sin(t * 58)), "kepala": (0, 1.2 * w * np.sin(t * 71), 0)}
    ga = _g(lari=True, angkat=0.20, bob=0.035, tekuk=0.15, goyang=0.03, gulir=5, putar=12, condong=36, ayun=26, siku=12, tumit=8, jinjit=34, teleng=2, angguk=3)
    T, d, v = 0.42, 0.30, 8.0
    p = {"leher": (4, 0, 0), "kepala": (14, 0, 0), "rahang": (-16, 0, 0), **dua("bahu", (0, -10, 0)), "lenganR": (-14, 0, 14), "lenganL": (0, 0, -14), **dua("hasta", (40, 0, 0))}
    return {"ancang": tahan(D_BESI, a, getar=g), "terjang": klip(T, lambda t: jumlah(D_BESI, langkah(ga, T, d, v, t), p), True, laju=v)}


def _lapis_besi(n, t, k):
    """ekor hiu selalu mengayun; saat mati melemas lalu diam di lantai"""
    T = k["lama"]
    if n == "mati":
        a = 1 - _naik(t, T * 0.45, T * 0.85)
        lm = _naik(t, 0.3, 1.2)
        rb = _naik(t, T * 0.24, T * 0.50)              # badan tumbang: ekor ikut rebah, tidak mencuat
        return {"ekor%d" % i: ((34, 26, 16, 8)[i - 1] * rb, 14 * a * np.sin(t * 9 - i) + (6, 8, 10, 12)[i - 1] * lm, 0) for i in range(1, 5)}
    m, a = {"diam": (1, 7), "jalan": (1, 11), "lari": (1, 14), "terjang": (1, 18)}.get(n, (max(1, round(T * 1.2)), 12))
    f = TAU * m * t / T
    return {"ekor%d" % i: (0, a * (0.5, 0.8, 1.1, 1.4)[i - 1] * np.sin(f - 0.8 * i), 0) for i in range(1, 5)}


KLIP["penghantam"] = tempeli(dua_kaki(
    D_BESI,
    (_g(angkat=0.13, bob=0.028, tekuk=0.075, goyang=0.075, gulir=5.5, putar=10, condong=8, ayun=15, siku=8, tumit=10, jinjit=26, teleng=2.5, angguk=3), 0.80, 0.52, 2.4, {**dua("hasta", (8, 0, 0))}),
    (_g(lari=True, angkat=0.17, bob=0.04, tekuk=0.10, goyang=0.06, gulir=6, putar=13, condong=18, ayun=22, siku=14, tumit=10, jinjit=30, teleng=3, angguk=4), 0.72, 0.43, 3.2, {**dua("lengan", (4, 0, 6)), **dua("hasta", (20, 0, 0)), "rahang": (-10, 0, 0)}),
    _diam_besi,
    {"serang": (cakar_atas(0.52, 0.74, 1.8, 0.8, 0.30, 1.4), 0.74), "serang2": (hantam_dua(0.54, 0.76, 1.95, 0.75, 0.26, 0.16, 128), 0.76)},
    lama_diam=5.0, k_limbung=0.55, lama_limbung=1.2, k_teriak=0.75, rahang=-24, lama_mati=2.6),
    _lapis_besi, _ekstra_besi)


# ---------------------------------------------------------------- anakan
def _anakan(rig):
    D = {"badan.g": (0, -0.01, 0)}
    F = (0.0, 0.5, 0.08, 0.5, 0.0, 0.58)

    def jln(T, d, v, angkat, bob):
        def f(t):
            o, fz = {}, TAU * t / T
            for i in range(6):
                z, y, _ = telapak((t / T + F[i]) % 1.0, d, v * d * T, angkat, 0, 0)
                o["s%d" % (i + 1)] = (0, y, z)
            f2 = TAU * t / (2 * T)
            return jumlah(D, o, {"badan.g": (0.008 * np.sin(fz), bob * np.cos(2 * fz), 0), "badan": (2 * np.cos(2 * fz), 4 * np.sin(fz), 5 * np.cos(fz)), "kepala": (3 * np.cos(2 * fz - 1), -4 * np.sin(fz - 0.4), 3 * np.sin(f2)), "ekor1": (6 * np.cos(2 * fz - 1), 8 * np.sin(fz - 0.7), 0),
                                 "ekor2": (9 * np.cos(2 * fz - 1.8), 12 * np.sin(fz - 1.3), 0), "sungutL": (8 * np.sin(f2 * 2), 10 * np.sin(f2), 0), "sungutR": (8 * np.sin(f2 * 2 + 1), 10 * np.sin(f2 + 2), 0), "capitL": (0, 8 * np.sin(f2 * 2) + 8, 0), "capitR": (0, -8 * np.sin(f2 * 2 + 1) - 8, 0)})
        return klip(2 * T, f, True, laju=v)

    def diam(t):
        T = 3.0
        s1, s2, s3 = sentak(t, T * 0.2, 0.07, T), sentak(t, T * 0.55, 0.06, T), sentak(t, T * 0.82, 0.06, T)
        o = desah(t, T, {"badan": (2, 3, 2), "kepala": (4, 8, 4), "sungutL": (14, 14, 6), "sungutR": (14, 14, 6), "ekor1": (6, 5, 0), "ekor2": (9, 7, 0), "badan.g": (0.004, 0.006, 0.004)}, 41)
        kt = 12 * (s1 + s3)
        return jumlah(D, o, {"kepala": (0, 20 * s2 - 14 * s1, 14 * s2), "capitL": (0, kt, 0), "capitR": (0, -kt, 0), "s1": (0.02, 0.05 * abs(s2), -0.03 * s2), "s6": (0, 0.04 * abs(s3), 0), "badan": (0, 5 * s2, 0)})

    def kk(d, kena=None, tambah=None, lantai="naik"):
        return dari_kunci(D, d, kena, susul=0.5, tambah=tambah, lantai=lantai)
    kaki_lipat = {"s%d" % i: ((0.05 if i < 4 else -0.05), 0.12, 0.02) for i in range(1, 7)}
    loncat = nol([(0, {}),
                  (0.24, {"badan.g": (0, -0.075, 0.09), "badan": (10, 0, 0), "kepala": (12, 0, 0), "capitL": (0, 34, 0), "capitR": (0, -34, 0), "ekor1": (16, 0, 0), "ekor2": (24, 0, 0), "sungutL": (30, 0, 0), "sungutR": (30, 0, 0)}, "out"),
                  (0.30, {"badan.g": (0, -0.085, 0.10)}, "io"),
                  (0.40, {"badan.g": (0, 0.24, -0.10), "badan": (18, 0, 6), "capitL": (0, 40, 0), "capitR": (0, -40, 0), "ekor1": (-14, 0, 0), "ekor2": (-22, 0, 0), **{k: (a[0], 0.24, a[2] - 0.06) for k, a in kaki_lipat.items()}}, "out"),
                  (0.46, {"badan.g": (0, 0.22, -0.20), "badan": (2, 0, -4), "capitL": (0, -8, 0), "capitR": (0, 8, 0), "kepala": (-10, 0, 0), **{k: (a[0], 0.20, a[2] - 0.16) for k, a in kaki_lipat.items()}}, "in"),
                  (0.60, {"badan.g": (0, -0.06, -0.12), "badan": (-6, 0, 0), **{k: (0, 0, -0.10) for k in kaki_lipat}}, "in"),
                  (0.72, {"badan.g": (0, 0.01, -0.08), "badan": (3, 6, 0)}, "io")], 1.0)
    capit = nol([(0, {}),
                 (0.24, {"badan.g": (0, 0.05, 0.06), "badan": (30, 10, 0), "kepala": (4, 10, 0), "capitL": (10, 36, 0), "capitR": (10, -36, 0), "s1": (0.04, 0.24, 0.0), "s4": (-0.04, 0.28, 0.0), "ekor1": (-20, 0, 0)}, "out"),
                 (0.32, {"badan": (34, 12, 0)}, "io"),
                 (0.42, {"badan.g": (0, -0.03, -0.14), "badan": (-10, -6, 0), "kepala": (4, -6, 0), "capitL": (0, -8, 0), "capitR": (0, 8, 0), "s1": (0.05, 0.0, -0.10), "s4": (-0.05, 0.0, -0.10), "ekor1": (12, 0, 0)}, "in"),
                 (0.52, {"kepala": (0, 16, 14)}, "io"), (0.62, {"kepala": (0, -16, -14)}, "io")], 0.95)
    limb = nol([(0, {}), (0.07, {"badan.g": (0.02, 0.03, 0.10), "badan": (18, 20, 16), "capitL": (0, 30, 0), "capitR": (0, -30, 0), "s1": (0, 0.10, 0.05), "s4": (0, 0.12, 0.08), "ekor1": (-20, 10, 0)}, "out"),
                (0.22, {"badan.g": (0.02, -0.07, 0.10), "badan": (-6, 8, -12), "s1": (0, 0, 0.06), "s4": (0, 0, 0.08)}, "in")], 0.5)
    jer = nol([(0, {}), (0.2, {"badan.g": (0, -0.05, 0.02), "badan": (-6, 0, 0)}, "io"),
               (0.38, {"badan.g": (0, 0.05, 0.04), "badan": (30, 0, 0), "capitL": (0, 38, 0), "capitR": (0, -38, 0), "s1": (0.0, 0.26, -0.04), "s4": (0.0, 0.26, -0.04), "sungutL": (26, 0, 0), "sungutR": (26, 0, 0)}, "out"),
               (0.9, {"badan": (27, 6, 0), "badan.g": (0, 0.04, 0.04)}, "io")], 1.25)

    def getar(t):
        w = _naik(t, 0.35, 0.42) * (1 - _naik(t, 0.85, 1.0))
        return {"capitL": (0, 12 * w * np.sin(t * 62), 0), "capitR": (0, -12 * w * np.sin(t * 62 + 0.6), 0), "s1": (0, 0.03 * w * np.sin(t * 44), 0), "s4": (0, 0.03 * w * np.sin(t * 44 + 2), 0), "badan": (0, 0, 2 * w * np.sin(t * 50))}
    lp = {}
    for i in range(1, 7):
        x = -1 if i < 4 else 1
        lp["kaki%d" % i] = (0, 0, x * (44 + 5 * (i % 3)))
        lp["betis%d" % i] = (0, 0, -x * (92 - 7 * (i % 3)))
    mt = [(0, {"sfk": (0,)}),
          (0.08, {"badan.g": (0.02, 0.10, 0.05), "badan": (20, 10, 40), "sfk": (0.7,), "capitL": (0, 34, 0), "capitR": (0, -34, 0)}, "out"),
          (0.30, {"badan.g": (0.05, 0.12, 0.10), "badan": (8, 16, 150), "sfk": (1,), **{k: tuple(-0.4 * q for q in a) for k, a in lp.items()}}, "io"),
          (0.44, {"badan.g": (0.06, -0.02, 0.12), "badan": (0, 18, 184), "ekor1": (-14, 0, 0)}, "in"),
          (0.52, {"badan.g": (0.06, 0.03, 0.12), "badan": (0, 18, 176)}, "out"), (0.62, {"badan.g": (0.06, -0.02, 0.12), "badan": (0, 18, 181)}, "in"),
          (1.15, {**lp, "capitL": (0, 6, 0), "capitR": (0, -10, 0), "ekor1": (24, 0, 0), "ekor2": (34, 0, 0)}, "io")]

    def kejang(t):
        w = _naik(t, 0.35, 0.5) * (1 - _naik(t, 0.8, 1.1))
        return {"kaki%d" % i: (12 * w * np.sin(t * 55 + i * 2), 0, 14 * w * np.sin(t * 47 + i)) for i in range(1, 7)}
    return {"diam": klip(3.0, diam, True), "jalan": jln(0.26, 0.55, 1.6, 0.055, 0.006), "lari": jln(0.15, 0.48, 4.1, 0.07, 0.008), "serang": kk(loncat, 0.46), "serang2": kk(capit, 0.42), "limbung": kk(limb), "mati": kk(mt, tambah=kejang, lantai="mati"), "teriak": kk(jer, tambah=getar)}


KLIP["anakan"] = _anakan


# ---------------------------------------------------------------- induk
def _induk(rig):
    D = {"kepala": (0, 0, 0)}

    def tent(t, T, a, m=1, tambah=None):
        o = {}
        for i in range(1, 7):
            for j in range(1, 4):
                f = TAU * m * t / T + i * 1.7 - j * 0.9
                b = a * (0.6, 1.0, 1.5)[j - 1]
                o["tentakel%d_%d" % (i, j)] = np.array([b * np.sin(f), b * 0.7 * np.cos(f + i), b * np.cos(f * 1.0 + 0.6)])
        return o

    def diam(t, T=6.0):
        n = np.sin(TAU * t / T * 2)
        return jumlah(D, tent(t, T, 7), desah(t, T, {"badan": (1.4, 1.5, 1.4), "dada": (1.6, 2, 1.4), "kepala": (4, 9, 4), "lenganL": (4, 3, 3), "lenganR": (4, 3, 3), "hastaL": (6, 0, 0), "hastaR": (6, 0, 0), "tanganL": (6, 0, 4), "tanganR": (5, 0, 4), "jepit1R": (0, 0, 5), "sulur": (8, 0, 6)}, 51),
                      {"dada": (-1.6 * n, 0, 0), "rahangL": (0, 5 + 5 * n, 0), "rahangR": (0, -5 - 5 * n, 0), "jepit1R": (0, 0, 8 * sentak(t, 2.0, 0.2, T)), "jepit2R": (0, 0, -8 * sentak(t, 2.0, 0.2, T))})

    def kk(d, kena=None, a=6, tambah=None):
        L = d[-1][0]

        def lap(t):
            o = tent(t, L, a, 1)
            return jumlah(o, tambah(t)) if tambah else o
        return dari_kunci(D, d, kena, susul=1.6, tambah=lap, lantai=None)
    rh = lambda a: {"rahangL": (0, a, 0), "rahangR": (0, -a, 0)}
    jp = lambda a: {"jepit1R": (0, 0, a), "jepit2R": (0, 0, -a)}
    hantam = nol([(0, {}),
                  (0.55, {"badan": (6, -6, 0), "dada": (9, -14, 4), "kepala": (4, 14, 0), **rh(12), **jp(16), "lenganR": (96, 0, 16), "hastaR": (34, 0, 0), "tanganR": (-12, 0, 0), "lenganL": (-14, 0, -16), "hastaL": (20, 0, 0)}, "out"),
                  (0.98, {"badan": (8, -8, 0), "dada": (13, -18, 5), "lenganR": (118, 0, 12), "hastaR": (48, 0, 0), **jp(22), **rh(18)}, "io"),
                  (1.25, {"badan": (-14, 6, 0), "dada": (-20, 14, -4), "kepala": (18, -12, 0), **rh(26), **jp(-3), "lenganR": (34, 0, -10), "hastaR": (4, 0, 0), "tanganR": (6, 0, 0), "lenganL": (-26, 0, -28), "sulur": (24, 0, 0)}, "in"),
                  (1.36, {"badan": (-16, 7, 0), "dada": (-23, 15, -4), "lenganR": (28, 0, -10)}, "out"), (1.70, {"dada": (-18, 10, -2), "kepala": (12, -4, 6), "lenganR": (26, 0, -4)}, "io")], 2.4)
    sapu = nol([(0, {}),
                (0.70, {"badan": (2, 14, 0), "dada": (4, 22, -4), "kepala": (4, -26, 0), **rh(10), "lenganL": (24, 50, -34), "hastaL": (18, 0, 0), "tanganL": (-16, 0, 0), "lenganR": (20, 0, 10), "hastaR": (30, 0, 0)}, "out"),
                (1.18, {"badan": (3, 17, 0), "dada": (4, 27, -5), "lenganL": (26, 60, -38)}, "io"),
                (1.50, {"badan": (-8, -10, 0), "dada": (-12, -16, 4), "kepala": (12, 14, 0), **rh(24), "lenganL": (44, -46, -18), "hastaL": (6, 0, 0), "tanganL": (10, 0, 0), "lenganR": (-20, 0, 20), "sulur": (10, 0, 20)}, "in"),
                (1.72, {"badan": (-9, -20, 0), "dada": (-14, -30, 6), "kepala": (12, 26, 0), "lenganL": (40, -88, -8), "hastaL": (20, 0, 0)}, "out")], 2.7)
    limb = nol([(0, {}), (0.16, {"badan": (8, 6, 4), "dada": (13, 10, 8), "kepala": (18, 14, 14), **rh(30), **jp(18), "lenganL": (26, 0, -34), "lenganR": (20, 0, 30), "hastaL": (30, 0, 0), "hastaR": (26, 0, 0)}, "out"),
                (0.60, {"badan": (-8, 2, -4), "dada": (-14, -4, -6), "kepala": (-10, -10, -12), "lenganL": (-6, 0, 4), "lenganR": (6, 0, 6), **rh(6)}, "io"), (1.0, {"dada": (-6, 0, 2), "kepala": (4, 6, 6)}, "io")], 1.6)
    jer = nol([(0, {}), (0.5, {"badan": (-6, 0, 0), "dada": (-14, 4, 0), "kepala": (-14, 0, 0), "lenganL": (26, 0, 6), "lenganR": (26, 0, -6), **dua("hasta", (30, 0, 0))}, "io"),
               (0.9, {"badan": (6, 0, 0), "dada": (12, 0, 0), "kepala": (16, 0, 0), **rh(38), **jp(24), "lenganL": (16, 20, -46), "lenganR": (16, -20, 46), "sulur": (40, 0, 0)}, "in"), (1.9, {"kepala": (12, 8, 6), "dada": (10, -4, 0), **rh(34)}, "io")], 2.8)

    def getar(t):
        w = _naik(t, 0.75, 0.95) * (1 - _naik(t, 1.8, 2.2))
        return {"kepala": (1.2 * w * np.sin(t * 62), 1.6 * w * np.sin(t * 51), 0), "rahangL": (0, 5 * w * np.sin(t * 74), 0), "rahangR": (0, -5 * w * np.sin(t * 74 + 1), 0), "sulur": (10 * w * np.sin(t * 40), 0, 0)}
    lm = {"tentakel%d_%d" % (i, j): ((-4, 0, 0)) for i in range(1, 7) for j in range(1, 4)}
    mt = [(0, {}), (0.25, {"badan": (9, -6, 4), "dada": (16, -10, 6), "kepala": (24, 10, 10), **rh(40), **jp(26), "lenganL": (40, 0, -40), "lenganR": (52, 0, 34), **dua("hasta", (36, 0, 0))}, "out"),
          (0.95, {"badan": (-6, 4, -4), "dada": (-8, 8, -8), "kepala": (4, -14, -14), "lenganL": (60, 0, -10), "lenganR": (30, 0, 20), **rh(22)}, "io"),
          (1.9, {"badan": (-22, 6, 6), "dada": (-26, 6, 6), "kepala": (-24, 16, 12), **rh(8), **jp(6), "lenganL": (28, 0, 14), "lenganR": (22, 0, -10), "hastaL": (-10, 0, 0), "hastaR": (-12, 0, 0), "sulur": (30, 0, 0)}, "in"),
          (2.15, {"badan": (-20, 6, 6), "dada": (-23, 6, 6), "kepala": (-18, 18, 12)}, "out"), (3.0, {"badan": (-24, 7, 7), "dada": (-28, 7, 7), "kepala": (-32, 20, 14), **rh(16)}, "io")]

    def rebah(t):
        return {k: np.array(a) * 5 * _naik(t, 0.8, 2.6) for k, a in lm.items()}
    return {"diam": klip(6.0, diam, True, lantai=None), "hantam": kk(hantam, 1.25, 10), "sapu": kk(sapu, 1.50, 10), "limbung": kk(limb, None, 12), "teriak": kk(jer, None, 13, getar), "mati": kk(mt, None, 8, rebah)}




def _lapis_umpan(n, t, k):
    """umpan induk mengayun; melecut saat memukul"""
    T = k["lama"]
    if n == "mati":
        a = _naik(t, T * 0.3, T * 0.8)
        return {"umpan1": (-22 * a, 0, 0), "umpan2": (-30 * a, 0, 0)}
    f = TAU * t / T * (1 if k["ulang"] else max(1, round(T)))
    w = 1.0 if k["ulang"] else np.sin(np.pi * np.clip(t / T, 0, 1))
    return {"umpan1": (7 * w * np.sin(f), 0, 6 * w * np.sin(f + 1.3)), "umpan2": (10 * w * np.sin(f - 1.1), 0, 9 * w * np.sin(f + 0.2))}


KLIP["induk"] = tempeli(_induk, _lapis_umpan)


# ================================================================ makhluk laut
def ayun_rantai(t, T, nama, n, amp, m=1, lag=0.8, tumbuh=1.35, sumbu=1, fase=0.0, tegak=0.0):
    """gelombang merambat di rantai tulang nama1..n"""
    o = {}
    for i in range(1, n + 1):
        a = np.zeros(3)
        a[sumbu] = amp * tumbuh ** (i - 1) * np.sin(TAU * m * t / T - lag * i + fase)
        a[0] += tegak
        o["%s%d" % (nama, i)] = a
    return o


def _denyut(n, t, k):
    """0..1: seberapa keras badan bergerak pada klip ini"""
    T = k["lama"]
    if k["ulang"]:
        return {"diam": 0.45, "jalan": 0.8, "lari": 1.25, "terjang": 1.5}[n]
    if n == "mati":
        return 1.0 - _naik(t, T * 0.35, T * 0.8)
    return 1.0


def lapis_ikan(ekor=3, umpan=0, amp=9.0, m_diam=1):
    """ekor berayun dan umpan berjuntai, berulang mulus pada klip berulang"""
    def f(n, t, k):
        T, w = k["lama"], _denyut(n, t, k)
        m = m_diam if n == "diam" else (1 if k["ulang"] else max(1, round(T * 1.1)))
        o = ayun_rantai(t, T, "ekor", ekor, amp * w, m) if ekor else {}
        if n == "mati":
            for i in range(1, ekor + 1):
                o["ekor%d" % i] = o["ekor%d" % i] + np.array([0, 9.0 * i * _naik(t, T * 0.5, T), 0])
        if umpan:
            u = ayun_rantai(t, T, "umpan", umpan, 5 * w, m * (1 if n == "diam" else 2), 0.7, 1.4, 0)
            v = ayun_rantai(t, T, "umpan", umpan, 6 * w, m, 0.6, 1.3, 2, 1.0)
            o = jumlah(o, u, v)
            if k["kena"]:
                a, b, c = _naik(t, 0, k["kena"] * 0.7), _naik(t, k["kena"] * 0.8, k["kena"] * 1.1), 1 - _naik(t, k["kena"] * 1.5, T)
                o = jumlah(o, {"umpan1": (22 * a * (1 - b) * c - 14 * b * c, 0, 0), "umpan2": (16 * a * (1 - b) * c - 22 * b * c, 0, 0)})
            if n == "mati":
                a = _naik(t, T * 0.4, T * 0.7)
                o = jumlah(o, {"umpan1": (-10 * a, 0, 14 * a), "umpan2": (-20 * a, 0, 10 * a)})
        return o
    return f


def jinjit(**k):
    """gaya langkah kaki jinjit"""
    d = _g(tumit=4, jinjit=32, angguk=3)
    d.update(k)
    return d


KLIP["awak_a"] = tempeli(dua_kaki(
    {"gp": (0, -0.03, 0), "tL": (0, 0, 0.02, 4, 0), "tR": (0, 0, -0.03, -6, 0), "rahang": (9, 0, 0), **dua("lengan", (12, 0, 6)), **dua("hasta", (18, 0, 0))},
    (jinjit(angkat=0.11, bob=0.020, tekuk=0.045, goyang=0.055, gulir=6, putar=7, condong=5, ayun=14, teleng=6), 1.25, 0.64, 0.8, {"rahang": (-3, 0, 0)}),
    (jinjit(lari=True, angkat=0.17, bob=0.034, tekuk=0.075, goyang=0.045, gulir=7, putar=10, condong=13, ayun=20, siku=16, teleng=7), 0.80, 0.50, 2.1, {"rahang": (-15, 0, 0), **dua("lengan", (26, 0, 12)), **dua("hasta", (26, 0, 0))}),
    _diam_awak(1, (6, 16, -10, 10)),
    {"serang": (rengkuh(0.42, 0.62, 1.35, 0.75, 0.30, -34), 0.62), "serang2": (cakar_atas(0.46, 0.68, 1.55, 0.7, 0.24), 0.68)}, k_teriak=0.6, rahang=-36, k_limbung=0.8),
    lapis_ikan(3, 3))


# ---------------------------------------------------------------- badan berkaki enam
FASE6 = (0.0, 0.5, 0.06, 0.5, 0.0, 0.56)


def alih(daftar, fg=1.0, fb=0.45, fl=1.0):
    """daftar kunci dua kaki -> badan berkaki enam: pinggul+perut -> badan, punggung -> dada; kaki tidak ikut"""
    o = []
    for t, p, *e in daftar:
        q = {}
        for k, a in p.items():
            a = np.asarray(a, float)
            if k == "gp":
                q["badan.g"] = q.get("badan.g", 0) + a * fg
            elif k == "pinggul":
                q["badan"] = q.get("badan", 0) + a * fb
            elif k == "perut":
                q["badan"] = q.get("badan", 0) + a * fb * 0.6
                q["dada"] = q.get("dada", 0) + a * 0.4
            elif k == "dada":
                q["dada"] = q.get("dada", 0) + a * 0.8
            elif k[:-1] == "lengan":
                q[k] = a * fl
            elif k in ("tL", "tR", "fkL", "fkR") or k[:-1] == "bahu":
                continue
            else:
                q[k] = a
        o.append((t, {k: tuple(np.ravel(a)) for k, a in q.items()}, *e))
    return o


def enam_kaki(D, jalan, lari, diam, pukul, lama_diam=4.0, k_teriak=0.7, rahang=-24, k_limbung=0.8, lama_limbung=0.95, mati=None, lama_mati=1.7, ulang=2, ekstra=None):
    """set klip berkaki enam. jalan/lari = (T, tapak d, laju, angkat, bob, pose tambahan); klip langkah = `ulang` siklus supaya badan berayun wajar"""
    def buat(rig):
        def lk(T, d, v, angkat, bob, tb):
            def f(t):
                o, fz = {}, TAU * t / T
                for i in range(6):
                    z, y, _ = telapak((t / T + FASE6[i]) % 1.0, d, v * d * T, angkat * (1.0, 0.8, 0.9)[i % 3], 0, 0)
                    o["s%d" % (i + 1)] = (0, y, z)
                f2 = TAU * t / (ulang * T)
                g = {"badan.g": (0.014 * np.sin(f2), bob * np.cos(2 * fz), 0), "badan": (1.6 * np.cos(2 * fz), 2.4 * np.sin(fz), 2.6 * np.cos(fz)), "dada": (-1.6 * np.cos(2 * fz - 0.6), 4 * np.sin(f2 - 0.3), 2.0 * np.sin(f2)),
                     "leher": (1.4 * np.cos(2 * fz - 1.0), -4 * np.sin(f2 - 0.6), 0), "kepala": (2 * np.cos(2 * fz - 1.4), -5 * np.sin(f2 - 0.9), 3 * np.sin(f2 - 0.5)),
                     "lenganR": (5 * np.sin(f2), 0, 3 * np.cos(fz)), "lenganL": (-5 * np.sin(f2), 0, -3 * np.cos(fz)), "hastaR": (5 * np.sin(f2 - 0.7), 0, 0), "hastaL": (-5 * np.sin(f2 - 0.7), 0, 0)}
                return jumlah(D, o, g, tb)
            return klip(ulang * T, f, True, laju=v)
        o = {"diam": klip(lama_diam, lambda t: jumlah(D, diam(t, lama_diam)), True), "jalan": lk(*jalan), "lari": lk(*lari)}
        for n, (kunci, kena) in pukul.items():
            o[n] = dari_kunci(D, kunci, kena)
        l = alih(limbung(k_limbung, lama_limbung), 0.7)
        o["limbung"] = dari_kunci(D, l, tambah=lambda t: {"s%d" % i: (0, 0.05 * np.sin(np.pi * np.clip((t - 0.04 * i) / 0.22, 0, 1)), 0) for i in (1, 4, 2)})
        kt, gt = teriak(k_teriak, rahang=rahang)
        o["teriak"] = dari_kunci(D, alih(kt, 0.8), tambah=gt)
        o["mati"] = dari_kunci(D, mati(rig), lantai="mati")
        if ekstra:
            o.update(ekstra(rig, o))
        return o
    return buat


def roboh(turun, miring=(-10, 14, 12), lama=1.7, dada=(-14, 6, 0), kepala=(-14, 16, 10), lengan=(-10, 12), maju=-0.06, tambah=None):
    """kaki lepas tenaga: badan jatuh di antara lutut yang terangkat, lalu tenang"""
    def f(rig):
        t = lama / 1.7
        akhir = {"dada": dada, "leher": (dada[0] * 0.5, 4, 0), "kepala": kepala, "rahang": (-16, 0, 0), "lenganR": (lengan[0], 0, lengan[1]), "lenganL": (lengan[0], 0, -lengan[1]), "hastaR": (-14, 0, 0), "hastaL": (-10, 0, 0),
                 "jepitR": (-20, 0, 0), "jepitL": (-24, 0, 0)}
        akhir.update(tambah or {})
        k = lambda p, a: {n: tuple(np.asarray(v, float) * a) for n, v in p.items()}
        return [(0, {}),
                (0.13 * t, {"badan.g": (0.02, 0.05, 0.10), "badan": (10, -8, -8), "dada": (14, -10, -6), "leher": (6, 0, 0), "kepala": (18, -8, -12), "rahang": (-26, 0, 0), "lenganR": (30, 0, 26), "lenganL": (44, 0, -22), "s1": (0, 0.12, 0), "s4": (0, 0.10, 0.02), "s2": (0, 0, 0)}, "out"),
                (0.42 * t, {"badan.g": (0.05, -turun * 0.30, 0.06), "badan": (4, 6, 14), "dada": (-6, 8, 8), "kepala": (-8, 10, 10), "s1": (0.04, 0, 0.05), "s4": (-0.02, 0, 0.06), "s2": (0, 0.07, 0)}, "io"),
                (0.58 * t, {"badan.g": (0.03, -turun * 0.38, 0.03), "badan": (2, 0, -6), "s2": (0.03, 0, 0.03)}, "io"),
                (0.86 * t, {"badan.g": (0.02, -turun, maju), "badan": miring, **k(akhir, 1.12)}, "in"),
                (0.98 * t, {"badan.g": (0.02, -turun * 0.93, maju), **k(akhir, 0.86)}, "out"),
                (1.12 * t, {"badan.g": (0.02, -turun, maju), "badan": tuple(1.05 * np.asarray(miring)), **k(akhir, 1.04)}, "in"),
                (lama, {**akhir, "badan": miring}, "io")]
    return f


def capit_kiri(d):
    return [(t, cermin(p), *e) for t, p, *e in d]


def _rapat(d, a, h, z, S="R", buka=-26):
    """capit membuka saat ancang, menjepit saat kena"""
    n = []
    for t, p, *e in d:
        q = dict(p)
        if abs(t - a) < 1e-6:
            q["jepit" + S] = (buka, 0, 0)
        if abs(t - h) < 1e-6:
            q["jepit" + S] = (14, 0, 0)
        if t == d[-1][0]:
            q["jepit" + S] = (0, 0, 0)
        n.append((t, q, *e))
    return n


def _diam_kepiting(t, T):
    s1, s2, s3 = sentak(t, T * 0.24, 0.10, T), sentak(t, T * 0.58, 0.08, T), sentak(t, T * 0.84, 0.08, T)
    n = np.sin(TAU * t / T * 2)
    return jumlah(desah(t, T, {"badan": (1.0, 1.6, 1.2), "dada": (1.2, 2.0, 1.2), "kepala": (2, 4, 2), "badan.g": (0.012, 0.008, 0.010), "lenganR": (4, 0, 2), "lenganL": (5, 0, 3), "hastaR": (4, 0, 0), "hastaL": (6, 0, 0), "tanganL": (5, 0, 5),
                               "tangkaiL": (6, 0, 7), "tangkaiR": (6, 0, 7), "sungutL": (9, 12, 7), "sungutR": (9, 12, 7), "ekor1": (3, 0, 0), "ekor2": (4, 0, 0)}, 61),
                  {"badan.g": (0, 0.006 * n, 0), "jepitR": (-9 * s2 - 5, 0, 0), "jepitL": (-24 * s1 - 18 * s3, 0, 0), "tangkaiL": (0, 0, 16 * s1), "tangkaiR": (-12 * s3, 0, -10 * s1), "s1": (0, 0.05 * abs(s2), 0), "s6": (0, 0.04 * abs(s1), 0), "hastaL": (18 * s3, 0, 0)})


def lapis_kepiting(n, t, k):
    T, w = k["lama"], _denyut(n, t, k)
    if n in ("diam",):
        return {}
    f = TAU * (1 if k["ulang"] else round(T * 2)) * t / T
    o = {"sungutL": (8 * w * np.sin(f), 10 * w * np.sin(f + 1), 0), "sungutR": (8 * w * np.sin(f + 2), 10 * w * np.sin(f + 0.4), 0), "tangkaiL": (4 * w * np.sin(f), 0, 5 * w * np.cos(f)), "tangkaiR": (4 * w * np.sin(f + 1), 0, 5 * w * np.cos(f + 1)),
         "ekor1": (5 * w * np.sin(f), 0, 0), "ekor2": (7 * w * np.sin(f - 0.8), 0, 0), "ekor3": (8 * w * np.sin(f - 1.6), 0, 0)}
    if n in ("jalan", "lari"):
        o["jepitL"] = (-10 - 8 * np.sin(f), 0, 0)
        o["jepitR"] = (-7 - 5 * np.sin(f + 1), 0, 0)
    if n == "teriak":
        a = _naik(t, 0.35, 0.6) * (1 - _naik(t, T - 0.5, T))
        o["jepitR"], o["jepitL"] = (-30 * a + 6 * a * np.sin(t * 50), 0, 0), (-34 * a + 8 * a * np.sin(t * 57), 0, 0)
    return o


D_KEPITING = {"badan.g": (0, -0.01, 0), "lenganR": (30, 0, 8), "hastaR": (46, 0, 0), "tanganR": (4, 0, 0), "lenganL": (34, 0, -8), "hastaL": (54, 0, 0), "tanganL": (6, 0, 0)}
_a = alih(cakar_atas(0.44, 0.66, 1.5, 0.9, 0.22), 1.0, 0.6, 0.80)
KLIP["awak_b"] = tempeli(enam_kaki(
    D_KEPITING, (0.95, 0.62, 0.8, 0.10, 0.008, {}), (0.50, 0.52, 2.1, 0.13, 0.014, {"badan": (-4, 0, 0), "lenganR": (12, 0, 6), "lenganL": (14, 0, -8)}),
    _diam_kepiting, {"serang": (_rapat(_a, 0.44, 0.66, 1.5), 0.66), "serang2": (_rapat(alih(rengkuh(0.42, 0.62, 1.4, 0.8, 0.26), 1.0, 0.6, 0.62), 0.42, 0.62, 1.4), 0.62)},
    mati=roboh(0.68, dada=(2, 6, 0)), lama_mati=1.6), lapis_kepiting)


def _diam_gurita(t, T):
    s1, s2 = sentak(t, T * 0.35, 0.18, T), sentak(t, T * 0.76, 0.15, T)
    n = np.sin(TAU * t / T * 2)
    return jumlah(desah(t, T, {"badan": (1.4, 2.0, 1.6), "dada": (1.6, 2.6, 1.6), "kepala": (3, 6, 4), "badan.g": (0.016, 0.012, 0.012), "lenganR": (6, 0, 4), "lenganL": (6, 0, 4), "hastaR": (8, 0, 4), "hastaL": (8, 0, 4), "tanganR": (10, 0, 6), "tanganL": (10, 0, 6)}, 71),
                  {"kepala": (3 * s1, 18 * s1 - 14 * s2, 12 * s1 - 9 * s2), "mantel": (5 * n, 0, 0), "badan.g": (0, 0.008 * n, 0), "s4": (0.02 * s1, 0.05 * abs(s1), -0.03 * s1), "s2": (0, 0.04 * abs(s2), 0)})


def lapis_gurita(n, t, k):
    """tentakel wajah menggeliat sendiri-sendiri; membuka lebar memperlihatkan paruh saat menyerang dan menjerit"""
    T, w = k["lama"], _denyut(n, t, k)
    m = 1 if k["ulang"] and n != "diam" else (2 if n == "diam" else max(1, round(T * 1.2)))
    f = TAU * m * t / T
    o, bk = {}, 0.0
    if k["kena"]:
        bk = _naik(t, 0, k["kena"] * 0.75) * (1 - _naik(t, k["kena"] * 1.02, k["kena"] * 1.25)) - 0.35 * _naik(t, k["kena"] * 1.02, k["kena"] * 1.25) * (1 - _naik(t, k["kena"] * 1.7, T))
    elif n == "teriak":
        bk = 1.25 * _naik(t, 0.35, 0.60) * (1 - _naik(t, T - 0.55, T))
    elif n == "lari":
        bk = 0.35
    for g in range(4):
        x = (-1, -1, 1, 1)[g]
        atas = g in (0, 3)
        a, b = (0.6 + 0.4 * w) * np.sin(f + g * 1.9), (0.6 + 0.4 * w) * np.cos(f + g * 2.7)
        o["sulur%d_1" % (g + 1)] = np.array([8 * a + (10 if atas else 42) * bk, 5 * b - x * 14 * bk, 7 * b + x * (26 if atas else 14) * bk])
        o["sulur%d_2" % (g + 1)] = np.array([14 * np.sin(f + g * 1.9 - 0.9) + 34 * bk, 0, 14 * np.cos(f + g * 2.7 - 0.9) + x * 16 * bk])
    if n != "diam":
        o["mantel"] = np.array([9 * w * np.sin(f - 0.8), 0, 6 * w * np.sin(f * 1.0 + 1.0)])
    for S, x in (("L", -1), ("R", 1)):
        o["tangan" + S] = np.array([10 * w * np.sin(f + x), 0, 7 * w * np.cos(f + x)])
        o["jari1" + S] = np.array([20 * w * np.sin(f + x - 0.9), 0, 10 * w * np.cos(f + x - 0.9)])
    if n == "mati":
        a = _naik(t, T * 0.4, T * 0.75)
        o["mantel"] = o["mantel"] * (1 - a) + np.array([-34 * a, 0, 30 * a])
    return o


_lp = {}
for _i in range(1, 7):
    _x = -1 if _i < 4 else 1
    _lp["kaki%d" % _i] = ((12, 0, -12)[(_i - 1) % 3] * -1, 0, _x * 34)
    _lp["betis%d" % _i] = ((26, 0, -26)[(_i - 1) % 3], 0, _x * 58)


def _mati_gurita(rig):
    d = roboh(0.76, (-6, 14, 8), 1.8, (-20, 8, 6), (-34, 24, 18), (10, 40), -0.10)(rig)
    d[4] = (d[4][0], {**d[4][1], "sfk": (0,)}, d[4][2])
    d[5] = (d[5][0], {**d[5][1], "sfk": (0.6,), **{k: tuple(0.6 * q for q in a) for k, a in _lp.items()}}, d[5][2])
    d[7] = (d[7][0], {**d[7][1], "sfk": (1,), **_lp}, d[7][2])
    return d


D_GURITA = {"badan.g": (0, -0.015, 0), "lenganR": (26, 0, 10), "hastaR": (24, 0, 0), "tanganR": (10, 0, 0), "lenganL": (18, 0, -12), "hastaL": (30, 0, 0), "tanganL": (12, 0, 0)}
KLIP["awak_c"] = tempeli(enam_kaki(
    D_GURITA, (1.05, 0.62, 0.8, 0.13, 0.016, {"badan.g": (0, -0.025, 0)}), (0.52, 0.50, 2.1, 0.16, 0.026, {"badan.g": (0, -0.055, 0), "badan": (-8, 0, 0), "dada": (-8, 0, 0), "kepala": (10, 0, 0), "lenganR": (30, 0, 8), "lenganL": (34, 0, -8), "hastaR": (-6, 0, 0)}),
    _diam_gurita, {"serang": (alih(cakar_atas(0.42, 0.62, 1.3, 1.0, 0.26), 1.0, 0.7, 0.85), 0.62), "serang2": (alih(rengkuh(0.44, 0.66, 1.5, 1.0, 0.32), 1.0, 0.7, 0.8), 0.66)},
    k_teriak=0.8, mati=_mati_gurita, lama_mati=1.8), lapis_gurita)


# ---------------------------------------------------------------- pemburu (ikan viper)
def lapis_viper(n, t, k):
    T, w = k["lama"], _denyut(n, t, k)
    o = lapis_ikan(4, 0, 10.0)(n, t, k)
    m = 1 if k["ulang"] else max(1, round(T * 1.2))
    o = jumlah(o, ayun_rantai(t, T, "layar", 2, 5 * w, m, 0.8, 1.6, 0), ayun_rantai(t, T, "layar", 2, 4 * w, m, 0.8, 1.6, 2, 1.2))
    o["janggut"] = np.array([14 * w * np.sin(TAU * m * t / T), 0, 9 * w * np.cos(TAU * m * t / T)])
    if n == "lari":
        o["layar1"] = o["layar1"] + np.array([-16, 0, 0])
    return o


KLIP["pemburu"] = tempeli(dua_kaki(
    {"gp": (0, -0.04, 0), "perut": (-4, 0, 0), "dada": (-5, 0, 0), "leher": (5, 0, 0), "kepala": (4, 0, 0), "rahang": (10, 0, 0), **dua("lengan", (12, 0, 4)), **dua("hasta", (22, 0, 0))},
    (_g(angkat=0.20, bob=0.03, tekuk=0.075, goyang=0.03, gulir=3, putar=9, condong=12, ayun=16, siku=14, tumit=4, jinjit=34, teleng=6, angguk=5), 1.05, 0.60, 1.8, {}),
    (_g(lari=True, angkat=0.30, bob=0.05, tekuk=0.13, goyang=0.02, gulir=4, putar=12, condong=34, ayun=30, siku=22, tumit=2, jinjit=40, teleng=4, angguk=6, ayun_punggung=5), 0.72, 0.44, 3.5,
     {**dua("lengan", (20, 0, 12)), **dua("hasta", (40, 0, 0)), "rahang": (-14, 0, 0)}),
    _diam_pemburu,
    {"serang": (cakar_atas(0.46, 0.66, 1.5, 1.05, 0.34, 1.5), 0.66), "serang2": (rengkuh(0.44, 0.64, 1.45, 1.0, 0.36, -30), 0.64)},
    lama_diam=4.4, k_limbung=1.1, lama_limbung=1.0, k_teriak=1.05, rahang=-34, lama_mati=1.9), lapis_viper)


# ---------------------------------------------------------------- selam berat (umang-umang di lonceng selam)
def _diam_lonceng(t, T):
    o = dict(_diam_kepiting(t, T))
    n = np.sin(TAU * t / T * 2)
    return jumlah({a: v * (0.55 if a in ("badan", "dada", "badan.g") else 1.0) for a, v in o.items()}, {"badan.g": (0, 0.010 * n, 0)})


def lapis_lonceng(n, t, k):
    o = dict(lapis_kepiting(n, t, k))
    g = lapis_gurita(n, t, k)
    o.update({a: v for a, v in g.items() if a.startswith("sulur")})
    return o


D_LONCENG = {"badan.g": (0, -0.012, 0), "lenganR": (32, 0, 8), "hastaR": (44, 0, 0), "tanganR": (4, 0, 0), "lenganL": (32, 0, -8), "hastaL": (48, 0, 0), "tanganL": (6, 0, 0)}
KLIP["selam_berat"] = tempeli(enam_kaki(
    D_LONCENG, (1.30, 0.66, 0.7, 0.10, 0.014, {}), (0.72, 0.56, 1.6, 0.13, 0.022, {"badan": (-3, 0, 0), "lenganR": (12, 0, 5), "lenganL": (14, 0, -6)}),
    _diam_lonceng, {"serang": (_rapat(alih(cakar_atas(0.60, 0.88, 1.9, 0.75, 0.24), 1.0, 0.5, 0.78), 0.60, 0.88, 1.9), 0.88),
                    "serang2": (_rapat(_rapat(alih(hantam_dua(0.58, 0.84, 1.8, 0.7, 0.24, 0.16, 118), 1.0, 0.5, 1.0), 0.58, 0.84, 1.8), 0.58, 0.84, 1.8, "L"), 0.84)},
    lama_diam=4.6, k_teriak=0.45, k_limbung=0.5, lama_limbung=1.1, mati=roboh(0.98, (-12, 14, 72), 2.1, (-4, 3, 8), (-10, 10, 8)), lama_mati=2.1), lapis_lonceng)


# ---------------------------------------------------------------- perayap (udang mantis)
D_MANTIS = {"badan.g": (0, -0.01, 0)}


def _diam_mantis(t, T):
    s1, s2, s3 = sentak(t, T * 0.24, 0.12, T), sentak(t, T * 0.58, 0.09, T), sentak(t, T * 0.82, 0.14, T)
    n = np.sin(TAU * t / T * 3)
    return jumlah(desah(t, T, {"badan": (1.2, 1.8, 1.4), "dada": (1.8, 2.6, 1.4), "kepala": (3, 8, 4), "badan.g": (0.012, 0.010, 0.010), "lenganR": (5, 0, 2), "lenganL": (5, 0, 2), "hastaR": (6, 0, 0), "hastaL": (6, 0, 0), "tanganR": (7, 0, 0), "tanganL": (7, 0, 0)}, 41),
                  {"badan.g": (0, 0.008 * n, 0), "rahang": (-12 * s2 - 4 - 3 * n, 0, 0), "tangkaiL": (0, 14 * s1, 18 * s1 - 8 * s3), "tangkaiR": (0, -12 * s3, -16 * s2 + 6 * s1), "kepala": (0, -12 * s1 + 10 * s2, 8 * s3),
                   "lenganR": (-10 * s3, 0, 0), "hastaR": (16 * s3, 0, 0), "s1": (0, 0.05 * abs(s2), 0), "s6": (0, 0.04 * abs(s1), 0)})


def lapis_mantis(n, t, k):
    """antena, mata bertangkai, kipas ekor, dan kaki rahang tidak pernah diam"""
    T, w = k["lama"], _denyut(n, t, k)
    f = TAU * (1 if k["ulang"] else max(1, round(T * 2))) * t / T
    o = {"sungutL": (9 * w * np.sin(f), 10 * w * np.sin(f + 1), 5 * w * np.cos(f)), "sungutR": (9 * w * np.sin(f + 2), 10 * w * np.sin(f + 0.4), 5 * w * np.cos(f + 2)),
         "tangkaiL": (4 * w * np.sin(f), 0, 5 * w * np.cos(f)), "tangkaiR": (4 * w * np.sin(f + 1), 0, 5 * w * np.cos(f + 1)),
         "ekor1": (3 * w * np.sin(f), 0, 0), "ekor2": (5 * w * np.sin(f - 0.8), 0, 0), "ekor3": (7 * w * np.sin(f - 1.6), 0, 0), "ekor4": (9 * w * np.sin(f - 2.4), 0, 0)}
    if n in ("jalan", "lari", "terjang"):
        o["rahang"] = (-7 - 5 * np.sin(2 * f), 0, 0)
    if n == "teriak":
        a = _naik(t, 0.35, 0.6) * (1 - _naik(t, T - 0.5, T))
        o["sungutL"], o["sungutR"] = (-24 * a + 8 * a * np.sin(t * 50), 0, -14 * a), (-24 * a + 8 * a * np.sin(t * 57), 0, 14 * a)
        o["tangkaiL"], o["tangkaiR"] = (0, 0, 20 * a), (0, 0, -20 * a)
    return o


def _pose_lengan(bahu, siku, tangan, z=0, S="LR"):
    o = {}
    for s_, x in (("L", -1), ("R", 1)):
        if s_ in S:
            o["lengan" + s_], o["hasta" + s_], o["tangan" + s_] = (bahu, 0, x * z), (siku, 0, 0), (tangan, 0, 0)
    return o


def _tinju_mantis():
    """dua gada ditarik ke dada lalu dilecutkan bersamaan"""
    return [(0, {}),
            (0.34, {"badan.g": (0, -0.03, 0.09), "badan": (6, 0, 0), "dada": (10, 0, 0), "kepala": (-6, 0, 0), "rahang": (-10, 0, 0), **_pose_lengan(-24, 20, -18, 14)}, "io"),
            (0.50, {"badan.g": (0, -0.03, 0.10), "dada": (12, 0, 0), **_pose_lengan(-28, 24, -20, 15)}, "io"),
            (0.64, {"badan.g": (0, -0.07, -0.20), "badan": (-10, 0, 0), "dada": (-16, 0, 0), "kepala": (12, 0, 0), "rahang": (-28, 0, 0), **_pose_lengan(52, -40, 66, -6)}, "in"),
            (0.82, {"badan.g": (0, -0.07, -0.18), "badan": (-9, 0, 0), "dada": (-14, 0, 0), "kepala": (12, 0, 0), "rahang": (-20, 0, 0), **_pose_lengan(46, -32, 56, -4)}, "out"),
            (1.30, {}, "io")]


def _jab_mantis():
    """pukulan beruntun: kanan lalu kiri"""
    return [(0, {}),
            (0.34, {"badan.g": (0, -0.02, 0.07), "dada": (6, -16, 0), "kepala": (0, 12, 0), "rahang": (-12, 0, 0), **_pose_lengan(-26, 22, -18, 14, "R")}, "io"),
            (0.46, {"badan.g": (0, -0.02, 0.08), "dada": (7, -18, 0), "kepala": (0, 14, 0), **_pose_lengan(-30, 26, -22, 14, "R")}, "io"),
            (0.58, {"badan.g": (0, -0.05, -0.18), "dada": (-10, 18, 0), "kepala": (8, -12, 0), "rahang": (-24, 0, 0), **_pose_lengan(54, -42, 70, -8, "R"), **_pose_lengan(-22, 18, -14, 12, "L")}, "in"),
            (0.82, {"badan.g": (0, -0.05, -0.17), "dada": (-10, -16, 0), "kepala": (8, 12, 0), "rahang": (-24, 0, 0), **_pose_lengan(-8, 6, -6, 6, "R"), **_pose_lengan(54, -42, 70, -8, "L")}, "in"),
            (1.32, {}, "io")]


def _ekstra_mantis(rig, o):
    a = [(0, {}),
         (0.16, {"badan.g": (0, 0.03, 0), "dada": (10, 0, 0), "kepala": (-10, 0, 0), **_pose_lengan(-10, 8, -8, 20)}, "out"),
         (0.44, {"badan.g": (0, -0.20, 0.14), "badan": (6, 0, 0), "dada": (-24, 0, 0), "leher": (10, 0, 0), "kepala": (18, 0, 0), "rahang": (-20, 0, 0), **_pose_lengan(-30, 30, -24, 24), "ekor2": (16, 0, 0), "ekor3": (20, 0, 0)}, "io"),
         (0.60, {"badan.g": (0, -0.22, 0.16), "dada": (-28, 0, 0), "kepala": (22, 0, 0), **_pose_lengan(-32, 32, -26, 25)}, "io")]

    def g(t):
        w = _naik(t, 0.3, 0.5)
        return {"dada": (1.4 * w * np.sin(t * 92), 0, 0), "rahang": (5 * w * np.sin(t * 70), 0, 0)}
    T = 0.5

    def tj(t):
        u = {}
        for i in range(6):
            z, y, _ = telapak((t / T * 2 + FASE6[i]) % 1.0, 0.4, 0.55, 0.14, 0, 0)
            u["s%d" % (i + 1)] = (0, y, z)
        c, s_ = np.cos(TAU * t / T), np.sin(TAU * t / T)
        return jumlah(D_MANTIS, u, {"badan.g": (0, -0.10 + 0.015 * np.cos(TAU * t / T * 2), -0.06), "badan": (-6, 2 * s_, 2 * c), "dada": (-26 + 2 * c, -3 * s_, 0), "leher": (8, 0, 0), "kepala": (18, 3 * s_, 0), "rahang": (-28, 0, 0),
                                    "ekor1": (6, 0, 0), "ekor2": (8 + 5 * s_, 0, 0), "ekor3": (10 + 6 * c, 0, 0)}, _pose_lengan(42 + 6 * s_, -30, 44, 6))
    return {"ancang": tahan(D_MANTIS, a, getar=g), "terjang": klip(T, tj, True, laju=7.5)}


KLIP["perayap"] = tempeli(enam_kaki(
    D_MANTIS, (0.55, 0.56, 1.8, 0.11, 0.012, {"lenganR": (0, 0, 0)}), (0.36, 0.44, 4.2, 0.15, 0.022, {"badan": (-5, 0, 0), "dada": (-14, 0, 0), "kepala": (12, 0, 0), "rahang": (-10, 0, 0), **_pose_lengan(14, -8, 12, 8)}),
    _diam_mantis, {"serang": (_tinju_mantis(), 0.64), "serang2": (_jab_mantis(), 0.58)}, lama_diam=4.2,
    mati=roboh(0.55, miring=(-12, 12, 14), dada=(-46, 8, 6), kepala=(-20, 18, 14), tambah={"sungutL": (-30, 0, -20), "sungutR": (-30, 0, 20), "ekor2": (-8, 0, 0)}), lama_mati=1.9, ekstra=_ekstra_mantis), lapis_mantis)


def _redam(buat, tulang, f_):
    """perkecil putaran satu tulang di semua klip (mulut cincin lamprey tidak boleh membelah)"""
    def g(rig):
        o = buat(rig)
        for k in o.values():
            def baru(t, f0=k["f"]):
                p = dict(f0(t))
                if tulang in p:
                    p[tulang] = tuple(v * f_ for v in p[tulang])
                return p
            k["f"] = baru
        return o
    return g


KLIP["pendengar"] = _redam(KLIP["pendengar"], "rahang", 0.3)


def _rebah(buat, tambah, mulai=0.30, selesai=0.65):
    """tambahan pose di akhir klip mati (ekor dan punggung ikut rebah, tidak mencuat)"""
    def g(rig):
        o = buat(rig)
        k = o["mati"]

        def baru(t, f0=k["f"], T=k["lama"]):
            return jumlah(f0(t), {n: np.asarray(v, float) * _naik(t, T * mulai, T * selesai) for n, v in tambah.items()})
        k["f"] = baru
        return o
    return g


KLIP["awak_a"] = _rebah(KLIP["awak_a"], {"ekor1": (42, 0, 0), "ekor2": (24, 0, 0), "ekor3": (12, 0, 0)})
KLIP["pemburu"] = _rebah(KLIP["pemburu"], {"ekor1": (42, 0, 0), "ekor2": (22, 0, 0), "ekor3": (12, 0, 0), "ekor4": (8, 0, 0)})
KLIP["penghantam"] = _rebah(KLIP["penghantam"], {"ekor1": (14, 0, 0), "ekor2": (10, 0, 0), "ekor3": (8, 0, 0), "ekor4": (4, 0, 0)})
