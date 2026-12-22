"""Dek A: transfer, dok, pos jaga, simpang, kontrol."""
import math
from mathutils import Vector

M = {}


def modul(f):
    M[f.__name__] = f
    return f


@modul
def bunk_stool(m):
    # bangku bengkel: dudukan kayu bubut, pelat dudukan bersekrup, empat kaki pipa, cincin pijak dilas
    m.profil("kayu", (0, 0, 0), [(0.19, 0.432), (0.212, 0.437), (0.22, 0.447), (0.22, 0.468), (0.213, 0.477), (0.196, 0.48), (0.12, 0.474), (0.04, 0.472)])
    m.silinder("baja:gelap", (0, 0.426, 0), 0.15, 0.012)
    for i in range(4):
        a = i * math.tau / 4 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        m.sekrup((c * 0.125, 0.419, s * 0.125), 0.009, "y")
        m.pipa("cat:abu", [(c * 0.105, 0.425, s * 0.105), (c * 0.19, 0.034, s * 0.19)], 0.0165)
        m.torus("baja:gelap", (c * 0.107, 0.415, s * 0.107), 0.019, 0.0045, 24, 8)
        m.profil("karet", (c * 0.19, 0, s * 0.19), [(0.024, 0.0), (0.027, 0.006), (0.022, 0.04), (0.018, 0.045)], 32)
        m.torus("baja:tua", (c * 0.1655, 0.147, s * 0.1655), 0.018, 0.004, 24, 8)
    m.torus("cat:abu", (0, 0.147, 0), 0.165, 0.0105, 72, 12)


