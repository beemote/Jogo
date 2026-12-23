# Escreve os .import das texturas realistas (com mipmaps e compressão de vídeo) — o Godot só faria isso sozinho dentro do editor.
import os,glob
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
for f in glob.glob(R+'/assets/real/**/*',recursive=True):
    if not f.endswith(('.jpg','.webp','.png')): continue
    n=1 if f.endswith('_n.jpg') else 2; r='res://'+os.path.relpath(f,R); i=f+'.import'
    if os.path.exists(i) and 'mipmaps/generate=true' in open(i).read(): continue
    open(i,'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="{r}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/normal_map={n}\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nroughness/src_normal=""\nprocess/fix_alpha_border=true\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\nprocess/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n')
