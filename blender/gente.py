# GENTE E MONSTROS DE DUAS PERNAS: um boneco de peças (cabeça grande, 1,6 m) montado por receita — pele, cabelo, elmo, roupa, arma, asas…
from moveis import *
FERRO='#8fa9d6'; ACO='#6f82a8'; COURO='#6b4028'; OURO_='#e0a83a'
def prende(m,o): m.osso=o
def rosto(m,p):
    o=p.get('olho','#3f6cc0'); pele=p['pele']; y=-.262; z=1.12; b=p.get('brilha')
    prende(m,'cabeca')
    if p.get('ciclope'): return olho(m,0,-.2,z+.05,.13,'#181018',(0,-1,0),o)
    if p.get('olhos_fechados'): return [m.caixa(s*.11,y+.005,z,.09,.02,.018,'#2a1a18') for s in(-1,1)]
    for s in(-1,1):
        if b: m.brilho=1; m.caixa(s*.11,y,z-.03,.085,.03,.075,o); m.brilho=0
        else: m.caixa(s*.11,y+.004,z-.055,.075,.02,.12,'#20161c'); m.caixa(s*.11,y-.004,z-.05,.05,.02,.062,o); m.caixa(s*.11-.014,y-.009,z+.012,.024,.02,.026,'#ffffff')
        if p.get('sobr',1): m.entra(s*.11,y-.004,z+.092,ry=s*(-8 if not p.get('bravo') else 16)); m.caixa(0,0,0,.1,.03,.024,p.get('corsobr') or esc(p.get('cabelo',('',esc(pele,.5)))[1] if p.get('cabelo') else esc(pele,.5),.75)); m.sai()
    if not p.get('sem_boca'): m.caixa(0,-.258,z-.142,.07,.02,.018,esc(pele,.55))
    if p.get('nariz',1): m.caixa(0,-.272,z-.075,.045,.05,.05,esc(pele,.93))
def cabeca(m,p):
    pele=p['pele']; t=p.get('cab','normal'); prende(m,'cabeca')
    if t=='caveira':
        m.bola(0,.0,1.2,.29,pele,ry=.28,rz=.26,sub=2); m.caixa(0,-.09,.9,.3,.3,.13,esc(pele,.95)); [m.caixa(-.1+.067*i,-.245,.9,.045,.02,.08,'#fffaf0') for i in range(4)]; m.brilho=1 if p.get('brilha') else 0
        [m.bola(s*.115,-.225,1.15,.085,'#15101a',ry=.06) for s in(-1,1)]; [m.caixa(s*.115,-.29,1.13,.05,.02,.05,p.get('olho','#e04030')) for s in(-1,1)]; m.brilho=0; return m.caixa(0,-.275,1.02,.05,.03,.06,'#15101a')
    m.bola(0,0,1.15,.29,pele,ry=.265,rz=.285,sub=2)
    if t=='normal': [m.bola(s*.285,.0,1.1,.05,esc(pele,.96),sub=0) for s in(-1,1)] if not p.get('capuz') else None
    if t in('orc','goblin'):
        L=.34 if t=='goblin' else .22; [m.tubo([(s*.25,0,1.13),(s*(.27+L*.6),.02,1.2),(s*(.27+L),.05,1.24)],[.075,.06,.004],esc(pele,.95),5) for s in(-1,1)]; m.caixa(0,-.1,.9,.36,.3,.14,esc(pele,.95),tx=1.05); [m.cil(s*.1,-.255,.99,.026,.1,'#fff4dc',5,r1=0) for s in(-1,1)]
        if t=='goblin': m.tubo([(0,-.25,1.1),(0,-.42,1.04),(0,-.4,.98)],[.05,.045,.02],esc(pele,1.05),5)
    if t in('gnoll','kobold','lagarto','lobo','raposa'):
        L={'gnoll':.26,'kobold':.24,'lagarto':.24}.get(t,.24); m.caixa(0,-.24-L/2,1.0,.2,L+.06,.12,esc(pele,1.05),tx=.85); prende(m,'mandibula'); m.caixa(0,-.22-L/2,.94,.17,L,.06,esc(pele,.8)); prende(m,'cabeca'); m.caixa(0,-.27-L,1.075,.07,.05,.05,'#1c1418' if t!='lagarto' else esc(pele,.6)); [m.cil(s*.07,-.24-L,.955,.016,.06,'#fff4dc',4,r1=0) for s in(-1,1)]
        if t in('gnoll','lobo','raposa'): [m.tubo([(s*.16,.02,1.34),(s*.24,.03,1.56),(s*.25,.03,1.66)],[.085,.06,.004],esc(pele,.9),4) for s in(-1,1)]
        if t in('kobold','lagarto'): [m.placa([(0,.05+.08*i,1.43-.06*i),(0,.16+.09*i,1.52-.08*i),(0,.2+.06*i,1.34-.08*i)],p.get('crista',esc(pele,.6)),.03) for i in range(4)]
        if t=='kobold': [m.placa([(s*.26,0,1.1),(s*.5,.12,1.3),(s*.44,.16,1.12),(s*.46,.18,.98),(s*.27,.08,1.0)],p.get('crista','#3f7a4a'),.02) for s in(-1,1)]
    if t=='vampiro': [m.tubo([(s*.27,0,1.12),(s*.42,.04,1.3)],[.06,.003],pele,4) for s in(-1,1)]; [m.cil(s*.04,-.268,.955,.014,.035,'#ffffff',4,r1=0) for s in(-1,1)]
    if t=='elfo': [m.tubo([(s*.27,0,1.12),(s*.44,.06,1.24)],[.055,.003],pele,4) for s in(-1,1)]
    if t=='demonio': m.caixa(0,-.12,.9,.3,.26,.12,esc(pele,.95),tx=1.1); [m.cil(s*.08,-.25,.98,.02,.07,'#fff4dc',4,r1=0) for s in(-1,1)]; [m.tubo([(s*.26,0,1.15),(s*.44,.05,1.24)],[.07,.003],pele,4) for s in(-1,1)]
    if t=='zumbi': m.caixa(.02,-.255,.92,.16,.05,.1,'#3a1418'); [m.bola(s*.115,-.22,1.13,r,'#f0ead8',sub=1) for s,r in((-1,.085),(1,.065))]; [m.bola(s*.115,-.295,1.13,.022,'#c03020',sub=0) for s in(-1,1)]; return
    if t=='alien': [m.bola(s*.13,-.2,1.12,.09,'#e8c03c',ry=.06,sub=1) for s in(-1,1)]; olho(m,0,-.21,1.28,.08,'#181018',(0,-1,0),'#58d0e0'); [m.tubo([(s*.12,0,1.4),(s*.2,0,1.6)],[.03,.05],pele,5) for s in(-1,1)]; return
    rosto(m,p)