@modul
def diving_suit(m):
    # baju selam berat (tipe helm tembaga): helm berjendela, pelat dada 12 baut, kanvas berkerut,
    # sabuk pemberat timah, sepatu timah, tabung dan selang
    Y = "kanvas"
    m.kerut(m.profil(Y, (0, 0, 0), [(0.14, 0.79), (0.172, 0.87), (0.158, 0.97), (0.162, 1.03), (0.155, 1.08), (0.19, 1.16), (0.185, 1.21), (0.215, 1.28), (0.222, 1.37), (0.208, 1.45), (0.15, 1.52)], 40), 0.012, 14, 2)
    for s in (-1, 1):
        kaki = [(0.066, 0.14), (0.085, 0.19), (0.079, 0.25), (0.09, 0.3), (0.083, 0.36), (0.074, 0.41), (0.086, 0.45), (0.095, 0.5), (0.078, 0.53), (0.094, 0.58), (0.087, 0.67), (0.1, 0.74), (0.097, 0.86), (0.078, 0.94)]
        m.kerut(m.profil(Y, (s * 0.102, 0, 0), kaki, 32), 0.012, 17, 2)
        lengan = [(s * 0.165, 1.44, 0.0), (s * 0.285, 1.31, 0.0), (s * 0.33, 1.13, 0.0), (s * 0.352, 0.98, 0.02), (s * 0.36, 0.86, 0.035)]
        m.pipa(Y, lengan, 0.058, 0.07)
        for p, R in (((s * 0.298, 1.27, 0), 0.062), ((s * 0.318, 1.19, 0), 0.06), ((s * 0.332, 1.115, 0.001), 0.059), ((s * 0.345, 1.035, 0.014), 0.058), ((s * 0.355, 0.95, 0.025), 0.057)):
            m.torus(Y, p, R, 0.0115, 32, 10, "y", (0, 0, s * -9))
        m.profil("baja:kuningan", (s * 0.36, 0, 0.035), [(0.052, 0.845), (0.066, 0.852), (0.066, 0.872), (0.055, 0.882)], 40)
        for k in range(6):
            a = k * math.tau / 6
            m.silinder("baja", (s * 0.36 + math.cos(a) * 0.062, 0.877, 0.035 + math.sin(a) * 0.062), 0.006, 0.012, "y", 0.001, 8)
        m.profil("karet", (s * 0.362, 0, 0.04), [(0.045, 0.85), (0.04, 0.80), (0.046, 0.775), (0.044, 0.75)], 24)
        for k in range(4):    # jari
            z = 0.012 + k * 0.02
            m.pipa("karet", [(s * 0.362, 0.77, z), (s * 0.365, 0.715, z + 0.004), (s * 0.355, 0.685, z + 0.006)], 0.0105, 0.03)
        m.pipa("karet", [(s * 0.345, 0.79, 0.07), (s * 0.32, 0.755, 0.09), (s * 0.315, 0.725, 0.092)], 0.013, 0.02)
        # sepatu: sol timah, badan kulit, tudung kuningan, tali
        x = s * 0.105
        m.kotak("baja:timah", (x, 0.028, 0.035), (0.17, 0.056, 0.31), 0.018)
        m.kotak("kulit", (x, 0.1, 0.012), (0.148, 0.095, 0.245), 0.045, seg=5)
        m.kotak("baja:kuningan", (x, 0.082, 0.148), (0.146, 0.066, 0.075), 0.03, seg=5)
        for k in range(5):
            m.baut("baja:kuningan", (x - 0.064 + k * 0.032, 0.04, 0.191), 0.006, "z", False)
        for z in (-0.045, 0.015, 0.07):
            m.kotak("kulit:hitam", (x, 0.15, z), (0.156, 0.016, 0.026), 0.005)
            m.kotak("baja", (x + s * 0.079, 0.14, z), (0.008, 0.026, 0.03), 0.002)
    # sabuk pemberat
    m.torus("kulit", (0, 0.978, 0), 0.172, 0.018, 64, 12)
    for a in (-1.0, -0.33, 0.33, 1.0, 2.2, 3.14, 4.08):
        with m.grup((math.sin(a) * 0.196, 0.935, math.cos(a) * 0.196), (0, math.degrees(a), 0)):
            m.kotak("baja:timah", (0, 0, 0), (0.084, 0.115, 0.046), 0.016)
            m.kotak("kulit", (0, 0.05, 0.006), (0.03, 0.04, 0.044), 0.004)
            m.baut("baja:kuningan", (0, 0.02, 0.026), 0.008)
    m.pipa("kulit", [(0.14, 0.99, 0.11), (0.05, 1.3, 0.218), (-0.12, 1.5, 0.115)], 0.012, 0.09)
    m.pipa("kulit", [(-0.14, 0.99, 0.11), (-0.05, 1.3, 0.228), (0.12, 1.5, 0.115)], 0.012, 0.09)
    # pelat dada
    m.profil("baja:tembaga", (0, 0, 0), [(0.238, 1.395), (0.24, 1.412), (0.228, 1.47), (0.196, 1.53), (0.15, 1.572), (0.132, 1.586), (0.13, 1.61)], 96)
    m.torus("baja:kuningan", (0, 1.412, 0), 0.238, 0.012, 96, 12)
    for i in range(12):
        a = i * math.tau / 12 + 0.26
        p = (math.cos(a) * 0.222, 1.452, math.sin(a) * 0.222)
        m.silinder("baja:kuningan", p, 0.014, 0.022, "y", 0.003, 6)
        m.silinder("baja", (p[0], 1.47, p[2]), 0.006, 0.02, "y", 0.001, 10)
    # helm
    m.torus("baja:kuningan", (0, 1.606, 0), 0.138, 0.02, 72, 14)
    m.bola("baja:tembaga", (0, 1.758, 0), 0.174, 0.182, 0.174, 72, 48)
    m.torus("baja:tembaga", (0, 1.758, 0), 0.1745, 0.004, 96, 8, "z")
    m.silinder("baja:kuningan", (0, 1.752, 0.158), 0.102, 0.05, "z", 0.008, 64)
    m.torus("baja:kuningan", (0, 1.752, 0.187), 0.088, 0.013, 64, 14, "z")
    m.silinder("kaca:kotor", (0, 1.752, 0.186), 0.078, 0.008, "z", 0.002)
    for x in (-0.027, 0.027):
        m.pipa("baja:kuningan", [(x, 1.672, 0.19), (x, 1.69, 0.208), (x, 1.815, 0.208), (x, 1.832, 0.19)], 0.0055, 0.015)
    for i in range(8):
        a = i * math.tau / 8 + 0.39
        m.baut("baja", (math.cos(a) * 0.088, 1.752 + math.sin(a) * 0.088, 0.199), 0.0065, "z", False)
    for s in (-1, 1):
        m.silinder("baja:kuningan", (s * 0.162, 1.778, 0.022), 0.062, 0.038, "x", 0.007, 48)
        m.torus("baja:kuningan", (s * 0.183, 1.778, 0.022), 0.05, 0.008, 48, 10, "x")
        m.silinder("kaca:kotor", (s * 0.183, 1.778, 0.022), 0.044, 0.006, "x", 0.002)
        for dy in (-0.022, 0.022):
            m.pipa("baja:kuningan", [(s * 0.188, 1.778 + dy, -0.028), (s * 0.198, 1.778 + dy, 0.022), (s * 0.188, 1.778 + dy, 0.072)], 0.0035, 0.02)
    m.profil("baja:kuningan", (0, 0, -0.01), [(0.038, 1.932), (0.032, 1.945), (0.016, 1.95)], 32)
    m.torus("baja:kuningan", (0, 1.944, -0.01), 0.02, 0.006, 24, 8, "z")
    # tabung udara
    for x in (-0.085, 0.085):
        m.profil("cat:muda", (x, 0, -0.256), [(0.05, 0.915), (0.072, 0.93), (0.078, 0.96), (0.078, 1.39), (0.066, 1.43), (0.04, 1.452), (0.022, 1.462)], 48)
        m.silinder("baja:kuningan", (x, 1.478, -0.256), 0.022, 0.034, "y", 0.003, 6)
        m.torus("baja:kuningan", (x, 1.51, -0.256), 0.022, 0.005, 24, 8)
        m.teks("tinta", "O2", (x, 1.2, -0.3355), 0.05, (0, 180, 0))
    for y in (1.03, 1.33):
        m.kotak("baja:gelap", (0, y, -0.214), (0.33, 0.04, 0.07), 0.008)
        for x in (-0.085, 0.085):
            m.torus("baja:gelap", (x, y, -0.256), 0.081, 0.006, 48, 8)
    m.pipa("karet", [(0.085, 1.5, -0.262), (0.2, 1.6, -0.245), (0.2, 1.78, -0.16), (0.09, 1.855, -0.135)], 0.021, 0.09)
    m.pipa("karet", [(-0.085, 1.49, -0.262), (-0.3, 1.42, -0.2), (-0.402, 1.12, -0.06), (-0.24, 1.08, 0.15), (-0.08, 1.24, 0.215)], 0.017, 0.13)
    for p in ((0.085, 1.5, -0.262), (-0.085, 1.49, -0.262), (0.09, 1.855, -0.135)):
        m.silinder("baja:kuningan", p, 0.026, 0.028, "y", 0.003, 8)
    m.kotak("baja:kuningan", (0, 1.245, 0.214), (0.135, 0.1, 0.05), 0.018)
    m.silinder("kertas", (0, 1.245, 0.241), 0.035, 0.006, "z")
    m.torus("baja:kuningan", (0, 1.245, 0.244), 0.038, 0.006, 40, 8, "z")
    m.kotak("tinta:merah", (0.008, 1.252, 0.2455), (0.004, 0.032, 0.001), 0, (0, 0, -40))


