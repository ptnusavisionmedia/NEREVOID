"""gabung potongan lembar jadi satu gambar: python satukan.py folder nama"""
import sys, glob, os
from PIL import Image
d, nama = sys.argv[1:3]
for akhiran, kol in (("k", 2), ("", 3)):
    f = sorted(glob.glob(os.path.join(d, "%s_%s[0-9].png" % (nama, akhiran))))
    if not f:
        continue
    im = [Image.open(x).convert("RGB") for x in f]
    w, h = im[0].size
    k = Image.new("RGB", (w * kol, h * ((len(im) + kol - 1) // kol)))
    for i, x in enumerate(im):
        k.paste(x, (i % kol * w, i // kol * h))
    k.save(os.path.join(d, "LEMBAR_%s%s.jpg" % (nama, "_kepala" if akhiran else "")), quality=90)