def cabelo(m,e,c):
    prende(m,'cabeca'); cl=esc(c,1.18)
    if e in('careca',): return
    if e=='calvo': [m.bola(s*.24,.06,1.12,.1,c,ry=.2,rz=.17,jit=.2) for s in(-1,1)]; return m.bola(0,.2,1.08,.2,c,ry=.12,rz=.17)
    if e=='moicano': return [m.cil(0,-.12+.085*i,1.36+.05*math.sin(i*.8),.055,.26-.02*abs(i-2),c if i%2 else cl,5,r1=.01) for i in range(6)]
    m.bola(0,.045,1.21,.318,c,ry=.3,rz=.292,sub=2,cima=cl,jit=.05)
    fr=[(-.19,.12),(-.07,.09),(.06,.11),(.18,.1)]
    if e not in('coque','trancas_afro'): [m.placa([(x-.09,-.245+abs(x)*.25,1.37),(x+.09,-.245+abs(x)*.25,1.37),(x+.02,-.295+abs(x)*.3,1.37-l*1.45)],cl if i%2 else c,.035) for i,(x,l) in enumerate(fr)]
    if e in('longo','tranca'): m.caixa(0,.17,.72,.48,.18,.5,c,tx=1.1); [m.caixa(s*.275,-.02,.82,.09,.2,.42,c,tx=.9) for s in(-1,1)]
    if e=='medio': m.caixa(0,.14,.9,.52,.24,.3,c,tx=1.05); [m.caixa(s*.28,-.03,.93,.08,.2,.28,c) for s in(-1,1)]
    if e in('rabo','tranca'): m.tubo([(0,.28,1.35),(0,.46,1.3),(0,.5,1.0),(0,.46,.72)],[.07,.1,.09,.01],cl,6)
    if e=='marias': [m.tubo([(s*.28,.05,1.28),(s*.46,.08,1.3),(s*.5,.08,1.02)],[.07,.11,.03],cl,6) for s in(-1,1)]
    if e=='coque': m.bola(0,.16,1.52,.14,cl,jit=.1); m.torno(0,.12,1.42,[(.1,0),(.1,.04)],7,'#c83a4a')
    if e=='espetado': [m.tubo([(x,y,1.38),(x*2.0,y*1.7-.02,1.58+.05*(i%2))],[.1,.004],cl if i%2 else c,4) for i,(x,y) in enumerate(((-.16,0),(0,-.1),(.15,-.02),(-.08,.12),(.1,.14),(-.22,.12),(.22,.13)))]
    if e=='grisalho_solto': [m.bola(s*.27,.05,1.12,.12,cl,jit=.4,rz=.19) for s in(-1,1)]
def barba(m,c,tam=1):
    prende(m,'cabeca'); m.bola(0,-.13,.98,.2,c,ry=.16,rz=.12,sub=1,jit=.1); m.caixa(0,-.275,1.0,.19,.04,.04,esc(c,1.12))
    if tam>1: m.tubo([(0,-.22,.96),(0,-.27,.8),(0,-.24,.62 if tam<3 else .45)],[.15,.12,.02],esc(c,1.06),6)
    [m.caixa(s*.25,-.08,.98,.05,.14,.18,c) for s in(-1,1)]
def capuz(m,c,fundo=None,ponta=True):
    prende(m,'cabeca'); m.bola(0,.075,1.19,.35,c,ry=.31,rz=.345,sub=2,cima=esc(c,1.12)); P=[(.3*math.cos(a),-.17-.05*math.sin(a),1.15+.31*math.sin(a)) for a in[-.75+.41*i for i in range(12)]]; m.tubo(P,.052,esc(c,1.15),5)
    if ponta: m.tubo([(0,.1,1.48),(0,.3,1.5),(0,.42,1.36)],[.14,.09,.004],c,6)
    prende(m,'tronco'); m.torno(0,.02,.78,[(.3,0),(.25,.1),(.18,.16)],9,esc(c,.92))