@modul
def locker_row(m):
    # loker ganti baja 3 pintu: panel tekan, ventilasi, engsel, hendel putar, papan nomor, satu terbuka
    for x in (-0.745, -0.25, 0.25, 0.745):
        m.kotak("cat:abu", (x, 0.955, 0.0), (0.014, 1.87, 0.45), 0.003)
    m.kotak("cat:abu", (0, 0.955, -0.228), (1.49, 1.87, 0.014), 0.002)
    m.prisma("cat:gelap", [(-0.268, 1.885), (0.268, 1.885), (0.268, 1.905), (-0.268, 1.96)], 1.54, "x", (0, 0, 0), 0.008)
    m.kotak("cat:gelap", (0, 0.03, 0.009), (1.52, 0.06, 0.482), 0.008)
    m.kotak("cat:abu", (0, 0.074, 0.001), (1.486, 0.028, 0.446), 0.003)

    def ventilasi(x, y):
        for j in range(5):
            yy = y + j * 0.036
            m.kotak("karet", (x, yy, 0.2545), (0.22, 0.014, 0.002), 0.001)
            m.prisma("cat:abu", [(0.2545, yy + 0.02), (0.266, yy + 0.008), (0.2545, yy + 0.008)], 0.23, "x", (x, 0, 0), 0.0015)

    for i in range(3):
        x = -0.5 + i * 0.5
        if i == 1:
            m.kotak("cat:abu", (x, 1.6, -0.01), (0.48, 0.014, 0.43), 0.003)
            m.silinder("baja:krom", (x, 1.47, 0.02), 0.009, 0.47, "x", 0.001)
            jk = m.kotak("kanvas:biru", (x - 0.03, 1.08, 0.03), (0.29, 0.66, 0.09), 0.0)
            m.kerut(jk, 0.022, 7, 14)
            for k in (-1, 1):
                m.pipa("kanvas:biru", [(x - 0.03 + k * 0.12, 1.37, 0.035), (x - 0.03 + k * 0.19, 1.0, 0.05), (x - 0.03 + k * 0.175, 0.74, 0.075)], 0.042, 0.1)
                m.torus("kanvas:biru", (x - 0.03 + k * 0.176, 0.755, 0.072), 0.042, 0.009, 32, 8, "y", (0, 0, k * 5))
                m.prisma("kanvas:biru", [(0.0, 1.41), (k * 0.1, 1.38), (k * 0.03, 1.29)], 0.012, "z", (x - 0.03, 0, 0.082), 0.004)
            m.pipa("baja", [(x - 0.03, 1.4, 0.03), (x - 0.03, 1.45, 0.022), (x, 1.485, 0.02)], 0.004, 0.02)
            m.bola("plastik:kuning", (x, 1.665, 0.0), 0.128, 0.085, 0.148)
            m.profil("plastik:kuning", (x, 0, 0.012), [(0.152, 1.612), (0.156, 1.618), (0.128, 1.63)], 56)
            m.pipa("plastik:kuning", [(x, 1.655, 0.144), (x, 1.755, 0.0), (x, 1.66, -0.14)], 0.012, 0.11)
            for k in (-1, 1):
                bx = x + k * 0.09
                m.kotak("karet", (bx, 0.108, 0.02), (0.125, 0.04, 0.265), 0.018)
                m.kotak("kulit", (bx, 0.16, 0.035), (0.118, 0.07, 0.22), 0.034, seg=6)
                m.profil("kulit", (bx, 0, -0.04), [(0.058, 0.17), (0.052, 0.24), (0.06, 0.33), (0.062, 0.355)], 32)
                m.torus("kulit:hitam", (bx, 0.352, -0.04), 0.06, 0.006, 32, 8)
                for j in range(3):
                    m.pipa("tinta", [(bx - 0.03, 0.2 + j * 0.018, 0.1 - j * 0.045), (bx + 0.03, 0.212 + j * 0.018, 0.08 - j * 0.045)], 0.003)
            with m.grup((x - 0.232, 0.97, 0.268), (0, -74, 0)):
                m.kotak("cat:abu", (0.232, 0, 0), (0.456, 1.82, 0.02), 0.005)
                for y in (0.63, -0.78):
                    for j in range(5):
                        m.kotak("karet", (0.232, y + j * 0.036, 0.0108), (0.22, 0.014, 0.002), 0.001)
                m.kotak("baja", (0.405, 0, 0.022), (0.035, 0.17, 0.022), 0.006)
                for y in (-0.7, 0.0, 0.7):
                    m.silinder("baja:gelap", (0.0, y, 0.014), 0.012, 0.1, "y", 0.002, 20)
                m.teks("kertas", "02", (0.232, 0.875, 0.0112), 0.045)
        else:
            m.kotak("cat:abu", (x, 0.97, 0.241), (0.464, 1.825, 0.022), 0.005)
            m.kotak("cat:abu", (x, 0.97, 0.2545), (0.4, 0.92, 0.008), 0.004)
            for k in (-0.155, 0.155):
                m.kotak("cat:abu", (x + k, 0.97, 0.262), (0.018, 0.84, 0.008), 0.004)
            for y in (-0.7, 0.0, 0.7):
                m.silinder("baja:gelap", (x - 0.232, 0.97 + y, 0.256), 0.011, 0.1, "y", 0.002, 20)
                m.silinder("baja:gelap", (x - 0.232, 0.97 + y + 0.055, 0.256), 0.014, 0.012, "y", 0.002, 20)
            ventilasi(x, 1.57)
            ventilasi(x, 0.2)
            m.kotak("baja", (x + 0.15, 1.02, 0.262), (0.05, 0.17, 0.012), 0.004)
            m.silinder("baja:krom", (x + 0.15, 1.055, 0.272), 0.02, 0.014, "z", 0.003, 32)
            m.kotak("karet", (x + 0.15, 1.055, 0.2795), (0.004, 0.018, 0.001), 0)
            m.pipa("baja:krom", [(x + 0.15, 0.99, 0.268), (x + 0.15, 0.99, 0.29), (x + 0.15, 0.93, 0.29)], 0.007, 0.012)
            for dy in (-0.075, 0.075):
                m.sekrup((x + 0.15, 1.02 + dy, 0.2695), 0.006)
            m.kotak("baja", (x, 1.8, 0.256), (0.13, 0.055, 0.006), 0.002)
            m.teks("tinta", "0%d" % (i + 1), (x, 1.8, 0.2598), 0.04)
            for sx in (-0.055, 0.055):
                m.sekrup((x + sx, 1.8, 0.26), 0.0045)


