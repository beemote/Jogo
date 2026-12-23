# PEÇAS PINTADAS TRAÇO A TRAÇO, em cinza (a cor vem do modelo): tábua, madeira, muro, tijolo, telha, ardósia, laje, rocha, casca, palha, folha…
# Usado por pintado.py na folha peca_c.jpg. Tudo emenda nas bordas e tem média 0,5.
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from pintar_chao import borra,ruido
N=1024
def _yx(): return np.mgrid[0:N,0:N]/N
def _ajusta(c,ct=1.):
    c=np.clip(.5+(c-c.mean())*ct,.10,.97); c=np.clip(c+.5-c.mean(),.08,.98); return np.repeat(c[...,None],3,2)
def _luz(h,k=1.):   # luz de cima e da esquerda sobre o relevo
    gy,gx=np.gradient(borra(h,N/420)); return np.clip((gx*.45+gy*.95)*N/30*k,-.20,.13)
def fiadas(r,linhas,cols,torto=.012,irreg=.25,desl=True):   # fiadas de blocos: distância até a junta, número do bloco e lugar dentro dele
    yy,xx=_yx(); w=ruido(N,7,r)-.5; w2=ruido(N,9,r)-.5; y=(yy+w*torto)%1; x=(xx+w2*torto)%1
    B=(np.arange(linhas)+r.uniform(-irreg,irreg,linhas)*.8)/linhas; B=np.sort(B-B[0]); B=np.append(B,1.); L=np.clip(np.searchsorted(B,y,'right')-1,0,linhas-1); hy=(B[1:]-B[:-1])[L]; v=(y-B[L])/hy
    e=np.zeros((N,N)); I=np.zeros((N,N),int); u=np.zeros((N,N)); lx=np.zeros((N,N))
    for k in range(linhas):
        n=max(1,cols+(int(r.integers(-1,2)) if irreg>.2 and cols>3 else 0)); C=np.sort((np.arange(n)+r.uniform(-irreg,irreg,n)*1.1+(.5 if desl and k%2 else 0))/n); m=L==k; q=(x[m]-C[0])%1; Cc=np.append(C-C[0],1.); j=np.clip(np.searchsorted(Cc,q,'right')-1,0,n-1); la=(Cc[1:]-Cc[:-1])[j]; uu=(q-Cc[j])/la
        I[m]=k*64+j; u[m]=uu; lx[m]=la
    dx=np.minimum(u,1-u)*lx; dy=np.minimum(v,1-v)*hy; k=.012; e=np.where((dx<k)&(dy<k),k-np.hypot(k-dx,k-dy),np.minimum(dx,dy)); return e,I,u,v,L
def _tons(r,I,a): t=r.uniform(-a,a,I.max()+1); return t[I]
def _trincas(c,r,n,forca=.35,compr=8,w=2):
    im=Image.new('L',(N,N),0); d=ImageDraw.Draw(im)
    for _ in range(n):
        x,y=r.random(2)*N; a=r.uniform(0,6.28); q=[(x,y)]
        for _ in range(r.integers(3,compr)): a+=r.uniform(-.9,.9); x+=np.cos(a)*N/60; y+=np.sin(a)*N/60; q.append((x,y))
        for ox in(-N,0,N):
            for oy in(-N,0,N): d.line([(p+ox,s+oy) for p,s in q],fill=255,width=w)
    t=np.asarray(im.filter(ImageFilter.GaussianBlur(.8)))/255.; return c-forca*t*.5+.12*np.roll(t,(-3,-2),(0,1))*(1-t)
def _pinc(r,n,l,w,ang,forca,seg=1.):   # n pinceladas soltas (claro/escuro) numa direção
    im=Image.new('L',(N,N),128); d=ImageDraw.Draw(im,'L'); P=[]
    for _ in range(n):
        x,y=r.random(2)*N; a=ang+r.normal(0,.12*seg); L=r.uniform(.5,1.4)*l; W=r.uniform(.5,1.3)*w; f=int(128+r.uniform(-1,1)*110); ca,sa=np.cos(a),np.sin(a); q=[(x+ca*u-sa*v,y+sa*u+ca*v) for u,v in((-L,0),(-L*.6,W),(L*.5,W*.8),(L,0),(L*.4,-W),(-L*.7,-W*.8))]
        for ox in(-N,0,N):
            for oy in(-N,0,N):
                if -L-9<x+ox<N+L+9 and -L-9<y+oy<N+L+9: d.polygon([(p+ox,s+oy) for p,s in q],fill=f)
    return (borra(np.asarray(im)/255.,1.6)-.5)*2*forca
