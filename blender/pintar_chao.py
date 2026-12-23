# CHÃO PINTADO TRAÇO A TRAÇO (sem foto por cima): lajes irregulares com chanfro e trinca, relva em tufos, terra batida com pedrinhas.
# Usado por pintado.py nos quadros de grama, floresta, terra, calçamento e laje. Tudo emenda nas bordas.
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
def cor(h): return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
def borra(a,r):   # desfoque que emenda nas bordas
    q=int(r*3)+2; b=np.pad(np.clip(a,0,1),q,'wrap'); im=Image.fromarray((b*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)); return (np.asarray(im)/255.)[q:-q,q:-q]
def ruido(N,f,r,oit=4):   # nuvem suave que emenda
    o=np.zeros((N,N)); a=1.; t=0
    for k in range(oit):
        q=f*2**k; g=r.random((q,q)); g=np.pad(g,((2,2),(2,2)),'wrap'); im=Image.fromarray(g.astype(np.float32)).resize(((q+4)*N//q,)*2,Image.BICUBIC); c=2*N//q; o+=a*np.asarray(im)[c:c+N,c:c+N]; t+=a; a*=.55
    o/=t; return (o-o.min())/(o.max()-o.min())
def lajes(N,n,seed,pal,junta,rel=1.,mato=.35,verde='#76803a'):
    r=np.random.default_rng(seed); P=np.array([((i+.5+r.uniform(-.40,.40)+(j%2)*.35)/n,(j+.5+r.uniform(-.36,.36))/n) for j in range(n) for i in range(n)])%1
    yy,xx=np.mgrid[0:N,0:N]/N; w=.045/n*8; xx=xx+(ruido(N,10,r)-.5)*w*.9; yy=yy+(ruido(N,10,r)-.5)*w*.9
    D1=np.full((N,N),9.); D2=D1.copy(); I=np.zeros((N,N),int); I2=I.copy(); 
    for k,(px,py) in enumerate(P):
        dx=xx-px; dx-=np.round(dx); dy=yy-py; dy-=np.round(dy); d=np.maximum(np.abs(dx)*.75+np.abs(dy)*.35,np.hypot(dx,dy)*.9)
        m=d<D1; D2=np.where(m,D1,np.minimum(D2,d)); I2=np.where(m,I,I2); D1=np.where(m,d,D1); I=np.where(m,k,I)
    e=(D2-D1)*n; al=ruido(N,6,r); e=e-(.004+.045*al*al)   # distância até a junta
    B=[cor(x) for x in pal]; t=np.array([B[r.integers(len(B))]*r.uniform(.90,1.08) for _ in P]); c=t[I]; gr=ruido(N,5,r,5)[...,None]; c=c*(.90+.20*gr)
    # pinceladas largas atravessando cada laje
    an=r.uniform(0,6.28,len(P)); u=(xx*np.cos(an[I])+yy*np.sin(an[I]))*n*5+ruido(N,8,r)*2.2; c=c*(1+.045*np.sign(np.sin(u))*np.clip(np.abs(np.sin(u))*3,0,1))[...,None]
    s=np.clip(e/.10,0,1); gy,gx=np.gradient(borra(s,N/400)); L=(gx*.55+gy*.85)*N/22*rel
    c=c*(1+np.clip(L,-.24,.22))[...,None]; c=np.where((L>.13)[...,None],c*.78+cor('#fff0cc')*.22*np.clip(c.mean()*1.35,0,1),c)
    # trincas
    im=Image.new('L',(N,N),0); d=ImageDraw.Draw(im)
    for _ in range(n*n//3):
        x,y=r.random(2)*N; a=r.uniform(0,6.28); q=[(x,y)]
        for _ in range(r.integers(4,9)): a+=r.uniform(-.8,.8); x+=np.cos(a)*N/70; y+=np.sin(a)*N/70; q.append((x,y))
        for ox in(-N,0,N):
            for oy in(-N,0,N): d.line([(a_+ox,b_+oy) for a_,b_ in q],fill=170,width=max(2,N//420))
    t_=np.asarray(im.filter(ImageFilter.GaussianBlur(.7)))/255.; c=c*(1-.42*t_)[...,None]
    j=np.clip(1-e/.035,0,1)[...,None]; mj=(ruido(N,5,r)>1-mato)[...,None]; jc=np.where(mj,cor(verde)*(.75+.5*gr),cor(junta)*(.85+.3*gr)); return np.clip(c*(1-j)+jc*j,0,1)
def fundo(N,seed,A,Bc,Cc):   # base em três tons com beirada de pincel
    r=np.random.default_rng(seed); a=ruido(N,4,r); b=ruido(N,9,r); k=np.round((a*.65+b*.35)*7+(ruido(N,40,r,2)-.5)*1.1)/7; k=borra(k,N/700)[...,None]
    return np.where(k<.5,cor(A)*(1-k*2)+cor(Bc)*k*2,cor(Bc)*(2-k*2)+cor(Cc)*(k*2-1)),r
def relva(N,seed,A,Bc,Cc,ponta,n=5200,seco=None,folhas=0):
    c,r=fundo(N,seed,A,Bc,Cc); im=Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)); d=ImageDraw.Draw(im); den=ruido(N,6,r); arr=c
    def pol(q,co):
        X=[p[0] for p in q]; Y=[p[1] for p in q]
        for ox in((0,) if min(X)>0 and max(X)<N else(-N,0,N)):
            for oy in((0,) if min(Y)>0 and max(Y)<N else(-N,0,N)): d.polygon([(x+ox,y+oy) for x,y in q],fill=co)
    T=[]
    for _ in range(n//7):
        x,y=r.random(2)*N
        if den[int(y),int(x)]<r.uniform(.25,.72): continue
        T.append((y,x))
    T.sort()
    for y,x in T:   # um tufo: folhas em leque, escuras atrás e claras na frente
        k=r.uniform(.7,1.35)*N/1024; b=arr[int(y),int(x)]; sec=seco and r.random()<.10
        for i in range(r.integers(5,10)):
            a=-np.pi/2+r.uniform(-1.15,1.15); l=r.uniform(20,46)*k; w=r.uniform(2.6,5.2)*k; cu=r.uniform(-.5,.5)*l; f=r.uniform(.72,1.32); q=b*f*(1-.25)+cor(seco if sec else ponta)*.25*f; x0=x+r.uniform(-9,9)*k; y0=y+r.uniform(-3,3)*k
            m=(x0+np.cos(a)*l*.55+cu*.15,y0+np.sin(a)*l*.55); e=(x0+np.cos(a)*l+cu*.4,y0+np.sin(a)*l); px,py=-np.sin(a)*w,np.cos(a)*w; pol([(x0-px*.6,y0-py*.6),(m[0]-px,m[1]-py),e,(m[0]+px,m[1]+py),(x0+px*.6,y0+py*.6)],tuple(int(v) for v in np.clip(q*255,0,255)))
    for _ in range(folhas):
        x,y=r.random(2)*N; a=r.uniform(0,6.28); l=r.uniform(9,17)*N/1024; q=cor(['#a06a34','#b98a3c','#7d4f2c'][r.integers(3)])*r.uniform(.7,1.1); w=l*.38; ca,sa=np.cos(a),np.sin(a); pol([(x+ca*u-sa*v,y+sa*u+ca*v) for u,v in((-l,0),(-l*.2,w),(l,0),(-l*.2,-w))],tuple(int(v) for v in q*255))
    return np.asarray(im)/255.
def terra(N,seed,A,Bc,Cc,pedra,n=150,cap='#8b8a3e'):
    c,r=fundo(N,seed,A,Bc,Cc); im=Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)); d=ImageDraw.Draw(im,'RGBA'); den=ruido(N,5,r)
    def el(q,co):
        for ox in(-N,0,N):
            for oy in(-N,0,N): d.polygon([(x+ox,y+oy) for x,y in q],fill=co)
    for _ in range(360):   # riscos largos de pincel
        x,y=r.random(2)*N; l=r.uniform(24,80)*N/1024; w=l*r.uniform(.10,.2); a=r.uniform(-.5,.5); f=r.choice([(255,232,180),(60,34,20)]); el([(x+np.cos(a)*u-np.sin(a)*v,y+np.sin(a)*u+np.cos(a)*v) for u,v in((-l,0),(-l*.3,w),(l*.6,w*.7),(l,0),(l*.2,-w),(-l*.6,-w*.6))],(*[int(v) for v in f],20))
    for _ in range(n):
        x,y=r.random(2)*N
        if den[int(y),int(x)]<.45: continue
        s=r.uniform(6,19)*N/1024*(1 if r.random()<.75 else 1.7); k=r.integers(5,8); A_=np.sort(r.uniform(0,6.28,k)); R_=r.uniform(.75,1.1,k); q=[(x+np.cos(t)*s*z*1.15,y+np.sin(t)*s*z*.85) for t,z in zip(A_,R_)]; b=cor(pedra)*r.uniform(.8,1.12)
        el([(u+s*.28,v+s*.38) for u,v in q],(40,24,30,95)); el(q,tuple(int(v) for v in np.clip(b*.80*255,0,255))); el([(x-s*.10+(u-x)*.78,y-s*.16+(v-y)*.72) for u,v in q],tuple(int(v) for v in np.clip(b*1.10*255,0,255)))
    return np.asarray(im)/255.
