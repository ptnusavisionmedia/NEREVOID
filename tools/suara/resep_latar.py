"""Resep latar stereo: tiap lapisan melingkar penuh sepanjang berkas (tidak ada sambungan)."""
from dsp import *
from resep_benda import DAFTAR, bunyi, klek, debuk, seret, derit_logam, _dentang, _busur, _mesin, nada, denting_kecil, kertas

D = 48.0


def _angin(n, r, a, b, g=0.35, hz=0.25, extra=None):
    """udara ruang: derau lebar yang bernapas, kiri-kanan tak berkorelasi sebagian"""
    m = warna(n, r, bp(a, b, 1) * (extra or H(lambda f: f * 0 + 1)), True)
    out = []
    for _ in range(2):
        s = warna(n, r, bp(a, b, 1) * (extra or H(lambda f: f * 0 + 1)), True)
        out.append((0.6 * m + 0.8 * s) * (1 + g * goyang(n, hz, r, True)).clip(0.1))
    return np.stack(out, 1)


def _gemuruh(n, r, f=44, g=0.3):
    """tubuh stasiun: beberapa mode lambung rendah yang dibangkitkan derau"""
    q = [(f * k * r.uniform(0.97, 1.03), 14, a) for k, a in ((1, 1), (1.62, 0.6), (2.3, 0.5), (3.41, 0.3), (4.9, 0.18))]
    return np.stack([warna(n, r, resonan(q, 0.02) * lp(420, 1) * hp(28, 2), True) * (1 + g * goyang(n, 0.3, r, True)).clip(0.1) for _ in range(2)], 1)


def _sebar(y, r, buat, jml, g=(0.3, 1.0), jarak=0.5, awal=0.0):
    """kejadian jarang di posisi acak, tersebar tetapi tidak merata"""
    n = len(y); d = n / SR
    for k in range(jml):
        t = awal + (k + r.uniform(0.1, 0.9)) * d / jml
        x = buat(r)
        x = geser(x, r.uniform(-0.8, 0.8)) if x.ndim == 1 else x
        for c in range(2):
            h = y[:, c].copy(); tumpuk(h, x[:, c], t, r.uniform(*g), True); y[:, c] = h
    return y


def _basah_ringan(y, nama, g): return y + g * saring(konv(y, ruang(nama, True), True), hp(170, 2), True)     # gema tanpa nada rendah: tabuhan tetap jelas
def _jauh(x, r, redam=1400): return saring(x, lp(redam, 1))
def _basah(y, nama, g): return y + g * konv(y, ruang(nama, True), True)
def _st(x, r): return lebar(x, r, 14, True)


def _keluh(r, f=1.0, redam=1100):
    d = r.uniform(2.4, 4.2); f *= r.uniform(0.75, 1.3)
    return _jauh(derit_logam(d, r, [(0, 18 * f), (0.3, 46 * f), (0.6, 30 * f), (0.8, 58 * f), (1, 22 * f)], mode_pelat(r.uniform(80, 135), 1.7, 60, r, 0.9, 0.55), [(0, 0), (0.3, 0.8), (0.5, 0.4), (0.8, 1), (1, 0)], 0.3, 0.0025, 0.6), r, redam)


def _tetes(r): return DAFTAR["tetes"]["fn"](r, 0)


@bunyi("latar_dok", 1, "latar", loop=True, stereo=True)
def _(r, i):
    n = N(D); y = 0.42 * _gemuruh(n, r, 41) + 0.13 * _angin(n, r, 120, 900)
    # air menepuk dinding kolam dok
    k = np.zeros((n, 2))
    for c in range(2):
        g = np.clip(goyang(n, 0.55, r, True) - 0.1, 0, None)
        k[:, c] = 0.55 * warna(n, r, bp(180, 2200, 1), True) * g * (1 + 0.4 * goyang(n, 9, r, True)) + 0.5 * rms1(gelembung(n, 26 * g + 1, r, 0.003, 0.014, 0.2, True))
    e = np.zeros((n, 2))
    _sebar(e, r, _tetes, 17, (0.05, 0.35)); _sebar(e, r, _keluh, 4, (0.25, 0.55))
    _sebar(e, r, lambda q: _jauh(_dentang(q, q.uniform(85, 140), 2.0, 1.4), q, 700), 4, (0.12, 0.35))
    return 0.6 * y + _basah(0.5 * k + 4.6 * e, "aula", 0.6)