def chapeu(m,t,c,c2=OURO_):
    prende(m,'cabeca')
    if t in('mago','bruxa'): m.torno(0,.02,1.3,[(.52,0),(.5,.03),(.3,.05)],12,c); m.torno(0,.02,1.35,[(.3,0,c2),(.29,.06,c2),(.23,.2,c),(.13,.4,c)],10,c); m.tubo([(0,.02,1.72),(.05,.08,1.9),(.16,.14,1.93)],[.14,.07,.003],c,7); return m.caixa(0,-.28,1.36,.09,.03,.09,OURO_)
    if t=='palha': m.torno(0,.02,1.32,[(.48,0),(.46,.03),(.27,.05),(.25,.2),(.15,.25)],12,c); return m.torno(0,.02,1.37,[(.275,0),(.272,.05)],12,c2)
    if t=='mosqueteiro': m.entra(0,.02,1.32,ry=7); m.torno(0,0,0,[(.5,.05),(.47,0),(.28,.04),(.27,.2),(.17,.24)],12,c); m.torno(0,0,.05,[(.285,0),(.28,.06)],12,c2); m.tubo([(.2,.1,.1),(.36,.2,.32),(.3,.42,.42)],[.03,.08,.004],p_pluma(c2),5); return m.sai()
    if t=='gorro': m.bola(0,.04,1.24,.325,c,ry=.305,rz=.29,sub=2,corte=.0); return m.torno(0,.04,1.2,[(.345,0),(.35,.1)],12,c2)
    if t=='arqueiro': m.bola(0,.04,1.26,.33,c,ry=.33,rz=.25,sub=2,corte=.0); m.placa([(-.3,-.1,1.3),(.3,-.1,1.3),(.12,-.44,1.27),(-.12,-.44,1.27)],esc(c,.85),.04); return m.tubo([(.24,.08,1.38),(.34,.26,1.62)],[.05,.004],c2,4)
    if t=='pescador': m.torno(0,.02,1.24,[(.46,-.04),(.44,0),(.31,.05),(.28,.2),(.16,.28)],12,c); return
    if t=='boina': m.bola(.05,.03,1.42,.33,c,ry=.3,rz=.11,sub=1); return
    if t=='mitra': m.perfil([(-.27,1.28),(.27,1.28),(.3,1.55),(0,1.95),(-.3,1.55)],-.16,.2,c,esc(c,.85)); m.caixa(0,-.17,1.3,.07,.03,.5,c2); m.caixa(0,-.17,1.56,.24,.03,.07,c2); return m.torno(0,.02,1.26,[(.32,0),(.32,.07)],12,c2)
    if t=='coroa': m.torno(0,.0,1.36,[(.29,0),(.3,.1)],10,c); return [m.cil(.29*math.cos(a),.29*math.sin(a),1.45,.05,.16+(.1 if i==0 else 0),c,4,r1=0) for i,a in enumerate([-1.57+.785*i for i in range(8)])]
    if t=='halo': m.brilho=.8; m.entra(0,.05,1.68); m.torno(0,0,0,[(.24,0),(.28,.03),(.24,.05)],14,c); m.sai(); m.brilho=0
    if t=='flores': return [m.bola(.29*math.cos(a),.03+.28*math.sin(a),1.36,.05,c if i%2 else c2,sub=0) for i,a in enumerate([.63*i for i in range(10)])]
    if t=='cocar': return [m.tubo([(.2*math.cos(a),.05,1.3+.2*math.sin(a)),(.44*math.cos(a),.12,1.3+.46*math.sin(a))],[.05,.004],c if i%2 else c2,4) for i,a in enumerate([.4+.33*i for i in range(8)])]
    if t=='galhos': [galho(m,(s*.15,.05,1.4),0 if s>0 else 3.14,1.0,.42,.035,c,1,.4) for s in(-1,1)]; m.osso='cabeca'; return
