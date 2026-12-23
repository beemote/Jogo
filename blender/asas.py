# ASAS E CABEÇA DE DRAGÃO: penas em camadas (cobertura curta, média e as grandes) e membrana de couro com dedos e borda recortada.
import math
from mathutils import Vector as V
from malha import esc,mix
def pena(m,p,d,l,w,c,n):   # uma pena: folha larga com nervura no meio, ponta clara
    p=V(p); d=V(d).normalized(); n=V(n); s=d.cross(n).normalized(); r0=m.P(p); a=[m.P(p+d*l*.32+s*k*w*.5) for k in(-1,1)]; b=[m.P(p+d*l*.80+s*k*w*.40-n*l*.02) for k in(-1,1)]; r1=m.P(p+d*l*.5+n*w*.16); t=m.P(p+d*l-n*l*.04)
    m.F((r0,a[0],r1),esc(c,.86)); m.F((r0,r1,a[1]),esc(c,.80)); m.F((a[0],b[0],r1),c); m.F((a[1],r1,b[1]),esc(c,.93)); m.F((b[0],t,r1),esc(c,1.12)); m.F((b[1],r1,t),esc(c,1.05))
def lerp(a,b,t): return V(a)+(V(b)-V(a))*t
def penas(m,s,n,p0,p1,p2,c,c2,A,tras=(0,1,-.06),nr=(0,0,1),osso2=True,dens=1.):   # c = cobertura, c2 = penas grandes
    mo,mt=m.mole,m.mat; m.mole=False; m.mat='pano'; tras=V(tras).normalized(); nr=V(nr); p0,p1,p2=V(p0),V(p1),V(p2); L1=(p1-p0).length; L2=(p2-p1).length; fora=(p2-p1).normalized()
    m.osso='asa_'+n; m.tubo([p0,lerp(p0,p1,.5)+nr*.01,p1],[A*.085,A*.07,A*.055],c,7); q=max(4,int(L1/A*8.5*dens))
    for lin,(co,la,ca,dz) in enumerate(((.62,.17,c2,-.012),(.40,.15,mix(c,c2,.45),.012),(.22,.13,c,.035))):
        for i in range(q+(lin)):
            t=(i+.5)/(q+lin); pena(m,lerp(p0,p1,t)+nr*(dz*A*1.4)+tras*A*.01,tras+fora*(.05+.18*t),A*co*(.86+.18*t),A*la*1.25,esc(ca,m.r.uniform(.94,1.06)),nr)
    if osso2: m.osso='ponta_'+n
    m.tubo([p1,p2],[A*.055,A*.012],c,6); q=max(5,int(L2/A*7.5*dens))
    for lin,(co,la,ca,dz) in enumerate(((.74,.15,c2,-.012),(.40,.14,mix(c,c2,.45),.012),(.20,.12,c,.035))):
        for i in range(q):
            t=(i+.4)/q; f=t*t*(1.9 if lin==0 else 1.1); pena(m,lerp(p1,p2,t)+nr*(dz*A*1.4),tras+fora*(.23+f),A*co*(1.04-.12*t+(.12*math.sin(t*3.1) if lin==0 else 0)),A*la*1.2,esc(ca,m.r.uniform(.94,1.06)),nr)
    m.mole,m.mat=mo,mt
def membrana(m,s,n,p0,p1,p2,c,c2,A,tras=(0,1,-.08),nr=(0,0,1)):
    mo,mt=m.mole,m.mat; m.mole=False; tras=V(tras).normalized(); nr=V(nr); p0,p1,p2=V(p0),V(p1),V(p2); fora=(p2-p1); a,b='asa_'+n,'ponta_'+n
    f1=p1+tras*A*.78-fora*.12; f2=p1+tras*A*.76+fora*.42; f3=p1+tras*A*.44+fora*.82; f0=p0+tras*A*.52
    def dedo(r,q,k): h=lerp(r,q,.45)+nr*A*.05; return (V(r)*(1-k)*(1-k)+h*2*k*(1-k)+V(q)*k*k)
    def painel(r0,q0,o0,r1,q1,o1,sag,N=5):
        G=[]
        for i in range(N+1):
            t=i/N; ln=[]
            for j in range(N+1):
                u=j/N*(1-.24*math.sin(math.pi*t)); p=dedo(r0,q0,u)*(1-t)+dedo(r1,q1,u)*t-nr*A*sag*math.sin(math.pi*t)*u; m.osso=o0 if t<.5 else o1; ln.append(m.P(p))
            G.append(ln)
        for i in range(N):
            for j in range(N): k=1.12-.38*(j/N)+.10*math.sin(math.pi*(i+.5)/N); m.F((G[i][j],G[i+1][j],G[i+1][j+1],G[i][j+1]),esc(c,k))
    m.mat='couro'; painel(p0,f0,a,p1,f1,a,.09); painel(p1,f1,a,p1,f2,b,.07); painel(p1,f2,b,p1,f3,b,.06); painel(p1,f3,b,p1,p2,b,.05)
    m.mat='pano'; m.osso=a; m.tubo([p0,lerp(p0,p1,.5)+nr*A*.03,p1],[A*.085,A*.06,A*.062],c2,8); m.tubo([dedo(p1,f1,k) for k in(0,.35,.7,1)],[A*.035,A*.026,A*.018,A*.003],c2,6); m.mat='liso'; m.tubo([p1,p1-tras*A*.10+nr*A*.05,p1-tras*A*.17+nr*A*.02],[A*.035,A*.022,.001],'#efe2c8',6); m.mat='pano'; m.osso=b
    for q,r in((f2,.030),(f3,.028),(p2,.045)): m.tubo([dedo(p1,q,k) for k in(0,.35,.7,1)],[A*r,A*r*.75,A*r*.5,A*.003],c2,6)
    m.mole,m.mat=mo,mt
