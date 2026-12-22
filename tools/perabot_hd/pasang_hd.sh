#!/bin/sh
# pasang model HD ke V1 dan V2, bangun ulang kedua peta, lalu audit V2
SP=C:/Users/USER/AppData/Local/Temp/claude/s/662705538383/scratchpad
HD=$SP/hd
D="D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe"
cd /d/MAGANG/jibril/NEREVOID/nerevoid || exit 1

mkdir -p assets/nadir/textures/perabot
cp $HD/tex/*.jpg assets/nadir/textures/perabot/
# Godot gagal memuat JPEG ber-profil ICC dari Blender: simpan ulang polos
python -c "
from PIL import Image
import glob
for f in glob.glob('assets/nadir/textures/perabot/*.jpg'):
    im=Image.open(f)
    if 'icc_profile' in im.info or 'exif' in im.info:
        c=Image.new('RGB',im.size); c.paste(im); c.save(f,quality=92)
"
for t in nadir nadir_v2; do
    for f in $HD/glb/*.glb; do cp "$f" assets/$t/models/perabot/; done
    rm -f assets/$t/models/perabot/*_bahan.tres
done
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
# tekstur dikompresi VRAM + mipmap (impor headless tidak mendeteksinya sendiri)
python - <<'E'
import glob, io, re
for f in glob.glob('assets/nadir/textures/perabot/*.jpg.import'):
    s = io.open(f, encoding='utf-8').read()
    s = re.sub(r'compress/mode=\d', 'compress/mode=2', s)
    s = s.replace('mipmaps/generate=false', 'mipmaps/generate=true')
    if f.endswith('_n.jpg.import'):
        s = re.sub(r'compress/normal_map=\d', 'compress/normal_map=1', s)
    io.open(f, 'w', encoding='utf-8', newline='').write(s)
E
timeout 900 "$D" --headless --path . --import >/dev/null 2>&1
for t in nadir nadir_v2; do
    echo "== bangun $t"
    timeout 900 "$D" --headless --path . --script res://tools/$t/build_nadir.gd 2>&1 | grep -a "SCRIPT ERROR\|Parse Error\|Failed\|> 8 lampu\|lampu [0-9]" | head -12
    timeout 900 "$D" --headless --path . --script res://tools/$t/bake_nav.gd 2>&1 | grep -a "SCRIPT ERROR\|Parse Error" | head -5
done
cd $SP/perabot && sh audit.sh
grep -a -A1 "G01 ringkas" audit_int.log
grep -a "GAGAL" audit_int.log
