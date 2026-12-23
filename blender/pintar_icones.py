# ÍCONES PINTADOS: os desenhos pequenos do jogo original (32×32) viram pintura lisa de 128×128, com contorno, volume e luz de cima.
# python pintar_icones.py [parte total]  · só mexe em figuras de até 40 px (rodar de novo não estraga as prontas)
import glob,os,sys,numpy as np
from PIL import Image,ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets')
def epx(a):   # dobra o tamanho seguindo as diagonais (Scale2x), comparando cores parecidas
    p=np.pad(a,((1,1),(1,1),(0,0)),'edge'); A=p[:-2,1:-1]; B=p[1:-1,2:]; C=p[1:-1,:-2]; D=p[2:,1:-1]
    q=lambda x,y: (np.abs(x-y)*np.array([.35,.5,.2,1.])).sum(2)<.085
    o=np.repeat(np.repeat(a,2,0),2,1); ca,ab,bd,dc=q(C,A),q(A,B),q(B,D),q(D,C)
    def poe(y,x,m,v): t=o[y::2,x::2]; t[m]=(t*.0+v)[m]
    poe(0,0,ca&~dc&~ab,A); poe(0,1,ab&~ca&~bd,B); poe(1,0,dc&~bd&~ca,C); poe(1,1,bd&~ab&~dc,D); return o
def bl(a,r):   # desfoque suave (gaussiano, borda repetida)
    q=max(1,int(r*3)); k=np.exp(-(np.arange(-q,q+1)/r)**2/2); k/=k.sum()
    for ax in(0,1):
        p=np.pad(a,[(q,q) if x==ax else (0,0) for x in range(3)],'edge'); a=sum(w*np.take(p,range(i,i+a.shape[ax]),ax) for i,w in enumerate(k))
    return a
def pinta(im,lado=128):
    a=np.asarray(im.convert('RGBA'),np.float64)/255; a[...,:3]*=a[...,3:]; h,w=a.shape[:2]; n=3
    P=4; a=np.pad(a,((P,P),(P,P),(0,0))) if a[:,[0,-1],3].mean()<.6 or a[[0,-1],:,3].mean()<.6 else np.pad(a,((P,P),(P,P),(0,0)),'edge')
    for _ in range(n): a=epx(a)
    k=2**n; b=bl(a,k*.42); m=bl(b,k*.55); b=np.clip(b+(b-m)*1.5,0,1)   # alisa a escada e devolve o corte
    al=b[...,3]; al=np.clip((al-.5)*2.4+.5,0,1); c=b[...,:3]/np.maximum(b[...,3:],.05)
    # volume: luz de cima à esquerda pelo claro-escuro e pela silhueta
    l=(c*np.array([.3,.59,.11])).sum(2)*al; g=bl(l[...,None],k*.32)[...,0]; gy,gx=np.gradient(g); lu=np.clip(-(gx*.5+gy)*k*.30,-.10,.13)
    s=bl(al[...,None],k*.9)[...,0]; sy,sx=np.gradient(s); lu=lu+np.clip((sx*.5+sy)*k*.55,-.16,.18)*(al>.5)*(al[[0,-1]].mean()<.6)
    r=np.random.default_rng(5); ru=np.asarray(Image.fromarray((r.random((h+2*P,w+2*P))).astype(np.float32)).resize((a.shape[1],a.shape[0]),Image.BICUBIC))-.5
    c=c*(1+ru[...,None]*.07)+lu[...,None]*np.where(lu[...,None]>0,np.array([1.,.94,.78]),np.array([.9,.95,.8])); q=(c*np.array([.3,.59,.11])).sum(2,keepdims=True); c=np.clip(q+(c-q)*1.06,0,1)
    o=np.dstack([c,al])[P*k:-P*k,P*k:-P*k]; I=Image.fromarray((np.clip(o,0,1)*255).astype(np.uint8),'RGBA'); e=lado/max(h,w); return I.resize((round(w*e),round(h*e)),Image.LANCZOS)
if __name__=='__main__':
    L=sorted(sum([glob.glob(f'{R}/{d}/**/*.png',recursive=True) for d in('icons','items','icones_v3')],[])+glob.glob(f'{R}/ui/UI_ICONE_*.png')); p,t=(int(v) for v in (sys.argv[1:3] or (0,1))); n=0
    for f in L[p::t]:
        im=Image.open(f)
        if max(im.size)>40 or min(im.size)<14: continue
        pinta(im).save(f,optimize=True); n+=1
    print(n)
