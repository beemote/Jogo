# RECEITAS DE MÓVEIS E OBJETOS (interiores, mercado, cidade, fazenda, píer). Mesmo contrato das da natureza: (m, w, h, p, k).
from natureza import *
MAD='#8a5a34'; ESC='#4e3020'; FERRO='#7c8ba8'; OURO='#e0a83a'; PANO='#cfc4a8'
LIVROS=['#b03a34','#2f5fa8','#2f7a4a','#ece2c4','#7a3f8c','#c98a3c','#23315c']
def pes(m,w,d,h,cor,r=.05):
    for x in(-1,1):
        for y in(-1,1): m.caixa(x*(w/2-r),y*(d/2-r),0,r*2,r*2,h,cor)
def tabuas(m,x,y,z,w,d,h,cor,n=4,eixo='x'):
    for i in range(n):
        if eixo=='x': m.caixa(x,y-d/2+d*(i+.5)/n,z,w,d/n*.94,h,esc(cor,.92+.05*(i%4)))
        else: m.caixa(x-w/2+w*(i+.5)/n,y,z,w/n*.94,d,h,esc(cor,.92+.05*(i%4)))
def caixote(m,x,y,z,w,d,h,cor=MAD,aberto=None,rz=0):
    m.entra(x,y,z,rz=rz); tabuas(m,0,0,0,w*.94,d*.94,h,cor,3)
    for sx in(-1,1):
        for sy in(-1,1): m.caixa(sx*w*.46,sy*d*.46,0,w*.12,d*.12,h*1.02,esc(cor,.75))
    for z0 in(0,h*.86):
        for s in(-1,1): m.caixa(0,s*d*.48,z0,w,.05,h*.14,esc(cor,.75)); m.caixa(s*w*.48,0,z0,.05,d,h*.14,esc(cor,.75))
    if aberto: m.caixa(0,0,h,w*.82,d*.82,.02,aberto)
    m.sai()
def barril(m,x,y,z,r,h,cor=MAD,aro=FERRO,topo=None):
    m.torno(x,y,z,[(r*.8,0,cor),(r*.98,h*.3,cor),(r*.98,h*.7,cor),(r*.8,h,cor)],12,cor); m.cil(x,y,z+h,r*.72,.015,topo or esc(cor,.8),12)
    for q in(.16,.8): m.torno(x,y,z+h*q,[(r*.93,0),(r*.98,.0),(r*.98,h*.09),(r*.93,h*.09)],12,aro)
def saco(m,x,y,z,r,cor='#a48c62',boca=None):
    m.torno(x,y,z,[(r*.8,0),(r*1.05,r*.45),(r*.85,r*1.1),(r*.4,r*1.5),(r*.55,r*1.75)] if not boca else [(r*.8,0),(r*1.05,r*.45),(r*.98,r*1.1),(r*.85,r*1.4)],9,cor)
    if boca: m.bola(x,y,z+r*1.35,r*.8,boca,rz=r*.3,jit=.4)
    else: m.torno(x,y,z+r*1.42,[(r*.46,0),(r*.46,.06)],8,esc(cor,.6))
def livro(m,x,y,z,cor,rz=0,aberto=False,e=1):
    m.entra(x,y,z,rz=rz,e=e)
    if aberto:
        m.caixa(0,0,0,.62,.42,.03,cor)
        for s in(-1,1): m.entra(s*.145,0,.03,ry=s*7); m.caixa(0,0,0,.28,.38,.04,'#f0e6cc'); [m.caixa(0,.12-.08*i,.041,.2,.02,.002,'#8c8270') for i in range(4)]; m.sai()
    else: m.caixa(0,0,0,.34,.44,.03,cor); m.caixa(.01,0,.03,.31,.4,.09,'#efe5cb'); m.caixa(0,0,.12,.34,.44,.03,cor); m.caixa(-.165,0,0,.02,.44,.15,cor)
    m.sai()
def fileira(m,x0,x1,y,z,alt=.34,d=.2,vaos=.12):
    x=x0
    while x<x1-.07:
        if m.r.random()<vaos: x+=.14; continue
        l=R(m,.05,.09); a=alt*R(m,.75,1); m.caixa(x+l/2,y,z,l,d,a,m.r.choice(LIVROS)); x+=l+.008
def estante(m,w,h,cor=MAD,cheia='livros',n=3,d=.42):
    d2=d/2; 
    for s in(-1,1): m.caixa(s*(w/2-.05),d2,0,.1,d,h,cor)
    m.caixa(0,d-.03,0,w-.1,.05,h,esc(cor,.6)); m.caixa(0,d2,h-.02,w+.08,d+.08,.12,esc(cor,1.1)); m.caixa(0,d2,0,w,d,.14,esc(cor,.85))
    for i in range(n):
        z=.14+(h-.2)*i/n; m.caixa(0,d2,z,w-.12,d*.92,.05,cor); hh=(h-.2)/n-.1
        if cheia=='livros': fileira(m,-w/2+.12,w/2-.12,d2-.03,z+.05,min(.42,hh*.92),d*.55)
        elif cheia in('garrafas','vidros'):
            q=int((w-.3)/.2)
            for j in range(q): garrafa(m,-w/2+.2+j*(w-.4)/max(1,q-1),d2-.05,z+.05,.07,min(.36,hh*.9),m.r.choice(['#3c8a4c','#7a3226','#a9d4ea','#c0862c','#2f4f9a']))
        elif cheia=='comida':
            for j in range(max(2,int(w/.4))): x=-w/2+.28+j*.4; (saco(m,x,d2-.05,z+.05,.12) if (i+j)%3==0 else m.bola(x,d2-.05,z+.05+.1,.14,m.r.choice(['#d8542c','#5a9a3c','#7a3f8c','#e0b03c','#c0392b']),rz=.12))
        elif cheia=='armas': [m.bola(-w/2+.35+j*.5,d2-.05,z+.2,.16,'#8fa9d6',sub=1) for j in range(int(w/.5))]