@bunyi("latar_hunian", 1, "latar", loop=True, stereo=True)
def _(r, i):
    n = N(D); y = 0.32 * _gemuruh(n, r, 50, 0.2) + 0.2 * _angin(n, r, 110, 1300, 0.18, 0.4, puncak(310, 5, 6) * puncak(735, 7, 4))
    h = rukun(n, 100, (1, 0.5, 0.4, 0.15, 0.2, 0.1, 0.1), r, 0.2, 0.5, 0.25, 0.5)
    f = np.clip(1 - 0.9 * (goyang(n, 5, r, True) > 1.9), 0, 1)          # lampu sesekali padam sekejap
    y += 0.17 * _st(rms1(h) * f, r)
    e = np.zeros((n, 2)); _sebar(e, r, lambda q: _keluh(q, 1.2, 900), 3, (0.2, 0.4)); _sebar(e, r, _tetes, 6, (0.04, 0.14))
    def langkah_atas(q):                                                # seseorang di lantai atas
        z = np.zeros(N(4.0))
        for k in range(q.integers(3, 6)): tumpuk(z, debuk(q, 72, 0.05, 0.4, 0.3, 0.4, 300), 0.2 + k * q.uniform(0.6, 0.72), q.uniform(0.6, 1))
        return _jauh(z, q, 260)
    _sebar(e, r, langkah_atas, 2, (0.35, 0.5))
    _sebar(e, r, lambda q: _jauh(denting_kecil(q, (500, 1100), 0.3, 4, 0.8, 0.2), q, 1300), 4, (0.05, 0.15))
    for k in range(12):                                                 # kipas tua berdengus tiap putaran lambat
        for c in range(2):
            m = N(2.4); h = e[:, c].copy(); tumpuk(h, warna(m, r, bp(150, 900, 1) * puncak(330, 3, 8)) * np.hanning(m) ** 2, 4.0 * k + r.uniform(-0.1, 0.1), 0.030, True); e[:, c] = h
    return 0.5 * y + _basah(6.0 * e, "lorong", 0.6)


@bunyi("latar_karantina", 1, "latar", loop=True, stereo=True)
def _(r, i):
    n = N(D); y = 0.38 * _gemuruh(n, r, 37, 0.35) + 0.14 * _angin(n, r, 200, 2600, 0.45, 0.35, puncak(520, 6, 8))
    b = np.zeros((n, 2))                                                # paru-paru besar di balik dinding
    for k in range(8):
        t = 6.0 * k + r.uniform(-0.3, 0.3); m = N(2.6)
        for c in range(2):
            z = warna(m, r, bp(90, 700, 1) * puncak(260, 2.5, 8)); h = b[:, c].copy()
            tumpuk(h, z * garis(m, [(0, 0), (0.5, 1), (1, 0)]) ** 1.5, t, 0.45, True); tumpuk(h, 0.8 * z[::-1] * garis(m, [(0, 0), (0.3, 1), (1, 0)]) ** 1.5, t + 2.9, 0.42, True); b[:, c] = h
    w = np.stack([rms1(gelembung(n, 7, r, 0.003, 0.012, 0.3, True)) for _ in range(2)], 1)
    e = np.zeros((n, 2)); _sebar(e, r, lambda q: _keluh(q, 0.8, 800), 4, (0.25, 0.5)); _sebar(e, r, _tetes, 12, (0.05, 0.22))
    _sebar(e, r, lambda q: _jauh(DAFTAR["awak_diam"]["fn"](q, 0), q, 480), 3, (0.10, 0.2))
    _sebar(e, r, lambda q: _busur(q.uniform(0.3, 0.6), q, 3), 3, (0.03, 0.08))
    s = _st(rms1(rukun(n, 58.27, (1, 0.2), r, 2.0, 0.3, 0.4, 0.2)) + 0.8 * rms1(rukun(n, 61.8, (1, 0.2), r, 2.0, 0.3, 0.4, 0.2)), r)   # dua nada berdekatan, tidak tenang
    return 0.55 * y + _basah(b + 0.12 * w + 0.17 * s + 4.6 * e, "aula", 0.5)