def p_pluma(c): return c
def elmo(m,t,c,c2=OURO_,pl=None,olho_='#ff4030'):
    prende(m,'cabeca'); esc_=esc(c,.8)
    m.bola(0,.03,1.21,.33,c,ry=.31,rz=.3,sub=2,corte=-.1,cima=esc(c,1.2))
    if t!='aberto': [m.caixa(s*.275,-.09,.98,.07,.24,.3,esc(c,.95)) for s in(-1,1)]; m.caixa(0,.2,.94,.46,.16,.34,esc(c,.9))
    m.torno(0,.03,1.22,[(.342,0),(.342,.05)],14,c2)
    if t in('nasal','viking'): m.caixa(0,-.295,1.05,.055,.04,.26,c2)
    if t in('fechado','sombrio'):
        m.caixa(0,-.17,.92,.5,.24,.4,c,tx=1.02); m.caixa(0,-.295,1.1,.42,.02,.075,'#100c14'); m.brilho=1 if t=='sombrio' else 0; [m.caixa(s*.11,-.31,1.115,.07,.02,.045,olho_ if t=='sombrio' else '#cfe4ff') for s in(-1,1)]; m.brilho=0; [m.caixa(x,-.297,.96,.02,.02,.09,'#100c14') for x in(-.08,-.03,.03,.08)]
    if t=='sombrio': [m.cil(x,.02,1.42,.045,h,c2,4,r1=0) for x,h in((-.2,.22),(0,.34),(.2,.22))]
    if t=='viking': chifres(m,'boi','#f0e4cc')
    if t=='coroado': [m.cil(.31*math.cos(a),.03+.29*math.sin(a),1.28,.05,.3 if i==0 else .2,c2,4,r1=0) for i,a in enumerate([-1.57+.785*i for i in range(8)])]
    if t=='samurai': m.torno(0,.05,1.16,[(.46,-.12),(.36,.06)],12,esc(c,.9)); m.entra(0,-.3,1.34); [m.tubo([(0,0,0),(s*.2,0,.1),(s*.26,.02,.36)],[.045,.045,.004],c2,4) for s in(-1,1)]; m.sai()
    if t=='alado': [m.placa([(s*.32,.0,1.2),(s*.56,.12,1.62),(s*.42,.14,1.4),(s*.5,.2,1.3),(s*.34,.12,1.14)],c2,.03) for s in(-1,1)]
    if t=='conico': m.cil(0,.03,1.44,.2,.24,esc(c,1.1),10,r1=0); m.caixa(0,-.295,1.05,.055,.04,.24,c2)
    if t=='astro': m.bola(0,0,1.17,.37,'#e8eef4',ry=.35,rz=.36,sub=2); m.bola(0,-.09,1.17,.29,'#2f3a5a',ry=.3,rz=.24,sub=2,cima='#5a6c9a')
    if pl: m.tubo([(0,-.12,1.5),(0,.06,1.66),(0,.3,1.6),(0,.42,1.36)],[.03,.08,.08,.01],pl,5)
def chifres(m,t,c):
    prende(m,'cabeca')
    P={'boi':[(.25,0,1.28),(.46,0,1.34),(.5,-.03,1.58)],'demo':[(.17,-.02,1.36),(.32,0,1.56),(.24,.03,1.8)],'carneiro':[(.2,0,1.36),(.42,.12,1.46),(.56,.02,1.28),(.44,-.12,1.12)],'curto':[(.14,-.06,1.38),(.2,-.08,1.54)],'alto':[(.14,0,1.38),(.2,.06,1.64),(.14,.12,1.92)]}[t]
    [m.tubo([(s*x,y,z) for x,y,z in P],[.075,.06,.045,.004][:len(P)-1]+[.004],c,6) for s in(-1,1)]
