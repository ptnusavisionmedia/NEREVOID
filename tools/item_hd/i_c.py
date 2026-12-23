"""Alat dek C (dan V1 hanggar/peluncuran)."""
import math
from alat import item
from i_b import pelat_baut

KECIL, AMBIL, DINDING, BESAR = 600, 2000, 2500, 6000


@item(BESAR, 1024, "C01")
def panel_poros(m):
    # panel poros: asal di lantai, muka kendali ke -Z; 0,7 x 1,2 x 0,42
    m.kotak("cat:gelap", (0, 0.45, 0), (0.7, 0.9, 0.42), 0.02)
    m.kotak("cat:hitam", (0, 0.04, 0), (0.74, 0.08, 0.46), 0.012)
    m.prisma("cat:gelap", [(-0.21, 0.88), (0.21, 0.88), (0.21, 1.16), (0.06, 1.2), (-0.21, 0.94)], 0.7, "x", (0, 0, 0), 0.012)
    for x in (-0.362, 0.362):
        m.kotak("cat:kuning", (x, 0.55, 0), (0.028, 1.08, 0.3), 0.008)
    with m.grup((0, 1.072, -0.083), (-48, 0, 0)):
        m.kotak("cat:hitam", (0, 0, -0.008), (0.52, 0.02, 0.3), 0.005)
    with m.grup((0, 0.98, -0.2), (-62, 0, 0)):
        m.kotak("cat:hitam", (0, 0, 0.0), (0.5, 0.29, 0.03), 0.008)
        m.kotak("layar:hijau", (0, 0, -0.018), (0.42, 0.22, 0.006), 0)
    m.kotak("cat:hitam", (0, 0.74, -0.212), (0.56, 0.24, 0.012), 0.004)
    for x, w in ((-0.17, "cat:merah"), (0.17, "cat:biru")):
        m.torus("cat:kuning", (x, 0.78, -0.222), 0.072, 0.008, 24, 6, "z")
        m.silinder("baja:krom", (x, 0.78, -0.23), 0.06, 0.02, "z", 0.004, 24)
        m.silinder(w, (x, 0.78, -0.25), 0.044, 0.04, "z", 0.012, 20)
    for i in range(5):
        m.kotak("karet", (0, 0.18 + i * 0.05, -0.212), (0.44, 0.018, 0.006), 0)
    m.kotak("karet", (0, 0.1, 0.3), (0.12, 0.2, 0.2), 0.04)


@item(BESAR, 1024, "C01")
def panel_atas(m):
    # panel jembatan atas: asal di lantai, muka ke -X; 0,52 x 1,09 x 1,2
    m.kotak("cat:gelap", (0.005, 0.52, 0), (0.45, 1.02, 1.12), 0.02)
    m.kotak("cat:kuning", (0, 1.06, 0), (0.52, 0.06, 1.2), 0.003)
    m.kotak("cat:hitam", (0, 0.03, 0), (0.5, 0.06, 1.16), 0.01)
    m.kotak("cat:hitam", (-0.232, 0.62, 0), (0.02, 0.8, 1.02), 0.006)
    for y in (0.24, 1.0):
        for z in (-0.49, 0.49):
            m.silinder("baja", (-0.244, y, z), 0.014, 0.012, "x", 0.002, 6)
    m.kotak("baja:gelap", (-0.244, 0.805, 0), (0.012, 0.32, 0.8), 0.004)
    m.kotak("layar:biru", (-0.252, 0.805, 0), (0.006, 0.28, 0.73), 0)
    for i in range(3):
        z = -0.34 + i * 0.34
        m.kotak("baja", (-0.255, 0.52, z), (0.03, 0.12, 0.3), 0.01)
        m.silinder("led:a", (-0.247, 0.622, z), 0.016, 0.012, "x", 0.003, 12)
    for z, w in ((-0.25, "lampu:merah"), (0.25, "lampu:sian")):
        m.torus("baja:krom", (-0.245, 0.3, z), 0.066, 0.01, 24, 6, "x")
        m.silinder(w, (-0.262, 0.3, z), 0.048, 0.034, "x", 0.01, 20)
    for x in (-0.12, 0.12):
        for i in range(6):
            m.kotak("karet", (x, 0.28 + i * 0.06, 0.565), (0.13, 0.02, 0.006), 0)


