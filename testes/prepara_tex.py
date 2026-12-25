"""Escreve o .import (compressão de vídeo + mipmaps) das texturas do escultor que ainda não têm. uso: prepara_tex.py"""
import os, glob
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
M = '''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://%s"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=1
process/fix_alpha_border=true
process/premult_alpha=false
process/size_limit=%d
detect_3d/compress_to=0
'''
n = 0
for f in glob.glob(R + '/texturas/c/*.webp') + [R + '/texturas/folhas.png']:
    if os.path.exists(f + '.import'): continue
    metade = max(Image.open(f).size) // 2 if f.endswith('_det.webp') else 0   # relevo pela metade: não se nota e o celular agradece
    open(f + '.import', 'w').write(M % (os.path.relpath(f, R), metade)); n += 1
print('novas', n)
