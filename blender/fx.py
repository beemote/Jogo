# PEÇAS DOS EFEITOS (habilidades, chefes, armadilhas) → assets/modelos/props/fx.glb. Tons claros: a cor vem de dados/efeitos3d.json.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from salas import *
limpar(); D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); L=[]
def ob(n,f): m=Malha('fx'+n); f(m); m.objeto(n); L.append((n,m.tris()))
W='#ffffff'; G_='#d8d8d8'
def meia(m,r0,r1,a0,a1,n=14,z=0):   # lua do corte: fina nas pontas, deitada
    P=[]; Q=[]
    for i in range(n+1): t=i/n; a=math.radians(a0+(a1-a0)*t); e=(r1-r0)*math.sin(math.pi*t); P.append((math.cos(a)*r1,math.sin(a)*r1,z)); Q.append((math.cos(a)*(r1-e),math.sin(a)*(r1-e),z))
    [m.placa([P[i],P[i+1],Q[i+1],Q[i]],W if i%2 else G_,0) for i in range(n)]
def anel(m,r0,r1,n=36,h=0): A=[m.P((math.cos(6.2832*i/n)*r1,math.sin(6.2832*i/n)*r1,0)) for i in range(n)]; B=[m.P((math.cos(6.2832*i/n)*r0,math.sin(6.2832*i/n)*r0,h)) for i in range(n)]; m.faixa(A,B,W)
def raio_(m,h=7): 
    r=m.r; p=[(0,0,0)]; 
    for i in range(1,9): p.append((r.uniform(-.38,.38),r.uniform(-.2,.2),h*i/8))
    m.tubo(p,[.05,.1,.12,.12,.13,.13,.14,.14,.16],W,4)
    for k in(3,5): x,y,z=p[k]; m.tubo([(x,y,z),(x+r.choice((-1,1))*.7,y,z-.5),(x+r.choice((-1,1))*.9,y,z-1.1)],[.08,.05,.01],W,4)