def corpo(m,p):
    r=p.get('roupa','#7a6a58'); r2=p.get('roupa2',esc(r,.8)); g=p.get('gordo',1.0); pele=p['pele']; perna=p.get('calca',esc(r,.7)); bota=p.get('bota',COURO); o=p.get('ombro',.25); q=p.get('perna',.48); k=p.get('pesc',.88); L=p.get('braco',.34); cx=p.get('coxa',.1); rl=p.get('rp',.085); rb=p.get('rb',.068)
    prende(m,'tronco')
    if p.get('ossos_'):   # esqueleto: costelas, coluna, ossos nos membros
        OS=pele; m.tubo([(0,.02,q),(0,.02,k+.04)],.04,OS,6); [m.torno(0,0,q+.12+.075*i,[(.15+.012*i,0),(.15+.012*i,.035)],9,OS) for i in range(4)]; m.caixa(0,0,k-.1,.42,.1,.05,OS); prende(m,'quadril'); m.caixa(0,0,q-.03,.26,.16,.09,OS)
        for s,n in((-1,'d'),(1,'e')):
            prende(m,'braco_'+n); m.bola(s*o,0,k-.08,.06,OS,sub=1); m.cil(s*(o+.015),0,k-.08-L*.5,.032,L*.5,OS,6); prende(m,'mao_'+n); m.cil(s*(o+.03),0,k-.08-L,.03,L*.5,OS,6); m.bola(s*(o+.035),-.01,k-.08-L,.055,OS,sub=1)
            prende(m,'perna_'+n); m.cil(s*cx,0,q*.5,.038,q*.5,OS,6); prende(m,'pe_'+n); m.cil(s*cx,0,.05,.034,q*.45,OS,6); m.caixa(s*cx,-.05,0,.09,.2,.06,OS)
        if p.get('roupa'): prende(m,'quadril'); m.torno(0,0,q-.16,[(.2,0),(.17,.2)],8,r)
        return
    m.entra(0,0,0,e=(1,.74,1)); 
    m.torno(0,0,q-.02,[(.185*g,0),(.215*g,.1),(o*.96*g,k-q-.12),(o*.8,k-q-.02),(.1,k-q+.05)],9,r if not p.get('nu') else pele); m.sai()
    if p.get('peito'): m.caixa(0,-.165*g,q+.14,.26*g,.05,k-q-.26,p['peito'],tx=1.12)
    if p.get('avental'): prende(m,'quadril'); m.caixa(0,-.17*g,q-.3,.28,.03,.36,p['avental'],tx=.95); prende(m,'tronco'); m.caixa(0,-.18*g,q+.03,.22,.03,.2,p['avental'])
    if p.get('cinto',1) and not p.get('nu'): m.entra(0,0,0,e=(1,.76,1)); m.torno(0,0,q+.05,[(.222*g,0),(.224*g,.055)],9,p.get('corcinto','#4a3020')); m.sai(); m.caixa(0,-.172*g,q+.045,.07,.03,.065,OURO_)
    if p.get('faixa'): m.entra(0,-.01,q+.22,ry=38); m.torno(0,0,0,[(.27*g,0),(.27*g,.06)],9,p['faixa']); m.sai()
    if p.get('gola'): m.torno(0,0,k-.06,[(.24,0),(.17,.1)],9,p['gola'])
    if p.get('cachecol'): m.torno(0,0,k-.03,[(.2,0),(.22,.05),(.18,.1)],9,p['cachecol']); m.caixa(.1,-.19,k-.24,.1,.04,.22,p['cachecol'])
    if p.get('colete'): [m.caixa(s*.125*g,-.14*g,q+.03,.11,.07,k-q-.12,p['colete']) for s in(-1,1)]
    if p.get('saia'):   # vestido / túnica comprida: presa no quadril, esconde as pernas
        prende(m,'quadril'); b=p.get('barra',esc(p['saia'],.8)); h0=p.get('saia_h',.04); m.entra(0,0,0,e=(1,.88,1)); m.torno(0,0,h0,[(.31*g,0,b),(.305*g,.05,b),(.25*g,(q-h0)*.6),(.2*g,q-h0+.07)],10,p['saia']); m.sai()
        if p.get('frente'): m.caixa(0,-.2*g,h0+.03,.16,.13,q-h0,p['frente'],ty=.5)
    if p.get('tanga'): prende(m,'quadril'); m.torno(0,0,q-.14,[(.21*g,0),(.19*g,.18)],8,p['tanga']); m.caixa(0,-.16*g,q-.26,.16,.03,.22,esc(p['tanga'],.85))
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'perna_'+n); m.cil(s*cx,0,q*.5-.02,rl*.95,q*.52+.03,perna if not p.get('nu') else pele,7,r1=rl*1.12); prende(m,'pe_'+n); m.cil(s*cx,0,.08,rl*.92,q*.44,bota if p.get('bota_alta',1) and not p.get('nu') else (pele if p.get('nu') else perna),7,r1=rl)
        cb=bota if not p.get('nu') else esc(pele,.9); m.caixa(s*cx,-.045,0,rl*2.05,rl*3.1,.1,cb,tx=.86,ty=.82)
        if p.get('garra'): [m.cil(s*cx+x,-.045-rl*1.6,.02,.018,.05,'#2a2020',4,r1=0) for x in(-.05,0,.05)]
        mg=p.get('manga',r) if not p.get('nu') else pele; prende(m,'braco_'+n); z=k-.08; m.bola(s*o,0,z,rb*1.25,mg,sub=1); m.cil(s*(o+.015),0,z-L*.5,rb*.98,L*.5,mg,7,r1=rb*1.1)
        mc=(p.get('luva') or (mg if p.get('manga_longa',1) else pele)) if not p.get('nu') else pele; prende(m,'mao_'+n); m.cil(s*(o+.03),0,z-L+.02,rb*(1.35 if p.get('manga_larga') else .85),L*.5,mc,7,r1=rb*.98); m.bola(s*(o+.035),-.012,z-L,rb*1.12,p.get('mao') or p.get('luva') or pele,sub=1)
        if p.get('garra'): [m.tubo([(s*(o+.035)+x,-.05,z-L-.03),(s*(o+.035)+x*1.2,-.12,z-L-.13)],[.02,.002],p.get('corgarra','#2a2020'),4) for x in(-.04,0,.04)]
        if p.get('ombreira'):
            prende(m,'braco_'+n); c=p['ombreira']; m.bola(s*(o+.03),0,z+.035,rb*2.05,c,ry=rb*2.1,rz=rb*1.6,sub=1,corte=-.3,cima=esc(c,1.2)); 
            if p.get('espinhos'): [m.cil(s*(o+.05+.05*i),0,z+.1-.03*i,.03,.16,p['espinhos'],4,r1=0) for i in(0,1)]
    prende(m,'capa')
    if p.get('capa'): c=p['capa']; b=p.get('capa_h',.14); [m.placa([(-.2,.15,k-.04),(.2,.15,k-.04),(.33,.27,b),(0,.31,b-.03),(-.33,.27,b)],c,.035,esc(c,.7))]
    if p.get('mochila'): prende(m,'tronco'); m.caixa(0,.25,q+.05,.36,.2,.36,p['mochila'],tx=.9); m.caixa(0,.37,q+.1,.2,.08,.18,esc(p['mochila'],.85))
    if p.get('aljava'): prende(m,'tronco'); m.entra(.08,.21,q+.1,ry=22); m.cil(0,0,0,.075,.42,p['aljava'],7); [m.tubo([(x,0,.42),(x,0,.54)],[.012,.03],c,4) for x,c in((-.04,'#e8e0d0'),(.0,'#c83a2c'),(.04,'#e8e0d0'))]; m.sai()
