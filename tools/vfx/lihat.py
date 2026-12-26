"""Lembar pratinjau bingkai di atas latar gelap: python lihat.py <folder render> <keluaran> <nama:jumlah> ..."""
import sys, os
os.environ["OPENCV_IO_ENABLE_OPENEXR"] = "1"
import cv2
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))


def baca(p):
    if p.endswith(".exr") and os.path.exists(p[:-4] + ".npy"):      # hasil exr_npy.py
        return np.load(p[:-4] + ".npy")
    a = cv2.imread(p, cv2.IMREAD_UNCHANGED)
    if a is None:
        raise SystemExit("tidak terbaca: " + p)
    a = a.astype(np.float32) / {"uint16": 65535.0, "uint8": 255.0}.get(str(a.dtype), 1.0)
    if a.ndim == 2:
        a = np.repeat(a[..., None], 3, -1)
    if a.shape[2] == 3:
        a = np.concatenate([a, np.ones_like(a[..., :1])], -1)
    return a[..., [2, 1, 0, 3]]


if __name__ == "__main__":
    brs = []
    for x in sys.argv[3:]:
        n, k = x.split(":")
        ext = ".exr" if os.path.exists(os.path.join(sys.argv[1], n + "_00.exr")) else ".png"
        for o in range(0, int(k), 8):
            brs.append([ext] + [os.path.join(sys.argv[1], "%s_%02d%s" % (n, o + i, ext)) if o + i < int(k) else None for i in range(8)])
    L = np.zeros((len(brs) * 200, 1600, 3), np.float32) + 0.10
    for j, b in enumerate(brs):
        for i, p in enumerate(b[1:]):
            ext = b[0]
            if p and os.path.exists(p):
                a = np.asarray(baca(p))
                a = cv2.resize(a, (196, 196), interpolation=cv2.INTER_AREA)
                k = L[j * 200:j * 200 + 196, i * 200:i * 200 + 196]
                k[:] = k * (1 - a[..., 3:]) + a[..., :3] * (1 if ext == ".exr" else a[..., 3:])
    Image.fromarray((np.clip(L, 0, 1) * 255).astype(np.uint8)).save(sys.argv[2])
