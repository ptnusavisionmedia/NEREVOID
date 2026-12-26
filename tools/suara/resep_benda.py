"""Resep: pemain, senjata, barang, dunia, dan nama lama V1/V2."""
from dsp import *

DAFTAR = {}


def bunyi(nama, varian=1, kelas="benda", loop=False, stereo=False, **k):
    def d(fn):
        DAFTAR[nama] = dict(fn=fn, varian=varian, kelas=kelas, loop=loop, stereo=stereo, **k)
        return fn
    return d


# ================================================================== bahan bersama
def klek(r, f1=1700, t60=0.05, dur=0.16, badan=0.4, keras_=0.00025, jml=16):
    """bagian logam kecil saling mengunci: denting pendek + ketukan badan"""
    n = N(dur)
    y = pukul(dur, mode_pelat(f1 * r.uniform(0.93, 1.07), r.uniform(1.2, 1.9), jml, r, t60, 0.45), keras_, r)
    y += 0.55 * norm(warna(n, r, bp(2200, 12000, 1)) * luruh(n, 0.0028, 0.00015))
    b = pukul(dur, mode_batang(np.clip(f1 * r.uniform(0.17, 0.25), 150, 700), r, 0.032, 0.5, 5), 0.0012, r)
    return norm(y + badan * b)


def debuk(r, f=80, tau=0.05, dur=0.4, turun=0.35, serat=0.35, atas=900):
    """hentakan rendah berisi: nada turun cepat + derau badan"""
    n = N(dur); t = np.arange(n) / SR
    fr = f * (1 + turun * 2.2 * np.exp(-t / 0.012)) * (1 - turun * 0.3 * np.minimum(1, t / dur))
    y = sum(g * np.sin(TAU * np.cumsum(fr * q) / SR + p) * luruh(n, tau * k, 0.0012) for q, g, k, p in
            ((1, 1, 1, 0), (r.uniform(1.5, 1.7), 0.55, 0.6, 0.5), (r.uniform(2.2, 2.6), 0.35, 0.42, 1.1), (r.uniform(3.2, 3.7), 0.2, 0.3, 2.0)))
    y *= 1 + 0.25 * goyang(n, 45, r)
    z = norm(warna(n, r, bp(f * 0.9, atas, 1)) * luruh(n, tau * 0.55, 0.001))
    return norm(y + serat * z)


def desis(n, r, a=1800, b=11000, orde=1): return warna(n, r, bp(a, b, orde))


def kertas(dur, r, laju=900, a=1400, b=9500):
    """gemeresik kertas: letupan kecil bergerombol"""
    n = N(dur)
    g = np.clip(0.35 + 0.8 * goyang(n, 14, r), 0, None) ** 2
    y = saring(retak(n, laju * g, r, 1.0), bp(a, b, 1) * puncak(3100, 1.5, 5) * puncak(6200, 2, 4))
    z = warna(n, r, bp(a * 1.3, b, 1)) * g * 0.04 * np.std(y) / 0.05
    return norm(y + z)


def kain(dur, r, gores=((0.1, 0.12), (0.4, 0.15)), a=220, b=2600):
    """gesekan kain: sapuan pendek bertekstur"""
    n = N(dur); t = np.arange(n) / SR
    e = sum(np.exp(-0.5 * ((t - c) / w) ** 2) * r.uniform(0.6, 1) for c, w in gores)
    y = warna(n, r, bp(a, b, 1)) * (0.7 + 0.35 * goyang(n, 90, r))
    y += 0.35 * rms1(saring(retak(n, 700, r, 0.9), bp(1300, 5500, 1)))
    return norm(y * e)


def denting_kecil(r, f=(3200, 7800), t60=0.16, jml=5, dur=0.5, jeda=0.05, faktor=0.72):
    """selongsong / kunci memantul"""
    y = np.zeros(N(dur)); m = mode_batang(r.uniform(*f), r, t60, 0.5, 4, np.array([1, 1.53, 2.41, 2.9]))
    for t, g in pantul(jeda, faktor, jml, r):
        a = (m[0] * r.uniform(0.995, 1.005), m[1], m[2] * r.uniform(0.4, 1.0, len(m[2])))
        tumpuk(y, pukul(0.25, a, 0.00012, r, 0.3), t + r.uniform(0, 0.002), g)
    return norm(y)


def derit_logam(dur, r, laju, mode, selubung, acakan=0.14, lebar_=0.0012, kasar=0.4):
    """lengket-lepas: deret sentakan tak teratur membangkitkan mode logam"""
    n = N(dur)
    f = garis(n, laju, True) * np.exp(acakan * goyang(n, 7, r) + 0.05 * goyang(n, 60, r))
    ph = np.cumsum(f) / SR
    ix = np.flatnonzero(np.diff(ph.astype(int)) > 0)
    e = garis(n, selubung)
    x = np.zeros(n)
    x[ix] = e[ix] * np.exp(kasar * r.standard_normal(len(ix)))
    x = konv(x, gaya(lebar_, r, 0.4))[:n]
    x += 0.012 * derau(n, r) * e * np.abs(goyang(n, 30, r))
    h = modal(N(min(1.2, 1.2 * np.max(mode[1]))), *mode, r)
    y = konv(x, h / np.sqrt(np.sum(h ** 2)))[:n + N(0.35)]
    return norm(y * np.concatenate([np.ones(n), np.linspace(1, 0, len(y) - n) ** 2]))


def seret(dur, r, mode, selubung, laju=2600, basah=0.5):
    """gesekan logam/karang: butir sentuh acak lewat mode + desah permukaan"""
    n = N(dur); e = garis(n, selubung)
    v = np.clip(0.75 + 0.4 * goyang(n, 11, r), 0.1, None)
    x = retak(n, laju * v, r, 1.1) * e * v
    h = modal(N(0.5), *mode, r)
    y = rms1(konv(x, h / np.sqrt(np.sum(h ** 2)))[:n])
    z = rms1(warna(n, r, bp(350, 5200, 1)) * e * v ** 2)
    return norm(y + basah * z)


def nada(f, dur, r, t60=1.4, rasio=(1, 2.0, 3.98, 9.2), amp=(1, 0.16, 0.22, 0.05), lunak=0.0025):
    """bilah/mangkuk dipukul lunak, untuk konfirmasi barang"""
    q = np.array(rasio)
    m = (f * q, t60 * q ** -0.8, np.array(amp))
    return pukul(dur, m, lunak, r, 0.05)


def napas_(dur, r, masuk=False, kuat=1.0, skala=1.0):
    """aliran napas lewat rongga mulut"""
    n = N(dur)
    x = derau(n, r) * (1 + 0.25 * goyang(n, 40, r))
    F = np.array([[430, 1150, 2500, 3700, 5200], [560, 1450, 2700, 3900, 5600]]) * skala
    if masuk: F = F[::-1] * 1.22
    bw = np.array([240, 260, 320, 420, 600])

    def hh(t, f): return _f(F[0] + (F[1] - F[0]) * t[:, None], bw, f)
    y = saring_waktu(x, hh)
    y = saring(y, hp(260, 1) * lp(9500, 1) * miring(-1.5))
    e = garis(n, [(0, 0), (0.12, 0.5), (0.45, 1), (0.8, 0.5), (1, 0)] if masuk else [(0, 0), (0.07, 0.9), (0.2, 1), (0.5, 0.45), (1, 0)])
    return kuat * rms1(y) * e * e


import dsp as _d
def _f(F, bw, f): return _d._formant(F, bw, f)


# ================================================================== langkah
def _langkah(r, permukaan, jeda=None):
    dur = 0.55
    n = N(dur); y = np.zeros(n)
    jeda = jeda or r.uniform(0.085, 0.125)
    kuat = ((0.004, 1.0), (jeda, r.uniform(0.42, 0.6)))
    # badan sepatu dan lantai
    if permukaan == "besi": lantai = mode_pelat(r.uniform(88, 104), 1.45, 46, r, 0.34, 0.5); lb = 0.0016; sol = (300, 3200, 0.016)
    elif permukaan == "kisi": lantai = mode_pelat(r.uniform(300, 345), 2.7, 40, r, 0.30, 0.35); lb = 0.0007; sol = (500, 5000, 0.011)
    elif permukaan == "karet": lantai = mode_pelat(105, 1.3, 8, r, 0.05, 0.9); lb = 0.007; sol = (120, 900, 0.022)
    else: lantai = mode_pelat(r.uniform(125, 150), 1.3, 14, r, 0.075, 0.9); lb = 0.0032; sol = (220, 2400, 0.017)
    h = modal(n, *lantai, r); h /= np.max(np.abs(h))
    for k, (t, g) in enumerate(kuat):
        m = N(0.3)
        p = 0.62 * debuk(r, r.uniform(68, 84) if k == 0 else 105, 0.017, 0.3, 0.3, 0.8, 700)
        s = norm(warna(m, r, bp(sol[0], sol[1], 1)) * luruh(m, sol[2], 0.0008 if k == 0 else 0.003))
        x = np.zeros(n)
        tumpuk(x, gaya(lb * (1 if k == 0 else 1.6), r, 0.4), 0)
        d = norm(konv(x, h)[:n])
        bagian = {"besi": (0.75, 0.6, 0.85), "kisi": (0.4, 0.5, 0.9), "karet": (0.8, 0.45, 0.12), "lantai": (0.8, 0.85, 0.4), "air": (0.6, 0.3, 0.2)}[permukaan]
        # tumit tidak pernah satu sentuhan: 2-3 mikro-kontak
        for tm, gm in ((0, 1), (r.uniform(0.004, 0.009), 0.45), (r.uniform(0.012, 0.02), 0.25)):
            tumpuk(y, s, t + tm, g * gm * bagian[1]); tumpuk(y, d, t + tm, g * gm * bagian[2])
        tumpuk(y, p, t, g * bagian[0])
    # guliran sol dan pasir
    e = detik(n, [(0, 0), (0.01, 0.6), (jeda * 0.6, 1), (jeda + 0.03, 0.9), (jeda + 0.12, 0.15), (jeda + 0.2, 0), (dur, 0)])
    pasir = saring(retak(n, 1100 * e, r, 0.9), bp(1800, 8500, 1))
    y += {"besi": 0.10, "kisi": 0.05, "karet": 0.035, "lantai": 0.17, "air": 0.03}[permukaan] * norm(pasir)
    if permukaan == "kisi":                       # kisi longgar berderak terhadap rangka
        for t0, g0 in kuat:
            for t, g in pantul(r.uniform(0.016, 0.028), 0.78, 6, r):
                tumpuk(y, klek(r, r.uniform(900, 1500), 0.12, 0.25, 0.2), t0 + 0.008 + t, 0.24 * g0 * g)
    if permukaan == "besi" and r.random() < 0.6:
        tumpuk(y, klek(r, 1100, 0.1, 0.25, 0.3), jeda + r.uniform(0.02, 0.05), 0.10)
    if permukaan == "air":
        z = np.zeros(N(0.75)); z[:n] = 0.55 * y; y = z
        tumpuk(y, norm(cebur(0.55, r, r.uniform(0.9, 1.15))) * detik(N(0.55), [(0, 1.5), (0.03, 1.2), (0.09, 0.6), (0.3, 0.45), (0.55, 0.4)]), 0.0, 0.95)
        tumpuk(y, norm(cebur(0.45, r, 0.75)), jeda + 0.03, 0.5)
    return gema(y, "kecil", 0.09 if permukaan != "air" else 0.12, 0.3)


