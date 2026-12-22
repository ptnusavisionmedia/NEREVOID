"""Rancangan ulang dari bentuk benda nyata (tidak mengikuti bentuk lama): dek A."""
import math
from mathutils import Vector

M = {}


def modul(f):
    M[f.__name__] = f
    return f


def meter(m, x, y, z, R, sudut=-30, label="", bingkai="baja:kuningan"):
    """alat ukur jarum bundar menghadap +Z"""
    m.profil(bingkai, (x, y, z), [(R, 0.0), (R * 1.02, R * 0.3), (R * 0.95, R * 0.42), (R * 0.86, R * 0.4), (R * 0.84, R * 0.22)], 56, "z", False)
    m.silinder("kertas", (x, y, z + R * 0.16), R * 0.86, R * 0.06, "z", 0)
    for k in range(13):
        a = math.radians(-120 + k * 20)
        m.kotak("tinta", (x + math.sin(a) * R * 0.66, y + math.cos(a) * R * 0.66, z + R * 0.2), (R * 0.028, R * (0.17 if k % 3 == 0 else 0.09), R * 0.01), 0, (0, 0, -math.degrees(a)))
    with m.grup((x, y, z + R * 0.26), (0, 0, sudut)):
        m.prisma("tinta:merah", [(-R * 0.035, -R * 0.14), (R * 0.035, -R * 0.14), (R * 0.006, R * 0.66), (-R * 0.006, R * 0.66)], R * 0.02, "z", (0, 0, 0), 0)
    m.silinder("baja:gelap", (x, y, z + R * 0.29), R * 0.09, R * 0.06, "z", R * 0.02, 20)
    m.silinder("kaca", (x, y, z + R * 0.36), R * 0.85, R * 0.02, "z", 0)
    if label:
        m.teks("tinta", label, (x, y - R * 0.38, z + R * 0.215), R * 0.2)


@modul
def bunk_stool(m):
    # bangku mesinis: alas besi cor tiga kaki melengkung, ulir pengatur tinggi, dudukan traktor cekung
    for i in range(3):
        a = i * math.tau / 3 + math.pi / 2
        c, s = math.cos(a), math.sin(a)
        m.pipa("baja:gelap", [(c * 0.045, 0.17, s * 0.045), (c * 0.11, 0.15, s * 0.11), (c * 0.2, 0.022, s * 0.2)], 0.021, 0.09)
        m.profil("karet", (c * 0.203, 0, s * 0.203), [(0.026, 0.0), (0.03, 0.008), (0.024, 0.028)], 32)
    m.profil("baja:gelap", (0, 0, 0), [(0.05, 0.115), (0.062, 0.135), (0.058, 0.2), (0.04, 0.225), (0.036, 0.29), (0.048, 0.3), (0.048, 0.315)], 40)
    m.silinder("baja", (0, 0.37, 0), 0.021, 0.17, "y", 0.002)
    for k in range(17):
        m.torus("baja:tua", (0, 0.308 + k * 0.0075, 0), 0.0225, 0.0028, 32, 8)
    with m.grup((0, 0.335, 0)):     # mur roda pengunci
        m.torus("cat:hitam", (0, 0, 0), 0.075, 0.008, 40, 10)
        for i in range(3):
            a = i * math.tau / 3
            m.pipa("cat:hitam", [(0, 0, 0), (math.cos(a) * 0.075, 0, math.sin(a) * 0.075)], 0.006)
    m.silinder("baja:gelap", (0, 0.442, 0), 0.075, 0.024, "y", 0.004)
    seat = m.profil("kayu:muda", (0, 0, 0), [(0.004, 0.452), (0.1, 0.453), (0.16, 0.462), (0.196, 0.477), (0.215, 0.479), (0.22, 0.468), (0.212, 0.452), (0.18, 0.444), (0.07, 0.444)], 72)


