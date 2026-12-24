# RECEITAS DOS PRÉDIOS: casas, taverna, ferraria, guilda, capela do dragão, torre dos magos, biblioteca, mansão, vidraria, prisão, moinho, celeiro,
# farol, casas estranhas (cogumelo, toco, iurta, iglu…), pátios, píer. A porta fica na frente (−Y), encostada no chão da peça.
from moveis import *
CREME='#ecd9b4'; TELHA='#a8322e'; VIGA='#7a4628'; PEDRA='#8d93a8'; AZUL='#4f6494'
def janela(m,x,y,z,w=.6,h=.8,mold=VIGA,luz='#ffd98a',arco=False):
    m.caixa(x,y-.03,z,w+.16,.1,h+.16,mold); m.brilho=.35; m.caixa(x,y-.07,z+.08,w,.06,h,luz if luz else '#8fc4ea'); m.brilho=0; m.caixa(x,y-.1,z+.08,.05,.04,h,mold); m.caixa(x,y-.1,z+.05+h/2,w,.04,.05,mold); m.caixa(x,y-.08,z-.08,w+.26,.2,.08,mold)
    if arco: m.entra(x,y-.03,z+h+.1,rx=90); m.cil(0,0,-.05,w*.56,.1,mold,10); m.sai()
def porta(m,x,y,w=1.1,h=1.7,cor='#7a4a28',mold='#8d93a8',degrau=True):
    n=9; P=[(x-w/2,0),(x+w/2,0)]+[(x+math.cos(math.pi*i/n)*w/2,h*.72+math.sin(math.pi*i/n)*h*.28) for i in range(n+1)]; O=[(x+(a-x)*1.28,b*1.09) for a,b in P]
    m.perfil(O,y-.1,y+.05,mold); m.perfil(P,y-.16,y-.09,cor); [m.caixa(x-w/2+w*(i+.5)/4,y-.17,.04,w/4*.86,.03,h*.7,esc(cor,.9+.08*(i%2))) for i in range(4)]; m.bola(x+w*.3,y-.22,h*.4,.05,OURO,sub=0)
    if degrau: m.caixa(x,y-.45,0,w*1.5,.6,.12,mold)
def paredes(m,w,d,z,h,cor,base=None,hb=.7,viga=VIGA,y0=0,vaos=None,cruz=True):   # corpo com base de pedra e enxaimel
    cy=y0+d/2; m.caixa(0,cy,z,w,d,h,cor)
    if base:
        m.caixa(0,cy,z,w+.14,d+.14,hb,base); n=int(w/.55)
        for i in range(n):
            for j in range(2): m.caixa(-w/2+w*(i+.5+.25*(j%2))/n,y0-.09,z+.03+j*hb*.48,w/n*.84,.08,hb*.42,esc(base,R(m,.85,1.15)))
    if viga:
        zz=z+(hb if base else 0); hh=h-(hb if base else 0); n=vaos or max(2,int(w/1.5))
        for y in(y0,y0+d):
            s=-1 if y==y0 else 1; m.caixa(0,y+s*.03,zz,w+.26,.24,.24,viga); m.caixa(0,y+s*.03,z+h-.44,w+.40,.28,.28,viga)
            for i in range(n+1): m.caixa(-w/2+w*i/n,y+s*.03,zz,.25,.20,hh,viga)
        for x in(-w/2,w/2):
            for i in range(3): m.caixa(x,y0+d*i/2,zz,.20,.25,hh,viga)
            m.caixa(x,cy,zz,.22,d,.22,viga); m.caixa(x,cy,z+h-.44,.26,d+.3,.26,viga)
        if cruz:
            for x in(-w/2-.04,w/2+.04): m.tubo([(x,y0+.1,zz+.1),(x,cy-.1,z+h-.2)],.09,viga,4); m.tubo([(x,cy+.1,z+h-.2),(x,y0+d-.1,zz+.1)],.09,viga,4)
    if h>1.6:   # pedras do muro aparecendo no reboco
        for i in range(int((w+d)*.9)):
            q=R(m,0,1)<w/(w+d); zz=z+h*R(m,.30,.86); b_=R(m,.32,.58); a_=R(m,.18,.30); c_=mix(cor,'#b89a6c',R(m,.35,.8)); m.mat='rocha'
            if q: m.caixa(R(m,-.46,.46)*w,y0-.03,zz,b_,.14,a_,c_)
            else: sx=1 if R(m,0,1)<.5 else -1; m.caixa(sx*(w/2+.02),y0+d*R(m,.08,.92),zz,.14,b_,a_,c_)
        m.mat=None
def chamine(m,x,y,z0,z1,r=.38,cor=PEDRA,fumaca=False):
    z=z0; i=0
    while z<z1: m.caixa(x,y,z,r*2,r*2,.3,esc(cor,.88+.12*(i%3)/2)); z+=.3; i+=1
    m.caixa(x,y,z1,r*2.4,r*2.4,.18,esc(cor,.8)); m.caixa(x,y,z1+.18,r*1.2,r*1.2,.02,'#1c1a20')
def estandarte(m,x,y,z,h=1.5,w=.55,cor='#3f6f9a',ouro='#d8b050'):   # pano pendurado com barra dourada e brasão, no braço de ferro
    m.mat='metal'; m.tubo([(x-w*.62,y,z),(x+w*.62,y,z)],.035,'#3a3438',5); m.tubo([(x,y+.55,z+.22),(x,y,z+.04)],.03,'#3a3438',4); [m.bola(x+s*w*.64,y,z,.06,ouro,sub=0) for s in(-1,1)]
    m.mat='pano'; v=m.vento; m.vento=.25; f=y-.02
    def P(L,c,dy): I=[m.P((x+a,f-dy,z+b)) for a,b in L]; m.F(tuple(I),c)
    W=w/2; P([(-W,0),(-W,-h),(0,-h-.26),(W,-h),(W,0)],ouro,0); W-=.055; P([(-W,-.05),(-W,-h+.03),(0,-h-.18),(W,-h+.03),(W,-.05)],cor,.012); P([(-W,-.05),(-W,-h*.35),(W,-h*.28),(W,-.05)],esc(cor,1.16),.018)
    e=w*.20; zc=-h*.52; P([(-e,zc),(0,zc-e*1.5),(e,zc),(0,zc+e*1.5)],'#ead9a4',.026); P([(-e*.5,zc),(0,zc-e*.75),(e*.5,zc),(0,zc+e*.75)],esc(cor,.8),.034); m.vento=v; m.mat=None
