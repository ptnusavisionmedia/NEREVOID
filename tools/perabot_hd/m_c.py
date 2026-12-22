"""Rancangan ulang dari bentuk benda nyata: dek B dan C."""
import math, os
import bpy
from mathutils import Vector, Matrix
from m_b import meter

M = {}


def modul(f):
    M[f.__name__] = f
    return f


def flens(m, pos, R, t, sumbu="y", w="cat:toska", n=8, baut="baja:tua"):
    """flensa pipa berbaut di kedua muka"""
    p = Vector(pos)
    d = Vector({"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[sumbu])
    u = Vector((0, 1, 0)) if sumbu == "x" else Vector((1, 0, 0))
    v = d.cross(u)
    m.silinder(w, p, R, t, sumbu, t * 0.18, 48)
    for i in range(n):
        a = i * math.tau / n + math.pi / n
        q = p + (u * math.cos(a) + v * math.sin(a)) * R * 0.78
        for s in (-1, 1):
            m.silinder(baut, q + d * s * (t / 2 + R * 0.04), R * 0.085, R * 0.09, sumbu, R * 0.012, 6)


def roda(m, pos, R, sumbu="z", w="cat:merah", jari=5):
    with m.grup(pos, {"z": (0, 0, 0), "y": (-90, 0, 0), "x": (0, 90, 0)}[sumbu]):
        m.torus(w, (0, 0, 0), R, R * 0.085, 72, 16, "z")
        m.profil("baja:gelap", (0, 0, 0), [(R * 0.2, -R * 0.12), (R * 0.16, R * 0.06), (R * 0.09, R * 0.1)], 32, "z")
        m.silinder("baja", (0, 0, R * 0.13), R * 0.075, R * 0.08, "z", R * 0.01, 6)
        for i in range(jari):
            a = i * math.tau / jari + math.pi / 2
            c, s = math.cos(a), math.sin(a)
            m.pipa(w, [(c * R * 0.12, s * R * 0.12, 0), (c * R * 0.55, s * R * 0.55, R * 0.11), (c * R, s * R, 0)], R * 0.05, R * 0.4)


@modul
def valve_wheel(m):
    roda(m, (0, 0, 0), 0.3)


@modul
def valve_stem(m):
    # katup gerbang flensa (rising stem): badan cor berperut, bonnet berbaut, kuk, batang berulir, roda tangan
    flens(m, (0, 0.035, 0), 0.27, 0.07)
    m.profil("cat:toska", (0, 0, 0), [(0.13, 0.07), (0.125, 0.14), (0.175, 0.24), (0.195, 0.34), (0.18, 0.44), (0.13, 0.52), (0.125, 0.56)], 64)
    for s in (-1, 1):
        m.silinder("cat:toska", (s * 0.19, 0.34, 0), 0.095, 0.14, "x", 0.01, 48)
        flens(m, (s * 0.265, 0.34, 0), 0.14, 0.045, "x")
        m.silinder("cat:gelap", (s * 0.29, 0.34, 0), 0.075, 0.006, "x", 0.001)
    flens(m, (0, 0.585, 0), 0.19, 0.055, n=10)
    m.profil("cat:toska", (0, 0, 0), [(0.125, 0.61), (0.1, 0.7), (0.085, 0.76), (0.095, 0.79)], 48)
    for x in (-1, 1):
        m.pipa("cat:toska", [(x * 0.08, 0.78, 0), (x * 0.115, 0.9, 0), (x * 0.1, 1.12, 0), (x * 0.035, 1.19, 0)], 0.026, 0.08)
    m.silinder("baja:kuningan", (0, 0.805, 0), 0.05, 0.05, "y", 0.006, 8)
    m.silinder("baja:tua", (0, 1.21, 0), 0.055, 0.07, "y", 0.008, 48)
    m.silinder("baja:krom", (0, 1.11, 0), 0.022, 0.66, "y", 0.002)
    for k in range(30):
        m.torus("baja", (0, 0.86 + k * 0.011, 0), 0.0225, 0.0032, 32, 8)
    roda(m, (0, 1.3, 0), 0.24, "y")
    m.kotak("baja:kuningan", (0, 0.34, 0.196), (0.11, 0.065, 0.006), 0.002)
    m.teks("tinta", "DN150  PN16\nNADIR 0932", (0, 0.34, 0.2), 0.017)


@modul
def shelf_unit(m):
    # rak gudang tiang berlubang: papan baja berbibir, kontainer plastik berlabel, gulungan selang,
    # tabung oksigen kecil, koper alat, kaleng cat
    for x in (-0.973, 0.973):
        for z in (-0.279, 0.279):
            m.kotak("cat:biru", (x, 1.165, z), (0.046, 2.33, 0.046), 0.004)
            for k in range(28):
                m.kotak("karet", (x, 0.08 + k * 0.08, z + (0.0236 if z > 0 else -0.0236)), (0.013, 0.028, 0.001), 0.004)
            m.kotak("baja:gelap", (x, 0.006, z), (0.075, 0.012, 0.075), 0.002)
    for x in (-0.977, 0.977):
        m.pipa("baja", [(x, 0.25, -0.26), (x, 1.95, 0.26)], 0.006)
        m.pipa("baja", [(x, 0.25, 0.26), (x, 1.95, -0.26)], 0.006)
    r = m.rng
    tingkat = (0.18, 0.78, 1.38, 1.98)
    for y in tingkat:
        m.kotak("baja", (0, y, 0), (1.93, 0.018, 0.555), 0.002)
        for z in (-0.29, 0.29):
            m.kotak("cat:oranye", (0, y - 0.012, z), (1.93, 0.062, 0.022), 0.004)
            for x in (-0.93, 0.93):
                m.baut("baja:gelap", (x, y - 0.012, z + (0.011 if z > 0 else -0.011)), 0.01)

    def kontainer(x, y, w, warna, label):
        h = 0.27
        m.prisma(warna, [(-w / 2 + 0.02, 0), (w / 2 - 0.02, 0), (w / 2, h), (-w / 2, h)], 0.44, "z", (x, y, 0), 0.02)
        m.kotak(warna, (x, y + h + 0.018, 0), (w + 0.025, 0.04, 0.465), 0.014)
        for k in (-1, 1):
            m.kotak("karet", (x + k * w * 0.27, y + h - 0.035, 0.222), (w * 0.2, 0.038, 0.004), 0.008)
        m.kotak("kertas", (x, y + 0.11, 0.2225), (w * 0.62, 0.085, 0.002), 0)
        m.teks("tinta", label, (x, y + 0.11, 0.2242), 0.028)

    y = tingkat[0] + 0.009
    kontainer(-0.6, y, 0.55, "plastik:biru", "PIPA & FITTING")
    for k in range(5):
        m.torus("plastik:kuning", (0.04, y + 0.028 + k * 0.047, 0), 0.19 - (k % 2) * 0.014, 0.025, 72, 14)
    for k in range(4):
        x = 0.42 + k * 0.155
        m.profil("cat:hijau", (x, 0, 0.02), [(0.05, y), (0.07, y + 0.015), (0.07, y + 0.36), (0.045, y + 0.41), (0.018, y + 0.425)], 40)
        m.silinder("baja:kuningan", (x, y + 0.45, 0.02), 0.018, 0.05, "y", 0.003, 8)
        m.teks("tinta:putih", "O2", (x, y + 0.24, 0.0915), 0.045)
    y = tingkat[1] + 0.009
    for x, c, t in ((-0.63, "plastik:abu", "SEAL O-RING"), (-0.05, "plastik:abu", "SEKRING 440V")):
        kontainer(x, y, 0.5, c, t)
    for x, c in ((0.42, "plastik:oranye"), (0.75, "plastik:hitam")):
        with m.grup((x, y, 0.0), (0, r.uniform(-8, 8), 0)):
            m.kotak(c, (0, 0.075, 0), (0.3, 0.15, 0.4), 0.03, seg=5)
            m.kotak(c, (0, 0.19, 0), (0.3, 0.075, 0.4), 0.025, seg=5)
            m.kotak("karet", (0, 0.152, 0), (0.306, 0.008, 0.406), 0.002)
            for k in (-0.08, 0.08):
                m.kotak("baja", (k, 0.155, 0.204), (0.04, 0.055, 0.012), 0.004)
            m.pipa("karet", [(-0.07, 0.11, 0.2), (-0.06, 0.11, 0.25), (0.06, 0.11, 0.25), (0.07, 0.11, 0.2)], 0.012, 0.02)
    y = tingkat[2] + 0.009
    for k in range(5):
        x, hh = -0.78 + k * 0.185, 0.19 if k != 2 else 0.25
        m.silinder("baja", (x, y + hh / 2, r.uniform(-0.05, 0.08)), 0.078, hh, "y", 0.004)
        for yy in (0.008, hh - 0.008):
            m.torus("baja", (x, y + yy, m.stack[-1].translation.z), 0.078, 0.0055, 48, 8)
    for k, w in enumerate(("cat:merah", "cat:putih", "cat:hijau")):
        x = 0.28 + k * 0.23
        m.silinder(w, (x, y + 0.14, 0.04), 0.095, 0.28, "y", 0.008)
        m.torus("baja", (x, y + 0.275, 0.04), 0.089, 0.008, 48, 8)
        m.pipa("baja", [(x - 0.09, y + 0.27, 0.04), (x - 0.07, y + 0.34, 0.1), (x + 0.07, y + 0.34, 0.1), (x + 0.09, y + 0.27, 0.04)], 0.004, 0.05)
        m.kotak("kertas", (x, y + 0.13, 0.136), (0.09, 0.11, 0.002), 0)
    y = tingkat[3] + 0.009
    for x, w, h in ((-0.6, 0.5, 0.3), (-0.02, 0.44, 0.24), (0.55, 0.56, 0.33)):
        with m.grup((x, y, 0), (0, r.uniform(-7, 7), 0)):
            m.kotak("kardus", (0, h / 2, 0), (w, h, 0.43), 0.008)
            m.kotak("kertas", (0, h + 0.0012, 0), (0.075, 0.002, 0.432), 0)
            m.kotak("kertas", (0, h - 0.04, 0.2158), (0.075, 0.08, 0.002), 0)
            m.teks("tinta", "NADIR-LOG\n\u25b2\u25b2 JANGAN DIBANTING", (0, h * 0.36, 0.2165), 0.024)


@modul
def workbench(m):
    # bangku kerja bengkel: daun kayu laminasi, rangka pipa kotak, lemari laci berrel, papan perkakas,
    # ragum, gerinda duduk, lampu lengan
    for i in range(9):
        m.kotak("kayu", (0, 0.92, -0.35 + i * 0.087), (2.2, 0.062, 0.0855), 0.003)
    for x in (-1.085, 1.085):
        m.kotak("baja:gelap", (x, 0.92, 0), (0.035, 0.07, 0.8), 0.004)
    for x in (-1.02, 1.02):
        for z in (-0.33, 0.33):
            m.kotak("cat:gelap", (x, 0.445, z), (0.06, 0.89, 0.06), 0.006)
            m.silinder("baja", (x, 0.02, z), 0.045, 0.014, "y", 0.003)
    for y, z in ((0.85, -0.33), (0.85, 0.33), (0.15, -0.33)):
        m.kotak("cat:gelap", (0, y, z), (2.0, 0.055, 0.04), 0.004)
    m.kotak("baja", (-0.23, 0.17, 0), (1.48, 0.012, 0.66), 0.001)
    m.kotak("cat:merah", (0.72, 0.49, 0), (0.52, 0.68, 0.66), 0.01)
    for k, (y, h) in enumerate(((0.775, 0.085), (0.67, 0.1), (0.555, 0.11), (0.42, 0.14), (0.25, 0.18))):
        m.kotak("cat:merah", (0.72, y, 0.336), (0.49, h - 0.012, 0.016), 0.004)
        m.kotak("baja:krom", (0.72, y + h * 0.18, 0.351), (0.44, 0.022, 0.018), 0.006)
        m.kotak("kertas", (0.55, y - h * 0.14, 0.345), (0.08, 0.03, 0.001), 0)
    for x in (-1.06, 1.06):
        m.kotak("cat:gelap", (x, 1.52, -0.37), (0.045, 1.18, 0.04), 0.004)
    m.kotak("cat:abu", (0, 1.72, -0.385), (2.1, 0.96, 0.016), 0.002)
    for i in range(34):
        for j in range(14):
            m.kotak("karet", (-0.99 + i * 0.06, 1.3 + j * 0.065, -0.3765), (0.009, 0.009, 0.001), 0.003)
    for i in range(6):           # kunci pas berurutan ukuran
        x, L = -0.92 + i * 0.085, 0.34 - i * 0.028
        m.prisma("baja:krom", [(-0.011, 0), (0.011, 0), (0.008, -L), (-0.008, -L)], 0.008, "z", (x, 2.02, -0.366), 0.002)
        m.torus("baja:krom", (x, 2.04, -0.366), 0.022 - i * 0.0012, 0.008, 32, 8, "z")
        m.torus("baja:krom", (x, 2.02 - L - 0.018, -0.366), 0.018 - i * 0.001, 0.0075, 6, 8, "z")
    for i in range(5):           # obeng
        x = -0.33 + i * 0.075
        m.profil("plastik:oranye" if i % 2 else "plastik:hitam", (x, 0, -0.36), [(0.012, 1.86), (0.019, 1.88), (0.017, 1.96), (0.02, 1.975), (0.01, 1.985)], 24)
        m.silinder("baja:krom", (x, 1.77, -0.36), 0.0055, 0.18, "y", 0.001, 16)
    m.kotak("baja:gelap", (0.13, 1.99, -0.358), (0.15, 0.052, 0.038), 0.01)      # palu
    m.profil("kayu:muda", (0.13, 0, -0.358), [(0.019, 1.62), (0.022, 1.66), (0.014, 1.76), (0.015, 1.97)], 24)
    m.pipa("cat:biru", [(0.34, 1.9, -0.36), (0.34, 1.62, -0.36), (0.52, 1.62, -0.36), (0.52, 1.9, -0.36)], 0.012, 0.03)   # gergaji besi
    m.kotak("baja", (0.43, 1.9, -0.36), (0.19, 0.014, 0.002), 0)
    m.kotak("plastik:hitam", (0.55, 1.88, -0.36), (0.05, 0.1, 0.028), 0.012)
    for k in range(3):
        m.torus("karet", (0.82, 1.82 - k * 0.014, -0.358 + k * 0.012), 0.15 - k * 0.012, 0.011, 64, 10, "z")
    m.silinder("baja", (0.82, 1.99, -0.36), 0.012, 0.05, "z", 0.002, 16)
    # ragum
    x = -0.74
    m.silinder("cat:biru", (x, 0.968, 0.19), 0.085, 0.034, "y", 0.006)
    m.kotak("cat:biru", (x, 1.012, 0.15), (0.1, 0.06, 0.15), 0.022)
    for z in (0.105, 0.245):
        m.prisma("cat:biru", [(-0.055, 1.03), (0.055, 1.03), (0.085, 1.115), (-0.085, 1.115)], 0.045, "z", (x, 0, z), 0.012)
        m.kotak("baja", (x, 1.108, z + (0.028 if z < 0.2 else -0.028)), (0.165, 0.026, 0.014), 0.002)
    m.silinder("cat:biru", (x, 1.035, 0.295), 0.033, 0.06, "z", 0.008)
    m.silinder("baja:krom", (x, 1.035, 0.35), 0.014, 0.08, "z", 0.002)
    m.silinder("baja:krom", (x, 1.035, 0.382), 0.0065, 0.17, "x", 0.001, 16)
    for s in (-1, 1):
        m.bola("baja:krom", (x + s * 0.087, 1.035, 0.382), 0.011, 0.011, 0.011, 16, 10)
    # gerinda duduk
    x = 0.02
    m.kotak("cat:hijau", (x, 0.975, -0.2), (0.14, 0.05, 0.13), 0.01)
    m.silinder("cat:hijau", (x, 1.055, -0.2), 0.065, 0.17, "x", 0.015)
    for s in (-1, 1):
        m.silinder("baja:tua", (x + s * 0.125, 1.055, -0.2), 0.072, 0.034, "x", 0.004)
        m.torus("cat:hijau", (x + s * 0.125, 1.055, -0.2), 0.08, 0.01, 48, 10, "x")
        m.kotak("baja", (x + s * 0.125, 1.0, -0.105), (0.04, 0.01, 0.045), 0.002)
    # kotak perkakas jinjing
    with m.grup((0.52, 0.951, -0.1), (0, -12, 0)):
        m.kotak("cat:merah", (0, 0.075, 0), (0.46, 0.15, 0.2), 0.012)
        m.prisma("cat:merah", [(-0.1, 0.15), (0.1, 0.15), (0.055, 0.215), (-0.055, 0.215)], 0.46, "x", (0, 0, 0), 0.008)
        m.pipa("baja:krom", [(-0.11, 0.215, 0), (-0.1, 0.262, 0), (0.1, 0.262, 0), (0.11, 0.215, 0)], 0.009, 0.02)
        for k in (-0.15, 0.15):
            m.kotak("baja", (k, 0.13, 0.104), (0.035, 0.055, 0.01), 0.002)
    # lampu kerja
    m.silinder("baja:gelap", (0.96, 0.962, -0.3), 0.055, 0.022, "y", 0.004)
    m.pipa("baja:gelap", [(0.96, 0.97, -0.3), (1.0, 1.28, -0.3), (0.78, 1.42, -0.16)], 0.009, 0.02)
    m.profil("cat:hijau", (0.75, 1.385, -0.14), [(0.085, -0.04), (0.07, 0.01), (0.03, 0.05), (0.012, 0.062)], 40, "y", False, rot=(25, 0, 20))
    m.bola("lampu:hangat", (0.745, 1.375, -0.137), 0.028, 0.028, 0.028, 20, 12)
    # kain lap & kaleng
    lap = m.kotak("kanvas:biru", (-0.3, 0.958, 0.2), (0.24, 0.012, 0.18), 0, (0, 28, 0))
    m.kerut(lap, 0.012, 18, 10)
    m.profil("cat:kuning", (-0.4, 0, -0.18), [(0.055, 0.952), (0.062, 0.965), (0.062, 1.08), (0.045, 1.105), (0.014, 1.115)], 40)
    m.pipa("baja:kuningan", [(-0.4, 1.108, -0.18), (-0.4, 1.14, -0.18), (-0.28, 1.17, -0.14)], 0.006, 0.02)
    for k, (x, w) in enumerate(((-0.72, "cat:abu"), (-0.42, "cat:gelap"))):
        m.silinder(w, (x, 0.3, 0.02), 0.11, 0.24, "y", 0.012)
    m.kotak("cat:hijau", (0.05, 0.29, 0), (0.45, 0.22, 0.3), 0.03, seg=4)


@modul
def desk_guard(m):
    # meja pos jaga: meja baja dua tumpuan, monitor CCTV tabung dengan 4 tampilan, interkom, buku jaga,
    # lampu bankir, cangkir, kunci tergantung
    m.kotak("baja", (0, 0.966, 0), (2.2, 0.026, 0.8), 0.006)
    m.kotak("kulit:hijau", (0, 0.983, 0), (2.14, 0.01, 0.74), 0.003)
    for x in (-0.82, 0.82):
        m.kotak("cat:hijau", (x, 0.49, -0.01), (0.52, 0.9, 0.72), 0.012)
        m.kotak("karet", (x, 0.025, -0.01), (0.5, 0.05, 0.68), 0.004)
        for y, h in ((0.82, 0.18), (0.59, 0.25), (0.28, 0.3)):
            m.kotak("cat:hijau", (x, y, -0.376), (0.47, h, 0.018), 0.006)
            m.pipa("baja:krom", [(x - 0.09, y + h * 0.2, -0.385), (x - 0.075, y + h * 0.2, -0.398), (x + 0.075, y + h * 0.2, -0.398), (x + 0.09, y + h * 0.2, -0.385)], 0.007, 0.008)
            m.kotak("baja:krom", (x, y - h * 0.12, -0.386), (0.11, 0.045, 0.004), 0.001)
    m.kotak("cat:hijau", (0, 0.6, 0.355), (1.14, 0.66, 0.02), 0.004)
    # monitor tabung membelakangi ruangan (layar ke arah penjaga, -Z)
    with m.grup((-0.45, 1.21, 0.06), (-4, 180, 0)):
        m.kotak("plastik:krem", (0, 0, 0), (0.52, 0.42, 0.12), 0.035, seg=5)
        m.prisma("plastik:krem", [(-0.05, -0.19), (-0.05, 0.19), (-0.3, 0.11), (-0.3, -0.15)], 0.38, "x", (0, 0, 0), 0.03)
        m.kotak("karet", (0, 0.022, 0.058), (0.43, 0.32, 0.008), 0.012)
        for ix in (-1, 1):
            for iy in (-1, 1):
                x, y = ix * 0.101, 0.022 + iy * 0.075
                m.kotak("layar:hijau" if (ix, iy) != (1, -1) else "karet", (x, y, 0.0635), (0.192, 0.14, 0.003), 0.008)
                m.teks("tinta", "CAM %d" % (1 + (ix > 0) + 2 * (iy < 0)), (x - 0.055, y + 0.052, 0.066), 0.017)
        for k in range(4):
            m.silinder("plastik:hitam", (0.08 + k * 0.042, -0.174, 0.062), 0.011, 0.014, "z", 0.003, 20)
        m.bola("led:g", (-0.2, -0.174, 0.061), 0.006, 0.006, 0.004, 12, 8)
    m.profil("plastik:krem", (-0.45, 0, 0.06), [(0.14, 0.988), (0.13, 1.0), (0.06, 1.01)], 48)
    # papan ketik mesin
    with m.grup((-0.45, 1.0, -0.23), (6, 180, 0)):
        m.kotak("plastik:krem", (0, 0, 0), (0.46, 0.032, 0.18), 0.012)
        for z, n in ((-0.055, 12), (-0.022, 12), (0.011, 11), (0.044, 9)):
            for i in range(n):
                m.kotak("plastik:hitam" if i in (0, n - 1) else "plastik:putih", ((i - (n - 1) / 2) * 0.034, 0.024, z), (0.028, 0.016, 0.028), 0.006)
    # interkom
    with m.grup((0.22, 0.988, 0.02), (0, 165, 0)):
        m.prisma("cat:gelap", [(-0.07, 0), (0.09, 0), (0.05, 0.11), (-0.07, 0.11)], 0.28, "x", (0, 0, 0), 0.012)
        for k in range(7):
            m.kotak("karet", (-0.06, 0.028 + k * 0.011, 0.0877 - k * 0.0038), (0.11, 0.005, 0.004), 0.001)
        for i in range(2):
            for j in range(3):
                m.kotak("plastik:putih", (0.03 + j * 0.033, 0.04 + i * 0.033, 0.084 - i * 0.012), (0.026, 0.026, 0.014), 0.005)
        m.bola("led:r", (0.03, 0.107, 0.056), 0.008, 0.008, 0.006, 12, 8)
        m.pipa("baja", [(0.11, 0.11, -0.02), (0.12, 0.22, -0.02), (0.08, 0.27, 0.05)], 0.006, 0.03)
        m.bola("karet", (0.075, 0.28, 0.062), 0.022, 0.022, 0.03, 20, 14)
    # buku jaga terbuka + pena
    with m.grup((0.52, 0.99, -0.2), (0, 172, 0)):
        m.kotak("kulit", (0, 0.004, 0), (0.42, 0.008, 0.29), 0.003)
        for k in (-1, 1):
            m.prisma("kertas", [(k * 0.004, 0.008), (k * 0.196, 0.008), (k * 0.196, 0.02), (k * 0.05, 0.032)], 0.27, "z", (0, 0, 0), 0.002)
        m.teks("tinta", "BUKU JAGA\n22.10  pintu A2 aman\n23.40  ketukan 2x\n00.15  sda.", (0.11, 0.033, 0), 0.014, (-90, 0, 0))
        m.silinder("cat:biru", (-0.08, 0.036, 0.04), 0.006, 0.15, "z", 0.002, 16, rot=(0, 30, 0))
    # lampu meja
    m.profil("baja:kuningan", (0.92, 0, 0.14), [(0.085, 0.988), (0.082, 1.004), (0.03, 1.018), (0.014, 1.03)], 48)
    m.silinder("baja:kuningan", (0.92, 1.16, 0.14), 0.009, 0.28, "y", 0.001, 16)
    m.silinder("cat:hijau", (0.92, 1.31, 0.11), 0.06, 0.28, "x", 0.02)
    m.silinder("lampu:hangat", (0.92, 1.268, 0.11), 0.02, 0.22, "x", 0.004)
    m.profil("plastik:putih", (0.83, 0, -0.27), [(0.032, 0.988), (0.042, 0.995), (0.044, 1.085), (0.038, 1.085), (0.036, 1.0)], 40, "y", False)
    m.torus("plastik:putih", (0.878, 1.04, -0.27), 0.024, 0.0065, 32, 10, "z")
    m.silinder("kulit", (0.83, 1.07, -0.27), 0.037, 0.003, "y", 0)
    for i in range(5):
        x = -0.3 + i * 0.075
        m.torus("baja:kuningan", (x, 0.8, 0.37), 0.014, 0.003, 20, 6, "z")
        m.kotak("baja", (x, 0.76, 0.37), (0.008, 0.055, 0.003), 0.001)
        m.kotak("plastik:merah" if i % 2 else "plastik:kuning", (x, 0.725, 0.372), (0.028, 0.03, 0.004), 0.003)


@modul
def terminal_rec(m):
    # meja perekam: mesin pita reel-to-reel besar (gulungan 10 inci), meter VU, tuas transport,
    # mikrofon, headphone
    m.kotak("cat:gelap", (0, 0.45, -0.01), (0.7, 0.86, 0.46), 0.016)
    for x in (-0.31, 0.31):
        for z in (-0.2, 0.18):
            m.silinder("karet", (x, 0.012, z), 0.028, 0.024, "y", 0.004)
    m.kotak("kayu:tua", (0, 0.9, 0), (0.76, 0.045, 0.56), 0.01)
    for j in range(10):
        m.kotak("karet", (0, 0.18 + j * 0.03, 0.2215), (0.46, 0.011, 0.002), 0.001)
    m.kotak("kulit:hitam", (0, 1.29, -0.08), (0.64, 0.72, 0.24), 0.018)
    m.kotak("baja", (0, 1.3, 0.043), (0.6, 0.68, 0.01), 0.003)
    for x in (-0.155, 0.155):
        y = 1.47
        m.silinder("kulit:hitam", (x, y, 0.064), 0.076, 0.012, "z", 0.001)
        for dz in (0.056, 0.078):
            m.torus("baja:krom", (x, y, dz), 0.13, 0.006, 72, 8, "z")
            m.silinder("baja:krom", (x, y, dz), 0.042, 0.004, "z", 0.001)
            for k in range(3):
                a = math.radians(k * 120 + (20 if x > 0 else 55))
                m.prisma("baja:krom", [(math.cos(a - 0.35) * 0.038, math.sin(a - 0.35) * 0.038), (math.cos(a - 0.12) * 0.128, math.sin(a - 0.12) * 0.128),
                                       (math.cos(a + 0.12) * 0.128, math.sin(a + 0.12) * 0.128), (math.cos(a + 0.35) * 0.038, math.sin(a + 0.35) * 0.038)], 0.004, "z", (x, y, dz), 0.001)
        m.silinder("baja:gelap", (x, y, 0.086), 0.022, 0.02, "z", 0.004, 6)
    m.pipa("kulit", [(-0.21, 1.4, 0.064), (-0.11, 1.24, 0.066), (-0.04, 1.215, 0.066), (0.04, 1.215, 0.066), (0.11, 1.24, 0.066), (0.21, 1.4, 0.064)], 0.0035, 0.04)
    m.kotak("cat:hitam", (0, 1.2, 0.065), (0.11, 0.075, 0.034), 0.01)
    for x in (-0.085, 0.085):
        m.silinder("baja:krom", (x, 1.215, 0.072), 0.014, 0.05, "z", 0.003)
    for x in (-0.14, 0.14):
        m.kotak("cat:hitam", (x, 1.08, 0.052), (0.17, 0.11, 0.012), 0.005)
        m.kotak("led:a", (x, 1.08, 0.0588), (0.145, 0.085, 0.001), 0)
        m.kotak("tinta", (x - 0.01, 1.07, 0.0602), (0.002, 0.06, 0.0006), 0, (0, 0, 32 if x < 0 else -12))
        m.teks("tinta", "VU", (x, 1.055, 0.0602), 0.022)
    for i in range(5):
        x = -0.13 + i * 0.065
        m.kotak("plastik:merah" if i == 0 else "plastik:krem", (x, 0.98, 0.07), (0.052, 0.03, 0.055), 0.006)
    for x in (-0.25, 0.25):
        m.silinder("baja:krom", (x, 0.99, 0.062), 0.028, 0.026, "z", 0.006)
    m.profil("baja:gelap", (-0.22, 0, 0.19), [(0.055, 0.923), (0.05, 0.935), (0.012, 0.945)], 40)
    m.pipa("baja:krom", [(-0.22, 0.94, 0.19), (-0.22, 1.08, 0.19), (-0.19, 1.12, 0.21)], 0.006, 0.02)
    m.bola("baja", (-0.175, 1.135, 0.222), 0.034, 0.034, 0.045, 32, 20)
    for k in range(5):
        m.torus("baja:gelap", (-0.175, 1.135, 0.2 + k * 0.011), 0.031, 0.0022, 32, 6, "z")
    with m.grup((0.2, 0.925, 0.15), (0, 25, 0)):
        for s in (-1, 1):
            m.profil("plastik:hitam", (s * 0.085, 0, 0), [(0.045, 0.0), (0.052, 0.012), (0.04, 0.042), (0.015, 0.048)], 40)
            m.torus("kulit:hitam", (s * 0.085, 0.004, 0), 0.04, 0.012, 40, 10)
        m.pipa("kulit:hitam", [(-0.085, 0.048, 0), (-0.09, 0.02, -0.12), (0.09, 0.02, -0.12), (0.085, 0.048, 0)], 0.009, 0.07)
    m.teks("tinta:putih", "PEREKAM SONAR  R-7", (0, 0.82, 0.222), 0.03)


@modul
def case_hard(m):
    # koper instrumen kedap air: cangkang bersirip, seal, 2 pengait lipat, pegangan, katup tekanan
    for y, h, rd in ((0.082, 0.155, 0.05), (0.228, 0.105, 0.042)):
        m.kotak("plastik:hitam", (0, y, 0), (0.6, h, 0.4), rd, seg=6)
    m.kotak("karet", (0, 0.168, 0), (0.592, 0.014, 0.392), 0.004)
    for y in (0.152, 0.184):
        m.kotak("plastik:hitam", (0, y, 0), (0.628, 0.018, 0.428), 0.008)
    for x in (-0.23, -0.115, 0.115, 0.23):
        m.kotak("plastik:hitam", (x, 0.282, 0), (0.045, 0.014, 0.32), 0.006)
        for z in (-0.203, 0.203):
            m.kotak("plastik:hitam", (x, 0.078, z), (0.04, 0.12, 0.014), 0.006)
    for x in (-0.175, 0.175):
        m.kotak("plastik:oranye", (x, 0.172, 0.222), (0.072, 0.09, 0.018), 0.008)
        for y in (0.14, 0.205):
            m.silinder("baja", (x, y, 0.22), 0.006, 0.085, "x", 0.001, 16)
    m.pipa("karet", [(-0.085, 0.12, 0.2), (-0.075, 0.12, 0.262), (0.075, 0.12, 0.262), (0.085, 0.12, 0.2)], 0.013, 0.028)
    m.silinder("baja", (0, 0.06, 0.205), 0.02, 0.014, "z", 0.004, 8)
    for x in (-0.22, 0.22):
        m.silinder("baja:gelap", (x, 0.11, -0.215), 0.011, 0.09, "x", 0.002, 16)
    m.kotak("kertas", (0.0, 0.2835, -0.02), (0.15, 0.001, 0.09), 0)
    m.teks("tinta:merah", "RAHASIA\nSAMPEL S-3", (0.0, 0.2846, -0.02), 0.022, (-90, 0, 0))


@modul
def crate_l(m):
    # kontainer ISO mini 8 kaki: dinding gelombang, rangka profil, 8 sudut cor berlubang, pintu ganda
    def gel(L):
        pts, x, st = [(-L / 2, 0.0)], -L / 2, L / 14
        for _ in range(14):
            pts += [(x + st * 0.18, 0.0), (x + st * 0.34, 0.04), (x + st * 0.66, 0.04), (x + st * 0.82, 0.0)]
            x += st
        return pts + [(L / 2, 0.0), (L / 2, -0.012), (-L / 2, -0.012)]
    for s in (-1, 1):
        with m.grup((0, 0, s * 0.74), (0, 0 if s > 0 else 180, 0)):
            m.prisma("cat:biru", gel(2.2), 1.34, "y", (0, 0.8, 0), 0.004)
    with m.grup((-1.14, 0, 0), (0, -90, 0)):
        m.prisma("cat:biru", gel(1.4), 1.34, "y", (0, 0.8, 0), 0.004)
    with m.grup((1.16, 0, 0), (0, 90, 0)):
        for k in (-1, 1):
            m.kotak("cat:biru", (k * 0.355, 0.8, 0.0), (0.69, 1.34, 0.03), 0.006)
            for y in (0.35, 0.65, 0.95, 1.25):
                m.kotak("cat:biru", (k * 0.355, y, 0.018), (0.58, 0.09, 0.012), 0.006)
            for dx in (-0.13, 0.13):
                x = k * 0.355 + dx
                m.silinder("baja", (x, 0.8, 0.042), 0.016, 1.42, "y", 0.002)
                for y in (0.115, 0.5, 1.1, 1.485):
                    m.kotak("baja:gelap", (x, y, 0.035), (0.06, 0.035, 0.032), 0.005)
                m.kotak("baja", (x + k * 0.07, 0.76, 0.058), (0.16, 0.028, 0.014), 0.004)
                m.kotak("baja:gelap", (x + k * 0.14, 0.76, 0.05), (0.035, 0.055, 0.02), 0.004)
            for y in (0.3, 0.8, 1.3):
                m.silinder("baja:gelap", (k * 0.71, y, 0.02), 0.014, 0.12, "y", 0.002, 16)
        m.kotak("karet", (0, 0.8, 0.012), (0.018, 1.34, 0.014), 0.003)
        m.teks("tinta:putih", "NDRU 041775 3\n\nMAKS. 6.000 KG\nTARA  940 KG", (0.355, 1.12, 0.0265), 0.042)
    for y in (0.065, 1.535):
        for z in (-0.755, 0.755):
            m.kotak("cat:gelap", (0, y, z), (2.24, 0.1, 0.07), 0.008)
        for x in (-1.165, 1.165):
            m.kotak("cat:gelap", (x, y, 0), (0.07, 0.1, 1.44), 0.008)
    m.kotak("cat:biru", (0, 1.545, 0), (2.26, 0.03, 1.46), 0.004)
    for x in (-0.66, -0.22, 0.22, 0.66):
        m.kotak("cat:biru", (x, 1.57, 0), (0.24, 0.022, 1.3), 0.009)
    for x in (-1.16, 1.16):
        for z in (-0.755, 0.755):
            m.kotak("cat:gelap", (x, 0.8, z), (0.085, 1.4, 0.085), 0.008)
            for y in (0.06, 1.54):
                m.kotak("baja:gelap", (x, y, z), (0.13, 0.12, 0.11), 0.012)
                m.kotak("karet", (x, y, z + (0.0556 if z > 0 else -0.0556)), (0.064, 0.042, 0.002), 0.02)
                m.kotak("karet", (x + (0.0656 if x > 0 else -0.0656), y, z), (0.002, 0.042, 0.05), 0.02)
    m.teks("tinta:putih", "STASIUN NADIR  \u2022  LOGISTIK LAUT DALAM", (-0.05, 1.3, 0.7815), 0.085)
    m.kotak("cat:kuning", (0.6, 0.75, 0.781), (0.3, 0.2, 0.004), 0.002)
    m.teks("tinta", "\u26a0 ANGKAT DARI\nKEDUA SISI", (0.6, 0.75, 0.784), 0.03)


@modul
def motor_block(m):
    # motor listrik 3 fasa di monorel: rel profil I, troli kerek rantai, pengait, motor bersirip,
    # kotak terminal, tudung kipas berkisi, kaki pada palet baja
    for y, t in ((3.195, 0.028), (3.285, 0.028)):
        m.kotak("cat:kuning", (0, y, 0), (5.2, t, 0.2), 0.004)
    m.kotak("cat:kuning", (0, 3.24, 0), (5.2, 0.07, 0.022), 0.001)
    for x in (-2.57, 2.57):
        m.kotak("cat:hitam", (x, 3.21, 0), (0.06, 0.17, 0.22), 0.008)
    for x in (-1.8, -0.9, 0.9, 1.8):
        m.kotak("cat:hitam", (x, 3.24, 0.014), (0.012, 0.07, 0.006), 0)
    for z in (-0.125, 0.125):
        m.kotak("cat:kuning", (0.05, 3.11, z), (0.34, 0.17, 0.025), 0.02)
        for x in (-0.07, 0.17):
            m.silinder("baja:gelap", (x, 3.175, z * 0.62), 0.05, 0.05, "z", 0.008)
    m.silinder("cat:kuning", (0.05, 2.93, 0), 0.115, 0.3, "x", 0.04)
    m.kotak("cat:hitam", (0.05, 2.93, 0.11), (0.16, 0.09, 0.02), 0.006)
    m.teks("tinta:putih", "KEREK 2 TON", (0.05, 2.93, 0.122), 0.022)
    for x in (0.0, 0.1):
        m.pipa("baja:gelap", [(x, 3.08, 0), (x, 3.0, 0)], 0.012)
    for x in (0.0, 0.1):
        m.rantai("baja", (x, 2.82, 0), (x, 2.24, 0), 0.034, 0.0095)
    m.rantai("baja:tua", (0.2, 2.86, 0.09), (0.2, 1.95, 0.09), 0.022, 0.0055)
    m.kotak("cat:kuning", (0.05, 2.2, 0), (0.2, 0.11, 0.09), 0.03)
    m.pipa("baja:tua", [(0.05, 2.15, 0), (0.05, 2.07, 0), (0.1, 2.02, 0), (0.05, 1.97, 0), (0.0, 2.01, 0)], 0.022, 0.035)
    for x in (-0.36, 0.42):
        m.torus("baja:tua", (x, 1.93, 0), 0.045, 0.012, 32, 10, "z")
        m.pipa("kanvas:biru", [(0.05, 1.99, 0), (x, 1.93, 0)], 0.016)
    # badan motor
    y = 1.42
    m.silinder("cat:hijau", (-0.02, y, 0), 0.4, 1.0, "x", 0.02, 72)
    for i in range(36):
        a = i * math.tau / 36
        if 1.2 < a < 1.95:
            continue
        with m.grup((-0.02, y, 0), (math.degrees(a), 0, 0)):
            m.kotak("cat:hijau", (0, 0.43, 0), (0.94, 0.085, 0.016), 0.006)
    m.profil("cat:hijau", (0, y, 0), [(0.46, 0.48), (0.47, 0.53), (0.47, 0.6), (0.36, 0.66), (0.17, 0.69), (0.15, 0.76)], 64, "x")
    for i in range(8):
        a = i * math.tau / 8 + 0.39
        m.silinder("baja:tua", (0.61, y + math.sin(a) * 0.4, math.cos(a) * 0.4), 0.028, 0.035, "x", 0.004, 6)
    m.silinder("baja:krom", (0.95, y, 0), 0.085, 0.4, "x", 0.01)
    m.kotak("baja", (1.04, y + 0.084, 0), (0.16, 0.02, 0.03), 0.003)
    m.silinder("baja:gelap", (1.18, y, 0), 0.04, 0.07, "x", 0.008, 6)
    m.profil("cat:gelap", (0, y, 0), [(0.46, -0.52), (0.485, -0.56), (0.485, -0.84), (0.45, -0.89)], 64, "x", False)
    for R in (0.1, 0.19, 0.28, 0.37, 0.45):
        m.torus("baja:gelap", (-0.89, y, 0), R, 0.011, 64, 8, "x")
    for i in range(8):
        a = i * math.tau / 8
        m.pipa("baja:gelap", [(-0.897, y, 0), (-0.897, y + math.sin(a) * 0.455, math.cos(a) * 0.455)], 0.009)
    m.silinder("cat:hitam", (-0.82, y, 0), 0.14, 0.05, "x", 0.01)
    m.kotak("cat:hijau", (-0.05, y + 0.47, 0), (0.36, 0.16, 0.3), 0.025)
    for dx in (-0.14, 0.14):
        for dz in (-0.11, 0.11):
            m.sekrup((-0.05 + dx, y + 0.553, dz), 0.016, "y")
    for dx in (-0.08, 0.08):
        m.silinder("baja:gelap", (-0.05 + dx, y + 0.47, -0.175), 0.038, 0.05, "z", 0.006, 8)
        m.pipa("karet", [(-0.05 + dx, y + 0.47, -0.2), (-0.05 + dx * 2, y + 0.45, -0.45), (-0.55 + dx, y - 0.1, -0.56), (-0.7 + dx, 0.9, -0.55)], 0.026, 0.2)
    m.kotak("baja:kuningan", (0.12, y + 0.06, 0.475), (0.3, 0.17, 0.008), 0.002)
    m.teks("tinta", "MOTOR 3~  55 kW\n440 V  60 Hz  1780 rpm\nIP68   NADIR-EM 0551", (0.12, y + 0.06, 0.481), 0.022)
    for x in (-0.3, 0.3):
        m.prisma("cat:hijau", [(-0.36, 0.91), (0.36, 0.91), (0.36, 0.96), (0.2, 1.08), (-0.2, 1.08), (-0.36, 0.96)], 0.12, "x", (x, 0, 0), 0.012)
        for z in (-0.3, 0.3):
            m.baut("baja:tua", (x, 0.962, z), 0.028, "y")
    m.kotak("baja:gelap", (0, 0.875, 0), (1.45, 0.07, 0.86), 0.01)
    for x in (-0.6, 0.6):
        for z in (-0.32, 0.32):
            m.torus("cat:kuning", (x, 0.93, z), 0.04, 0.012, 32, 10, "z")
        m.kotak("cat:hitam", (x, 0.815, 0), (0.1, 0.05, 0.84), 0.006)


def _tangki(m, rad, h, pecah=False):
    """tangki spesimen: alas instrumen, silinder kaca tebal dengan cincin flensa & batang pengikat, kubah bejana tekan"""
    seg = 96
    m.profil("cat:gelap", (0, 0, 0), [(rad + 0.24, 0.0), (rad + 0.25, 0.04), (rad + 0.22, 0.09), (rad + 0.12, 0.12), (rad + 0.11, 0.26), (rad + 0.14, 0.28), (rad + 0.14, 0.33), (rad, 0.34)], seg)
    n = max(12, int(rad * 14))
    for y, R in ((0.345, rad + 0.09), (0.3 + h + 0.03, rad + 0.09)):
        for i in range(n):
            a = i * math.tau / n
            m.silinder("baja:tua", (math.cos(a) * R, y, math.sin(a) * R), 0.03, 0.05, "y", 0.005, 6)
    top = 0.3 + h
    if not pecah:
        m.profil("kaca:tangki", (0, 0, 0), [(rad, 0.33), (rad, top), (rad - 0.035, top), (rad - 0.035, 0.33), (rad, 0.33)], seg, "y", False)
        m.profil("cairan", (0, 0, 0), [(0.001, 0.345), (rad - 0.05, 0.345), (rad - 0.05, 0.3 + h * 0.91), (0.001, 0.3 + h * 0.91)], seg, "y", False)
    m.profil("cat:gelap", (0, 0, 0), [(rad, top - 0.01), (rad + 0.14, top), (rad + 0.14, top + 0.05), (rad + 0.11, top + 0.07), (rad + 0.11, top + 0.13), (rad + 0.02, top + 0.15),
                                      (rad * 0.82, top + 0.24), (rad * 0.55, top + 0.3), (rad * 0.25, top + 0.335), (0.001, top + 0.345)], seg, "y", False)
    for i in range(8 if rad > 1.3 else 6):
        a = i * math.tau / (8 if rad > 1.3 else 6) + math.pi / 12
        x, z = math.cos(a) * (rad + 0.075), math.sin(a) * (rad + 0.075)
        m.silinder("baja", (x, 0.3 + h / 2 + 0.02, z), 0.024, h + 0.08, "y", 0.003, 24)
        for y in (0.42, top - 0.08):
            m.silinder("baja:gelap", (x, y, z), 0.045, 0.09, "y", 0.008, 6)
    m.torus("baja:gelap", (0, 0.3 + h * 0.5, 0), rad + 0.028, 0.022, seg, 12)
    # pipa sirkulasi atas
    for i in range(3):
        a = i * math.tau / 3 + 0.5
        x, z = math.cos(a) * rad * 0.5, math.sin(a) * rad * 0.5
        atas = top + 0.29
        flens(m, (x, atas, z), 0.13, 0.05, "y", "cat:gelap")
        if 4.6 - atas > 0.1:
            m.silinder("cat:abu", (x, (atas + 4.6) / 2, z), 0.065, 4.6 - atas, "y", 0.002)
            yy = atas + (4.6 - atas) * 0.55
            flens(m, (x, yy, z), 0.11, 0.045, "y", "cat:abu")
            if i == 0 and 4.6 - atas > 0.35:
                m.silinder("cat:abu", (x, yy + 0.09, z + 0.09), 0.03, 0.12, "z", 0.004)
                roda(m, (x, yy + 0.09, z + 0.17), 0.09, "z", "cat:merah", 4)
    # konsol instrumen di kaki
    with m.grup((0, 0, rad + 0.24)):
        m.prisma("cat:abu", [(-0.08, 0.02), (0.12, 0.02), (0.12, 0.52), (0.02, 0.68), (-0.08, 0.68)], 0.56, "x", (0, 0, 0), 0.014)
        meter(m, -0.14, 0.4, 0.122, 0.09, -30, "bar")
        meter(m, 0.08, 0.4, 0.122, 0.09, 40, "\u00b0C")
        for i, c in enumerate("gga"):
            m.bola("led:" + c, (-0.2 + i * 0.06, 0.2, 0.121), 0.016, 0.016, 0.012, 20, 10)
        m.silinder("plastik:merah", (0.18, 0.2, 0.135), 0.033, 0.035, "z", 0.01)
        with m.grup((0, 0.602, 0.07), (-32, 0, 0)):
            m.kotak("kertas", (0, 0, 0), (0.34, 0.085, 0.004), 0.001)
            m.teks("tinta", "SPESIMEN  S-%d" % int(rad * 3), (0, 0, 0.003), 0.04)
    for s in (-1, 1):
        a = math.pi / 2 + s * 0.45
        x, z = math.cos(a) * (rad + 0.16), math.sin(a) * (rad + 0.16)
        m.pipa("karet", [(s * 0.27, 0.3, rad + 0.24), (x * 1.06, 0.34, z * 1.06), (x * 1.08, 0.04, z * 1.08), (x * 1.3, 0.04, z * 0.9)], 0.033, 0.14)


@modul
def tank_s(m):
    _tangki(m, 0.8, 3.2)


@modul
def tank_m(m):
    _tangki(m, 1.3, 3.6)


@modul
def tank_l(m):
    _tangki(m, 2.0, 3.9)


@modul
def tank_l_broken(m):
    rad, h = 2.0, 3.9
    _tangki(m, rad, h, True)
    r = m.rng
    seg = 30
    for i in range(seg):     # kaca pecah bergerigi, terbuka ke depan
        a0, a1 = i * math.tau / seg, (i + 1) * math.tau / seg
        am = (a0 + a1) / 2
        depan = max(0.0, math.sin(am))
        bawah = 0.34 + r.uniform(0.15, 0.5) + (0.0 if depan > 0.6 else 1.0)
        atas = 0.3 + h - r.uniform(0.15, 0.5) - (0.0 if depan > 0.6 else 1.0)
        for y0, y1, tip in ((0.33, bawah, bawah + r.uniform(0.1, 0.55) * (1 - depan * 0.7)), (atas, 0.3 + h, atas - r.uniform(0.1, 0.55) * (1 - depan * 0.7))):
            if depan > 0.93:
                continue
            tepi = y1 if y0 < 1 else y0
            dasar = y0 if y0 < 1 else y1
            p = lambda a, y: Vector((math.cos(a) * rad, y, math.sin(a) * rad))
            vs = [p(a0, dasar), p(a1, dasar), p(a1, tepi), p(am + r.uniform(-0.05, 0.05), tip), p(a0, tepi)]
            me = bpy.data.meshes.new("kaca")
            me.from_pydata(vs, [], [list(range(5))])
            o = m._obj("kaca:kotor", me, Matrix())
            o.modifiers.new("tebal", "SOLIDIFY").thickness = 0.03
    for i in range(46):
        a, d = r.uniform(0.4, 2.7), r.uniform(rad + 0.2, rad + 1.5)
        uk = r.uniform(0.04, 0.2)
        k = r.randint(3, 5)
        m.prisma("kaca:kotor", [(math.cos(j * math.tau / k) * uk * r.uniform(0.4, 1), math.sin(j * math.tau / k) * uk * r.uniform(0.4, 1)) for j in range(k)], 0.025, "y",
                 (math.cos(a) * d, 0.015, math.sin(a) * d * 0.92), 0.003, (r.uniform(-6, 6), r.uniform(0, 360), 0))
    for i in range(5):       # selang penyangga putus
        a = r.uniform(0, math.tau)
        x, z = math.cos(a) * rad * 0.35, math.sin(a) * rad * 0.35
        m.pipa("karet", [(x, 0.3 + h, z), (x * 1.4, 2.8 - r.uniform(0, 0.6), z * 1.4), (x * 1.1 + r.uniform(-0.3, 0.3), 1.6 - r.uniform(0, 0.7), z * 1.3 + 0.3)], 0.035, 0.7)


@modul
def pump_main(m):
    # pompa sirkulasi vertikal raksasa: pondasi beton berbaut angkur, rumah keong, motor vertikal bersirip,
    # pipa hisap/tekan berflensa dengan katup, panel kontrol, tangga servis & pegangan
    m.kotak("beton", (0, 0.15, 0), (4.4, 0.3, 4.4), 0.03)
    for x in (-1.95, 1.95):
        for z in (-1.95, 1.95):
            m.silinder("baja:tua", (x, 0.33, z), 0.09, 0.06, "y", 0.008, 6)
            m.silinder("baja:tua", (x, 0.4, z), 0.04, 0.12, "y", 0.004, 16)
    m.profil("cat:toska", (0, 0, 0), [(1.5, 0.3), (1.58, 0.36), (1.58, 0.48), (1.2, 0.52), (1.2, 0.62), (1.62, 0.82), (1.8, 1.15), (1.78, 1.5), (1.55, 1.82), (1.15, 1.95)], 96)
    flens(m, (0, 2.01, 0), 1.38, 0.13, "y", "cat:toska", 24)
    m.profil("cat:toska", (0, 0, 0), [(1.0, 2.08), (0.82, 2.4), (0.62, 2.75), (0.6, 3.1)], 72)
    for i in range(8):
        a = i * math.tau / 8 + 0.39
        with m.grup((0, 2.08, 0), (0, math.degrees(a), 0)):
            m.prisma("cat:toska", [(0.75, 0), (1.28, 0), (0.62, 0.95), (0.55, 0.95)], 0.07, "z", (0, 0, 0), 0.012)
    flens(m, (0, 3.2, 0), 0.98, 0.14, "y", "cat:kuning", 16)
    m.silinder("baja:krom", (0, 3.42, 0), 0.2, 0.3, "y", 0.02)
    for a in range(4):
        with m.grup((0, 3.42, 0), (0, a * 90 + 45, 0)):
            m.kotak("cat:kuning", (0, 0, 0.56), (0.1, 0.44, 0.1), 0.02)
    flens(m, (0, 3.68, 0), 0.98, 0.1, "y", "cat:kuning", 16)
    m.silinder("cat:kuning", (0, 4.75, 0), 0.88, 2.04, "y", 0.03, 96)
    for i in range(48):
        a = i * math.tau / 48
        with m.grup((0, 4.75, 0), (0, math.degrees(a), 0)):
            if not 0.1 < a < 0.8:
                m.kotak("cat:kuning", (0, 0, 0.93), (0.028, 1.86, 0.11), 0.008)
    m.profil("cat:gelap", (0, 0, 0), [(1.02, 5.77), (1.06, 5.85), (1.06, 6.35), (0.95, 6.5), (0.5, 6.6), (0.001, 6.62)], 96, "y", False)
    for k in range(5):
        m.torus("baja:gelap", (0, 5.9 + k * 0.09, 0), 1.065, 0.018, 96, 8)
    m.torus("baja:tua", (0, 6.72, 0), 0.16, 0.04, 48, 12, "z")
    with m.grup((0, 0, 0), (0, 26, 0)):
        m.kotak("cat:kuning", (0, 4.9, 1.02), (0.6, 0.8, 0.3), 0.05)
        m.kotak("baja:kuningan", (0, 4.95, 1.175), (0.42, 0.28, 0.01), 0.003)
        m.teks("tinta", "POMPA SIRKULASI P-1\n3~  315 kW  6,6 kV\n2400 m\u00b3/jam\nNADIR HIDRAULIK", (0, 4.95, 1.182), 0.035)
        m.pipa("karet", [(0.1, 4.5, 1.05), (0.15, 3.9, 1.35), (0.5, 2.6, 1.7), (0.9, 0.6, 1.95), (1.4, 0.34, 2.0)], 0.07, 0.35)
    # pipa: dua hisap (samping) dan satu tekan (depan)
    for s in (-1, 1):
        m.silinder("cat:abu", (s * 2.45, 1.2, 0), 0.52, 1.5, "x", 0.01, 64)
        for x in (1.72, 3.15):
            flens(m, (s * x, 1.2, 0), 0.7, 0.14, "x", "cat:abu", 16)
        m.pipa("cat:abu", [(s * 3.2, 1.2, 0), (s * 4.75, 1.2, 0), (s * 5.02, 0.85, 0), (s * 5.02, 0.06, 0)], 0.5, 0.75)
        flens(m, (s * 5.02, 0.07, 0), 0.55, 0.14, "y", "cat:abu", 14)
        flens(m, (s * 3.9, 1.2, 0), 0.68, 0.14, "x", "cat:abu", 16)
        m.silinder("cat:abu", (s * 3.9, 1.95, 0), 0.16, 0.5, "y", 0.02)
        roda(m, (s * 3.9, 2.28, 0), 0.42, "y")
        for x in (2.45, 4.5):
            m.kotak("cat:hitam", (s * x, 0.36, 0), (0.22, 0.72, 0.8), 0.03)
        m.teks("tinta:putih", "HISAP %s  \u25ba" % ("A" if s < 0 else "B"), (s * 2.45, 1.2, 0.522), 0.14)
    m.silinder("cat:toska", (0, 1.15, 2.2), 0.55, 1.1, "z", 0.01, 64)
    for z in (1.72, 2.72):
        flens(m, (0, 1.15, z), 0.74, 0.14, "z", "cat:toska", 16)
    m.pipa("cat:toska", [(0, 1.15, 2.75), (0, 1.15, 3.9), (0, 0.85, 4.5), (0, 0.06, 4.5)], 0.52, 0.7)
    flens(m, (0, 0.07, 4.5), 0.57, 0.14, "y", "cat:toska", 14)
    m.silinder("cat:toska", (0, 2.0, 3.35), 0.17, 0.6, "y", 0.02)
    roda(m, (0, 2.38, 3.35), 0.45, "y")
    meter(m, 0.34, 2.05, 2.28, 0.16, 35, "bar", "baja:kuningan")
    m.pipa("baja:kuningan", [(0.34, 1.9, 2.24), (0.34, 1.65, 2.2)], 0.022)
    # pegangan & tangga servis
    for i in range(20):
        a = i * math.tau / 20
        x, z = math.cos(a) * 2.05, math.sin(a) * 2.05
        if abs(z) < 0.85 and abs(x) > 1 or z > 1.5 and abs(x) < 0.9:
            continue
        m.silinder("cat:kuning", (x, 0.85, z), 0.028, 1.1, "y", 0.003, 16)
        for y in (0.9, 1.38):
            m.bola("cat:kuning", (x, y, z), 0.035, 0.035, 0.035, 12, 8)
    for a0, a1 in ((2.6, 3.0), (3.9, 5.5), (0.45, 0.65)):
        pass
    for y in (0.9, 1.38):
        for a0, a1 in ((math.radians(36), math.radians(54)), (math.radians(126), math.radians(144)), (math.radians(216), math.radians(324))):
            m.pipa("cat:kuning", [(math.cos(a0 + (a1 - a0) * k / 16) * 2.05, y, math.sin(a0 + (a1 - a0) * k / 16) * 2.05) for k in range(17)], 0.024)
    # panel kontrol lokal
    with m.grup((2.35, 0.3, -1.55), (0, 145, 0)):
        m.kotak("cat:abu", (0, 0.72, 0), (0.7, 1.1, 0.28), 0.02)
        m.kotak("cat:hitam", (0, 0.08, 0), (0.6, 0.16, 0.22), 0.01)
        for x, c in ((-0.18, "g"), (0.0, "a"), (0.18, "r")):
            m.bola("led:" + c, (x, 1.12, 0.14), 0.03, 0.03, 0.02, 20, 10)
        meter(m, -0.14, 0.9, 0.14, 0.11, -15, "A")
        meter(m, 0.14, 0.9, 0.14, 0.11, 50, "rpm")
        for x, c in ((-0.15, "plastik:hijau"), (0.15, "plastik:merah")):
            m.silinder(c, (x, 0.62, 0.16), 0.055, 0.05, "z", 0.014)
            m.torus("baja:krom", (x, 0.62, 0.142), 0.068, 0.01, 40, 10, "z")
        m.teks("tinta", "START              STOP", (0, 0.52, 0.1415), 0.03)


def _brankas(m, c, tertutup):
    """pintu lemari besi arsip: pelat tebal bertingkat, roda 3 jari, kunci kombinasi, baut pengunci, engsel besar"""
    cx, cy, cz = c
    m.kotak("cat:hijau", (cx, cy, cz - 0.01), (1.8, 2.0, 0.12), 0.02)
    m.kotak("cat:hijau", (cx, cy, cz + 0.064), (1.62, 1.82, 0.028), 0.01)
    m.kotak("baja:kuningan", (cx, cy, cz + 0.079), (1.5, 1.7, 0.004), 0.001)
    m.kotak("cat:hijau", (cx, cy, cz + 0.083), (1.46, 1.66, 0.006), 0.001)
    z = cz + 0.086
    hx, hy = cx - 0.05, cy - 0.12
    m.silinder("baja:krom", (hx, hy, z + 0.012), 0.14, 0.024, "z", 0.006)
    m.silinder("baja:krom", (hx, hy, z + 0.05), 0.055, 0.06, "z", 0.014)
    for i in range(3):
        a = i * math.tau / 3 + math.pi / 2
        x, y = hx + math.cos(a) * 0.3, hy + math.sin(a) * 0.3
        m.silinder("baja:krom", ((hx + x) / 2, (hy + y) / 2, z + 0.056), 0.017, 0.3, "y", 0.002, 24, rot=(0, 0, math.degrees(a) - 90))
        m.bola("baja:krom", (x, y, z + 0.056), 0.036, 0.036, 0.036, 32, 20)
    ky = cy + 0.42
    m.silinder("baja:krom", (hx, ky, z + 0.008), 0.125, 0.016, "z", 0.003)
    m.silinder("plastik:hitam", (hx, ky, z + 0.026), 0.098, 0.028, "z", 0.004, 64)
    m.silinder("baja:krom", (hx, ky, z + 0.052), 0.042, 0.03, "z", 0.008)
    for i in range(50):
        a = i * math.tau / 50
        m.kotak("tinta:putih", (hx + math.cos(a) * 0.082, ky + math.sin(a) * 0.082, z + 0.0405), (0.014 if i % 5 == 0 else 0.008, 0.0018, 0.0006), 0, (0, 0, math.degrees(a)))
        if i % 10 == 0:
            m.teks("tinta:putih", str(i), (hx + math.cos(a) * 0.063, ky + math.sin(a) * 0.063, z + 0.0408), 0.015)
    m.teks("baja:kuningan", "NADIR  ARSIP", (cx, cy + 0.68, z + 0.002), 0.09)
    m.teks("baja:kuningan", "No. 0001 \u2022 AKSES TERBATAS", (cx, cy - 0.64, z + 0.002), 0.045)
    m.bola("led:" + ("r" if tertutup else "g"), (cx + 0.55, cy + 0.45, z + 0.004), 0.022, 0.022, 0.012, 20, 10)
    for y in (-0.68, 0.68):
        m.silinder("baja", (cx - 0.9, cy + y, cz + 0.05), 0.055, 0.26, "y", 0.012)
        for k in (-0.145, 0.145):
            m.bola("baja", (cx - 0.9, cy + y + k, cz + 0.05), 0.045, 0.03, 0.045, 24, 12)
        m.kotak("cat:hijau", (cx - 0.73, cy + y, cz + 0.092), (0.3, 0.11, 0.018), 0.008)
        for x in (-0.66, -0.78):
            m.baut("baja", (cx + x, cy + y, cz + 0.104), 0.018)
    for i in range(5):
        m.silinder("baja:krom", (cx + 0.9, cy - 0.72 + i * 0.36, cz), 0.042, 0.07 if tertutup else 0.02, "x", 0.008)
    if not tertutup:
        m.kotak("baja", (cx, cy, cz - 0.074), (1.45, 1.65, 0.008), 0.002)
        for y in (-0.54, -0.18, 0.18, 0.54):
            m.kotak("baja:krom", (cx + 0.3, cy + y, cz - 0.086), (0.9, 0.05, 0.016), 0.003)
        m.kotak("baja", (cx - 0.15, cy, cz - 0.088), (0.08, 1.35, 0.018), 0.003)
        m.silinder("baja:kuningan", (cx - 0.15, cy - 0.05, cz - 0.096), 0.16, 0.012, "z", 0.002)


@modul
def safe_door_closed(m):
    _brankas(m, (0, 1.1, 0.5), True)


@modul
def safe_door_open(m):
    with m.grup((-0.93, 1.1, 0.46), (0, -104, 0)):
        _brankas(m, (0.95, 0, 0), False)


@modul
def safe_body(m):
    m.kotak("cat:hijau", (0, 2.15, -0.005), (2.04, 0.11, 0.89), 0.02)
    m.kotak("cat:hijau", (0, 0.055, -0.005), (2.04, 0.11, 0.89), 0.02)
    for x in (-0.955, 0.955):
        m.kotak("cat:hijau", (x, 1.1, -0.005), (0.11, 2.0, 0.89), 0.016)
    m.kotak("cat:hijau", (0, 1.1, -0.405), (1.82, 2.0, 0.09), 0.006)
    m.kotak("lampu:hangat", (0, 2.082, 0.16), (1.5, 0.022, 0.05), 0.004)
    for y in (0.6, 1.1, 1.6):
        m.kotak("baja", (0, y, -0.05), (1.8, 0.022, 0.62), 0.003)
        m.kotak("baja:kuningan", (0, y - 0.012, 0.264), (1.8, 0.03, 0.012), 0.002)
    for y in (2.145, 0.06):
        m.kotak("baja:kuningan", (0, y, 0.442), (1.86, 0.018, 0.006), 0.001)
    r = m.rng
    for y0 in (0.612, 1.112):
        x = -0.86
        while x < 0.0:
            w, h = r.uniform(0.06, 0.085), r.uniform(0.31, 0.4)
            warna = r.choice(["cat:biru", "cat:merah", "cat:hitam", "cat:hijau", "kardus"])
            miring = 0 if x < -0.12 else -11
            m.kotak(warna, (x + w / 2, y0 + h / 2, -0.06), (w - 0.006, h, 0.31), 0.006, (0, 0, miring))
            if not miring:
                m.kotak("kertas", (x + w / 2, y0 + h * 0.66, 0.0965), (w * 0.62, 0.1, 0.001), 0)
                m.torus("baja", (x + w / 2, y0 + h * 0.2, 0.096), 0.013, 0.003, 20, 6, "z")
            x += w + 0.006
    for i in range(3):
        x = 0.3 + i * 0.22
        m.profil("kaca:kotor", (x, 0, -0.08), [(0.07, 1.112), (0.078, 1.125), (0.078, 1.3), (0.05, 1.335), (0.05, 1.36)], 40)
        m.silinder("baja", (x, 1.373, -0.08), 0.056, 0.028, "y", 0.004)
        m.bola("kulit" if i != 1 else "karet:abu", (x, 1.19, -0.08), 0.035, 0.06, 0.03, 16, 12)
        m.kotak("kertas", (x, 1.17, 0.001), (0.07, 0.045, 0.001), 0)
    for i in range(6):
        m.kotak("kertas", (0.5, 0.63 + i * 0.022, -0.06), (0.36, 0.018, 0.27), 0.002, (0, r.uniform(-10, 10), 0))
    for x, c in ((0.25, "baja:kuningan"), (0.34, "baja:kuningan"), (0.45, "baja:krom")):
        m.silinder(c, (x, 1.625, 0.0), 0.03, 0.03, "y", 0.003)
    m.kotak("cat:hitam", (0.62, 1.69, -0.08), (0.34, 0.15, 0.26), 0.02)
    m.kotak("baja:krom", (0.62, 1.71, 0.055), (0.06, 0.035, 0.014), 0.004)
    for i in range(10):
        m.kotak("cat:kuning" if i % 4 == 0 else "cat:gelap", (-0.55 + (i % 5) * 0.17, 1.63 + (i // 5) * 0.075, -0.06), (0.15, 0.065, 0.3), 0.006)
    m.kotak("plastik:hitam", (0.0, 0.26, -0.07), (0.9, 0.28, 0.45), 0.04, seg=4)
    m.teks("tinta:putih", "FILM MIKRO 1979-1984", (0.0, 0.28, 0.157), 0.04)


@modul
def ladder_wall(m):
    # tangga darurat: dua tiang pipa, anak tangga bergerigi, braket dinding berbaut
    for x in (-0.228, 0.228):
        m.pipa("cat:kuning", [(x, 0.0, 0.02), (x, 1.98, 0.02)], 0.022)
        for y in (0.006, 1.99):
            m.bola("karet", (x, y, 0.02), 0.024, 0.012, 0.024, 20, 10)
        for y in (0.12, 1.0, 1.86):
            m.kotak("baja:gelap", (x, y, -0.008), (0.03, 0.03, 0.04), 0.004)
            m.kotak("baja:gelap", (x, y, -0.027), (0.044, 0.1, 0.006), 0.002)
            for dy in (-0.033, 0.033):
                m.baut("baja", (x, y + dy, -0.022), 0.008)
    for i in range(7):
        y = 0.18 + i * 0.28
        m.silinder("baja:tua", (0, y, 0.02), 0.014, 0.456, "x", 0.001)
        for k in range(11):
            m.torus("baja", (-0.15 + k * 0.03, y, 0.02), 0.0145, 0.0022, 24, 6, "x")


@modul
def sub_mini(m):
    # kapal selam mini: model yang sudah dibuat sebelumnya untuk proyek ini (diimpor apa adanya)
    f = "D:/MAGANG/jibril/NEREVOID/ASSET/PERABOT/sub_mini_asli.glb"
    if not os.path.exists(f):
        return
    ada = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    baru = [o for o in bpy.data.objects if o not in ada]
    bpy.context.view_layer.update()
    dunia = {o: o.matrix_world.copy() for o in baru}
    for o in baru:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        m.col.objects.link(o)
    for o in baru:
        o.parent = None
        o.matrix_world = dunia[o]
