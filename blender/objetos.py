# OBJETOS SOLTOS DO JOGO: plantações (44 culturas × fases), cercas e peças da fazenda, pesca, saco de item no chão, bala de canhão,
# redemoinho, portão e corrimão das masmorras → assets/modelos/props/objetos.glb + dados/objetos3d.json (nome → pacote, altura)
#   python blender/objetos.py
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from salas import *
from predios import *
import natureza as nt
limpar(); D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); IDX={}; TT=0
def ob(n,f,ao=.3):
    global TT
    m=Malha(n); f(m)
    if ao: m.ao(ao)
    P=[tuple(v) for v in m.v]; o=m.objeto(n); TT+=m.tris(); xs,ys,zs=zip(*P); IDX[n]=['objetos',round(max(zs),2),round(min(xs),2),round(max(xs),2),round(min(-y for y in ys),2),round(max(-y for y in ys),2)]
V1,V2='#4c9a3c','#7ac850'; TERRA='#7a4a30'
def terra(m,r=.36): m.bola(0,0,0,r,TERRA,rz=.07,jit=.2,sub=1)
def broto(m,c=V2,n=4,h=.25): terra(m,.26); [m.folha((0,0,.02),6.28*i/n+.4,h,.12,esc(c,1+.1*(i%2)),1.3,.5,3) for i in range(n)]
def frutos(m,cor,n,r,rx,z0,z1,alongado=1,brilho=0):
    m.brilho=brilho
    for i in range(n): a=2.4*i; q=rx*(.75+.3*(i%3)/2); z=z0+(z1-z0)*((i*.37)%1); m.bola(math.cos(a)*q,math.sin(a)*q,z,r,esc(cor,R(m,.9,1.12)),rz=r*alongado,sub=1)
    m.brilho=0
def folhuda(m,h,rx,n,cor,c2,larg=.16):   # pé com caule e folhas em volta
    terra(m); m.tubo([(0,0,0),(.03,.02,h*.5),(0,0,h)],[.035,.025,.012],esc(cor,.8),5)
    for i in range(n): t=(i+1)/n; m.folha((0,0,h*(.12+.8*t)),2.4*i,rx*(1.1-.55*t),larg,cor if i%2 else c2,.7,.5,3,.5)
def estaca(m,f,fr=None,cor='#3f8a40'):   # uva, lúpulo
    terra(m); m.cil(0,0,0,.035,1.15,'#6a3a28',6); n=[5,14,26][f]
    for i in range(n): t=i/n; a=2.4*i; z=.08+[.3,.75,.95][f]*t; m.folha((math.cos(a)*.05,math.sin(a)*.05,z),a,[.2,.24,.3][f],.17,esc(cor,R(m,.85,1.25)),.5,.7,2,.4)
    if f==2 and fr: [[m.bola(math.cos(a)*.27+R(m,-.05,.05),math.sin(a)*.27+R(m,-.05,.05),z-.05*k,.052*(1-.12*k),esc(fr,R(m,.85,1.2)),sub=1) for k in range(4) for _ in range(2)] for a,z in((.3,.62),(1.9,.85),(3.4,.55),(4.8,.8),(5.6,.4))]