def cauda(m,t,c,p):
    q=p.get('perna',.48); prende(m,'cauda')
    if t=='lagarto': m.tubo([(0,.1,q),(0,.3,q-.12),(0,.42,q-.2)],[.12,.1,.08],c,6); prende(m,'cauda2'); m.tubo([(0,.4,q-.19),(0,.62,q-.28),(0,.84,q-.24)],[.08,.05,.003],c,6)
    elif t=='fina': m.tubo([(0,.1,q),(0,.3,q-.06),(0,.42,q-.1)],[.035,.03,.028],c,5); prende(m,'cauda2'); m.tubo([(0,.4,q-.1),(0,.6,q-.02),(0,.72,q+.12)],[.028,.024,.02],c,5); m.cil(0,.72,q+.11,.06,.12,p.get('ponta',c),4,r1=0)
    else: m.tubo([(0,.1,q),(0,.3,q-.02),(0,.42,q-.04)],[.06,.09,.09],c,6); prende(m,'cauda2'); m.tubo([(0,.4,q-.04),(0,.6,q+.04),(0,.74,q+.02)],[.09,.08,.004],c,6)
def asas_(m,t,c,c2,e=1,p=None):   # morcego | pena | cristal — presas em asa_ e ponta_ (duas partes, batem de verdade)
    k=(p or {}).get('pesc',.88); z=k-.13; 
    for s,n in((-1,'d'),(1,'e')):
        a=(s*.1,.13,z); b=(s*.6,.16,z+.15*1); f=(s*(.6+.62*e),.2,z+.02+.35*(e-1))
        b2=(s*(.1+.5*e),.16,z+.3*e)
        if t=='morcego':
            prende(m,'asa_'+n); m.tubo([a,b2],[.035,.028],c2,5); m.placa([a,b2,(s*(.1+.46*e),.17,z-.25*e),(s*.24,.15,z-.18*e)],c,.012); m.tubo([b2,(b2[0],.17,b2[2]+.12)],[.02,.002],'#f0e4cc',4)
            prende(m,'ponta_'+n); m.tubo([b2,f],[.028,.006],c2,5); m.placa([b2,f,(s*(.1+.9*e),.18,z-.18*e),(s*(.1+.72*e),.18,z-.05*e),(s*(.1+.46*e),.17,z-.25*e)],c,.012)
        else:
            prende(m,'asa_'+n); m.tubo([a,b2],[.06,.05],c,6); [m.placa([(s*(.12+.5*e*i/4),.15,z+.3*e*i/4+.03),(s*(.24+.5*e*i/4),.16,z+.3*e*i/4),(s*(.26+.5*e*i/4),.18,z-.34*e+.12*e*i/4)],c if i%2 else c2,.015) for i in range(5)]
            prende(m,'ponta_'+n); m.tubo([b2,f],[.05,.02],c,6); [m.placa([(b2[0]+(f[0]-b2[0])*i/5,.16,b2[2]+(f[2]-b2[2])*i/5+.03),(b2[0]+(f[0]-b2[0])*(i+1)/5,.17,b2[2]+(f[2]-b2[2])*(i+1)/5),(b2[0]+(f[0]-b2[0])*(i+1.4)/5,.19,b2[2]-.42*e+.1*e*i/5)],c2 if i%2 else c,.015) for i in range(5)]
