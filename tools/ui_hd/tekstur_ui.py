"""Tekstur antarmuka buatan sendiri: baja bercat, kertas arsip, sampul jilid, papan jepit, tombol logam, gelang sentuh.
python tools/ui_hd/tekstur_ui.py <keluaran> [foto_latar.png]   (semua 9-slice kecuali disebut lain)"""
import sys, os, math
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)


def kabur(a, s):
    """Gauss terpisah pada larik desimal"""
    n = int(3 * s + 1); k = np.exp(-(np.arange(-n, n + 1) / s) ** 2 / 2); k /= k.sum()
    a = np.pad(np.asarray(a, np.float32), n, mode="edge")
    a = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), 0, a)
    return np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), 1, a)


def derau(w, h, sel, okt=4):
    a = np.zeros((h, w), np.float32); s = 0
    for o in range(okt):
        k = max(1, sel >> o)
        g = rng.random((h // k + 3, w // k + 3)).astype(np.float32)
        im = Image.fromarray(g).resize(((w // k + 3) * k, (h // k + 3) * k), Image.BICUBIC)
        a += np.asarray(im)[:h, :w] * .55 ** o; s += .55 ** o
    a /= s
    return (a - a.min()) / (a.max() - a.min() + 1e-6)


def kotak(w, h, r, m=0.0):
    """jarak bertanda ke tepi persegi bersudut bulat (negatif = di dalam), dalam piksel"""
    X, Y = np.meshgrid(np.arange(w) + .5 - w / 2, np.arange(h) + .5 - h / 2)
    qx, qy = np.abs(X) - (w / 2 - m - r), np.abs(Y) - (h / 2 - m - r)
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def lin(a, x0, x1):
    return np.clip((a - x0) / (x1 - x0), 0, 1)


def miring(d):
    """cahaya dari kiri atas pada bidang tinggi `d`"""
    gy, gx = np.gradient(d)
    return np.clip(gx * .6 + gy, -1, 1)


def simpan(nm, rgb, a):
    im = np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8)
    Image.fromarray(im, "RGBA").save(f"{OUT}/{nm}.png")


def baja(w, h, r, warna, bibir=5, tepi=.0, sekrup=0, alfa=1.0, kasar=7.0, masuk=0.0):
    """pelat baja: bibir timbul, permukaan cat bertekstur, goresan, tepi terkelupas, sekrup di sudut"""
    d = kotak(w, h, r, 1.0)
    H = lin(-d, 0, bibir) * bibir - masuk * lin(-d, bibir + 2, bibir + 6)
    L = miring(H)
    n = derau(w, h, 32, 5) - .5
    halus = kabur(rng.normal(0, 1, (h, w)), .7)
    v = np.ones((h, w, 3)) * np.array(warna)
    v = v * (1 + n[..., None] * .22) + halus[..., None] * kasar * .5
    v += L[..., None] * 34
    aus = lin(derau(w, h, 8, 3) + .9 * np.exp(d / 2.2), 1.22, 1.38) * tepi
    v = v * (1 - aus[..., None]) + np.array([150, 154, 150]) * (.7 + .5 * L[..., None]) * aus[..., None]
    if sekrup:
        for sx in (0, 1):
            for sy in (0, 1):
                c = sekrup * 1.75 + 3
                x, y = (c if not sx else w - c), (c if not sy else h - c)
                X, Y = np.meshgrid(np.arange(w) + .5 - x, np.arange(h) + .5 - y)
                q = np.hypot(X, Y)
                a = rng.random() * math.pi
                alur = np.abs(X * math.sin(a) + Y * math.cos(a)) < sekrup * .17
                m = lin(-(q - sekrup), 0, 1.2)
                k = 118 + (-(X + Y) / sekrup) * 26 - alur * 74
                bay = lin(-(np.hypot(X - 1.2, Y - 1.8) - sekrup * 1.35), 0, 3) * .55
                v = v * (1 - bay[..., None])
                v = v * (1 - m[..., None]) + (k[..., None] * np.array([1, 1.01, .99])) * m[..., None]
    return v, lin(-d, -.5, .7) * alfa


# ------------------------------------------------------------------ panel dan pelat
v, a = baja(256, 256, 10, (40, 47, 51), 5, .8, 8, 1, 7, 2)
simpan("panel", v, a)
v, a = baja(96, 96, 7, (17, 22, 25), 3, .35, 0, 1, 4, 1)
d = kotak(96, 96, 7, 1)
simpan("hud", v, a * (.80 + .20 * lin(d, -5, -2)))
v, a = baja(128, 128, 8, (11, 15, 17), 4, .0, 0, 1, 3, -3)      # cekungan (isi panel, bidang daftar)
L = miring(-lin(-kotak(128, 128, 8, 1), 0, 6) * 6)
simpan("cekung", np.ones((128, 128, 3)) * (12, 16, 18) + L[..., None] * 26 + rng.normal(0, 1.5, (128, 128, 1)), a * .92)

# ------------------------------------------------------------------ kertas arsip
def kertas(w, h, warna, serat=1.0, tepi=True):
    d = kotak(w, h, 3, 5)
    if tepi:
        d = d + (derau(w, h, 16, 4) - .5) * 3.2
    n = derau(w, h, 64, 5) - .5
    b = kabur(rng.normal(0, 1, (h, w)), .8)
    v = np.ones((h, w, 3)) * np.array(warna)
    v += (n * 20)[..., None] * np.array([1, 1.05, 1.25]) + b[..., None] * 5 * serat
    tua = np.exp(d / 16) * 30 + lin(derau(w, h, 64, 3), .72, .98) * 12
    v -= tua[..., None] * np.array([.7, 1.0, 1.7])
    s = Image.new("L", (w, h), 0)
    a = lin(-d, -.4, .8)
    bay = kabur(np.roll(a, 2, 0), 3) * .55
    A = a + bay * (1 - a)
    v = v * (a / np.maximum(A, 1e-4))[..., None]
    return v, A
v, a = kertas(512, 512, (219, 213, 194)); simpan("kertas", v, a)
v, a = kertas(384, 384, (232, 228, 214), .7); simpan("lembar", v, a)

# ------------------------------------------------------------------ sampul jilid (kulit tiruan gelap berjahit) dan papan jepit
w = 256
d = kotak(w, w, 12, 1)
bintil = kabur(rng.random((w, w)), 1.3)
bintil = (bintil - bintil.mean()) / bintil.std()
L = miring(bintil * .5) + miring(lin(-d, 0, 6) * 5) * 1.2
v = np.ones((w, w, 3)) * (27, 37, 43) * (1 + (derau(w, w, 64) - .5)[..., None] * .3) + L[..., None] * 20
jahit = (np.abs(d + 9) < 1.1) & ((np.add.outer(np.arange(w), np.arange(w)) // 6) % 2 == 0)
v[jahit] = (112, 118, 108)
simpan("jilid", v, lin(-d, -.5, .7))
d = kotak(w, w, 14, 1)                                       # papan serat cokelat
n = derau(w, w, 8, 3)
v = np.ones((w, w, 3)) * (84, 60, 40) * (.86 + .3 * n[..., None]) + miring(lin(-d, 0, 4) * 4)[..., None] * 30 + rng.normal(0, 4, (w, w, 1))
simpan("papan_jepit", v, lin(-d, -.5, .7))

# ------------------------------------------------------------------ penjepit logam (gambar utuh 360 x 96)
w, h = 360, 96
X, Y = np.meshgrid(np.arange(w) + .5, np.arange(h) + .5)
d1 = np.maximum(np.abs(X - w / 2) - 170, np.abs(Y - 66) - 22) - 0
d1 = np.hypot(np.maximum(np.abs(X - w / 2) - 162, 0), np.maximum(np.abs(Y - 66) - 14, 0)) - 8
d2 = np.hypot(np.maximum(np.abs(X - w / 2) - 58, 0), np.maximum(np.abs(Y - 34) - 18, 0)) - 14
lub = 13 - np.hypot(X - w / 2, Y - 28)
D = np.maximum(np.minimum(d1, d2), lub)
sikat = np.cumsum(rng.normal(0, 1, (h, 1)), 0); sikat = (sikat - sikat.mean()) / sikat.std() * 5
v = np.ones((h, w, 3)) * (132, 137, 138) + sikat[..., None] + miring(lin(-D, 0, 5) * 6)[..., None] * 60 + (40 - Y)[..., None] * .5
A = lin(-D, -.5, .8)
bay = kabur(np.roll(A, 4, 0), 3) * .5
T = A + bay * (1 - A)
simpan("penjepit", v * (A / np.maximum(T, 1e-4))[..., None], T)

# ------------------------------------------------------------------ tombol logam dan tombol cetak di kertas
def tombol(nm, warna, naik, tepi=(0, 0, 0), sinar=0.0, alfa=1.0):
    w, h = 96, 64
    d = kotak(w, h, 7, 3)
    H = lin(-d, 0, 4) * 4 * naik
    Y = np.linspace(1, -1, h)[:, None]
    v = np.ones((h, w, 3)) * np.array(warna) * (1 + .13 * Y * naik)[..., None] + miring(H)[..., None] * 34
    v += (derau(w, h, 16, 4) - .5)[..., None] * 9 + rng.normal(0, 1.6, (h, w, 1))
    if any(tepi):
        g = lin(1.6 - np.abs(d + 1.6), 0, 1)[..., None]
        v = v * (1 - g) + np.array(tepi) * g
    a = lin(-d, -.5, .7)
    bay = kabur(np.roll(a, 2, 0), 1.6) * .6 * max(naik, 0)
    T = a * alfa + bay * (1 - a)
    simpan(nm, v * (a / np.maximum(a + bay * (1 - a), 1e-4))[..., None], T)
tombol("tombol", (62, 71, 76), 1)
tombol("tombol_sorot", (82, 94, 100), 1, (236, 176, 70))
tombol("tombol_tekan", (42, 49, 53), -1, (236, 176, 70))
tombol("tombol_mati", (40, 45, 48), .4, alfa=.75)
tombol("tombol_pilih", (150, 104, 34), -.6, (250, 196, 92))
tombol("tombol_bahaya", (112, 38, 30), 1)
tombol("tombol_bahaya_sorot", (142, 48, 36), 1, (255, 150, 110))


def cetak(nm, isi, garis, tebal=1.6, ganda=False):
    w, h = 96, 64
    d = kotak(w, h, 4, 3)
    g = lin(tebal - np.abs(d + 2), 0, 1)
    if ganda:
        g = np.maximum(g, lin(.9 - np.abs(d + 6.5), 0, .8))
    g = g * (.75 + .25 * derau(w, h, 8, 2))
    f = lin(-d, 0, 1) * isi[3]
    A = g + f * (1 - g)
    v = (np.array(garis)[None, None] * g[..., None] + np.array(isi[:3])[None, None] * (f * (1 - g))[..., None]) / np.maximum(A, 1e-4)[..., None]
    simpan(nm, v, A)
cetak("cetak", (255, 252, 240, .35), (58, 56, 50))
cetak("cetak_sorot", (236, 190, 96, .45), (120, 60, 16), 2.2)
cetak("cetak_tekan", (120, 100, 70, .45), (58, 40, 20), 2.2)
cetak("cetak_mati", (200, 195, 180, .2), (150, 146, 134))
cetak("cap", (0, 0, 0, 0), (158, 34, 26), 2.4, True)          # cap merah (label judul)
cetak("kotak_catatan", (250, 244, 214, .55), (150, 138, 104), 1.2)

# ------------------------------------------------------------------ pembatas jilid
for nm, c in (("tab", (150, 140, 112)), ("tab_sorot", (184, 170, 132)), ("tab_aktif", (219, 213, 194))):
    w, h = 96, 64
    d = kotak(w, h + 40, 10, 3)[:h]
    v = np.ones((h, w, 3)) * np.array(c) + (derau(w, h, 32, 5) - .5)[..., None] * 16 + rng.normal(0, 2, (h, w, 1)) + miring(lin(-d, 0, 3) * 3)[..., None] * 24
    if nm != "tab_aktif":
        v *= (1 - .30 * np.linspace(0, 1, h) ** 3)[:, None, None]
    simpan(nm, v, lin(-d, -.5, .7))

# ------------------------------------------------------------------ geser, sakelar, gulir
def pil(w, h, r, warna, naik=1.0, m=1):
    d = kotak(w, h, r, m)
    return np.ones((h, w, 3)) * np.array(warna) + miring(lin(-d, 0, 3) * 3 * naik)[..., None] * 38 + rng.normal(0, 1.5, (h, w, 1)), lin(-d, -.5, .7)
simpan("alur", *pil(48, 14, 5, (14, 18, 20), -1))
simpan("alur_isi", *pil(48, 14, 5, (196, 138, 44), .8))
v, a = pil(30, 40, 5, (120, 128, 131))
for x in (11, 15, 19):
    v[9:31, x - 1] -= 46; v[9:31, x] += 26
simpan("gagang", v, a)
v, a = pil(30, 40, 5, (206, 158, 72))
for x in (11, 15, 19):
    v[9:31, x - 1] -= 46; v[9:31, x] += 26
simpan("gagang_sorot", v, a)
for nm, on in (("sakelar_mati", 0), ("sakelar_hidup", 1)):
    w, h = 68, 34
    v, a = pil(w, h, 8, (120, 82, 26) if on else (20, 24, 26), -1)
    kv, ka = pil(30, 28, 6, (222, 176, 88) if on else (126, 133, 136))
    kv[7:21, 14:16] -= 60
    x = w - 33 if on else 3
    m = ka[..., None]
    v[3:31, x:x + 30] = v[3:31, x:x + 30] * (1 - m) + kv * m
    simpan(nm, v, a)
simpan("gulir", *pil(14, 48, 5, (112, 104, 84), .8))
simpan("gulir_alur", np.ones((48, 14, 3)) * (0, 0, 0), np.ones((48, 14)) * .22)
simpan("batang", *pil(48, 14, 4, (10, 13, 14), -1))
simpan("batang_isi", np.dstack([np.linspace(1.18, .72, 14)[:, None] * np.ones((14, 48))] * 3) * 205, np.ones((14, 48)))

# ------------------------------------------------------------------ pita teks: gelap di tengah, menghilang ke kiri dan kanan
w, h = 256, 32
X = np.abs(np.linspace(-1, 1, w))[None]; Y = np.abs(np.linspace(-1, 1, h))[:, None]
simpan("pita", np.zeros((h, w, 3)) + (5, 8, 10), .74 * (1 - lin(X, .62, 1) ** 1.2) * (1 - lin(Y, .72, 1) * .8))

# ------------------------------------------------------------------ gelang sentuh (utuh)
def gelang(nm, dalam, cincin, alfa_dalam):
    n = 256
    X, Y = np.meshgrid(np.arange(n) + .5 - n / 2, np.arange(n) + .5 - n / 2)
    q = np.hypot(X, Y)
    R = 122
    cc = lin(R - q, 0, 1.5) * lin(q - (R - 17), 0, 1.5)
    ff = lin((R - 16) - q, 0, 1.5)
    prof = np.sin(np.clip((q - (R - 17)) / 17, 0, 1) * math.pi)
    ar = -(X + Y * 1.6) / (q + 1e-3) / 1.9
    v = np.array(cincin)[None, None] * (.72 + .30 * prof + .30 * ar * np.cos(np.clip((q - (R - 17)) / 17, 0, 1) * math.pi) * -1)[..., None]
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        qq = np.hypot(X - (R - 8.5) * math.cos(t), Y - (R - 8.5) * math.sin(t))
        m = lin(5 - qq, 0, 1.2)[..., None]
        v = v * (1 - m) + np.array([60, 62, 62]) * m
    isi = np.ones((n, n, 3)) * np.array(dalam) * (1 - .25 * (Y / R))[..., None]
    A = cc * .92 + ff * alfa_dalam * (1 - cc)
    C = (v * (cc * .92)[..., None] + isi * (ff * alfa_dalam * (1 - cc))[..., None]) / np.maximum(A, 1e-4)[..., None]
    simpan(nm, C, A)
gelang("gelang", (12, 16, 18), (134, 141, 144), .62)
gelang("gelang_tekan", (150, 104, 34), (240, 190, 96), .80)
gelang("gelang_utama", (44, 32, 12), (222, 164, 68), .70)
gelang("gelang_alas", (8, 11, 12), (92, 98, 100), .34)

if len(sys.argv) > 2:                                          # latar menu: potret stasiun sendiri, digelapkan dan dikaburkan halus
    im = Image.open(sys.argv[2]).convert("RGB").resize((1280, 720), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.6))
    v = np.asarray(im, np.float32)
    X, Y = np.meshgrid(np.linspace(-1, 1, 1280), np.linspace(-1, 1, 720))
    v = v * (.80 - .50 * np.clip(X ** 2 * .75 + Y ** 2 * .75, 0, 1))[..., None]
    v += rng.normal(0, 2.0, (720, 1280, 1))
    Image.fromarray(np.clip(v, 0, 255).astype(np.uint8)).save(f"{OUT}/latar.jpg", quality=88)