def garrafa(m,x,y,z,r,h,cor,rolha=True):
    m.torno(x,y,z,[(r*.8,0),(r,h*.1),(r,h*.5),(r*.35,h*.7),(r*.35,h*.95)],7,cor); m.cil(x,y,z+h*.93,r*.3,h*.1,'#b98a55',5)
def vaso(m,x,y,z,r,h,cor,alcas=False,boca=.5):
    m.torno(x,y,z,[(r*.45,0),(r*.95,h*.25),(r,h*.48),(r*.7,h*.72),(r*boca*.8,h*.85),(r*boca*1.15,h)],10,cor); m.cil(x,y,z+h,r*boca*.9,.004,'#241c1c',8)
    if alcas:
        for s in(-1,1): m.tubo([(x+s*r*.5,y,z+h*.85),(x+s*r*1.25,y,z+h*.72),(x+s*r*1.2,y,z+h*.5),(x+s*r*.9,y,z+h*.4)],r*.11,cor,5)
def vasoflor(m,w,h,vz,fl,folhudo=False):
    vaso(m,0,0,0,min(w*.3,.26),h*.42,vz)
    if folhudo: [m.folha((0,0,h*.42),6.28*i/8,h*.55,.2,mix('#3f9a44','#6cc25a',m.r.random()),1.3,.6,4,.3) for i in range(8)]
    else:
        for i in range(4):
            a=1.6*i+.4; p=(math.cos(a)*w*.28,math.sin(a)*w*.2,h*R(m,.72,.95)); m.tubo([(0,0,h*.4),(p[0]*.5,p[1]*.5,h*.6),p],.018,'#3f7d3a',4); m.torno(*p,[(.02,-.05),(.1,.05),(.13,.16),(.05,.22)],6,fl)
            m.folha((0,0,h*.42),a+.8,h*.3,.1,'#4c9a44',1,.5,3,.2)
def mesa(m,w,d,h,cor=MAD,redonda_=False,pano=None):
    if redonda_: m.cil(0,0,h-.08,w/2,.08,cor,16,topo=esc(cor,1.1)); [m.caixa(math.cos(a)*w*.32,math.sin(a)*w*.32,0,.1,.1,h-.08,esc(cor,.75)) for a in(.78,2.35,3.92,5.5)]
    else: tabuas(m,0,0,h-.09,w,d,.09,cor,4); m.caixa(0,0,h-.2,w*.94,d*.9,.12,esc(cor,.75)); pes(m,w*.94,d*.9,h-.1,esc(cor,.7),.06)
    if pano: 
        if redonda_: m.cil(0,0,h,w*.46,.02,pano,16)
        else: m.caixa(0,0,h,w*1.02,d*.75,.02,pano); m.caixa(0,-d*.38,h-.3,w*1.02,.02,.32,esc(pano,.92))
def banco(m,x,y,w=.4,h=.36,cor=MAD): m.cil(x,y,h-.07,w/2,.07,cor,10,topo=esc(cor,1.12)); [m.caixa(x+math.cos(a)*w*.3,y+math.sin(a)*w*.3,0,.06,.06,h-.06,esc(cor,.7)) for a in(.78,2.35,3.92,5.5)]
def bancoc(m,w,h,cor=MAD,enc=False,d=.42):
    tabuas(m,0,0,h*.5,w,d,.07,cor,3); [m.caixa(s*(w/2-.15),0,0,.12,d*.85,h*.5,esc(cor,.75)) for s in(-1,1)]
    if enc: m.caixa(0,d/2,h*.5,w,.07,h*.5,cor); [m.caixa(s*w/2,d*.1,0,.08,d*1.1,h*.9,esc(cor,.85)) for s in(-1,1)]
def cadeira(m,x,y,rz=0,cor=MAD,est=None,w=.5,h=1.0):
    m.entra(x,y,0,rz=rz); m.caixa(0,0,h*.38,w,w,.08,est or cor); pes(m,w,w,h*.4,esc(cor,.75),.035); m.caixa(0,w*.46,h*.42,w,.07,h*.55,est or cor); [m.caixa(s*w*.48,w*.46,0,.07,.08,h,esc(cor,.85)) for s in(-1,1)]; m.sai()
def poltrona(m,w,h,cor,mad=ESC):
    m.caixa(0,.02,.1,w*.8,w*.72,h*.32,cor); m.caixa(0,w*.32,.1,w*.86,w*.2,h*.86,cor,tx=.9); [m.caixa(s*w*.42,0,.1,w*.16,w*.78,h*.46,esc(cor,1.1)) for s in(-1,1)]; pes(m,w*.8,w*.7,.12,mad)