def arma_(m,t,c,c2,p,mao='d'):   # origem na mão; lâmina aponta para a frente (braço caído) e para cima (braço erguido)
    o=p.get('ombro',.25); k=p.get('pesc',.88); L=p.get('braco',.34); s=-1 if mao=='d' else 1; prende(m,'arma_'+mao); e=p.get('arma_e',1); m.entra(s*(o+.04),-.02,k-.08-L,e=e)
    if t in('espada','espadao','cimitarra','adaga','serrada','osso','bastarda'):
        T={'espada':.72,'espadao':1.05,'cimitarra':.72,'adaga':.4,'serrada':.9,'osso':.7,'bastarda':.86}[t]; w={'espadao':.1,'adaga':.05,'serrada':.1}.get(t,.066); m.entra(0,0,0,rx=66); m.tubo([(0,0,-.14),(0,0,.08)],.026,COURO,6); m.bola(0,0,-.16,.04,c2,sub=0)
        if t!='osso': m.caixa(0,0,.08,.24 if t!='adaga' else .15,.06,.05,c2)
        if t=='cimitarra': m.placa([(0,-w,.12),(0,w,.12),(0,w*1.6,.45),(0,w*.2,T+.16),(0,-w*.8,T*.7),(0,-w*.4,.4)],c,.03)
        elif t=='osso': m.tubo([(0,0,.05),(0,.03,.35),(0,-.02,T)],[.04,.05,.01],c,5)
        else: m.placa([(0,-w,.12),(0,w,.12),(0,w*(1.0 if t!='espadao' else 1.15),T-.06),(0,0,T+.12),(0,-w*(1.0 if t!='espadao' else 1.15),T-.06)],c,.035); m.caixa(0,0,.13,.045,.022,T*.72,esc(c,.78))
        if t=='serrada': [m.placa([(0,w,.2+.14*i),(0,w+.09,.26+.14*i),(0,w,.32+.14*i)],esc(c,.85),.03) for i in range(5)]
        m.sai()
    elif t in('machado','martelo','picareta','clava'):
        m.entra(0,0,0,rx=66); m.tubo([(0,0,-.2),(0,0,.7)],.028,MAD,6)
        if t=='machado': [m.placa([(0,sg*.03,.44),(0,sg*.26,.34),(0,sg*.32,.56),(0,sg*.26,.78),(0,sg*.03,.68)],c,.04) for sg in((1,-1) if e>1 or c2=='duplo' else (-1,))]; m.cil(0,0,.7,.03,.1,c,5,r1=0)
        elif t=='martelo': m.caixa(0,0,.56,.17,.36,.2,c); m.caixa(0,-.19,.58,.2,.05,.16,esc(c,1.2))
        elif t=='picareta': m.tubo([(0,-.32,.52),(0,-.16,.64),(0,.0,.68),(0,.16,.64),(0,.32,.52)],[.004,.035,.045,.035,.004],c,5)
        else: m.torno(0,0,.3,[(.04,0),(.11,.22),(.12,.36),(.06,.44)],7,c); [m.bola(.1*math.cos(a),.1*math.sin(a),.52+.05*(i%2),.03,c2,sub=0) for i,a in enumerate([1.05*i for i in range(6)])]
        m.sai()
    elif t in('lanca','tridente','alabarda','foice','cajado','varinha','vara'):
        b=-.38; al={'cajado':1.0,'foice':1.05,'alabarda':1.35,'varinha':.4,'vara':1.5}.get(t,1.1)
        if t=='vara': m.entra(0,0,0,rx=58); m.tubo([(0,0,-.2),(0,0,.7),(0,-.05,1.5)],[.026,.018,.008],c,5); m.tubo([(0,-.05,1.5),(0,-.7,1.15)],.004,'#e8e8f0',3); m.torno(.04,0,.05,[(.05,0),(.05,.05)],7,c2); m.sai(); m.sai(); return
        m.tubo([(0,0,b),(0,0,b+al*.5),(0,0,b+al)],.026,p.get('cabo',MAD),6); z=b+al
        if t=='lanca': m.torno(0,0,z,[(.03,0),(.075,.07),(0,.3)],4,c); m.torno(0,0,z-.05,[(.045,0),(.045,.05)],6,c2)
        elif t=='tridente': m.caixa(0,0,z,.3,.045,.045,c); [m.cil(x,0,z+.03,.03,.3 if x==0 else .24,c,4,r1=0) for x in(-.13,0,.13)]
        elif t=='alabarda': m.placa([(0,-.03,z-.3),(0,-.27,z-.38),(0,-.32,z-.18),(0,-.27,z),(0,-.03,z-.08)],c,.04); m.placa([(0,.03,z-.24),(0,.2,z-.16),(0,.03,z-.1)],c,.04); m.cil(0,0,z,.04,.24,c,4,r1=0)
        elif t=='foice': m.tubo([(0,0,z-.03),(0,-.26,z+.05),(0,-.5,z-.1),(0,-.62,z-.3)],[.05,.05,.035,.003],c,4)
        elif t=='varinha': m.brilho=1; m.bola(0,0,z+.04,.05,c); m.brilho=0
        else:
            est=c2
            if est=='gancho': m.tubo([(0,0,z),(.0,-.12,z+.1),(0,-.08,z+.24),(0,.08,z+.22),(0,.08,z+.08)],[.035,.04,.04,.035,.015],p.get('cabo',MAD),5); m.brilho=.8; m.bola(0,0,z+.13,.065,c,sub=1); m.brilho=0
            elif est=='caveira': m.bola(0,0,z+.1,.12,'#efe4cc'); m.brilho=1; [m.bola(sx*.05,-.1,z+.11,.03,c,sub=0) for sx in(-1,1)]; m.brilho=0
            elif est=='aro': m.entra(0,0,z+.15,rx=90); m.torno(0,0,-.03,[(.17,0),(.17,.06)],12,OURO_); m.sai(); m.brilho=.8; m.bola(0,0,z+.15,.11,c,sub=2); m.brilho=0; [m.cil(sx*.17,0,z+.2,.03,.12,OURO_,4,r1=0) for sx in(-1,1)]
            elif est=='cristal': m.brilho=.5; m.torno(0,0,z,[(.02,0),(.08,.1),(0,.3)],5,c); m.brilho=0; [m.tubo([(sx*.03,0,z-.05),(sx*.11,0,z+.05),(sx*.08,0,z+.16)],[.025,.022,.004],p.get('cabo',MAD),4) for sx in(-1,1)]
            else: m.brilho=.7; m.bola(0,0,z+.09,.1,c,sub=2); m.brilho=0; [m.tubo([(.06*math.cos(a),.06*math.sin(a),z-.04),(.13*math.cos(a),.13*math.sin(a),z+.08),(.08*math.cos(a),.08*math.sin(a),z+.2)],[.022,.02,.004],est if est!='duplo' else MAD,4) for a in(0,2.1,4.2)]
    elif t in('arco','besta'):
        cb=c; m.entra(0,0,0)   # deitado para a frente; com o braço erguido fica em pé
        P=[(0,-.56,.16),(0,-.42,.03),(0,-.2,-.05),(0,0,-.02),(0,.2,-.05),(0,.42,.03),(0,.56,.16)]; m.tubo(P,[.012,.028,.034,.036,.034,.028,.012],cb,5); m.tubo([P[0],P[-1]],.005,'#f0ead8',3); m.caixa(0,0,-.05,.06,.14,.07,c2); [m.bola(0,y*.56,.16,.03,c2,sub=0) for y in(-1,1)]; m.sai()
    elif t=='escudo': m.entra(s*.09,-.04,.06,rz=s*68); m.placa([(-.22,0,.26),(.22,0,.26),(.23,0,-.02),(0,0,-.32),(-.23,0,-.02)],c,.07); m.placa([(-.17,-.045,.2),(.17,-.045,.2),(.17,-.045,-.01),(0,-.045,-.23),(-.17,-.045,-.01)],c2,.03); m.caixa(0,-.07,-.14,.05,.03,.3,OURO_); m.caixa(0,-.07,.02,.22,.03,.05,OURO_); m.sai()
    elif t=='redondo': m.entra(s*.1,-.03,.05,rz=s*68); m.entra(0,0,0,rx=90); m.cil(0,0,-.03,.29,.06,c,12); m.torno(0,0,-.035,[(.31,0),(.31,.08)],14,c2); m.bola(0,0,.05,.09,c2,sub=1); m.sai(); m.sai()
    elif t=='caneca': m.cil(0,-.05,-.03,.055,.13,c,8,topo='#f8f0d8'); m.tubo([(.05,-.05,.08),(.1,-.05,.05),(.05,-.05,0)],.014,c,4)
    elif t=='livro': m.entra(-.18*s,-.14,.02,rx=-35); m.caixa(0,0,0,.32,.24,.035,c); m.caixa(-.075,0,.035,.14,.21,.02,'#f4ecd8'); m.caixa(.075,0,.035,.14,.21,.02,'#f4ecd8'); m.sai()
    elif t=='tocha': m.tubo([(0,0,-.1),(0,-.02,.3)],[.025,.035],MAD,5); fogo(m,0,-.02,.3,.09)
    elif t=='alaude': m.entra(-.24*s,-.16,.12,ry=s*58); m.bola(0,0,0,.17,c,ry=.08,rz=.21,sub=1); m.cil(0,-.075,-.05,.045,.03,'#2a1a14',8); m.caixa(0,-.02,.18,.05,.04,.46,esc(c,.6)); m.caixa(0,-.0,.62,.07,.05,.13,c2); m.sai()
    elif t=='flauta': m.entra(-.1*s,-.05,.03); m.tubo([(s*.28,0,0),(-s*.28,0,.03)],.018,c,6); m.sai()
    elif t=='cesta': m.torno(0,-.08,-.18,[(.1,0),(.15,.14)],9,c); m.tubo([(-.14,-.08,-.04),(0,-.08,.1),(.14,-.08,-.04)],.014,c,4); [m.bola(x,-.08+y,-.02,.05,c2,sub=0) for x,y in((0,0),(.07,.04),(-.06,.05),(.02,-.07))]
    elif t=='saco': saco(m,0,-.05,-.36,.16)
    elif t=='bengala': m.tubo([(0,-.05,-.36),(0,-.05,.06),(0,.02,.1)],.018,MAD,5)
    elif t=='garras': [m.placa([(x,-.04,0),(x+.03,-.04,0),(x,-.34,-.1)],c,.012) for x in(-.05,0,.05)]
    m.sai()