# ------------------------------------------------------------------ dok
@modul
def barrel(m):
    pr = [(0.268, 0.0), (0.296, 0.008), (0.306, 0.022), (0.303, 0.04), (0.287, 0.052), (0.289, 0.1), (0.29, 0.27), (0.3, 0.283), (0.309, 0.298),
          (0.3, 0.313), (0.29, 0.326), (0.29, 0.575), (0.3, 0.588), (0.309, 0.603), (0.3, 0.618), (0.29, 0.631), (0.289, 0.85), (0.287, 0.868),
          (0.303, 0.88), (0.308, 0.9), (0.301, 0.914), (0.29, 0.916), (0.282, 0.904), (0.276, 0.885), (0.2, 0.888), (0.0005, 0.89)]
    b = m.profil("cat:merah", (0, 0, 0), pr, 96, tutup=False)
    me = b.data
    for _ in range(5):       # penyok
        a, y = m.rng.uniform(0, math.tau), m.rng.uniform(0.12, 0.8)
        c = Vector((math.cos(a) * 0.29, y, math.sin(a) * 0.29))
        for v in me.vertices:
            d = (v.co - c).length
            if d < 0.17:
                k = (1 - (d / 0.17) ** 2) ** 2 * 0.022
                v.co.x -= math.cos(a) * k
                v.co.z -= math.sin(a) * k
    for pos, r in (((0.13, 0.9, 0.09), 0.048), ((-0.15, 0.9, -0.1), 0.027)):
        m.profil("baja", (pos[0], 0, pos[2]), [(r * 1.35, 0.888), (r * 1.3, 0.9), (r, 0.903), (r, 0.918)], 32)
        m.silinder("baja:gelap", (pos[0], 0.928, pos[2]), r * 0.62, 0.022, "y", 0.003, 8)
    with m.grup((0, 0.455, 0), (0, 0, 0)):
        m.kotak("cat:kuning", (0, 0, 0.291), (0.16, 0.16, 0.004), 0.002, (0, 0, 45))
        m.kotak("tinta", (0, 0.015, 0.2942), (0.022, 0.07, 0.001), 0.004)
        m.kotak("tinta", (0, -0.042, 0.2942), (0.022, 0.022, 0.001), 0.006)
    m.teks("tinta:putih", "STASIUN NADIR", (0, 0.72, 0.2915), 0.038)
    m.teks("tinta:putih", "SOLAR  200 L", (0, 0.67, 0.2915), 0.03)
    m.teks("tinta:putih", "MUDAH TERBAKAR", (0, 0.2, 0.2915), 0.028)