def gramas(m,h,n,cor,sp=.14): terra(m); [m.folha((R(m,-sp,sp),R(m,-sp,sp),0),6.28*i/n,h*R(m,.75,1.05),.07,esc(cor,R(m,.85,1.2)),1.25,.45,4,.8) for i in range(n)]
def milho(m,f,espiga=True): h=[.45,.95,1.25][f]; folhuda(m,h,.55,[5,10,14][f],V1,V2,.12); f==2 and espiga and [m.torno(math.cos(a)*.1,math.sin(a)*.1,z,[(.02,0),(.075,.07),(.06,.22),(0,.32)],7,'#ffc84a') for a,z in((.5,.5),(2.6,.65),(4.4,.42))]; f==2 and m.torno(0,0,h,[(.03,0),(.08,.1),(0,.3)],5,'#e8d080')
def espigas(m,f,cor,verde): gramas(m,[.3,.55,.7][f],[7,12,16][f],verde if f<2 else mix(verde,cor,.4)); f==2 and [(lambda x,y,h:(m.tubo([(x*.5,y*.5,0),(x,y,h)],[.012,.01],cor,4),m.torno(x,y,h,[(.015,0),(.045,.07),(.035,.18),(0,.26)],5,cor)))(R(m,-.26,.26),R(m,-.2,.2),R(m,.5,.7)) for _ in range(9)]
def rosetas(m,f,cor,c2,miolo=None): terra(m); r=[.2,.33,.42][f]; [m.folha((0,0,.05),6.28*i/8+.4*k,r*(1.05-.22*k),.24,mix(cor,c2,k/3),.5+.4*k,.7-.15*k,3,.3) for k in range(3) for i in range(8)]; f==2 and m.bola(0,0,.2,.2,miolo or c2,rz=.17,jit=.12,sub=2)
def rasteira(m,f,fr,al=1,rf=.16,folha=V1): terra(m); n=[5,10,14][f]; [m.folha((R(m,-.1,.1),R(m,-.1,.1),.06),2.4*i,[.22,.36,.45][f],.24,esc(folha,R(m,.85,1.3)),.55,.7,3,.3) for i in range(n)]; f==2 and [m.bola(x,y,rf*.8,rf*(al if al>1 else 1),fr,ry=rf,rz=rf*.85,sub=2) for x,y in(((.0,-.2),) if rf>.2 else ((-.2,-.24),(.24,-.15),(.02,-.34)))]
def raiz(m,f,cor,folha=V1): gramas(m,[.2,.32,.42][f],[4,6,9][f],folha,.05); f>0 and m.torno(0,0,-.05,[(.05,0),(.1+.04*(f==2),.06),(.05,.13)],9,cor)
def florg(m,f,pet,mi): folhuda(m,[.3,.6,.85][f],.32,[4,7,8][f],V1,V2,.17); f==1 and [m.bola(x,0,.62-abs(x)*.4,.08,mix(pet,V2,.4)) for x in(-.12,.12)]; f==2 and [(m.entra(x,-.05,z,rx=68),[m.placa([(math.cos(a)*.08,math.sin(a)*.08,0),(math.cos(a-.2)*.2,math.sin(a-.2)*.2,.02),(math.cos(a)*.27,math.sin(a)*.27,0),(math.cos(a+.2)*.2,math.sin(a+.2)*.2,.02)],esc(pet,1+.1*(k%2)),.015) for k,a in enumerate([6.2832*i/12 for i in range(12)])],m.cil(0,0,-.01,.12,.06,mi,12),m.sai()) for x,z in((-.1,.95),(.24,.66))]
def cogs(m,f,ch,cb,pin=None,br=0): terra(m,.34); L=[((0,0,.16,.07),),((-.08,0,.2,.1),(.12,-.06,.15,.08)),((-.12,.04,.36,.19),(.14,-.02,.27,.15),(.0,-.2,.18,.1))][f]; [cogumelo(m,x,y,h,r,ch,cb,None,pin if f==2 else None,.6,0,br if f==2 else 0) for x,y,h,r in L]
def erva(m,f,fn): broto(m,V1) if f==0 else fn(m,f)
def moitao(m,f,fr=None,cor=V1,c2=V2): terra(m); w,h=[(.45,.4),(.7,.62),(.85,.75)][f]; arbusto(m,w,h,cor,c2,None,[4,6,8][f]); f==2 and fr and frutos(m,fr,12,.05,w*.42,h*.25,h*.85)
C_={
'UVA':lambda m,f:estaca(m,f,'#7a3ab0'),'LUPULO':lambda m,f:estaca(m,f,'#b8d868'),'PIMENTA':lambda m,f:(folhuda(m,[.3,.5,.75][f],.35,[4,7,10][f],V1,V2,.13),f==2 and [m.torno(math.cos(2.4*i)*.24,math.sin(2.4*i)*.24,.2+.07*i,[(0,-.0),(.035,.1),(.04,.17),(.015,.2)],6,'#f03a2a') for i in range(8)]),
'COUVE_FLOR':lambda m,f:rosetas(m,f,V1,V2,'#f8f4e4'),'REPOLHO':lambda m,f:rosetas(m,f,'#3f8a4a','#a0dc78'),'FEIJAO':lambda m,f:(folhuda(m,[.3,.6,.95][f],.34,[4,8,16][f],V1,V2,.18),f==2 and [m.torno(math.cos(2.4*i)*.27,math.sin(2.4*i)*.27,.2+.08*i,[(0,0),(.028,.05),(.028,.18),(0,.24)],5,'#b8e060') for i in range(8)]),
'PEPINO':lambda m,f:rasteira(m,f,'#4a9a30',1.9,.11),'ABOBORA':lambda m,f:(rasteira(m,f,'#f09a30',1,.3,'#5a9a3a'),f==2 and m.cil(0,-.2,.46,.035,.1,'#5a7a30',5)),'ABACAXI':lambda m,f:(gramas(m,[.3,.42,.6][f],[8,12,18][f],'#3f8a50',.06),f==2 and (m.torno(0,0,.12,[(.1,0),(.15,.12),(.13,.27),(.05,.33)],9,'#e8a030'),[m.folha((0,0,.44),6.28*i/6,.2,.07,V1,1.3,.4,3) for i in range(6)])),
'TRIGO':lambda m,f:espigas(m,f,'#f0c04a','#8ac04a'),'ARROZ':lambda m,f:espigas(m,f,'#f0e4a8','#4aa850'),'GIRASSOL':lambda m,f:florg(m,f,'#ffc830','#6a3a1c'),'FLORES':lambda m,f:florg(m,f,'#f070d8','#5a2a5a'),'MILHO':milho,'CENOURA':lambda m,f:raiz(m,f,'#ff8a2a'),'BETERRABA':lambda m,f:raiz(m,f,'#c02a5a','#6ab84a'),'BATATA':lambda m,f:(moitao(m,f),f==2 and [m.bola(x,y,.05,.09,'#d8a868',rz=.07) for x,y in((-.3,-.25),(.28,-.28),(.05,-.36))]),
'TOMATE':lambda m,f:(folhuda(m,[.4,.75,.9][f],.34,[5,10,14][f],V1,V2,.15),f==2 and frutos(m,'#f03a2a',9,.085,.22,.2,.85)),'ALGODAO':lambda m,f:(moitao(m,f),f==2 and frutos(m,'#ffffff',14,.085,.29,.2,.62)),'LINHO':lambda m,f:(gramas(m,[.3,.55,.75][f],[7,12,18][f],'#5aa860'),f==2 and frutos(m,'#6a9af0',10,.05,.24,.5,.72)),'FRUTAS':lambda m,f:moitao(m,f,'#f0384a'),'ERVAS':lambda m,f:(rosetas(m,f,'#2f8a5a','#8ae0a0'),f==2 and frutos(m,'#d8ff90',5,.05,.2,.3,.4,1,.5)),
'ANCESTRAL':lambda m,f:(rosetas(m,f,'#2a7a6a','#58d8b0','#ffe890'),f==2 and brilhos('#ffe890',6)(m,type('E',(),dict(fw=26,fh=32)))),'COGUMELO':lambda m,f:cogs(m,f,'#8a4a34','#e8d0a8'),'COGUMELO_BRANCO':lambda m,f:cogs(m,f,'#f0ece0','#d8ccb8'),
'ERVA_ERVA_DOURADA':lambda m,f:erva(m,f,lambda m,f:(gramas(m,.4*f,6*f,V1,.05),f==2 and [m.folha((0,0,.1),1.05*i,.6,.13,'#ffb850',1.4,.25,3) for i in range(6)])),'ERVA_GINSENG':lambda m,f:erva(m,f,lambda m,f:(folhuda(m,.25*f,.28,4*f,V1,V2,.16),f==2 and m.torno(0,0,-.02,[(.14,0),(.1,.1),(.03,.16)],7,'#e8c088'))),'ERVA_MIOSOTIS':lambda m,f:erva(m,f,lambda m,f:(folhuda(m,.3*f,.24,5*f,V1,V2,.1),f==2 and flor(m,.6,.65,'#58b0f8','#ffe860',V1,5,5,.13))),
'ERVA_COGUMELO_RUBRO':lambda m,f:erva(m,f,lambda m,f:cogs(m,f,'#c82a2a','#f0d8a8','#ffe8c0')),'ERVA_ALGODAO_SEDA':lambda m,f:erva(m,f,lambda m,f:(folhuda(m,.3*f,.3,5*f,'#7a9a4a','#a8c068',.08),f==2 and frutos(m,'#fff0c8',10,.09,.24,.3,.7))),'ERVA_RAIZ_SOMBRIA':lambda m,f:erva(m,f,lambda m,f:(folhuda(m,.3*f,.32,5*f,'#2a4a44','#3f6a5a',.17),f==2 and [m.tubo([(0,0,.05),(math.cos(a)*.3,math.sin(a)*.3,.02)],[.05,.01],'#3a2a3a',5) for a in(0,1.3,2.5,3.9,5.2)])),
'ERVA_LIRIO_GLACIAL':lambda m,f:erva(m,f,lambda m,f:(gramas(m,.3*f,5*f,'#2a7a80',.05),f==2 and flor(m,.55,.65,'#78d0ff','#e8ffff','#2a7a80',4,6,.16,.25))),'ERVA_COGUMELO_LUNAR':lambda m,f:erva(m,f,lambda m,f:cogs(m,f,'#4a5ae0','#e0e0f0','#c8d8ff',.35)),'ERVA_FLOR_ARCANA':lambda m,f:erva(m,f,lambda m,f:(folhuda(m,.3*f,.3,5*f,V1,'#3f8a6a',.13),f==2 and flor(m,.5,.65,'#b050f0','#ffe0ff',V1,3,6,.2,.35))),'ERVA_COGUMELO_ETEREO':lambda m,f:erva(m,f,lambda m,f:cogs(m,f,'#e050c8','#f0e0f8','#ffd8ff',.45)),
}
def pe(m,f,n,fn):   # árvore: muda → adulta (f 0..n-1)
    if f==0: return broto(m,V2,5,.3)
    t=[0,.38,.62,1,1][f] if n==5 else [0,.4,.72,1][f]; terra(m,.5); fn(m,1.0+1.2*t,.9+2.0*t,f==n-1)
