"""Sisa titik interaksi: layar dinding C02/C03, badan katup poros C01, daun gerbang segel C02.
Kaca, isi layar, lampu status, dan tulisan tetap dari Godot karena berubah menurut keadaan."""
import math
from alat import item

DINDING, BESAR = 2500, 6000


def _bingkai(m, w, h, sw, sh, oy, z0, zb, zf):
    """rumah layar: alas z0, badan sampai zb (layar Godot tepat di depannya), bibir sampai zf; bukaan sw x sh bergeser oy"""
    m.kotak("cat:gelap", (0, 0, (z0 + zb) / 2), (w - 0.03, h - 0.03, zb - z0), 0.003)
    d, z = zf - z0 - 0.002, (zf + z0) / 2 + 0.001
    atas, bawah, sisi = h / 2 - (oy + sh / 2), (oy - sh / 2) + h / 2, (w - sw) / 2
    m.kotak("cat:hitam", (0, h / 2 - atas / 2, z), (w, atas, d), 0.004)
    m.kotak("cat:hitam", (0, -h / 2 + bawah / 2, z), (w, bawah, d), 0.004)
    for s in (-1, 1):
        m.kotak("cat:hitam", (s * (w / 2 - sisi / 2), oy, z), (sisi, sh + 0.004, d - 0.001), 0.004)
        for y in (h / 2 - min(atas, 0.05) / 2, -h / 2 + min(bawah, 0.05) / 2):
            m.baut("baja", (s * (w / 2 - 0.024), y, zf), 0.011)
    return bawah


def _tombol_bibir(m, y, z, x0):
    for i in range(3):
        m.silinder("baja:gelap", (x0 + i * 0.07, y, z + 0.008), 0.017, 0.018, "z", 0.003, 14)
        with m.halus():
            m.kotak("tinta:putih", (x0 + i * 0.07, y + 0.008, z + 0.0175), (0.003, 0.012, 0.001), 0)


@item(DINDING, 1024, "C02")
def monitor_muat(m):
    # monitor rekaman kamera muat 1,2 x 0,8 dengan kamera di atasnya; asal di dinding, muka +Z
    _bingkai(m, 1.2, 0.8, 1.07, 0.67, 0, 0.0, 0.076, 0.104)
    _tombol_bibir(m, -0.366, 0.104, 0.3)
    m.pelat_label("MONITOR MUAT  KM-15", (-0.32, -0.366, 0.104), 0.3, 0.036, 0.018)
    for s in (-1, 1):
        for i in range(5):
            m.kotak("karet", (s * 0.601, -0.12 + i * 0.06, 0.05), (0.004, 0.022, 0.05), 0)
    # kamera: tiang berklem ke dinding, rumah, tudung, lensa merah
    m.silinder("baja", (0, 0.84, 0.08), 0.022, 0.42, "y", 0.003, 14)
    for y in (0.78, 1.0):
        m.kotak("baja:gelap", (0, y, 0.045), (0.07, 0.045, 0.09), 0.006)
        m.kotak("baja:gelap", (0, y, 0.006), (0.13, 0.07, 0.012), 0.003)
        for s in (-1, 1):
            m.baut("baja", (s * 0.05, y, 0.012), 0.011)
    m.kotak("cat:gelap", (0, 0.62, 0.15), (0.17, 0.14, 0.25), 0.012)
    m.kotak("cat:hitam", (0, 0.698, 0.175), (0.196, 0.014, 0.3), 0.004)
    m.silinder("cat:hitam", (0, 0.62, 0.285), 0.058, 0.03, "z", 0.004, 24)
    m.torus("baja:krom", (0, 0.62, 0.3), 0.05, 0.006, 24, 6, "z")
    m.silinder("lampu:merah", (0, 0.62, 0.301), 0.04, 0.012, "z", 0.004, 18)
    m.pipa("karet", [(0.05, 0.62, 0.04), (0.05, 0.5, 0.03), (0.05, 0.38, 0.03)], 0.011, 0.02)


