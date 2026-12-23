# TEXTURAS REALISTAS (tudo sem emenda): tecidos, couro, metais e malha de aço feitos por conta; pele, cabelo e olhos vêm dos dados CC0 do MakeHuman.
import numpy as np,os,sys,math
from PIL import Image,ImageFilter
AR=os.environ.get('AR','/home/user/ferramentas/real/npm/ara3d-data/package/assets')+'/textures/'; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../assets/real/'); N=1024; R=np.random.default_rng(7)
def ruido(b,n=N,g=0,ex=1.0,ey=1.0):   # nuvem sem emenda: ruído filtrado na frequência b
    f=np.fft.fft2(R.standard_normal((n,n))); fy=np.fft.fftfreq(n)[:,None]*n*ey; fx=np.fft.fftfreq(n)[None]*n*ex; r=np.hypot(fx,fy); h=np.exp(-((r-b)/(b*.45+1))**2) if g==0 else 1/np.maximum(r,1)**g*(r<b); x=np.real(np.fft.ifft2(f*h)); x-=x.mean(); return x/x.std()
def fr(): return ruido(400,g=1.3)
def suav(x,s): f=np.fft.fft2(x); q=np.fft.fftfreq(N); return np.real(np.fft.ifft2(f*np.exp(-2*(math.pi*s)**2*(q[:,None]**2+q[None]**2))))
def salva(n,alb,alt,forca,rug,met=None):   # alb 0–1 (cinza ou cor), alt altura em pixels, rug aspereza
    alb=np.clip(alb,0,1); alb=np.repeat(alb[...,None],3,2) if alb.ndim==2 else alb; Image.fromarray((alb*255).astype(np.uint8)).save(O+f'mat/{n}_c.jpg',quality=88)
    gx=(np.roll(alt,-1,1)-np.roll(alt,1,1))*forca; gy=(np.roll(alt,-1,0)-np.roll(alt,1,0))*forca; z=np.ones_like(gx); l=np.sqrt(gx**2+gy**2+1); nn=np.stack([-gx/l,gy/l,z/l],-1); Image.fromarray(((nn*.5+.5)*255).astype(np.uint8)).save(O+f'mat/{n}_n.jpg',quality=92)
    ao=np.clip(1-(suav(alt,6)-alt)*.12,0.35,1); m=np.zeros_like(ao) if met is None else met; Image.fromarray((np.clip(np.stack([ao,np.clip(rug,0.03,1),m],-1),0,1)*255).astype(np.uint8)).save(O+f'mat/{n}_r.jpg',quality=88)
y,x=np.mgrid[0:N,0:N]; tau=2*math.pi
def trama(k,var=.35):   # fios que passam por cima e por baixo
    wx=x+ruido(9)*1.1; wy=y+ruido(9)*1.1; u=wx*k/N; v=wy*k/N; iu=np.floor(u).astype(int); iv=np.floor(v).astype(int); par=((iu+iv)%2)==0; fu=np.abs((u%1)-.5)*2; fv=np.abs((v%1)-.5)*2; a=np.sqrt(np.clip(1-fu**2,0,1))*(.65+.35*np.cos((v%1-.5)*math.pi)); b=np.sqrt(np.clip(1-fv**2,0,1))*(.65+.35*np.cos((u%1-.5)*math.pi)); h=np.where(par,a,b); gu=R.random(k*2)[iu%k]; gv=R.random(k*2)[iv%k]; return h,np.where(par,gu,gv)
def tecidos():
    h,g=trama(128); d=ruido(5,g=1.6); salva('linho',.62+.16*h+.14*(g-.5)+.05*d+.03*fr(),h*2.2+.3*ruido(200)+2.5*suav(d,8),.55,.86-.05*h)
    h,g=trama(88); p=ruido(150,ey=2.5); salva('la',.55+.13*h+.12*(g-.5)+.07*p+.05*ruido(6,g=1.6),h*2.6+1.0*p,.5,.95+0*h)
    s=np.sin(tau*(x+y)*96/N)*.5+.5; salva('seda',.72+.05*s+.05*ruido(4,g=1.6),s*.6+3*ruido(5,g=2),.35,.42+.08*s)
def couro():
    P=R.random((900,2))*N; d1=np.full((N,N),1e9); d2=d1.copy()
    for px,py in P:
        r=70; ys=(np.arange(int(py)-r,int(py)+r))%N; xs=(np.arange(int(px)-r,int(px)+r))%N; yy,xx=np.mgrid[-r:r,-r:r]; q=np.hypot(xx,yy); a=d1[np.ix_(ys,xs)]; b=d2[np.ix_(ys,xs)]; d2[np.ix_(ys,xs)]=np.where(q<a,a,np.minimum(b,q)); d1[np.ix_(ys,xs)]=np.minimum(a,q)
    e=np.clip((d2-d1)/9,0,1); c=ruido(3,g=1.5); w=np.clip(ruido(14,g=1.4),-2,2); salva('couro',.52+.13*e+.10*c+.05*w+.03*fr(),e*2.4+.4*ruido(160)+2*suav(w,3),.5,.58-.10*e+.07*c)
