"""Tekstur PBR berulang untuk pipa (1 x 1 m per ubin): python tekstur.py <folder keluaran>"""
import sys, os
import numpy as np
from PIL import Image

N = 1024
fx = np.fft.fftfreq(N)[:, None] * N
fy = np.fft.fftfreq(N)[None, :] * N


def derau(seed, f, tajam=2.0, ax=1.0, ay=1.0):
    """derau periodik 0..1; f = frekuensi dominan (siklus per ubin); ax/ay > 1 memanjangkan corak pada sumbu v/u"""
    g = np.random.default_rng(seed)
    q = np.sqrt((fx * ax) ** 2 + (fy * ay) ** 2)
    s = np.where(q > 0, 1.0 / (1.0 + (q / f) ** 2) ** tajam, 0)
    a = np.fft.ifft2(np.fft.fft2(g.standard_normal((N, N))) * s).real
    a = (a - a.mean()) / a.std()
    return np.clip(0.5 + a * 0.18, 0, 1)


def ss(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def campur(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def rgb(h):
    return np.array([h >> 16 & 255, h >> 8 & 255, h & 255], float) / 255


def simpan(d, nm, al, ro, me, ti, kuat, ao=None):
    # normal OpenGL (hijau ke atas) dari tinggi; baris gambar ke bawah
    dx = (np.roll(ti, -1, 1) - np.roll(ti, 1, 1)) * kuat
    dy = (np.roll(ti, 1, 0) - np.roll(ti, -1, 0)) * kuat
    n = np.dstack([-dx, -dy, np.ones_like(ti)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    ao = np.ones_like(ti) if ao is None else ao
    f = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
    f(al).save(os.path.join(d, nm + "_a.jpg"), quality=92)
    f(np.dstack([ao, ro, me])).save(os.path.join(d, nm + "_o.jpg"), quality=92)
    f(n * 0.5 + 0.5).save(os.path.join(d, nm + "_n.jpg"), quality=94)


def cat(d, nm, warna, warna2, seed, kelupas, kasar=0.42):
    """baja dicat: variasi rona, kotoran, goresan, kelupasan sampai dasar cat dan karat"""
    besar, sedang, halus = derau(seed, 3), derau(seed + 1, 14), derau(seed + 2, 90, 1.2)
    al = campur(np.ones((N, N, 1)) * rgb(warna), np.ones((N, N, 1)) * rgb(warna2), ss(besar, 0.35, 0.8))
    al *= (0.93 + 0.14 * halus)[..., None]
    kotor = ss(derau(seed + 3, 9, 1.6, 1, 0.35) * 0.6 + sedang * 0.5, 0.52, 0.85)
    al = campur(al, np.ones((N, N, 1)) * rgb(0x3A3226), kotor * 0.5)
    m = sedang * 0.55 + derau(seed + 4, 40, 1.4) * 0.45
    lepas = ss(m, kelupas, kelupas + 0.012)
    tepi = ss(m, kelupas - 0.022, kelupas) * (1 - lepas)
    karat = campur(np.ones((N, N, 1)) * rgb(0x4A2A18), np.ones((N, N, 1)) * rgb(0x8A4A22), ss(derau(seed + 5, 60, 1.1), 0.35, 0.7))
    al = campur(al, np.ones((N, N, 1)) * rgb(0xA9A294), tepi * 0.55)
    al = campur(al, karat, lepas)
    gores = ss(derau(seed + 6, 160, 1.5, 0.05, 1.0), 0.93, 0.97) * 0.5
    al = campur(al, np.ones((N, N, 1)) * rgb(0x8F8C84), gores * (1 - lepas))
    ro = kasar + 0.16 * (halus - 0.5) + 0.25 * kotor + 0.4 * lepas
    ti = 0.012 * halus + 0.006 * sedang * 4 - 0.055 * lepas + 0.02 * lepas * derau(seed + 7, 120, 1.0) - 0.01 * gores
    simpan(d, nm, al, ro, 0.15 * lepas + 0.4 * gores, ti, 14, 1 - 0.25 * lepas)


def main(d):
    os.makedirs(d, exist_ok=True)
    cat(d, "kuning", 0xD9A30F, 0xC28A10, 11, 0.70)
    cat(d, "abu", 0x7C868A, 0x68737A, 31, 0.715, 0.5)
    # baja galvanis: bunga seng berupa sel Voronoi periodik
    g = np.random.default_rng(5)
    kel = 34
    pt = (np.stack(np.meshgrid(np.arange(kel), np.arange(kel), indexing="ij"), -1).reshape(-1, 2) + g.random((kel * kel, 2))) * N / kel
    from numpy import inf
    yy, xx = np.mgrid[0:N, 0:N]
    d1 = np.full((N, N), inf); idx = np.zeros((N, N), int)
    s = N / kel
    ci, cj = (yy // s).astype(int), (xx // s).astype(int)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            k = ((ci + a) % kel) * kel + (cj + b) % kel
            dy = np.abs(yy - pt[k, 0]); dy = np.minimum(dy, N - dy)
            dx = np.abs(xx - pt[k, 1]); dx = np.minimum(dx, N - dx)
            q = dx * dx + dy * dy
            m = q < d1
            d1[m] = q[m]; idx[m] = k[m]
    bunga = g.random(kel * kel)[idx]
    halus, sedang, besar = derau(51, 120, 1.0), derau(52, 12), derau(53, 4)
    al = np.ones((N, N, 1)) * rgb(0x9CA3A6) * (0.86 + 0.2 * bunga + 0.08 * (halus - 0.5))[..., None]
    kusam = ss(sedang * 0.6 + besar * 0.4, 0.5, 0.8)
    al = campur(al, np.ones((N, N, 1)) * rgb(0x6D716C), kusam * 0.6)
    noda = ss(derau(54, 18, 1.5), 0.78, 0.88)
    al = campur(al, np.ones((N, N, 1)) * rgb(0x6A4024), noda * 0.8)
    simpan(d, "galvanis", al, 0.36 + 0.16 * bunga + 0.25 * kusam + 0.25 * noda, 0.85 - 0.4 * kusam - 0.45 * noda, 0.01 * bunga + 0.012 * halus - 0.02 * noda, 9)
    # besi cor gelap
    halus, sedang = derau(71, 200, 0.9), derau(72, 16)
    karat = ss(sedang * 0.6 + derau(73, 50, 1.2) * 0.4, 0.64, 0.74)
    al = campur(np.ones((N, N, 1)) * rgb(0x33383B) * (0.8 + 0.4 * halus)[..., None], np.ones((N, N, 1)) * rgb(0x5C3520), karat * 0.75)
    simpan(d, "besi", al, 0.55 + 0.15 * halus + 0.25 * karat, 0.55 - 0.45 * karat, 0.05 * halus + 0.01 * sedang, 10)
    # karat tebal (dalam pipa dan bibir sobekan)
    a, b, c = derau(91, 8), derau(92, 45, 1.2), derau(93, 180, 0.9)
    al = campur(np.ones((N, N, 1)) * rgb(0x3B2014), np.ones((N, N, 1)) * rgb(0x93502A), ss(a * 0.4 + b * 0.6, 0.35, 0.72)) * (0.75 + 0.5 * c)[..., None]
    simpan(d, "karat", al, 0.88 + 0.1 * c, 0.1 * np.ones((N, N)), 0.06 * b + 0.05 * c, 12)


main(sys.argv[1])