@modul
def diving_suit(m):
    # baju selam Mark V di rak gantung: helm tembaga, brail kuningan + mur kupu-kupu, kanvas longgar,
    # sabuk timah bertali bahu, sepatu timah
    Y = "kanvas"
    # rak kayu penyangga di belakang
    for x in (-0.19, 0.19):
        m.kotak("kayu:tua", (x, 0.76, -0.27), (0.07, 1.5, 0.06), 0.008)
        m.kotak("kayu:tua", (x, 0.025, -0.11), (0.08, 0.05, 0.42), 0.01)
    for y in (0.45, 1.34):
        m.kotak("kayu:tua", (0, y, -0.27), (0.45, 0.07, 0.04), 0.006)
    m.kerut(m.profil(Y, (0, 0, 0), [(0.17, 0.76), (0.215, 0.84), (0.2, 0.93), (0.175, 1.0), (0.185, 1.08), (0.235, 1.18), (0.255, 1.3), (0.25, 1.4), (0.19, 1.48)], 48), 0.022, 9, 3)
    for s in (-1, 1):
        kaki = [(0.075, 0.15), (0.1, 0.2), (0.092, 0.27), (0.108, 0.36), (0.094, 0.45), (0.108, 0.52), (0.098, 0.6), (0.118, 0.72), (0.122, 0.84), (0.09, 0.95)]
        m.kerut(m.profil(Y, (s * 0.115, 0, 0), kaki, 40), 0.02, 12, 3)
        m.kotak("kanvas:hijau", (s * 0.115, 0.5, 0.098), (0.11, 0.15, 0.022), 0.01)       # penambal lutut
        for dx, dy in ((-0.045, 0.06), (0.045, 0.06), (-0.045, -0.06), (0.045, -0.06)):
            m.baut("baja:tua", (s * 0.115 + dx, 0.5 + dy, 0.111), 0.006, "z", False)
        lengan = [(s * 0.2, 1.42, 0.0), (s * 0.32, 1.3, 0.0), (s * 0.385, 1.1, 0.0), (s * 0.395, 0.95, 0.04), (s * 0.385, 0.86, 0.06)]
        m.pipa(Y, lengan, 0.072, 0.1)
        for p, R, miring in (((s * 0.355, 1.2, 0), 0.075, -20), ((s * 0.385, 1.1, 0), 0.073, -10), ((s * 0.392, 1.02, 0.018), 0.07, -3)):
            m.torus(Y, p, R, 0.017, 40, 12, "y", (0, 0, s * miring))
        m.profil("karet", (s * 0.385, 0, 0.062), [(0.048, 0.9), (0.052, 0.875), (0.046, 0.84), (0.05, 0.8), (0.047, 0.765)], 32)
        m.torus("baja:kuningan", (s * 0.385, 0.862, 0.062), 0.051, 0.008, 40, 10)
        for k in range(4):
            z = 0.032 + k * 0.022
            m.pipa("karet", [(s * 0.385, 0.775, z), (s * 0.39, 0.72, z + 0.008), (s * 0.375, 0.69, z + 0.014)], 0.012, 0.03)
        m.pipa("karet", [(s * 0.365, 0.8, 0.095), (s * 0.34, 0.76, 0.115), (s * 0.338, 0.73, 0.118)], 0.014, 0.02)
        x = s * 0.125      # sepatu timah
        m.kotak("baja:timah", (x, 0.026, 0.045), (0.185, 0.052, 0.34), 0.016)
        m.kotak("kayu:tua", (x, 0.063, 0.045), (0.175, 0.022, 0.325), 0.008)
        m.kotak("kulit", (x, 0.125, 0.015), (0.155, 0.11, 0.25), 0.05, seg=6)
        m.kotak("baja:kuningan", (x, 0.11, 0.165), (0.165, 0.076, 0.085), 0.034, seg=6)
        m.profil("kulit", (x, 0, -0.04), [(0.078, 0.15), (0.074, 0.2), (0.084, 0.235)], 32)
        for k in range(4):
            z = -0.035 + k * 0.038
            m.pipa("kanvas", [(x - 0.079, 0.13, z), (x - 0.06, 0.186, z), (x, 0.192, z + 0.012), (x + 0.06, 0.186, z), (x + 0.079, 0.13, z)], 0.0055, 0.03)
        for k in range(6):
            m.baut("baja:kuningan", (x - 0.075 + k * 0.03, 0.028, 0.217), 0.006, "z", False)
    # korset & sabuk timah dengan tali bahu
    m.torus("kulit", (0, 0.985, 0), 0.19, 0.024, 72, 14)
    for a in (-1.15, -0.55, 0.55, 1.15, 2.25, 3.14, 4.03):
        with m.grup((math.sin(a) * 0.224, 0.925, math.cos(a) * 0.224), (0, math.degrees(a), 0)):
            m.kotak("baja:timah", (0, 0, 0), (0.1, 0.125, 0.052), 0.012)
            m.teks("tinta:putih", "12", (0, -0.015, 0.0268), 0.032)
            m.kotak("kulit", (0, 0.064, 0.0), (0.04, 0.035, 0.062), 0.006)
    for s in (-1, 1):
        m.pipa("kulit", [(s * 0.13, 0.99, 0.15), (s * 0.085, 1.2, 0.262), (s * 0.11, 1.42, 0.232), (s * 0.13, 1.56, 0.08), (s * 0.12, 1.56, -0.08)], 0.016, 0.08)
        m.kotak("baja:kuningan", (s * 0.088, 1.17, 0.268), (0.05, 0.04, 0.016), 0.004)
    m.pipa("kulit", [(0, 0.99, 0.195), (0, 0.84, 0.215), (0, 0.76, 0.12)], 0.02, 0.06)
    # pelat dada dengan empat brail dan mur kupu-kupu
    m.profil("baja:tembaga", (0, 0, 0), [(0.262, 1.385), (0.266, 1.41), (0.248, 1.48), (0.21, 1.545), (0.16, 1.59), (0.14, 1.605), (0.138, 1.63)], 96)
    for i in range(4):
        a0 = i * math.tau / 4 + 0.08
        pts = [(math.cos(a0 + k * 0.175) * 0.27, 1.418, math.sin(a0 + k * 0.175) * 0.27) for k in range(9)]
        m.pipa("baja:kuningan", pts, 0.012)
    for i in range(12):
        a = i * math.tau / 12 + 0.26
        p = Vector((math.cos(a) * 0.272, 1.442, math.sin(a) * 0.272))
        m.silinder("baja:kuningan", p, 0.011, 0.028, "y", 0.002, 6)
        with m.grup(p + Vector((0, 0.018, 0)), (0, -math.degrees(a), 0)):
            for k in (-1, 1):
                m.prisma("baja:kuningan", [(0, -0.004), (k * 0.026, 0.006), (k * 0.024, 0.02), (0, 0.006)], 0.007, "z", (0, 0, 0), 0.0015)
    # helm
    m.torus("baja:kuningan", (0, 1.63, 0), 0.145, 0.022, 80, 16)
    m.torus("baja:kuningan", (0, 1.655, 0), 0.14, 0.012, 80, 12)
    m.bola("baja:tembaga", (0, 1.8, 0), 0.178, 0.18, 0.178, 80, 56)
    m.silinder("baja:kuningan", (0, 1.785, 0.163), 0.108, 0.05, "z", 0.008, 72)
    m.torus("baja:kuningan", (0, 1.785, 0.19), 0.095, 0.014, 72, 14, "z")
    m.silinder("kaca:kotor", (0, 1.785, 0.19), 0.082, 0.008, "z", 0.002)
    for x in (-0.03, 0.03):
        m.pipa("baja:kuningan", [(x, 1.695, 0.195), (x, 1.715, 0.216), (x, 1.855, 0.216), (x, 1.875, 0.195)], 0.006, 0.016)
    m.pipa("baja:kuningan", [(-0.09, 1.785, 0.198), (-0.06, 1.785, 0.217), (0.06, 1.785, 0.217), (0.09, 1.785, 0.198)], 0.006, 0.016)
    for i in range(8):
        a = i * math.tau / 8 + 0.39
        m.baut("baja:kuningan", (math.cos(a) * 0.095, 1.785 + math.sin(a) * 0.095, 0.204), 0.0075, "z", False)
    for s in (-1, 1):
        m.silinder("baja:kuningan", (s * 0.168, 1.81, 0.028), 0.066, 0.04, "x", 0.007, 56)
        m.silinder("kaca:kotor", (s * 0.19, 1.81, 0.028), 0.048, 0.006, "x", 0.002)
        for d in (-0.022, 0.022):
            m.pipa("baja:kuningan", [(s * 0.198, 1.81 + d, -0.026), (s * 0.208, 1.81 + d, 0.028), (s * 0.198, 1.81 + d, 0.082)], 0.004, 0.02)
            m.pipa("baja:kuningan", [(s * 0.198, 1.758, 0.028 + d), (s * 0.208, 1.81, 0.028 + d), (s * 0.198, 1.862, 0.028 + d)], 0.004, 0.02)
    m.silinder("baja:kuningan", (0, 1.935, 0.085), 0.045, 0.028, "y", 0.005, 48)      # jendela atas
    m.silinder("kaca:kotor", (0, 1.952, 0.085), 0.03, 0.006, "y", 0.002)
    for x, y in ((0.07, 1.88), (-0.09, 1.72)):      # katup udara
        m.silinder("baja:kuningan", (x, y, -0.165), 0.03, 0.06, "z", 0.005, 8)
    m.pipa("karet", [(0.07, 1.88, -0.195), (0.09, 1.9, -0.31), (0.3, 1.6, -0.32), (0.33, 1.0, -0.3), (0.2, 0.12, -0.33), (-0.06, 0.04, -0.33)], 0.024, 0.16)
    m.pipa("kanvas", [(-0.09, 1.72, -0.195), (-0.18, 1.6, -0.3), (-0.3, 1.2, -0.24), (-0.22, 0.98, -0.14)], 0.009, 0.14)
    for k, y in ((0, 0.62), (1, 0.55), (2, 0.48)):
        m.torus("karet", (-0.25, y, -0.29), 0.085, 0.015, 48, 12, "z")