def cama(m,w,h,colcha,mad=MAD,casal=False,pele=False):
    L=max(1.7,h*.75); m.caixa(0,L/2,.12,w,L,.2,mad); m.caixa(0,L,0,w*1.06,.12,.95,mad,tx=.92); m.caixa(0,0,0,w*1.04,.1,.5,mad); m.caixa(0,L/2,.32,w*.93,L*.94,.16,'#efe7d6'); m.caixa(0,L*.36,.36,w*.97,L*.7,.17,colcha); m.caixa(0,L*.7,.5,w*.97,L*.1,.05,'#f4eee0')
    for x in((-w*.22,w*.22) if casal else (0,)): m.bola(x,L*.84,.55,w*(.2 if casal else .34),'#fbf6ea',ry=.2,rz=.1,sub=1)
    if pele: [m.bola(R(m,-.4,.4)*w,L*R(m,.1,.6),.52,.22,colcha,rz=.08,jit=.6) for _ in range(8)]
def bau(m,w,h,cor=MAD,aro=FERRO,ouro=False,d=None):
    d=d or w*.62; b=h*.55; m.caixa(0,0,0,w,d,b,cor); n=6
    if ouro: m.bola(0,0,b,w*.42,OURO,ry=d*.4,rz=h*.16,jit=.5,sub=2); m.entra(0,d/2,b,rx=-55)
    else: m.entra(0,d/2,b)
    pts=[(math.cos(math.pi*i/n)*d/2-d/2,math.sin(math.pi*i/n)*h*.38) for i in range(n+1)]
    for (x0,x1,cc,k) in((-w/2,w/2,esc(cor,1.08),1),(-w*.38,-w*.28,aro,1.05),(w*.28,w*.38,aro,1.05)):
        A=[m.P((x0,-d/2+(p[0]+d/2)*k,p[1]*k)) for p in pts]; B=[m.P((x1,-d/2+(p[0]+d/2)*k,p[1]*k)) for p in pts]; m.faixa(A,B,cc,False); m.F(A,cc); m.F(B[::-1],cc)
    m.sai()
    for x in(-w*.33,w*.33): m.caixa(x,0,0,w*.1,d*1.05,b*1.01,aro)
    m.caixa(0,-d/2-.02,b*.72,w*.16,.06,h*.24,aro if not ouro else FERRO); m.caixa(0,0,0,w*1.03,d*1.03,.07,aro)
def tapete(m,w,h,cor,redondo=False,borda=None):
    borda=borda or esc(cor,1.25)
    if redondo: m.cil(0,h/2,.0,.5,.02,borda,24) if 0 else (m.entra(0,h/2,0,e=(w,h,1)),m.cil(0,0,0,.5,.02,borda,24),m.cil(0,0,.02,.44,.006,cor,24),m.sai())
    else:
        m.caixa(0,h/2,0,w,h,.02,borda); m.caixa(0,h/2,.02,w*.92,h-.08*w,.006,cor); n=int(w/.18)
        for i in range(n): [m.caixa(-w/2+w*(i+.5)/n,y,0,.05,.1,.012,esc(borda,.9)) for y in(-.04,h+.04)]
def pele(m,w,h,cor,cab=True):
    P=[(-.18,.02),(-.45,-.0),(-.5,.12),(-.28,.22),(-.3,.7),(-.5,.86),(-.42,.96),(-.16,.86),(0,.98),(.16,.86),(.42,.96),(.5,.86),(.3,.7),(.28,.22),(.5,.12),(.45,0),(.18,.02)]
    m.placa([(a*w,b*h,.03) for a,b in P],cor,.04); 
    if cab: m.bola(0,-.02,.14,w*.1,cor,sub=1); m.bola(0,-w*.1,.1,w*.055,esc(cor,.8),sub=1); [m.bola(s*w*.08,.04,.25,w*.03,cor,sub=0) for s in(-1,1)]
def suporte(m,w,h,itens,cor=MAD):   # cavalete de armas/escudos
    for s in(-1,1): m.cil(s*w*.46,0,0,.09,h*.55,cor,7); m.bola(s*w*.46,0,h*.57,.11,esc(cor,1.1))
    for z in(.18,h*.42): m.caixa(0,0,z,w*.94,.12,.1,esc(cor,.9))
    n=len(itens)
    for i,it in enumerate(itens):
        x=-w*.3+(w*.6*i/(n-1) if n>1 else w*.3); arma(m,x,-.12,.12,h*.95,it)