@item(DINDING, 1024, "C02")
def denah_muat(m):
    # denah hanggar di dinding selatan C02: 1,4 x 0,9; asal di dinding, muka +Z
    _bingkai(m, 1.4, 0.9, 1.27, 0.77, 0, 0.0, 0.076, 0.104)
    _tombol_bibir(m, -0.416, 0.104, 0.4)
    m.pelat_label("DENAH C03", (-0.45, -0.416, 0.104), 0.24, 0.036, 0.018)
    for s in (-1, 1):
        for i in range(5):
            m.kotak("karet", (s * 0.701, -0.12 + i * 0.06, 0.05), (0.004, 0.022, 0.05), 0)
    m.pipa("baja:gelap", [(0.6, 0.44, 0.04), (0.6, 0.56, 0.04), (0.6, 0.62, 0.004)], 0.016, 0.03)


@item(DINDING, 1024, "C03")
def denah_umpan(m):
    # papan denah pada penahan miring C03: 1,5 x 0,95; layar 1,38 x 0,8 bergeser 0,05 ke atas; muka +Z
    _bingkai(m, 1.5, 0.95, 1.37, 0.79, 0.05, -0.019, 0.012, 0.046)
    m.garis_bahaya((-0.36, -0.41, 0.046), 0.6, 0.05, 12)
    m.pelat_label("UMPAN BUNYI K-2", (0.36, -0.41, 0.046), 0.44, 0.06, 0.03)


@item(BESAR, 1024, "C01")
def badan_katup(m):
    # badan katup poros P-03: asal di lantai pada sumbu roda; pipa sepanjang X di y 0,75; papan arah di -Z
    m.profil("cat:toska", (0, 0.75, 0), [(0.0, -0.64), (0.2, -0.64), (0.2, -0.5), (0.222, -0.38), (0.24, -0.24),
                                        (0.24, 0.24), (0.222, 0.38), (0.2, 0.5), (0.2, 0.64), (0.0, 0.64)], 28, "x")
    for s in (-1, 1):
        m.silinder("cat:toska", (s * 0.63, 0.75, 0), 0.3, 0.036, "x", 0.005, 28)
        m.silinder("karet", (s * 0.652, 0.75, 0), 0.28, 0.012, "x", 0, 24)
        m.silinder("cat:gelap", (s * 0.678, 0.75, 0), 0.32, 0.044, "x", 0.006, 28)
        for i in range(8):
            a = (i + 0.5) * math.tau / 8
            y, z = 0.75 + math.cos(a) * 0.262, math.sin(a) * 0.262
            m.silinder("baja", (s * 0.602, y, z), 0.021, 0.024, "x", 0.003, 6)
        m.kotak("cat:gelap", (s * 0.42, 0.33, 0), (0.07, 0.48, 0.26), 0.008)
        m.kotak("cat:gelap", (s * 0.42, 0.095, 0), (0.16, 0.034, 0.4), 0.006)
        for z in (-0.16, 0.16):
            m.baut("baja", (s * 0.42, 0.112, z), 0.018, "y")
    # leher, flens tutup berbaut, gelang paking, batang
    m.silinder("cat:toska", (0, 0.97, 0), 0.15, 0.1, "y", 0.004, 24)
    m.silinder("cat:toska", (0, 1.022, 0), 0.2, 0.026, "y", 0.004, 28)
    m.silinder("cat:gelap", (0, 1.046, 0), 0.2, 0.024, "y", 0.005, 28)
    for i in range(8):
        a = i * math.tau / 8
        m.baut("baja", (math.cos(a) * 0.168, 1.058, math.sin(a) * 0.168), 0.015, "y")
    m.silinder("baja:kuningan", (0, 1.068, 0), 0.075, 0.024, "y", 0.004, 6)
    m.silinder("baja:krom", (0, 1.12, 0), 0.026, 0.12, "y", 0.003, 14)
    # kerah cabang selatan
    m.silinder("cat:toska", (0, 0.75, 0.25), 0.21, 0.1, "z", 0.008, 24)
    # papan arah dengan jendela aliran di bawah
    with m.grup((0, 0.62, -0.255), (0, 180, 0)):
        m.kotak("cat:hitam", (0, 0, 0), (0.64, 0.5, 0.02), 0.004)
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.baut("baja", (sx * 0.292, sy * 0.222, 0.01), 0.012)
            m.kotak("baja:gelap", (sx * 0.16, 0.12, -0.03), (0.05, 0.07, 0.044), 0.004)
        m.kotak("baja:gelap", (0, -0.19, 0.012), (0.46, 0.1, 0.012), 0.003)