@modul
def cabinet_power(m):
    # panel distribusi tegangan rendah: rumah baja, baris meter analog, deret MCB di balik jendela,
    # sakelar pisau berkap, rak kabel di atas, pintu bawah bersekrup
    m.kotak("cat:muda", (0, 1.04, -0.02), (0.98, 1.98, 0.44), 0.012)
    m.kotak("cat:gelap", (0, 0.04, -0.01), (1.0, 0.08, 0.48), 0.008)
    m.kotak("cat:gelap", (0, 2.05, -0.01), (1.0, 0.05, 0.48), 0.008)
    # bagian atas: tiga meter
    m.kotak("cat:muda", (0, 1.78, 0.205), (0.92, 0.42, 0.02), 0.006)
    for x, lb in ((-0.29, "kV"), (0.0, "A"), (0.29, "Hz")):
        m.kotak("cat:hitam", (x, 1.81, 0.221), (0.22, 0.22, 0.012), 0.008)
        meter(m, x, 1.81, 0.226, 0.092, m.rng.uniform(-60, 40), lb, "cat:hitam")
    for i, c in enumerate(("r", "a", "g")):
        x = -0.09 + i * 0.09
        m.torus("baja:krom", (x, 1.615, 0.217), 0.022, 0.006, 32, 8, "z")
        m.bola("led:" + c, (x, 1.615, 0.216), 0.017, 0.017, 0.014, 24, 12)
    for x, t in ((-0.09, "R"), (0.0, "S"), (0.09, "T")):
        m.teks("tinta", t, (x, 1.575, 0.217), 0.026)
    # bagian tengah: jendela MCB
    m.kotak("cat:muda", (-0.18, 1.29, 0.208), (0.54, 0.46, 0.028), 0.006)
    m.kotak("cat:hitam", (-0.18, 1.29, 0.224), (0.46, 0.38, 0.006), 0.002)
    for row, y in enumerate((1.385, 1.2)):
        m.kotak("baja", (-0.18, y, 0.23), (0.44, 0.035, 0.008), 0.001)
        for i in range(9):
            x = -0.372 + i * 0.048
            m.kotak("plastik:putih", (x, y, 0.249), (0.043, 0.12, 0.038), 0.004)
            m.kotak("plastik:hitam", (x, y + (0.012 if (i + row) % 4 else -0.014), 0.272), (0.022, 0.034, 0.018), 0.004)
            m.kotak("tinta:merah" if i == 0 else "tinta", (x, y - 0.042, 0.2688), (0.026, 0.008, 0.0006), 0)
    m.kotak("kaca", (-0.18, 1.29, 0.287), (0.47, 0.39, 0.004), 0.001)
    for sx in (-0.245, 0.245):
        for sy in (-0.205, 0.205):
            m.sekrup((-0.18 + sx, 1.29 + sy, 0.224), 0.009)
    # sakelar pisau berkap di kanan
    m.kotak("cat:kuning", (0.29, 1.29, 0.215), (0.3, 0.46, 0.04), 0.01)
    m.kotak("cat:hitam", (0.29, 1.29, 0.24), (0.14, 0.32, 0.012), 0.006)
    for y in (1.17, 1.41):
        m.kotak("baja:gelap", (0.29, y, 0.252), (0.08, 0.035, 0.014), 0.004)
    m.pipa("baja:krom", [(0.245, 1.3, 0.255), (0.245, 1.35, 0.33), (0.335, 1.35, 0.33), (0.335, 1.3, 0.255)], 0.011, 0.02)
    m.silinder("plastik:merah", (0.29, 1.35, 0.33), 0.022, 0.12, "x", 0.008)
    m.teks("tinta", "UTAMA", (0.29, 1.485, 0.2362), 0.03)
    m.teks("tinta", "ON\n\n\n\n\n\n\nOFF", (0.385, 1.29, 0.2362), 0.022)
    # pintu bawah
    m.kotak("karet", (0, 0.56, 0.199), (0.9, 0.89, 0.006), 0.002)
    for x in (-0.224, 0.224):
        m.kotak("cat:muda", (x, 0.56, 0.212), (0.438, 0.87, 0.022), 0.008)
        for j in range(9):
            y = 0.19 + j * 0.03
            m.kotak("karet", (x, y, 0.2236), (0.28, 0.011, 0.002), 0.001)
        for y in (0.28, 0.56, 0.84):
            m.silinder("baja:gelap", (x * 1.985, y, 0.222), 0.011, 0.09, "y", 0.002, 20)
        k = 1 if x > 0 else -1
        m.silinder("baja:krom", (k * 0.045, 0.66, 0.228), 0.024, 0.012, "z", 0.003, 32)
        m.kotak("karet", (k * 0.045, 0.66, 0.235), (0.005, 0.022, 0.001), 0)
    m.prisma("cat:kuning", [(-0.33, 0.68), (-0.13, 0.68), (-0.23, 0.855)], 0.003, "z", (0, 0, 0.2245), 0.001)
    m.prisma("tinta", [(-0.223, 0.815), (-0.205, 0.77), (-0.226, 0.766), (-0.214, 0.7), (-0.25, 0.762), (-0.231, 0.766)], 0.001, "z", (0, 0, 0.2265), 0)
    m.kotak("cat:putih", (0.23, 0.79, 0.2245), (0.27, 0.1, 0.003), 0.001)
    m.teks("tinta:merah", "PANEL P-2\nBAHAYA 440 V", (0.23, 0.79, 0.2265), 0.027)
    # rak kabel di atas
    for x in (-0.3, 0.3):
        m.kotak("baja", (x, 2.33, -0.14), (0.025, 0.52, 0.025), 0.002)
    for k in range(5):
        m.kotak("baja", (0, 2.12 + k * 0.11, -0.14), (0.6, 0.014, 0.02), 0.002)
    for i, x in enumerate((-0.23, -0.15, -0.07, 0.07, 0.15)):
        m.silinder("baja:gelap", (x, 2.09, -0.08), 0.032, 0.035, "y", 0.004, 8)
        m.pipa("karet" if i % 3 else "plastik:kuning", [(x, 2.08, -0.08), (x, 2.2, -0.11), (x + 0.01 * (i - 2), 2.6, -0.11)], 0.022, 0.09)