def arma(m,x,y,z,h,t,inc=6,ac='#9db4de'):
    m.entra(x,y,z,rx=-inc)
    if t=='espada': m.caixa(0,0,h*.3,.1,.03,h*.62,ac,tx=.7); m.cil(0,0,h*.92,.05,h*.08,ac,4,r1=0); m.caixa(0,0,h*.27,.3,.06,.05,OURO); m.cil(0,0,h*.08,.025,h*.2,ESC,5); m.bola(0,0,h*.07,.04,OURO,sub=0)
    elif t=='machado': m.cil(0,0,0,.03,h,ESC,5); [m.placa([(s*.03,0,h*.95),(s*.3,0,h*1.02),(s*.3,0,h*.62),(s*.03,0,h*.72)],ac,.04) for s in(-1,1)]
    elif t=='lanca': m.cil(0,0,0,.025,h*.85,MAD,5); m.cil(0,0,h*.8,.07,h*.2,ac,4,r1=0)
    elif t=='foice': m.tubo([(-.35,0,h),(0,0,h*.92),(.25,0,h*.6),(.33,0,h*.25)],[.01,.05,.06,.045],ac,4); m.cil(.33,0,0,.035,h*.28,ESC,5)
    elif t=='cajado': m.cil(0,0,0,.03,h*.85,'#3a4468',5); m.brilho=.6; m.bola(0,0,h*.92,.1,'#e0502c'); m.brilho=0
    elif t=='escudo': m.perfil([(-.26,.4),(-.26,.75),(0,.82),(.26,.75),(.26,.4),(0,.12)],-.05,.05,'#6f8fd0'); m.perfil([(-.18,.42),(-.18,.68),(0,.73),(.18,.68),(.18,.42),(0,.22)],-.075,-.05,'#a06a3c')
    elif t=='redondo': m.entra(0,0,.5,rx=90); m.cil(0,0,-.04,.27,.08,'#7f98d2',12); m.cil(0,0,.04,.21,.03,'#a06a3c',12); m.bola(0,0,.07,.07,'#a9bfe8'); m.sai()
    m.sai()
def manequim(m,x,y,rz=0):
    m.entra(x,y,0,rz=rz); m.torno(0,0,0,[(.26,0),(.26,.08),(.12,.16),(.09,.4)],8,'#7a4226'); m.torno(0,0,.4,[(.12,0),(.24,.12),(.26,.35),(.14,.5)],9,'#a08c5c'); m.bola(0,0,1.12,.27,'#c2ad78',sub=2); m.tubo([(-.5,0,.75),(.5,0,.75)],.06,'#8a5030',6); m.torno(0,0,.58,[(.27,0),(.27,.07)],9,'#6e5a34'); m.sai()
def alvo(m,h=1.6,flecha=False):
    [m.tubo([(s*.45,.12,0),(s*.3,0,h*.8)],.05,ESC,5) for s in(-1,1)]; m.entra(0,0,h*.6,rx=84)
    for i,(r,c) in enumerate(((.62,'#f2ead8'),(.5,'#cf4a2c'),(.38,'#f2ead8'),(.25,'#cf4a2c'),(.12,'#f2ead8'))): m.cil(0,0,0,r,.09+.012*i,c,16)
    m.sai()
    if flecha: m.tubo([(-.2,-.1,h*.72),(-.5,-.8,h*.95)],.02,MAD,4); m.placa([(-.45,-.7,h*.88),(-.6,-.95,h*.95),(-.5,-.85,h*1.05)],'#3a64b0',.02)
def bandeira(m,w,h,cor,borda=OURO,parede=False,mastro=True):
    if mastro and not parede: m.cil(0,.05,0,.04,h,MAD,6); m.bola(0,.05,h,.07,OURO)
    b=h*(.38 if not parede else .02); ww=min(w*.42,.9) if not parede else w*.42; m.tubo([(-ww*1.1,0,h*.95),(ww*1.1,0,h*.95)],.035,OURO,5); m.vento=.25
    m.perfil([(-ww,h*.94),(-ww,b+.25),(0,b),(ww,b+.25),(ww,h*.94)],-.02,.02,borda); m.perfil([(-ww*.8,h*.92),(-ww*.8,b+.3),(0,b+.12),(ww*.8,b+.3),(ww*.8,h*.92)],-.035,.03,cor)
    if parede: m.cil(0,0,0,.001,.001,cor); [m.placa([(math.cos(a-.2)*.08,-.05,h*.5+math.sin(a-.2)*.08),(math.cos(a+.2)*.08,-.05,h*.5+math.sin(a+.2)*.08),(math.cos(a)*ww*.6,-.05,h*.5+math.sin(a)*ww*.6)],OURO) for a in[.785*i for i in range(8)]]
    m.vento=0
def velas(m,n,h=.45):
    for i in range(n):
        a=6.28*i/n; r=.0 if n==1 else .13; hh=h*R(m,.4,.8); x,y=math.cos(a)*r,math.sin(a)*r; m.cil(x,y,0,.07,hh,'#f1e6c8',7); m.brilho=1; m.vento=.2; m.torno(x,y,hh+.02,[(.02,0),(.04,.06),(0,.16)],5,'#ffb43a'); m.brilho=0; m.vento=0
def fogo(m,x,y,z,r,cores=('#ff7a1e','#ffc93c'),n=5):
    m.brilho=1; m.vento=.5
    for i in range(n): a=6.28*i/n; d=r*.45; m.torno(x+math.cos(a)*d,y+math.sin(a)*d,z,[(r*.28,0),(r*.4,r*.4),(r*.2,r*1.1),(0,r*1.7*R(m,.8,1.2))],5,cores[0])
    m.torno(x,y,z,[(r*.3,0),(r*.42,r*.5),(r*.2,r*1.3),(0,r*2.1)],6,cores[1]); m.brilho=m.vento=0