def tocha(m,x,y,z):
    m.mat='madeira'; m.tubo([(x,y+.05,z),(x,y-.22,z+.42)],.055,'#6a4126',6); m.mat='metal'; m.torno(x,y-.24,z+.40,[(.07,0),(.12,.05),(.12,.12),(.09,.14)],7,'#3c363a'); m.mat=None; m.brilho=1; m.torno(x,y-.24,z+.52,[(.09,0),(.13,.10),(.06,.26),(.005,.42)],6,'#ff9a2e'); m.torno(x,y-.24,z+.54,[(.05,0),(.07,.08),(.004,.24)],5,'#ffe07a'); m.brilho=0
def canteiro(m,x,y,w,cores=('#f4ead0','#f0c040','#8f86d8')):   # mato e flor ao pé da parede
    n=max(2,int(w/.42))
    for i in range(n):
        a=x-w/2+w*(i+.5)/n+R(m,-.1,.1); r=R(m,.20,.36); g=['#7d8c36','#6f8a3c','#93973c'][i%3]; folhas(m,(a,y+R(m,-.1,.1),r*.4),r,r*.8,r*1.1,g,'#c4bd5a',int(12+r*18),.26,.35,.0)
        if i%2: m.mat='liso'; [m.torno(a+R(m,-.22,.22),y-.12+R(m,-.14,.1),r*R(m,.9,1.4),[(.012,0),(.065,.03),(.05,.05),(.0,.035)],5,cores[(i//2)%len(cores)]) for _ in range(4)]; m.mat=None
def casa(m,w,h,d=None,parede=CREME,telha=TELHA,base=PEDRA,viga=VIGA,frente=True,cham=True,cor_porta='#7a4a28',hera=False,andar=False,luz='#ffd98a'):
    W=w*.86; d=d or min(w*.62,h*.6); H=h*.40 if not andar else h*.55; ht=h*.86-H
    paredes(m,W,d,0,H,parede,base,min(.9,H*.33),viga)
    if frente:   # empena virada para a frente + corpo lateral
        m.telhado(0,d/2,H,W,d,ht*.82,telha,.4,'x',parede); fw=W*.5; fx=-W*.12; fd=.9
        m.entra(fx,0,0); m.caixa(0,-fd/2+.2,0,fw,fd+.4,H+.05,parede); m.caixa(0,-fd/2+.18,0,fw+.1,fd+.46,min(.9,H*.33),base)
        for x in(-fw/2,0,fw/2): m.caixa(x,-fd-.02,.6,.24,.20,H-.5,viga)
        m.caixa(0,-fd-.02,H-.14,fw+.44,.28,.28,viga); m.telhado(0,d*.18-fd/2+.1,H,fw,d*.36+fd+.2,ht,telha,.38,'y',parede)
        m.tubo([(-fw*.4,-fd-.04,H+.1),(0,-fd-.04,H+ht*.8)],.11,viga,4); m.tubo([(fw*.4,-fd-.04,H+.1),(0,-fd-.04,H+ht*.8)],.11,viga,4); janela(m,0,-fd-.03,H+ht*.18,.62,.7,viga,luz); janela(m,fw*.25,-fd-.02,H*.42,.55,.65,viga,luz); porta(m,-fw*.2,-fd-.02,1.0,min(1.7,H*.72),cor_porta); m.sai()
        janela(m,W*.33,-.02,H*.42,.6,.7,viga,luz)
    else:
        m.telhado(0,d/2,H,W,d,ht,telha,.42,'x',parede); porta(m,0,-.02,1.1,min(1.8,H*.72),cor_porta); [janela(m,s*W*.31,-.02,H*.42,.62,.72,viga,luz) for s in(-1,1)]
        if andar: [janela(m,x*W*.31,-.02,H*.74,.55,.6,viga,luz) for x in(-1,0,1)]; m.caixa(0,-.35,H*.62,W*.6,.7,.1,viga); [m.caixa(-W*.3+W*.6*i/8,-.66,H*.62,.06,.06,.5,viga) for i in range(9)]; m.caixa(0,-.66,H*.62+.5,W*.62,.09,.08,viga)
        for s in(-1,1):   # águas-furtadas
            x=s*W*.24; y=d*.16; z=H+ht*.18; m.caixa(x,y,z,.95,1.0,.8,parede); m.telhado(x,y+.1,z+.8,.95,1.2,.5,telha,.18,'y',parede); janela(m,x,y-.5,z+.12,.45,.5,viga,luz)
    if cham: chamine(m,W*.3,d*.62,H+ht*.2,h*.95,.34,base)
    if hera: heras(m,W*.45,H*1.5,hera,-.25,40)
    pan=['#3f6f9a','#a23a30','#c99a32','#4e7a52'][int(w*3+h*5)%4]; yf=-.95 if frente else -.1   # a vida em volta da casa: canteiro, barril, caixote, estandarte e tocha
    lado=W*.33 if frente else W*.33; canteiro(m,lado,-.32,W*.26); canteiro(m,-W*.42,-.30,W*.12)
    [(m.entra(s*(W/2+.28),d/2,0,rz=90),canteiro(m,0,0,d*.8),m.sai()) for s in(-1,1)]
    estandarte(m,(-W*.12+W*.13) if frente else -W*.18,yf-.42,H*.92,min(1.5,H*.5),.55,pan); tocha(m,-W*.12-W*.2 if frente else W*.16,yf-.06,H*.5)
    barril(m,W/2-.35,-.55,0,.40,.95); caixote(m,W/2-1.15,-.55,0,.62,.62,.56); caixote(m,W/2-1.1,-.5,.56,.4,.4,.36)
    return W,d,H
def taverna(m,w,h,neve=False,mesas=True):
    W,d,H=casa(m,min(w,11),h*.8,5.2,CREME,'#8e2740',PEDRA,VIGA,False,True,andar=True)
    m.entra(W*.18,0,0); heras(m,W*.55,h*.62,'#4f9a34',-.3,60); m.sai(); m.telhado(0,-.75,H*.52,W*.9,1.4,.5,'#8e2740',.1,'x') if 0 else None
    m.tubo([(W*.5,-.2,2.5),(W*.5,-1.0,2.5)],.05,ESC,5); m.entra(W*.5,-.8,2.0,rx=90); m.cil(0,0,-.05,.42,.1,'#c24a62',12); m.cil(0,0,.05,.3,.03,'#f0dcae',12); m.sai(); m.caixa(0,-.25,H*.88,1.9,.14,.6,MAD); m.torno(0,-.4,H*.9,[(.16,0),(.17,.3)],8,OURO); m.torno(0,-.4,H*.9+.3,[(.18,0),(.15,.1)],8,'#fff6dc')
    if mesas:
        for x,y in((-5,-1.9),(-2.2,-3.2),(3.3,-2.2),(5.4,-3.4)): m.entra(x,y,0); mesa(m,1.2,1.2,.62,MAD,True); banco(m,-.85,0); banco(m,.85,0); m.torno(.1,0,.62,[(.08,0),(.09,.18)],7,OURO); m.sai()
        barril(m,-W/2-.7,-.6,0,.45,1.0); barril(m,-W/2-.7,.4,0,.45,1.0); caixote(m,-W/2-.6,-1.5,0,.7,.7,.6)
def ferraria(m,w,h):
    W,d,H=casa(m,w*.72,h,4.6,CREME,'#a8402c','#7f95b8',VIGA,True,True); chamine(m,W*.12,d*.7,H,h*.98,.45,'#6f7f9c')
    x=W*.5+1.1; [m.caixa(x+a,b,0,.14,.14,2.2,ESC) for a in(-1,1) for b in(-.6,1.6)]; m.placa([(x-1.3,-1.1,2.05),(x+1.3,-1.1,2.05),(x+1.3,2.0,2.8),(x-1.3,2.0,2.8)],'#8a5a34',.1); m.entra(x,.4,0); bigorna(m); m.sai(); m.entra(-W*.5-1.0,.2,0); m.placa([(-1.1,-1.0,1.5),(1.0,-1.0,1.9),(1.0,1.8,2.3),(-1.1,1.8,1.9)],MAD,.1); [m.caixa(a,b,0,.12,.12,1.7,ESC) for a in(-1,.9) for b in(-.8,1.6)]; [tora(m,1.6,.6,'#6b3f24','#c79a63') for _ in(0,)]; m.sai(); m.entra(x-.2,-1.5,0); caixote(m,0,0,0,.6,.6,.5,aberto='#2a2c3c'); m.sai()
def capela(m,w,h):   # capela com o dragão de gelo em cima
    P='#f1ece4'; T='#4f8698'; W=5.0; d=6.4; H=3.6; m.caixa(0,d/2,0,W,d,H,P); m.caixa(0,d/2,0,W+.3,d+.3,.5,'#b9c0d6'); m.telhado(0,d/2,H,W,d,2.7,T,.35,'y',P)
    for y in(1.6,3.2,4.8):
        for s in(-1,1): m.caixa(s*(W/2+.22),y,0,.45,.4,2.8,'#d8d4d8'); m.cil(s*(W/2+.22),y,2.8,.26,.7,T,4,r1=0,rot=.785)
    for s in(-1,1): m.caixa(s*(W/2-.15),-.05,0,1.0,1.0,5.0,P); m.caixa(s*(W/2-.15),-.05,5.0,1.2,1.2,.18,'#b9c0d6'); m.cil(s*(W/2-.15),-.05,5.18,.78,2.0,T,4,r1=0,rot=.785); janela(m,s*(W/2-.15),-.56,2.6,.4,1.2,'#5b78b8','#6fb8ff',True); m.bola(s*(W/2-.15),-.05,7.25,.09,OURO)
    porta(m,0,-.05,1.4,2.3,'#6e3a2a','#5b78b8'); m.entra(0,-.1,4.1,rx=90); m.cil(0,0,0,.85,.12,'#5b78b8',16); m.brilho=.5; m.cil(0,0,.12,.68,.04,'#7ec4ff',16); m.brilho=0; [m.caixa(0,0,.15,.05,1.4,.04,'#f1ece4') if i==0 else m.caixa(0,0,.15,1.4,.05,.04,'#f1ece4') for i in(0,1)]; m.sai()
    m.caixa(0,-.15,6.45,.12,.12,1.1,OURO); m.caixa(0,-.15,7.05,.6,.12,.12,OURO); m.entra(.2,2.2,H+1.5); dragao(m,10,6.4,'#8fb4ea','#3f6cc4',sentado=True,olhos='#e8f6ff'); m.sai()
def torre_magos(m,w,h):
    P='#cfd9ea'; T='#b8402c'; m.torno(0,2.6,0,[(2.5,0,'#8d93a8'),(2.4,.6,'#8d93a8'),(2.2,.7,P),(2.1,3.6,P)],8,P,rot=.39); m.ponta4(0,2.6,3.6,4.4,4.4,1.8,T,.35,8,.39); m.torno(0,2.6,4.6,[(1.4,0),(1.35,2.6)],8,P,rot=.39); m.ponta4(0,2.6,7.2,2.9,2.9,1.3,T,.3,8,.39); m.torno(0,2.6,8.1,[(.95,0),(.9,2.0)],8,'#7fb0dc',rot=.39); m.ponta4(0,2.6,10.1,2.0,2.0,2.4,T,.3,8,.39); m.bola(0,2.6,12.6,.16,OURO)
    porta(m,0,.45,1.3,2.1,'#7a4a28','#5b78b8'); [janela(m,0,2.6-r,z,.5,.8,'#8a4a2c','#8fe0ff',True) for r,z in((1.42,5.2),(.98,8.6))]; [janela(m,s*1.35,1.0,1.4,.45,.8,'#8a4a2c','#8fe0ff') for s in(-1,1)]
    m.entra(-3.4,1.6,0); dragao(m,9.0,6.6,'#3a3a4c','#7a6a72',olhos='#ff6a3c'); m.sai(); [m.bola(x,y,0,R(m,.4,.7),'#6d7286',rz=.35,jit=.4) for x,y in((2.9,.4),(3.2,1.6),(-1.8,-.2),(2.6,3.9))]
def biblioteca(m,w,h):
    P='#e8d7b2'; T='#4f8698'; m.caixa(0,2.6,0,8.4,4.8,3.6,P); m.caixa(0,2.6,0,8.7,5.1,.5,'#b48a5c'); m.telhado(0,2.6,3.6,8.4,4.8,2.3,T,.4,'x',P); m.caixa(0,.9,0,3.8,3.2,4.7,P); m.telhado(0,.9,4.7,3.8,3.4,2.2,T,.35,'y',P)
    for s in(-1,1): m.torno(s*4.2,.8,0,[(1.05,0),(1.0,4.6)],10,P); m.ponta4(s*4.2,.8,4.6,2.0,2.0,2.4,T,.3,10,0); [janela(m,s*x,.18,1.3,.6,1.4,'#8a5a34','#ffd98a',True) for x in(2.5,)]; janela(m,s*4.2,-.22,2.2,.5,1.0,'#8a5a34','#ffd98a',True)
    porta(m,0,-.72,1.5,2.4,'#7a4a28','#b48a5c'); janela(m,0,-.72,3.1,1.2,1.1,'#8a5a34','#ffd98a',True); [m.cil(s*1.2,-1.4,0,.16,2.9,'#f1ece4',8) for s in(-1,1)]; m.telhado(0,-1.2,2.9,2.8,1.1,.6,T,.1,'y',P); livro(m,0,-.85,4.95,'#2f5fa8',0,True,1.6)
    for s in(-1,1): m.entra(s*7.4,1.2,0); redonda(m,2.6,3.4,'#3f8a3c','#6cbf4e','#6b3e26'); m.sai(); m.entra(s*6,-.9,0); bancoc(m,1.8,.9,MAD,True); m.sai()
def guilda(m,w,h):
    P='#e6cfa0'; T=TELHA; W=8.2; d=5; H=3.4; paredes(m,W,d,0,H,P,'#b9a888',.8,VIGA); m.telhado(0,d/2,H,W,d,2.7,T,.4,'x',P); m.caixa(0,.1,0,4.2,1.6,H+1.7,P); m.telhado(0,.8,H+1.7,4.2,3.0,2.0,T,.35,'y',P); m.caixa(0,-.75,H-.55,3.8,.14,.62,ESC); [m.caixa(-1.5+i*.33,-.84,H-.42,.2,.04,.34,OURO) for i in range(10) if i!=5]
    m.entra(0,-.86,H+.9,rx=90); m.cil(0,0,0,.55,.08,'#f1ece4',12); [m.placa([(math.cos(a-.35)*.14,math.sin(a-.35)*.14,.1),(math.cos(a)*.62,math.sin(a)*.62,.1),(math.cos(a+.35)*.14,math.sin(a+.35)*.14,.1)],'#3f64b0',.03) for a in(0,1.57,3.14,4.71)]; m.sai()
    porta(m,0,-.72,1.5,2.1,'#8a5a34'); [janela(m,s*1.4,-.72,H+.5,.5,.8,VIGA,'#8fc4ff',True) for s in(-1,1)]; [janela(m,s*3.1,-.02,1.2,.7,.9,VIGA) for s in(-1,1)]
    for s in(-1,1): m.entra(s*1.65,-.95,.3); bandeira(m,1.5,2.6,'#a8322e',OURO); m.sai()
def mansao(m,w,h):
    P='#cf7f5c'; B='#f1e6d2'; T='#7c2438'; W=10.4; d=5.4; H=5.0; m.caixa(0,d/2,0,W,d,H,P); m.caixa(0,d/2,0,W+.3,d+.3,.6,B); m.caixa(0,d/2,H-.3,W+.4,d+.4,.35,B); m.caixa(0,d/2,H*.5,W+.12,d+.12,.16,B); m.entra(0,d/2,H+.05); m.ponta4(0,0,0,W,d,2.4,T,.3); m.sai()
    m.caixa(0,-.55,0,4.6,1.5,.5,B); [m.caixa(0,-1.35-.3*i,0,2.4,.32,.38-.12*i,B) for i in range(3)]
    for x in(-2.0,-1.0,1.0,2.0): m.cil(x,-1.05,.5,.2,3.9,B,10,r1=.17); m.caixa(x,-1.05,4.4,.5,.5,.16,B); m.caixa(x,-1.05,.5,.5,.5,.16,B)
    m.caixa(0,-.5,4.55,4.8,1.5,.4,B); m.telhado(0,-.45,4.95,4.8,1.6,1.3,T,.1,'y',B); m.caixa(0,-.1,.5,4.4,.3,4,esc(B,.95)); porta(m,0,-.26,1.3,2.4,'#a03038',B,False); m.caixa(0,-.5,2.75,3.6,.7,.12,B); [m.cil(-1.7+.34*i,-.8,2.85,.05,.4,B,5) for i in range(11)]
    for s in(-1,1):
        for x in(3.0,4.4): janela(m,s*x,-.02,1.1,.7,1.3,B,'#8fc4ff',True); janela(m,s*x,-.02,3.2,.7,1.1,B,'#8fc4ff')
        chamine(m,s*3.6,d*.6,H+.6,H+2.6,.3,'#a86048')
def vidraria(m,w,h): W,d,H=casa(m,w,h,4.6,'#c98a4c','#7e2838','#8a8090','#5e3420',False,False); chamine(m,-W*.12,d*.75,H,h*1.0,.55,'#8a8090'); [m.bola(-W/2+W*i/9,-.12,R(m,.1,.5),.36,esc('#8a8090',R(m,.85,1.15)),ry=.14,jit=.2) for i in range(10)]; m.perfil([(W*.55,.3),(W*.55+.6,.3),(W*.55+.6,1.1),(W*.55,1.1)],-1.3,-1.2,'#3f64b0'); m.cil(W*.55+.3,-1.25,0,.05,.4,ESC,5)
def cabana(m,w,h):   # casa de troncos com palha
    W=w*.86; d=5.0; H=h*.34; 
    for i in range(int(H/.34)):
        z=.17+i*.34
        for y in(0,d): m.entra(0,y,z,ry=90); m.cil(0,0,-W/2-.25,.19,W+.5,esc('#7a4a2c',.9+.1*(i%3)),7,topo='#c99a62'); m.sai()
        for x in(-W/2,W/2): m.entra(x,d/2,z+.1,rx=-90); m.cil(0,0,-d/2-.25,.19,d+.5,esc('#7a4a2c',.95),7,topo='#c99a62'); m.sai()
    m.caixa(0,d/2,0,W-.1,d-.1,H,'#5a3520'); m.telhado(0,d/2,H,W,d,h*.5,'#b8964a',.6,'y','#8a5a34',.3,7,'#c9a860'); m.tubo([(0,-.7,H+h*.5+.3),(0,d+.6,H+h*.5+.3)],.2,'#7a4a2c',7); porta(m,0,-.2,1.2,1.7,'#9a6a3c','#5a3520'); [janela(m,s*W*.3,-.2,H*.4,.6,.6,'#5a3520','#8fb0ea') for s in(-1,1)]; chamine(m,-W*.28,d*.7,H,h*.95,.32); m.entra(W*.42,-.9,0); tora(m,1.4,.6,'#6b3f24','#c79a63'); m.sai()
def cozinheiro(m,w,h):
    d=5; W=w*.62; cabana_=None; H=h*.36; m.caixa(0,d/2,0,W,d,H,'#8a5232')
    for i in range(6): m.entra(0,0,.2+i*.42,ry=90); m.cil(0,0,-W/2-.2,.2,W+.4,esc('#8a5232',.9+.1*(i%2)),7,topo='#c99a62'); m.sai()
    porta(m,0,-.2,1.2,1.8,'#9a5a30','#5a3520'); [janela(m,s*W*.32,-.2,.9,.7,.7,'#5a3520') for s in(-1,1)]; copa(m,(0,d*.45,h*.55),w*.47,h*.42,'#3f8f36','#74c24a',11,.4,.12); frutas(m,(0,d*.45,h*.6),w*.45,h*.38,'#e8902c',22,.13)
def prisao(m,w,h,patio=False):
    P='#7b80a4'; C_='#a89482'; r=w*.42 if not patio else 3.6; H=h*.55; cy=r*.95; m.torno(0,cy,0,[(r*1.04,0,C_),(r,.5,C_),(r,H*.92,C_),(r*1.05,H*.94,P),(r*1.05,H,P)],8,C_,rot=.39)
    for i in range(8): a=.39+.785*i; x,y=math.cos(a)*r*1.02,cy+math.sin(a)*r*1.02; m.cil(x,y,0,.42,H+.7,'#d8c8b8',10); m.cil(x,y,H+.7,.55,.2,'#efe2d2',10); m.bola(x,y,H+1.0,.3,'#efe2d2')
    n=24
    for i in range(n): a=6.283*i/n; k=math.cos(.39)/max(.92,abs(math.cos(((a)%.785)-.3925))); m.entra(math.cos(a)*r*k*1.02,cy+math.sin(a)*r*k*1.02,H,rz=math.degrees(a)); m.caixa(0,0,0,.3,.5,.42,P); m.sai()
    m.caixa(0,cy-r*.92,0,2.6,.5,H*.8,esc(C_,1.08)); porta(m,0,cy-r*.92-.26,1.5,2.4,'#3a3f5c','#efe2d2'); [m.cil(-.55+i*.22,cy-r*.92-.45,.05,.03,1.9,'#262a40',5) for i in range(6)]
    if patio:
        m.torno(0,cy,H,[(1.6,0),(1.5,2.2)],8,P,rot=.39); [m.caixa(math.cos(a)*1.5,cy+math.sin(a)*1.5,H+2.2,.35,.35,.4,P) for a in[.785*i for i in range(8)]]
        for s in(-1,1):
            L=w/2-r; m.caixa(s*(r+L/2),cy,0,L,.8,2.6,P); [m.caixa(s*(r+L*(i+.5)/9),cy-.25,2.6,L/18,.3,.35,esc(P,1.1)) for i in range(9)]; m.caixa(s*(w/2-.3),cy/2,0,.8,cy,2.6,P); m.caixa(s*(w/2-.3),0,0,1.1,1.1,3.2,esc(P,1.05))
def grade(m,w,h,cor='#3a4468',pilar=None,passo=.35,vao=None):   # vao = largura do portão aberto no meio (cerca comprida sempre tem: por ali se passa)
    vao=(2.6 if w>12 else 0) if vao is None else vao; hh=h
    def lance(x0,x1): n=max(1,int((x1-x0)/passo)); [(m.cil(x0+(x1-x0)*i/n,0,0,.035,hh*.9,cor,5),m.cil(x0+(x1-x0)*i/n,0,hh*.9,.06,hh*.1,cor,4,r1=0)) for i in range(n+1)]; [m.caixa((x0+x1)/2,0,hh*z,x1-x0,.05,.06,cor) for z in(.2,.75)]
    if vao:
        for s in(-1,1):
            lance(*sorted((s*w/2,s*vao/2))); m.caixa(s*(vao/2+.02),0,0,.24,.24,hh*1.12,esc(cor,.9)); m.bola(s*(vao/2+.02),0,hh*1.2,.15,'#e0b050',sub=1)
            m.entra(s*vao/2,.05,0,rz=s*78); L=vao/2-.1; lx=lambda q:-s*q; [m.cil(lx(.12+q*.3),0,.12,.03,hh*(.72+.05*q),cor,5) for q in range(int(L/.3)+1)]; [m.caixa(lx(L/2),0,hh*z,L,.05,.07,cor) for z in(.16,.7)]; m.sai()   # folhas abertas para dentro
    else: lance(-w/2,w/2)
    if pilar: [ (m.caixa(s*w/2,0,0,.7,.7,hh*1.1,pilar),m.caixa(s*w/2,0,hh*1.1,.9,.9,.16,esc(pilar,1.15))) for s in(-1,1)]
def moinho(m,w,h):
    m.torno(0,1.9,0,[(1.9,0,'#8d93b8'),(1.75,1.5,'#8d93b8'),(1.65,1.55,'#8a4a34'),(1.15,h*.62,'#a85a3c')],8,'#8a4a34',rot=.39); m.ponta4(0,1.9,h*.62,2.4,2.4,h*.2,'#4a5688',.3,8,.39); porta(m,0,.1,1.0,1.7,'#7a4a28'); janela(m,0,.42,h*.34,.5,.6); m.torno(0,1.9,h*.36,[(1.7,0),(1.75,.1)],8,ESC)
def helices(m,w,h):   # giram no jogo (nó "gira")
    r=w*.5
    for i in range(4):
        m.entra(0,0,0,ry=45+90*i); m.caixa(0,0,0,.12,.1,r,ESC); m.caixa(.32,-.02,r*.2,.62,.04,r*.78,'#cdb98c'); [m.caixa(.32,-.05,r*(.2+.13*j),.64,.05,.05,ESC) for j in range(7)]; m.sai()
    m.entra(0,-.05,0,rx=90); m.cil(0,0,-.1,.22,.3,ESC,8); m.sai()
def celeiro(m,w,h): W=w*.8; H=h*.42; d=4.2; tabuas(m,0,d/2,0,W,d,H,'#a4502e',9,'y'); m.telhado(0,d/2,H,W,d,h*.45,'#4a5c8c',.4,'y','#a4502e',.14,5,VIGA); [m.caixa(s*.62,-.08,0,1.15,.1,1.9,'#8a5a34') for s in(-1,1)]; [m.tubo([(s*.62-.5,-.15,.1),(s*.62+.5,-.15,1.8)],.05,'#d8b078',4) for s in(-1,1)]; m.caixa(0,-.1,2.0,2.6,.14,.14,'#d8b078'); m.caixa(0,-.05,H+.35,.8,.1,.7,'#2a1c18'); [m.caixa(s*W/2,-.02,0,.16,.16,H,'#d8b078') for s in(-1,1)]
def telheiro(m,w,h,feno=True):
    d=2.4; W=w*.86; [m.caixa(x*W/2,y,0,.16,.16,h*.55,ESC) for x in(-1,1) for y in(0,d)]; m.telhado(0,d/2,h*.55,W,d,h*.3,'#4a5688',.3,'x',None); tabuas(m,0,d,0,W,.12,h*.5,'#8a4a30',3)
    if feno: m.bola(0,d*.5,0,W*.4,'#d8b04c',ry=.9,rz=.8,jit=.4,sub=2,corte=0); m.caixa(0,.05,0,W,.12,.5,'#8a5232')
def galinheiro(m,w,h): W=w*.8; [m.caixa(x*W*.42,y,0,.14,.14,1.0,ESC) for x in(-1,1) for y in(.2,1.7)]; tabuas(m,0,.95,.9,W,1.8,h*.38,'#a4603a',5,'y'); m.placa([(-W*.6,-.3,.9+h*.36),(W*.6,-.3,.9+h*.36),(W*.6,2.2,.9+h*.55),(-W*.6,2.2,.9+h*.55)],'#4a5688',.16); m.caixa(0,.02,1.0,.7,.06,.8,'#2a1c18'); [m.caixa(0,-.15-.25*i,.75-.22*i,.7,.22,.08,'#8a5a34') for i in range(4)]
def farol(m,w,h):
    r=1.25; m.torno(0,1.6,0,[(r*1.45,0,'#b48a6c'),(r*1.4,.8,'#b48a6c')],12,'#b48a6c'); n=5
    for i in range(n): z=.8+i*(h*.62-.8)/n; t=i/n; m.torno(0,1.6,z,[(r*(1-.35*t),0),(r*(1-.35*(t+1/n)),(h*.62-.8)/n)],12,'#c8342e' if i%2==0 else '#f4efe6')
    z=h*.62; m.torno(0,1.6,z,[(r*.95,0),(r*.95,.14)],12,'#2a3050'); [m.cil(math.cos(a)*r*.88,1.6+math.sin(a)*r*.88,z+.14,.03,.4,'#2a3050',4) for a in[.523*i for i in range(12)]]; m.brilho=1; m.cil(0,1.6,z+.14,.5,.9,'#ffe08a',10); m.brilho=0; [m.cil(math.cos(a)*.55,1.6+math.sin(a)*.55,z+.14,.04,.95,'#2a3050',4) for a in[1.047*i for i in range(6)]]; m.cil(0,1.6,z+1.05,.8,.8,'#c8342e',12,r1=.05); m.bola(0,1.6,z+1.9,.12,OURO); porta(m,0,-.2,.9,1.5,'#7a4a28')
def poste(m,h): m.torno(0,0,0,[(.24,0),(.24,.2),(.1,.3),(.06,.4),(.05,h*.72)],8,'#333a58'); m.brilho=1; m.torno(0,0,h*.74,[(.11,0),(.17,h*.13)],6,'#ffd878'); m.brilho=0; [m.tubo([(math.cos(a)*.12,math.sin(a)*.12,h*.73),(math.cos(a)*.19,math.sin(a)*.19,h*.88)],.018,'#333a58',4) for a in[1.047*i for i in range(6)]]; m.torno(0,0,h*.72,[(.15,0),(.15,.04)],6,'#333a58'); m.torno(0,0,h*.88,[(.24,0),(.1,.12),(.02,.28)],6,'#333a58')
def fonte(m,w,h,anjo=False):
    r=w*.48; m.entra(0,r*.8,0,e=(1,.82,1)); m.torno(0,0,0,[(r,0,'#e8dcc4'),(r,.5,'#e8dcc4'),(r*.88,.5,'#f6eddc'),(r*.88,.3,'#e8dcc4')],20,'#e8dcc4'); m.brilho=.41; m.cil(0,0,.3,r*.88,.06,'#2f8fb4',28,topo='#3f9fc0'); m.brilho=0; m.torno(0,0,.3,[(.3,0),(.2,.5),(.24,.9),(1.0,1.15),(1.05,1.25),(.3,1.2),(.16,1.3),(.18,h*.42),(.55,h*.46),(.58,h*.5),(.1,h*.49)],12,'#c2cede'); m.sai()
    m.brilho=.41; m.vento=.12   # .41 = água correndo (o shader faz as listras descerem)
    m.cil(0,r*.8,h*.49,.50,.03,'#8fd0e8',14,topo='#b8e6f4')
    for i in range(12):
        a=.5236*i; c,s=math.cos(a),math.sin(a)*.82; R=r*(.70 if i%2 else .56); z0=h*.51; zt=.36; up=h*(.17 if i%2 else .25); Q=[]
        for k in range(11): t=k/10; Q.append((c*R*t,r*.8+s*R*t,z0+up*4*t*(1-t)-(z0-zt)*t*t))
        m.tubo(Q,[.020+.022*math.sin(math.pi*min(1,k/10*1.15))**.6*(1-.35*k/10) for k in range(11)],'#a9dcee',7,False)
        x,y,_=Q[-1]
        for k in range(5): b=1.257*k+i; m.bola(x+math.cos(b)*.09,y+math.sin(b)*.08,.40+.05*(k%3),.022,'#f0fbff',sub=0)
        m.torno(x,y,.365,[(.06,0),(.15,.012),(.17,0)],10,'#bfe6f2')
    m.tubo([(0,r*.8,h*.5),(0,r*.8,h*.64),(0,r*.8,h*.76)],[.05,.045,.012],'#e6f8fd',7)
    m.brilho=m.vento=0
def bica(m,w,h): m.caixa(0,.4,0,w*.7,.4,h*.95,'#c2cede',tx=.8); cranio(m,0,.05,h*.6,w*.2,'#d8e2ee','#7f8ca8'); m.brilho=.41; m.vento=.1; m.tubo([(0,-.15,h*.6),(0,-.35,h*.45),(0,-.4,.3)],[.09,.1,.12],'#7fd4ff',6); m.brilho=m.vento=0; m.torno(0,-.4,0,[(w*.42,0),(w*.48,.35),(w*.4,.35),(w*.38,.2)],14,'#c2cede'); m.cil(0,-.4,.2,w*.38,.05,'#4fa8e0',14)
def bancomarmore(m,w,h,asas=False,x=0):
    cor='#cbd8ea'; m.entra(x,.2,0); [ (m.caixa(s*w*.44,0,0,.22,.7,h*.38,cor),m.cil(s*w*.46,.25,0,.1,h*.72,cor,7),m.bola(s*w*.46,.25,h*.75,.13,cor),m.bola(s*w*.44,-.25,h*.42,.17,cor)) for s in(-1,1)]; m.caixa(0,0,h*.3,w*.9,.7,.12,cor); m.caixa(0,0,h*.36,w*.82,.62,.06,'#a8323c' if not asas else cor); m.caixa(0,.28,h*.36,w*.88,.1,h*.28,'#a8323c' if not asas else cor); m.perfil([(-w*.45,h*.62),(w*.45,h*.62),(w*.3,h*.74),(0,h*.84),(-w*.3,h*.74)],.22,.36,cor)
    if asas:
        for s in(-1,1): [m.tubo([(0,.2,h*.62),(s*w*(.1+.05*i),.12,h*(.75-.04*i)),(s*w*(.12+.05*i),.08,h*(.42-.03*i))],[.06,.07,.01],esc(cor,1.05),4) for i in range(6)]
    m.sai()
def vasofloreira(m,w,h): m.torno(0,0,0,[(w*.22,0),(w*.26,h*.12),(w*.2,h*.2),(w*.34,h*.42),(w*.4,h*.48)],10,'#d8c8ac'); arb=[m.bola(math.cos(a)*w*.2,math.sin(a)*w*.2,h*.66,w*.26,'#3f8f3a',rz=h*.2,jit=.25,cima='#6cc04e') for a in(0,1.57,3.14,4.71)]; [flor_ponto(m,math.cos(a)*w*.4,math.sin(a)*w*.4,h*z,.09,'#ee5a4a') for a,z in((3.6,.7),(4.7,.62),(5.8,.72),(4.2,.86),(5.3,.9),(1.5,.8))]
def flor_ponto(m,x,y,z,r,cor): m.bola(x,y,z,r,cor,sub=0); m.bola(x*1.12,y*1.12,z+r*.3,r*.5,'#ffd84a',sub=0)
def pier(m,w,h,esq=False):   # âncora no canto de cima: x 0..w, y 0..-h  (Tiled)
    def deck(x0,y0,ww,hh):
        n=int(hh/.4); [m.caixa(x0+ww/2,-(y0+hh*(i+.5)/n),.10,ww,hh/n*.93,.12,esc('#a4785a',.9+.05*(i*3%5))) for i in range(n)]
        for i in range(int(ww/2)+1):
            for yy in(y0,y0+hh): m.cil(x0+min(ww,i*2),-yy,-1.0,.14,1.55,'#6b4632',7,topo='#9a7050')
    deck(1.2,4.2,15.4,8.0); deck(16.6,6.2,5.4,3.4); deck(5.5,12.2,3.4,5.0)
    for x,y,rz in((25.2,4.6,-20),(12.2,15.6,10)): m.entra(x,-y,.0,rz=rz); bote(m,4.4,1.7); m.sai()
    m.cil(12.2,-15.6,.3,.07,3.4,ESC,6); m.vento=.2; m.placa([(12.3,-15.6,.9),(14.2,-15.7,1.1),(12.3,-15.6,3.5)],'#e8dcc0',.03); m.vento=0
def bote(m,L,W,cor='#8a5230',ossada=False):
    n=9; ant=None
    for i in range(n): 
        t=i/(n-1)*2-1; b=W/2*math.sqrt(max(.02,1-abs(t)**2.6)); s=.28*abs(t)**2.5; an=[m.P((t*L/2,-b,.62+s)),m.P((t*L/2,-b*.72,.12+s)),m.P((t*L/2,0,-.05+s)),m.P((t*L/2,b*.72,.12+s)),m.P((t*L/2,b,.62+s))]
        if ant and not (ossada and i%2): m.faixa(ant,an,esc(cor,.92+.1*(i%2)),False); m.faixa(an,ant,esc(cor,.75),False)
        ant=an
    if not ossada: [m.caixa(x*L*.22,0,.36,.3,W*.8,.06,'#a87444') for x in(-1,.2,1)]; m.tubo([(-L*.1,-W*.7,.5),(L*.25,-W*1.1,.15)],.03,'#c99a62',4)
def igl(m,w,h): m.bola(0,w*.4,0,w*.46,'#dfeaf5',rz=h*.85,sub=2,corte=0); [m.torno(0,w*.4,h*.85*z,[(w*.465*math.sqrt(1-z*z),0),(w*.465*math.sqrt(1-z*z),.05)],20,'#b4c8dc') for z in(.2,.4,.6,.8)]; m.entra(0,-.25,0,rx=90); m.cil(0,0,-.7,.95,1.0,'#cfdeee',12); m.cil(0,0,.28,.66,.05,'#22303f',12); m.sai()
def tipi(m,w,h,cor,cor2): n=10; m.entra(0,w*.35,0); [m.tubo([(math.cos(6.283*i/n)*w*.45,math.sin(6.283*i/n)*w*.45,0),(-math.cos(6.283*i/n)*.25,-math.sin(6.283*i/n)*.25,h)],.05,ESC,4) for i in range(n)]; m.cil(0,0,.05,w*.44,h*.85,cor,n,r1=.12); [m.cil(0,0,h*z,w*.44*(1-z)*1.03,h*.05,cor2,n,r1=w*.44*(1-z-.05)*1.03) for z in(.25,.55)]; m.placa([(-.5,-w*.44,.02),(.5,-w*.44,.02),(0,-w*.27,1.7)],'#1c1614',.04); m.sai()
def piramide(m,w,h): n=5; S='#d8a24a'; [m.caixa(0,w*.42,h*.13*i,w*(.95-.14*i),w*(.85-.13*i),h*.13,esc(S,.92+.05*i)) for i in range(n)]; m.caixa(0,w*.0,0,1.5,.8,2.0,'#8a6a3c'); m.caixa(0,-w*.04,0,1.0,.8,1.6,'#1c1410'); [m.caixa(0,-.5-.25*i,0,1.6,.3,.3-.09*i,'#e8c078') for i in range(3)]; m.bola(0,w*.3,h*.78,w*.17,'#e8b84a',rz=h*.15,sub=2); m.torno(0,w*.33,h*.62,[(w*.3,0,'#2f64a8'),(w*.24,h*.18,'#e8b84a'),(w*.12,h*.36,'#2f64a8')],10,'#e8b84a'); m.caixa(0,w*.12,h*.78,.18,.2,.35,'#c8902c'); [m.bola(s*.3,w*.15,h*.84,.1,'#141018') for s in(-1,1)]; [estat(m,s*w*.42,-.1) for s in(-1,1)]
def estat(m,x,y): m.entra(x,y,0); m.torno(0,0,0,[(.35,0),(.3,1.2),(.36,1.5),(.1,2.0)],8,'#d8a24a'); m.sai()
def casa_cogumelo(m,w,h): m.torno(0,1.4,0,[(1.1,0),(.85,h*.3),(1.0,h*.45)],10,'#cdbb98'); m.torno(0,1.4,h*.42,[(1.0,0,'#a88a6a'),(2.7,.1,'#a88a6a'),(2.8,.35,'#6a3f8a'),(2.2,1.3,'#8a4a9a'),(.9,2.0,'#a85a8a'),(0,2.2,'#a85a8a')],14,'#6a3f8a'); porta(m,0,.45,.9,1.5,'#7a4a28','#5a3520'); [m.tubo([(s*.8,.3,h*.62),(s*1.8,.3,h*.8),(s*2.4,.2,h*.95)],[.14,.1,.001],'#6b4630',5) for s in(-1,1)]; cranio(m,0,-.5,h*.6,.42); escadinha(m,.9,1.2)
def casa_arvore(m,w,h):
    t=tronco(m,h*.55,.95,'#6b4630',.1,10); [galho(m,(0,0,h*(.35+.07*i)),1.05*i,.6,w*.42,.26,'#6b4630',2,.5) for i in range(6)]; m.torno(0,.2,h*.32,[(1.5,0,'#8a5a34'),(1.6,.12,'#8a5a34'),(1.2,.14,'#a87a4a'),(1.2,1.6,'#a87a4a')],10,'#a87a4a'); m.torno(0,.2,h*.32+1.6,[(1.9,0,'#5a4a9a'),(1.4,.9,'#6a5ab0'),(0,1.9,'#7a6ac8')],10,'#5a4a9a'); porta(m,0,-1.05,.8,1.0,'#c8923c','#5a3520') if 0 else None; m.entra(0,-1.0,h*.32+.14); porta(m,0,0,.8,1.3,'#c8923c','#5a3520',False); m.sai(); [m.caixa(0,-1.6-.32*i,h*.32-.33*(i+1),.95,.34,.1,'#8a5a34') for i in range(7)]; cranio(m,.7,-1.5,h*.32+1.7,.25); m.brilho=1; [m.bola(x,y,z,.13,'#58e0c8') for x,y,z in((2.4,-.6,h*.5),(-2.5,-.4,h*.62),(-1.8,-.9,h*.4))]; m.brilho=0
def casa_oca(m,w,h): tipi(m,w*.72,h*.72,'#8a3040','#4a3a7a'); [m.tubo([(0,2,h*.55),(math.cos(a)*1.2,2+math.sin(a)*.5,h*.95)],[.12,.001],'#5a3520',5) for a in(.4,1.2,2,2.8)]; [cranio(m,s*1.0,-.3,1.2,.22) for s in(-1,1)]
def cabana_bruxa(m,w,h): tronco(m,1.5,1.0,'#6b3f26',.0,9); m.caixa(0,.3,1.3,w*.62,2.0,1.7,'#7a5a3c'); tabuas(m,0,.3,1.3,w*.64,2.04,1.7,'#8a6844',6,'y'); m.torno(0,.3,3.0,[(w*.5,0,'#5a7a34'),(w*.42,.5,'#6a8f3c'),(w*.26,1.4,'#5a7a34'),(w*.1,2.4,'#6a8f3c'),(.05,3.1,'#6a8f3c')],12,'#6a8f3c'); m.tubo([(0,.3,h*.93),(.3,.3,h*.99),(.55,.3,h*.93)],[.16,.12,.02],'#6a8f3c',5); m.entra(0,-.75,1.3); porta(m,-.3,0,.8,1.3,'#5a3520','#3a2418',False); m.sai(); janela(m,.8,-.74,1.9,.45,.5,ESC,'#58e0c8'); cranio(m,1.3,-.85,2.4,.18); chamine(m,w*.3,.5,3.2,5.0,.2); [m.caixa(-.3,-1.0-.3*i,1.2-.3*(i+1),.9,.3,.1,MAD) for i in range(4)]
def casa_toco(m,w,h): m.torno(0,1.8,0,[(w*.48,0),(w*.4,h*.22),(w*.3,h*.5),(w*.24,h*.74)],10,'#7a4630'); m.cil(0,1.8,h*.74,w*.24,.06,'#d8b48a',10); [m.cil(math.cos(a)*w*.2,1.8+math.sin(a)*w*.2,h*.7,.2,h*.26,'#7a4630',5,r1=0) for a in[.785*i for i in range(8)]]; m.entra(0,-.35,0); porta(m,0,0,1.0,1.5,'#2f8a5a','#4a2a1c'); m.sai(); [flor_ponto(m,math.cos(a)*w*(.45-.05*i),1.8+math.sin(a)*w*(.45-.05*i),.6+.6*i,.12,c) for i,(a,c) in enumerate(((4,'#e84a3c'),(5.2,'#f0c03c'),(4.4,'#e86a9a'),(5.5,'#3c8ae8'),(4.8,'#f0f0f0')))]
def casa_trilobita(m,w,h): m.torno(0,2.1,0,[(w*.42,0,'#e8e0d0'),(w*.42,h*.3,'#e8e0d0')],12,'#e8e0d0'); m.bola(0,2.1,h*.3,w*.48,'#2a2c38',rz=h*.62,sub=2,corte=0,cima='#8a2c3c'); [m.torno(0,2.1,h*(.34+.13*i),[(w*(.49-.05*i),0),(w*(.47-.055*i),.12)],14,('#5a9a44','#c8a03c','#a8323c')[i%3]) for i in range(4)]; [m.tubo([(s*w*.3,.4,h*.45),(s*w*.52,-.1,h*.6),(s*w*.45,-.2,h*.95)],[.14,.1,.001],'#1c1c24',5) for s in(-1,1)]; porta(m,0,.05,1.0,1.4,'#2a1c18','#a8323c'); [m.brilho.__class__ and m.bola(s*.7,-.2,h*.5,.2,'#e8c84a') for s in(-1,1)]
def caverna(m,w,h): m.bola(0,1.6,0,w*.45,'#a49a80',rz=h*.8,jit=.35,sub=2,corte=0,cima='#c8bfa0'); m.perfil([(-.8,0),(.8,0),(.7,1.4),(0,1.9),(-.7,1.4)],-.75,-.3,'#16120f'); [m.bola(s*.75,-.55,h*.52,.32,'#241c18',ry=.2) for s in(-1,1)]; [copa(m,(s*w*.4,1.2,h*.75),1.0,.8,'#2f7a58','#4faa74',5) for s in(-1,1)]; [m.tubo([(s*1.2,.6,0),(s*w*.42,1.0,h*.7)],[.2,.1],'#6b4630',6) for s in(-1,1)]
def palacio(m,w,h): 
    c='#6fc0f4'; k='#c8ecff'; m.brilho=.2
    for x,y,r,hh in((0,1.2,.75,h),(-1.2,.6,.4,h*.68),(1.2,.6,.4,h*.68),(-.7,.1,.3,h*.5),(.7,.1,.3,h*.5)): m.torno(x,y,0,[(r*1.1,0),(r,hh*.6)],6,c); m.cil(x,y,hh*.6,r*1.2,hh*.4,k,6,r1=0); [m.caixa(x,y-r*.9,hh*(.2+.2*i),r*.4,.1,hh*.1,'#2f6cc0') for i in range(2)]
    m.brilho=0; porta(m,0,-.15,.7,1.2,'#2f6cc0','#c8ecff'); [m.bola(math.cos(a)*1.8,.6+math.sin(a)*1.2,0,.5,'#f2f8ff',rz=.3) for a in[.785*i for i in range(8)]]