@bunyi("langkah_besi", 6, "langkah")
def _(r, i): return _langkah(r, "besi")
@bunyi("langkah_kisi", 6, "langkah")
def _(r, i): return _langkah(r, "kisi")
@bunyi("langkah_air", 6, "langkah")
def _(r, i): return _langkah(r, "air")
@bunyi("langkah_lantai", 6, "langkah")
def _(r, i): return _langkah(r, "lantai")
@bunyi("langkah_karet", 4, "langkah")
def _(r, i): return _langkah(r, "karet")
@bunyi("langkah", 5, "langkah")
def _(r, i):
    a, b = _langkah(r, "lantai"), _langkah(r, "besi")
    m = min(len(a), len(b)); return a[:m] + 0.35 * b[:m]


# ================================================================== pemain
@bunyi("lari_napas", 1, "napas", loop=True)
def _(r, i):
    n = N(7.8); y = np.zeros(n)
    for k in range(6):
        t = k * 1.3 + r.uniform(-0.03, 0.03)
        tumpuk(y, napas_(r.uniform(0.46, 0.54), r, True, r.uniform(0.6, 0.75)), t + 0.05, 1, True)
        tumpuk(y, napas_(r.uniform(0.58, 0.68), r, False, r.uniform(0.9, 1.1)), t + 0.62, 1, True)
    return y


@bunyi("detak_jantung", 1, "jantung", loop=True)
def _(r, i):
    n = N(5.0); y = np.zeros(n)
    for k in range(6):
        t = k * 5.0 / 6 + r.uniform(-0.012, 0.012)
        g = r.uniform(0.9, 1.05)
        tumpuk(y, debuk(r, 50, 0.055, 0.4, 0.28, 0.45, 240), t + 0.03, g, True)
        tumpuk(y, debuk(r, 66, 0.034, 0.3, 0.25, 0.4, 330), t + 0.03 + 0.27, 0.62 * g, True)
    return jenuh(y, 1.3) + 0.012 * warna(n, r, bp(60, 400, 1), True)


@bunyi("detak", 2, "jantung1")
def _(r, i):
    y = np.zeros(N(0.8))
    tumpuk(y, debuk(r, 50, 0.055, 0.4, 0.28, 0.45, 240), 0.0); tumpuk(y, debuk(r, 66, 0.034, 0.3, 0.25, 0.4, 330), 0.27, 0.62)
    return y


def _pukulan_badan(r, basah=0.4, f=78):
    y = np.zeros(N(0.6)); n = len(y)
    tumpuk(y, debuk(r, f, 0.03, 0.45, 0.45, 1.1, 1300), 0, 0.85)
    tumpuk(y, norm(warna(N(0.2), r, bp(400, 4200, 1)) * luruh(N(0.2), 0.015, 0.0006)), 0, 0.95)
    b = saring(retak(n, detik(n, [(0, 3000), (0.05, 1600), (0.16, 0), (0.6, 0)]), r, 1.0), bp(500, 3600, 1))
    return y + basah * norm(b)


@bunyi("kena_1stperson", 4, "luka", stereo=True)
def _(r, i):
    y = np.zeros(N(1.1))
    tumpuk(y, _pukulan_badan(r, 0.5, r.uniform(62, 74)), 0, 1.0)
    f = r.uniform(118, 135)
    g = suara(0.34, [(0, f * 1.25), (0.2, f * 1.45), (1, f * 0.8)], [(0, EH), (1, O_)], r, [(0, 0), (0.08, 1), (0.35, 0.8), (1, 0)], 0.5, 0.03, 0.18, 0.15, 0.1, 0.5, None, 1.0, 1.3)
    tumpuk(y, norm(g), 0.045, 0.42)
    tumpuk(y, norm(napas_(0.4, r)), 0.2, 0.16)
    n = len(y); t = np.arange(n) / SR              # telinga berdenging tipis
    y += 0.018 * np.sin(TAU * 3950 * t + 0.4 * goyang(n, 6, r)) * detik(n, [(0, 0), (0.05, 1), (0.3, 0.6), (1.1, 0)])
    return gema(lebar(y, r, 6), "kecil", 0.1, 0.2)


@bunyi("sakit", 4, "luka")
def _(r, i):
    y = np.zeros(N(0.7)); tumpuk(y, _pukulan_badan(r, 0.7), 0); return y


@bunyi("mati_pemain", 1, "luka", stereo=True)
def _(r, i):
    n = N(5.2); y = np.zeros(n)
    tumpuk(y, _pukulan_badan(r, 0.6, 58), 0, 1.0)
    e = suara(1.5, [(0, 150), (0.15, 172), (0.6, 108), (1, 70)], [(0, EH), (0.5, O_), (1, U_)], r, [(0, 0), (0.05, 1), (0.3, 0.7), (0.7, 0.3), (1, 0)], 0.68, 0.035, 0.25, 0.2, 0.25, 1.1, None, 0.97, 1.4)
    tumpuk(y, norm(e), 0.12, 0.45)
    tumpuk(y, debuk(r, 70, 0.07, 0.6, 0.4, 0.8, 700), 1.02, 0.85); tumpuk(y, debuk(r, 95, 0.05, 0.4, 0.3, 0.9, 900), 1.17, 0.5)
    tumpuk(y, kain(0.6, r, ((0.12, 0.08), (0.32, 0.1))), 0.95, 0.2)
    for k, t in enumerate((1.9, 2.75, 3.8)):
        tumpuk(y, debuk(r, 46, 0.06, 0.4, 0.28, 0.3, 200), t, 0.6 - 0.13 * k); tumpuk(y, debuk(r, 60, 0.04, 0.3, 0.2, 0.3, 260), t + 0.31, 0.36 - 0.09 * k)
    a = saring(y, lp(700, 2)); k = detik(n, [(0, 0), (0.9, 0), (2.4, 1), (5.2, 1)])   # dunia meredam
    y = y * (1 - k) + 1.35 * a * k
    d = warna(n, r, bp(38, 160, 2)) * detik(n, [(0, 0), (1.5, 0.02), (3.4, 0.05), (5.2, 0)])
    return gema(lebar(y + d, r, 9), "aula", 0.22, 0.8)


@bunyi("perban", 2, "tangan")
def _(r, i):
    y = np.zeros(N(2.0))
    # sobek: letupan serat yang mempercepat
    n = N(0.42); e = garis(n, [(0, 0.2), (0.7, 1), (0.9, 1), (1, 0)])
    s = saring(retak(n, 500 + 3600 * e, r, 0.7) * e, bp(700, 5200, 1) * puncak(2300, 1.4, 7))
    tumpuk(y, norm(s), 0.05, 0.8)
    for k in range(3):
        tumpuk(y, kain(0.42, r, ((0.14, 0.055), (0.27, 0.05)), 260, 2800), 0.55 + k * 0.40 + r.uniform(-0.03, 0.03), r.uniform(0.45, 0.65))
    tumpuk(y, debuk(r, 130, 0.02, 0.2, 0.2, 1.2, 1500), 1.78, 0.45)
    return y


@bunyi("senter", 3, "tangan")
def _(r, i):
    y = np.zeros(N(0.22))
    tumpuk(y, klek(r, 2600, 0.018, 0.1, 0.5), 0.002, 0.7); tumpuk(y, klek(r, 3300, 0.02, 0.1, 0.35), r.uniform(0.028, 0.04), 1.0)
    return y


# ================================================================== senjata
def _ledak(r, dur, T, pita, lf, dorong, serak=0.25):
    """gelombang Friedlander + derau berpita dengan luruh berbeda + dorongan rendah"""
    n = N(dur); t = np.arange(n) / SR
    c = np.where(t < 8 * T, (1 - t / T) * np.exp(-t / T), 0)
    y = 2.4 * c
    for a, b, tau, g in pita:
        y += g * warna(n, r, bp(a, b, 2)) * luruh(n, tau, 0.0002) * (1 + serak * goyang(n, 220, r))
    f0, f1, tau, g = lf
    f = f1 + (f0 - f1) * np.exp(-t / (tau * 0.5))
    y += g * np.sin(TAU * np.cumsum(f) / SR) * luruh(n, tau, 0.0015)
    return jenuh(y, dorong)


@bunyi("tembak_p9", 5, "senjata", stereo=True)
def _(r, i):
    y = _ledak(r, 0.5, 0.00032, ((120, 420, 0.036, 0.5), (420, 1700, 0.026, 0.9), (1700, 5500, 0.016, 1.25), (5500, 15000, 0.009, 1.1)), (210, 78, 0.036, 0.95), 1.6)
    tumpuk(y, klek(r, 1500, 0.045, 0.2, 0.3), 0.034, 0.10); tumpuk(y, klek(r, 1200, 0.05, 0.2, 0.5), 0.072, 0.13)
    z = gema(lebar(y, r, 3), "lorong", 0.34, 1.0)
    z += 0.10 * gema(lebar(y, r, 5), "kecil", 1.0, 1.0)[:len(z)]
    d = denting_kecil(r, (3300, 4600), 0.2, 6, 0.7, 0.09)
    s = geser(d, 0.45); a = N(r.uniform(0.42, 0.52)); m = min(len(s), len(z) - a)
    z[a:a + m] += 0.028 * s[:m]
    return z


@bunyi("tembak_ar7", 6, "senjata", stereo=True)
def _(r, i):
    y = _ledak(r, 0.42, 0.00026, ((140, 480, 0.026, 0.6), (480, 2100, 0.020, 1.05), (2100, 6500, 0.013, 1.3), (6500, 16000, 0.007, 1.15)), (185, 88, 0.028, 0.9), 1.9, 0.3)
    tumpuk(y, klek(r, 1150, 0.03, 0.2, 0.5), 0.030, 0.12); tumpuk(y, klek(r, 1700, 0.03, 0.2, 0.4), 0.058, 0.12)
    z = gema(lebar(y, r, 3), "lorong", 0.30, 0.85)
    d = denting_kecil(r, (3000, 4200), 0.2, 6, 0.7, 0.09)
    s = geser(d, 0.45); a = N(r.uniform(0.40, 0.5)); m = min(len(s), len(z) - a)
    z[a:a + m] += 0.022 * s[:m]
    return z


@bunyi("tembak_sg4", 4, "senjata_berat", stereo=True)
def _(r, i):
    y = _ledak(r, 0.8, 0.00055, ((60, 300, 0.085, 0.8), (300, 1200, 0.055, 1.05), (1200, 4200, 0.032, 1.15), (4200, 14000, 0.016, 0.9)), (140, 46, 0.09, 1.3), 1.9, 0.35)
    tumpuk(y, _ledak(r, 0.3, 0.0004, ((300, 2500, 0.02, 0.8),), (120, 60, 0.03, 0.4), 1.2), 0.009, 0.25)
    z = gema(lebar(y, r, 4), "lorong", 0.42, 1.7)
    b = gema(lebar(y, r, 7), "aula", 1.0, 1.7)[:len(z)]
    return z + 0.16 * b