@item(AMBIL, 1024, "C01/C03")
def dudukan_tuas(m):
    # tiang tuas: asal di lantai, muka ke -X; badan 0,3 x 1,1 x 0,5; engsel di (-0,17, 0,95)
    m.kotak("cat:gelap", (0.0, 0.55, 0), (0.29, 1.09, 0.48), 0.022)
    m.kotak("cat:hitam", (0.0, 0.035, 0), (0.36, 0.07, 0.56), 0.01)
    for z in (-0.22, 0.22):
        m.baut("baja", (-0.13, 0.07, z), 0.022, "y")
        m.kotak("cat:kuning", (-0.15, 0.62, z), (0.02, 0.92, 0.05), 0.006)
    m.kotak("cat:hitam", (-0.152, 0.9, 0), (0.018, 0.5, 0.4), 0.006)
    for y in (0.7, 1.1):
        for z in (-0.17, 0.17):
            m.silinder("baja", (-0.163, y, z), 0.014, 0.012, "x", 0.002, 6)
    for z in (-0.06, 0.06):
        m.kotak("baja:gelap", (-0.175, 0.95, z), (0.05, 0.11, 0.02), 0.006)
    m.silinder("baja", (-0.175, 0.95, 0), 0.028, 0.17, "z", 0.005, 14)
    with m.bagian("lengan"):
        # asal = engsel; batang lurus ke -X sepanjang 0,28, diputar dari Godot
        m.silinder("baja:gelap", (0, 0, 0), 0.042, 0.085, "z", 0.008, 16)
        m.silinder("baja:krom", (-0.13, 0, 0), 0.022, 0.26, "x", 0.003, 12)
        m.silinder("karet", (-0.235, 0, 0), 0.031, 0.08, "x", 0.008, 14)
        m.pipa("baja", [(-0.17, 0.028, 0), (-0.2, 0.066, 0), (-0.27, 0.04, 0)], 0.007, 0.02)
    with m.bagian("knop"):
        m.bola("led:r", (0, 0, 0), 0.046, 0.046, 0.046, 16, 10)
    with m.bagian("lampu"):
        m.kotak("led:r", (0, 0, 0), (0.014, 0.08, 0.09), 0.004)


@item(BESAR, 1024, "C01")
def gerbang_uap(m):
    # gerbang satu arah 1,4 x 2,4 x 0,1, asal di pusat daun, muka +Z
    for x in (-0.66, 0.66):
        m.kotak("cat:gelap", (x, 0, 0), (0.08, 2.4, 0.1), 0.012)
    for y in (-1.16, -0.4, 0.45, 1.16):
        m.kotak("cat:gelap", (0, y, 0), (1.3, 0.08, 0.09), 0.01)
    for i in range(9):
        m.silinder("baja", (-0.5 + i * 0.125, 0, 0), 0.018, 2.3, "y", 0.002, 8)
    m.kotak("cat:abu", (0, -0.65, 0.04), (1.28, 0.46, 0.02), 0.006)
    m.garis_bahaya((0, -0.65, 0.0505), 1.24, 0.28, 9)
    for y in (-0.82, 0.82):
        m.silinder("baja:tua", (-0.66, y, 0.04), 0.045, 0.18, "y", 0.008, 14)
    with m.bagian("lampu"):
        m.silinder("led:a", (0, 0, 0), 0.05, 0.016, "z", 0.005, 16)