@modul
def crate_s(m):
    # peti kayu: papan bercelah berpaku, rusuk, palang silang, siku baja, pegangan tali, stensil
    m.kotak("kayu:tua", (0, 0.5, 0), (0.9, 0.9, 0.9), 0)
    t = 0.98 / 6
    for i in range(6):
        y = 0.01 + t * (i + 0.5)
        for s in (-1, 1):
            g = m.rng.uniform(-0.004, 0.001)
            m.kotak("kayu", (0, y, s * (0.474 + g)), (0.94, t - 0.009, 0.034), 0.004)
            m.kotak("kayu", (s * (0.474 + g), y, 0), (0.034, t - 0.009, 0.89), 0.004)
            for x in (-0.33, 0.33):
                m.baut("baja:tua", (x, y + 0.04, s * 0.4925), 0.0055, "z", False)
    for i in range(6):
        m.kotak("kayu", (-0.4175 + i * 0.167, 0.987, 0), (0.156, 0.036, 0.98), 0.004)
    for x in (-1, 1):
        for z in (-1, 1):
            m.kotak("kayu:tua", (x * 0.458, 0.502, z * 0.472), (0.086, 1.014, 0.066), 0.008)
            for yy in (0.93, 0.072):
                m.kotak("baja:tua", (x * 0.448, yy, z * 0.5065), (0.115, 0.13, 0.004), 0.001)
                m.kotak("baja:tua", (x * 0.5025, yy, z * 0.458), (0.004, 0.13, 0.094), 0.001)
                for dx, dy in ((-0.035, 0.042), (0.033, 0.042), (-0.035, -0.04), (0.033, -0.04)):
                    m.baut("baja", (x * 0.448 + dx, yy + dy, z * 0.509), 0.007, "z", False)
    for s in (-1, 1):
        with m.grup((0, 0.5, s * 0.4975), (0, 0, 43 * s)):
            m.kotak("kayu:tua", (0, 0, 0), (1.13, 0.095, 0.012), 0.002)
        m.kotak("kayu:tua", (s * 0.4975, 0.5, 0), (0.012, 0.11, 0.86), 0.002)
        m.pipa("kanvas", [(s * 0.497, 0.66, -0.14), (s * 0.525, 0.57, -0.08), (s * 0.525, 0.57, 0.08), (s * 0.497, 0.66, 0.14)], 0.013, 0.05)
        for z in (-0.14, 0.14):
            m.silinder("baja:tua", (s * 0.499, 0.66, z), 0.024, 0.012, "x", 0.002, 16)
    m.kotak("kertas", (0.22, 0.73, 0.506), (0.24, 0.14, 0.001), 0)
    m.teks("tinta", "STASIUN NADIR\nSUKU CADANG\nNo. 0417", (0.22, 0.73, 0.5068), 0.024)
    m.teks("tinta", "\u25b2 ATAS \u25b2", (-0.2, 0.84, 0.4925), 0.06)