def humano(m,p):
    p.setdefault('pele','#f0c49a'); corpo(m,p); cabeca(m,p)
    if p.get('cabelo'): cabelo(m,*p['cabelo'])
    if p.get('barba'): barba(m,*(p['barba'] if isinstance(p['barba'],tuple) else (p['barba'],)))
    if p.get('capuz'): capuz(m,p['capuz'])
    if p.get('elmo'): elmo(m,*p['elmo'])
    if p.get('chapeu'): chapeu(m,*p['chapeu'])
    if p.get('chifres'): chifres(m,*p['chifres'])
    if p.get('asas'): asas_(m,*p['asas'],p=p)
    if p.get('cauda'): cauda(m,*p['cauda'],p)
    if p.get('mascara'): prende(m,'cabeca'); m.bola(0,-.02,1.05,.297,p['mascara'],ry=.272,rz=.19,sub=2,corte=-.9)
    if p.get('tapaolho'): prende(m,'cabeca'); m.caixa(.11,-.28,1.06,.11,.03,.11,'#1c1418'); m.torno(0,0,1.18,[(.295,0),(.295,.02)],12,'#1c1418')
    if p.get('brinco'): prende(m,'cabeca'); [m.bola(s*.3,-.02,1.02,.03,p['brinco'],sub=0) for s in(-1,1)]
    if p.get('arma'): arma_(m,*p['arma'],p)
    if p.get('arma2'): arma_(m,*p['arma2'],p,'e')
    if p.get('extra'): p['extra'](m,p)
    prende(m,None)
