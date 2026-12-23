# junta as faixas de testes/mapa_mundi.gd → blender/mapa_cru.webp (depois: python blender/pintar_mapa.py):  python blender/mapa_mundi.py <pasta> <quantas>
import sys
from PIL import Image,ImageEnhance
import os
L=[Image.open(f'{sys.argv[1]}/mapa_{i}.png').convert('RGB') for i in range(int(sys.argv[2]))]
im=Image.new('RGB',(L[0].width,sum(a.height for a in L))); y=0
for a in L: im.paste(a,(0,y)); y+=a.height
im=ImageEnhance.Color(im).enhance(1.12); os.makedirs('assets/mapa',exist_ok=True); im.save('blender/mapa_cru.webp',quality=88); print(im.size)