@item(DINDING, 512, "C01")
def katup_uap(m):
    # katup kecil berroda pada pipa uap: asal di pusat katup, roda menghadap -Z
    m.silinder("cat:gelap", (0, 0, 0.02), 0.13, 0.1, "z", 0.016, 24)
    for i in range(8):
        a = i * math.tau / 8
        m.baut("baja", (math.cos(a) * 0.105, math.sin(a) * 0.105, 0.07), 0.013)
    m.silinder("baja:krom", (0, 0, -0.05), 0.026, 0.08, "z", 0.004, 12)
    m.torus("cat:merah", (0, 0, -0.085), 0.17, 0.02, 40, 8, "z")
    for i in range(4):
        a = i * math.tau / 4 + math.pi / 4
        m.pipa("cat:merah", [(0, 0, -0.08), (math.cos(a) * 0.165, math.sin(a) * 0.165, -0.085)], 0.012)
    m.silinder("baja:tua", (0, 0, -0.085), 0.038, 0.035, "z", 0.008, 6)
    m.silinder("cat:abu", (0, -0.14, 0.02), 0.062, 0.1, "y", 0.008, 18)


@item(DINDING, 1024, "C03")
def soket_aktuator(m):
    # soket penggerak: asal di pusat soket, muka ke -X
    m.kotak("cat:gelap", (0.1, 0, 0), (0.12, 0.62, 0.62), 0.022)
    for y in (-0.26, 0.26):
        for z in (-0.26, 0.26):
            m.silinder("baja", (0.035, y, z), 0.024, 0.02, "x", 0.004, 6)
    m.silinder("baja:tua", (0.035, 0, 0), 0.285, 0.02, "x", 0.005, 32)
    m.silinder("cat:kuning", (-0.02, 0, 0), 0.24, 0.096, "x", 0.012, 6)
    for i in range(2):
        m.kotak("cat:hitam", (-0.0705, -0.07 + i * 0.14, 0), (0.006, 0.045, 0.34), 0.001)
    m.silinder("karet", (-0.07, 0, 0), 0.045, 0.012, "x", 0.002, 16)
    for i in range(3):
        a = i * math.tau / 3
        m.silinder("baja:tembaga", (-0.076, math.cos(a) * 0.026, math.sin(a) * 0.026), 0.008, 0.012, "x", 0.001, 8)
    m.pipa("karet", [(0.05, -0.3, 0.2), (0.0, -0.42, 0.22), (0.06, -0.6, 0.22), (0.12, -0.9, 0.22)], 0.022, 0.08)
    with m.bagian("rahang"):
        for z in (-0.17, 0.17):
            m.kotak("cat:putih", (-0.0715, 0, z), (0.014, 0.28, 0.05), 0.002)
    with m.bagian("kabel"):
        m.pipa("karet", [(-0.3, -0.15, 0.1), (-0.28, -0.36, 0.18), (-0.14, -0.48, 0.32), (-0.02, -0.5, 0.35)], 0.02, 0.08)
        m.silinder("baja:kuningan", (-0.03, -0.5, 0.35), 0.035, 0.06, "x", 0.006, 8)
    with m.bagian("lampu"):
        m.kotak("led:r", (0, 0, 0), (0.02, 0.09, 0.17), 0.006)


@item(DINDING, 512, "C03")
def tuas_kait(m):
    # pembuka kait peti 2: asal di engsel, tuas lurus ke +Z (diputar dari Godot)
    with m.bagian("dudukan"):
        pelat_baut(m, "cat:gelap", (0, 0, -0.03), 0.24, 0.2, 0.022, 0.018, 0.012)
        for x in (-0.075, 0.075):
            m.kotak("baja:gelap", (x, 0, -0.004), (0.028, 0.1, 0.05), 0.008)
        m.silinder("baja", (0, 0, 0), 0.03, 0.19, "x", 0.005, 14)
    with m.bagian("tuas"):
        m.silinder("baja:gelap", (0, 0, 0), 0.046, 0.1, "x", 0.008, 16)
        m.silinder("baja", (0, 0, 0.14), 0.024, 0.28, "z", 0.003, 12)
        m.silinder("karet", (0, 0, 0.23), 0.033, 0.08, "z", 0.008, 14)
    with m.bagian("knop"):
        m.bola("led:r", (0, 0, 0), 0.046, 0.046, 0.046, 16, 10)