@modul
def chair(m):
    # kursi operator baja era 1960: kaki empat pelat beroda, pilar, jok vinil, sandaran lengkung, lengan kayu
    for i in range(4):
        a = i * math.tau / 4 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        m.pipa("baja", [(0, 0.17, 0), (c * 0.15, 0.13, s * 0.15), (c * 0.3, 0.09, s * 0.3)], 0.022, 0.1)
        m.silinder("baja:gelap", (c * 0.3, 0.075, s * 0.3), 0.012, 0.05, "y", 0.002)
        with m.grup((c * 0.3, 0.035, s * 0.3), (0, -math.degrees(a), 0)):
            m.torus("karet", (0, 0, 0), 0.022, 0.013, 32, 12, "z")
            m.silinder("baja", (0, 0, 0), 0.012, 0.03, "z", 0.002)
            for z in (-0.017, 0.017):
                m.prisma("baja", [(-0.014, -0.004), (0.014, -0.004), (0.02, 0.028), (-0.02, 0.028)], 0.004, "z", (0, 0, z), 0.001)
    m.profil("baja", (0, 0, 0), [(0.052, 0.13), (0.06, 0.17), (0.036, 0.2), (0.032, 0.34), (0.022, 0.35), (0.022, 0.46)], 40)
    for k in range(9):
        m.torus("baja:tua", (0, 0.36 + k * 0.01, 0), 0.0235, 0.003, 32, 8)
    m.kotak("baja:gelap", (0, 0.475, 0), (0.3, 0.03, 0.28), 0.008)
    m.kotak("baja", (0, 0.5, 0.005), (0.46, 0.028, 0.44), 0.012)
    m.kotak("kulit:hijau", (0, 0.542, 0.008), (0.44, 0.07, 0.42), 0.034, seg=6)
    pts = [(math.cos(t) * 0.225 + 0, 0.0, math.sin(t) * 0.215) for t in [math.pi * k / 24 for k in range(25)]]
    m.pipa("kanvas:hijau", [(x, 0.578, z + 0.008) if False else (x * 0.98, 0.56, z * 0.98 + 0.008) for x, _, z in pts], 0.005)
    for x in (-0.13, 0.13):
        m.pipa("baja", [(x, 0.49, -0.17), (x, 0.52, -0.27), (x, 0.9, -0.3), (x, 1.02, -0.3)], 0.016, 0.09)
    for k in range(9):       # sandaran melengkung
        u = (k - 4) / 4.0
        m.kotak("kulit:hijau", (u * 0.19, 0.93, -0.292 + u * u * 0.05), (0.052, 0.21, 0.055), 0.022, (0, -u * 24, 0), 5)
    m.pipa("baja", [(u / 4 * 0.215, 1.052, -0.29 + (u / 4) ** 2 * 0.062) for u in range(-4, 5)], 0.012)
    for s in (-1, 1):
        m.pipa("baja", [(s * 0.2, 0.49, 0.08), (s * 0.27, 0.52, 0.1), (s * 0.27, 0.71, 0.09), (s * 0.27, 0.72, -0.16), (s * 0.15, 0.7, -0.28)], 0.015, 0.06)
        m.kotak("kayu:tua", (s * 0.27, 0.744, -0.02), (0.055, 0.026, 0.27), 0.012, seg=5)
        for z in (-0.11, 0.07):
            m.sekrup((s * 0.27, 0.758, z), 0.007, "y")


@modul
def med_box(m):
    # lemari P3K baja berkaca: isi botol, gulungan perban, gunting; palang hijau standar K3
    m.kotak("cat:putih", (0, 0, 0.0), (0.4, 0.3, 0.012), 0.002)
    for x in (-0.194, 0.194):
        m.kotak("cat:putih", (x, 0, 0.055), (0.012, 0.3, 0.11), 0.002)
    for y in (-0.144, 0.144):
        m.kotak("cat:putih", (0, y, 0.055), (0.376, 0.012, 0.11), 0.002)
    m.kotak("baja", (0, -0.012, 0.055), (0.376, 0.006, 0.1), 0.001)
    for x, h, r, w in ((-0.14, 0.1, 0.026, "kaca:kotor"), (-0.085, 0.082, 0.022, "plastik:putih"), (-0.035, 0.068, 0.02, "kaca:kotor")):
        m.profil(w, (x, 0, 0.045), [(r, -0.008), (r, h * 0.72 - 0.008), (r * 0.45, h * 0.86 - 0.008), (r * 0.45, h - 0.008)], 32)
        m.silinder("plastik:merah", (x, h - 0.002, 0.045), r * 0.52, 0.014, "y", 0.002, 24)
        m.profil("kertas", (x, 0, 0.045), [(r + 0.0007, 0.012), (r + 0.0007, 0.045)], 32, "y", False)
    m.kotak("kardus", (0.09, 0.028, 0.05), (0.13, 0.068, 0.08), 0.004)
    m.teks("tinta", "KASA STERIL", (0.09, 0.028, 0.0906), 0.016)
    for i in range(3):
        m.silinder("cat:putih", (-0.13 + i * 0.062, -0.108, 0.055), 0.029, 0.07, "z", 0.003, 32)
        m.torus("kanvas", (-0.13 + i * 0.062, -0.108, 0.092), 0.016, 0.0016, 32, 6, "z")
    for s in (-1, 1):
        m.torus("baja:krom", (0.075 + s * 0.018, -0.12, 0.045), 0.015, 0.003, 24, 8, "z")
        m.pipa("baja:krom", [(0.075 + s * 0.012, -0.107, 0.045), (0.075 - s * 0.012, -0.035, 0.047)], 0.0035)
    # pintu berbingkai kaca
    for x in (-0.182, 0.182):
        m.kotak("cat:putih", (x, 0, 0.118), (0.036, 0.3, 0.014), 0.004)
    for y in (-0.132, 0.132):
        m.kotak("cat:putih", (0, y, 0.118), (0.33, 0.036, 0.014), 0.004)
    m.kotak("kaca", (0, 0, 0.116), (0.33, 0.23, 0.0015), 0)
    m.kotak("tinta:putih", (0, 0.132, 0.1256), (0.14, 0.03, 0.001), 0.001)
    m.teks("tinta", "P 3 K", (0, 0.132, 0.1268), 0.023)
    for a, b in ((0.05, 0.017), (0.017, 0.05)):
        m.kotak("cat:hijau", (0.1, 0.05, 0.119), (a, b, 0.002), 0.0005)
    for y in (-0.09, 0.09):
        m.silinder("baja:krom", (-0.201, y, 0.115), 0.008, 0.05, "y", 0.001, 16)
    m.silinder("baja:krom", (0.18, 0, 0.13), 0.013, 0.012, "z", 0.003, 24)