@bunyi("latar_mesin", 1, "latar", loop=True, stereo=True)
def _(r, i):
    n = N(D); m = _mesin(n, r, 33.0, (0.6, 1, 0.5, 0.7, 0.25, 0.3, 0.15, 0.2), 0.02, 0.8, 0.35, 0.18, mode_pelat(190, 1.7, 40, r, 0.12, 0.5), (70, 900), 0.4)
    m2 = _mesin(n, r, 49.5, (0.4, 1, 0.4, 0.5, 0.2), 0.02, 0.7, 0.3, 0.0, None, (120, 1500), 0.3)
    y = 0.42 * _st(m, r) + 0.2 * np.stack([m2 * (1 + 0.4 * goyang(n, 0.2, r, True)), m2 * (1 + 0.4 * goyang(n, 0.2, r, True))], 1) + 0.2 * _gemuruh(n, r, 47) + 0.10 * _angin(n, r, 400, 4500, 0.2)
    e = np.zeros((n, 2))
    def uap_(q):
        k = N(q.uniform(0.7, 1.5)); return warna(k, q, bp(1500, 8000, 1)) * garis(k, [(0, 0), (0.05, 1), (0.4, 0.5), (1, 0)]) * 0.3
    _sebar(e, r, uap_, 6, (0.12, 0.35)); _sebar(e, r, lambda q: _jauh(_dentang(q, q.uniform(110, 200), 1.6, 0.9), q, 1500), 9, (0.1, 0.3)); _sebar(e, r, _keluh, 2, (0.3, 0.4))
    for k in range(40):                                                 # torak besar di kejauhan: dentum lalu hembus
        t = 1.2 * k + r.normal(0, 0.006); _ketuk(e, _jauh(_dentang(r, 96, 0.7, 0.3, 0.003, 56, 1.2, 40), r, 900), t, 0.17 * r.uniform(0.85, 1.1), -0.35)
        m = N(0.5); _ketuk(e, warna(m, r, bp(350, 3000, 1)) * garis(m, [(0, 0), (0.15, 1), (1, 0)]) ** 1.5, t + 0.55, 0.028, 0.35)
    return 0.55 * y + _basah(5.5 * e, "aula", 0.45)


@bunyi("latar_bengkel", 1, "latar", loop=True, stereo=True)
def _(r, i):
    n = N(D); m = _mesin(n, r, 24.5, (0.4, 1, 0.4, 0.6, 0.2, 0.2), 0.0, 0.9, 0.35, 0.0, None, (90, 1000), 0.4)
    y = 0.24 * _st(m, r) + 0.3 * _gemuruh(n, r, 52, 0.3) + 0.14 * _angin(n, r, 160, 1800, 0.3, 0.3, puncak(440, 5, 5))
    e = np.zeros((n, 2))
    def rantai(q):
        z = np.zeros(N(2.6))
        for k in range(9): tumpuk(z, klek(q, q.uniform(1100, 2100), 0.16, 0.4, 0.2), 0.1 + 0.2 * k + q.uniform(-0.08, 0.08), q.uniform(0.2, 1) * np.exp(-k / 4))
        return _jauh(z, q, 2600)
    _sebar(e, r, rantai, 6, (0.10, 0.25)); _sebar(e, r, lambda q: _busur(q.uniform(0.4, 0.8), q, 4), 4, (0.05, 0.13)); _sebar(e, r, _keluh, 3, (0.2, 0.45))
    _sebar(e, r, lambda q: _jauh(_dentang(q, q.uniform(200, 380), 1.4, 0.9), q, 1800), 7, (0.08, 0.22)); _sebar(e, r, _tetes, 8, (0.04, 0.16))
    return 0.5 * y + _basah(6.0 * e, "aula", 0.55)


@bunyi("latar_hanggar", 1, "latar", loop=True, stereo=True)
def _(r, i):
    n = N(D); y = 0.45 * _gemuruh(n, r, 33, 0.35) + 0.16 * _angin(n, r, 70, 600, 0.4, 0.2) + 0.03 * _angin(n, r, 900, 4500, 0.5, 0.2)
    e = np.zeros((n, 2)); _sebar(e, r, lambda q: _keluh(q, 0.65, 900), 6, (0.35, 0.8)); _sebar(e, r, _tetes, 9, (0.05, 0.25))
    _sebar(e, r, lambda q: _jauh(_dentang(q, q.uniform(55, 90), 3.0, 2.4, 0.003, 42, 1.0, 80), q, 600), 5, (0.25, 0.55))
    def sonar(q):                                                       # nyanyian jauh di luar lambung
        d = q.uniform(2.5, 3.6); m = N(d); f = garis(m, [(0, 150), (0.4, 230), (0.7, 205), (1, 120)], True) * q.uniform(0.8, 1.2) * (1 + 0.01 * goyang(m, 5, q))
        ph = TAU * np.cumsum(f) / SR
        return (np.sin(ph) + 0.4 * np.sin(2 * ph + 1) + 0.15 * np.sin(3 * ph)) * garis(m, [(0, 0), (0.3, 1), (0.7, 0.8), (1, 0)]) * (1 + 0.2 * goyang(m, 12, q)) * 0.4
    _sebar(e, r, sonar, 3, (0.10, 0.2))
    return 0.6 * y + _basah(4.0 * e, "aula", 1.0)