@item(BESAR, 1024, "C03")
def pemukul_c03(m):
    # pemukul K-2 dinding: asal di lantai pada permukaan dinding, menonjol ke +Z sampai 1,7
    pelat_baut(m, "cat:gelap", (0, 1.2, 0.08), 2.0, 1.6, 0.16, 0.07, 0.035)
    m.kotak("karat", (0, 1.2, 0.195), (1.2, 0.9, 0.07), 0.012)
    m.torus("cat:kuning", (0, 1.2, 0.228), 0.34, 0.018, 48, 6, "z")
    m.silinder("baja", (0, 1.2, 0.95), 0.06, 1.0, "z", 0.006, 20)
    m.silinder("baja:krom", (0, 1.2, 0.7), 0.042, 0.62, "z", 0.004, 20)
    m.silinder("cat:kuning", (0, 1.2, 0.36), 0.22, 0.24, "z", 0.035, 28)
    m.silinder("baja:gelap", (0, 1.2, 0.25), 0.18, 0.05, "z", 0.008, 28)
    for i in range(8):
        a = i * math.tau / 8
        m.baut("baja", (math.cos(a) * 0.15, 1.2 + math.sin(a) * 0.15, 0.482), 0.022)
    m.silinder("cat:gelap", (0, 1.2, 1.45), 0.2, 0.5, "z", 0.03, 28)
    for z in (1.22, 1.68):
        m.silinder("baja:tua", (0, 1.2, z), 0.225, 0.05, "z", 0.01, 28)
    for x in (-0.16, 0.16):
        m.silinder("baja", (x, 1.36, 1.45), 0.018, 0.46, "z", 0.003, 10)
    m.kotak("baja:gelap", (0, 1.04, 0.9), (0.1, 0.07, 1.4), 0.012)
    m.pipa("karet", [(0.14, 1.2, 1.68), (0.3, 1.1, 1.7), (0.4, 0.75, 1.3), (0.34, 0.5, 0.2)], 0.035, 0.18)
    for x in (-0.9, 0.9):
        m.kotak("cat:gelap", (x, 0.4, 0.3), (0.14, 0.8, 0.3), 0.022)
        m.kotak("cat:hitam", (x, 0.02, 0.3), (0.22, 0.04, 0.4), 0.008)
    for x in (-0.8, 0.8):
        m.torus("baja:krom", (x, 0.55, 0.185), 0.096, 0.014, 20, 6, "z")


@item(DINDING, 512, "C03")
def kendali_ulang(m):
    # panel kendali ulang K-2 0,5 x 0,34, muka +Z, asal di pusat
    pelat_baut(m, "cat:hitam", (0, 0, 0.02), 0.5, 0.34, 0.03, 0.018, 0.01)
    for x, w in ((-0.1, "lampu:sian"), (0.1, "lampu:hangat")):
        m.torus("baja:krom", (x, 0.03, 0.04), 0.052, 0.009, 24, 8, "z")
        m.silinder(w, (x, 0.03, 0.05), 0.038, 0.034, "z", 0.01, 20)
    m.pelat_label("UTARA", (-0.1, -0.07, 0.036), 0.13, 0.04, 0.022, "kertas", "tinta")
    m.pelat_label("SELATAN", (0.1, -0.07, 0.036), 0.13, 0.04, 0.022, "kertas", "tinta")
    m.garis_bahaya((0, -0.135, 0.036), 0.42, 0.035, 12)


