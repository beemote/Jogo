# FOLHAS PINTADAS DOS EFEITOS (tudo desenhado por conta, nada baixado): corte, impacto, raio, respingo, círculos mágicos, rachaduras e partículas.
# Canais: R = calor (o que brilha) · G = luz/relevo · B = miúdo · A = quanto tampa.   Uso: python blender/vfx/pintar.py [pasta] [nomes…]
import sys,os,math
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
rg=np.random.default_rng(7); TAU=2*math.pi
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def ruido(h,w,cx,cy,seed,perx=False,pery=False):   # ruído macio 0..1 (cx×cy células)
    r=np.random.default_rng(seed); g=r.random((cy+1,cx+1)); 
    if perx: g[:,-1]=g[:,0]
    if pery: g[-1]=g[0]
    y=np.linspace(0,cy,h,endpoint=False); x=np.linspace(0,cx,w,endpoint=False); yi=y.astype(int); xi=x.astype(int); fy=y-yi; fx=x-xi; fy=(fy*fy*(3-2*fy))[:,None]; fx=(fx*fx*(3-2*fx))[None]
    return (g[yi][:,xi]*(1-fx)+g[yi][:,xi+1]*fx)*(1-fy)+(g[yi+1][:,xi]*(1-fx)+g[yi+1][:,xi+1]*fx)*fy
