# PEÇAS DO CHÃO DO MUNDO (Blender): cercas, muros da prisão, pontes, paredão dos morros, escadas, capim, flores e efeitos.
#   python blender/mundo.py  → assets/modelos/props/mundo.glb   (1 ladrilho = 1 m; o ponto 0,0 é o MEIO do ladrilho, y+ = norte)
import math,random,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from malha import *
from natureza import *
MAD='#8a5a34'; PED='#9aa2bc'
limpar(); L=[]
def ob(nome,f,ao=.3):
    m=Malha(nome); f(m)
    if ao: m.ao(ao)
    m.objeto(nome); L.append((nome,m.tris()))
def cerca(m,c,v):
    if v: m.entra(0,0,0,rz=90)
    for x in(-.25,.25): m.caixa(x,0,0,.13,.13,.95,esc(c,.9),esc(c,1.25)); m.cil(x,0,.95,.09,.1,esc(c,1.1),4,r1=.01,rot=45)
    for z in(.32,.64): m.caixa(0,-.02,z,1.02,.06,.13,esc(c,1.12))
    if v: m.sai()
for n,c in(('marrom','#9a6238'),('verde','#6f9a48'),('avermelhada','#b85a3c')):
    for v in(0,1): ob(f'cerca_{n}_'+('v' if v else 'h'),lambda m:cerca(m,c,v))
def pedras_muro(m,x0,x1,y,z0,z1,cor,sinal=-1):   # face de pedra com blocos
    n=0; z=z0
    while z<z1-.05:
        h=.42; x=x0-(.25 if n%2 else 0)
        while x<x1-.02:
            a,b=max(x,x0),min(x+.5,x1)
            if b-a>.05: m.caixa((a+b)/2,y+sinal*.04,z+.02,b-a-.03,.12,min(h,z1-z)-.04,esc(cor,random.uniform(.85,1.12)))
            x+=.5
        z+=h; n+=1
