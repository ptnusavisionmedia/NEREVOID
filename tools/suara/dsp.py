"""Perkakas sintesis NEREVOID (numpy saja, 48 kHz). Transien memakai tapis fase minimum supaya tidak ada pra-dering;
bunyi berulang memakai tapis melingkar sehingga sambungannya mulus sejak awal."""
import zlib
import numpy as np

SR = 48000
TAU = 2 * np.pi


def N(d): return int(round(d * SR))
def acak(nama): return np.random.default_rng(zlib.crc32(nama.encode()))
def db(x): return 10 ** (x / 20)


def cepat(n):
    """panjang FFT enak >= n"""
    b = 2 ** int(np.ceil(np.log2(max(n, 16))))
    return b * 3 // 4 if b * 3 // 4 >= n else b


# ------------------------------------------------------------------ tapis
class H:
    """respons besar |H(f)|; dirangkai dengan *"""
    def __init__(s, fn): s.fn = fn
    def __call__(s, f): return s.fn(np.maximum(f, 0.5))
    def __mul__(s, o): return H(lambda f: s(f) * o(f))


def lp(fc, o=2): return H(lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * o)))
def hp(fc, o=2): return H(lambda f: 1 / np.sqrt(1 + (fc / f) ** (2 * o)))
def bp(a, b, o=2): return hp(a, o) * lp(b, o)
def puncak(fc, q, g):
    A = db(g) - 1
    return H(lambda f: 1 + A / np.sqrt(1 + (q * (f / fc - fc / f)) ** 2))
def miring(per_okt, ref=1000.0): return H(lambda f: db(np.clip(per_okt * np.log2(f / ref), -90, 24)))
def resonan(daftar, dasar=0.0):
    """jumlah puncak [(f, q, amp)]"""
    return H(lambda f: dasar + sum(a / np.sqrt(1 + (q * (f / c - c / f)) ** 2) for c, q, a in daftar))


def fase_min(mag):
    n = 2 * (len(mag) - 1)
    c = np.fft.irfft(np.log(np.maximum(mag, 1e-5)), n)
    w = np.zeros(n); w[0] = 1; w[1:n // 2] = 2; w[n // 2] = 1
    return np.exp(np.fft.rfft(c * w))


def saring(x, h, putar=False):
    if x.ndim == 2:
        return np.stack([saring(x[:, i], h, putar) for i in range(x.shape[1])], 1)
    if putar:
        return np.fft.irfft(np.fft.rfft(x) * h(np.fft.rfftfreq(len(x), 1 / SR)), len(x))
    m = cepat(len(x) + 8192)
    m += m % 2
    return np.fft.irfft(np.fft.rfft(x, m) * fase_min(h(np.fft.rfftfreq(m, 1 / SR))), m)[:len(x)]


def konv(x, h, putar=False):
    if x.ndim == 1 and h.ndim == 2:
        return np.stack([konv(x, h[:, i], putar) for i in range(h.shape[1])], 1)
    if x.ndim == 2:
        k = h if h.ndim == 2 else np.stack([h] * 2, 1)
        return np.stack([konv(x[:, i], k[:, i], putar) for i in range(2)], 1)
    if putar:
        n = len(x)
        hh = np.zeros(n)
        for a in range(0, len(h), n):
            s = h[a:a + n]; hh[:len(s)] += s
        return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(hh), n)
    m = cepat(len(x) + len(h))
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:len(x) + len(h) - 1]


def saring_waktu(x, hf, hop=256, nfft=2048):
    """tapis kausal yang berubah: hf(bingkai, frek) -> matriks kompleks [bingkai, frek]"""
    n = len(x); w = 2 * hop
    nb = n // hop + 2
    xx = np.concatenate([np.zeros(hop), x, np.zeros(w + hop)])
    ix = np.arange(w)[None, :] + hop * np.arange(nb)[:, None]
    win = 0.5 - 0.5 * np.cos(TAU * np.arange(w) / w)
    X = np.fft.rfft(xx[ix] * win, nfft, axis=1)
    f = np.fft.rfftfreq(nfft, 1 / SR)
    Y = np.fft.irfft(X * hf(np.arange(nb) * hop / max(n, 1), f), nfft, axis=1)
    out = np.zeros(hop * nb + nfft + hop)
    for i in range(nb):
        out[i * hop:i * hop + nfft] += Y[i]
    return out[hop:hop + n]