@modul
def crate_m(m):
    # peti baja: badan berusuk, seal karet, tutup, pengait tarik, engsel, pegangan, soket sudut
    m.kotak("cat:olive", (0, 0.49, 0), (1.56, 0.86, 1.18), 0.03, seg=4)
    m.kotak("karet", (0, 0.928, 0), (1.55, 0.028, 1.17), 0.004)
    m.kotak("cat:olive", (0, 1.07, 0), (1.6, 0.256, 1.2), 0.04, seg=4)
    for x in (-0.5, -0.17, 0.17, 0.5):
        for z in (-1, 1):
            m.kotak("cat:olive", (x, 0.49, z * 0.592), (0.09, 0.7, 0.022), 0.01)
        m.kotak("cat:olive", (x, 1.206, 0), (0.11, 0.022, 1.0), 0.009)
    for x in (-1, 1):
        for z in (-1, 1):
            for y, h in ((0.092, 0.19), (1.13, 0.14)):
                m.kotak("baja:gelap", (x * 0.762, y, z * 0.562), (0.115, h, 0.115), 0.028)
                m.baut("baja", (x * 0.762, y, z * 0.622), 0.011)
        for dz in (-0.3, 0.3):
            m.kotak("baja:gelap", (x * 0.792, 0.66, dz), (0.028, 0.09, 0.062), 0.008)
            for dy in (-0.028, 0.028):
                m.sekrup((x * 0.807, 0.66 + dy, dz), 0.007, "x")
        m.pipa("baja", [(x * 0.8, 0.66, -0.3), (x * 0.806, 0.555, -0.24), (x * 0.806, 0.555, 0.24), (x * 0.8, 0.66, 0.3)], 0.014, 0.06)
    for x in (-0.335, 0.335):
        m.kotak("baja", (x, 1.0, 0.606), (0.095, 0.085, 0.012), 0.004)
        m.kotak("baja", (x, 0.875, 0.597), (0.085, 0.1, 0.014), 0.004)
        m.pipa("baja:krom", [(x - 0.028, 0.885, 0.606), (x - 0.028, 0.99, 0.625), (x + 0.028, 0.99, 0.625), (x + 0.028, 0.885, 0.606)], 0.006, 0.014)
        m.silinder("baja:gelap", (x, 0.89, 0.61), 0.011, 0.1, "x", 0.002, 20)
        for dx in (-0.032, 0.032):
            for y in (0.845, 1.028):
                m.baut("baja:gelap", (x + dx, y, 0.605), 0.0065, "z", False)
    m.kotak("cat:kuning", (0, 0.66, 0.5905), (0.22, 0.095, 0.003), 0.001)
    m.teks("tinta", "AWAS  BERAT\n2 ORANG", (0, 0.66, 0.5928), 0.027)
    m.teks("tinta:putih", "NADIR-LOG  //  PERALATAN SELAM\nUNIT 07      84 KG", (0, 0.39, 0.6045), 0.036)


@modul
def cabinet_power(m):
    # panel listrik: dua pintu berengsel, sakelar utama, voltmeter jarum, lampu indikator, konduit berklem
    m.kotak("cat:abu", (0, 1.012, -0.006), (1.0, 1.936, 0.488), 0.014)
    m.kotak("baja:gelap", (0, 0.036, -0.004), (0.96, 0.072, 0.46), 0.008)
    m.prisma("cat:gelap", [(-0.25, 1.976), (0.25, 1.976), (0.25, 1.992), (-0.25, 2.016)], 1.0, "x", (0, 0, 0), 0.005)
    for x in (-0.245, 0.245):
        m.kotak("karet", (x, 1.01, 0.2395), (0.478, 1.852, 0.006), 0.002)
        m.kotak("cat:abu", (x, 1.01, 0.2525), (0.466, 1.84, 0.022), 0.008)
        for j in range(8):
            y = 0.2 + j * 0.034
            m.kotak("karet", (x, y, 0.2642), (0.3, 0.012, 0.002), 0.001)
            m.prisma("cat:abu", [(0.264, y + 0.019), (0.275, y + 0.007), (0.264, y + 0.007)], 0.31, "x", (x, 0, 0), 0.0012)
        for sx in (-0.205, 0.205):
            for y in (0.14, 1.88):
                m.sekrup((x + sx, y, 0.2645), 0.009)
    for x in (-0.481, 0.481):
        for y in (0.35, 1.0, 1.65):
            m.silinder("baja:gelap", (x, y, 0.262), 0.012, 0.12, "y", 0.002, 20)
    m.kotak("cat:kuning", (0.245, 1.12, 0.267), (0.2, 0.2, 0.008), 0.003)
    m.profil("baja", (0.245, 1.12, 0.27), [(0.064, 0.0), (0.06, 0.012), (0.045, 0.016)], 48, "z")
    with m.grup((0.245, 1.12, 0.291), (0, 0, 28)):
        m.kotak("plastik:merah", (0, 0, 0), (0.036, 0.135, 0.028), 0.012)
    m.teks("tinta", "0 - OFF", (0.175, 1.205, 0.2715), 0.018)
    m.teks("tinta", "I - ON", (0.315, 1.205, 0.2715), 0.018)
    m.teks("tinta", "SAKELAR UTAMA", (0.245, 1.035, 0.2715), 0.017)
    for x, lab in ((0.14, "V"), (0.35, "A")):
        m.kotak("karet", (x, 1.56, 0.272), (0.165, 0.15, 0.022), 0.012)
        m.kotak("kertas", (x, 1.566, 0.2836), (0.135, 0.108, 0.002), 0.002)
        for k in range(11):
            a = math.radians(-50 + k * 10)
            m.kotak("tinta", (x + math.sin(a) * 0.062, 1.522 + math.cos(a) * 0.062, 0.2851), (0.002, 0.011 if k % 5 == 0 else 0.006, 0.0006), 0, (0, 0, -math.degrees(a)))
        m.kotak("tinta:merah", (x + 0.018, 1.553, 0.2858), (0.0022, 0.075, 0.0008), 0, (0, 0, -30))
        m.teks("tinta", lab, (x, 1.53, 0.2853), 0.022)
        m.kotak("kaca", (x, 1.566, 0.2885), (0.14, 0.114, 0.002), 0.001)
    for i, c in enumerate("gggrg"):
        x = 0.1 + i * 0.072
        m.torus("baja:krom", (x, 1.78, 0.265), 0.019, 0.005, 32, 8, "z")
        m.bola("led:" + c, (x, 1.78, 0.264), 0.014, 0.014, 0.012, 24, 12)
    m.prisma("cat:kuning", [(-0.39, 1.42), (-0.1, 1.42), (-0.245, 1.68)], 0.004, "z", (0, 0, 0.2652), 0.001)
    m.prisma("tinta", [(-0.232, 1.615), (-0.213, 1.555), (-0.24, 1.55), (-0.224, 1.465), (-0.268, 1.545), (-0.243, 1.55)], 0.001, "z", (0, 0, 0.268), 0)
    m.kotak("cat:putih", (-0.245, 1.28, 0.266), (0.29, 0.1, 0.004), 0.002)
    m.teks("tinta:merah", "BAHAYA\nTEGANGAN TINGGI 440V", (-0.245, 1.28, 0.2686), 0.022)
    for x in (0.035, -0.035):
        m.pipa("baja:krom", [(x, 1.07, 0.265), (x, 1.07, 0.29), (x, 0.96, 0.29), (x, 0.96, 0.265)], 0.0085, 0.012)
    for i in range(3):
        x = -0.3 + i * 0.3
        m.silinder("baja", (x, 2.025, -0.1), 0.056, 0.035, "y", 0.006, 6)
        m.silinder("baja:tua", (x, 2.31, -0.1), 0.033, 0.58, "y", 0.001)
        for y in (2.07, 2.33, 2.57):
            m.torus("baja", (x, y, -0.1), 0.035, 0.008, 32, 8)
        m.kotak("baja:gelap", (x, 2.33, -0.14), (0.09, 0.022, 0.02), 0.003)


