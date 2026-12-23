# ARTE DE ABERTURA (entrada e carregamento): foto do próprio mundo + céu pintado, luz de fim de tarde e brilho.
# SEM_NOMES=1 LUGARES="32128,61700,-25,13,36,17.3" SAIDA=pasta testes/foto3d.sh vista_foto 1920x1080  →  python pintar_abertura.py pasta/v0.jpg
import sys,os,numpy as np
from PIL import Image,ImageDraw
from pintar_icones import bl
I=Image.open(sys.argv[1]).convert('RGB'); w,h=I.size; c=int(w*.112); I=I.crop((c,0,w,int((w-c)*9/16))).resize((1600,900),Image.LANCZOS); W,H=I.size; a=np.asarray(I,float)/255
J=I.resize((W,H)); ImageDraw.floodfill(J,(5,5),(255,0,255),thresh=38); ImageDraw.floodfill(J,(W//2,5),(255,0,255),thresh=38); ImageDraw.floodfill(J,(W-5,5),(255,0,255),thresh=38)
ceu=(np.asarray(J)==[255,0,255]).all(2).astype(float); ceu[int(H*.36):]=0; ceu=bl(ceu[...,None],1.1)
R=np.random.default_rng(4)
def ru(px,py,o=6):
    t=np.zeros((H,W)); s=0
    for i in range(o): t+=np.asarray(Image.fromarray(R.random((int(H/(py/2**i))+3,int(W/(px/2**i))+3)).astype(np.float32)).resize((W,H),Image.BICUBIC))*.52**i; s+=.52**i
    return t/s
y=np.linspace(0,1,H)[:,None]; x=np.linspace(0,1,W)[None]; k=np.clip(y/.34,0,1)[...,None]
s=np.array([.27,.42,.62])*(1-k)+np.array([.98,.80,.56])*k; sol=np.exp(-(((x-.30)/.26)**2+((y-.24)/.20)**2))[...,None]; s=s+sol*np.array([.36,.24,.06])
n=ru(520,150); n2=np.roll(n,(-9,14),(0,1)); n2[:,:14]=n[:,:14]; n2[-9:]=n[-9:]; m=np.clip((n-.50+.05*y)*7,0,1)[...,None]; lu=np.clip((n-n2)*9+.55,0,1)[...,None]
nu=np.array([.62,.50,.58])*(1-lu)+np.array([1.,.90,.74])*lu; s=s+(nu-s)*m*.86
o=a*(1-ceu)+np.clip(s,0,1)*ceu
raio=np.clip(1-np.abs(((x-.30)+(y-.2)*-.55)/.34),0,1)*np.clip(1-y*1.05,0,1); o=o+(raio[...,None]*np.array([.20,.13,.05]))*(1-ceu*.6)
o=o*np.array([1.05,1.0,.94]); g=(o*[.3,.59,.11]).sum(2,keepdims=True); o=g+(o-g)*1.10; o=np.clip(o,0,1); o=o+(o*o*(3-2*o)-o)*.35
b=bl(np.clip(o-.70,0,1),14)*1.1; o=o+b; v=1-.42*np.clip((np.hypot((x-.5)*1.15,(y-.5)*1.1)-.30)/.5,0,1)**1.6; o=o*v[...,None]
Image.fromarray((np.clip(o,0,1)*255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets/ui/carregamento_fundo.jpg'),quality=90)