@modul
def cart(m):
    # troli las oksi-asetilin: rangka pipa, roda besar berjari, dua tabung berkatup, regulator, selang, obor
    for s in (-1, 1):
        x = -0.05
        z = s * 0.315
        m.torus("karet", (x - 0.2, 0.2, z), 0.163, 0.037, 72, 16, "z")
        m.torus("cat:hitam", (x - 0.2, 0.2, z), 0.12, 0.012, 56, 10, "z")
        for i in range(5):
            a = i * math.tau / 5
            m.pipa("cat:hitam", [(x - 0.2, 0.2, z), (x - 0.2 + math.cos(a) * 0.12, 0.2 + math.sin(a) * 0.12, z)], 0.012)
        m.silinder("baja", (x - 0.2, 0.2, z + s * 0.02), 0.035, 0.05, "z", 0.006, 24)
    m.silinder("baja:gelap", (-0.25, 0.2, 0), 0.016, 0.66, "z", 0.002)
    m.kotak("cat:biru", (0.1, 0.09, 0), (0.6, 0.02, 0.52), 0.005)
    m.kotak("cat:biru", (0.395, 0.12, 0), (0.014, 0.06, 0.52), 0.003)
    for z in (-0.24, 0.24):
        m.pipa("cat:biru", [(0.4, 0.09, z), (-0.2, 0.09, z), (-0.33, 0.9, z), (-0.42, 1.2, z), (-0.56, 1.27, z)], 0.02, 0.1)
        m.silinder("karet", (-0.53, 1.264, z), 0.026, 0.11, "x", 0.008, 24, rot=(0, 0, -16))
    for y, x in ((0.55, -0.275), (1.0, -0.355)):
        m.silinder("cat:biru", (x, y, 0), 0.015, 0.48, "z", 0.002)
    for z, warna, teks_ in ((-0.125, "cat:hitam", "O2"), (0.125, "cat:merah", "C2H2")):
        x = -0.06
        m.profil(warna, (x, 0, z), [(0.08, 0.1), (0.108, 0.115), (0.112, 0.15), (0.112, 0.9), (0.104, 0.96), (0.075, 1.01), (0.036, 1.035), (0.032, 1.06)], 56)
        m.silinder("baja:kuningan", (x, 1.085, z), 0.026, 0.055, "y", 0.004, 8)
        m.torus("baja:kuningan", (x, 1.135, z), 0.033, 0.006, 32, 8)
        m.silinder("baja:kuningan", (x + 0.055, 1.09, z), 0.022, 0.085, "x", 0.004, 8)
        meter(m, x + 0.075, 1.145, z + 0.012, 0.038, -40)
        meter(m, x + 0.155, 1.105, z + 0.012, 0.038, 20)
        m.silinder("baja:kuningan", (x + 0.115, 1.09, z), 0.034, 0.05, "x", 0.006, 32)
        m.teks("tinta:putih", teks_, (x + 0.1125, 0.62, z), 0.085, (0, 90, 0))
    for y in (0.45, 0.82):
        for z in (-0.125, 0.125):
            m.torus("baja:gelap", (-0.06, y, z), 0.117, 0.007, 56, 8)
        m.rantai("baja", (0.07, y, -0.22), (0.07, y, 0.22), 0.018, 0.0045)
    for z, w in ((-0.125, "plastik:biru"), (0.125, "plastik:merah")):
        m.pipa(w, [(0.11, 1.09, z), (0.24, 1.0, z), (0.21, 0.6, z * 0.6), (0.3, 0.35, z * 0.3), (0.34, 0.6, z * 0.25), (0.33, 0.88, z * 0.2), (0.42, 0.95, z * 0.12)], 0.011, 0.12)
    m.pipa("baja:kuningan", [(0.42, 0.95, 0.0), (0.52, 0.98, 0.0), (0.575, 0.93, 0.0)], 0.013, 0.04)
    m.silinder("baja:tua", (0.44, 0.956, 0), 0.02, 0.08, "x", 0.004, 16, rot=(0, 0, 17))
    for z in (-0.02, 0.02):
        m.silinder("plastik:merah" if z > 0 else "plastik:biru", (0.415, 0.95, z), 0.013, 0.02, "z", 0.003, 16)