@bunyi("tembak_tb1", 4, "senjata_senyap", stereo=True)
def _(r, i):
    n = N(0.9); y = np.zeros(n)
    tumpuk(y, klek(r, 1400, 0.04, 0.2, 0.7), 0.0, 0.45)
    g = warna(n, r, bp(380, 7500, 1) * puncak(1250, 1.4, 6)) * detik(n, [(0, 0), (0.005, 1), (0.035, 0.55), (0.09, 0.16), (0.22, 0.04), (0.6, 0.0), (0.9, 0)])
    y += 0.42 * g
    tumpuk(y, debuk(r, 115, 0.035, 0.4, 0.5, 0.7, 1400), 0.004, 0.95)
    tumpuk(y, pukul(0.5, mode_batang(r.uniform(400, 440), r, 0.22, 0.5, 7), 0.0009, r), 0.012, 0.26)      # tabung berdentang
    m = N(0.22); f = garis(m, [(0, 2600), (1, 700)], True)                                               # tombak meluncur
    w = saring_sapu(warna(m, r, hp(300, 1)), f, 3.0) * garis(m, [(0, 0), (0.15, 1), (1, 0)])
    tumpuk(y, norm(w), 0.02, 0.22)
    return gema(lebar(y, r, 4), "lorong", 0.16, 0.7)


def saring_sapu(x, f, q):
    """pita bergerak (2 kutub) sepanjang lintasan f"""
    fr = np.linspace(0, 1, len(f))
    def hh(t, ff):
        c = np.interp(t, fr, f)[:, None]
        k = 1j * ff[None, :]
        return (k * c / q) / (c * c - ff[None, :] ** 2 + k * c / q + 1e-9)
    y = saring_waktu(x, hh, 128, 1024)
    return y / (np.std(y) + 1e-12)


@bunyi("tembak", 4, "senjata")
def _(r, i):
    y = _ledak(r, 0.5, 0.0004, ((110, 420, 0.04, 0.55), (420, 1700, 0.028, 0.95), (1700, 5500, 0.017, 1.2), (5500, 14000, 0.009, 0.95)), (190, 70, 0.04, 1.0), 1.7)
    return gema(y, "lorong", 0.4, 1.0)


@bunyi("pompa_sg4", 3, "tangan_keras")
def _(r, i):
    y = np.zeros(N(0.75))
    def geserk(d, naik): 
        m = N(d); return norm(seret(d, r, mode_pelat(900, 1.6, 20, r, 0.05, 0.4), [(0, 0.2), (0.7, 1), (1, 0.1)] if naik else [(0, 0.6), (0.8, 1), (1, 0.2)], 3800, 0.6))
    a = 0.02; b = r.uniform(0.25, 0.29)
    tumpuk(y, geserk(0.10, True), a, 0.22); tumpuk(y, klek(r, 780, 0.07, 0.3, 0.9, 0.0005, 22), a + 0.098, 0.95)
    tumpuk(y, klek(r, 1500, 0.04, 0.2, 0.3), a + 0.125, 0.3)
    tumpuk(y, geserk(0.09, False), b, 0.26); tumpuk(y, klek(r, 620, 0.09, 0.3, 1.1, 0.0005, 24), b + 0.088, 1.0)
    tumpuk(y, klek(r, 1900, 0.03, 0.2, 0.2), b + 0.105, 0.35)
    tumpuk(y, denting_kecil(r, (1400, 1900), 0.07, 4, 0.3, 0.06), b + 0.16, 0.07)
    return gema(y, "kecil", 0.10, 0.3)


@bunyi("isi_p9", 2, "tangan_keras")
def _(r, i):
    y = np.zeros(N(1.62))
    tumpuk(y, klek(r, 2300, 0.03, 0.15, 0.4), 0.08, 0.55)
    tumpuk(y, seret(0.13, r, mode_pelat(1300, 1.7, 16, r, 0.03, 0.4), [(0, 0.3), (0.5, 1), (1, 0.2)], 3000), 0.10, 0.16)
    tumpuk(y, kain(0.5, r, ((0.12, 0.05), (0.3, 0.07))), 0.26, 0.13)
    tumpuk(y, klek(r, 1500, 0.03, 0.15, 0.4), 0.76, 0.28)
    tumpuk(y, seret(0.09, r, mode_pelat(1300, 1.7, 16, r, 0.03, 0.4), [(0, 1), (1, 0.4)], 3000), 0.79, 0.18)
    tumpuk(y, klek(r, 950, 0.05, 0.25, 1.0, 0.0005), 0.89, 0.9)
    tumpuk(y, seret(0.08, r, mode_pelat(1000, 1.7, 16, r, 0.04, 0.4), [(0, 0.4), (1, 1)], 3500), 1.22, 0.2)
    tumpuk(y, klek(r, 1250, 0.05, 0.25, 0.6), 1.30, 0.55); tumpuk(y, klek(r, 850, 0.07, 0.3, 0.9), 1.40, 1.0)
    return gema(y, "kecil", 0.08, 0.2)


@bunyi("isi_ar7", 2, "tangan_keras")
def _(r, i):
    y = np.zeros(N(2.1))
    tumpuk(y, klek(r, 1700, 0.035, 0.2, 0.5), 0.16, 0.6)
    tumpuk(y, seret(0.16, r, mode_pelat(1000, 1.7, 16, r, 0.03, 0.4), [(0, 0.4), (0.5, 1), (1, 0.2)], 2600), 0.18, 0.2)
    tumpuk(y, kain(0.5, r, ((0.12, 0.05), (0.3, 0.07))), 0.5, 0.14)
    tumpuk(y, klek(r, 1300, 0.03, 0.15, 0.5), 1.12, 0.35)
    tumpuk(y, klek(r, 720, 0.06, 0.28, 1.0, 0.0005), 1.42, 1.0)
    tumpuk(y, seret(0.08, r, mode_pelat(900, 1.7, 16, r, 0.04, 0.4), [(0, 0.4), (1, 1)], 3200), 1.70, 0.25)
    tumpuk(y, klek(r, 1100, 0.05, 0.25, 0.7), 1.78, 0.6); tumpuk(y, klek(r, 760, 0.07, 0.3, 1.0), 1.88, 1.0)
    return gema(y, "kecil", 0.08, 0.2)


@bunyi("isi_ulang", 2, "tangan_keras")
def _(r, i): return DAFTAR["isi_p9"]["fn"](r, i)


@bunyi("isi_sg4", 4, "tangan_keras")
def _(r, i):
    y = np.zeros(N(0.55))
    tumpuk(y, klek(r, 1300, 0.02, 0.15, 0.9), 0.02, 0.25)
    tumpuk(y, seret(0.14, r, mode_pelat(1100, 1.5, 14, r, 0.03, 0.4), [(0, 0.3), (0.8, 1), (1, 0.2)], 2400, 0.8), 0.07, 0.24)
    tumpuk(y, klek(r, 1150, 0.045, 0.25, 0.8), 0.215, 0.95); tumpuk(y, klek(r, 2300, 0.03, 0.2, 0.2), 0.24, 0.3)
    return gema(y, "kecil", 0.08, 0.2)


@bunyi("isi_tb1", 2, "tangan_keras")
def _(r, i):
    y = np.zeros(N(2.2))
    tumpuk(y, seret(0.35, r, mode_batang(620, r, 0.15, 0.5, 8), [(0, 0.2), (0.6, 1), (1, 0.4)], 1600), 0.08, 0.3)
    tumpuk(y, klek(r, 900, 0.08, 0.3, 0.8), 0.45, 0.7)
    for k in range(6): tumpuk(y, klek(r, 1500 + 60 * k, 0.03, 0.15, 0.45), 0.8 + k * 0.105 + r.uniform(-0.008, 0.008), 0.35 + 0.05 * k)
    n = N(0.4); tumpuk(y, norm(desis(n, r, 1500, 9000) * garis(n, [(0, 0), (0.06, 1), (0.5, 0.25), (1, 0)])), 1.52, 0.2)
    tumpuk(y, klek(r, 700, 0.09, 0.3, 1.2, 0.0006), 1.9, 1.0)
    return gema(y, "kecil", 0.1, 0.25)


@bunyi("kosong", 3, "tangan")
def _(r, i):
    y = np.zeros(N(0.2)); tumpuk(y, klek(r, 2000, 0.028, 0.15, 0.35), 0.001, 1.0); tumpuk(y, klek(r, 2700, 0.02, 0.1, 0.2), 0.022, 0.25); return y


@bunyi("pisau_ayun", 4, "ayun")
def _(r, i):
    d = r.uniform(0.26, 0.33); n = N(d)
    p = r.uniform(0.4, 0.5)
    f = garis(n, [(0, 380), (p, r.uniform(1500, 1900)), (1, 450)], True)
    y = saring_sapu(derau(n, r), f, 1.6) + 0.35 * saring_sapu(derau(n, r), f * 2.7, 4.0)
    e = np.exp(-0.5 * ((np.linspace(0, 1, n) - p) / 0.16) ** 2)
    y = y * e * (1 + 0.2 * goyang(n, 50, r))
    return norm(y) + 0.12 * np.pad(kain(d, r, ((d * 0.3, 0.05),)), (0, 2))[:n]


@bunyi("pisau_kena", 4, "tabrak")
def _(r, i):
    y = np.zeros(N(0.5)); n = len(y)
    tumpuk(y, debuk(r, 115, 0.03, 0.3, 0.4, 0.8, 1400), 0, 0.8)
    m = N(0.18); s = saring(retak(m, garis(m, [(0, 5200), (0.4, 2600), (1, 300)]), r, 0.8), bp(700, 6500, 1) * puncak(1700, 1.3, 6)) * garis(m, [(0, 1), (0.5, 0.5), (1, 0)])
    tumpuk(y, norm(s), 0.002, 0.8)
    b = gelembung(n, detik(n, [(0, 0), (0.03, 500), (0.12, 260), (0.25, 0), (0.5, 0)]), r, 0.0012, 0.005)
    return y + 0.3 * norm(b) + 0.06 * pukul(0.5, mode_batang(2300, r, 0.12, 0.6, 5), 0.0002, r)


@bunyi("peluru_daging", 5, "tabrak")
def _(r, i):
    y = np.zeros(N(0.45)); n = len(y)
    tumpuk(y, norm(warna(N(0.1), r, bp(900, 9000, 1)) * luruh(N(0.1), 0.0045, 0.0002)), 0, 0.7)
    tumpuk(y, debuk(r, r.uniform(120, 150), 0.026, 0.3, 0.5, 1.0, 1300), 0.001, 1.0)
    s = saring(retak(n, detik(n, [(0, 5000), (0.04, 2600), (0.15, 100), (0.45, 0)]), r, 1.0), bp(400, 3800, 1) * puncak(950, 1.5, 5))
    return y + 0.6 * norm(s) + 0.22 * norm(gelembung(n, detik(n, [(0, 0), (0.03, 700), (0.16, 60), (0.45, 0)]), r, 0.001, 0.0045))


@bunyi("peluru_besi", 5, "tabrak")
def _(r, i):
    y = np.zeros(N(0.9))
    tumpuk(y, pukul(0.8, mode_pelat(r.uniform(330, 520), 1.7, 60, r, 0.42, 0.42), 0.00012, r, 0.4), 0, 0.85)
    tumpuk(y, norm(warna(N(0.1), r, bp(2500, 16000, 1)) * luruh(N(0.1), 0.004, 0.0001)), 0, 0.9)
    tumpuk(y, debuk(r, 210, 0.018, 0.2, 0.3, 0.8, 1500), 0, 0.45)
    if i % 2 == 0:                                # rekoset: siulan turun
        m = N(r.uniform(0.4, 0.55)); f = garis(m, [(0, r.uniform(3300, 4200)), (0.3, 2700), (1, 1250)], True)
        w = np.sin(TAU * np.cumsum(f * (1 + 0.012 * np.sin(TAU * np.cumsum(garis(m, [(0, 95), (1, 40)])) / SR))) / SR) * (0.6 + 0.4 * goyang(m, 40, r))
        w += 0.5 * saring_sapu(derau(m, r), f, 14)
        tumpuk(y, norm(w * garis(m, [(0, 0), (0.05, 1), (0.4, 0.4), (1, 0)])), 0.012, 0.16)
    n = len(y); y += 0.12 * norm(saring(retak(n, detik(n, [(0, 1500), (0.12, 500), (0.4, 0), (0.9, 0)]), r, 1.0), bp(3000, 14000, 1)))
    return gema(y, "kecil", 0.15, 0.25)


