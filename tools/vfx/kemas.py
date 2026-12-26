"""Mengemas bingkai Blender menjadi atlas: python kemas.py <folder render> <folder kerja> <folder keluaran>
Urutan: sim_asap.py, buat_lembar.py, exr_npy.py (OpenCV 5 tidak membaca EXR), lalu berkas ini. Jaring benda jatuh:
buat_jaring.py. Derau tanda bos: buat_urat.py."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lihat import baca
import cv2

R, K, O = sys.argv[1:4]
S = 256


def ambil(nama, i, pra):
    """RGBA linear pra-kali."""
    for e in (".exr", ".png"):
        p = os.path.join(R, "%s_%02d%s" % (nama, i, e))
        if os.path.exists(p):
            a = np.nan_to_num(baca(p))
            if e == ".png":
                a[..., :3] = np.where(a[..., :3] <= 0.04045, a[..., :3] / 12.92, ((a[..., :3] + 0.055) / 1.055) ** 2.4)
                if pra:
                    a[..., :3] *= a[..., 3:]
            return a
    raise SystemExit("tidak ada " + nama + str(i))


def potong(bk, tepi=0.05, tengah=None):
    """Kotak bujur sangkar yang sama untuk seluruh urutan, mengikuti isi terluas."""
    m = np.max([np.maximum(b[..., 3] if b[..., 3].min() < 0.99 else 0, b[..., :3].max(-1)) for b in bk], 0) > 0.012
    y, x = np.where(m)
    n = m.shape[0]
    cx, cy = ((x.min() + x.max()) / 2, (y.min() + y.max()) / 2) if tengah is None else (tengah[0] * n, tengah[1] * n)
    h = max(x.max() - cx, cx - x.min(), y.max() - cy, cy - y.min()) * (1 + tepi * 2) + 2
    M = np.float32([[S / (2 * h), 0, S / 2 - cx * S / (2 * h)], [0, S / (2 * h), S / 2 - cy * S / (2 * h)]])
    print("  setengah lebar %.2f dari bingkai" % (h / n))
    return [cv2.warpAffine(b, M, (S, S), flags=cv2.INTER_AREA if 2 * h > S else cv2.INTER_CUBIC) for b in bk]


def topeng(a, lebar=0.09):
    """Pudar halus ke nol di tepi sel supaya kotaknya tidak pernah terlihat."""
    v = np.linspace(-1, 1, S)
    d = 1 - np.maximum(np.abs(v)[None], np.abs(v)[:, None])
    return a * np.clip(d / lebar, 0, 1)[..., None].astype(np.float32)


def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055)


def lurus(a):
    """Pra-kali ke alfa lurus, warna tembus pandang diisi dari tetangga agar mip tidak menggelap."""
    al = np.clip(a[..., 3:], 0, 1)
    w, b = a[..., :3], al.copy()
    hasil = np.where(al > 0.02, w / np.maximum(al, 0.02), 0)
    for k in (3, 9, 27, 61):
        gw, gb = cv2.GaussianBlur(w, (0, 0), k), cv2.GaussianBlur(b, (0, 0), k)[..., None]
        hasil = np.where((hasil.sum(-1, keepdims=True) > 0), hasil, np.where(gb > 1e-4, gw / np.maximum(gb, 1e-4), 0))
    return np.concatenate([np.clip(hasil, 0, 1), al], -1)


def atlas(sel, kol, brs, nama, alfa):
    A = np.zeros((brs * S, kol * S, 4), np.float32)
    for i, a in enumerate(sel):
        y, x = i // kol * S, i % kol * S
        A[y:y + S, x:x + S] = a
    A[..., :3] = srgb(A[..., :3])
    u8 = (np.clip(A, 0, 1) * 255 + 0.5).astype(np.uint8)
    cv2.imwrite(os.path.join(O, nama), u8[..., [2, 1, 0, 3]] if alfa else u8[..., [2, 1, 0]])
    print(nama, u8.shape, len(sel), "sel")


def debu_udara(b):
    """Debu udara: serat dan butir tak beraturan yang lembut."""
    r = np.random.default_rng(b)
    v = np.linspace(-1, 1, S, dtype=np.float32)
    X, Y = np.meshgrid(v, v)
    a = np.zeros_like(X)
    if b == 1:
        for k in range(5):
            cx, cy, s = r.normal(0, 0.16), r.normal(0, 0.16), r.uniform(0.10, 0.24)
            a += np.exp(-(((X - cx) / s) ** 2 + ((Y - cy) / (s * r.uniform(0.5, 1))) ** 2)) * r.uniform(0.5, 1)
    else:
        for t in np.linspace(-1, 1, 60):
            a = np.maximum(a, np.exp(-((X - 0.55 * t) ** 2 + (Y - 0.28 * np.sin(t * 2.6)) ** 2) / 0.006) * (1 - abs(t) ** 3))
    a = np.clip(a, 0, 1) * np.clip((1 - np.sqrt(X ** 2 + Y ** 2)) / 0.3, 0, 1)
    return np.stack([a, a, a, a], -1)


def cahaya(jenis):
    v = np.linspace(-1, 1, S, dtype=np.float32)
    X, Y = np.meshgrid(v, v)
    Rr = np.sqrt(X ** 2 + Y ** 2)
    halo = np.clip(1 - Rr, 0, 1)
    if jenis == "goresan":                                      # percik: kepala terang di bawah, ekor menipis ke atas
        u = (Y + 1) / 2
        w = 0.05 + 0.10 * u
        a = np.exp(-(X / w) ** 2) * np.clip(u * 1.1, 0, 1) ** 1.6 * np.clip((1 - u) / 0.12, 0, 1)
        t = a[..., None] * np.array([1, 0.55, 0.20]) + (np.exp(-(X / (w * 0.45)) ** 2) * a)[..., None] * np.array([0.3, 0.45, 0.5])
    elif jenis == "kilap":                                      # kilau barang: empat jari tidak sama panjang
        a = 0.9 * np.exp(-Rr / 0.07) + 0.75 * np.exp(-np.abs(X) / 0.016) * np.clip(1 - np.abs(Y) / 0.95, 0, 1) ** 2.4 \
            + 0.6 * np.exp(-np.abs(Y) / 0.014) * np.clip(1 - np.abs(X) / 0.68, 0, 1) ** 2.4 + 0.10 * halo ** 3
        t = np.repeat(a[..., None], 3, -1)
    elif jenis == "halo":
        a = 0.55 * halo ** 3.2 + 0.45 * np.exp(-(Rr / 0.16) ** 2)
        t = np.repeat(a[..., None], 3, -1)
    else:                                                       # bara: butir pijar kecil dengan inti putih
        a = np.exp(-(Rr / 0.22) ** 2) + 0.22 * halo ** 2
        t = np.repeat(a[..., None], 3, -1)
    t = np.concatenate([np.clip(t, 0, 1), np.ones((S, S, 1))], -1).astype(np.float32)
    return topeng(t)


def pilih(d, n):
    return [d[int(round(i))] for i in np.linspace(0, len(d) - 1, n)]


def main():
    s = []
    s += [topeng(a) for a in potong([ambil("asap", i, True) for i in range(16)])]
    s += [topeng(a) for a in potong(pilih([ambil("uap", i, True) for i in range(16)], 12))]
    s += [topeng(a) for a in potong([ambil("debu", i, True) for i in range(8)])]
    s += [topeng(a) for a in potong(pilih([ambil("ledakasap", i, True) for i in range(16)], 8))]
    s += [topeng(a, 0.03) for a in potong([ambil("darah", i, True) for i in range(8)], 0.02)]
    for i in (0, 1, 3):
        s += [topeng(a, 0.02) for a in potong([ambil("tetes", i, True)], 0.03)]
    s += [topeng(a, 0.02) for a in potong([ambil("cipratan", i, True) for i in range(5)], 0.03)]
    for i in range(2):
        s += [topeng(a, 0.02) for a in potong([ambil("gelembung", i, True)], 0.03)]
    s += [debu_udara(1), debu_udara(2)]
    assert len(s) == 64
    atlas([lurus(a) for a in s], 8, 8, "efek_asap.png", True)

    n = []
    for i in range(8):
        a = ambil("kilat", i, False)
        a[..., :3] = a[..., :3] * 0.92 + 0.35 * cv2.GaussianBlur(a[..., :3], (0, 0), 9) + 0.25 * cv2.GaussianBlur(a[..., :3], (0, 0), 24)
        n.append(topeng(a, 0.10))
    api = pilih([ambil("ledak", i, True) for i in range(16)], 12)
    for a in api:
        a[..., 3] = 1
    api = [topeng(a * np.float32([0.85, 0.85, 0.85, 1])) for a in potong(api)]
    n += api
    for i in range(8):
        a = ambil("listrik", i, False)
        a = cv2.resize(a, (S, S), interpolation=cv2.INTER_AREA)
        g = 0.75 * cv2.GaussianBlur(a[..., :3], (0, 0), 3) + 1.1 * cv2.GaussianBlur(a[..., :3], (0, 0), 10) + 0.9 * cv2.GaussianBlur(a[..., :3], (0, 0), 26)
        a[..., :3] = np.clip(a[..., :3] * np.float32([0.85, 0.95, 1.0]) + g * np.float32([0.16, 0.48, 1.0]), 0, 1)
        n.append(topeng(a, 0.12))
    n += [cahaya("goresan"), cahaya("kilap"), cahaya("halo"), cahaya("bara")]
    assert len(n) == 32
    for a in n:
        a[..., 3] = 1
    atlas(n, 8, 4, "efek_nyala.png", False)

    d, m = [], []
    for i in range(16):
        z = np.load(os.path.join(K, "bekas_%02d.npz" % i))
        H, al = cv2.resize(np.flipud(z["H"]).copy(), (S, S), interpolation=cv2.INTER_AREA), cv2.resize(np.flipud(z["A"]).copy(), (S, S), interpolation=cv2.INTER_AREA)
        a = cv2.resize(ambil("bekas", i, False), (S, S), interpolation=cv2.INTER_AREA)
        a[..., 3] = al
        a[..., :3] *= al[..., None]
        d.append(lurus(a))
        gy, gx = np.gradient(H * S / 2)
        nr = np.stack([-gx * 0.8, gy * 0.8, np.ones_like(gx)], -1)
        nr /= np.linalg.norm(nr, axis=-1, keepdims=True)
        m.append(nr)
    atlas(d, 4, 4, "efek_bekas.png", True)
    N = np.zeros((4 * S, 4 * S, 3), np.float32)
    for i, a in enumerate(m):
        N[i // 4 * S:i // 4 * S + S, i % 4 * S:i % 4 * S + S] = a * 0.5 + 0.5
    cv2.imwrite(os.path.join(O, "efek_bekas_n.png"), (N[..., ::-1] * 255 + 0.5).astype(np.uint8))


main()
