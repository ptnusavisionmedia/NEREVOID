import sys, glob, os
from PIL import Image, ImageDraw
src, out = sys.argv[1], sys.argv[2]
fs = sorted(glob.glob(src + "/*.png"))
for n in range(0, len(fs), 12):
    S = Image.new("RGB", (1920, 6 * 360), (10, 10, 12))
    d = ImageDraw.Draw(S)
    for i, f in enumerate(fs[n:n + 12]):
        x, y = (i % 2) * 960, (i // 2) * 360
        im = Image.open(f).convert("RGB").resize((640, 360))
        S.paste(im, (x + 160, y))
        d.text((x + 6, y + 6), os.path.basename(f)[:-4], fill=(255, 220, 60))
    S.crop((0, 0, 1920, ((len(fs[n:n+12]) + 1) // 2) * 360)).save("%s_%d.jpg" % (out, n // 12 + 1), quality=88)
    print(out, n // 12 + 1)