@bunyi("kena_kepala", 4, "tabrak")
def _(r, i):
    y = np.zeros(N(0.55)); n = len(y)
    for t, g in ((0, 1.0), (r.uniform(0.007, 0.011), 0.7), (r.uniform(0.02, 0.03), 0.4)):    # tulang retak
        tumpuk(y, pukul(0.12, mode_batang(r.uniform(950, 1400), r, 0.03, 0.35, 6, np.array([1, 1.47, 2.09, 2.56, 3.4, 4.7])), 0.00025, r, 0.5), t, 0.8 * g)
    tumpuk(y, debuk(r, 135, 0.032, 0.3, 0.55, 0.8, 1200), 0.001, 1.0)
    tumpuk(y, norm(warna(N(0.1), r, bp(2500, 13000, 1)) * luruh(N(0.1), 0.004, 0.0001)), 0, 0.55)
    y += 0.4 * norm(saring(retak(n, detik(n, [(0, 0), (0.02, 3400), (0.12, 700), (0.25, 0), (0.55, 0)]), r, 1.0), bp(600, 4800, 1)))
    return y + 0.35 * norm(gelembung(n, detik(n, [(0, 0), (0.04, 600), (0.2, 80), (0.55, 0)]), r, 0.0012, 0.005))


@bunyi("bunuh", 3, "konfirmasi", stereo=True)
def _(r, i):
    y = np.zeros(N(0.7))
    tumpuk(y, debuk(r, 70, 0.05, 0.5, 0.5, 0.6, 700), 0, 0.8)
    tumpuk(y, klek(r, 1250, 0.05, 0.2, 0.6), 0.0, 0.75)
    tumpuk(y, nada(293.66, 0.6, r, 0.42, (1, 2.756, 5.4), (1, 0.35, 0.15), 0.0012), 0.0, 0.42)
    tumpuk(y, nada(440.0, 0.55, r, 0.5, (1, 2.756, 5.4), (1, 0.3, 0.12), 0.0012), 0.062, 0.5)
    return gema(lebar(y, r, 5), "lembut", 0.14, 0.4)


# ================================================================== barang
def _kilau(r, urut, dur=1.1, t60=0.9, g=0.32):
    """buntut nada lembut; semua barang satu keluarga nada (D minor)"""
    y = np.zeros(N(dur))
    for t, f, a in urut:
        tumpuk(y, nada(f, dur, r, t60), t, a); tumpuk(y, nada(f * 1.0035, dur, r, t60 * 0.8), t + 0.007, a * 0.5)
    return 0.55 * g * norm(y)


def _barang(r, fisik, kilau, basah=0.2, geser_=0.0):
    n = max(len(fisik), len(kilau)); a = np.zeros((n, 2))
    a[:len(fisik)] += lebar(fisik, r, 4); a[:len(kilau)] += lebar(kilau, r, 8)
    return gema(a, "lembut", basah, 0.5)


@bunyi("ambil_peluru", 4, "barang", stereo=True)
def _(r, i):
    y = np.zeros(N(0.7))
    tumpuk(y, debuk(r, 150, 0.022, 0.2, 0.3, 1.0, 1200), 0.0, 0.75)
    for k in range(7): tumpuk(y, denting_kecil(r, (2300, 4200), 0.10, 3, 0.3, 0.022), r.uniform(0.0, 0.17) ** 1.1, r.uniform(0.15, 0.42))
    tumpuk(y, klek(r, 1400, 0.04, 0.2, 0.9), 0.17, 0.6)
    return _barang(r, y, _kilau(r, ((0.12, 440.0, 0.8), (0.19, 587.33, 1.0)), 0.8, 0.55, 0.25))


@bunyi("ambil_obat", 3, "barang", stereo=True)
def _(r, i):
    y = np.zeros(N(0.8))
    tumpuk(y, kain(0.5, r, ((0.08, 0.04), (0.24, 0.06)), 300, 5000), 0, 0.45)
    for k in range(4): tumpuk(y, pukul(0.12, mode_batang(r.uniform(700, 1150), r, 0.025, 0.4, 5, np.array([1, 1.6, 2.3, 3.1, 4.4])), 0.0005, r), 0.05 + 0.055 * k + r.uniform(0, 0.02), 0.6)  # pil dalam botol
    tumpuk(y, debuk(r, 170, 0.02, 0.2, 0.2, 0.9, 1100), 0.27, 0.5)
    return _barang(r, y, _kilau(r, ((0.10, 349.23, 0.8), (0.2, 440.0, 0.9), (0.30, 698.46, 1.0)), 1.2, 1.0, 0.42), 0.28)


@bunyi("ambil_kunci", 3, "barang", stereo=True)
def _(r, i):
    y = np.zeros(N(0.8))
    for k in range(8): tumpuk(y, denting_kecil(r, (2700, 5600), 0.24, 3, 0.4, 0.035), r.uniform(0, 0.3), r.uniform(0.25, 0.6))
    tumpuk(y, klek(r, 1900, 0.05, 0.2, 0.4), 0.0, 0.5)
    return _barang(r, y, _kilau(r, ((0.14, 587.33, 0.8), (0.27, 880.0, 1.0)), 1.4, 1.3, 0.42), 0.3)


@bunyi("ambil_dokumen", 3, "barang", stereo=True)
def _(r, i):
    y = np.zeros(N(0.85)); m = N(0.55)
    p = kertas(0.55, r, 1500) * garis(m, [(0, 0), (0.12, 1), (0.35, 0.5), (0.6, 0.9), (1, 0)])
    tumpuk(y, p, 0, 0.9); tumpuk(y, norm(warna(N(0.25), r, bp(220, 1600, 1)) * garis(N(0.25), [(0, 0), (0.2, 1), (1, 0)])), 0.30, 0.28)
    tumpuk(y, debuk(r, 190, 0.014, 0.15, 0.2, 1.4, 1800), 0.44, 0.35)
    return _barang(r, y, _kilau(r, ((0.2, 293.66, 0.9), (0.34, 440.0, 0.8)), 1.2, 1.1, 0.3), 0.28)


@bunyi("ambil_senjata", 2, "barang", stereo=True)
def _(r, i):
    y = np.zeros(N(1.1))
    tumpuk(y, debuk(r, 105, 0.04, 0.3, 0.3, 0.9, 900), 0.0, 0.7); tumpuk(y, klek(r, 700, 0.09, 0.3, 0.9), 0.005, 0.6)
    tumpuk(y, seret(0.12, r, mode_pelat(900, 1.6, 20, r, 0.05, 0.4), [(0, 0.2), (1, 1)], 3600), 0.32, 0.22)
    tumpuk(y, klek(r, 820, 0.08, 0.3, 1.0, 0.0005), 0.44, 0.9); tumpuk(y, klek(r, 640, 0.1, 0.3, 1.0, 0.0005), 0.56, 1.0)
    k = _kilau(r, ((0.44, 146.83, 1.0), (0.56, 220.0, 0.9), (0.70, 293.66, 0.9)), 1.9, 1.6, 0.42)
    return _barang(r, y, k, 0.3)


@bunyi("ambil_pita", 3, "barang", stereo=True)
def _(r, i):
    y = np.zeros(N(0.8))
    pl = np.array([1, 1.42, 1.97, 2.6, 3.5])
    for t, g in ((0, 0.8), (0.028, 0.5), (0.2, 0.7), (0.215, 0.6)): tumpuk(y, pukul(0.15, mode_batang(r.uniform(820, 1000), r, 0.035, 0.4, 5, pl), 0.0005, r), t, g)
    for k in range(5): tumpuk(y, pukul(0.1, mode_batang(1900, r, 0.015, 0.4, 5, pl), 0.0003, r), 0.05 + 0.022 * k, 0.14)
    m = N(0.5); f = garis(m, [(0, 200), (0.35, 520), (1, 480)], True)            # gulungan naik ke kecepatan
    w = np.sin(TAU * np.cumsum(f * (1 + 0.01 * goyang(m, 9, r))) / SR) * garis(m, [(0, 0), (0.3, 1), (1, 0)])
    tumpuk(y, norm(w + 0.25 * warna(m, r, bp(800, 5000, 1)) * garis(m, [(0, 0), (0.3, 1), (1, 0)])), 0.24, 0.10)
    return _barang(r, y, _kilau(r, ((0.22, 440.0, 0.8), (0.32, 523.25, 0.8), (0.42, 659.26, 1.0)), 1.2, 1.0, 0.36), 0.26)


@bunyi("ambil", 3, "barang")
def _(r, i):
    y = np.zeros(N(0.5))
    tumpuk(y, kain(0.3, r, ((0.06, 0.03), (0.14, 0.04)), 350, 4800), 0, 0.5); tumpuk(y, klek(r, 1600, 0.04, 0.2, 0.7), 0.09, 0.5)
    k = _kilau(r, ((0.08, 440.0, 0.7), (0.14, 587.33, 1.0)), 0.7, 0.5, 0.3)
    n = max(len(y), len(k)); z = np.zeros(n); z[:len(y)] += y; z[:len(k)] += k
    return gema(z, "kecil", 0.12, 0.2)


@bunyi("magnet", 3, "ayun")
def _(r, i):
    d = 0.42; n = N(d)
    f = garis(n, [(0, 260), (0.75, 1500), (1, 2300)], True)
    y = saring_sapu(derau(n, r), f, 1.8) * garis(n, [(0, 0), (0.3, 0.25), (0.75, 1), (0.9, 0.6), (1, 0)]) ** 1.3
    k = nada(880, 0.2, r, 0.15) * 0.12
    y = norm(y); z = np.zeros(N(0.55)); z[:n] = y; tumpuk(z, k, 0.36, 1.0); tumpuk(z, debuk(r, 190, 0.015, 0.15, 0.2, 0.8, 900), 0.37, 0.25)
    return z


@bunyi("tujuan_baru", 1, "konfirmasi", stereo=True)
def _(r, i):
    y = np.zeros(N(1.8))
    tumpuk(y, debuk(r, 73.4, 0.12, 0.8, 0.15, 0.2, 300), 0, 0.55)
    y += _kilau(r, ((0.0, 293.66, 0.9), (0.17, 440.0, 1.0), (0.17, 659.26, 0.35)), 1.8, 1.8, 0.7)
    return gema(lebar(y, r, 9), "lembut", 0.4, 1.2)


@bunyi("bab_baru", 1, "konfirmasi", stereo=True)
def _(r, i):
    n = N(6.5); y = np.zeros(n); m = N(1.35)
    e = np.linspace(0, 1, m) ** 3.2                                                # hisapan terbalik
    s = konv(retak(m, 60, r, 0.6), modal(N(1.0), *mode_pelat(170, 1.6, 50, r, 1.2, 0.35), r))[:m]
    tumpuk(y, norm(rms1(s) * e + 0.6 * warna(m, r, bp(300, 5000, 1)) * e), 0, 0.42)
    t = 1.35
    tumpuk(y, debuk(r, 41, 0.75, 3.6, 0.6, 0.4, 260), t, 1.0); tumpuk(y, debuk(r, 82, 0.2, 1.2, 0.6, 0.8, 900), t, 0.6)
    tumpuk(y, pukul(4.5, mode_pelat(73.4, 1.83, 60, r, 4.5, 0.75), 0.006, r), t, 0.38)
    for f, g in ((146.83, 0.8), (220, 0.6), (349.23, 0.4)): tumpuk(y, nada(f, 4.5, r, 4.2, lunak=0.005), t + 0.02, 0.16 * g)
    return gema(lebar(y, r, 12), "aula", 0.45, 1.6)


