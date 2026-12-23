# CORES DO CHÃO: reduz os ladrilhos e as peças de estrada do mapa 2D (32 px → 8 px por metro) para pintar o terreno 3D com as cores certas.
# python blender/chao.py /caminho/do/elyndra-godot (só leitura)  → assets/chao/*.png + dados/chao3d.json
import json,sys,os,re
from PIL import Image
O=sys.argv[1]; D=os.path.dirname(os.path.abspath(__file__))+'/..'; C=json.load(open(D+'/dados/assets_catalog.json')); IDX=json.load(open(D+'/mapa/indice.json'))['offsets']
def media(im):
    p=[q for q in im.convert('RGBA').getdata() if q[3]>40]; n=max(1,len(p)); return [sum(q[i] for q in p)//n for i in range(3)]+[len(p)*255//max(1,im.width*im.height)]
def reduz(im,f):   # média com transparência certa (cor multiplicada pelo alfa)
    im=im.convert('RGBA').convert('RGBa'); return im.resize((im.width//f,im.height//f),Image.BOX).convert('RGBA')
# o filtro "cores vivas" do jogo 2D (cliente/mundo/cores_vivas.gd → regra), já aplicado no chão
P={'verde':2.0,'fundo':.31,'contraste':1.2,'luz':1.35,'terra':1.4,'agua':1.45,'tom':10}; P.update(json.load(open(D+'/dados/game.json')).get('colorFilter',{}).get('presets',{}).get('viva',{}))
import colorsys
def sm(a,b,x): t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
def band(h,a,b,f=12): return sm(a-f,a+f,h)*(1-sm(b-f,b+f,h))
_m={}
def viva(q):
    q=tuple(q[:3])
    if q not in _m:
        H,L,S=colorsys.rgb_to_hls(*[c/255 for c in q]); H*=360; g,e,w=band(H,58,175),band(H,12,58),band(H,178,262); o=max(0,1-g-e-w); a=sm(.5,.62,L)
        Lg=max(.04,P['fundo']+(L-.51)*(P['luz'] if L>=.51 else P['contraste']*.55)); Hg=H+(108-H)*.3+(.45-L)*2*P['tom']; He=H+(1-a)*(26-H)*.4+a*(44-H)*.4
        h=g*Hg+e*He+w*(H+(206-H)*.7)+o*H; s_=min(.78,g*S*P['verde']*.8+e*S*(a*1.05+(1-a)*P['terra']*.8)+w*S*P['agua']+o*S*1.05); l=max(0,min(1,g*Lg+e*(.5+(L-.5)*1.12-(1-a)*.06)+w*(.44+(L-.5)*1.1)+o*(.5+(L-.5)*1.1)))
        _m[q]=tuple(int(max(0,min(1,c))*255*.93) for c in colorsys.hls_to_rgb((h%360)/360,l,s_))
    return _m[q]
def vivo(im): im=im.convert('RGBA'); im.putdata([(*viva(q),q[3]) for q in im.getdata()]); return im
out={'conj':{},'cor':{},'estrada':{},'ponte':{}}
for p,t in C['tilesets'].items():
    if p.startswith('agua_'): im=Image.open(f"{O}/{t['image']}"); out['conj'][p]={'cor':list(viva(media(im)))}; continue
    im=Image.open(f"{O}/{t['image']}"); vivo(reduz(im,4)).save(f'{D}/assets/chao/{p}.png'); out['conj'][p]={'col':t['columns']}
    for n,g in t['gid'].items():
        i=g-1; x,y=i%t['columns']*32,i//t['columns']*32
        if re.search('MURO|CERCA|PONTE|ESC_|CACH|TERRA_01|GRAMA_01|REL_',n): c_=media(im.crop((x,y,x+32,y+32))); out['cor'][n]=[*viva(c_),c_[3]]
E_=C['estradasPacote']
for n,f in E_['folhas'].items(): im=Image.open(f"{O}/{f['image']}"); vivo(reduz(im,2)).save(f'{D}/assets/chao/est_{n}.png'); out['estrada'][n]=media(im)[:3]
for n,f in {**E_.get('pontes',{}),'VERTICAL':E_.get('ponteV')}.items():
    if f: out['ponte'][n]=media(Image.open(f"{O}/{f['image']}"))[:3]
# pisos das salas (16 pontos por ladrilho) e a cor da parede de cada uma
os.makedirs(D+'/assets/chao/salas',exist_ok=True); out['sala']={}
for k,r in json.load(open(D+'/dados/interiors.json'))['rooms'].items():
    if r.get('base'):
        im=Image.open(f"{O}/{r['base']}").convert('RGBA'); w,h=r['w']*32,r['h']*32
        if r.get('baseScale',1)!=1: im=im.resize((int(im.width*r['baseScale']),int(im.height*r['baseScale'])),0)
        t=Image.new('RGBA',(w,h)); t.paste(im,(0,0)); S_=r['solid']; W=[]; n=lambda i,j:not(0<=j<len(S_) and 0<=i<len(S_[j])) or S_[j][i]=='#'
        for j in range(r['h']):
            for i in range(r['w']):
                if n(i,j) and (not n(i,j+1) or (n(i,j+1) and not n(i,j+2))): W+=list(t.crop((i*32,j*32,i*32+32,j*32+32)).resize((4,4),Image.BOX).getdata())
        W=[q for q in W if q[3]>200 and sum(q[:3])>150]; c=[sum(q[i] for q in W)//max(1,len(W)) for i in range(3)] if W else [150,140,130]; reduz(t,2).save(f'{D}/assets/chao/salas/{k}.png'); out['sala'][k]=c
    else:
        for q in('floor','wall'):
            c=C['props'].get(r.get(q)); 
            if c: out['sala'][k+'_'+q]=media(Image.open(f"{O}/{c['image']}"))[:3]
json.dump(out,open(D+'/dados/chao3d.json','w'),separators=(',',':')); print(out['ponte'],len(out['cor'])); os.system(f'du -sh {D}/assets/chao; ls {D}/assets/chao | head -40')