@item(BESAR, 1024, "C03")
def palka(m):
    # palka kedap 1,84 x 2,4 x 0,2 muka -Z (roda di sisi C03), asal di pusat daun
    m.kotak("cat:gelap", (0, 0, 0.01), (1.84, 2.4, 0.17), 0.04)
    m.torus("karet", (0, 0, -0.08), 0.1, 0.01, 8, 6, "z")
    for x in (-0.86, 0.86):
        m.kotak("baja:gelap", (x, 0, -0.085), (0.09, 2.34, 0.03), 0.008)
        for i in range(10):
            m.silinder("baja", (x, -1.08 + i * 0.24, -0.105), 0.028, 0.022, "z", 0.005, 6)
    for y in (-1.15, 1.15):
        m.kotak("baja:gelap", (0, y, -0.085), (1.72, 0.09, 0.03), 0.008)
        for i in range(6):
            m.silinder("baja", (-0.62 + i * 0.248, y, -0.105), 0.028, 0.022, "z", 0.005, 6)
    m.kotak("cat:abu", (0, 0.05, -0.09), (1.46, 1.96, 0.02), 0.008)
    m.torus("cat:kuning", (0, 0, -0.16), 0.27, 0.028, 44, 10, "z")
    m.silinder("baja", (0, 0, -0.13), 0.07, 0.09, "z", 0.016, 20)
    for i in range(3):
        a = i * math.tau / 6 * 2 + math.pi / 2
        m.pipa("cat:kuning", [(math.cos(a) * 0.265, math.sin(a) * 0.265, -0.16), (0, 0, -0.155), (-math.cos(a) * 0.265, -math.sin(a) * 0.265, -0.16)], 0.016)
    for s in (-1, 1):
        for y in (-0.62, 0.62):
            m.pipa("baja", [(s * 0.1 * s, y * 0.3, -0.108), (s * 0.55, y, -0.108), (s * 0.84, y, -0.108)], 0.026, 0.1)
    m.garis_bahaya((0, -0.92, -0.101), 1.4, 0.34, 9, (0, 180, 0))
    m.pelat_label("PALKA C04\nPUTAR RODA UNTUK MEMBUKA", (0, 0.62, -0.101), 0.82, 0.18, 0.042, "cat:kuning", "tinta", (0, 180, 0))
    with m.bagian("segel"):
        # batang segel keberangkatan: asal di pusat batang
        m.kotak("baja", (0, 0, 0), (2.1, 0.075, 0.05), 0.012)
        for x in (-1.0, 1.0):
            m.kotak("cat:gelap", (x, 0, 0.005), (0.14, 0.14, 0.064), 0.012)
            m.silinder("baja:krom", (x, 0, -0.032), 0.025, 0.016, "z", 0.003, 6)
        m.kotak("cat:merah", (0.3, -0.06, -0.022), (0.09, 0.06, 0.008), 0.002)
        m.teks("tinta:putih", "SEGEL", (0.3, -0.06, -0.027), 0.022, (0, 180, 0))


@item(AMBIL, 1024, "C04")
def rak_koper(m):
    # rak koper kabin: asal = asal simpul rak lama (kabin lokal); alas di y 0,55, z 1,1
    m.kotak("cat:gelap", (-0.3, 0.55, 1.1), (1.1, 0.05, 0.3), 0.012)
    m.kotak("karet", (-0.3, 0.579, 1.08), (0.98, 0.008, 0.24), 0.002)
    m.kotak("cat:abu", (-0.3, 0.9, 1.2), (1.088, 0.8, 0.03), 0.008)
    for x in (-0.82, 0.22):
        m.kotak("cat:kuning", (x, 0.9, 1.178), (0.05, 0.82, 0.03), 0.008)
        m.kotak("cat:gelap", (x, 0.28, 1.14), (0.055, 0.54, 0.055), 0.012)
        m.pipa("cat:gelap", [(x, 0.2, 1.14), (x, 0.52, 0.99)], 0.018)
        for y in (0.62, 1.2):
            m.baut("baja", (x, y, 1.162), 0.014)
    for x in (-0.65, 0.05):
        m.kotak("baja:gelap", (x, 0.62, 1.08), (0.09, 0.07, 0.06), 0.012)


