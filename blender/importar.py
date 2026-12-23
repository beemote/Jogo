# Escreve os .import das texturas realistas (com mipmaps e compressão de vídeo) — o Godot só faria isso sozinho dentro do editor.
import os,glob
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
for f in glob.glob(R+'/assets/real/**/*',recursive=True):
    if not f.endswith(('.jpg','.webp','.png')): continue
    n=1 if f.endswith('_n.jpg') else 2; r='res://'+os.path.relpath(f,R); i=f+'.import'
    if os.path.exists(i) and 'mipmaps/generate=true' in open(i).read(): continue
    open(i,'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="{r}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/normal_map={n}\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nroughness/src_normal=""\nprocess/fix_alpha_border=true\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\nprocess/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n')

for f,q in(('chao_c.jpg',4),('peca_c.jpg',4)):   # folhas pintadas: 4×4 quadros viram uma pilha de texturas
    r='assets/pintado/'+f; open(R+'/'+r+'.import','w').write(f'[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://{r}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=1\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal={q}\nslices/vertical={q}\n')
for f in glob.glob(R+'/assets/pintado/id_*.png'):   # números: sem compressão e sem mistura
    r='assets/pintado/'+os.path.basename(f); open(f+'.import','w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://{r}"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=false\nprocess/fix_alpha_border=false\nprocess/premult_alpha=false\ndetect_3d/compress_to=0\n')