@modul
def console_seg(m):
    # panel kendali balas kapal selam: meja kendali miring + papan mimik tegak berdiagram pipa,
    # meter bundar, roda tuas, sakelar berkap, lampu indikator, gagang telepon
    m.kotak("cat:toska", (0, 0.45, -0.02), (1.52, 0.66, 0.66), 0.014)
    m.kotak("cat:hitam", (0, 0.06, -0.02), (1.56, 0.12, 0.7), 0.01)
    for x in (-0.375, 0.375):
        m.kotak("cat:toska", (x, 0.45, 0.317), (0.71, 0.58, 0.016), 0.006)
        for sx in (-0.32, 0.32):
            for sy in (-0.25, 0.25):
                m.sekrup((x + sx, 0.45 + sy, 0.327), 0.011)
        m.kotak("baja", (x, 0.66, 0.332), (0.16, 0.02, 0.016), 0.004)
    m.prisma("cat:abu", [(-0.36, 0.78), (0.42, 0.78), (0.42, 0.82), (-0.08, 0.985), (-0.36, 0.985)], 1.6, "x", (0, 0, 0), 0.012)
    m.pipa("baja:krom", [(-0.82, 0.77, 0.45), (0.82, 0.77, 0.45)], 0.016)
    for x in (-0.79, 0.0, 0.79):
        m.pipa("baja", [(x, 0.79, 0.41), (x, 0.77, 0.45)], 0.01)
    # bidang meja
    with m.grup((0, 0.906, 0.16), (18.3, 0, 0)):
        for i in range(6):
            x = -0.68 + i * 0.105
            m.kotak("cat:hitam", (x, 0.004, -0.02), (0.075, 0.008, 0.2), 0.003)
            naik = -28 if i % 3 else 26
            with m.grup((x, 0.008, -0.02), (naik, 0, 0)):
                m.silinder("baja:krom", (0, 0.055, 0), 0.008, 0.11, "y", 0.001, 16)
                m.bola("plastik:merah" if i % 3 == 0 else "plastik:hitam", (0, 0.118, 0), 0.022, 0.022, 0.022, 24, 16)
            m.teks("tinta:putih", "TB%d" % (i + 1), (x, 0.0095, 0.105), 0.028, (-90, 0, 0))
        for i in range(4):
            for j in range(2):
                x, z = 0.08 + i * 0.085, -0.07 + j * 0.11
                m.silinder("baja:krom", (x, 0.008, z), 0.026, 0.014, "y", 0.003, 24)
                m.silinder("led:" + ("g" if (i + j) % 3 else "a"), (x, 0.022, z), 0.017, 0.016, "y", 0.006, 24)
        for x, w in ((0.48, "plastik:merah"), (0.62, "plastik:hitam")):
            m.silinder("cat:kuning", (x, 0.006, 0.0), 0.055, 0.012, "y", 0.003, 40)
            m.silinder(w, (x, 0.032, 0.0), 0.034, 0.042, "y", 0.012, 32)
            m.pipa("baja", [(x - 0.055, 0.0, -0.045), (x - 0.055, 0.075, -0.045), (x + 0.055, 0.075, -0.045), (x + 0.055, 0.0, -0.045)], 0.006, 0.02)
    # papan mimik
    m.kotak("cat:toska", (0, 1.19, -0.29), (1.58, 0.42, 0.12), 0.012)
    m.kotak("cat:hitam", (0, 1.41, -0.27), (1.62, 0.03, 0.18), 0.006)
    m.kotak("cat:krem", (-0.2, 1.19, -0.224), (1.08, 0.36, 0.008), 0.002)
    z = -0.217
    for y in (1.11, 1.27):
        m.kotak("tinta", (-0.2, y, z), (0.98, 0.012, 0.003), 0.001)
    for i, x in enumerate((-0.62, -0.41, -0.2, 0.01, 0.22)):
        m.kotak("tinta", (x, 1.19, z), (0.008, 0.16, 0.003), 0.001)
        m.kotak("tinta", (x, 1.19, z + 0.001), (0.085, 0.062, 0.003), 0.012)
        m.teks("tinta:putih", "B%d" % (i + 1), (x, 1.19, z + 0.0032), 0.03)
        for y, c in ((1.11, "g"), (1.27, "r" if i == 3 else "g")):
            m.torus("baja:krom", (x + 0.085, y, z + 0.004), 0.015, 0.004, 24, 8, "z")
            m.bola("led:" + c, (x + 0.085, y, z + 0.004), 0.011, 0.011, 0.01, 20, 10)
    m.teks("tinta", "SISTEM BALAS  -  STASIUN NADIR", (-0.2, 1.335, z + 0.002), 0.028)
    for (x, y, lb) in ((0.47, 1.28, "bar"), (0.67, 1.28, "m"), (0.47, 1.1, "O2 %"), (0.67, 1.1, "pH")):
        meter(m, x, y, -0.23, 0.082, m.rng.uniform(-70, 50), lb)
    m.kotak("plastik:hitam", (-0.778, 1.13, -0.19), (0.05, 0.12, 0.05), 0.012)
    with m.grup((-0.778, 1.13, -0.15)):
        m.pipa("plastik:hitam", [(0, 0.09, 0.0), (0, 0.05, 0.035), (0, -0.05, 0.035), (0, -0.09, 0.0)], 0.018, 0.03)
        for y in (-0.092, 0.092):
            m.bola("plastik:hitam", (0, y, 0.0), 0.03, 0.028, 0.03, 24, 16)
    m.pipa("karet", [(-0.778, 1.04, -0.15), (-0.8, 0.92, -0.05), (-0.76, 0.86, 0.02), (-0.78, 0.93, -0.1), (-0.778, 1.06, -0.19)], 0.006, 0.05)