@item(DINDING, 512, "C04")
def lengan_rak(m):
    # lengan pengikat koper: asal di poros, lurus ke -Z sepanjang 0,34
    m.silinder("baja:gelap", (0, 0, 0), 0.036, 0.09, "x", 0.006, 14)
    m.silinder("cat:kuning", (0, 0, -0.17), 0.022, 0.34, "z", 0.004, 12)
    m.kotak("karet", (0, -0.028, -0.3), (0.06, 0.022, 0.08), 0.008)
    m.bola("baja", (0, 0, -0.34), 0.028, 0.028, 0.028, 12, 8)


@item(DINDING, 1024, "C04")
def panel_luncur(m):
    # panel peluncuran kabin: asal di (pusat kotak 1,5/0,95/0 lama), muka ke -X
    m.kotak("cat:gelap", (0.02, 0, 0), (0.17, 0.9, 1.6), 0.026)
    with m.grup((-0.1, 0.3, 0), (0, 0, -20)):
        m.kotak("baja", (0, 0, 0), (0.22, 0.05, 1.5), 0.012)
    m.kotak("cat:hitam", (-0.075, 0.23, -0.35), (0.04, 0.34, 0.56), 0.01)
    m.kotak("layar:amber", (-0.1, 0.23, -0.35), (0.012, 0.28, 0.5), 0.002)
    m.kotak("cat:hitam", (-0.075, 0.23, 0.35), (0.04, 0.24, 0.3), 0.01)
    m.torus("cat:kuning", (-0.096, 0.23, 0.35), 0.098, 0.012, 24, 6, "x")
    m.silinder("lampu:merah", (-0.12, 0.23, 0.35), 0.066, 0.05, "x", 0.016, 20)
    for i in range(6):
        z = -0.6 + i * 0.24
        m.silinder("baja:gelap", (-0.075, -0.06, z), 0.028, 0.022, "x", 0.005, 12)
        m.silinder("baja:krom", (-0.105, -0.045, z), 0.009, 0.06, "x", 0.002, 8, rot=(0, 0, -28))
    for y in (-0.38, 0.38):
        for z in (-0.74, 0.74):
            m.silinder("baja", (-0.07, y, z), 0.022, 0.014, "x", 0.003, 6)
    m.garis_bahaya((-0.067, -0.32, 0), 1.3, 0.09, 16, (0, -90, 0))


@item(DINDING, 1024, "C04 (V1)")
def soket_v1(m):
    # soket aktuator V1 pada motor gerbang: asal di pusat soket, muka ke -X
    m.silinder("baja:tua", (0.03, 0, 0), 0.31, 0.06, "x", 0.01, 36)
    for i in range(8):
        a = i * math.tau / 8
        m.silinder("baja", (-0.006, math.cos(a) * 0.27, math.sin(a) * 0.27), 0.02, 0.016, "x", 0.003, 6)
    m.silinder("cat:kuning", (-0.02, 0, 0), 0.24, 0.096, "x", 0.012, 6)
    for i in range(2):
        m.kotak("cat:hitam", (-0.0705, -0.07 + i * 0.14, 0), (0.006, 0.045, 0.34), 0.001)
    m.silinder("karet", (-0.07, 0, 0), 0.05, 0.012, "x", 0.002, 16)
    with m.bagian("lampu"):
        m.kotak("led:r", (0, 0, 0), (0.04, 0.12, 0.12), 0.01)


@item(BESAR, 1024, "C04 (V1)")
def tuas_luncur(m):
    # tuas peluncuran V1: asal = simpul TuasPeluncuran, batang miring ke -X
    m.kotak("cat:gelap", (0, 0, 0), (0.22, 0.08, 0.22), 0.016)
    for x in (-0.08, 0.08):
        for z in (-0.08, 0.08):
            m.baut("baja", (x, 0.04, z), 0.014, "y")
    for z in (-0.05, 0.05):
        m.kotak("cat:kuning", (0.0, 0.08, z), (0.11, 0.09, 0.022), 0.008)
    m.silinder("baja", (0, 0.09, 0), 0.024, 0.14, "z", 0.004, 14)
    m.pipa("baja:krom", [(0.0, 0.09, 0), (-0.07, 0.34, 0)], 0.02)
    m.pipa("karet", [(-0.045, 0.25, 0), (-0.066, 0.325, 0)], 0.028)
    m.bola("led:r", (-0.074, 0.36, 0), 0.045, 0.045, 0.045, 16, 10)