def blocos(seed,linhas,cols,junta=.006,chanfro=.016,tom=.10,irreg=.25,rel=1.,torto=.016,trinca=40,lasca=.5):
    r=np.random.default_rng(seed); e,I,u,v,L=fiadas(r,linhas,cols,torto,irreg); al=ruido(N,16,r); e=e-junta-chanfro*lasca*np.clip(al-.55,0,1)*1.6
    c=.5+_tons(r,I,tom)+(ruido(N,6,r,5)-.5)*.16+_pinc(r,1500,46*8/linhas,9*8/linhas,.15,.10,3.); s=np.clip(e/chanfro,0,1); s=s*s*(3-2*s); H=_luz(s,rel); c=c+H*1.05; c=c+.05*(H>.11); c=c+.05*(1-v)-.03*v
    c=_trincas(c,r,trinca,.45); j=np.clip(1-e/.004,0,1); c=c*(1-j)+(.20+.06*al)*j; return _ajusta(c,1.)
def tabuas(seed,n,topos,deitada=False,tom=.09,prego=True,rel=1.,junta=True):   # n tábuas lado a lado; o veio corre por elas
    r=np.random.default_rng(seed); e,I,u,v,L=fiadas(r,n,topos,.006,.16); yy,xx=_yx(); al=ruido(N,12,r)
    # veio: linhas compridas que desviam dos nós
    nos=[(r.random(),r.random(),r.uniform(.010,.020)) for _ in range(n)]; w=np.zeros((N,N)); no=np.zeros((N,N))
    for a,b,z in nos:
        dx=xx-a; dx-=np.round(dx); dy=yy-b; dy-=np.round(dy); q=np.hypot(dx*.45,dy)/z; w+=np.exp(-(q/1.6)**2)*np.sign(dy)*z*1.1; no+=np.exp(-(q/.62)**2)
    fase=r.uniform(0,9,I.max()+1)[I]; g=(yy+w)*n*r.uniform(6,9)+fase+(ruido(N,3,r)-.5)*3.2; vv=np.sin(g*6.283); fi=np.sin(g*6.283*2.7+al*5)
    c=.5+_tons(r,I,tom)-.12*np.clip(vv-.45,0,1)/.55-.045*np.clip(fi-.3,0,1)+_pinc(r,1400,95,4.5,0,.13,.35)+(ruido(N,5,r)-.5)*.10; c=c-.22*np.clip(no,0,1)
    e=e-.0015-.006*np.clip(al-.6,0,1); s=np.clip(e/.012,0,1); H=_luz(s,rel); c=c+(H+.05*(H>.11))*(1 if junta else 0)
    if prego:
        lx=np.minimum(u,1-u); 
        for vv_ in(.26,.74):
            hy=1./n; q=np.hypot((lx-.035*topos/2)*1./topos,(v-vv_)*hy)*N; c=np.where(q<6.5,.24,c); c=np.where((q<9.5)&(q>=6.5),c-.07,c); c=np.where((np.hypot((lx-.035*topos/2)*1./topos,(v-vv_)*hy+.0022)*N<2.6),.62,c)
    j=np.clip(1-e/.0035,0,1)*(1 if junta else 0); c=c*(1-j)+.17*j; c=_ajusta(c,1.05); return c if deitada else np.rot90(c).copy()
def telhas(seed,linhas,cols,redonda=.5,tom=.10,sobra=1.):   # telhas em escama: cada fiada cobre a de baixo
    r=np.random.default_rng(seed); yy,xx=_yx(); w=(ruido(N,8,r)-.5)*.010; c=np.zeros((N,N)); T=r.uniform(-tom,tom,(linhas+2,cols)); jt=r.uniform(-.10,.12,(linhas+2,cols)); feito=np.zeros((N,N),bool); g=ruido(N,7,r,5)-.5; P=_pinc(r,1600,30,6,1.57,.10,2.)
    for k in range(-1,linhas+1):   # de cima para baixo: a de cima fica por cima → desenha a de cima primeiro e não repinta
        x=((xx+w)*cols+(.5 if k%2 else 0))%cols; j=x.astype(int)%cols; u=x-np.floor(x); kk=k%linhas; larg=np.abs(u-.5)*2; pe=1.0+.34*(1-redonda*larg**2.6)+jt[kk,j]; v=yy*linhas-k; m=(v>=0)&(v<pe)&~feito
        d=np.minimum((pe-v)/linhas,(1-larg)/2/cols); s=.5+T[kk,j]+g*.18+P+.20*(1-larg**2)*.5-.05
        s=s+.17*np.clip(1-(pe-v)*4.5,0,1)          # beirada de baixo pega luz
        s=s-.30*np.clip(1-v/.42,0,1)**1.5*(1-0)     # sombra da fiada de cima
        s=np.where(d<.0036,.22,s); s=np.where((d>=.0042)&(d<.0085)&(pe-v<.2),s+.08,s); c=np.where(m,s,c); feito|=m
    return _ajusta(np.where(feito,c,.3),1.05)