def muro(m,parte,var=''):
    H=3.0
    if parte=='tras': pedras_muro(m,-.5,.5,-.42,0,H,'#7f88a4',1); m.caixa(0,-.45,0,1,.1,H,'#6c7590'); m.caixa(0,-.3,H,1,.22,.35,PED); m.caixa(0,-.3,H+.35,.5,.24,.32,esc(PED,1.12))
    elif parte=='laje': m.caixa(0,0,H-.25,1,1,.25,'#a8b0c8'); [m.caixa(-.25+.5*(i%2),-.25+.5*(i//2),H,.46,.46,.03,esc('#b4bcd4',random.uniform(.92,1.08))) for i in range(4)]
    elif parte=='frente': # faixa da frente: corpo do muro, ameia e fachada
        m.caixa(0,0,H-.25,1,1,.25,'#a8b0c8'); m.caixa(0,-.3,0,1,.3,H,'#6c7590'); pedras_muro(m,-.5,.5,-.45,0,H,'#8d96b2'); m.caixa(0,-.42,H,1,.22,.35,PED); m.caixa(0,-.42,H+.35,.5,.24,.32,esc(PED,1.12)); m.caixa(0,-.5,H-.2,1.0,.14,.16,esc(PED,1.15))
        if var=='bandeira': m.caixa(0,-.62,1.0,.55,.03,1.5,'#9a2f38'); m.placa([(-.27,-.635,1.0),(.27,-.635,1.0),(0,-.635,.7)],'#9a2f38'); m.caixa(0,-.64,1.6,.2,.02,.4,'#f0c860')
        if var=='janela': m.caixa(0,-.53,1.3,.5,.1,.8,'#1c2030'); [m.caixa(x,-.58,1.3,.05,.05,.8,'#4a5470') for x in(-.15,0,.15)]
    else:   # muro vertical (2 ladrilhos): lado esquerdo / direito
        s=-1 if parte=='ve' else 1
        m.caixa(0,0,H-.25,1,1,.25,'#a8b0c8'); m.caixa(s*.35,0,0,.3,1,H,'#7580a0'); m.entra(0,0,0,rz=90*s); pedras_muro(m,-.5,.5,-.45,0,H,'#8d96b2'); m.sai(); m.caixa(s*.42,0,H,.22,1,.35,PED); m.caixa(s*.42,0,H+.35,.24,.5,.32,esc(PED,1.12))
for n,a in(('muro_tras',('tras',)),('muro_laje',('laje',)),('muro_frente',('frente',)),('muro_frente_n',('frente','janela')),('muro_frente_a',('frente','bandeira')),('muro_ve',('ve',)),('muro_vd',('vd',))): ob(n,lambda m:muro(m,*a),.8)
# ---- pontes: 1 m de comprimento em x, 3 m de largura (y), meio da largura no 0
def ponte(m,est,ponta=0):
    P={'pedra':('#a7adc2','#8b92aa'),'marmore':('#d8dbe8','#b4bacd'),'ardosia':('#8fb0bd','#6b8b9a'),'madeira':('#b07a4a','#8a5a34')}[est]; W=3.5
    if est=='madeira':
        for i in range(4): m.caixa(-.375+.25*i,0,.02,.23,W,.1,esc(P[0],random.uniform(.88,1.12)))
        for s in(-1,1): m.caixa(0,s*W*.42,-.35,1,.16,.36,P[1]); m.cil(0,s*W*.47,-1.2,.09,2.15,P[1],6); m.bola(0,s*W*.47,.98,.12,esc(P[0],1.15),sub=0); m.tubo([(-.5,s*W*.47,.72),(0,s*W*.47,.6 if not ponta else .7),(.5,s*W*.47,.72)],.04,'#d8c090',5)
    else:
        for i in range(2):
            for j in range(7): m.caixa(-.25+.5*i,-W/2+.25+.5*j,.0,.47,.47,.07,esc(P[0],random.uniform(.92,1.08)))
        m.caixa(0,0,-.4,1,W,.4,P[1])
        for s in(-1,1):
            m.caixa(0,s*(W/2),0,1,.24,.18,P[1]); m.caixa(0,s*(W/2),.62,1.02,.28,.14,esc(P[0],1.1))
            [m.torno(x,s*(W/2),.16,[(.1,0),(.06,.1),(.1,.25),(.06,.42),(.09,.48)],6,P[0]) for x in(-.3,0,.3)]
            m.perfil([(-.5,-1.2),(-.5,-.4),(.5,-.4),(.5,-1.2),(.42,-1.2),(.3,-.75),(0,-.58),(-.3,-.75),(-.42,-1.2)],s*(W/2)-.1,s*(W/2)+.1,P[1])
        if ponta: [ (m.caixa(ponta*.36,s*(W/2),0,.36,.42,1.15,P[0]),m.caixa(ponta*.36,s*(W/2),1.15,.44,.5,.1,esc(P[0],1.12)),m.bola(ponta*.36,s*(W/2),1.38,.17,esc(P[0],1.15),sub=1)) for s in(-1,1)]
for e in('pedra','marmore','ardosia','madeira'):
    for n,p in(('m',0),('l',-1),('r',1)): ob(f'ponte_{e}_{n}',lambda m:ponte(m,e,p),0)
# ---- paredão do morro: 1 m de largura × 1 m de altura; encosta no y=0 e sai para a frente (y-). Branco/cinza: a cor do bioma entra no jogo
def penhasco(m,k,topo=False):
    x=-.55
    while x<.5:
        w=random.uniform(.26,.44); 
        casco(m,x+w/2,.04,.42 if topo else .5,w*.80,random.uniform(.36,.62),.72 if topo else .95,esc('#cfcfcf',random.uniform(.86,1.08)),'#ffffff',15)
        x+=w
    m.caixa(0,.22,0,1.02,.3,1.0,'#b8b8b8')
for i in range(3): ob(f'penhasco_{i}',lambda m:penhasco(m,i),0)
for i in range(3): ob(f'penhasco_topo_{i}',lambda m:penhasco(m,i,True),0)
ob('degrau',lambda m:([m.caixa(-.5+.5*i,0,-.3,.47,.98,.42,esc('#dcdcdc',random.uniform(.9,1.1))) for i in(0,1,2)]),0)
ob('degrau_lado',lambda m:(m.caixa(0,0,-.3,.26,1.02,.75,'#c4c4c4'),m.caixa(0,0,.45,.32,1.02,.1,'#f0f0f0')),0)
# ---- capim, flores e pedrinhas espalhados (branco: a cor vem do chão)
def tufo(m,n,h):
    m.vento=1; m.mat='folha'; m.quina=0
    for i in range(n): a=random.uniform(0,6.28); r=random.uniform(0,.13); m.folha((math.cos(a)*r,math.sin(a)*r,0),a,random.uniform(.6,1)*h*.75,.085,esc('#ffffff',random.uniform(.8,1)),ergue=1.35,cai=.35,seg=2,vento=.8)
for i,(n,h) in enumerate(((7,.42),(5,.3),(9,.55))): ob(f'capim_{i}',lambda m:tufo(m,n,h),0)
# ---- beiradas: onde o mato encontra o caminho sempre há tufo alto, flor em moita, pedra facetada e planta de folha larga
def tufao(m,n,h):
    m.mat='folha'; m.quina=0
    for i in range(n): a=random.uniform(0,6.28); r=random.uniform(0,.24); c=mix('#6d7a30','#cbc266',random.random()**1.3); m.folha((math.cos(a)*r,math.sin(a)*r,0),a,random.uniform(.55,1.15)*h,.075,c,ergue=1.5,cai=random.uniform(.25,.6),seg=3,vento=.9)
for i,(n,h) in enumerate(((20,.62),(15,.48),(26,.78))): ob(f'capimalto_{i}',lambda m:tufao(m,n,h),0)
def larga(m,n,c,c2):
    m.mat='folha'; m.quina=0
    for i in range(n): a=2.4*i; k=i/n; m.folha((0,0,.02),a,.52-.22*k,.20,mix(c,c2,k),ergue=.45+1.1*k,cai=.5,seg=3,vento=.4)
for i,(c,c2) in enumerate((('#5c7a34','#a3ad4a'),('#4d7044','#8fae5c'))): ob(f'capimlarga_{i}',lambda m:larga(m,13,c,c2),0)
def buque(m,c,mi):
    tufao(m,9,.34); m.mat='folha'; folhas(m,(0,0,.06),.34,.30,.16,'#6f8436','#b9b654',16,.24,.4,.1)
    for i in range(9):
        a=2.4*i; r=.09+.036*i; x,y=math.cos(a)*r,math.sin(a)*r; z=random.uniform(.24,.40); m.vento=.7; m.mat='folha'; m.tubo([(x*.8,y*.8,0),(x,y,z)],.010,'#66803a',3); m.mat='liso'
        for k in range(5): b=1.257*k+i; q=[(0,0,0),(math.cos(b-.5)*.052,math.sin(b-.5)*.052,.02),(math.cos(b)*.085,math.sin(b)*.085,.012),(math.cos(b+.5)*.052,math.sin(b+.5)*.052,.02)]; m.F(tuple(m.P((x+u,y+v,z+w)) for u,v,w in q),esc(c,random.uniform(.9,1.05)))
        m.bola(x,y,z+.012,.024,mi,sub=0)
    m.vento=0
for n,c,mi in(('branca','#f6efe0','#e0b040'),('amarela','#eebc3a','#a8642a'),('rosa','#e0889a','#f0d080'),('azul','#8890e0','#f0e0a0'),('vermelha','#c8483a','#4a2020')): ob('florbuque_'+n,lambda m:buque(m,c,mi),0)
def rocha(m,r,n):
    m.mat='rocha'; m.quina=.03
    for i in range(n): a=2.2*i; k=1 if i==0 else random.uniform(.3,.55); x,y=(0,0) if i==0 else (math.cos(a)*r*1.05,math.sin(a)*r*.9); casco(m,x,y,r*k*.25,r*k,r*k*random.uniform(.7,.95),r*k*random.uniform(.7,1.0),'#a8a09c','#d6cbb8',12 if k<1 else 16)
for i,(r,n) in enumerate(((.34,3),(.24,4),(.5,3),(.16,3))): ob(f'rochinha_{i}',lambda m:rocha(m,r,n),.35)
def moitinha(m,c,c2): m.vento=.3; m.mat='folha'; [ (m.bola(x,y,r*.5,r*.8,esc(c,.6),rz=r*.6,jit=.2,sub=0,cima=c),folhas(m,(x,y,r*.45),r,r,r*.85,c,c2,26,.24,.35,-.1)) for x,y,r in((0,0,.42),(.42,.1,.30),(-.34,.2,.32))]
for i,(c,c2) in enumerate((('#7f8a30','#d0c454'),('#5f7c36','#a9b450'))): ob(f'capimoita_{i}',lambda m:moitinha(m,c,c2),0)
for n,c in(('branca','#ffffff'),('amarela','#ffd84a'),('rosa','#ff9ac0'),('azul','#8ab4ff'),('vermelha','#f0584a')): ob('florzinha_'+n,lambda m:flor(m,.5,.42,c,'#f7d24a' if n!='amarela' else '#c8782a','#5c9c44',3,5,.09),0)
for i in range(2): ob(f'pedrinha_{i}',lambda m:[m.bola(random.uniform(-.2,.2),random.uniform(-.2,.2),.03,random.uniform(.05,.13),'#e8e8e8',rz=.07,jit=.5,sub=0) for _ in range(3)],0)
# ---- marcas do jogo: portal da porta, seta do objetivo, moeda/saco do chão, tocha
ob('seta',lambda m:(m.cil(0,0,.55,.14,.7,'#ffd24a',8),m.cil(0,0,0,.001,.6,'#ffc02a',4,r1=.42,rot=45)),0)
def porta_(m):
    m.brilho=.6; m.perfil([(-.16,0),(-.16,.2),(-.26,.2),(0,.48),(.26,.2),(.16,.2),(.16,0)],-.05,.05,'#ffe9a8'); m.brilho=0
ob('casinha',porta_,0)
ob('saco',lambda m:(m.torno(0,0,0,[(.22,0),(.3,.14),(.24,.32),(.09,.42),(.15,.5)],9,'#b8824a'),m.torno(0,0,.39,[(.11,0),(.11,.05)],8,'#f0d080')),.2)
# ---- paredes das salas (1 ladrilho; a frente olha para y-). Tons claros: a cor da sala entra no jogo
HP=2.7
def par(m,est,var=''):
    f=-.5
    if est!='madeira': m.caixa(0,0,0,1,1,HP,'#c9c9c9')
    if est=='pedra':
        z=0; n=0
        while z<HP-.1:
            h=random.choice((.34,.42,.3)); x=-.5-(.2 if n%2 else 0)
            while x<.48:
                w=random.uniform(.32,.55); a,b=max(x,-.5),min(x+w,.5)
                if b-a>.06: m.caixa((a+b)/2,f,z+.015,b-a-.03,random.uniform(.1,.2),min(h,HP-z)-.03,esc('#e2e2e2',random.uniform(.8,1.12)),tx=.94,ty=.9)
                x+=w
            z+=h; n+=1
    elif est=='tijolo': pedras_muro(m,-.5,.5,f-.02,0,HP,'#dedede')
    elif est=='madeira': [m.entra(0,f+.22,.17+.32*i,ry=90) and m.cil(0,0,-.5,.17,1.0,esc('#d8d8d8',random.uniform(.85,1.1)),8,topo='#f0e0c0') and m.sai() or m.sai() if False else m.tubo([(-.5,f+.2,.17+.31*i),(.5,f+.2,.17+.31*i)],.17,esc('#d8d8d8',random.uniform(.82,1.1)),8) for i in range(9)]; m.caixa(0,.1,0,1,.8,HP,'#a8a8a8')
    elif est=='lisa': m.caixa(0,f,0,1,.1,.62,'#b4a898'); m.caixa(0,f-.02,.62,1,.16,.1,'#8f7f70'); [m.caixa(x,f-.03,.72,.11,.12,HP-.72,'#7f6a58') for x in(-.5,.5)]; [m.bola(random.uniform(-.35,.35),f,random.uniform(.9,2.3),.12,'#eeeeee',ry=.03,rz=.08,jit=.4,sub=0) for _ in range(3)]
    elif est=='magica': m.caixa(0,f,0,1,.14,.8,'#ffffff'); m.caixa(0,f-.03,.8,1,.2,.1,'#c8d8f0'); m.brilho=.9; [m.bola(random.uniform(-.45,.45),f-.01,random.uniform(1.0,2.6),random.uniform(.015,.035),'#fff8d0',sub=0) for _ in range(5)]; m.brilho=0
    elif est=='nobre': m.caixa(0,f,0,1,.12,.5,'#f0e6d0'); m.caixa(0,f-.02,.5,1,.18,.08,'#e0c878'); m.torno(-.5,f-.02,0,[(.16,0),(.16,.2),(.1,.26),(.1,HP-.4),(.17,HP-.25),(.17,HP)],10,'#fff6e4')
    m.caixa(0,f+.05,HP-.02,1.0,.34,.16,'#efefef'); m.caixa(0,.2,HP-.02,1,.6,.1,'#8a8a8a')
for e in('pedra','tijolo','madeira','lisa','magica','nobre'):
    for i in range(2): ob(f'parede_{e}_{i}',lambda m:par(m,e),.4)
ob('parede_baixa',lambda m:(m.caixa(0,0,0,1,1,.3,'#c0c0c0'),m.caixa(0,0,.3,1.0,1.0,.09,'#e8e8e8')),0)
def jan(m,vit=False):
    y=-.6; m.caixa(0,y,.95,.74,.1,1.2,'#7a5638'); m.brilho=.75; m.caixa(0,y-.03,1.03,.56,.08,1.04,'#bfe4ff' if not vit else '#5a8af0')
    if vit: [m.placa([(x,y-.085,z),(x+.26,y-.085,z),(x+.26,y-.085,z+.24),(x,y-.085,z+.24)],c) for (x,z),c in zip([(-.27,1.05),(.01,1.05),(-.27,1.3),(.01,1.3),(-.27,1.56),(.01,1.56),(-.27,1.8),(.01,1.8)],['#f05a4a','#ffd050','#5ac878','#f05a4a','#ffd050','#5a78f0','#c86af0','#5ac878'])]
    m.brilho=0; m.caixa(0,y-.05,1.03,.05,.08,1.04,'#7a5638'); m.caixa(0,y-.05,1.52,.56,.08,.05,'#7a5638'); m.caixa(0,y-.05,.87,.86,.2,.09,'#96704c')
ob('janela_sala',jan,0); ob('vitral_sala',lambda m:jan(m,True),0)
def port(m,aberta=False):
    y=-.6; m.caixa(0,y,0,1.12,.14,2.05,'#6a4a30'); m.caixa(0,y-.06,0,.9,.08,1.9,'#1c1512' if aberta else '#a06a3c')
    if not aberta: [m.caixa(x,y-.11,0,.02,.02,1.9,'#6a4426') for x in(-.22,0,.22)]; [m.caixa(0,y-.12,z,.9,.03,.1,'#4a4a58') for z in(.35,1.4)]; m.bola(.32,y-.15,.95,.06,'#ffd050',sub=1)
ob('porta_sala',port,0); ob('porta_aberta',lambda m:port(m,True),0)
ob('escada_sala',lambda m:([m.caixa(0,.35-.28*i,0,1.1,.3,1.6-.3*i,esc('#a87a4c',1+.04*(i%2))) for i in range(5)],[m.caixa(s*.6,-.2,0,.1,1.4,.2,'#6a4a30') for s in(-1,1)],[m.tubo([(s*.6,.45,2.3),(s*.6,-.8,1.0)],.05,'#6a4a30',6) for s in(-1,1)]),.3)
ob('escada_desce',lambda m:(m.caixa(0,0,.0,1.3,1.5,.03,'#0c0a10'),[m.caixa(0,.55-.3*i,.02,1.1,.26,.06,esc('#a87a4c',.4+.16*i)) for i in range(5)],[m.caixa(s*.68,0,0,.12,1.6,.22,'#8a6a48') for s in(-1,1)],m.caixa(0,.78,0,1.5,.12,.22,'#8a6a48')),0)
ob('tapete_saida',lambda m:(m.caixa(0,0,.0,1.6,.8,.05,'#9a3a34'),m.caixa(0,0,.05,1.36,.58,.012,'#c85a4a'),m.caixa(0,0,.062,.9,.2,.01,'#f0c860')),0)
ob('moita_sala',lambda m:[m.bola(random.uniform(-.3,.3),random.uniform(-.3,.3),.35,random.uniform(.35,.55),esc('#4f9a3c',random.uniform(.85,1.2)),rz=.5,jit=.35,sub=1,cima='#8ad05a') for _ in range(3)],.3)
exportar(os.path.dirname(os.path.abspath(__file__))+'/../assets/modelos/props/mundo.glb'); print(len(L),'peças',L)