@modul
def fire_ext(m):
    pr = [(0.045, 0.05), (0.07, 0.055), (0.08, 0.07), (0.082, 0.09), (0.082, 0.45), (0.079, 0.48), (0.068, 0.51), (0.048, 0.535), (0.03, 0.548), (0.026, 0.562)]
    m.profil("catbaik:merah", (0, 0, 0.1), pr, 64)
    m.profil("karet", (0, 0, 0.1), [(0.08, 0.05), (0.084, 0.056), (0.084, 0.082), (0.0825, 0.09)], 48)
    m.profil("baja:kuningan", (0, 0, 0.1), [(0.032, 0.558), (0.032, 0.572), (0.022, 0.578), (0.022, 0.594)], 32)
    m.kotak("baja:gelap", (0, 0.603, 0.108), (0.032, 0.024, 0.062), 0.006)
    m.pipa("baja:gelap", [(0, 0.606, 0.085), (0, 0.638, 0.108), (0, 0.634, 0.184)], 0.0062, 0.02)
    m.pipa("cat:hitam", [(0, 0.595, 0.12), (0, 0.6, 0.176)], 0.0062)
    m.torus("baja:krom", (-0.028, 0.606, 0.108), 0.014, 0.0022, 24, 8, "x")
    m.pipa("tinta:merah", [(-0.028, 0.592, 0.108), (-0.04, 0.565, 0.125), (-0.03, 0.55, 0.14)], 0.0025, 0.02)
    m.silinder("baja", (0.033, 0.578, 0.1), 0.022, 0.016, "x", 0.003)
    m.silinder("kertas", (0.0415, 0.578, 0.1), 0.017, 0.002, "x", 0.0005)
    m.kotak("tinta:merah", (0.043, 0.582, 0.1), (0.001, 0.014, 0.002), 0, (-40, 0, 0))
    m.pipa("karet", [(-0.022, 0.577, 0.108), (-0.09, 0.552, 0.118), (-0.092, 0.3, 0.155), (-0.05, 0.225, 0.176)], 0.0095, 0.07)
    m.profil("karet", (-0.043, 0, 0.176), [(0.011, 0.222), (0.013, 0.2), (0.019, 0.16), (0.02, 0.155)], 24)
    m.torus("karet:abu", (0, 0.36, 0.1), 0.0835, 0.006, 64, 8)
    m.kotak("baja:gelap", (0, 0.3, 0.004), (0.13, 0.48, 0.022), 0.004)
    for y in (0.17, 0.43):
        m.torus("baja", (0, y, 0.1), 0.085, 0.0055, 64, 8)
        m.kotak("baja", (0, y, 0.015), (0.06, 0.028, 0.008), 0.002)
    for y in (0.09, 0.51):
        m.sekrup((0, y, 0.0165), 0.008)
    lab = m.profil("kertas", (0, 0, 0.1), [(0.0826, 0.24), (0.0826, 0.34)], 64, tutup=False)
    m.teks("tinta:merah", "APAR", (0, 0.322, 0.1835), 0.022)
    m.teks("tinta", "SERBUK KIMIA 3 kg\n1. TARIK PIN\n2. ARAHKAN\n3. TEKAN", (0, 0.272, 0.1835), 0.0095)


