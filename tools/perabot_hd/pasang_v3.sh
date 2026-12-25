#!/bin/sh
# pasang perabot V3 hasil ekspor_v3.py ($1 = folder berisi glb/ dan tex/) lalu impor dengan kompresi VRAM + mipmap
H=$1; [ -d "$H/glb" ] || { echo "pakai: sh pasang_v3.sh <folder ekspor>"; exit 1; }
G=${GODOT:-D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe}
cd "$(dirname "$0")/../.." || exit 1
T=assets/nadir_v2/models/perabot_v3
mkdir -p $T/tekstur
cp "$H"/glb/*.glb $T/
python - "$H/tex" $T/tekstur <<'P'
import glob, os, sys
from PIL import Image
for f in glob.glob(sys.argv[1] + '/*.jpg'):
    im = Image.open(f); c = Image.new('RGB', im.size); c.paste(im); c.save(os.path.join(sys.argv[2], os.path.basename(f)), quality=92)
P
"$G" --headless --path . --import >/dev/null 2>&1
python - <<'P'
import glob, io, re
ada = glob.glob('assets/nadir_v2/models/perabot_v3/tekstur/*.jpg.import') + glob.glob('assets/nadir_v2/textures_v3/*.png.import') + glob.glob('assets/nadir_v2/papan_v3/*.png.import')
for f in ada:
    s = io.open(f, encoding='utf-8').read(); a = s
    s = re.sub(r'compress/mode=\d', 'compress/mode=2', s).replace('mipmaps/generate=false', 'mipmaps/generate=true')
    if re.search(r'_n\.(jpg|png)\.import$', f): s = re.sub(r'compress/normal_map=\d', 'compress/normal_map=1', s)
    if s != a: io.open(f, 'w', encoding='utf-8', newline='').write(s)
print(len(ada), 'tekstur')
P
"$G" --headless --path . --import >/dev/null 2>&1