@item(AMBIL, 512, "A01 (V1)")
def panel_dok(m):
    # panel dok A01: tiang dengan kotak baca; asal di lantai, muka ke +X
    m.kotak("cat:hitam", (0, 0.03, 0), (0.4, 0.06, 0.5), 0.01)
    m.kotak("cat:gelap", (0, 0.55, 0), (0.16, 1.02, 0.22), 0.02)
    with m.grup((0.02, 1.2, 0), (0, 0, 24)):
        m.kotak("cat:gelap", (0, 0, 0), (0.2, 0.46, 0.66), 0.02)
        m.kotak("cat:hitam", (0.102, 0, 0), (0.012, 0.4, 0.6), 0.004)
        m.kotak("layar:hijau", (0.11, 0.05, -0.08), (0.006, 0.24, 0.34), 0.001)
        for i in range(3):
            m.silinder("cat:merah" if i == 0 else "baja:krom", (0.115, 0.11 - i * 0.1, 0.2), 0.028, 0.026, "x", 0.008, 16)
        m.pelat_label("PANEL DOK", (0.11, -0.14, -0.04), 0.34, 0.065, 0.036, "cat:kuning", "tinta", (0, 90, 0))
    m.pipa("karet", [(-0.08, 0.9, 0.09), (-0.16, 0.6, 0.12), (-0.15, 0.06, 0.14)], 0.022, 0.1)


@item(DINDING, 512, "C01")
def pembaca_gelang(m):
    # pembaca gelang awak di dinding: asal di pusat, muka +X; 0,05 x 0,34 x 0,26
    m.kotak("cat:hitam", (-0.004, 0, 0), (0.034, 0.34, 0.26), 0.012)
    m.kotak("cat:gelap", (0.016, 0.04, 0), (0.008, 0.2, 0.22), 0.003)
    m.kotak("layar:hijau", (0.022, 0.04, 0), (0.005, 0.17, 0.19), 0.001)
    m.torus("baja:krom", (0.018, -0.105, 0), 0.042, 0.009, 24, 8, "x")
    m.silinder("karet", (0.012, -0.105, 0), 0.034, 0.012, "x", 0.002, 20)
    for y in (-0.15, 0.15):
        for z in (-0.11, 0.11):
            m.silinder("baja", (0.015, y, z), 0.009, 0.008, "x", 0.001, 6)


@item(KECIL, 512, "C03")
def tombol_umpan(m):
    # tombol bulat berkerah menghadap -X: asal di pusat
    m.silinder("cat:hitam", (0.014, 0, 0), 0.1, 0.022, "x", 0.005, 24)
    m.torus("cat:kuning", (0.0, 0, 0), 0.085, 0.011, 28, 8, "x")
    for i in range(4):
        a = i * math.tau / 4 + math.pi / 4
        m.silinder("baja", (0.002, math.cos(a) * 0.082, math.sin(a) * 0.082), 0.008, 0.012, "x", 0.001, 6)
    with m.bagian("kap"):
        m.silinder("lampu:sian", (-0.012, 0, 0), 0.062, 0.036, "x", 0.014, 20)


@item(DINDING, 512, "C03")
def pelat_kait(m):
    # pelat dudukan pembuka kait 1,1 x 0,7: asal di pusat, muka +Z
    pelat_baut(m, "cat:hitam", (0, 0, 0), 1.1, 0.7, 0.028, 0.03, 0.014)
    for y in (-0.31, 0.31):
        m.kotak("cat:kuning", (0, y, 0.013), (1.0, 0.022, 0.012), 0.002)
    for x in (-0.5, 0.5):
        m.kotak("baja:gelap", (x, 0, 0.015), (0.03, 0.56, 0.016), 0.003)