def _segel(m, ww, hh, y0, bantal):
    """daun segel 2,04 x 2,6 x 0,22, asal di lantai; bukaan ww x hh mulai y0; bantal = pelat rata untuk lampu/tanda Godot di muka +Z"""
    W, H, T, e = 2.04, 2.6, 0.22, 0.02
    inti = T - 0.03
    yb, ya = y0 - e, y0 + hh + e
    x = ww / 2 + e
    m.kotak("cat:gelap", (0, (0.01 + yb) / 2, 0), (W - 0.02, yb - 0.01, inti), 0)
    m.kotak("cat:gelap", (0, (H - 0.01 + ya) / 2, 0), (W - 0.02, H - 0.01 - ya, inti), 0)
    for s in (-1, 1):
        lb = W / 2 - 0.01 - x
        m.kotak("cat:gelap", (s * (x + lb / 2), (ya + yb) / 2, 0), (lb, ya - yb, inti), 0)
    # rangka tepi dan rangka jendela setebal daun
    b, j = 0.1, 0.09
    for y in (b / 2, H - b / 2):
        m.kotak("baja:gelap", (0, y, 0), (W, b, T), 0.006)
    for s in (-1, 1):
        m.kotak("baja:gelap", (s * (W / 2 - b / 2), H / 2, 0), (b, H - 2 * b, T), 0.006)
        m.kotak("baja:gelap", (s * (ww / 2 + j / 2), y0 + hh / 2, 0), (j, hh, T), 0.006)
    for y in (y0 - j / 2, y0 + hh + j / 2):
        m.kotak("baja:gelap", (0, y, 0), (ww + 2 * j, j, T), 0.006)
    # paking karet di sekeliling kaca
    for s in (-1, 1):
        m.kotak("karet", (s * (ww / 2 - 0.008), y0 + hh / 2, 0), (0.024, hh, 0.09), 0.003)
        m.kotak("karet", (0, y0 + hh / 2 + s * (hh / 2 - 0.008), 0), (ww - 0.04, 0.024, 0.09), 0.003)
    for muka in (0, 180):
        with m.grup((0, 0, 0), (0, muka, 0)):
            z = T / 2
            for s in (-1, 1):
                for y in (0.45, 0.95, 1.65, 2.15):
                    m.baut("baja", (s * (W / 2 - b / 2), y, z), 0.02)
                for q in (0.12, 0.88):
                    m.baut("baja", (s * (ww / 2 + j / 2), y0 + hh * q, z), 0.016)
                for y in (b / 2, H - b / 2):
                    m.baut("baja", (s * 0.6, y, z), 0.02)
                for y in (y0 - j / 2, y0 + hh + j / 2):
                    m.baut("baja", (s * ww * 0.3, y, z), 0.016)
            m.garis_bahaya((0, 0.165, inti / 2), 1.8, 0.1, 18)
            for s in (-1, 1):
                m.las((s * 0.918, 0.11, inti / 2), (s * 0.918, H - 0.11, inti / 2), 0.005)
    for x, y, w, h in bantal:
        m.kotak("cat:hitam", (x, y, T / 2 - 0.012), (w, h, 0.024), 0.004)


@item(BESAR, 1024, "C02")
def segel_barat(m):
    _segel(m, 1.0, 1.4, 0.55, [(0.8, 1.9, 0.15, 0.15), (0.55, 0.34, 0.46, 0.15)])


@item(BESAR, 1024, "C02")
def segel_timur(m):
    _segel(m, 1.2, 1.0, 1.0, [(-0.8, 2.0, 0.15, 0.15)])