# ------------------------------------------------------------------ sumber & selubung
def derau(n, r): return r.standard_normal(n)
def warna(n, r, h, putar=False):
    y = saring(derau(n, r), h, putar)
    return y / (np.std(y) + 1e-12)


def goyang(n, hz, r, putar=False):
    """gerak acak halus, simpangan ~1, pita 0..hz; selalu melingkar"""
    m = n if putar else max(n, int(6 * SR / hz))
    k = max(2, int(hz * m / SR))
    X = np.zeros(m // 2 + 1, complex)
    k = min(k, m // 2 - 1)
    X[1:k + 1] = (r.standard_normal(k) + 1j * r.standard_normal(k)) / np.sqrt(1 + (np.arange(1, k + 1) / (0.5 * k)) ** 2)
    y = np.fft.irfft(X, m)
    y /= np.std(y) + 1e-15
    return y[:n]


def garis(n, titik, log=False):
    """selubung [(t_rel 0..1, nilai)]"""
    t, v = zip(*titik)
    v = np.array(v, float)
    x = np.linspace(0, 1, n)
    return np.exp(np.interp(x, t, np.log(v))) if log else np.interp(x, t, v)


def detik(n, titik, log=False):
    """selubung [(detik, nilai)]"""
    t, v = zip(*titik)
    x = np.arange(n) / SR
    return np.exp(np.interp(x, t, np.log(np.maximum(v, 1e-5)))) if log else np.interp(x, t, v)


def luruh(n, tau, serang=0.0004):
    t = np.arange(n) / SR
    return np.exp(-t / tau) * (1 - np.exp(-t / serang))


def tumpuk(out, x, t, g=1.0, putar=False):
    """tambahkan x ke out mulai detik t"""
    i = int(round(t * SR))
    if putar:
        n = len(out); i %= n
        while len(x):
            m = min(len(x), n - i)
            out[i:i + m] += g * x[:m]; x = x[m:]; i = 0
        return out
    if i < 0: x = x[-i:]; i = 0
    m = min(len(x), len(out) - i)
    if m > 0: out[i:i + m] += g * x[:m]
    return out


def retak(n, laju, r, sebar=1.0):
    """impuls Poisson beramplitudo log-normal (gemeretak, pasir, percik)"""
    m = r.random(n) < np.asarray(laju) / SR
    return m * np.exp(sebar * r.standard_normal(n)) * r.choice([-1.0, 1.0], n)


def jenuh(x, g=1.0): return np.tanh(x * g) / np.tanh(g) if g > 0 else x
def norm(x, p=1.0): return x * p / (np.max(np.abs(x)) + 1e-12)
def rms1(x): return x / (np.sqrt(np.mean(x ** 2)) + 1e-12)


# ------------------------------------------------------------------ modal
def modal(n, f, t60, a, r):
    """dering mode; tiap mode berupa pasangan sedikit sumbang supaya berdenyut seperti logam asli"""
    t = np.arange(n) / SR
    y = np.zeros(n)
    for fi, ti, ai in zip(f, t60, a):
        if fi > 21000 or fi < 15: continue
        m = min(n, int(1.25 * ti * SR) + 64)
        tt = t[:m]
        e = np.exp(-6.91 * tt / ti)
        d = fi * (1 + r.uniform(0.0008, 0.0035))
        y[:m] += ai * e * (np.sin(TAU * fi * tt) + r.uniform(0.2, 0.7) * np.sin(TAU * d * tt + r.uniform(0, 0.6)))
    return y


def mode_pelat(f1, aspek, jml, r, t60=0.6, pangkat=0.6, acakan=0.02):
    """pelat persegi ditumpu: f ~ (m^2 + (aspek n)^2); amplitudo dari titik pukul acak"""
    m, k = np.meshgrid(np.arange(1, 26), np.arange(1, 26))
    q = (m ** 2 + (aspek * k) ** 2) / (1 + aspek ** 2)
    x, y = r.uniform(0.12, 0.45, 2)
    a = np.abs(np.sin(m * np.pi * x) * np.sin(k * np.pi * y))
    ix = np.argsort(q.ravel())[:jml]
    q = q.ravel()[ix] * (1 + acakan * r.standard_normal(jml))
    f = f1 * q
    return f, t60 * np.maximum(q, 1) ** -pangkat * r.uniform(0.7, 1.3, jml), a.ravel()[ix] * r.uniform(0.6, 1.2, jml) + 0.03


BATANG = np.array([1, 2.756, 5.404, 8.933, 13.34, 18.64, 24.81, 31.87])
SELAPUT = np.array([1, 1.594, 2.136, 2.296, 2.653, 2.918, 3.156, 3.501, 3.6, 4.06])
KACA = np.array([1, 2.32, 4.25, 6.63, 9.38, 12.2])


def mode_batang(f1, r, t60=0.5, pangkat=0.7, jml=8, rasio=BATANG):
    q = rasio[:jml] * (1 + 0.012 * r.standard_normal(min(jml, len(rasio))))
    return f1 * q, t60 * q ** -pangkat, r.uniform(0.35, 1.0, len(q)) * q ** -0.25


def gaya(lebar, r, kasar=0.15):
    """gaya sentuh setengah-sinus; lebar kecil = benda keras"""
    m = max(3, N(lebar))
    p = np.sin(np.pi * np.arange(m) / m) ** 1.5
    return (p + kasar * p * r.standard_normal(m)) / np.sqrt(m)


def pukul(dur, mode, lebar, r, kasar=0.15):
    n = N(dur)
    y = konv(modal(n, *mode, r), gaya(lebar, r, kasar))[:n]
    return y / (np.max(np.abs(y)) + 1e-12)


def pantul(jeda0, faktor, jml, r):
    """waktu & kuat pantulan kecil yang makin rapat"""
    t, g, k, out = 0.0, 1.0, jeda0, []
    for _ in range(jml):
        out.append((t, g))
        t += k * r.uniform(0.85, 1.15); k *= faktor; g *= faktor * r.uniform(0.7, 1.1)
    return out


# ------------------------------------------------------------------ air
def gelembung(n, laju, r, rmin=0.0006, rmax=0.006, naik=0.1, putar=False, y=None, pangkat=1.6):
    """gelembung Minnaert (van den Doel): f=3/r, redaman 0.043f+0.0014f^1.5, nada naik"""
    y = np.zeros(n) if y is None else y
    laju = np.broadcast_to(np.asarray(laju, float), (n,))
    pos = np.flatnonzero(r.random(n) < laju / SR)
    for p in pos:
        u = r.random()
        rad = rmin * (rmax / rmin) ** (u ** pangkat)
        f = 3.0 / rad
        d = 0.043 * f + 0.0014 * f ** 1.5
        m = min(int(5.5 / d * SR) + 32, N(0.4))
        t = np.arange(m) / SR
        a = (rad / rmax) ** 0.7 * r.uniform(0.15, 1.0) ** 1.5
        s = naik * d * (r.uniform(0.3, 2.0) if r.random() < 0.6 else 0.05)
        b = a * np.sin(TAU * f * (t + 0.5 * s * t * t)) * np.exp(-d * t) * np.minimum(1, t * f * 1.5)
        tumpuk(y, b, p / SR, 1.0, putar)
    return y


def cebur(dur, r, besar=1.0, tunda=0.02):
    """kecipak: hentakan permukaan + tirai semprot + gelembung menyusul"""
    n = N(dur)
    a = warna(n, r, bp(350 / besar, 5200, 1)) * luruh(n, 0.030 * besar, 0.002)
    b = warna(n, r, bp(1800, 9000, 1)) * detik(n, [(0, 0), (0.012, 0.6), (0.05, 0.35), (0.16 * besar, 0.09), (dur, 0.0)]) * (1 + 0.5 * goyang(n, 60, r))
    c = gelembung(n, detik(n, [(0, 0), (tunda, 700), (0.10 * besar, 420), (0.3 * besar, 60), (dur, 4)]), r, 0.0008, 0.0065 * besar)
    d = warna(n, r, bp(70, 260 / besar, 2)) * luruh(n, 0.05 * besar, 0.004)
    return 0.5 * a + 0.28 * b + 0.8 * c + 0.45 * d


# ------------------------------------------------------------------ ruang
def ir_ruang(ukuran, t60, r, gelap=5000, orde=5, stereo=False, serap=0.12, ekor=1.0):
    """sumber bayangan kotak (pantulan awal) + ekor difus berpita; tanpa bunyi langsung"""
    L = np.array(ukuran, float); c = 343.0
    n = N(t60 * 1.15 + 0.02)
    kan = 2 if stereo else 1
    s = L * r.uniform(0.25, 0.75, 3); p = L * r.uniform(0.3, 0.7, 3)
    d0 = np.linalg.norm(s - p)
    out = []
    g = np.arange(-orde, orde + 1)
    A = np.stack(np.meshgrid(g, g, g, indexing="ij"), -1).reshape(-1, 3)
    for k in range(kan):
        q = p + (np.array([0.09, 0, 0]) * (1 if k else -1) if stereo else 0)
        h = np.zeros(n)
        pos = np.where(A % 2 == 0, A * L + s, (A + 1) * L - s)
        dd = np.linalg.norm(pos - q, axis=1)
        ord_ = np.abs(A).sum(1)
        t = (dd - d0) / c
        ok = (ord_ > 0) & (t > 0.0005) & (t < min(0.09, t60))
        amp = (1 - serap) ** ord_ * d0 / np.maximum(dd, 0.3)
        np.add.at(h, (t[ok] * SR).astype(int), amp[ok] * r.choice([1.0, 1.0, -1.0], ok.sum()))
        h = saring(h, lp(gelap, 1) * hp(90, 1))
        tt = np.arange(n) / SR
        e = np.zeros(n)
        for lo, hi, kt in ((60, 250, 1.1), (250, 1000, 1.0), (1000, 3500, 0.72), (3500, 11000, 0.4)):
            # kuat pita sebanding akar lebarnya: rapat daya rata, ruang nyata tidak menumpuk nada rendah
            e += warna(n, r, bp(lo, hi, 2)) * np.exp(-6.91 * tt / (t60 * kt)) * np.sqrt((hi - lo) / 1000) * min(1.0, (1500 / lo) ** 0.35) * (gelap / 5000 if lo >= 3500 else 1)
        naik = np.clip(tt / 0.03, 0, 1) ** 1.5
        E = np.sqrt(np.sum(h ** 2)) + 1e-9
        e *= naik
        h = h / E + ekor * e / (np.sqrt(np.sum(e ** 2)) + 1e-9)
        f = N(0.02); h[-f:] *= np.linspace(1, 0, f)
        out.append(0.62 * h / np.sqrt(2))
    return np.stack(out, 1) if stereo else out[0]


_IR = {}
def ruang(nama, stereo=False):
    k = (nama, stereo)
    if k not in _IR:
        r = acak("ir_" + nama)
        _IR[k] = {
            "kecil": lambda: ir_ruang((3.1, 2.4, 4.3), 0.42, r, 5200, 6, stereo),
            "lorong": lambda: ir_ruang((2.3, 2.5, 26.0), 1.15, r, 4200, 7, stereo),
            "aula": lambda: ir_ruang((17.0, 9.0, 31.0), 2.6, r, 3400, 4, stereo, 0.18, 1.3),
            "lembut": lambda: ir_ruang((5.0, 2.8, 6.0), 1.6, r, 3000, 4, stereo, 0.3, 1.5),
        }[nama]()
    return _IR[k]


def gema(x, nama, basah, ekor=0.6, putar=False):
    """campur kering + gema; memperpanjang sampai `ekor` detik"""
    h = ruang(nama, x.ndim == 2)
    if putar: return x + basah * konv(x, h, True)
    n = len(x) + N(ekor)
    y = np.zeros((n,) + x.shape[1:]); y[:len(x)] = x
    b = konv(x, h)[:n]
    y[:len(b)] += basah * b
    f = min(N(0.25), n // 3)
    s = np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    y[-f:] *= s if y.ndim == 1 else s[:, None]
    return y


def lebar(x, r, ms=11, putar=False):
    """mono -> stereo tanpa korelasi berlebihan (allpass acak pendek)"""
    m = N(ms / 1000)
    o = []
    for _ in range(2):
        h = r.standard_normal(m) * np.exp(-np.arange(m) / (m / 4)); h[0] = 0
        h *= 0.42 / np.sqrt(np.sum(h ** 2)); h[0] = 1       # bunyi langsung tetap tajam di tengah
        o.append(konv(x, h, putar)[:len(x)])
    return np.stack(o, 1)


def geser(x, p):
    """mono -> stereo pada posisi p (-1..1)"""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1)


# ------------------------------------------------------------------ suara makhluk (sumber-tapis)
def _formant(F, BW, f):
    z = np.exp(-1j * TAU * f / SR)[None, :]
    H_ = np.ones((F.shape[0], len(f)), complex)
    for k in range(F.shape[1]):
        q = np.exp(-np.pi * BW[k] / SR); c = np.cos(TAU * F[:, k:k + 1] / SR)
        H_ *= (1 - 2 * q * c + q * q) / (1 - 2 * q * c * z + q * q * z * z)
    return H_


def celah(n, f0, r, oq=0.62, jitter=0.02, shimmer=0.1, sub=0.0, kacau=0.0):
    """gelombang turunan aliran glotis (LF) + fase buka; 2x cuplik lebih"""
    os = 2; m = n * os
    f = np.interp(np.arange(m) / os, np.arange(n), f0)
    j = np.interp(np.arange(m) / os, np.arange(n), goyang(n, 45, r) * jitter + goyang(n, 6, r) * jitter * 1.2)
    ph = np.cumsum(f * np.exp(j)) / (SR * os)
    c = ph.astype(int); p = ph - c
    K = c[-1] + 2
    A = np.maximum(0.05, 1 + shimmer * r.standard_normal(K))
    A[1::2] *= 1 - sub
    if kacau > 0:                                 # siklus gugur: vokal goreng / pita rusak
        A *= np.where(r.random(K) < kacau, r.uniform(0.1, 0.6, K), 1.0)
    oqk = np.clip(oq * (1 + 0.08 * r.standard_normal(K)), 0.25, 0.92)[c]
    tp = 0.72 * oqk; al = 2.6
    g = np.exp(al * p / oqk) * np.sin(np.pi * p / tp)
    ee = np.exp(al) * abs(np.sin(np.pi / 0.72))
    ta = 0.035
    g = np.where(p < oqk, g / ee, -np.exp(-(p - oqk) / ta))
    g *= A[c]
    G = np.fft.rfft(g)[:n // 2 + 1]
    ff = np.fft.rfftfreq(n, 1 / SR)
    G *= 1 / (1 + (ff / 19000) ** 12)
    buka = np.interp(np.arange(n) * os, np.arange(m), np.where(p < oqk, np.sin(np.pi * np.clip(p / oqk, 0, 1)), 0.0))
    return np.fft.irfft(G, n) / os, buka


def suara(dur, f0, formant, r, selubung, oq=0.62, jitter=0.02, shimmer=0.1, sub=0.0, kacau=0.0, napas=0.15,
          geram=None, skala=1.0, bw=1.0, gerak=0.03, jenuhi=1.2, nada=1.0, hf=0.0):
    """vokal: f0 [(t,Hz)], formant [(t,(F1..F5))], selubung [(t,g)], geram (Hz, dalam)"""
    n = N(dur)
    F0 = garis(n, f0, True)
    g, buka = celah(n, F0, r, oq, jitter, shimmer, sub, kacau)
    g = g - np.mean(g)
    nz = saring(derau(n, r), hp(300, 1) * lp(9000, 1))
    s = nada * g / (np.std(g) + 1e-9) + napas * nz * (0.35 + 0.9 * buka) / (np.std(nz) + 1e-9)
    if geram:
        hz, dalam = geram
        fm = hz * np.exp(0.16 * goyang(n, 12, r))
        w = 0.5 + 0.5 * np.sin(TAU * np.cumsum(fm) / SR + 0.7 * goyang(n, 30, r))
        s *= 1 - dalam * w ** 1.6
    t = [q[0] for q in formant]
    V = np.array([q[1] for q in formant], float) * skala
    kf = V.shape[1]
    G = [goyang(n, 5, r)[::256] for _ in range(kf)]
    BW = np.array([70, 95, 130, 190, 260, 320])[:kf] * bw * max(skala, 0.6)

    def hh(tr, f):
        F = np.stack([np.interp(tr, t, V[:, k]) * (1 + gerak * np.interp(tr, np.linspace(0, 1, len(G[k])), G[k])) for k in range(kf)], 1)
        return _formant(np.clip(F, 60, 20000), BW, f)
    y = saring_waktu(s, hh)
    if hf > 0:                                    # desis yang tidak lewat rongga penuh
        y = y / (np.std(y) + 1e-9) + hf * warna(n, r, bp(2500, 10000, 1)) * (0.4 + buka)
    e = garis(n, selubung)
    y = y / (np.std(y) + 1e-9) * e
    y = jenuh(y * 0.45, jenuhi) if jenuhi > 0 else y * 0.45
    return saring(y, hp(45, 2) * lp(15000, 2))


A_ = (730, 1090, 2440, 3400, 4500)
O_ = (450, 800, 2400, 3300, 4400)
U_ = (320, 700, 2250, 3200, 4300)
E_ = (530, 1840, 2480, 3500, 4600)
I_ = (290, 2250, 2950, 3600, 4700)
EH = (600, 1350, 2400, 3400, 4500)


# ------------------------------------------------------------------ mesin (selalu melingkar)
def rukun(n, f0, amp, r, goy=0.0, goyhz=1.5, am=0.0, amhz=8.0):
    """deret selaras berputar: tiap harmonik punya fase dan goyangan amplitudo sendiri"""
    T_ = n / SR
    k0 = round(f0 * T_)                           # bulat per putaran => sambungan mulus
    ph = TAU * k0 * np.arange(n) / n
    if goy > 0: ph = ph + goy * goyang(n, goyhz, r, True)
    y = np.zeros(n)
    for i, a in enumerate(amp, 1):
        if a == 0 or i * f0 > 18000: continue
        e = 1 + (am * goyang(n, amhz, r, True) if am > 0 else 0)
        y += a * e * np.sin(i * ph + r.uniform(0, TAU))
    return y


# ------------------------------------------------------------------ akhir
def _berat_K():
    return hp(70, 1) * H(lambda f: 1 + (db(4) - 1) / (1 + (1500 / f) ** 2))


def keras(x, jendela=0.2):
    """kenyaringan jendela pendek terkeras, dB (bobot mirip K)"""
    y = x if x.ndim == 2 else x[:, None]
    e = sum(saring(y[:, i], _berat_K()) ** 2 for i in range(y.shape[1])) / y.shape[1]
    m = min(len(e), N(jendela))
    c = np.concatenate([[0], np.cumsum(e)])
    return 10 * np.log10(np.max(c[m:] - c[:-m]) / N(jendela) + 1e-12)


def pembatas(x, batas):
    """pembatas puncak halus dengan lihat-depan 3 ms"""
    a = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), 1)
    if np.max(a) <= batas: return x
    g = np.minimum(1, batas / np.maximum(a, 1e-9))
    m = N(0.003)
    from numpy.lib.stride_tricks import sliding_window_view as sw
    q = np.min(sw(np.pad(g, m, mode="edge"), 2 * m + 1), 1)
    w = np.hanning(2 * m + 3)[1:-1]; w /= w.sum()
    q = np.convolve(np.pad(q, m, mode="edge"), w, "valid")
    y = x * (q if x.ndim == 1 else q[:, None])
    return np.clip(y, -batas, batas)


def rampung(x, target, batas=-2.2, loop=False, fade=0.012, serang=0.0008, jendela=0.2):
    """buang DC, samakan kenyaringan, batasi puncak, haluskan ujung"""
    if loop:
        x = x - np.mean(x, 0)
        x = saring(x, hp(24, 3), True)
    else:
        x = saring(x, hp(28, 2))
        # buang ekor senyap
        a = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), 1)
        ix = np.flatnonzero(a > np.max(a) * db(-62))
        x = x[:min(len(x), ix[-1] + N(0.03))]
        x = np.concatenate([np.zeros((N(0.002),) + x.shape[1:]), x])       # ruang napas untuk pra-gema vorbis
    x = x * db(target - keras(x, 3.0 if loop else jendela))
    x = pembatas(x, db(batas))
    if not loop:
        f = min(N(fade), len(x) // 4); s = N(serang)
        k = 0.5 + 0.5 * np.cos(np.pi * np.arange(1, f + 1) / f)
        a = np.sin(0.5 * np.pi * np.arange(s) / s) ** 2
        if x.ndim == 2: k = k[:, None]; a = a[:, None]
        x = x - np.mean(x, 0) * 1.0
        x[-f:] *= k; x[:s] *= a
    return x