def _senar(f, dur, r, keras_=0.5, t60=5.0):
    """piano berselimut kain: senar inharmonik, tiga dawai, palu lunak"""
    n = N(dur); B = 0.00035 * (f / 220) ** 0.5; k = np.arange(1, 15)
    fk = f * k * np.sqrt(1 + B * k ** 2); a = np.exp(-(k - 1) * (0.62 - 0.25 * keras_)) * (np.abs(np.sin(k * np.pi / 7.6)) + 0.08)
    y = np.zeros(n)
    for c in (-0.0004, 0.0, 0.0005): y += modal(n, fk * (1 + c), t60 * (220 / f) ** 0.4 / k ** 0.75, a, r)
    y = saring(y, lp(1900, 1)) * (1 - np.exp(-np.arange(n) / SR / 0.004))
    y = rms1(y) * 0.2 + 0.05 * debuk(r, 180, 0.02, dur, 0.2, 0.8, 700)[:n]
    y[-N(0.2):] *= np.linspace(1, 0, N(0.2))
    return y


def _akor(n, r, nada_, t0, d, g=0.2, redam=900):
    """bantalan gesek: gergaji lunak beberapa pemain, tiap suara goyang sendiri"""
    y = np.zeros((n, 2)); m = N(d); e = garis(m, [(0, 0), (0.35, 1), (0.65, 1), (1, 0)]) ** 1.3
    for f in nada_:
        for _ in range(4):
            v = f * (1 + r.normal(0, 0.0022)) * (1 + 0.0028 * goyang(m, 4.5, r)); ph = TAU * np.cumsum(v) / SR + r.uniform(0, 6)
            s = sum(np.sin(k * ph) / k ** 1.25 for k in range(1, 9)) + 0.10 * derau(m, r)
            s = saring(s, lp(redam, 2)) * e * (1 + 0.12 * goyang(m, 2, r)); s = geser(s, r.uniform(-0.7, 0.7))
            for c in range(2):
                h = y[:, c].copy(); tumpuk(h, s[:, c], t0, g / len(nada_), True); y[:, c] = h
    return y


@bunyi("latar_aman", 1, "latar", loop=True, stereo=True)
def _(r, i):
    n = N(D); y = np.zeros((n, 2)); bar = D / 8
    ak = [(174.61, 220.0, 261.63, 329.63), (146.83, 220.0, 293.66, 349.23), (116.54, 233.08, 293.66, 349.23), (130.81, 196.0, 293.66, 329.63)] * 2
    for b, a in enumerate(ak): y += _akor(n, r, (a[0] / 2,) + a, b * bar - 1.2, bar + 2.6, 0.55, 700)
    mel = [(0, 440.0), (1.5, 523.25), (3.0, 392.0), (6.0, 349.23), (8.25, 440.0), (12.0, 587.33), (13.5, 523.25), (15.75, 349.23), (18.0, 392.0), (21, 329.63),
           (24, 440.0), (25.5, 523.25), (27.0, 659.26), (30.0, 587.33), (33.0, 349.23), (36.0, 466.16), (37.5, 440.0), (39.75, 349.23), (42.0, 392.0), (44.25, 440.0)]
    e = np.zeros((n, 2))
    for t, f in mel:
        x = geser(_senar(f, 5.0, r, 0.3), 0.15)
        for c in range(2): h = e[:, c].copy(); tumpuk(h, x[:, c], t + r.uniform(0, 0.03), r.uniform(0.8, 1.05), True); e[:, c] = h
    for b, a in enumerate(ak):
        x = geser(_senar(a[0], 6.0, r, 0.2), -0.2)
        for c in range(2): h = e[:, c].copy(); tumpuk(h, x[:, c], b * bar + r.uniform(0, 0.02), 0.9, True); e[:, c] = h
    y = 1.0 * y + 1.7 * e
    y += 0.05 * _angin(n, r, 90, 900, 0.2) + 0.012 * _angin(n, r, 1500, 7000, 0.2)       # pemanas ruang + desis pita
    return _basah(y, "lembut", 0.6)


