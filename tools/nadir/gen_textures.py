"""Generator tekstur prosedural Stasiun Nadir (tileable, 512 px = 2 m).
Jalankan: python tools/nadir/gen_textures.py  (dari akar proyek)
Output: assets/nadir/textures/<nama>_a.png (albedo) dan <nama>_n.png (normal, OpenGL)."""
import os
import numpy as np
from PIL import Image

R = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "nadir", "textures")
os.makedirs(OUT, exist_ok=True)


def vnoise(res, nx, ny, rng):
    g = rng.random((ny, nx))
    x = np.linspace(0, nx, res, endpoint=False)
    y = np.linspace(0, ny, res, endpoint=False)
    xi, yi = x.astype(int), y.astype(int)
    xf, yf = x - xi, y - yi
    xf, yf = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
    xi1, yi1 = (xi + 1) % nx, (yi + 1) % ny
    a, b = g[np.ix_(yi, xi)], g[np.ix_(yi, xi1)]
    c, d = g[np.ix_(yi1, xi)], g[np.ix_(yi1, xi1)]
    fx, fy = xf[None, :], yf[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(rng, base=4, octs=5, ax=1, ay=1):
    s, amp, tot = 0, 1.0, 0
    for o in range(octs):
        s = s + vnoise(R, base * ax * 2 ** o, base * ay * 2 ** o, rng) * amp
        tot += amp
        amp *= 0.5
    return s / tot


def grid_lines(period, width, offset=0):
    i = (np.arange(R) + offset) % period
    d = np.minimum(i, period - i)
    return (d < width).astype(float)


def seams(period, w=3):
    v = grid_lines(period, w)[None, :] * np.ones((R, 1))
    h = grid_lines(period, w)[:, None] * np.ones((1, R))
    return np.clip(v + h, 0, 1)


def rivets(period, step, rad=3):
    yy, xx = np.mgrid[0:R, 0:R]
    out = np.zeros((R, R))
    for off in (10, period - 10):
        for axis in (0, 1):
            c = np.arange(step // 2, R, step)
            for p in c:
                for q in range(0, R, period):
                    cx, cy = ((q + off) % R, p) if axis == 0 else (p, (q + off) % R)
                    d = (xx - cx) ** 2 + (yy - cy) ** 2
                    out = np.maximum(out, (d < rad * rad).astype(float))
    return out


def scratches(rng, n=60, length=40):
    img = np.zeros((R, R))
    for _ in range(n):
        x, y = rng.integers(0, R, 2)
        a = rng.uniform(0, np.pi)
        L = rng.integers(10, length)
        for t in range(L):
            px, py = int(x + np.cos(a) * t) % R, int(y + np.sin(a) * t) % R
            img[py, px] = 1
    return img


def blur(a, k=1):
    for _ in range(k):
        a = (a + np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 5
    return a


def normal_from_height(h, strength=2.0):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    nx, ny, nz = -dx * strength * 8, dy * strength * 8, np.ones_like(h)
    ln = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
    n = np.stack([nx / ln, ny / ln, nz / ln], -1) * 0.5 + 0.5
    return (n * 255).astype(np.uint8)


def save(name, rgb, h=None, nstr=2.0, alpha=None):
    a = np.clip(rgb, 0, 1)
    if a.ndim == 2:
        a = np.stack([a] * 3, -1)
    if alpha is not None:
        a = np.concatenate([a, np.clip(alpha, 0, 1)[..., None]], -1)
        Image.fromarray((a * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + "_a.png"))
    else:
        Image.fromarray((a * 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name + "_a.png"))
    if h is not None:
        Image.fromarray(normal_from_height(h, nstr), "RGB").save(os.path.join(OUT, name + "_n.png"))


def grime(rng, strength=1.0):
    streak = fbm(rng, 3, 4, ax=3, ay=1)  # garis vertikal (lebih banyak sampel horizontal)
    blot = fbm(rng, 3, 5)
    return np.clip((streak * 0.6 + blot * 0.7 - 0.55) * strength, 0, 1)


# ---------- panel dinding ----------
def panel(rng):
    base = 0.74 + (fbm(rng, 4, 5) - 0.5) * 0.14
    sm = seams(256, 2)
    sm2 = seams(128, 1) * 0.5
    rv = rivets(256, 64, 3)
    g = grime(rng, 1.2)
    sc = scratches(rng, 50, 50)
    alb = base * (1 - sm * 0.55 - sm2 * 0.15) + rv * 0.12
    alb = alb * (1 - g * 0.55) - sc * 0.12
    h = 0.5 - blur(sm, 1) * 0.35 - sm2 * 0.08 + blur(rv, 1) * 0.3 + (fbm(rng, 8, 3) - 0.5) * 0.05
    save("panel", alb, h, 2.0)


# ---------- lantai pelat baja (diamond) ----------
def plate(rng):
    yy, xx = np.mgrid[0:R, 0:R]
    cell = 32
    u, v = (xx % cell) / cell, (yy % cell) / cell
    par = ((xx // cell + yy // cell) % 2) == 0
    d = np.where(par, np.abs(u - 0.5) * 2.2 + np.abs(v - 0.5) * 0.9, np.abs(u - 0.5) * 0.9 + np.abs(v - 0.5) * 2.2)
    bump = np.clip(1 - d, 0, 1)
    base = 0.30 + (fbm(rng, 4, 5) - 0.5) * 0.12
    g = grime(rng, 1.4)
    sm = seams(256, 2)
    alb = (base + bump * 0.05) * (1 - g * 0.55) * (1 - sm * 0.5)
    save("plate", alb, bump * 0.6 + 0.4 - blur(sm, 1) * 0.3, 2.5)


# ---------- kisi logam ----------
def grate(rng):
    yy, xx = np.mgrid[0:R, 0:R]
    cell = 16
    bar = ((xx % cell) < 4) | ((yy % cell) < 4)
    hole = ~bar
    base = 0.34 + (fbm(rng, 6, 4) - 0.5) * 0.12
    alb = np.where(bar, base, 0.02) * (1 - grime(rng) * 0.4)
    h = np.where(bar, 0.9, 0.1)
    save("grate", alb, blur(h, 1), 2.0)


# ---------- karet ----------
def rubber(rng):
    yy, xx = np.mgrid[0:R, 0:R]
    cell = 32
    cx, cy = (xx % cell) - cell / 2, (yy % cell) - cell / 2
    stud = np.clip(1 - np.sqrt(cx ** 2 + cy ** 2) / 9, 0, 1)
    base = 0.09 + (fbm(rng, 4, 4) - 0.5) * 0.04
    alb = (base + stud * 0.03) * (1 - grime(rng, 1.0) * 0.4)
    save("rubber", alb, stud, 2.2)


# ---------- beton ----------
def concrete(rng):
    base = 0.44 + (fbm(rng, 3, 6) - 0.5) * 0.28
    pits = np.clip((fbm(rng, 28, 2) - 0.72) * 14, 0, 1) * 0.6
    g = grime(rng, 1.3)
    sm = seams(256, 1)
    alb = base * (1 - pits * 0.22) * (1 - g * 0.45) * (1 - sm * 0.4)
    h = fbm(rng, 6, 5) * 0.6 - pits * 0.3 - blur(sm, 1) * 0.2
    save("concrete", alb, h, 3.0)


# ---------- karat ----------
def rust(rng):
    n = fbm(rng, 4, 6)
    m = np.clip((n - 0.35) * 2.2, 0, 1)
    streak = fbm(rng, 3, 4, ax=4, ay=1)
    base = np.stack([0.40 + m * 0.18, 0.18 + m * 0.07, 0.08 + m * 0.02], -1)
    dark = np.stack([0.12, 0.09, 0.07], 0) * np.ones((R, R, 1))
    k = np.clip(streak * 1.3 - 0.35, 0, 1)[..., None]
    alb = base * (1 - k * 0.5) + dark * k * 0.5
    save("rust", alb, n * 0.7 + fbm(rng, 24, 2) * 0.3, 3.0)


# ---------- cat kuning keselamatan ----------
def yellow(rng):
    chip = fbm(rng, 6, 5)
    worn = np.clip((chip - 0.62) * 6, 0, 1)
    y = np.array([0.88, 0.66, 0.08])
    steel = np.array([0.25, 0.22, 0.20])
    sc = scratches(rng, 80, 60)
    alb = y[None, None, :] * (1 - worn[..., None]) + steel[None, None, :] * worn[..., None]
    alb = alb * (1 - grime(rng, 0.9)[..., None] * 0.45) - sc[..., None] * 0.18
    save("yellow", alb, 0.5 - worn * 0.2 + (fbm(rng, 16, 2) - 0.5) * 0.05, 2.0)


# ---------- plafon ----------
def ceiling(rng):
    base = 0.52 + (fbm(rng, 6, 4) - 0.5) * 0.08
    sm = seams(128, 2)
    speck = (fbm(rng, 64, 1) > 0.72).astype(float)
    alb = base * (1 - sm * 0.6) * (1 - speck * 0.08) * (1 - grime(rng, 1.2) * 0.4)
    save("ceiling", alb, 0.5 - blur(sm, 1) * 0.4 + speck * 0.05, 2.0)


# ---------- logam gelap ----------
def metal(rng):
    br = fbm(rng, 2, 4, ax=1, ay=8)
    base = 0.26 + (br - 0.5) * 0.08 + (fbm(rng, 4, 4) - 0.5) * 0.06
    sc = scratches(rng, 70, 70)
    alb = base * (1 - grime(rng, 1.0) * 0.4) + sc * 0.06
    save("metal", alb, br * 0.5, 1.5)


# ---------- garis bahaya ----------
def hazard(rng):
    yy, xx = np.mgrid[0:R, 0:R]
    s = ((xx + yy) // 32) % 2
    base = np.where(s[..., None] == 0, np.array([0.85, 0.65, 0.07]), np.array([0.06, 0.06, 0.06]))
    wear = np.clip((fbm(rng, 6, 5) - 0.55) * 4, 0, 1)[..., None]
    alb = base * (1 - wear * 0.5) * (1 - grime(rng, 1.0)[..., None] * 0.4)
    save("hazard", alb, 0.5 + (fbm(rng, 16, 2) - 0.5) * 0.05, 1.5)


# ---------- noda (RGBA, dipakai pada quad) ----------
def stain(rng):
    yy, xx = np.mgrid[0:R, 0:R]
    r = np.sqrt((xx - R / 2) ** 2 + (yy - R / 2) ** 2) / (R / 2)
    n = fbm(rng, 5, 5)
    a = np.clip((1.0 - r - 0.15 + (n - 0.5) * 0.9) * 2.5, 0, 1) * 0.85
    col = np.stack([0.06 + n * 0.06, 0.05 + n * 0.05, 0.04 + n * 0.03], -1)
    save("stain", col, None, alpha=a)


def streak(rng):
    n = fbm(rng, 3, 5, ax=6, ay=1)
    yy = np.mgrid[0:R, 0:R][0] / R
    a = np.clip((n - 0.5) * 3.0, 0, 1) * np.clip(1.3 - yy * 1.1, 0, 1) * 0.8
    col = np.stack([0.20 + n * 0.1, 0.12 + n * 0, 0.07 + n * 0], -1)
    save("streak", col, None, alpha=a)


# ---------- noda tambahan: kotoran dasar dinding, retakan, cat mengelupas, karat bercak ----------
def dirt(rng):
    yy = np.mgrid[0:R, 0:R][0] / R
    n = fbm(rng, 4, 5)
    drip = fbm(rng, 5, 3, ax=6, ay=1)
    a = np.clip((yy ** 2.4 * 1.35 + (n - 0.5) * 0.7 + (drip - 0.5) * 0.5 * yy) * 1.0, 0, 1) * 0.9
    a *= np.clip((1.0 - np.abs(np.linspace(-1, 1, R))[None, :] ** 6), 0, 1)
    col = np.stack([0.05 + n * 0.05, 0.045 + n * 0.04, 0.04 + n * 0.03], -1)
    save("dirt", col, None, alpha=a)


def crack(rng):
    img = np.zeros((R, R))

    def walk(x, y, ang, steps, w):
        for _ in range(steps):
            ang += rng.normal(0, 0.28)
            x += np.cos(ang) * 2.2
            y += np.sin(ang) * 2.2
            if not (2 < x < R - 3 and 2 < y < R - 3):
                break
            xi, yi = int(x), int(y)
            img[yi - w:yi + w + 1, xi - w:xi + w + 1] = 1.0
            if rng.random() < 0.035 and steps > 40:
                walk(x, y, ang + rng.choice([-1, 1]) * rng.uniform(0.5, 1.1), steps // 2, 0)

    walk(R * 0.5, R * 0.08, np.pi / 2, 210, 1)
    img = blur(img, 1)
    a = np.clip(img * 1.4, 0, 1) * 0.92
    col = np.stack([0.03 + 0 * a, 0.03 + 0 * a, 0.035 + 0 * a], -1)
    save("crack", col, None, alpha=a)


def peel(rng):
    n = fbm(rng, 4, 6)
    mask = np.clip((n - 0.55) * 7, 0, 1)
    edge = np.clip(1 - np.abs(n - 0.55) * 18, 0, 1)
    under = np.stack([0.26 + 0 * n, 0.14 + 0 * n, 0.07 + 0 * n], -1) * (0.6 + fbm(rng, 12, 3)[..., None] * 0.8)
    col = under * (1 - edge[..., None] * 0.5) + edge[..., None] * np.array([0.55, 0.57, 0.55]) * 0.5
    save("peel", col, None, alpha=np.maximum(mask * 0.82, edge * 0.5))


def rustpatch(rng):
    n = fbm(rng, 4, 6)
    m = np.clip((n - 0.5) * 5, 0, 1)
    fine = fbm(rng, 20, 3)
    col = np.stack([0.34 + fine * 0.18, 0.15 + fine * 0.07, 0.05 + fine * 0.02], -1)
    save("rustpatch", col, None, alpha=m * (0.55 + fine * 0.4))


if __name__ == "__main__":
    import sys
    allf = [panel, plate, grate, rubber, concrete, rust, yellow, ceiling, metal, hazard, stain, streak, dirt, crack, peel, rustpatch]
    only = sys.argv[1:]
    for i, fn in enumerate(allf):
        if only and fn.__name__ not in only:
            continue
        fn(np.random.default_rng(100 + i))
        print("ok", fn.__name__)
