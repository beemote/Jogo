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
        for z in(0,.5): m.bola(x+w/2,.0,z+.25,w*.72,esc('#d6d6d6',random.uniform(.82,1.12)),ry=random.uniform(.2,.36),rz=.36,jit=.5,sub=0,cima='#ffffff' if topo and z else '#e6e6e6')
        x+=w
    m.caixa(0,.22,0,1.02,.3,1.0,'#b8b8b8')
for i in range(3): ob(f'penhasco_{i}',lambda m:penhasco(m,i),0)
for i in range(3): ob(f'penhasco_topo_{i}',lambda m:penhasco(m,i,True),0)
ob('degrau',lambda m:([m.caixa(-.5+.5*i,0,-.3,.47,.98,.42,esc('#dcdcdc',random.uniform(.9,1.1))) for i in(0,1,2)]),0)
ob('degrau_lado',lambda m:(m.caixa(0,0,-.3,.26,1.02,.75,'#c4c4c4'),m.caixa(0,0,.45,.32,1.02,.1,'#f0f0f0')),0)
# ---- capim, flores e pedrinhas espalhados (branco: a cor vem do chão)
def tufo(m,n,h):
    m.vento=1
    for i in range(n): a=random.uniform(0,6.28); r=random.uniform(0,.13); m.folha((math.cos(a)*r,math.sin(a)*r,0),a,random.uniform(.6,1)*h*.75,.06,esc('#ffffff',random.uniform(.8,1)),ergue=1.35,cai=.35,seg=2,vento=.8)
for i,(n,h) in enumerate(((7,.42),(5,.3),(9,.55))): ob(f'capim_{i}',lambda m:tufo(m,n,h),0)
for n,c in(('branca','#ffffff'),('amarela','#ffd84a'),('rosa','#ff9ac0'),('azul','#8ab4ff'),('vermelha','#f0584a')): ob('florzinha_'+n,lambda m:flor(m,.5,.42,c,'#f7d24a' if n!='amarela' else '#c8782a','#5c9c44',3,5,.09),0)
for i in range(2): ob(f'pedrinha_{i}',lambda m:[m.bola(random.uniform(-.2,.2),random.uniform(-.2,.2),.03,random.uniform(.05,.13),'#e8e8e8',rz=.07,jit=.5,sub=0) for _ in range(3)],0)
# ---- marcas do jogo: portal da porta, seta do objetivo, moeda/saco do chão, tocha
ob('seta',lambda m:(m.cil(0,0,.55,.14,.7,'#ffd24a',8),m.cil(0,0,0,.001,.6,'#ffc02a',4,r1=.42,rot=45)),0)
def porta_(m):
    m.brilho=.6; m.perfil([(-.16,0),(-.16,.2),(-.26,.2),(0,.48),(.26,.2),(.16,.2),(.16,0)],-.05,.05,'#ffe9a8'); m.brilho=0
ob('casinha',porta_,0)
ob('saco',lambda m:(m.torno(0,0,0,[(.22,0),(.3,.14),(.24,.32),(.09,.42),(.15,.5)],9,'#b8824a'),m.torno(0,0,.39,[(.11,0),(.11,.05)],8,'#f0d080')),.2)
exportar(os.path.dirname(os.path.abspath(__file__))+'/../assets/modelos/props/mundo.glb'); print(len(L),'peças',L)