@bunyi("simpan", 1, "konfirmasi", stereo=True)
def _(r, i):
    y = np.zeros(N(2.6))
    tumpuk(y, klek(r, 900, 0.05, 0.25, 1.0, 0.0006), 0.0, 0.75); tumpuk(y, klek(r, 1500, 0.03, 0.15, 0.4), 0.045, 0.3)
    m = N(0.9); f = garis(m, [(0, 60), (0.25, 165), (1, 160)], True)
    w = np.sin(TAU * np.cumsum(f) / SR) + 0.4 * np.sin(TAU * 2 * np.cumsum(f) / SR + 1) + 0.5 * warna(m, r, bp(700, 5000, 1))
    tumpuk(y, norm(w * garis(m, [(0, 0), (0.1, 1), (0.8, 0.8), (1, 0)])), 0.06, 0.10)
    tumpuk(y, klek(r, 1100, 0.04, 0.2, 0.8, 0.0005), 0.95, 0.5)
    y += _kilau(r, ((0.34, 174.61, 0.9), (0.46, 261.63, 0.8), (0.58, 349.23, 0.8), (0.70, 440.0, 0.7), (0.86, 659.26, 0.5)), 2.6, 2.4, 0.62)
    return gema(lebar(y, r, 9), "lembut", 0.4, 1.2)


# ================================================================== dunia
def _dentang(r, f1, dur=1.4, t60=0.9, lb=0.0012, rendah=70, g_rendah=0.8, jml=60):
    """benturan baja tebal"""
    y = np.zeros(N(dur))
    tumpuk(y, pukul(dur, mode_pelat(f1, r.uniform(1.4, 1.8), jml, r, t60, 0.6), lb, r, 0.3), 0, 0.75)
    tumpuk(y, debuk(r, rendah, 0.034 if jml <= 40 else 0.07, min(dur, 0.9), 0.35, 0.7, 800), 0, g_rendah * (0.7 if jml <= 40 else 1))
    tumpuk(y, norm(warna(N(0.1), r, bp(900, 7000, 1)) * luruh(N(0.1), 0.006, 0.0003)), 0, 0.35)
    return norm(y)


def _motor_naik(dur, r, f, amp, selubung, derau_=0.4, pita=(300, 4000)):
    """motor servo tak berulang: harmonik mengikuti putaran"""
    n = N(dur); ff = garis(n, f, True) * (1 + 0.006 * goyang(n, 8, r)); ph = TAU * np.cumsum(ff) / SR
    y = sum(a * (1 + 0.3 * goyang(n, 12, r)) * np.sin(k * ph + r.uniform(0, 6)) for k, a in enumerate(amp, 1))
    z = warna(n, r, bp(*pita, 1)) * (1 + 0.5 * np.sin(ph / 4)) * (1 + 0.3 * goyang(n, 25, r))
    return norm((rms1(y) + derau_ * z) * garis(n, selubung))


@bunyi("pintu_geser", 3, "dunia")
def _(r, i):
    y = np.zeros(N(1.9))
    tumpuk(y, klek(r, 700, 0.07, 0.3, 1.0, 0.0006), 0.0, 0.55)
    m = N(0.5); tumpuk(y, norm(desis(m, r, 1300, 9500) * garis(m, [(0, 0), (0.03, 1), (0.3, 0.35), (1, 0)])), 0.03, 0.38)
    tumpuk(y, _motor_naik(1.2, r, [(0, 58), (0.2, 118), (0.8, 124), (1, 70)], (1, 0.7, 0.5, 0.45, 0.25, 0.3, 0.15, 0.2), [(0, 0), (0.1, 1), (0.85, 0.9), (1, 0)], 0.5), 0.12, 0.30)
    tumpuk(y, seret(1.15, r, mode_pelat(190, 1.7, 40, r, 0.16, 0.5), [(0, 0), (0.15, 0.8), (0.8, 1), (1, 0)], 1500, 0.7), 0.15, 0.42)
    tumpuk(y, _dentang(r, 130, 0.7, 0.3, 0.002, 66, 1.0), 1.3, 1.0); tumpuk(y, klek(r, 900, 0.06, 0.3, 0.8), 1.4, 0.4)
    return gema(y, "lorong", 0.14, 0.7)


@bunyi("pintu_berat", 3, "dunia_berat")
def _(r, i):
    y = np.zeros(N(3.3))
    tumpuk(y, _dentang(r, 260, 0.6, 0.3, 0.001, 90, 0.8), 0.0, 0.6); tumpuk(y, klek(r, 600, 0.1, 0.3, 1.0), 0.11, 0.45)
    a = derit_logam(1.75, r, [(0, 34), (0.25, 85), (0.55, 60), (0.8, 118), (1, 48)], mode_pelat(172, 1.6, 50, r, 0.42, 0.5), [(0, 0), (0.12, 0.7), (0.5, 0.5), (0.75, 1), (1, 0)], 0.2, 0.0016)
    tumpuk(y, a, 0.32, 0.42)
    tumpuk(y, seret(1.8, r, mode_pelat(95, 1.7, 40, r, 0.2, 0.5), [(0, 0), (0.2, 0.7), (0.85, 1), (1, 0.3)], 900, 0.5), 0.35, 0.28)
    tumpuk(y, _dentang(r, 74, 1.2, 0.75, 0.003, 46, 1.2, 80), 2.15, 1.0); tumpuk(y, klek(r, 480, 0.12, 0.35, 1.0, 0.0008), 2.27, 0.35)
    return gema(y, "lorong", 0.22, 1.0)


@bunyi("pintu", 3, "dunia")
def _(r, i):
    y = np.zeros(N(1.7))
    tumpuk(y, klek(r, 800, 0.07, 0.3, 0.9), 0, 0.6)
    tumpuk(y, derit_logam(0.85, r, [(0, 60), (0.5, 135), (1, 75)], mode_pelat(240, 1.6, 40, r, 0.3, 0.5), [(0, 0), (0.2, 0.8), (0.7, 1), (1, 0)], 0.2), 0.12, 0.26)
    tumpuk(y, seret(0.9, r, mode_pelat(150, 1.6, 40, r, 0.15, 0.5), [(0, 0), (0.3, 0.8), (1, 0.7)], 1200, 0.6), 0.12, 0.3)
    tumpuk(y, _dentang(r, 112, 0.7, 0.4, 0.002, 62, 1.0), 1.02, 1.0); tumpuk(y, klek(r, 900, 0.05, 0.25, 0.8), 1.1, 0.4)
    return gema(y, "lorong", 0.16, 0.7)


@bunyi("pintu_kunci", 3, "dunia")
def _(r, i):
    y = np.zeros(N(0.9))
    for t, g in ((0, 0.9), (0.10, 0.5), (0.30, 1.0), (0.385, 0.6), (0.44, 0.3)):
        t += r.uniform(0, 0.015)
        tumpuk(y, klek(r, 620, 0.06, 0.3, 1.0, 0.0006), t, g * 0.8); tumpuk(y, _dentang(r, 145, 0.35, 0.16, 0.002, 88, 0.9, 30), t + 0.004, g * 0.55)
    return gema(y, "kecil", 0.15, 0.3)


@bunyi("buka_kunci", 3, "dunia")
def _(r, i):
    y = np.zeros(N(1.1))
    for k in range(4): tumpuk(y, klek(r, 2700, 0.02, 0.1, 0.2), 0.02 + 0.045 * k + r.uniform(0, 0.012), 0.22)
    tumpuk(y, klek(r, 1300, 0.04, 0.2, 0.7), 0.33, 0.5)
    tumpuk(y, seret(0.12, r, mode_pelat(700, 1.6, 20, r, 0.06, 0.4), [(0, 0.3), (1, 1)], 2600), 0.38, 0.2)
    tumpuk(y, klek(r, 560, 0.09, 0.35, 1.3, 0.0007, 26), 0.5, 1.0); tumpuk(y, debuk(r, 105, 0.03, 0.3, 0.3, 0.6, 700), 0.5, 0.6)
    return gema(y, "kecil", 0.16, 0.35)


@bunyi("palang", 2, "dunia")
def _(r, i):
    y = np.zeros(N(1.7)); b = mode_batang(r.uniform(205, 230), r, 0.7, 0.5, 8)
    tumpuk(y, seret(0.75, r, b, [(0, 0.1), (0.3, 0.9), (0.7, 0.6), (1, 1)], 1500, 0.4), 0.02, 0.5)
    tumpuk(y, pukul(0.9, b, 0.0008, r, 0.3), 0.76, 0.85); tumpuk(y, _dentang(r, 170, 0.7, 0.35, 0.0015, 75, 0.9), 0.765, 0.8)
    for t, g in pantul(0.09, 0.6, 4, r)[1:]: tumpuk(y, pukul(0.5, b, 0.0006, r, 0.3), 0.78 + t, 0.4 * g)
    return gema(y, "lorong", 0.16, 0.6)


@bunyi("tuas", 3, "dunia")
def _(r, i):
    y = np.zeros(N(1.0))
    for k in range(5): tumpuk(y, klek(r, 1150 + 40 * k, 0.03, 0.15, 0.6), 0.02 + 0.058 * k + r.uniform(0, 0.006), 0.3 + 0.05 * k)
    tumpuk(y, derit_logam(0.3, r, [(0, 150), (1, 260)], mode_pelat(420, 1.6, 24, r, 0.12, 0.4), [(0, 0), (0.5, 1), (1, 0.3)]), 0.0, 0.14)
    tumpuk(y, _dentang(r, 230, 0.55, 0.25, 0.001, 92, 0.9, 40), 0.33, 1.0); tumpuk(y, klek(r, 780, 0.05, 0.25, 0.8), 0.37, 0.4)
    return gema(y, "kecil", 0.2, 0.4)


@bunyi("sakelar", 3, "tangan")
def _(r, i):
    y = np.zeros(N(0.3)); tumpuk(y, klek(r, 1500, 0.03, 0.15, 0.8), 0.0, 0.5); tumpuk(y, klek(r, 1050, 0.045, 0.2, 1.1, 0.0004), 0.035, 1.0); return gema(y, "kecil", 0.08, 0.15)


@bunyi("klik", 3, "tangan")
def _(r, i):
    y = np.zeros(N(0.12)); tumpuk(y, klek(r, 2300, 0.016, 0.1, 0.5), 0.0, 1.0); tumpuk(y, klek(r, 3000, 0.014, 0.08, 0.3), 0.026, 0.4); return y


@bunyi("katup", 2, "dunia")
def _(r, i):
    y = np.zeros(N(2.7)); n = len(y); m = mode_pelat(520, 1.7, 30, r, 0.2, 0.4)
    for k in range(3):
        f = r.uniform(0.9, 1.15)
        tumpuk(y, derit_logam(0.55, r, [(0, 170 * f), (0.4, 420 * f), (0.7, 360 * f), (1, 220 * f)], m, [(0, 0), (0.2, 1), (0.7, 0.7), (1, 0)], 0.10, 0.0005), 0.05 + 0.72 * k, 0.42 - 0.06 * k)
        tumpuk(y, klek(r, 700, 0.06, 0.25, 0.9), 0.62 + 0.72 * k, 0.28)
    w = warna(n, r, bp(260, 2600, 1)) * (1 + 0.25 * goyang(n, 18, r)) * garis(n, [(0, 0), (0.25, 0.05), (0.6, 0.6), (0.9, 1), (1, 0)])
    return gema(y + 0.07 * w + 0.12 * norm(gelembung(n, garis(n, [(0, 0), (0.3, 20), (0.9, 220), (1, 0)]), r, 0.001, 0.008)), "kecil", 0.2, 0.5)