def facetas(seed,n,forca=.16,estica=1.,trinca=60):   # rocha talhada: planos com quina clara
    r=np.random.default_rng(seed); yy,xx=_yx(); P=r.random((n,2)); D1=np.full((N,N),9.); D2=D1.copy(); I=np.zeros((N,N),int); xx=xx+(ruido(N,9,r)-.5)*.05; yy=yy+(ruido(N,9,r)-.5)*.05
    for k,(a,b) in enumerate(P):
        dx=xx-a; dx-=np.round(dx); dy=yy-b; dy-=np.round(dy); d=np.hypot(dx*estica,dy); m=d<D1; D2=np.where(m,D1,np.minimum(D2,d)); D1=np.where(m,d,D1); I=np.where(m,k,I)
    G=r.normal(0,1,(n,2)); dx=xx-P[I,0]; dx-=np.round(dx); dy=yy-P[I,1]; dy-=np.round(dy); pl=(dx*G[I,0]+dy*G[I,1])*n**.5*.10; e=(D2-D1)*n**.5
    c=.5+_tons(r,I,forca*.75)+pl+_pinc(r,1300,58,15,.8,.13,5.)+(ruido(N,5,r,5)-.5)*.20; H=_luz(np.clip(e/.13,0,1),.55); c=c+H*.55; c=c-.07*np.clip(1-e/.022,0,1); return _ajusta(_trincas(c,r,trinca,.5),1.)
def casca(seed):
    r=np.random.default_rng(seed); yy,xx=_yx(); w=(ruido(N,5,r)-.5)*.09+(ruido(N,14,r)-.5)*.02; x=(xx+w)*13; k=np.floor(x)%13; u=x-np.floor(x); t=r.uniform(-.08,.08,13)[k.astype(int)]; q=(yy*5+r.random(13)[k.astype(int)]*5+(ruido(N,8,r)-.5)*.7)%5; f=q-np.floor(q); s=np.clip(np.minimum(u,1-u)/.26,0,1)*np.clip(np.minimum(f,1-f)/.07,0,1)
    c=.5+t+_luz(s,1.)+(ruido(N,8,r,5)-.5)*.18+_pinc(r,1500,60,6,1.57,.16,.8); c=c-.16*np.clip(1-s/.25,0,1); return _ajusta(c,.85)
def fios(seed,n,l,w,ang,forca,linhas=0,seg=.5,fundo=.10):   # palha, pano, folha: muitas pinceladas numa direção
    r=np.random.default_rng(seed); yy,_=_yx(); c=.5+(ruido(N,5,r,4)-.5)*fundo*2
    for k in range(3): c=c+_pinc(r,n//3,l*(1-.2*k),w*(1-.2*k),ang,forca*(.8+.2*k),seg)
    if linhas: v=(yy*linhas+(ruido(N,10,r)-.5)*.35)%1; c=c-.24*np.clip(1-v/.30,0,1)+.12*np.clip((v-.7)/.3,0,1)
    return _ajusta(c,1.)
def chapa(seed):   # metal batido: amassados com brilho e riscos
    r=np.random.default_rng(seed); c=facetas(seed+1,90,.05,1.,0)[...,0]*.45+.275+_pinc(r,500,70,1.6,.5,.16,6.); return _ajusta(c,1.)
def reboco(seed):
    r=np.random.default_rng(seed); c=.5+(ruido(N,3,r,4)-.5)*.16+_pinc(r,420,80,24,.4,.055,7.); k=ruido(N,5,r,5); m=np.clip((k-.80)/.02,0,1); H=_luz(1-m,.7); return _ajusta(_trincas(c+H-.10*m,r,16,.35,10),1.)
PECA=dict(liso=lambda:fios(1,360,90,22,.5,.05,0,6.,.05),tabua=lambda:tabuas(2,7,1),madeira=lambda:tabuas(3,3,1,True,.0,False,.35,False),reboco=lambda:reboco(4),muro=lambda:blocos(5,8,6,.005,.018,.11,.30,1.1,.03),rocha=lambda:facetas(6,46),
 telha=lambda:telhas(7,9,11,.55),palha=lambda:fios(8,9000,60,3.6,1.57,.20,5,.5),casca=lambda:casca(9),metal=lambda:chapa(10),pano=lambda:fios(11,900,80,12,1.4,.07,0,1.,.07),couro=lambda:fios(12,900,34,14,.6,.09,0,6.,.09),
 tijolo=lambda:blocos(13,14,7,.0045,.009,.12,.06,.75,.008,24,.35),ardosia=lambda:telhas(14,8,9,.06,.10),laje=lambda:blocos(15,4,4,.004,.012,.07,.10,.9,.008,26,.5),folha=lambda:fios(16,3000,26,10,.8,.20,0,8.,.12))
if __name__=='__main__':
    import sys
    for k in (sys.argv[2:] or PECA): Image.fromarray((PECA[k]()*255).astype(np.uint8)).save(f'{sys.argv[1]}/{k}.png'); print(k)