@modul
def rack_equip(m):
    # rak 19 inci terbuka: osiloskop, penerima radio berdial, meter VU, patch panel, catu daya, kabel terikat
    for x in (-0.325, 0.325):
        for z in (-0.3, 0.33):
            m.kotak("cat:gelap", (x, 1.05, z), (0.045, 2.1, 0.045), 0.004)
            for k in range(44):
                if z > 0:
                    m.kotak("karet", (x, 0.14 + k * 0.044, z + 0.023), (0.011, 0.011, 0.001), 0)
    for y in (0.035, 2.085):
        m.kotak("cat:gelap", (0, y, 0.015), (0.7, 0.05, 0.7), 0.008)
    for x in (-0.325, 0.325):
        m.pipa("baja:gelap", [(x, 0.15, -0.3), (x, 1.95, 0.33)], 0.007)
        m.kotak("cat:gelap", (x, 0.02, 0.2), (0.06, 0.04, 0.5), 0.006)

    def panel(y, t, w):
        m.kotak(w, (0, y, 0.362), (0.62, t - 0.01, 0.02), 0.004)
        for x in (-0.292, 0.292):
            m.sekrup((x, y + t / 2 - 0.025, 0.373), 0.009)
            m.sekrup((x, y - t / 2 + 0.025, 0.373), 0.009)
        m.kotak("cat:abu", (0, y, 0.12), (0.56, t - 0.03, 0.46), 0.006)

    def knob(x, y, r, w="plastik:hitam"):
        m.silinder("baja:krom", (x, y, 0.376), r * 1.2, 0.006, "z", 0.001, 32)
        m.silinder(w, (x, y, 0.39), r, 0.028, "z", r * 0.25, 24)
        m.kotak("tinta:putih", (x, y + r * 0.55, 0.4046), (r * 0.14, r * 0.8, 0.0008), 0)

    # catu daya
    panel(0.27, 0.3, "cat:gelap")
    for j in range(10):
        m.kotak("karet", (-0.09, 0.17 + j * 0.022, 0.373), (0.3, 0.009, 0.001), 0)
    meter(m, 0.17, 0.31, 0.372, 0.065, -20, "V")
    knob(0.17, 0.19, 0.022, "plastik:merah")
    # penerima radio
    panel(0.6, 0.34, "cat:hijau")
    m.kotak("cat:hitam", (-0.06, 0.66, 0.375), (0.34, 0.11, 0.008), 0.003)
    m.kotak("led:a", (-0.06, 0.66, 0.3795), (0.31, 0.08, 0.001), 0)
    for k in range(17):
        m.kotak("tinta", (-0.2 + k * 0.0175, 0.674, 0.381), (0.002, 0.02 if k % 4 == 0 else 0.012, 0.0006), 0)
    m.teks("tinta", "3   5   7   10   14   18  MHz", (-0.06, 0.643, 0.381), 0.017)
    m.kotak("tinta:merah", (-0.02, 0.66, 0.382), (0.003, 0.075, 0.001), 0)
    meter(m, 0.195, 0.655, 0.372, 0.058, 25, "S")
    for i, x in enumerate((-0.21, -0.11, -0.01, 0.09)):
        knob(x, 0.52, 0.026 if i else 0.038)
        m.teks("tinta:putih", ("TUNE", "GAIN", "BFO", "VOL")[i], (x, 0.47, 0.373), 0.018)
    m.torus("baja:krom", (0.215, 0.52, 0.374), 0.022, 0.005, 32, 8, "z")
    for x in (-0.275, 0.275):
        m.pipa("baja:krom", [(x, 0.7, 0.37), (x, 0.7, 0.41), (x, 0.5, 0.41), (x, 0.5, 0.37)], 0.008, 0.015)
    # osiloskop
    panel(0.95, 0.34, "cat:krem")
    m.kotak("cat:hitam", (-0.14, 0.95, 0.38), (0.25, 0.25, 0.016), 0.01)
    m.silinder("layar:hijau", (-0.14, 0.95, 0.39), 0.095, 0.004, "z", 0.001, 64)
    m.pipa("lampu:sian", [(-0.23 + k * 0.009, 0.95 + math.sin(k * 0.75) * 0.045 * math.sin(k / 20 * math.pi), 0.3935) for k in range(21)], 0.0018)
    m.torus("baja:gelap", (-0.14, 0.95, 0.393), 0.1, 0.01, 64, 12, "z")
    for i in range(3):
        for j in range(2):
            knob(0.06 + i * 0.085, 1.01 - j * 0.11, 0.022)
    for i in range(3):
        m.silinder("baja", (0.06 + i * 0.085, 0.82, 0.38), 0.015, 0.02, "z", 0.003, 16)
    # patch panel berkabel
    panel(1.22, 0.18, "cat:gelap")
    soket = []
    for i in range(10):
        for j in range(2):
            x, y = -0.225 + i * 0.05, 1.25 - j * 0.055
            m.torus("baja:krom", (x, y, 0.374), 0.011, 0.004, 20, 6, "z")
            soket.append((x, y))
    for n_, (a, b) in enumerate(((0, 7), (3, 16), (5, 11), (8, 19), (12, 17), (2, 9))):
        (x1, y1), (x2, y2) = soket[a], soket[b]
        w = ("karet", "plastik:merah", "plastik:kuning", "plastik:biru")[n_ % 4]
        m.pipa(w, [(x1, y1, 0.37), (x1, y1, 0.42), ((x1 + x2) / 2, min(y1, y2) - 0.11 - n_ * 0.012, 0.42 + n_ * 0.006), (x2, y2, 0.42), (x2, y2, 0.37)], 0.006, 0.08)
        for x, y in ((x1, y1), (x2, y2)):
            m.silinder("baja", (x, y, 0.386), 0.009, 0.028, "z", 0.002, 16)
    # amplifier & meter VU
    panel(1.47, 0.26, "cat:abu")
    for x in (-0.15, 0.08):
        m.kotak("cat:hitam", (x, 1.5, 0.375), (0.18, 0.12, 0.01), 0.004)
        m.kotak("kertas", (x, 1.5, 0.381), (0.155, 0.095, 0.002), 0.001)
        for k in range(11):
            a = math.radians(-45 + k * 9)
            m.kotak("tinta:merah" if k > 7 else "tinta", (x + math.sin(a) * 0.072, 1.45 + math.cos(a) * 0.072, 0.3826), (0.002, 0.012, 0.0006), 0, (0, 0, -math.degrees(a)))
        m.kotak("tinta", (x - 0.02, 1.488, 0.3832), (0.002, 0.07, 0.0006), 0, (0, 0, 28))
        m.teks("tinta", "VU", (x, 1.47, 0.3828), 0.022)
    knob(0.23, 1.47, 0.034)
    # server dengan baki cakram
    for y in (1.7, 1.86):
        panel(y, 0.15, "cat:gelap")
        for k in range(5):
            x = -0.2 + k * 0.085
            m.kotak("baja:gelap", (x, y, 0.376), (0.072, 0.1, 0.008), 0.003)
            m.kotak("baja", (x, y - 0.032, 0.383), (0.05, 0.01, 0.006), 0.002)
            m.bola("led:" + ("g" if (k + int(y * 10)) % 3 else "a"), (x + 0.022, y + 0.034, 0.381), 0.006, 0.006, 0.004, 12, 8)
    # berkas kabel belakang/atas
    for i in range(6):
        x = -0.22 + i * 0.06
        m.pipa("karet" if i % 3 else "plastik:kuning", [(x, 1.9 - i * 0.2, -0.11), (x * 0.4 - 0.15, 1.98 - i * 0.15, -0.28), (-0.22 + i * 0.016, 2.14, -0.27), (-0.22 + i * 0.016, 2.45, -0.27)], 0.012, 0.12)
    for y in (2.16, 2.34):
        m.torus("plastik:hitam", (-0.18, y, -0.27), 0.055, 0.008, 32, 8)