def _tambur(r, f, tau, g=1.0, tepi=0.35):
    n = N(1.6); q = SELAPUT * (1 + 0.01 * r.standard_normal(10)); t = np.arange(n) / SR
    y = np.zeros(n)
    for k, (a, b) in enumerate(zip(q, np.array([1, 0.55, 0.4, 0.3, 0.28, 0.2, 0.16, 0.12, 0.1, 0.08]) * r.uniform(0.7, 1.2, 10))):
        ff = f * a * (1 + 0.35 * np.exp(-t / 0.018)); y += b * np.sin(TAU * np.cumsum(ff) / SR) * np.exp(-t / (tau / a ** 0.8))
    y *= 1 - np.exp(-t / 0.0012)
    y += tepi * norm(warna(n, r, bp(180, 3400, 1)) * luruh(n, 0.012, 0.0006))
    return g * norm(y)


def _ketuk(y, x, t, g, p=0.0):
    s = geser(x, p)
    for c in range(2): h = y[:, c].copy(); tumpuk(h, s[:, c], t, g, True); y[:, c] = h


@bunyi("tempur", 1, "musik", loop=True, stereo=True)
def _(r, i):
    bpm = 120; k = 60 / bpm; bars = 20; n = N(bars * 4 * k); y = np.zeros((n, 2)); m = np.zeros((n, 2))
    pola = ((0, 1.0), (0.75, 0.5), (1.5, 0.8), (2.5, 0.55), (3.0, 0.7), (3.5, 0.45)); pola2 = ((0, 1.0), (1.0, 0.45), (1.75, 0.7), (2.5, 0.8), (3.25, 0.6))
    for b in range(bars):
        t0 = b * 4 * k; padat = 0.75 + 0.25 * ((b % 8) / 7)
        for u, g in (pola if b % 4 != 3 else pola2): _ketuk(y, _tambur(r, r.uniform(68, 72), 0.17, 1, 0.8), t0 + u * k + r.normal(0, 0.004), 0.95 * g * padat, r.uniform(-0.15, 0.15))
        for u in range(8):
            if r.random() < 0.72 * padat: _ketuk(y, _tambur(r, r.uniform(128, 146), 0.09, 1, 0.6), t0 + (u + 0.5 * (r.random() < 0.2)) * k / 2 + r.normal(0, 0.004), r.uniform(0.2, 0.5), 0.5 * (-1) ** u)
        for u in range(16): _ketuk(m, klek(r, 1600 if u % 4 else 1100, 0.03, 0.12, 0.2), t0 + u * k / 4 + r.normal(0, 0.003), (0.32 if u % 4 == 0 else 0.13) * r.uniform(0.6, 1.2), 0.65 * np.sin(u))
        if b % 2 == 1: _ketuk(m, _dentang(r, 210, 1.5, 1.0, 0.0008, 90, 0.2), t0 + 3 * k, 0.30, -0.4)
        if b % 4 == 0: _ketuk(m, _dentang(r, 104, 2.2, 1.4, 0.001, 60, 0.5), t0, 0.6, 0.0)
    b_ = np.zeros((n, 2))
    for b in range(0, bars, 4): b_ += _akor(n, r, (36.71, 73.42, 77.78 if (b // 4) % 2 else 110.0), b * 4 * k - 0.5, 16 * k + 1.0, 1.0, 420)
    d = 1 + 0.35 * np.cos(TAU * np.arange(n) / N(k)) ; b_ *= d[:, None]                  # denyut gesek
    g_ = _angin(n, r, 60, 260, 0.4, 0.5)
    return _basah_ringan(1.25 * y + m, "aula", 0.24) + 0.045 * b_ / np.std(b_) + 0.02 * g_


@bunyi("bos", 1, "musik", loop=True, stereo=True)
def _(r, i):
    bpm = 80; k = 60 / bpm; bars = 16; n = N(bars * 4 * k); y = np.zeros((n, 2)); m = np.zeros((n, 2)); s = np.zeros((n, 2))
    for b in range(bars):
        t0 = b * 4 * k
        for u, g in ((0, 1.0), (0.5, 0.5), (2.0, 0.85), (2.75, 0.45), (3.25, 0.6)) if b % 2 == 0 else ((0, 1.0), (1.5, 0.55), (2.0, 0.8), (3.0, 0.6), (3.33, 0.6), (3.67, 0.7)):
            _ketuk(y, _tambur(r, r.uniform(52, 55), 0.24, 1, 0.7), t0 + u * k + r.normal(0, 0.005), g, 0.0); _ketuk(y, _tambur(r, r.uniform(84, 92), 0.15, 1, 0.8), t0 + u * k + r.uniform(0.004, 0.016), 0.5 * g, r.uniform(-0.5, 0.5))
        for u in range(12): _ketuk(y, _tambur(r, r.uniform(150, 175), 0.06, 1, 0.8), t0 + u * k / 3 + r.normal(0, 0.005), (0.42 if u % 3 == 0 else 0.2) * r.uniform(0.6, 1.2), 0.6 * (-1) ** u)
        if b % 2 == 0: _ketuk(m, _dentang(r, 88, 3.0, 2.0, 0.001, 52, 0.5, 80), t0, 0.7, 0.0)
        _ketuk(m, _dentang(r, r.uniform(240, 300), 1.6, 1.0, 0.0008, 90, 0.2), t0 + 2 * k, 0.28, 0.45 * (-1) ** b)
        if b % 4 == 3: _ketuk(m, _keluh(r, 1.6, 1800), t0 + k, 0.55, r.uniform(-0.5, 0.5))
    for b in range(0, bars, 2):
        f = (32.7, 34.65, 32.7, 30.87)[(b // 2) % 4]
        s += _akor(n, r, (f, f * 2, f * 3.0, f * 4.24), b * 4 * k - 0.4, 8 * k + 0.9, 1.0, 520)
    v = np.zeros((n, 2))
    for b in range(0, bars, 4): v += _akor(n, r, (277.18, 293.66, 311.13, 415.3), b * 4 * k + 8 * k, 8 * k, 1.0, 1900)     # gugus senar tinggi merayap
    return _basah_ringan(1.15 * y + m, "aula", 0.34) + 0.06 * s / np.std(s) + 0.03 * v / np.std(v)


@bunyi("akhir", 1, "latar", loop=True, stereo=True)
def _(r, i):
    d = 56.0; n = N(d); y = np.zeros((n, 2)); bar = d / 8
    ak = [(146.83, 220.0, 293.66), (116.54, 174.61, 293.66), (174.61, 220.0, 261.63), (130.81, 196.0, 261.63), (146.83, 220.0, 349.23), (98.0, 196.0, 293.66), (116.54, 233.08, 349.23), (110.0, 220.0, 329.63)]
    for b, a in enumerate(ak): y += _akor(n, r, (a[0] / 2,) + a, b * bar - 1.5, bar + 3.2, 0.5, 800)
    mel = [(0.5, 587.33), (4.0, 440.0), (7.5, 466.16), (10.5, 349.23), (14.5, 523.25), (18.0, 440.0), (21.5, 392.0), (25.0, 329.63), (28.5, 698.46), (32.0, 587.33), (35.5, 392.0), (39.0, 293.66), (42.5, 466.16), (45.5, 440.0), (49.5, 329.63), (52.5, 440.0)]
    e = np.zeros((n, 2))
    for t, f in mel: _ketuk(e, _senar(f, 6.5, r, 0.35, 7.0), t + r.uniform(0, 0.03), r.uniform(0.8, 1.0), 0.1); _ketuk(e, _senar(f / 2, 6.5, r, 0.2, 7.0), t + 0.02, 0.35, -0.1)
    # ombak permukaan, jauh
    o = np.zeros((n, 2))
    for k in range(8):
        for c in range(2):
            m = N(6.5); z = warna(m, r, bp(180, 3800, 1)) * garis(m, [(0, 0), (0.35, 0.6), (0.45, 1), (0.6, 0.5), (1, 0)]) ** 1.6
            h = o[:, c].copy(); tumpuk(h, z, k * 7.0 + r.uniform(-0.4, 0.4), r.uniform(0.7, 1), True); o[:, c] = h
    return _basah(y + 1.7 * e, "aula", 0.55) + 0.055 * o + 0.03 * _angin(n, r, 200, 2000, 0.4, 0.2)