def fogueira(m,r=.5,panela=False):
    [m.bola(math.cos(a)*r,math.sin(a)*r,.05,r*.24,'#8c8a88',rz=r*.18,jit=.3) for a in[.785*i for i in range(8)]]
    for i in range(4): a=1.57*i+.4; m.tubo([(math.cos(a)*r*.75,math.sin(a)*r*.75,.06),(0,0,r*.5)],r*.12,'#6b3f24',6)
    fogo(m,0,0,.1,r*.55)
    if panela: [m.tubo([(math.cos(a)*r*1.2,math.sin(a)*r*1.2,0),(0,0,r*3)],.035,ESC,5) for a in(.5,2.6,4.7)]; m.torno(0,0,r*1.35,[(r*.35,0),(r*.6,r*.25),(r*.55,r*.7),(r*.62,r*.75)],10,'#3a3d48'); m.cil(0,0,r*2.02,r*.52,.02,'#c4793a',10); m.cil(0,0,r*2,.012,r,'#55586a',4)
def pocoes(m):
    m.torno(0,0,0,[(.34,0),(.42,.18),(.44,.26)],10,'#8a5a34'); [garrafa(m,x,y,.18,.13,.4,c) for x,y,c in((-.18,-.1,'#e0702c'),(.16,-.14,'#58c8ea'),(-.08,.15,'#d8e8f0'),(.2,.12,'#c85ad0'))]
def quadro(m,w,h,p,z=1.0,cor=OURO):
    m.caixa(0,.06,z,w,.08,h,cor); cs=[c for _,c,_ in p.l if sum(c)>120][:6]; n=len(cs)
    [m.caixa(0,.01-.004*i,z+.12+(h-.24)*(1-(i+1)/n),w-.24,.03,(h-.24)/n+.01,c) for i,(c,_) in enumerate(sorted(((c,y) for _,c,y in p.l if sum(c)>120),key=lambda t:t[1])[:6])]
def escada(m,w,h,cor=MAD,n=7,lado=False):
    for i in range(n):
        if lado: m.caixa(-w/2+w*(i+.5)/n,.5,0,w/n,1.0,h*(1-(i+.5)/n)*.8+.1,esc(cor,.85+.05*(i%4)),topo=esc(cor,1.15))
        else: m.caixa(0,.15+.28*i,0,w,.28,(i+1)*h*.8/n,esc(cor,.85+.05*(i%3)),topo=esc(cor,1.15))
    [m.caixa(s*(w/2+.05) if not lado else 0,.15+.14*n if not lado else (.5+s*.52),0,.08 if not lado else w,.28*n if not lado else .06,.25,ESC) for s in(-1,1)]
def escadinha(m,w,h): [m.caixa(s*w*.42,.1,0,.08,.08,h,MAD) for s in(-1,1)]; [m.caixa(0,.1,.25+i*.35,w*.8,.07,.06,'#a87444') for i in range(int(h/.35))]
def circulo(m,w,h,cor,estrela=True,quad=False):
    m.brilho=.7; m.entra(0,h/2,.02,e=(w/2,h/2,1)); n=32
    def anel(r,e=.03): A=[m.P((math.cos(6.28*i/n)*r,math.sin(6.28*i/n)*r,0)) for i in range(n)]; B=[m.P((math.cos(6.28*i/n)*(r-e),math.sin(6.28*i/n)*(r-e),0)) for i in range(n)]; m.faixa(A,B,cor)
    anel(1); anel(.93,.015)
    def lin_(a,b): 
        a,b=Vector(a),Vector(b); d=(b-a).normalized()*.014; nn=Vector((-d.y,d.x,0)); m.F([m.P(q) for q in(a-nn,b-nn,b+nn,a+nn)],cor)
    V=[(math.sin(6.28318*i/5)*.93,math.cos(6.28318*i/5)*.93,0) for i in range(5)]
    if estrela: [lin_(V[i],V[(i+2)%5]) for i in range(5)]; anel(.4,.02)
    if quad: Q=[(0,1,0),(1,0,0),(0,-1,0),(-1,0,0)]; [lin_(Q[i],Q[(i+1)%4]) for i in range(4)]; anel(.68,.02)
    m.sai(); m.brilho=0