@bunyi("brankas", 1, "dunia")
def _(r, i):
    y = np.zeros(N(3.3))
    t = 0.0
    for k in range(9): t += r.uniform(0.05, 0.085); tumpuk(y, klek(r, 2500, 0.02, 0.1, 0.3), t, r.uniform(0.15, 0.24))
    tumpuk(y, klek(r, 900, 0.06, 0.25, 0.9), 0.85, 0.5)
    for k in range(3): tumpuk(y, _dentang(r, 330 - 30 * k, 0.4, 0.2, 0.0008, 105, 0.9, 30), 1.15 + 0.05 * k, 0.6 + 0.12 * k)
    tumpuk(y, derit_logam(1.1, r, [(0, 26), (0.4, 62), (1, 38)], mode_pelat(205, 1.6, 50, r, 0.35, 0.5), [(0, 0), (0.2, 0.9), (0.7, 0.8), (1, 0)], 0.2, 0.0015), 1.5, 0.35)
    tumpuk(y, seret(1.2, r, mode_pelat(120, 1.5, 30, r, 0.15, 0.6), [(0, 0), (0.3, 1), (1, 0)], 700, 0.7), 1.5, 0.15)
    tumpuk(y, _dentang(r, 98, 0.7, 0.3, 0.004, 58, 1.2, 40), 2.62, 0.6)
    return gema(y, "kecil", 0.18, 0.5)


def _mesin(n, r, f0, amp, tekstur, derau_=0.6, am=0.25, detak=0.0, mode=None, pita=(90, 1400), hz=1.2):
    """mesin berulang: harmonik goyang + derau yang diembuskan putaran + gemeretak penutup"""
    y = rms1(rukun(n, f0, amp, r, 0.35, hz, am, 7))
    ph = TAU * round(f0 * n / SR) * np.arange(n) / n
    z = warna(n, r, bp(*pita, 1), True) * (1 + 0.45 * np.sin(ph) + 0.22 * goyang(n, 14, r, True))
    y = y + derau_ * rms1(z)
    if detak > 0:
        x = np.zeros(n); k0 = round(f0 * n / SR)
        ix = ((np.arange(k0) + 0.04 * r.standard_normal(k0)) * n / k0).astype(int) % n
        x[ix] = np.exp(0.5 * r.standard_normal(k0)) * r.choice([1, 0.4, 0.15], k0)
        h = modal(N(0.4), *mode, r)
        y = y + detak * rms1(konv(x, h, True))
    return y + tekstur * warna(n, r, bp(1500, 9000, 1), True) * (1 + 0.3 * goyang(n, 5, r, True))


@bunyi("lift_jalan", 1, "mesin", loop=True)
def _(r, i):
    n = N(8.0); y = _mesin(n, r, 49.0, (0.5, 1, 0.55, 0.6, 0.2, 0.35, 0.12, 0.2, 0.08, 0.1), 0.03, 0.4, 0.3, 0.25, mode_pelat(240, 1.7, 30, r, 0.1, 0.4))
    for k in range(8):                              # sambungan rel lewat
        t = k * 1.0 + 0.3; tumpuk(y, _dentang(r, 180, 0.5, 0.2, 0.002, 72, 1.0, 30), t, 8.0, True); tumpuk(y, klek(r, 900, 0.07, 0.3, 0.6), t + 0.085, 4.0, True)
    k = rukun(n, 612, (1, 0.3), r, 1.5, 1.0, 0.5, 3) * 0.10
    return konv(y + k, ruang("kecil"), True) * 0.25 + y + k


@bunyi("lift_tiba", 1, "dunia")
def _(r, i):
    y = np.zeros(N(2.6))
    tumpuk(y, _motor_naik(0.6, r, [(0, 98), (1, 36)], (0.6, 1, 0.5, 0.5, 0.2, 0.3), [(0, 0), (0.1, 0.8), (1, 0)], 0.6, (90, 1500)), 0, 0.35)
    tumpuk(y, _dentang(r, 105, 0.9, 0.45, 0.003, 55, 1.1), 0.5, 1.0); tumpuk(y, klek(r, 650, 0.08, 0.3, 1.0), 0.62, 0.4)
    bel = np.array([0.5, 1, 1.19, 1.5, 2.0, 2.74, 3.76, 4.95])
    f = 660.0; tumpuk(y, pukul(1.6, (f * bel, 1.5 * bel ** -0.75, np.array([0.25, 1, 0.5, 0.3, 0.6, 0.35, 0.2, 0.12])), 0.0009, r), 0.95, 0.34)
    return gema(y, "lorong", 0.2, 0.8)


@bunyi("turbin", 1, "mesin", loop=True)
def _(r, i):
    n = N(9.0)
    y = _mesin(n, r, 47.0, (0.7, 1, 0.4, 0.5, 0.15, 0.22, 0.1, 0.12), 0.0, 0.5, 0.22, 0.0, None, (60, 900))
    b = rukun(n, 47 * 13, (1, 0.45, 0.2), r, 0.9, 0.8, 0.45, 2.5)                    # nada sudu, disamarkan derau pita
    b = 0.10 * rms1(b) + 0.22 * warna(n, r, resonan([(611, 9, 1.0), (1222, 9, 0.5), (1833, 8, 0.25)]) * hp(200, 2), True) * (1 + 0.3 * goyang(n, 3, r, True))
    a = 0.30 * warna(n, r, bp(1200, 7000, 1), True) * (1 + 0.2 * goyang(n, 2, r, True))
    y = y + b + a
    return y + 0.3 * konv(y, ruang("aula"), True)


@bunyi("turbin_nyala", 1, "dunia_berat")
def _(r, i):
    d = 7.0; n = N(d); y = np.zeros(n)
    tumpuk(y, _dentang(r, 150, 1.0, 0.5, 0.0015, 60, 1.0), 0, 0.9); tumpuk(y, klek(r, 700, 0.1, 0.3, 1.0), 0.16, 0.5)
    f = garis(n, [(0, 6), (0.12, 9), (0.55, 31), (0.85, 46), (1, 47)], True); ph = TAU * np.cumsum(f) / SR
    e = garis(n, [(0, 0), (0.05, 0.25), (0.5, 0.6), (0.85, 1), (0.95, 0.9), (1, 0)])
    h = sum(a * (1 + 0.25 * goyang(n, 7, r)) * np.sin(k * ph + k) for k, a in enumerate((0.7, 1, 0.4, 0.5, 0.15, 0.25, 0.1, 0.12), 1))
    u = saring_sapu(derau(n, r), np.clip(f * 13, 80, None), 8) * 0.35 + 0.10 * np.sin(13 * ph + 0.6 * goyang(n, 3, r))
    w = warna(n, r, bp(80, 900, 1)) * (1 + 0.6 * np.sin(ph)) * 0.8 + 0.35 * warna(n, r, bp(1200, 7000, 1)) * garis(n, [(0, 0), (0.4, 0.15), (1, 1)])
    x = derit_logam(2.6, r, [(0, 9), (0.5, 30), (1, 60)], mode_pelat(130, 1.7, 50, r, 0.4, 0.5), [(0, 0), (0.15, 1), (1, 0)], 0.25, 0.002)
    tumpuk(y, x, 0.25, 0.35)
    return gema(y + 0.42 * (rms1(h) * 0.7 + w + u) * e, "aula", 0.22, 0.8)


@bunyi("listrik_nyala", 2, "dunia_berat")
def _(r, i):
    d = 2.8; n = N(d); y = np.zeros(n)
    for k, (t, g) in enumerate(((0.0, 0.8), (0.42, 0.9), (0.80, 1.0))):
        tumpuk(y, _dentang(r, 210 - 25 * k, 0.8, 0.4, 0.0012, 64, 1.0), t, g)
        m = N(0.12); tumpuk(y, norm(saring(retak(m, 5000, r, 1.0), bp(1500, 13000, 1)) * garis(m, [(0, 1), (1, 0)])), t + 0.006, 0.35 * g)
    t_ = np.arange(n) / SR; h = sum(a * np.sin(TAU * 100 * k * t_ + k * 1.7) for k, a in ((1, 0.6), (2, 0.6), (3, 0.5), (4, 0.25), (5, 0.35), (6, 0.12), (8, 0.1), (11, 0.08)))
    e = detik(n, [(0, 0), (0.42, 0), (0.47, 0.35), (0.6, 0.12), (0.8, 0.12), (0.86, 1), (1.3, 0.55), (2.4, 0.35), (d, 0)])
    y += 0.16 * rms1(h) * e * (1 + 0.15 * goyang(n, 20, r))
    return gema(y, "aula", 0.24, 0.9)


def _busur(d, r, gerombol=5):
    """busur listrik: letupan bergerbang 100 Hz, cerah dan tidak teratur"""
    n = N(d); t = np.arange(n) / SR; e = np.zeros(n)
    for _ in range(gerombol):
        c = r.uniform(0, d * 0.7); w = r.uniform(0.012, 0.07)
        e += (t >= c) * np.exp(-(t - c).clip(0) / w) * r.uniform(0.4, 1)
    e += np.exp(-t / 0.03)
    g = np.abs(np.sin(np.pi * 100 * t + 0.4 * goyang(n, 20, r))) ** 3
    x = retak(n, 9000 * np.clip(e, 0, 1.2) * (0.15 + g), r, 1.3) * e
    y = saring(x, bp(900, 15000, 1) * puncak(4200, 1.2, 5))
    return norm(y) + 0.25 * norm(warna(n, r, bp(120, 1200, 1)) * e * g)


@bunyi("percik_listrik", 5, "percik")
def _(r, i): return gema(_busur(r.uniform(0.45, 0.9), r, 4 + i), "kecil", 0.1, 0.25)


@bunyi("percik", 4, "percik")
def _(r, i):
    y = np.zeros(N(1.0)); tumpuk(y, _busur(0.6, r, 4), 0, 1.0); tumpuk(y, debuk(r, 120, 0.025, 0.3, 0.4, 0.8, 1200), 0, 0.35)
    for k in range(9): tumpuk(y, pukul(0.05, mode_pelat(r.uniform(2500, 5200), 1.5, 8, r, 0.02, 0.4), 0.0001, r), r.uniform(0.15, 0.8), r.uniform(0.02, 0.08))
    return gema(y, "kecil", 0.12, 0.25)


@bunyi("uap", 1, "mesin", loop=True)
def _(r, i):
    n = N(6.0); g = 1 + 0.10 * goyang(n, 3, r, True) + 0.07 * goyang(n, 40, r, True)
    y = warna(n, r, bp(1500, 5200, 1) * puncak(3300, 2.5, 9) * puncak(6100, 3, 4), True) * g
    y += 0.45 * warna(n, r, bp(140, 900, 1), True) * (1 + 0.35 * goyang(n, 9, r, True))
    y += 0.35 * rms1(saring(retak(n, 350, r, 1.0), bp(1800, 9000, 1), True))
    return y


