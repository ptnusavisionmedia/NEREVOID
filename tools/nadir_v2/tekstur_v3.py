"""Tekstur prosedural khusus peta V3 (ubin karantina, lantai linoleum hunian, jaringan organik sarang). 1024 px = 2 m, dapat diulang.
python tools/nadir_v2/tekstur_v3.py"""
import os
import numpy as np
from PIL import Image

R = 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "nadir_v2", "textures_v3")
os.makedirs(OUT, exist_ok=True)


def noise(nx, ny, g):
    t = g.random((ny, nx))
    x, y = np.arange(R) * nx / R, np.arange(R) * ny / R
    xi, yi = x.astype(int), y.astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = (fx * fx * (3 - 2 * fx))[None], (fy * fy * (3 - 2 * fy))[:, None]
    a, b = t[np.ix_(yi, xi)], t[np.ix_(yi, (xi + 1) % nx)]
    c, d = t[np.ix_((yi + 1) % ny, xi)], t[np.ix_((yi + 1) % ny, (xi + 1) % nx)]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(g, base=4, oct=6):
    s, a, t = 0, 1., 0
    for o in range(oct):
        n = min(base * 2 ** o, R)
        s, t, a = s + noise(n, n, g) * a, t + a, a * .5
    return s / t


def step(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def simpan(nama, warna, h, kuat):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * kuat
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * kuat
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray((np.clip(warna, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{nama}_a.png")
    Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(f"{OUT}/{nama}_n.png")


def mix(a, b, t):
    return a * (1 - t[..., None]) + np.asarray(b) * t[..., None]


def ubin(nama, n, dasar, nat, benih, retak=.06):
    g = np.random.default_rng(benih)
    p = R // n
    i = np.arange(R) % p
    d = np.minimum(i, p - 1 - i).astype(float)
    tepi = np.minimum(d[None], d[:, None])
    muka = step(tepi, 2, 7)
    sel = np.kron(g.random((n, n)), np.ones((p, p)))
    w = np.ones((R, R, 3)) * np.asarray(dasar) * (.86 + .2 * sel)[..., None]
    kotor = fbm(g, 3)
    w = mix(w, np.asarray(dasar) * (.42, .40, .33), step(kotor, .48, .74) * .75)
    w = mix(w, (.36, .22, .12), step(fbm(g, 6), .60, .80) * .45)
    hilang = np.kron((g.random((n, n)) < retak).astype(float), np.ones((p, p))) * step(fbm(g, 9), .44, .5)
    w = mix(w, (.30, .30, .28), hilang)
    garis = np.abs(fbm(g, 5) - .5) < .0022
    garis = garis * np.kron((g.random((n, n)) < .2).astype(float), np.ones((p, p)))
    w = mix(w, (.12, .11, .10), garis * .8)
    w = mix(np.ones((R, R, 3)) * np.asarray(nat) * (.7 + .5 * kotor)[..., None], (0, 0, 0), np.zeros((R, R))) * (1 - muka)[..., None] + w * muka[..., None]
    h = muka * (1 - hilang * .8) + sel * .12 * muka + fbm(g, 40, 3) * .06 + hilang * fbm(g, 30, 3) * .5 - garis * .3
    simpan(nama, w, h, 3.2)


ubin("ubin", 8, (.72, .77, .74), (.30, .31, .28), 11)
ubin("ubin_lantai", 4, (.44, .48, .47), (.16, .17, .16), 12, .03)

g = np.random.default_rng(21)                       # linoleum hunian: petak besar kusam dengan bintik
p = R // 4
i = np.arange(R) % p
d = np.minimum(i, p - 1 - i).astype(float)
muka = step(np.minimum(d[None], d[:, None]), .5, 3)
cat = (np.add.outer(np.arange(R) // p, np.arange(R) // p) % 2).astype(float)
w = np.ones((R, R, 3)) * (.40, .37, .30)
w = mix(w, (.27, .30, .27), cat * .9)
w *= (.82 + .36 * fbm(g, 90, 3))[..., None]
aus = fbm(g, 3)
w = mix(w, (.16, .14, .11), step(aus, .5, .74) * .7)
w = mix(w, (.55, .52, .44), step(fbm(g, 7), .66, .76) * .35)
w *= (.45 + .55 * muka)[..., None]
simpan("lino", w, muka * .5 + fbm(g, 60, 3) * .12 + step(aus, .5, .7) * -.1, 2.4)

g = np.random.default_rng(31)                       # jaringan organik: urat bercabang dan bintil
a, b, c = fbm(g, 4), fbm(g, 7), fbm(g, 26, 4)
urat = np.maximum(1 - np.abs(a - .5) * 22, 0) + .7 * np.maximum(1 - np.abs(b - .5) * 26, 0)
urat = np.clip(urat, 0, 1)
w = np.ones((R, R, 3)) * (.26, .115, .10)
w = mix(w, (.13, .055, .06), step(fbm(g, 3), .42, .66))
w = mix(w, (.42, .20, .165), urat * .8)
w = mix(w, (.52, .42, .34), step(c, .62, .74) * .55)
w *= (.7 + .6 * c)[..., None]
simpan("daging", w, urat * .8 + c * .9 + fbm(g, 12) * .8, 5.0)
print("tekstur V3 ->", OUT)