def fbm(h,w,cx,cy,seed,n=5,**k): return sum(ruido(h,w,min(cx<<i,w//2),min(cy<<i,h//2),seed+i*13,**k)*.5**i for i in range(n))/sum(.5**i for i in range(n))
def grade(n): a=np.linspace(-1,1,n,endpoint=False)+1/n; return np.meshgrid(a,a)
def salva(ch,nome,p): im=np.stack([np.broadcast_to(c,ch[3].shape) for c in ch],-1); Image.fromarray((np.clip(im,0,1)*255+.5).astype(np.uint8),"RGBA").save(f"{p}/{nome}.png"); print(nome,im.shape,flush=True)
def borra(a,r): return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float)/255

def corte(p):   # tira do rastro: x = ao longo do arco (1 = ponta da lâmina), y = de dentro (0) para o fio (1). 4 jeitos empilhados
    H,W=256,1024; o=[]
    for v in range(4):
        x=np.linspace(0,1,W)[None]; y=np.linspace(0,1,H)[:,None]; q=[[14,70],[9,110],[22,46],[6,150]][v]
        f1=fbm(H,W,5,q[0],10+v,5); f2=ruido(H,W,14,q[1],50+v); fio=.86-.06*(1-x); lam=np.exp(-((y-fio)/(.012+.034*x))**2)*ss(0,.30,x)
        corpo=ss(0,.80,y)*ss(1.0,.88,y); fi=ss(.42,.74,f1*.62+f2*.38+.16*y); rasga=ss(.0,.45,x-(1-y)*.45+(f2-.5)*.5)
        m=corpo*fi*rasga*(.35+.65*x)
        veu=ss(.10,.86,y)**1.5*ss(.99,.88,y)*ss(.05,.85,x)*.85; h=np.clip(m*.62+lam*1.1+veu*.42,0,1); o.append([h,fi,f2*np.ones_like(h),np.clip(m*1.1+lam+veu,0,1)*ss(0,.05,1-x+.03)])
    salva([np.concatenate([q[c] for q in o],0) for c in range(4)],"corte",p)
def impacto(p):   # estalo de golpe: pontas afiadas que abrem e somem, 4×4 quadros
    n=256; X,Y=grade(n); r=np.hypot(X,Y); a=np.arctan2(Y,X); T=np.zeros((4,n*4,n*4)); r0=np.random.default_rng(3); L=[(r0.uniform(0,TAU),r0.uniform(.55,1.0),r0.uniform(.022,.055),r0.uniform(0,.12)) for _ in range(17)]+[(math.pi*.06,1.05,.04,0),(math.pi*1.06,1.05,.04,0)]
    for k in range(16):
        t=k/15; ab=1-(1-t)**3.2; m=np.zeros((n,n)); hot=np.zeros((n,n))
        for (g,c,l,w) in L:
            d=np.angle(np.exp(1j*(a-g))); u=r*np.cos(d); s=np.abs(r*np.sin(d)); fim=c*.93*np.clip(ab*1.12-w,0,1); ini=fim*np.clip(t*1.35-.12,0,1)**1.3; z=np.clip((u-ini)/max(fim-ini,1e-3),0,1); lg=l*np.sin(np.pi*z**.62)*(1-t)**.55+1e-4; f=ss(1.0,.45,s/lg)*(u>ini)*(u<fim)*(np.abs(d)<1.4); m=np.maximum(m,f); hot=np.maximum(hot,f*(.75+.25*ss(1,.2,s/lg)))
        nu=np.exp(-(r/(.10+.24*ab))**2*2.2)*(1-t)**2.2*1.5; an=np.exp(-((r-(.18+.62*ab))/(.028*(1-t)+.006))**2)*(1-t)**1.4*.85; m=np.clip(m*(1-t**3)+nu+an,0,1); hot=np.clip(hot*(1-t**2)+nu+an*.8,0,1); y,x=divmod(k,4); sl=np.s_[y*n:(y+1)*n,x*n:(x+1)*n]; T[0][sl]=hot; T[1][sl]=1; T[2][sl]=an; T[3][sl]=m*ss(1.0,.93,r)
    salva(T,"impacto",p)
def raio(p):   # relâmpago em pé, 4×2 quadros de 256×512: miolo fino, galhos e claridade em volta
    W,H=256,512; T=np.zeros((4,H*2,W*4)); r=np.random.default_rng(21)
    def quebra(a,b,amp,n):
        q=[np.array(a,float),np.array(b,float)]
        for i in range(n):
            o=[q[0]]
            for u,v in zip(q,q[1:]): d=v-u; m=(u+v)/2+np.array([-d[1],d[0]])/max(np.hypot(*d),1)*r.normal()*amp*np.hypot(*d); o+=[m,v]
            q=o
        return q
    for k in range(8):
        S=2; im=[Image.new("L",(W*S,H*S)) for _ in range(2)]; D=[ImageDraw.Draw(i) for i in im]; tr=quebra((W*S*.5+r.normal()*30,-6),(W*S*.5,H*S*.965),.17,6)
        for i,(u,v) in enumerate(zip(tr,tr[1:])): D[0].line([*u,*v],fill=255,width=7); D[1].line([*u,*v],fill=255,width=4)
        for _ in range(7):
            i=r.integers(4,len(tr)-10); a=tr[i]; l=r.uniform(50,190)*(1-i/len(tr)*.5); g=math.pi/2+r.choice([-1,1])*r.uniform(.35,1.0); g2=quebra(a,(a[0]+math.cos(g)*l,a[1]+math.sin(g)*l),.2,4)
            for j,(u,v) in enumerate(zip(g2,g2[1:])): D[0].line([*u,*v],fill=int(230*(1-j/len(g2)*.7)),width=4 if j<6 else 2)
        a=np.asarray(im[0].resize((W,H),Image.LANCZOS)).astype(float)/255; c=np.asarray(im[1].resize((W,H),Image.LANCZOS)).astype(float)/255; gl=borra(a,3)*1.1+borra(a,9)*1.5+borra(a,24)*1.2; bx=ss(0,.16,np.minimum(np.linspace(0,1,W),np.linspace(1,0,W)))[None]; e=[1,.95,1,.85,.95,.7,.55,.35][k]; y,x=divmod(k,4); sl=np.s_[y*H:(y+1)*H,x*W:(x+1)*W]; T[0][sl]=np.clip(a*.75+c+gl*.42,0,1)*bx*e; T[1][sl]=1; T[2][sl]=c; T[3][sl]=np.clip(a+gl*.6,0,1)*bx*e
    salva(T,"raio",p)
def respingo(p):   # líquido (água, sangue, veneno): gotas que se juntam e caem, com brilho molhado. 8×4 quadros
    n=256; X,Y=grade(n); r=np.random.default_rng(12); T=np.zeros((4,n*4,n*8)); N=230; g=r.normal(-math.pi/2,.62,N); v=r.gamma(3.2,.20,N)*1.55; vx=np.cos(g)*v; vy=np.sin(g)*v; s0=r.uniform(.022,.075,N)*(1.25-.35*np.clip(v,0,1.6)); at=r.uniform(0,.13,N)
    for k in range(32):
        t=k/31*1.15; F=np.zeros((n,n))
        for i in range(N):
            tt=t-at[i]
            if tt<=0: continue
            x=vx[i]*tt*(1-.22*tt); y=.42+vy[i]*tt+1.75*tt*tt; e=s0[i]*(1-ss(.45,1.15,np.array(tt))*.85)*ss(0,.08,np.array(tt)); 
            if y>.80 or e<.004: continue
            dx=vx[i]; dy=vy[i]+3.5*tt; l=math.hypot(dx,dy); ux,uy=dx/l,dy/l; a=(X-x)*ux+(Y-y)*uy; b=-(X-x)*uy+(Y-y)*ux; al=1+min(l*.8,2.3); F+=np.exp(-((a/al)**2+b**2)/(e*e)*1.6)
        c=ss(.42,.62,F); h=np.clip(F,0,1.8)**.5; gy,gx=np.gradient(borra(h/1.35,1.2)*1.35); nz=1/np.sqrt((gx*26)**2+(gy*26)**2+1); lx=(-gx*26*-.45+-gy*26*-.8+.45)*nz; esp=np.clip(lx,0,1)**9; y0,x0=divmod(k,8); sl=np.s_[y0*n:(y0+1)*n,x0*n:(x0+1)*n]; T[0][sl]=esp*c; T[1][sl]=np.clip(.32+.68*lx,0,1); T[2][sl]=(1-nz)*c; T[3][sl]=c*ss(1,.92,np.maximum(abs(X),abs(Y)))
    salva(T,"respingo",p)
def circulo(p):   # quatro círculos: arcano, sagrado, natureza, sombra. R = traço aceso · B = brilho em volta · A = tampa
    n=1024; K=2; T=np.zeros((4,n*2,n*2)); c=n*K/2
    def pol(a,r): return (c+math.cos(a)*r*c,c+math.sin(a)*r*c)
    for v in range(4):
        im=Image.new("L",(n*K,n*K)); D=ImageDraw.Draw(im); r=np.random.default_rng(80+v)
        def an(R,w,f=255): D.ellipse([c-R*c-w,c-R*c-w,c+R*c+w,c+R*c+w],outline=f,width=int(2*w))
        def li(pts,w,f=255,fe=True): D.line(pts+([pts[0],pts[1]] if fe else []),fill=f,width=int(w),joint="curve")
        def glifo(a,R,h,seed):   # letra inventada: riscos num quadro 3×4
            q=np.random.default_rng(seed); u=np.array([-math.sin(a),math.cos(a)]); w=np.array([math.cos(a),math.sin(a)]); o=np.array(pol(a,R)); P=[(i,j) for i in(-1,0,1) for j in(-1.5,-.5,.5,1.5)]; b=q.integers(0,4)
            tr=[((-1,-1.5),(-1,1.5)),((0,-1.5),(0,1.5)),((1,-1.5),(1,1.5)),((-1,1.5),(1,1.5))][b],; ex=[]
            for _ in range(q.integers(2,4)): a1=P[q.integers(12)]; b1=P[q.integers(12)]; ex.append((a1,b1))
            for s,e in list(tr)+ex: A=o+(u*s[0]*.75+w*s[1])*h*c; B=o+(u*e[0]*.75+w*e[1])*h*c; D.line([*A,*B],fill=235,width=6)
        an(.955,4); an(.935,1.6,150); 
        if v==0:   # arcano: estrela de sete pontas e luas
            an(.79,2.4); an(.77,1,140); [glifo(TAU*i/36,.865,.021,i) for i in range(36)]; P=[pol(TAU*i/7-math.pi/2,.77) for i in range(7)]; li([P[i*3%7] for i in range(7)],7); li([P[i*2%7] for i in range(7)],3,150); an(.34,3); an(.32,1,140); an(.13,3)
            for i in range(7): x,y=pol(TAU*i/7-math.pi/2,.77); D.ellipse([x-46,y-46,x+46,y+46],fill=0); D.ellipse([x-44,y-44,x+44,y+44],outline=255,width=6); D.ellipse([x-24,y-24,x+24,y+24],fill=210); D.ellipse([x-12,y-30,x+34,y+16],fill=0)
            for i in range(24): D.line([*pol(TAU*i/24,.34),*pol(TAU*i/24,.38 if i%2 else .42)],fill=200,width=5)
        elif v==1:   # sagrado: sol, pétalas e raios
            an(.845,2.6); an(.60,2.4)
            for i in range(72): D.line([*pol(TAU*i/72,.86),*pol(TAU*i/72,.92 if i%3 else .905)],fill=230,width=5 if i%3 else 10)
            for i in range(16): a=TAU*i/16; D.polygon([pol(a-.055,.62),pol(a,.835),pol(a+.055,.62)],outline=255,fill=60 if i%2 else 130,width=5)
            for i in range(8): a=TAU*i/8; pt=[pol(a+math.sin(t*math.pi)*.30*s,.12+.46*t) for s in(1,) for t in np.linspace(0,1,24)]+[pol(a-math.sin(t*math.pi)*.30,.12+.46*t) for t in np.linspace(1,0,24)]; li(pt,5,235)
            an(.12,6); D.ellipse([c-70,c-70,c+70,c+70],fill=220)
        elif v==2:   # natureza: ramos trançados e folhas
            an(.80,2); 
            for s in (0,math.pi/8):
                li([pol(t,.868+.035*math.sin(t*8+s*8)) for t in np.linspace(0,TAU,500)],6,255,False)
            for i in range(24):
                a=TAU*i/24; R=.80; pt=[pol(a+.10*t+math.sin(t*math.pi)*.052,R-.17*t) for t in np.linspace(0,1,16)]+[pol(a+.10*t-math.sin(t*math.pi)*.030,R-.17*t) for t in np.linspace(1,0,16)]; D.polygon(pt,fill=95,outline=255,width=4); li([pol(a+.10*t,R-.17*t) for t in(0,1)],3,255,False)
            an(.55,2.4)
            for i in range(6):
                a=TAU*i/6; li([pol(a+.9*(t**1.5),.50*(1-t)+.06) for t in np.linspace(0,1,40)],8,240,False); x,y=pol(a,.55); D.ellipse([x-20,y-20,x+20,y+20],fill=230)
            an(.16,4)
        else:   # sombra: espinhos, olhos e correntes
            for i in range(40): a=TAU*i/40; L=.12 if i%4==0 else .055; D.polygon([pol(a-.035,.80),pol(a+.02,.80+L),pol(a+.035,.80)],fill=235)
            an(.79,4); an(.66,2); [glifo(TAU*i/22,.725,.024,300+i) for i in range(22)]; P=[pol(TAU*i/5+math.pi/2,.655) for i in range(5)]; li([P[i*2%5] for i in range(5)],9); an(.255,4)
            for i in range(5): a=TAU*i/5+math.pi/2+math.pi/5; li([pol(a+math.sin(t*math.pi)*.22,.29+.22*t) for t in np.linspace(0,1,20)]+[pol(a-math.sin(t*math.pi)*.22,.29+.22*t) for t in np.linspace(1,0,20)],4,220); x,y=pol(a,.40); D.ellipse([x-18,y-18,x+18,y+18],fill=255)
            D.ellipse([c-190,c-105,c+190,c+105],outline=255,width=9); D.ellipse([c-26,c-98,c+26,c+98],fill=255)
        a=np.asarray(im.resize((n,n),Image.LANCZOS)).astype(float)/255; X,Y=grade(n); R=np.hypot(X,Y); gl=np.clip(borra(a,5)*.8+borra(a,18)*1.0,0,1); ru=fbm(n,n,6,6,70+v,5); ta=a*(.72+.5*ru); veu=ss(1,.97,R)*(.10+.30*R**4)*(.5+ru); y,x=divmod(v,2); sl=np.s_[y*n:(y+1)*n,x*n:(x+1)*n]; T[0][sl]=np.clip(ta+gl*.40+veu*.5,0,1)*ss(1,.975,R); T[1][sl]=ru; T[2][sl]=gl; T[3][sl]=np.clip(a+gl*.55+veu*.8,0,1)*ss(1,.975,R)
    salva(T,"circulo",p)
def rachadura(p):   # chão partido, 2×2 jeitos. R = brasa no fundo da fenda · G = lasca clara · A = fenda escura
    n=512; K=2; T=np.zeros((4,n*2,n*2))
    for v in range(4):
        r=np.random.default_rng(130+v); im=Image.new("L",(n*K,n*K)); D=ImageDraw.Draw(im); c=n*K/2
        def ramo(x,y,a,l,w,q):
            while l>0 and w>1:
                a+=r.normal()*.34; s=r.uniform(22,46); x2=x+math.cos(a)*s; y2=y+math.sin(a)*s; D.polygon([(x-math.sin(a)*w,y+math.cos(a)*w),(x+math.sin(a)*w,y-math.cos(a)*w),(x2+math.sin(a)*w*.8,y2-math.cos(a)*w*.8),(x2-math.sin(a)*w*.8,y2+math.cos(a)*w*.8)],fill=255); D.ellipse([x2-w*.8,y2-w*.8,x2+w*.8,y2+w*.8],fill=255); x,y=x2,y2; l-=s; w*=.93
                if q and r.random()<.33: ramo(x,y,a+r.choice([-1,1])*r.uniform(.5,1.2),l*.5,w*.62,q-1)
        m=[9,7,11,8][v]
        for i in range(m): ramo(c,c,TAU*i/m+r.normal()*.18,r.uniform(.62,.95)*c*.98,r.uniform(9,17),2)
        a=np.asarray(im.resize((n,n),Image.LANCZOS)).astype(float)/255; X,Y=grade(n); R=np.hypot(X,Y); lasca=np.clip(np.roll(borra(a,1.5),(2,2),(0,1))-a,0,1); so=borra(a,9); y,x=divmod(v,2); sl=np.s_[y*n:(y+1)*n,x*n:(x+1)*n]; mi=borra(a,1.6)**2.2; T[0][sl]=np.clip(mi*ss(1.0,.1,R)*1.15,0,1); T[1][sl]=lasca; T[2][sl]=so; T[3][sl]=np.clip(a*.95+so*.55,0,1)*ss(1,.88,R)
    salva(T,"rachadura",p)
def grao(p):   # partículas 4×4: brasa, risco, estrela, brilho, folha, pétala, pena, floco, gota, lasca, pedra, caveira, cruz, bolha, névoa, nota de luz
    n=256; K=4; T=np.zeros((4,n*4,n*4)); X,Y=grade(n); R=np.hypot(X,Y); A=np.arctan2(Y,X)
    def poe(k,h,l,a,b=0.): y,x=divmod(k,4); sl=np.s_[y*n:(y+1)*n,x*n:(x+1)*n]; [T[i].__setitem__(sl,np.clip(np.broadcast_to(q,(n,n)),0,1)) for i,q in enumerate((h,l,b,a))]
    def des(f): im=Image.new("L",(n*K,n*K)); f(ImageDraw.Draw(im),n*K/2); return np.asarray(im.resize((n,n),Image.LANCZOS)).astype(float)/255
    def solido(k,m,h=0.,forma=None): e=borra(m,7) if forma is None else forma; gy,gx=np.gradient(e); poe(k,np.broadcast_to(h,(n,n))*m,.62-(gx+gy)*13,m)
    g=np.exp(-(R/.30)**2)*.9+np.exp(-(R/.11)**2); poe(0,g*ss(1,.7,R),1,np.clip(g*1.2,0,1)*ss(1,.7,R))
    f=np.exp(-(X/.055)**2)*np.exp(-(np.abs(Y)/.62)**3); f2=np.exp(-(X/.16)**2)*np.exp(-(np.abs(Y)/.75)**3)*.45; poe(1,f+f2,1,np.clip(f*1.3+f2,0,1))
    e=np.exp(-np.abs(X)*np.abs(Y)*230-(R/.42)**2)+np.exp(-(R/.13)**2); poe(2,e,1,np.clip(e*1.2,0,1)*ss(1,.8,R))
    b=np.exp(-(R/.42)**2*1.6)*ss(1,.6,R); poe(3,b,1,b)
    def folha(D,c): D.polygon([(c+math.sin(t*math.pi)**.85*c*.42*s,c-c*.86+1.62*c*t) for s in(1,) for t in np.linspace(0,1,40)]+[(c-math.sin(t*math.pi)**.85*c*.42,c-c*.86+1.62*c*t) for t in np.linspace(1,0,40)],fill=255); D.line([c,c+c*.7,c+c*.05,c+c*.95],fill=255,width=22)
    m=des(folha); ner=np.exp(-(X/.022)**2)+np.exp(-((np.abs(X)*1.0-((Y*4)%1)*.25)/.02)**2)*.35; poe(4,ner*m*.25,np.clip(.55+.35*(X<0)+.25*ner-.15*Y,0,1),m)
    def pet(D,c): D.polygon([(c+math.sin(t*math.pi)**.7*c*.5*(1.25-.6*t),c-c*.75+1.5*c*t) for t in np.linspace(0,1,40)]+[(c-math.sin(t*math.pi)**.7*c*.5*(1.25-.6*t),c-c*.75+1.5*c*t) for t in np.linspace(1,0,40)],fill=255)
    m=des(pet); poe(5,m*.25*ss(-.8,.6,-Y),np.clip(.75-.3*Y+.2*np.exp(-(X/.1)**2),0,1),m)
    def pena(D,c):
        for s in(-1,1):
            for t in np.linspace(0,1,46): y0=c-c*.8+1.35*c*t; l=c*.34*math.sin(min(1,t*1.25+.12)*math.pi*.62)*(1-.35*t); D.polygon([(c,y0),(c+s*l,y0-c*.17),(c+s*l*.96,y0-c*.10),(c,y0+c*.05)],fill=255)
        D.line([c,c-c*.7,c+c*.03,c+c*.92],fill=255,width=16)
    m=des(pena); poe(6,np.exp(-(X/.02)**2)*m*.4,np.clip(.7+.25*np.sign(X)*-1*.5+.12*np.sin(Y*60+np.abs(X)*30),0,1),m)
    def flo(D,c):
        for i in range(6):
            a=TAU*i/6; P=lambda r,o=0.:(c+math.cos(a+o)*r*c,c+math.sin(a+o)*r*c); D.line([(c,c),P(.88)],fill=255,width=34)
            for r1,l in((.38,.20),(.60,.17)):
                for s in(-1,1): b=a+s*1.0; x,y=P(r1); D.line([(x,y),(x+math.cos(b)*l*c,y+math.sin(b)*l*c)],fill=255,width=26)
    m=des(flo); gl=borra(m,8); poe(7,np.clip(m*.8+gl*.4,0,1),1,np.clip(m+gl*.5,0,1))
    m=ss(.03,-.03,np.where(Y>.2,np.hypot(X,Y-.2)-.42,np.abs(X)-.42*np.clip((Y+.9)/1.1,0,1)**1.4)); esp=np.exp(-(((X+.15)/.08)**2+((Y-.12)/.16)**2)); poe(8,esp,np.clip(.55-.35*Y+.3*np.abs(X)+esp,0,1),m)
    def las(D,c): D.polygon([(c,c-c*.92),(c+c*.30,c-c*.1),(c+c*.10,c+c*.9),(c-c*.24,c+c*.12)],fill=255)
    m=des(las); poe(9,m*(.25+.6*np.exp(-((X-.02+.05*Y)/.04)**2)),np.where(X-.02+.05*Y>0,.55,.95)*(1-.2*Y),m)
    def ped(D,c): D.polygon([(c+math.cos(a)*c*q,c+math.sin(a)*c*q) for a,q in zip(np.linspace(0,TAU,9)[:-1],(.8,.62,.78,.7,.82,.6,.75,.7))],fill=255)
    m=des(ped); ru=fbm(n,n,4,4,5); poe(10,0.,np.clip(np.select([Y<-.25+X*.3,X<.1],[1.0,.66],.36)*(.7+.5*ru),0,1),m)
    def cav(D,c): D.ellipse([c-c*.6,c-c*.82,c+c*.6,c+c*.28],fill=255); D.rounded_rectangle([c-c*.34,c-c*.0,c+c*.34,c+c*.66],40,fill=255); D.ellipse([c-c*.42,c-c*.34,c-c*.08,c+c*.04],fill=0); D.ellipse([c+c*.08,c-c*.34,c+c*.42,c+c*.04],fill=0); D.polygon([(c,c+c*.05),(c-c*.08,c+c*.22),(c+c*.08,c+c*.22)],fill=0); [D.line([(c+x*c,c+c*.40),(c+x*c,c+c*.66)],fill=0,width=14) for x in(-.18,0,.18)]
    m=des(cav); gl=borra(m,6); poe(11,np.clip(m*.55+gl*.35,0,1),np.clip(.95-.35*Y,0,1),np.clip(m+gl*.5,0,1))
    m=ss(.025,-.025,np.minimum(np.maximum(np.abs(X)-.17,np.abs(Y)-.56),np.maximum(np.abs(X)-.56,np.abs(Y)-.17))-.04); gl=borra(m,10); poe(12,np.clip(m*.9+gl*.6,0,1),1,np.clip(m+gl*.8,0,1))
    an=np.exp(-((R-.72)/.05)**2); es=np.exp(-((X+.30)**2+(Y+.34)**2)/.012); poe(13,np.clip(an*.55+es+.05*(R<.72),0,1),1,np.clip(an*.8+es+.16*(R<.74),0,1))
    w=fbm(n,n,4,4,90,5); f=ss(1.0,.25,R+(w-.5)*1.15); poe(14,0.,np.clip(.72-.32*Y+(w-.5)*1.3,0,1),f*.9)
    m=ss(.03,-.03,np.abs(X)/.34+np.abs(Y)/.62-1); gl=borra(m,9); poe(15,np.clip(m*(.55+.45*(X<0))+gl*.4,0,1),1,np.clip(m+gl*.7,0,1))
    salva(T,"grao",p)
if __name__=="__main__":
    p=sys.argv[1] if len(sys.argv)>1 else "assets/vfx"; os.makedirs(p,exist_ok=True)
    for f in sys.argv[2:] or ["corte","impacto","raio","respingo","circulo","rachadura","grao"]: globals()[f](p)