def frut(cor,v=V1,c=V2): return lambda m,w,h,mad:redonda(m,w,h,v,c,'#8a5a38',cor if mad else None,14,6)
A_={'AMEIXA':frut('#7a50d8','#6aa03a','#a8cc50'),'LIMAO':frut('#ffe040','#3f8f4a','#6ac060'),'MACA':frut('#f0383a'),'CEREJA':frut('#ff3a5a','#2f9a58','#58c878'),'BANANA':lambda m,w,h,mad:(palmeira(m,w*1.1,h*.9,'#5ab040','#98dc60','#9a7a48',False,8,True),mad and [m.tubo([(.16*math.cos(a),.16*math.sin(a),h*.62),(.24*math.cos(a),.24*math.sin(a),h*.54),(.2*math.cos(a),.2*math.sin(a),h*.46)],[.03,.05,.015],'#ffe050',5) for a in[.7*i for i in range(9)]]),'COCO':lambda m,w,h,mad:palmeira(m,w*1.15,h,'#8aa838','#c0d050','#a07a48',mad,11)}
M_={'CARVALHO':frut(None,'#6aa838','#a0d050'),'PINHEIRO':lambda m,w,h,mad:pinheiro(m,w,h*1.15,'#1f8a50','#48c070','#6a4630'),'COQUEIRO':lambda m,w,h,mad:palmeira(m,w*1.15,h,'#4aa840','#8ad860','#a07a48',True,10),'BORDO':frut(None,'#c84a28','#f0883a'),'MUSGOSA':lambda m,w,h,mad:(redonda(m,w,h,'#4a7a28','#80a838','#5a4a30'),mad and heras(m,w*.8,h*.7,'#a8c048',0,16)),'PALMEIRA':lambda m,w,h,mad:palmeira(m,w*1.2,h*1.1,'#28a058','#60d880','#9a6a48',False,13),'CEREJEIRA':frut(None,'#e07a98','#ffb0c4'),'SALGUEIRO':lambda m,w,h,mad:salgueiro(m,w,h,'#5a9a48','#98c868','#6a5038'),'FRUTEIRA':frut('#ffa030','#3f8f4a','#70c858'),'ANCESTRAL':lambda m,w,h,mad:pinheiro(m,w*1.1,h*1.25,'#2a6a7a','#58b0b0','#5a4a58')}
F=json.load(open(D+'/dados/farm.json'))['crops']
for k,c in F.items():
    n=len(c['stages'])
    for f in range(n):
        if k in C_: ob(f'cult_{k}_{f}',lambda m:C_[k](m,f),0)
        elif k in A_: ob(f'cult_{k}_{f}',lambda m:pe(m,f,n,A_[k]))
        else: ob(f'cult_{k}_{f}',lambda m:pe(m,f,n,M_[k.replace('MADEIRA_','')]))