def metais():
    b=ruido(300,ex=.04); a=ruido(6,g=1.5); risco=np.zeros((N,N))
    for _ in range(420):
        px,py,an,L=R.random()*N,R.random()*N,R.normal(0,.7),R.random()*160+20; t=np.arange(int(L)); risco[(py+np.sin(an)*t).astype(int)%N,(px+np.cos(an)*t).astype(int)%N]=R.random()
    risco=suav(risco,.8)*3; am=suav(ruido(7),6)*3; salva('aco',.74+.05*a+.04*b-.12*np.clip(ruido(12,g=1.4)-1,0,1)-.1*risco,am*.22-.7*risco+.12*b,.45,.34+.09*a+.05*b+.15*risco,np.ones((N,N)))
    salva('ouro',.86+.05*a-.1*np.clip(ruido(18,g=1.4)-.9,0,1),am*.2+.2*ruido(60),.4,.26+.08*a,np.ones((N,N)))
    k=40; h=np.zeros((N,N))
    for ox,oy in((0,0),(.5,.5)): u=((x*k/N+ox)%1-.5)*2; v=((y*k/N+oy)%1-.5)*2; r=np.hypot(u,v*1.05); a_=np.clip(1-((r-.82)/.24)**2,0,1); h=np.maximum(h,np.sqrt(a_)*(.75+.25*np.sign(u)*u))
    salva('malha',.10+.62*h+.05*fr(),h*4.5,.6,.40+.1*(1-h),np.clip(h*1.6,0,1))
def madeira_pelo():
    g=ruido(60,ex=.05); n_=ruido(5,g=1.6); v=np.sin((x/N*9+.28*suav(n_,10))*tau+.6*g); f=ruido(260,ex=.03); salva('cabo',.50+.10*v*.6+.09*g+.07*f,1.2*g+.8*f,.45,.66+.08*g)
    p=ruido(130,ey=.10)+.6*ruido(260,ey=.12)+.5*ruido(30,ey=.3); salva('pelo',.52+.13*p+.06*n_,p*2.0,.5,.88+0*p); z=ruido(24,ex=.6); 
    u=np.minimum(np.abs(((x+(y//32%2)*16)%32)/16-1),1); vv=(y%32)/32; h=np.clip(1-u**2-(vv-.35)**2*1.2,0,1); salva('escama',.5+.28*h+.06*n_,h*5,.5,.45+.15*(1-h))
def pele():
    for i in('young','middleage','old'):
        for r in('caucasian','african','asian'):
            for g in('male','female'):
                if i=='middleage' and r!='caucasian': continue
                im=Image.open(AR+f'skin_{i}_{r}_{g}_bare.jpg').convert('RGB'); n=f'{i}_{r}_{g}'; im.resize((1024,1024),Image.LANCZOS).save(O+f'pele/{n}.jpg',quality=88)
                if r=='caucasian':
                    a=np.asarray(im.resize((1024,1024),Image.LANCZOS).convert('L'),float); b=np.asarray(Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)),float); h=np.clip(a-b,-14,14)*.16+.5*ruido(330); gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.4; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.4; l=np.sqrt(gx**2+gy**2+1); Image.fromarray(((np.stack([-gx/l,gy/l,1/l],-1)*.5+.5)*255).astype(np.uint8)).save(O+f'pele/{n}_n.jpg',quality=88)
def resto():
    import glob
    def png(e,s,t): Image.open(e).convert('RGBA').resize((t,t),Image.LANCZOS).save(s,'WEBP',quality=88,alpha_quality=90)
    for n in('short01','short02','short03','short04','long01','bob01','bob02','braid01','ponytail01','afro01','rehmanpolanski_hair_bun_brown'): png(AR+f'hair_{n}_dye.png',O+f'cabelo/{n}.webp',1024)
    for n in range(1,13): png(AR+f'eyebrows_eyebrow{n:03d}.png',O+f'cabelo/eyebrow{n:03d}.webp',256)
    for n in(1,2,3): png(AR+f'eyelashes_eyelashes{n:02d}.png',O+f'cabelo/eyelashes{n:02d}.webp',256)
    for n in('brown','blue','green','grey','lightblue','darkbrown','ice'): png(AR+f'eyes_{n}.png',O+f'pele/olho_{n}.webp',512)
    png(AR+'teeth_teeth_base.png',O+'pele/dentes.webp',512)
    for n in('shoes01','shoes04'): Image.open(AR+f'outfit_{n}.jpg').convert('RGB').save(O+f'mat/{n}_c.jpg',quality=88); Image.open(AR+f'outfit_{n}_normal.jpg').convert('RGB').save(O+f'mat/{n}_n.jpg',quality=90)
def fios():   # mecha de barba/pelo solto
    from PIL import ImageDraw
    im=Image.new('RGBA',(512,1024),(90,90,90,0)); d=ImageDraw.Draw(im); q=np.random.default_rng(3)
    for i in range(190):
        x0=256+q.normal(0,105); x1=256+(x0-256)*.55+q.normal(0,60); L=q.uniform(.55,1)*1000; c=int(q.uniform(95,205)); am=q.uniform(-26,26); P=[(x0+(x1-x0)*t+am*math.sin(t*5+i),t*L) for t in np.linspace(0,1,26)]
        for j,(a,b) in enumerate(zip(P,P[1:])): d.line([a,b],fill=(c,c,c,255),width=max(1,int(8*(1-j/26))))
    im.resize((256,512),Image.LANCZOS).save(O+'cabelo/fios.webp',quality=90)
if __name__=='__main__':
    for f in(sys.argv[1:] or['tecidos','couro','metais','madeira_pelo','pele','resto','fios']): globals()[f]()