@item(DINDING, 1024, "C04")
def pintu_balik(m):
    # pintu kabin ke C03: asal di pusat daun, muka +X; 0,05 x 1,8 x 0,9
    m.kotak("cat:abu", (-0.005, 0, 0), (0.038, 1.8, 0.9), 0.014)
    m.torus("karet", (0.004, 0.05, 0), 0.01, 0.004, 8, 6, "x")
    for z in (-0.41, 0.41):
        m.kotak("baja:gelap", (0.016, 0, z), (0.014, 1.72, 0.05), 0.004)
        for i in range(8):
            m.silinder("baja", (0.025, -0.78 + i * 0.222, z), 0.014, 0.012, "x", 0.002, 6)
    for y in (-0.85, 0.85):
        m.kotak("baja:gelap", (0.016, y, 0), (0.014, 0.05, 0.77), 0.004)
    m.torus("cat:kuning", (0.038, 0.05, 0), 0.2, 0.022, 36, 10, "x")
    m.silinder("baja", (0.028, 0.05, 0), 0.05, 0.035, "x", 0.01, 18)
    for i in range(3):
        a = i * math.tau / 3 + math.pi / 2
        m.pipa("cat:kuning", [(0.038, 0.05, 0), (0.038, 0.05 + math.sin(a) * 0.195, math.cos(a) * 0.195)], 0.012)
    m.garis_bahaya((0.0145, -0.62, 0), 0.7, 0.18, 6, (0, 90, 0))


@item(DINDING, 512, "C01")
def peredam(m):
    # tabung peredam tekanan di atas panel: asal di dudukan (y=0)
    m.silinder("cat:gelap", (0, 0.022, 0), 0.13, 0.044, "y", 0.008, 20)
    for i in range(6):
        a = (i + 0.5) * math.tau / 6
        m.baut("baja", (math.cos(a) * 0.105, 0.044, math.sin(a) * 0.105), 0.012, "y")
    m.silinder("cat:gelap", (0, 0.343, 0), 0.12, 0.036, "y", 0.008, 20)
    for i in range(3):
        a = i * math.tau / 3
        m.silinder("baja:krom", (math.cos(a) * 0.108, 0.19, math.sin(a) * 0.108), 0.008, 0.3, "y", 0.001, 8)
    m.silinder("baja:kuningan", (0, 0.39, 0), 0.035, 0.05, "y", 0.006, 8)
    with m.bagian("kaca"):
        m.silinder("kaca", (0, 0.19, 0), 0.092, 0.27, "y", 0.004, 20)


@item(BESAR, 1024, "C04 (V1)")
def motor_gerbang(m):
    # motor penggerak gerbang V1: 0,9 x 1,8 x 1,2; asal di pusat, muka kerja ke -X
    m.kotak("cat:kuning", (0.01, 0, 0), (0.84, 1.66, 1.14), 0.05)
    for y in (-0.86, 0.86):
        m.kotak("cat:hitam", (0, y, 0), (0.9, 0.08, 1.2), 0.016)
    for z in (-0.565, 0.565):
        for i in range(9):
            m.kotak("cat:gelap", (0.05, -0.56 + i * 0.14, z * 1.02), (0.6, 0.045, 0.05), 0.012)
    m.kotak("cat:gelap", (-0.418, 0.0, 0), (0.026, 1.5, 0.94), 0.008)
    for y in (-0.68, 0.68):
        for z in (-0.41, 0.41):
            m.silinder("baja", (-0.436, y, z), 0.028, 0.018, "x", 0.004, 6)
    m.garis_bahaya((-0.433, -0.52, 0), 0.82, 0.18, 8, (0, -90, 0))
    m.pelat_label("MOTOR GERBANG\n380 V • 15 kW", (-0.433, 0.48, -0.2), 0.34, 0.13, 0.036, "cat:putih", "tinta", (0, -90, 0))
    for z in (-0.3, 0.3):
        m.torus("baja:tua", (0.0, 0.915, z), 0.07, 0.016, 20, 8, "x")