def dragao(m,y,zc,W,H,C,cor,barriga,chi,olho_,prende,luz=0):   # cabeça: focinho largo, sobrancelha em crista, chifres para trás, dentes e espinhos no queixo
    P=lambda x,dy,dz:(x*W,y+dy*H,zc+dz*C); m.mole=True; prende(m,'cabeca')
    m.bola(*P(0,-.05,.10),W*.86,cor,ry=H*.46,rz=C*.72,sub=2); m.tubo([P(0,-.2,.05),P(0,-.65,-.02),P(0,-1.12,-.08),P(0,-1.30,-.12)],[W*.80,W*.62,W*.56,W*.42],cor,12); m.bola(*P(0,-1.02,.10),W*.40,esc(cor,1.08),ry=H*.34,rz=C*.20,sub=2)
    for s in(-1,1): m.bola(*P(s*.30,-1.22,.22),W*.20,cor,ry=H*.10,rz=C*.16,sub=2); m.tubo([P(s*.62,-.72,.30),P(s*.72,-.42,.52),P(s*.62,-.02,.66)],[W*.12,W*.22,W*.10],esc(cor,.86),8); m.bola(*P(s*.60,-.10,-.25),W*.40,cor,ry=H*.30,rz=C*.42,sub=2)
    prende(m,'mandibula'); m.tubo([P(0,-.1,-.62),P(0,-.6,-.74),P(0,-1.08,-.70),P(0,-1.20,-.66)],[W*.58,W*.48,W*.38,W*.26],barriga,10); m.mole=False; m.mat='liso'
    for s in(-1,1): [m.tubo([P(s*(.40-.03*i),-1.10+.16*i,-.52),P(s*(.42-.03*i),-1.12+.16*i,-.20)],[W*.055,.001],'#f4ead2',5) for i in range(4)]; m.tubo([P(s*.30,-.98,-.92),P(s*.34,-.90,-1.30)],[W*.08,.001],chi,5)
    prende(m,'cabeca')
    for s in(-1,1):
        [m.tubo([P(s*(.46+.02*i),-1.20+.17*i,-.36),P(s*(.47+.02*i),-1.22+.17*i,-.74+.05*i)],[W*.06,.001],'#f4ead2',5) for i in range(4)]
        m.tubo([P(s*.40,.10,.62),P(s*.70,.42,1.10),P(s*.98,1.00,1.45),P(s*.98,1.55,2.05),P(s*.80,1.85,2.75)],[W*.24,W*.21,W*.15,W*.08,.002],chi,8)
        [m.tubo([P(s*(.78-.02*i),.08+.02*i,.05-.36*i),P(s*(1.15-.08*i),.50,.20-.42*i),P(s*(1.32-.10*i),.92-.05*i,.36-.46*i)],[W*.13,W*.08,.001],chi,6) for i in(0,1,2)]
        m.bola(*P(s*.30,-1.31,.25),W*.07,'#1a1014',ry=H*.03,rz=C*.06,sub=1); m.bola(*P(s*.66,-.42,.28),W*.17,'#1a1214',ry=H*.11,rz=C*.17,sub=2); m.brilho=.75; m.bola(*P(s*.72,-.44,.28),W*.13,olho_,ry=H*.085,rz=C*.13,sub=2); m.brilho=0; m.bola(*P(s*.83,-.455,.28),W*.03,'#140c10',ry=H*.02,rz=C*.11,sub=1); m.brilho=luz
    [m.tubo([P(0,-.55+.24*i,.58+.06*i),P(0,-.40+.26*i,.92+.10*i)],[W*.12,.001],chi,5) for i in(0,1,2)]; m.mat=None; m.mole=None
