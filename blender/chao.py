# CORES DO CHÃO: reduz os ladrilhos e as peças de estrada do mapa 2D (32 px → 8 px por metro) para pintar o terreno 3D com as cores certas.
# python blender/chao.py /caminho/do/elyndra-godot (só leitura)  → assets/chao/*.png + dados/chao3d.json
import json,sys,os,re
from PIL import Image
O=sys.argv[1]; D=os.path.dirname(os.path.abspath(__file__))+'/..'; C=json.load(open(D+'/dados/assets_catalog.json')); IDX=json.load(open(D+'/mapa/indice.json'))['offsets']
def media(im):
    p=[q for q in im.convert('RGBA').getdata() if q[3]>40]; n=max(1,len(p)); return [sum(q[i] for q in p)//n for i in range(3)]+[len(p)*255//max(1,im.width*im.height)]
def reduz(im,f):   # média com transparência certa (cor multiplicada pelo alfa)
    im=im.convert('RGBA').convert('RGBa'); return im.resize((im.width//f,im.height//f),Image.BOX).convert('RGBA')
out={'conj':{},'cor':{},'estrada':{},'ponte':{}}
for p,t in C['tilesets'].items():
    if p.startswith('agua_'): im=Image.open(f"{O}/{t['image']}"); out['conj'][p]={'cor':media(im)[:3]}; continue
    im=Image.open(f"{O}/{t['image']}"); reduz(im,4).save(f'{D}/assets/chao/{p}.png'); out['conj'][p]={'col':t['columns']}
    for n,g in t['gid'].items():
        i=g-1; x,y=i%t['columns']*32,i//t['columns']*32
        if re.search('MURO|CERCA|PONTE|ESC_|CACH|TERRA_01|GRAMA_01|REL_',n): out['cor'][n]=media(im.crop((x,y,x+32,y+32)))
E_=C['estradasPacote']
for n,f in E_['folhas'].items(): im=Image.open(f"{O}/{f['image']}"); reduz(im,2).save(f'{D}/assets/chao/est_{n}.png'); out['estrada'][n]=media(im)[:3]
for n,f in {**E_.get('pontes',{}),'VERTICAL':E_.get('ponteV')}.items():
    if f: out['ponte'][n]=media(Image.open(f"{O}/{f['image']}"))[:3]
json.dump(out,open(D+'/dados/chao3d.json','w'),separators=(',',':')); print(out['ponte'],len(out['cor'])); os.system(f'du -sh {D}/assets/chao; ls {D}/assets/chao | head -40')
