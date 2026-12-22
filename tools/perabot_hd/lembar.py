import sys, glob, os
from PIL import Image, ImageDraw
src, out, pola = sys.argv[1], sys.argv[2], sys.argv[3]
fs = sorted(glob.glob(os.path.join(src, pola)))
S, K = 480, 4
for h in range(0, len(fs), 12):
    g = fs[h:h+12]
    im = Image.new("RGB", (S*K, S*((len(g)+K-1)//K)), (10, 10, 12))
    d = ImageDraw.Draw(im)
    for i, f in enumerate(g):
        t = Image.open(f).convert("RGB"); t.thumbnail((S, S))
        x, y = (i % K)*S, (i//K)*S
        im.paste(t, (x, y)); d.text((x+6, y+4), os.path.basename(f)[:-4], fill=(255, 230, 80))
    im.save("%s_%d.jpg" % (out, h//12+1), quality=90)
    print("%s_%d.jpg" % (out, h//12+1))