def frente(m,fn): m.entra(0,0,0,rx=90); fn(m); m.sai()   # deitado, a ponta para a frente do jogo (z+)
ob('corte',lambda m:meia(m,.75,1.25,-70,70)); ob('corte_inteiro',lambda m:(meia(m,.8,1.25,-20,150),meia(m,.8,1.25,160,330)))
ob('anel',lambda m:anel(m,.86,1.0)); ob('anel_alto',lambda m:anel(m,.98,1.0,36,.5)); ob('runa',lambda m:(m.entra(0,-1,0),circulo(m,2,2,W,True),m.sai())); ob('runa_quad',lambda m:(m.entra(0,-1,0),circulo(m,2,2,W,False,True),m.sai()))
ob('esfera',lambda m:m.bola(0,0,0,1,W,sub=3)); ob('domo',lambda m:m.bola(0,0,0,1,W,sub=2,corte=-.02)); ob('pedra',lambda m:m.bola(0,0,0,.5,'#c8c0b8',jit=.35,sub=1)); ob('fumaca',lambda m:[m.bola(math.cos(a)*.3,math.sin(a)*.3,.1*math.sin(a*2),.36,W,jit=.15,sub=1) for a in(0,1.6,3.1,4.7)])
ob('cristal',lambda m:m.torno(0,0,0,[(.0,-.5),(.16,-.15),(.12,.3),(0,.6)],6,W)); ob('estilhaco',lambda m:m.torno(0,0,0,[(0,-.25),(.09,0),(0,.35)],4,W)); ob('faisca',lambda m:m.torno(0,0,0,[(0,-.09),(.05,0),(0,.13)],4,W)); ob('chama',lambda m:(m.torno(0,0,0,[(.12,0),(.3,.28),(.2,.7),(0,1.25)],7,W)))
ob('espinhos',lambda m:[m.torno(math.cos(a)*r,math.sin(a)*r,-.1,[(.16*q,0),(.1*q,.6*q),(0,1.3*q)],5,W if i%2 else G_) for i,(a,r,q) in enumerate([(0,0,1.2)]+[(1.05*k,.5,.8) for k in range(6)])])
ob('raio_0',raio_); ob('raio_1',raio_); ob('raio_2',raio_)
ob('flecha',lambda m:frente(m,lambda m:(m.cil(0,0,-.55,.02,1.0,'#b08050',5),m.torno(0,0,.42,[(.07,0),(0,.2)],4,W),[m.placa([(0,0,-.55),(.1*math.cos(a),.1*math.sin(a),-.6),(.1*math.cos(a),.1*math.sin(a),-.38),(0,0,-.3)],W,.01) for a in(0,2.1,4.2)])))
ob('faca',lambda m:frente(m,lambda m:(m.torno(0,0,0,[(.09,0),(.06,.35),(0,.6)],4,W),m.cil(0,0,-.3,.03,.3,'#6a4a5a',5)))); ob('espada_fx',lambda m:(m.torno(0,0,-1.5,[(0,0),(.11,.22),(.11,1.2)],4,W),m.caixa(0,0,-.32,.55,.12,.1,'#e8c060'),m.cil(0,0,-.22,.04,.35,'#7a5038',5),m.bola(0,0,.18,.08,'#e8c060',sub=0)))
ob('frasco',lambda m:(m.torno(0,0,-.25,[(.05,0),(.22,.08),(.24,.22),(.1,.38),(.08,.5)],9,W),m.cil(0,0,.25,.07,.09,'#a8784a',6))); ob('caveira_fx',lambda m:(m.entra(0,.1,-.3,e=2),caveira(m,.24,False,W),m.sai())); ob('escudo_fx',lambda m:(m.perfil([(-.5,.35),(-.4,.6),(0,.7),(.4,.6),(.5,.35),(.42,-.25),(0,-.7),(-.42,-.25)],-.08,.04,W),m.perfil([(-.32,.28),(0,.48),(.32,.28),(.26,-.18),(0,-.45),(-.26,-.18)],-.14,-.08,G_)))
ob('alerta',lambda m:(m.torno(0,0,.35,[(.07,0),(.16,.5),(.13,.75),(0,.8)],7,W),m.bola(0,0,.12,.13,W,sub=1))); ob('mira',lambda m:(anel(m,.8,.95,24),[m.placa([(math.cos(a)*.55,math.sin(a)*.55,0),(math.cos(a-.07)*1.15,math.sin(a-.07)*1.15,0),(math.cos(a+.07)*1.15,math.sin(a+.07)*1.15,0)],W,0) for a in(0,1.571,3.142,4.712)]))
ob('armadilha',lambda m:(anel(m,.45,.6,16,.08),[m.torno(math.cos(a)*.52,math.sin(a)*.52,.05,[(.07,0),(0,.32)],4,W) for a in[.524*i for i in range(12)]])); ob('portal',lambda m:frente(m,lambda m:(anel(m,.82,1.0,28,.1),anel(m,.5,.62,24,.06)))); ob('garra',lambda m:[meia(m,1.0,1.2,-40,40,8,(i-1)*.28) for i in range(3)]); ob('cruz',lambda m:(m.caixa(0,0,-.2,.12,.08,.4,W),m.caixa(0,0,-.06,.38,.08,.12,W))); ob('folha_fx',lambda m:m.placa([(0,0,-.16),(.08,0,0),(0,0,.18),(-.08,0,0)],W,.01)); ob('bolha',lambda m:m.bola(0,0,0,.12,W,sub=1))
def gelo(m):   # bloco de gelo que rompe o chão: lança grande e filhas tortas, cristal de 6 lados com ponta de lado
    r=m.r
    for x,y,rx,ry,h,l in((0,0,4,-3,1.0,.17),(.17,.05,-6,22,.66,.115),(-.16,-.04,5,-24,.58,.11),(.03,-.17,24,4,.46,.10),(-.05,.17,-25,-6,.50,.10),(.2,-.13,18,30,.32,.07),(-.2,.13,-18,-32,.30,.07)):
        m.entra(x,y,-.08,rx=rx,ry=ry,rz=r.uniform(0,60)); m.torno(0,0,0,[(l*.72,0),(l,h*.34),(l*.80,h*.72),(l*.10,h*1.02),(0,h*1.04)],6,W); m.sai()
ob('gelo_fx',gelo)
exportar(D+'/assets/modelos/props/fx.glb'); print(len(L),'peças',sum(t for _,t in L),'triângulos')