@modul
def lamp_strip(m, kaca="lampu:putih"):
    # lampu neon tahan air: rumah baja, difuser tabung, tutup ujung karet, klem, braket langit-langit
    m.kotak("baja:gelap", (0, -0.02, 0), (1.92, 0.075, 0.17), 0.018)
    m.silinder(kaca, (0, -0.072, 0), 0.05, 1.84, "x", 0.004)
    for sx in (-1, 1):
        m.kotak("karet", (sx * 0.985, -0.045, 0), (0.09, 0.17, 0.2), 0.03, seg=5)
        for z in (-0.055, 0.055):
            m.sekrup((sx * 1.0305, -0.045, z), 0.011, "x")
        m.kotak("baja", (sx * 0.7, 0.033, 0), (0.076, 0.03, 0.2), 0.005)
        m.kotak("baja", (sx * 0.7, 0.07, 0), (0.076, 0.06, 0.05), 0.006)
        for z in (-0.075, 0.075):
            m.baut("baja:tua", (sx * 0.7, 0.05, z), 0.011, "y")
    for x in (-0.6, -0.2, 0.2, 0.6):
        m.pipa("baja", [(x, -0.04, 0.09), (x, -0.105, 0.065), (x, -0.128, 0), (x, -0.105, -0.065), (x, -0.04, -0.09)], 0.0055, 0.04)
    m.pipa("karet", [(-1.0, -0.02, 0), (-1.02, 0.04, 0.03), (-0.9, 0.06, 0.06)], 0.012, 0.04)


@modul
def lamp_strip_warm(m):
    lamp_strip(m, "lampu:hangat")


@modul
def lamp_strip_cyan(m):
    lamp_strip(m, "lampu:sian")


@modul
def lamp_strip_red(m):
    lamp_strip(m, "lampu:merah")


@modul
def lamp_cage(m, kaca="lampu:hangat"):
    # lampu sekat bersangkar: alas cor 4 baut, dudukan berulir, bohlam kaca, sangkar kawat
    m.kotak("baja:gelap", (0, 0, -0.0065), (0.18, 0.18, 0.062), 0.022)
    for x in (-0.064, 0.064):
        for y in (-0.064, 0.064):
            m.baut("baja", (x, y, 0.027), 0.011)
    m.profil("baja:gelap", (0, 0, 0), [(0.082, 0.024), (0.082, 0.05), (0.07, 0.058), (0.072, 0.072), (0.064, 0.08)], 56, "z")
    m.torus("karet", (0, 0, 0.083), 0.062, 0.008, 56, 10, "z")
    m.profil(kaca, (0, 0, 0), [(0.058, 0.085), (0.062, 0.13), (0.06, 0.18), (0.048, 0.22), (0.028, 0.243), (0.002, 0.25)], 48, "z")
    for i in range(6):
        a = i * math.tau / 6
        c, s = math.cos(a), math.sin(a)
        m.pipa("baja", [(c * 0.088, s * 0.088, 0.06), (c * 0.092, s * 0.092, 0.2), (c * 0.06, s * 0.06, 0.262), (0, 0, 0.268)], 0.0052, 0.05)
    for z, R in ((0.092, 0.09), (0.19, 0.093)):
        m.torus("baja", (0, 0, z), R, 0.0058, 64, 8, "z")
    m.silinder("baja", (0, 0, 0.268), 0.016, 0.012, "z", 0.003)
    m.pipa("karet", [(0, -0.09, -0.01), (0, -0.125, -0.012), (0, -0.138, -0.03)], 0.012, 0.02)


@modul
def lamp_cage_red(m):
    lamp_cage(m, "lampu:merah")


@modul
def shards(m, n=22, luas=0.95):
    r = m.rng
    for i in range(n):
        a, d = r.uniform(0, math.tau), r.random() ** 0.7 * luas * 0.85
        uk = r.uniform(0.03, 0.14) * (1.0 if i % 4 else 1.5)
        k = r.randint(3, 6)
        pts = [(math.cos(j * math.tau / k + r.uniform(-0.3, 0.3)) * uk * r.uniform(0.4, 1.0), math.sin(j * math.tau / k + r.uniform(-0.3, 0.3)) * uk * r.uniform(0.4, 1.0)) for j in range(k)]
        m.prisma("kaca:kotor", pts, 0.006, "y", (math.cos(a) * d, 0.004, math.sin(a) * d), 0.001, (0, r.uniform(0, 360), r.uniform(-2, 2)))


@modul
def nv2_shards(m):
    shards(m, 19, 0.85)