@modul
def radio_charger(m):
    # dok pengisi 5 radio genggam di papan dinding: radio bersirip, layar, tombol PTT, antena karet, adaptor
    m.kotak("kayu:tua", (0, 0.2, 0.006), (1.3, 0.42, 0.022), 0.006)
    m.kotak("cat:hitam", (0, 0.005, 0.11), (1.24, 0.06, 0.19), 0.016)
    for x in (-0.6, 0.6):
        for y in (0.04, 0.37):
            m.baut("baja:tua", (x, y, 0.02), 0.012)
    for i in range(5):
        x = -0.48 + i * 0.235
        m.prisma("plastik:hitam", [(0.055, 0.035), (0.185, 0.035), (0.17, 0.095), (0.055, 0.105)], 0.1, "x", (x, 0, 0), 0.012)
        m.kotak("kertas", (x, 0.375, 0.019), (0.09, 0.032, 0.002), 0)
        m.teks("tinta", "RADIO %02d" % (i + 1), (x, 0.375, 0.0205), 0.017)
        m.bola("led:" + ("r" if i == 2 else "g"), (x, 0.025, 0.206), 0.008, 0.008, 0.004, 12, 8)
        if i == 3:
            continue
        kuning = i == 1
        w = "plastik:kuning" if kuning else "plastik:hitam"
        with m.grup((x, 0.175, 0.11), (-7, 0, 0)):
            m.kotak(w, (0, 0, 0), (0.072, 0.185, 0.044), 0.012, seg=4)
            m.kotak("karet", (0, 0.0, -0.006), (0.08, 0.16, 0.03), 0.01)
            m.kotak("karet", (-0.043, 0.02, 0.004), (0.012, 0.07, 0.022), 0.005)
            m.kotak("karet", (0, 0.045, 0.0228), (0.05, 0.036, 0.002), 0.002)
            m.kotak("layar:hijau", (0, 0.045, 0.0242), (0.042, 0.028, 0.001), 0.001)
            for k in range(7):
                m.kotak("karet", (0, -0.004 - k * 0.009, 0.0226), (0.046, 0.0035, 0.002), 0.001)
            for j in range(2):
                for k in range(3):
                    m.silinder("karet:abu", (-0.018 + k * 0.018, -0.072 + j * 0.014, 0.023), 0.005, 0.004, "z", 0.001, 12)
            m.profil("karet", (-0.02, 0, 0), [(0.012, 0.092), (0.01, 0.11), (0.006, 0.12), (0.0055, 0.21), (0.007, 0.215), (0.004, 0.22)], 20)
            for r_x in (0.01, 0.028):
                m.silinder("baja:gelap", (r_x, 0.103, 0), 0.0085, 0.022, "y", 0.002, 16)
    m.kotak("cat:hitam", (0.6, 0.2, 0.04), (0.07, 0.1, 0.045), 0.008)
    m.pipa("karet", [(0.6, 0.15, 0.04), (0.61, 0.08, 0.07), (0.6, 0.02, 0.09)], 0.006, 0.04)
    m.pipa("karet", [(0.6, 0.25, 0.04), (0.6, 0.33, 0.03), (0.62, 0.4, 0.025)], 0.008, 0.04)


@modul
def debris_pile(m):
    # runtuhan plafon: duct persegi penyok, rangka plafon bengkok, bongkah beton berbesi, rak kabel, isolasi
    r = m.rng

    def bongkah(pos, uk, rot):
        with m.grup(pos, rot):
            o = m.kotak("beton", (0, 0, 0), uk, 0.012)
            m.kerut(o, min(uk) * 0.28, 7, 5)

    with m.grup((-0.12, 0.2, -0.05), (6, 24, 13)):     # duct
        for dy, dz, sx, sy, sz in ((0.14, 0, 0.82, 0.012, 0.34), (-0.14, 0, 0.82, 0.012, 0.34), (0, 0.17, 0.82, 0.28, 0.012), (0, -0.17, 0.82, 0.28, 0.012)):
            o = m.kotak("baja:tua", (0, dy, dz), (sx, sy, sz), 0.0)
            m.kerut(o, 0.022, 4, 20)
        for x in (-0.41, 0.02, 0.41):
            for dy in (-0.15, 0.15):
                m.kotak("baja", (x, dy, 0), (0.035, 0.022, 0.37), 0.003)
            for dz in (-0.18, 0.18):
                m.kotak("baja", (x, 0, dz), (0.035, 0.31, 0.022), 0.003)
    bongkah((-0.45, 0.09, 0.3), (0.34, 0.18, 0.28), (8, 30, 10))
    bongkah((0.3, 0.07, 0.3), (0.3, 0.15, 0.24), (-10, 70, 8))
    bongkah((0.12, 0.1, -0.36), (0.26, 0.2, 0.2), (18, -12, -14))
    for i in range(26):
        bongkah((r.uniform(-0.65, 0.5), 0.02, r.uniform(-0.45, 0.55)), (r.uniform(0.03, 0.11), r.uniform(0.025, 0.06), r.uniform(0.03, 0.1)),
                (r.uniform(-30, 30), r.uniform(0, 180), r.uniform(-20, 20)))
    for a, b, c in (((-0.52, 0.12, 0.33), (-0.72, 0.26, 0.42), (-0.7, 0.42, 0.5)), ((0.38, 0.1, 0.33), (0.55, 0.22, 0.28), (0.52, 0.37, 0.18)), ((-0.36, 0.14, 0.26), (-0.2, 0.3, 0.45), (-0.02, 0.28, 0.55))):
        m.pipa("karat", [a, b, c], 0.008, 0.08)
    with m.grup((0.2, 0.3, 0.02), (-12, -35, -24)):     # rak kabel
        for z in (-0.1, 0.1):
            m.kotak("baja", (0, 0, z), (1.0, 0.045, 0.012), 0.003)
        for k in range(8):
            m.kotak("baja", (-0.43 + k * 0.123, -0.012, 0), (0.022, 0.01, 0.2), 0.002)
        for i, w in enumerate(("karet", "plastik:kuning", "karet", "plastik:merah")):
            z = -0.06 + i * 0.04
            m.pipa(w, [(-0.5, 0.004, z), (0.1, 0.012, z), (0.52, 0.02, z), (0.62, -0.1 - i * 0.02, z * 1.6), (0.56, -0.24, z * 2.4)], 0.012, 0.09)
    for p, rot in (((-0.1, 0.52, 0.12), (10, 20, 31)), ((0.02, 0.4, -0.2), (-8, -48, -18))):
        with m.grup(p, rot):
            m.kotak("cat:putih", (0, 0, 0), (0.86, 0.008, 0.026), 0.001)
            m.kotak("cat:putih", (0, 0.014, 0), (0.86, 0.026, 0.006), 0.001)
    with m.grup((-0.25, 0.36, 0.2), (-22, 130, 15)):    # ubin plafon patah
        o = m.prisma("kardus", [(-0.22, -0.2), (0.24, -0.22), (0.2, 0.0), (0.06, 0.04), (0.12, 0.2), (-0.24, 0.18)], 0.016, "y", (0, 0, 0), 0.003)
    for i in range(4):
        o = m.bola("kanvas", (r.uniform(-0.3, 0.3), 0.1, r.uniform(-0.1, 0.4)), 0.11, 0.045, 0.09, 24, 16, (r.uniform(-20, 20), r.uniform(0, 180), 0))
        m.kerut(o, 0.03, 14, 2)