@bunyi("air_kuras", 1, "mesin", loop=True)
def _(r, i):
    n = N(8.0); g = np.clip(1 + 0.45 * goyang(n, 2.5, r, True), 0.15, None)
    y = 0.55 * warna(n, r, bp(130, 1500, 1), True) * g
    y += 0.22 * warna(n, r, bp(1500, 7500, 1), True) * (1 + 0.25 * goyang(n, 12, r, True))
    y += 0.9 * rms1(gelembung(n, 420 * g ** 2, r, 0.0012, 0.013, 0.1, True))
    y += 0.7 * rms1(gelembung(n, 14 * g, r, 0.012, 0.028, 0.35, True, pangkat=1.0))      # tegukan pipa
    return y + 0.22 * konv(y, ruang("kecil"), True)


@bunyi("alarm", 1, "alarm", loop=True)
def _(r, i):
    n = N(6.0); y = np.zeros(n)
    m = N(1.05); f = garis(m, [(0, 210), (0.12, 372), (0.85, 378), (1, 300)], True) * (1 + 0.004 * goyang(m, 14, r))
    c, _b = celah(m, f, r, 0.45, 0.004, 0.05)
    k = saring(c, bp(260, 4200, 1) * resonan([(640, 4, 1.6), (1320, 5, 1.8), (2450, 6, 1.2), (3300, 8, 0.6)], 0.25))
    k = jenuh(rms1(k) * 0.5, 1.6) * garis(m, [(0, 0), (0.05, 1), (0.88, 1), (1, 0)])
    k += 0.05 * warna(m, r, bp(900, 5000, 1)) * garis(m, [(0, 0), (0.05, 1), (0.88, 1), (1, 0)])
    for a in range(4): tumpuk(y, k, a * 1.5 + 0.04, 1, True)
    return y * 0.8 + 0.5 * konv(y, ruang("lorong"), True)


@bunyi("cairan", 2, "dunia")
def _(r, i):
    d = 2.2; n = N(d); e = garis(n, [(0, 0), (0.1, 0.8), (0.55, 1), (0.8, 0.4), (1, 0)])
    y = gelembung(n, 170 * e * np.clip(1 + 0.7 * goyang(n, 5, r), 0, None), r, 0.0018, 0.010, 0.2)
    y = rms1(y) + 0.25 * warna(n, r, bp(350, 3200, 1)) * e * np.clip(1 + 0.5 * goyang(n, 10, r), 0, None)
    y += 0.8 * rms1(gelembung(n, 7 * e, r, 0.010, 0.02, 0.5, pangkat=1.0)) * 0.7
    # kerak meleleh: desis korosi
    y += 0.22 * rms1(saring(retak(n, 2600 * garis(n, [(0, 0), (0.3, 0.1), (0.7, 1), (1, 0.4)]), r, 0.9), bp(2500, 11000, 1))) * garis(n, [(0, 0), (0.3, 0.2), (0.7, 1), (1, 0)])
    return gema(y, "kecil", 0.12, 0.3)


@bunyi("segel", 2, "dunia")
def _(r, i):
    y = np.zeros(N(1.7))
    for k in range(2): tumpuk(y, klek(r, 850, 0.07, 0.3, 1.0, 0.0005), 0.02 + 0.13 * k, 0.55 + 0.2 * k)
    tumpuk(y, debuk(r, 145, 0.03, 0.3, 0.6, 1.0, 1600), 0.38, 0.9)
    m = N(1.0); e = garis(m, [(0, 0), (0.012, 1), (0.12, 0.6), (0.5, 0.18), (1, 0)])
    f = garis(m, [(0, 5200), (0.3, 3400), (1, 1900)], True)
    tumpuk(y, norm((saring_sapu(derau(m, r), f, 1.5) + 0.5 * desis(m, r, 900, 9000)) * e), 0.385, 0.6)
    return gema(y, "kecil", 0.16, 0.4)


@bunyi("rel_gerak", 1, "dunia_berat")
def _(r, i):
    d = 4.2; y = np.zeros(N(d))
    tumpuk(y, _dentang(r, 120, 0.8, 0.4, 0.002, 58, 1.0), 0, 0.8)
    s = [(0, 0), (0.12, 0.7), (0.5, 1), (0.88, 0.9), (1, 0)]
    tumpuk(y, _motor_naik(3.3, r, [(0, 24), (0.2, 62), (0.85, 66), (1, 20)], (0.8, 1, 0.6, 0.5, 0.35, 0.3, 0.2, 0.2, 0.1, 0.12), s, 0.7, (80, 1600)), 0.2, 0.5)
    tumpuk(y, seret(3.3, r, mode_pelat(88, 1.8, 60, r, 0.3, 0.5), s, 1100, 0.5), 0.2, 0.55)
    tumpuk(y, derit_logam(2.4, r, [(0, 90), (0.3, 210), (0.6, 150), (1, 260)], mode_pelat(310, 1.8, 50, r, 0.35, 0.45), [(0, 0), (0.2, 0.6), (0.5, 0.3), (0.8, 1), (1, 0)], 0.2, 0.0008), 0.8, 0.2)
    for k in range(7): tumpuk(y, _dentang(r, 165, 0.4, 0.2, 0.0018, 74, 1.0, 30), 0.55 + 0.4 * k + r.uniform(-0.02, 0.02), 0.32)
    tumpuk(y, _dentang(r, 82, 0.7, 0.6, 0.003, 48, 1.2, 70), 3.48, 1.0)
    return gema(y, "aula", 0.2, 1.2)


@bunyi("kait_lepas", 2, "dunia_berat")
def _(r, i):
    y = np.zeros(N(2.0))
    tumpuk(y, klek(r, 600, 0.09, 0.3, 1.0, 0.0006), 0, 0.6)
    tumpuk(y, _dentang(r, 155, 1.5, 1.1, 0.0008, 60, 0.9, 70), 0.14, 1.0)
    b = mode_batang(r.uniform(330, 380), r, 1.0, 0.5, 8); tumpuk(y, pukul(1.5, b, 0.0006, r, 0.3), 0.145, 0.35)
    for t, g in pantul(0.14, 0.8, 8, r)[1:]: tumpuk(y, klek(r, r.uniform(700, 1300), 0.12, 0.3, 0.4), 0.2 + t, 0.4 * g)
    return gema(y, "aula", 0.22, 1.2)


@bunyi("palka_kapal", 1, "dunia_berat")
def _(r, i):
    y = np.zeros(N(3.8))
    tumpuk(y, derit_logam(0.95, r, [(0, 48), (0.5, 120), (1, 80)], mode_pelat(210, 1.5, 40, r, 0.3, 0.5), [(0, 0), (0.3, 1), (1, 0.2)], 0.2, 0.001), 0, 0.28)
    tumpuk(y, _dentang(r, 92, 1.3, 0.8, 0.0025, 50, 1.2, 70), 0.98, 1.0)
    m = N(0.5); tumpuk(y, norm(desis(m, r, 700, 6000) * garis(m, [(0, 0), (0.02, 1), (0.3, 0.3), (1, 0)])), 1.0, 0.16)
    for k in range(3):
        tumpuk(y, seret(0.34, r, mode_pelat(480, 1.6, 26, r, 0.12, 0.4), [(0, 0), (0.4, 1), (1, 0.2)], 1700, 0.4), 1.6 + 0.44 * k, 0.26 + 0.04 * k)
        tumpuk(y, klek(r, 700, 0.06, 0.25, 1.0), 1.92 + 0.44 * k, 0.3)
    tumpuk(y, _dentang(r, 260, 0.6, 0.3, 0.0012, 80, 1.0, 40), 3.05, 0.75)
    return gema(y, "kecil", 0.25, 0.6)


@bunyi("mesin_kapal", 1, "mesin", loop=True)
def _(r, i):
    n = N(8.0)
    y = _mesin(n, r, 27.0, (0.6, 1, 0.8, 0.9, 0.45, 0.5, 0.3, 0.25, 0.2, 0.2, 0.12, 0.12), 0.03, 0.45, 0.3, 0.5, mode_pelat(170, 1.6, 40, r, 0.14, 0.5), (60, 700))
    y += 0.35 * warna(n, r, bp(150, 1200, 1), True) * (1 + 0.5 * np.sin(TAU * round(4.5 * 8) * np.arange(n) / n))        # baling-baling mengaduk air
    y += 0.25 * rms1(gelembung(n, 90, r, 0.002, 0.012, 0.1, True))
    return y + 0.25 * konv(y, ruang("kecil"), True)


@bunyi("luncur", 1, "dunia_berat", stereo=True)
def _(r, i):
    d = 7.5; n = N(d); y = np.zeros(n)
    tumpuk(y, _dentang(r, 80, 1.6, 1.0, 0.002, 44, 1.2, 80), 0, 0.8); tumpuk(y, klek(r, 500, 0.12, 0.35, 1.0), 0.13, 0.4)
    tumpuk(y, debuk(r, 34, 0.7, 3.5, 0.7, 0.5, 240), 0.55, 1.0)
    e = detik(n, [(0, 0), (0.5, 0.0), (0.75, 1), (2.0, 0.85), (4.5, 0.4), (d, 0)])
    f = detik(n, [(0, 300), (0.6, 350), (1.4, 1500), (4, 700), (d, 260)], True)
    w = saring_sapu(derau(n, r), f, 0.8) + 0.8 * warna(n, r, bp(45, 260, 1))
    y += 0.30 * w * e * (1 + 0.2 * goyang(n, 12, r))
    b = gelembung(n, 420 * e, r, 0.002, 0.018, 0.15); y += 0.35 * rms1(b) * np.clip(e, 0, 1) ** 0.5
    x = derit_logam(3.6, r, [(0, 22), (0.4, 44), (1, 27)], mode_pelat(96, 1.7, 60, r, 0.6, 0.5), [(0, 0), (0.2, 1), (0.6, 0.5), (1, 0)], 0.25, 0.002)
    tumpuk(y, x, 1.4, 0.3)
    return gema(lebar(jenuh(y * 0.8, 1.2), r, 12), "aula", 0.3, 1.0)


@bunyi("ketukan", 2, "ketukan")
def _(r, i):
    """tanda stasiun: panjang panjang pendek pendek panjang, dipukul pada pipa air laut"""
    y = np.zeros(N(4.3)); m = mode_batang(188 * (1 + 0.04 * i), r, 0.8, 0.55, 8); p = mode_pelat(122, 1.6, 30, r, 0.35, 0.6)
    t = 0.0
    for jeda, g in ((0.85, 1.0), (0.85, 0.95), (0.36, 0.72), (0.36, 0.75), (0, 1.0)):
        a = (m[0], m[1], m[2] * r.uniform(0.75, 1.2, len(m[2])))
        tumpuk(y, pukul(1.3, a, 0.0011, r, 0.3), t, 0.75 * g); tumpuk(y, pukul(0.7, p, 0.002, r, 0.3), t, 0.5 * g)
        tumpuk(y, debuk(r, 92, 0.03, 0.3, 0.3, 0.6, 600), t, 0.5 * g)
        t += jeda + r.uniform(-0.012, 0.012)
    return saring(gema(y, "lorong", 0.42, 0.6), lp(4200, 1))