# ---- fazenda
def cercab(m,v):
    if v: m.entra(0,0,0,rz=90)
    [m.caixa(x,0,0,.12,.12,.8,'#f4f0e6') for x in(-.25,.25)]; [m.torno(x,0,.8,[(.07,0),(0,.1)],4,'#ffffff',45) for x in(-.25,.25)]; [m.caixa(0,-.02,z,1.02,.05,.11,'#fffaf0') for z in(.28,.55)]
    if v: m.sai()
ob('cerca_branca_h',lambda m:cercab(m,0)); ob('cerca_branca_v',lambda m:cercab(m,1)); ob('cerca_branca_c',lambda m:(m.caixa(0,0,0,.17,.17,.95,'#f4f0e6'),m.torno(0,0,.95,[(.1,0),(0,.14)],4,'#fff',45) if 0 else m.bola(0,0,1.0,.1,'#ffffff')))
ob('portao_branco',lambda m:([m.caixa(s*1.0,0,0,.18,.18,1.2,'#f4f0e6') for s in(-1,1)],[m.bola(s*1.0,0,1.27,.12,'#ffd860') for s in(-1,1)],[(m.entra(s*.95,0,.0,rz=-s*62),[m.caixa(-s*.42,0,z,.84,.05,.1,'#fffaf0') for z in(.25,.6)],[m.caixa(-s*x,-.03,.15,.08,.04,.7,'#f4f0e6') for x in(.1,.36,.62,.84)],m.sai()) for s in(-1,1)]))
def espant(m): m.cil(0,0,0,.05,1.7,MAD,6); m.caixa(0,0,1.05,1.3,.07,.07,MAD); m.torno(0,0,.65,[(.32,0),(.2,.45),(.12,.6)],8,'#4a6ab0'); [m.torno(s*.2,0,1.1,[(.12,0),(.09,.02)],6,'#4a6ab0') for s in(-1,1)]; [m.tubo([(s*.15,0,1.1),(s*.6,0,1.08)],[.12,.1],'#c84a3a',7) for s in(-1,1)]; [[m.tubo([(s*.6,0,1.08),(s*.78,.05*k,1.08+.05*k)],[.02,.005],'#f0c860',4) for k in(-2,-1,0,1,2)] for s in(-1,1)]; m.bola(0,0,1.5,.24,'#f0902a',rz=.2,sub=2); m.brilho=.8; [m.placa([(s*.1-.05,-.235,1.5),(s*.1+.05,-.235,1.5),(s*.1,-.225,1.58)],'#ffe060',.01) for s in(-1,1)]; m.brilho=0; m.placa([(-.12,-.23,1.43),(.12,-.23,1.43),(.06,-.24,1.38),(-.06,-.24,1.38)],'#3a1c10',.01); m.torno(0,0,1.62,[(.38,0),(.36,.03),(.19,.05),(.15,.24),(0,.3)],10,'#c8963c')
ob('espantalho',espant); ob('placa_fazenda',lambda m:([m.cil(s*.45,0,0,.05,1.0,MAD,6) for s in(-1,1)],m.caixa(0,-.03,.5,1.2,.08,.55,'#c08a50'),m.caixa(0,-.08,.56,1.06,.03,.43,'#e8c890'),espigas(m,2,'#f0c04a','#8ac04a') if 0 else [m.folha((0,-.12,.62),a,.2,.09,'#4c9a3c',1.2,.3,2,0) for a in(.6,1.57,2.5)]))
ob('poco_fazenda',lambda m:(m.torno(0,0,0,[(.95,0),(.95,.75),(1.05,.8),(1.05,.92),(.75,.92),(.75,.3)],14,'#8f98b0'),[m.caixa(math.cos(a)*.93,math.sin(a)*.93,z,.3,.12,.2,esc('#a8b0c4',R(m,.85,1.15))) if 0 else m.bola(math.cos(a)*.93,math.sin(a)*.93,z,.17,esc('#a8b0c4',R(m,.85,1.15)),rz=.12,jit=.2) for z in(.15,.42,.65) for a in[.523*i+z for i in range(12)]],m.cil(0,0,.55,.76,.02,'#3a90d0',14),[m.caixa(s*.88,0,.9,.13,.13,1.3,MAD) for s in(-1,1)],m.telhado(0,0,2.15,2.1,1.3,.6,'#4a5c8c',.2,'x'),m.tubo([(-.88,0,1.9),(.88,0,1.9)],.05,ESC,6),m.tubo([(0,0,1.9),(0,0,1.3)],.02,'#d8c090',4),m.torno(0,0,1.0,[(.14,0),(.18,.28)],9,'#a87444')))
ob('pas_moinho',lambda m:helices(m,4.4,4.4),0)
ob('moinho_fazenda',lambda m:moinho(m,4.1,7.6))
# ---- pesca, itens e mar
ob('boia',lambda m:(m.bola(0,0,.0,.11,'#ffffff',sub=2),m.torno(0,0,.02,[(.112,0),(.09,.06),(.03,.11)],12,'#f03a3a'),m.cil(0,0,.1,.012,.16,'#f03a3a',5)),0)
def peixe(m,c='#4a8ac8',e=1,x=0,y=0,z=0,rz=0): m.entra(x,y,z,rz=rz,e=e); m.bola(0,0,0,.12,c,ry=.34,rz=.15,sub=2,cima=esc(c,.75)); m.placa([(0,.3,0),(0,.52,.17),(0,.46,0),(0,.52,-.15)],esc(c,.8),.02); m.placa([(0,-.05,.13),(0,.15,.24),(0,.2,.1)],esc(c,.8),.015); [m.bola(s*.1,-.2,.04,.028,'#101018') for s in(-1,1)]; m.sai()
ob('peixe',peixe,0); ob('cardume',lambda m:[peixe(m,c,1.1,math.cos(a)*r,math.sin(a)*r,R(m,-.05,.1),math.degrees(a)+180) for a,r,c in((0,.9,'#4a8ac8'),(1.1,.75,'#5a9ad8'),(2.1,.95,'#3a7ab8'),(3.2,.8,'#4a8ac8'),(4.2,.95,'#6aaae0'),(5.3,.75,'#3a7ab8'))],0)
ob('vara',lambda m:(m.tubo([(0,0,0),(0,-.5,.5),(0,-1.15,1.0)],[.035,.025,.008],'#a8743c',6),m.cil(0,-.12,.05,.07,.06,'#5a6070',8)),0)
ob('saco_item',lambda m:(m.torno(0,0,0,[(0,0),(.2,.01),(.29,.1),(.28,.22),(.17,.34),(.08,.4),(.15,.5),(.12,.52),(0,.47)],14,'#8a5a30'),m.torno(0,0,.375,[(.095,0),(.115,.03),(.095,.06)],10,'#f0c848'),m.bola(.1,-.12,.4,.045,'#f0c848',sub=1)),.2)
ob('pacote',lambda m:(caixote(m,0,0,0,.62,.5,.42,'#c8985a'),m.caixa(0,0,.42,.64,.1,.02,'#e8dcc0'),m.caixa(0,-.26,.1,.1,.02,.32,'#e8dcc0'),m.caixa(0,0,0,.1,.54,.45,'#d05a4a')))
ob('bala_canhao',lambda m:m.bola(0,0,0,.2,'#30323c',sub=2,cima='#585c6c'),0)
def redem(m):
    N=56
    for q in range(3):
        a0=6.2832*q/3; A=[];B=[]
        for i in range(N): t=i/(N-1); a=a0+t*7.5; r=2.9*(1-t)**.8+.25; z=-1.6*(t**2.2)+.08; A.append(m.P((math.cos(a)*r,math.sin(a)*r,z))); B.append(m.P((math.cos(a+.12)*(r-.34*(1-t*.6)),math.sin(a+.12)*(r-.34*(1-t*.6)),z-.02)))
        m.brilho=.35; m.faixa(A,B,'#f0fbff',False); m.brilho=0
    m.torno(0,0,-1.7,[(.05,0),(.4,.35),(1.1,1.0),(2.1,1.5),(3.0,1.68)],28,'#2a78b8')