def tenda(m,w,h,cor,cor2,tipo='A',listras=True,poste=MAD):
    if tipo=='A':   # canadense
        L=w*.62; n=6; [m.cil(0,y,0,.045,h*.95,poste,6) for y in(.1,L)]
        for s in(-1,1):
            for i in range(n):
                y0,y1=L*i/n,L*(i+1)/n; c=cor if i%2 or not listras else cor2; P=[(0,y0,h*.88),(0,y1,h*.88),(s*w*.42,y1,.1),(s*w*.42,y0,.1)]; m.placa(P if s<0 else P[::-1],c,.03,verso=esc(c,.7))
        m.caixa(0,L/2,0,w*.7,L*.9,.03,esc(cor2,.6))
    elif tipo=='quad':  # pavilhão
        d=w*.62; [m.cil(x*w*.4,d/2+y*d*.42,0,.05,h*.55,poste,6) for x in(-1,1) for y in(-1,1)]
        n=16; cy=d/2; A=[(math.cos(6.28*i/n)*w*.5,cy+math.sin(6.28*i/n)*d*.6,h*.55-(.18*h if i%2 else .08*h)) for i in range(n)]; B=[(math.cos(6.28*i/n)*w*.44,cy+math.sin(6.28*i/n)*d*.52,h*.58) for i in range(n)]
        t=(0,cy,h*.98); m.vento=.12
        for i in range(n): j=(i+1)%n; c=cor if (i//2)%2 or not listras else cor2; m.placa([A[i],A[j],B[j],B[i]],c,.0); m.placa([B[i],B[j],t],esc(c,1.08),.0)
        m.vento=0; m.bola(0,cy,h,.09,OURO)
def toldo(m,w,d,z,cor,cor2,n=8,queda=.5,y=0):
    for i in range(n):
        x0,x1=-w/2+w*i/n,-w/2+w*(i+1)/n; c=cor if i%2 else cor2; m.placa([(x0,y-d/2,z-queda),(x1,y-d/2,z-queda),(x1,y+d/2,z),(x0,y+d/2,z)],c,.05,verso=esc(c,.7)); m.vento=.2
        m.placa([(x0,y-d/2,z-queda-.22),((x0+x1)/2,y-d/2,z-queda-.32),(x1,y-d/2,z-queda-.22),(x1,y-d/2,z-queda),(x0,y-d/2,z-queda)],esc(c,.95),.03); m.vento=0
def barraca(m,w,h,cor,cor2,itens='comida',lados=True):
    d=1.1; [m.caixa(s*(w/2-.1),y,0,.1,.1,h*.9 if y>0 else h*.72,ESC) for s in(-1,1) for y in(-.45,.75)]; toldo(m,w,1.6,h*.95,cor,cor2,8,h*.18,.1)
    m.caixa(0,-.1,0,w*.86,.7,.62,MAD); m.caixa(0,-.1,.62,w*.9,.78,.05,'#efe6d2' if itens!='armas' else ESC); m.caixa(0,-.5,.3,w*.9,.02,.36,'#efe6d2' if itens!='armas' else ESC); n=int(w/.42)
    for i in range(n):
        x=-w*.4+w*.8*i/max(1,n-1)
        if itens=='comida': m.bola(x,-.1,.74,.16,m.r.choice(['#d8913c','#c0392b','#5a9a3c','#e3b83c','#a85a2c']),rz=.11,sub=1)
        elif itens=='armas': arma(m,x,.45,.4,1.0,m.r.choice(['espada','machado','escudo','redondo','lanca']))
        else: garrafa(m,x,-.1,.67,.1,.38,m.r.choice(['#3c8a4c','#c85ad0','#58c8ea','#e0702c']))
    if lados: caixote(m,-w*.45,-.75,0,.5,.5,.45); saco(m,w*.42,-.75,0,.25)
def caixas_frutas(m,w,cores,d=.6,z=0,n=None):
    n=n or len(cores); L=w/n
    for i in range(n): x=-w/2+L*(i+.5); m.caixa(x,0,z,L*.94,d,.35,MAD); [m.bola(x+R(m,-.3,.3)*L,R(m,-.3,.3)*d,z+.38,.1,cores[i%len(cores)],sub=1) for _ in range(7)]
def carroca_loja(m,w,h,lona=None,neve=False):
    L=w*.72; m.caixa(0,.2,.5,L,1.1,.35,MAD); [m.caixa(0,.2+s*.55,.5,L,.06,.55,esc(MAD,.85)) for s in(-1,1)]
    for x in(-L*.36,L*.36):
        for y in(-.42,.82): roda(m,x,y,.42,.42)
    m.tubo([(-L*.5,-.1,.6),(-w*.55,-.2,.5)],.05,ESC,5); m.tubo([(-L*.5,.5,.6),(-w*.55,.6,.5)],.05,ESC,5)
    [garrafa(m,-L*.38+i*L*.19,-.2,.86,.11,.42,c) for i,c in enumerate(['#3c8a4c','#c0862c','#5a3a8a','#58a8ea','#7a3226'])]
    if lona:
        n=8; [m.caixa(x,.2+s*.5,.8,.06,.06,h*.45,ESC) for x in(-L*.47,L*.47) for s in(-1,1)]; A=[(0-math.cos(3.14159*i/n)*.72+.2,h*.62+math.sin(3.14159*i/n)*h*.3) for i in range(n+1)]
        a=[m.P((-L*.54,y,z)) for y,z in A]; b=[m.P((L*.54,y,z)) for y,z in A]; m.faixa(b,a,lona,False); m.faixa(a,b,esc(lona,.6),False)
    else: caixote(m,-.7,.3,.85,.6,.6,.5); caixote(m,.1,.35,.85,.55,.55,.6); barril(m,.8,.3,.85,.3,.65)
def roda(m,x,y,z,r,cor='#7a4e2c',aro='#4c4f5c'):
    m.entra(x,y,z,rx=90); n=12
    for i in range(n): a=6.283*i/n; b=6.283*(i+1)/n; m.placa([(math.cos(a)*r,math.sin(a)*r,0),(math.cos(b)*r,math.sin(b)*r,0),(math.cos(b)*r*.82,math.sin(b)*r*.82,0),(math.cos(a)*r*.82,math.sin(a)*r*.82,0)],aro,.09)
    for i in range(4): a=math.pi*i/4; m.tubo([(-math.cos(a)*r*.85,-math.sin(a)*r*.85,0),(math.cos(a)*r*.85,math.sin(a)*r*.85,0)],.03,cor,4)
    m.cil(0,0,-.07,r*.18,.14,cor,7); m.sai()
def carrinho(m,w,h,carga='#2a2c3c'):
    m.caixa(0,0,.35,w*.5,.7,.45,MAD,tx=1.15,ty=1.1); m.bola(0,0,.8,w*.26,carga,ry=.32,rz=.22,jit=.7,sub=2); roda(m,w*.12,-.42,.32,.32); roda(m,w*.12,.42,.32,.32); [m.tubo([(-w*.2,s*.3,.6),(-w*.52,s*.33,.75)],.035,ESC,5) for s in(-1,1)]
def piano_orgao(m,w,h): [m.cil(-w/2+w*(i+.5)/14,.3,.0,w/32,h*(.35+.65*(1-i/14)),mix('#c98a4a','#6e4326',i/14),7) for i in range(14)]
def relogio(m,w,h): m.caixa(0,.2,0,w*.8,.42,h*.18,MAD); m.caixa(0,.2,h*.18,w*.6,.36,h*.5,ESC); m.caixa(0,.2,h*.66,w*.78,.42,h*.26,MAD); m.caixa(0,.2,h*.92,w*.7,.4,h*.08,MAD,tx=.6); m.entra(0,-.02,h*.79,rx=90); m.cil(0,0,0,w*.26,.03,'#f3ecd6',14); m.sai(); m.caixa(0,-.04,h*.79,.02,.01,.2,'#222222'); m.caixa(.06,-.04,h*.79,.12,.01,.02,'#222222'); m.caixa(0,.0,h*.32,.02,.02,h*.3,OURO); m.bola(0,0,h*.3,.09,OURO)
def lareira(m,w,h): blc='#6a7088'; [m.caixa(s*w*.38,.35,0,w*.24,.7,h*.42,esc(blc,.95)) for s in(-1,1)]; m.caixa(0,.6,0,w*.6,.2,h*.42,'#2a2430'); m.caixa(0,.35,h*.42,w,.78,.18,blc); m.caixa(0,.42,h*.47,w*.7,.6,h*.5,esc(blc,.9),tx=.7); fogo(m,0,.3,.08,w*.17); [m.tubo([(-w*.2,.2+.1*i,.08),(w*.2,.3,.1)],.06,'#5a3320',6) for i in(0,1)]
def bigorna(m,w=1.2): m.torno(0,0,0,[(.34,0),(.38,.1),(.32,.42)],9,MAD); m.caixa(0,0,.42,.34,.26,.12,'#4c5266'); m.caixa(0,0,.54,.22,.2,.1,'#4c5266'); m.caixa(.05,0,.64,.62,.28,.16,'#6a7490'); m.entra(-.26,0,.72,ry=-90); m.cil(0,0,0,.09,.34,'#6a7490',6,r1=0); m.sai(); m.tubo([(.3,-.1,.86),(.62,-.2,.9)],.03,MAD,5); m.caixa(.24,-.08,.8,.14,.12,.12,'#9aa4bc')
def estatua(m,w,h,cor,tipo='dama'):
    m.cil(0,0,0,w*.36,h*.08,esc(cor,.85),8); z=h*.08; hh=h-z
    if tipo=='dama': m.torno(0,0,z,[(w*.3,0),(w*.2,hh*.25),(w*.13,hh*.5),(w*.18,hh*.66),(w*.07,hh*.76)],10,cor); m.bola(0,0,z+hh*.87,w*.13,cor,rz=hh*.09,sub=2); m.tubo([(0,w*.05,z+hh*.95),(w*.1,w*.14,z+hh*.7),(w*.05,w*.16,z+hh*.45)],[w*.1,w*.09,.01],esc(cor,1.1),6); m.tubo([(w*.16,0,z+hh*.66),(w*.28,-w*.1,z+hh*.55),(w*.12,-w*.2,z+hh*.7)],w*.045,cor,6); m.tubo([(-w*.16,0,z+hh*.66),(-w*.22,-w*.06,z+hh*.45),(-w*.05,-w*.2,z+hh*.48)],w*.045,cor,6)
    else: dragao(m,w*.9,hh*.95,cor,esc(cor,1.15),z=z,sentado=True)
def dragao(m,w,h,cor,asa,z=0,sentado=True,olhos='#58c8ea'):
    m.entra(0,0,z); m.bola(0,.05*h,h*.24,h*.17,cor,ry=h*.2,rz=h*.22,sub=2,jit=.1); P=[(0,-.02*h,h*.38),(0,-.1*h,h*.55),(0,-.05*h,h*.72),(0,-.12*h,h*.84)]; m.tubo(P,[h*.11,h*.075,h*.06,h*.06],cor,8)
    m.bola(0,-h*.15,h*.87,h*.075,cor,ry=h*.09,sub=2); m.caixa(0,-h*.26,h*.82,h*.08,h*.14,h*.06,cor,tx=.8); [m.tubo([(s*h*.04,-h*.1,h*.92),(s*h*.08,h*.02,h*1.0)],[h*.022,.001],asa,5) for s in(-1,1)]
    m.brilho=.8; [m.bola(s*h*.05,-h*.2,h*.89,h*.014,olhos,sub=0) for s in(-1,1)]; m.brilho=0
    for s in(-1,1):
        m.tubo([(s*h*.12,-h*.02,h*.3),(s*h*.17,-h*.14,h*.14),(s*h*.15,-h*.2,0)],[h*.075,h*.05,h*.04],cor,6); m.tubo([(s*h*.09,-h*.1,h*.36),(s*h*.12,-h*.22,h*.2),(s*h*.1,-h*.26,.0)],[h*.045,h*.035,h*.03],cor,6); m.bola(s*h*.14,h*.12,h*.12,h*.1,cor,sub=1)
        b=Vector((s*h*.09,h*.08,h*.42)); c=Vector((s*w*.32,h*.14,h*.86)); D=[Vector((s*w*.5,h*.1,h*.66)),Vector((s*w*.47,h*.06,h*.34)),Vector((s*w*.32,h*.08,h*.2)),Vector((s*h*.12,h*.12,h*.2))]
        m.tubo([b,c],[h*.035,h*.022],cor,5); [m.tubo([c,d],[h*.018,h*.004],cor,4) for d in D[:3]]
        m.vento=.1
        ps=[c,D[0],(D[0]+D[1])/2*.92+c*.08,D[1],(D[1]+D[2])/2*.9+c*.1,D[2],(D[2]+D[3])/2*.92+b*.08,D[3],b]
        for i in range(1,len(ps)-1): m.placa([ps[0],ps[i],ps[i+1]] if s>0 else [ps[0],ps[i+1],ps[i]],asa,.0)
        m.vento=0
    m.tubo([(0,h*.15,h*.12),(h*.2,h*.26,h*.06),(h*.36,h*.12,h*.04),(h*.42,-h*.05,h*.05)],[h*.09,h*.06,h*.035,.001],cor,6); [m.placa([(-.01,h*(.02+.05*i),h*(.44-.05*i)),(0,h*(.1+.05*i),h*(.5-.05*i)),(.01,h*(.09+.04*i),h*(.38-.05*i))],asa,.03) for i in range(4)]
    m.sai()
def recorte(m,w,h,img,caixa=None,esp=None,z=0,deitado=False,cel=2,y=0):   # o desenho original vira relevo 3D: pixels iguais juntam-se em caixinhas
    from PIL import Image
    import os,cores
    try: im=Image.open(os.path.join(cores.ORIG,img)).convert('RGBA')
    except Exception: m.caixa(0,0,0,w,.3,h,'#888888'); return
    if caixa: im=im.crop(caixa)
    bb=im.getbbox()
    if not bb: return
    while max(im.width,im.height)/cel>70: cel+=1
    W,H=max(1,im.width//cel),max(1,im.height//cel); im2=im.resize((W,H),0); a=im2.split()[3]; q=im2.convert('RGB').quantize(14,method=0); pal=q.getpalette(); ix=q.load(); al=a.load()
    g=[[ix[x,yy] if al[x,yy]>140 else -1 for x in range(W)] for yy in range(H)]; px=w/W; pz=h/H; esp=esp or max(.12,min(.5,w*.22)); feito=[[False]*W for _ in range(H)]
    for yy in range(H):
        for x in range(W):
            c=g[yy][x]
            if c<0 or feito[yy][x]: continue
            x1=x
            while x1+1<W and g[yy][x1+1]==c and not feito[yy][x1+1]: x1+=1
            y1=yy
            while y1+1<H and all(g[y1+1][i]==c and not feito[y1+1][i] for i in range(x,x1+1)): y1+=1
            for j in range(yy,y1+1):
                for i in range(x,x1+1): feito[j][i]=True
            cor=pal[c*3:c*3+3]; X0,X1=(x-W/2)*px,(x1+1-W/2)*px; Z0,Z1=(H-y1-1)*pz,(H-yy)*pz
            borda=lambda i,j: i<0 or j<0 or i>=W or j>=H or g[j][i]<0
            if deitado: 
                k=.03; m.F([m.P(t) for t in((X0,Z0,k),(X1,Z0,k),(X1,Z1,k),(X0,Z1,k))],cor)
            else:
                f,b=-esp/2+y,esp/2+y; Z0+=z; Z1+=z
                m.F([m.P(t) for t in((X0,f,Z0),(X1,f,Z0),(X1,f,Z1),(X0,f,Z1))],cor); m.F([m.P(t) for t in((X1,b,Z0),(X0,b,Z0),(X0,b,Z1),(X1,b,Z1))],esc(cor,.8))
                if any(borda(i,yy-1) for i in range(x,x1+1)): m.F([m.P(t) for t in((X0,f,Z1),(X1,f,Z1),(X1,b,Z1),(X0,b,Z1))],esc(cor,1.12))
                if any(borda(x-1,j) for j in range(yy,y1+1)): m.F([m.P(t) for t in((X0,b,Z0),(X0,f,Z0),(X0,f,Z1),(X0,b,Z1))],esc(cor,.8))
                if any(borda(x1+1,j) for j in range(yy,y1+1)): m.F([m.P(t) for t in((X1,f,Z0),(X1,b,Z0),(X1,b,Z1),(X1,f,Z1))],esc(cor,.8))