@bunyi("retakan_lambung", 3, "dunia_berat")
def _(r, i):
    y = np.zeros(N(3.6)); n = len(y)
    for t, g in ((0, 1.0), (r.uniform(0.05, 0.09), 0.6), (r.uniform(0.3, 0.5), 0.45)):
        tumpuk(y, pukul(0.8, mode_pelat(r.uniform(260, 340), 1.8, 70, r, 0.3, 0.4), 0.0002, r, 0.5), t, 0.7 * g)
        tumpuk(y, norm(warna(N(0.1), r, bp(1200, 12000, 1)) * luruh(N(0.1), 0.007, 0.0002)), t, 0.6 * g)
    tumpuk(y, debuk(r, 40, 0.35, 2.0, 0.6, 0.6, 400), 0, 1.0); tumpuk(y, _dentang(r, 66, 2.0, 1.4, 0.003, 44, 0.8, 80), 0.01, 0.7)
    tumpuk(y, derit_logam(2.3, r, [(0, 30), (0.3, 75), (0.6, 42), (1, 24)], mode_pelat(118, 1.7, 60, r, 0.6, 0.5), [(0, 0.3), (0.3, 1), (0.7, 0.5), (1, 0)], 0.25, 0.0018), 0.55, 0.4)
    w = warna(n, r, bp(1300, 9000, 1)) * detik(n, [(0, 0), (0.1, 0), (0.2, 1), (1.2, 0.5), (3.6, 0)]) * (1 + 0.3 * goyang(n, 25, r))
    return gema(y + 0.07 * w, "aula", 0.25, 1.0)


# ================================================================== nama lama
@bunyi("dentum", 4, "dunia_berat")
def _(r, i):
    y = np.zeros(N(1.5))
    tumpuk(y, debuk(r, r.uniform(44, 52), 0.085, 1.2, 0.6, 1.4, 900), 0, 0.85); tumpuk(y, _dentang(r, 96, 1.2, 0.7, 0.0025, 74, 0.4, 70), 0.003, 0.8)
    n = len(y); y += 0.22 * norm(saring(retak(n, detik(n, [(0, 0), (0.05, 900), (0.5, 120), (1.5, 0)]), r, 1.0), bp(900, 6500, 1)))
    return gema(y, "lorong", 0.22, 0.7)


@bunyi("benda", 5, "tabrak")
def _(r, i):
    y = np.zeros(N(0.9)); m = mode_batang(r.uniform(520, 900), r, 0.22, 0.5, 8, np.array([1, 1.7, 2.4, 3.3, 4.6, 5.9, 7.7, 9.8]))
    for t, g in pantul(r.uniform(0.12, 0.17), 0.62, 5, r):
        a = (m[0], m[1], m[2] * r.uniform(0.4, 1.1, len(m[2])))
        tumpuk(y, pukul(0.4, a, 0.0004, r, 0.4), t, 0.75 * g); tumpuk(y, debuk(r, 150, 0.018, 0.2, 0.3, 1.0, 1400), t, 0.5 * g)
    return gema(y, "kecil", 0.14, 0.25)


@bunyi("gesek", 4, "dunia")
def _(r, i):
    a = seret(1.5, r, mode_pelat(r.uniform(260, 380), 1.7, 50, r, 0.14, 0.45), [(0, 0), (0.12, 0.8), (0.35, 0.35), (0.55, 1), (0.85, 0.5), (1, 0)], 1700, 0.9)
    b = seret(1.5, r, mode_pelat(900, 1.6, 30, r, 0.05, 0.4), [(0, 0), (0.5, 1), (1, 0)], 700, 0.2)
    return gema(a + 0.3 * b, "lorong", 0.16, 0.5)


@bunyi("ledakan", 2, "senjata_berat")
def _(r, i):
    y = np.zeros(N(3.2)); n = len(y)
    tumpuk(y, _ledak(r, 2.4, 0.0011, ((35, 180, 0.40, 0.9), (180, 800, 0.24, 1.0), (800, 3500, 0.12, 0.9), (3500, 12000, 0.05, 0.6)), (90, 30, 0.34, 1.3), 2.0, 0.4), 0, 1.0)
    p = saring(retak(n, detik(n, [(0, 0), (0.15, 500), (0.8, 260), (2.4, 20), (3.2, 0)]), r, 1.3), bp(300, 6000, 1)); y += 0.10 * norm(p)
    for k in range(6): tumpuk(y, klek(r, r.uniform(500, 1500), 0.12, 0.3, 0.6), r.uniform(0.5, 1.9), r.uniform(0.02, 0.07))
    return gema(y, "aula", 0.35, 1.0)


@bunyi("statis", 3, "percik")
def _(r, i):
    d = 1.5; n = N(d); g = np.clip(0.5 + 0.6 * goyang(n, 9, r), 0.02, None)
    y = warna(n, r, bp(420, 3600, 2) * puncak(1700, 1.5, 5)) * g + 0.8 * rms1(saring(retak(n, 260, r, 1.4), bp(500, 4200, 2)))
    f = garis(n, [(0, 900), (0.4, 1650), (0.7, 1300), (1, 2100)], True) * (1 + 0.05 * goyang(n, 6, r))
    y += 0.16 * np.sin(TAU * np.cumsum(f) / SR) * np.clip(goyang(n, 5, r), 0, None)
    e = garis(n, [(0, 0), (0.015, 1), (0.6, 0.7), (0.9, 0.5), (0.93, 1), (0.96, 0), (1, 0)])
    return jenuh(y * 0.5, 1.5) * e


@bunyi("bip", 2, "konfirmasi")
def _(r, i):
    """pemancar kecil: pelat piezo lewat rumah plastik"""
    d = 0.16; n = N(d); t = np.arange(n) / SR; f = 1870 * (1 + 0.02 * i)
    x = np.sign(np.sin(TAU * f * t + 0.05 * goyang(n, 40, r))) * garis(n, [(0, 0), (0.03, 1), (0.7, 0.9), (0.8, 0), (1, 0)])
    y = saring(x, resonan([(1890, 9, 1), (3750, 12, 0.25), (5600, 14, 0.12)], 0.03) * lp(8000, 2))
    z = np.zeros(N(0.3)); tumpuk(z, norm(y), 0.003, 1); tumpuk(z, klek(r, 3000, 0.012, 0.08, 0.4), 0, 0.12)
    return gema(z, "kecil", 0.18, 0.3)


@bunyi("tetes", 6, "langkah")
def _(r, i):
    y = np.zeros(N(0.5)); n = len(y)
    m = N(0.02); tumpuk(y, norm(warna(m, r, bp(1800, 9000, 1)) * luruh(m, 0.0018, 0.0001)), 0, 0.22)
    f = r.uniform(620, 1500); d = 0.043 * f + 0.0014 * f ** 1.5; t = np.arange(N(0.25)) / SR
    b = np.sin(TAU * f * (t + 0.5 * 6.0 * t * t)) * np.exp(-d * 0.55 * t) * np.minimum(1, t * 900)
    tumpuk(y, b, r.uniform(0.012, 0.028), 1.0)
    if r.random() < 0.6: tumpuk(y, b[::1] * 0.35, r.uniform(0.07, 0.12))
    y += 0.12 * norm(gelembung(n, detik(n, [(0, 0), (0.03, 120), (0.15, 0), (0.5, 0)]), r, 0.0008, 0.003) + 1e-9)
    return gema(y, "lorong", 0.35, 0.9)


@bunyi("derit", 5, "dunia")
def _(r, i):
    """lambung mengeluh di bawah tekanan"""
    d = r.uniform(2.2, 3.0); f = r.uniform(0.8, 1.25)
    y = derit_logam(d, r, [(0, 24 * f), (0.3, 58 * f), (0.55, 40 * f), (0.8, 74 * f), (1, 30 * f)], mode_pelat(r.uniform(92, 150), 1.7, 60, r, 0.7, 0.55), [(0, 0), (0.25, 0.8), (0.5, 0.4), (0.75, 1), (1, 0)], 0.28, 0.0022, 0.6)
    y = saring(y, lp(2600, 1))
    return gema(y, "aula", 0.45, 1.3)


@bunyi("dengung", 1, "mesin", loop=True)
def _(r, i):
    n = N(6.0)
    y = rukun(n, 100, (1, 0.62, 0.55, 0.22, 0.3, 0.14, 0.12, 0.09, 0.05, 0.06, 0.04, 0.05), r, 0.05, 1, 0.10, 2)
    y = rms1(y) + 0.35 * warna(n, r, bp(120, 1800, 1) * puncak(420, 2, 6), True) * (1 + 0.3 * goyang(n, 6, r, True))
    return y + 0.12 * rms1(konv(saring(retak(n, 90, r, 0.8), lp(6000, 1), True), modal(N(0.1), *mode_pelat(900, 1.6, 20, r, 0.05, 0.4), r), True))


@bunyi("motor", 1, "mesin", loop=True)
def _(r, i):
    n = N(6.0); y = _mesin(n, r, 48.0, (0.7, 1, 0.55, 0.7, 0.3, 0.45, 0.2, 0.25, 0.15, 0.18, 0.1, 0.1), 0.08, 0.7, 0.3, 0.45, mode_pelat(280, 1.6, 40, r, 0.09, 0.4), (120, 1800))
    return y + 0.2 * konv(y, ruang("kecil"), True)


@bunyi("pompa", 1, "mesin", loop=True)
def _(r, i):
    n = N(7.2); y = 0.7 * _mesin(n, r, 24.5, (0.5, 1, 0.6, 0.8, 0.3, 0.35, 0.2, 0.2), 0.03, 0.7, 0.3, 0.0, None, (70, 800))
    for k in range(9):                              # langkah torak: hisap, dorong, katup
        t = 0.8 * k; m = N(0.36)
        s = warna(m, r, bp(180, 1500, 1)) * garis(m, [(0, 0), (0.4, 1), (1, 0)]); w = warna(m, r, bp(300, 3400, 1)) * garis(m, [(0, 0), (0.12, 1), (1, 0)])
        tumpuk(y, s, t, 0.5, True); tumpuk(y, w, t + 0.40, 0.7, True)
        tumpuk(y, _dentang(r, 150, 0.5, 0.2, 0.002, 58, 1.2, 30), t + 0.385, 4.2, True); tumpuk(y, klek(r, 700, 0.06, 0.25, 0.8), t + 0.02, 1.6, True)
    y += 0.4 * rms1(gelembung(n, 60, r, 0.002, 0.014, 0.2, True))
    return y + 0.22 * konv(y, ruang("kecil"), True)


@bunyi("drone", 1, "mesin", loop=True)
def _(r, i):
    n = N(16.0)
    y = 0.8 * rms1(rukun(n, 48, (1, 0.35, 0.3, 0.12, 0.1), r, 1.2, 0.3, 0.5, 0.4)) + 0.45 * rms1(rukun(n, 71.5, (1, 0.3, 0.1), r, 1.6, 0.25, 0.7, 0.3))
    y += 0.9 * warna(n, r, bp(35, 220, 1), True) * (1 + 0.4 * goyang(n, 0.6, r, True))
    y += 0.12 * warna(n, r, bp(300, 1600, 1) * puncak(620, 6, 9), True) * (1 + 0.6 * goyang(n, 0.5, r, True))
    return y + 0.4 * konv(y, ruang("aula"), True)


@bunyi("naik", 1, "mesin", loop=True)
def _(r, i):
    n = N(8.0)
    y = _mesin(n, r, 33.0, (0.8, 1, 0.7, 0.6, 0.35, 0.3, 0.2, 0.15), 0.05, 0.9, 0.3, 0.0, None, (50, 600))
    y += 0.6 * warna(n, r, bp(200, 2600, 1), True) * (1 + 0.35 * goyang(n, 4, r, True)) + 0.55 * rms1(gelembung(n, 260, r, 0.0015, 0.014, 0.15, True))
    return y