ob('redemoinho',redem,0)
ob('corrimao',lambda m:([m.caixa(x,0,-.3,.09,.09,1.15,'#8a5a34') for x in(-.45,.45)],[m.tubo([(-.5,0,z),(0,0,z-.06),(.5,0,z)],.03,'#d8c090',5) for z in(.8,.45)],m.caixa(0,0,-.16,1.0,.12,.14,'#7a4e2c')),0)
def port_f(m): m.brilho=0; [m.cil(-.5+.25*i,0,0,.055,2.7,'#4a4a5c',6) for i in range(5)]; [m.torno(-.5+.25*i,0,2.7,[(.08,0),(0,.3)],4,'#e0b050') for i in range(5)]; [m.caixa(0,0,z,1.1,.1,.12,'#5a5a70') for z in(.4,1.5,2.4)]; m.brilho=.9; m.bola(0,-.08,1.55,.16,'#ff9a30',sub=1); m.brilho=0
ob('portao_masm',port_f)
def espuma(m,L=2.2):   # rastro em V atrás do barco
    for s in(-1,1):
        A=[m.P((s*(.1+.75*t),t*L,.02)) for t in[i/8 for i in range(9)]]; B=[m.P((s*(.1+.75*t+.3*(1-t)+.04),t*L,.02)) for t in[i/8 for i in range(9)]]; m.brilho=.35; m.faixa(A,B,'#f4fcff',False)
    [m.bola(R(m,-.5,.5),R(m,.2,2),.0,R(m,.06,.16),'#f8feff',rz=.05,sub=1) for _ in range(12)]
ob('espuma',espuma,0)
exportar(D+'/assets/modelos/props/objetos.glb'); json.dump(IDX,open(D+'/dados/objetos3d.json','w'),separators=(',',':')); print(len(IDX),'objetos',TT,'triângulos')
