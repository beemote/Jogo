# MONSTROS DE DUAS PERNAS (demônio, gnoll, lagarto, diabrete, zumbi, esqueleto, lich): corpo esculpido, cabeça de bicho, roupa em tiras, faixas e armadura.
# Mesmos ossos da família "humano" (esqueleto.py) e mesmas receitas da ficha; as armas, elmos e chapéus vêm de gente.py na escala da cabeça nova.
import math
from gente import *
import gente as G, asas as AS
EC=.47   # cabeça nova ÷ cabeça antiga
def tiras(m,z,rx,ry,h,cor,n,osso='quadril',a0=0,a1=360,barra=None):   # saia de tiras de pano ou couro, com ponta e duas camadas
    prende(m,osso); m.mole=False; m.mat='pano'
    for cam in(1,0):
        for i in range(n):
            a=math.radians(a0+(a1-a0)*(i+.5+.5*cam)/n); w=(a1-a0)/360*6.283*max(rx,ry)/n*.62; c,s=math.cos(a),math.sin(a); tx,ty=-s,c; hh=h*R(m,.78,1.08)*(1 if cam==0 else .88); k=1+.10*(1-cam); co=esc(cor,R(m,.85,1.1)*(1 if cam==0 else .72))
            def q(u,t): r=1+.42*t*t; return (c*rx*k*r+tx*w*u,s*ry*k*r+ty*w*u,z-hh*t)
            L=[[m.P(q(u*(1-.10*t),t)) for u in(-1,0,1)] for t in(0,.45,.82)]; p=m.P(q(R(m,-.3,.3),1.0))
            for A,B in zip(L,L[1:]): [m.F((A[j],A[j+1],B[j+1],B[j]),esc(co,1.0 if j else .90)) for j in(0,1)]
            m.F((L[2][0],L[2][1],p),esc(co,1.08)); m.F((L[2][1],L[2][2],p),esc(co,1.0))
    m.mat=None; m.mole=None
def capa(m,k,c,z1=.14,larg=.21,osso='capa',forro=None):
    prende(m,osso); m.mole=False; m.mat='pano'; N=10; L=[]
    for i in range(8):
        t=i/7; ln=[]
        for j in range(N+1):
            u=j/N*2-1; w=larg*(1+.75*t); f=(.030*t+.006)*math.cos(j*math.pi*.9+i*.25); zz=k-.02-(k-z1)*t+(-.05 if j%2 else .03)*(i==7); ln.append(m.P((u*w,.13+.05*(1-u*u)*(1-t)+.17*t**1.3+f-abs(u)*.10*(1-t),zz)))
        L.append(ln)
    for i in range(7):
        for j in range(N): m.F((L[i][j],L[i][j+1],L[i+1][j+1],L[i+1][j]),esc(c,(1.08-.03*i)*(1.08 if j%2 else .90)))
    for i in range(7): m.F((L[i][0],L[i+1][0],L[i+1][1],L[i][1]),esc(OURO_,.9)) if 0 else None
    m.mat='metal'; [m.bola(s*larg*.92,.05,k-.03,.032,OURO_,sub=1) for s in(-1,1)]; m.mat=None; m.mole=None
def ombreira(m,s,x,z,r,c,esp=None):   # três placas com barra dourada
    m.mole=False; m.mat='metal'; aro=OURO_ if C(c)[0]<200 else '#6a4a30'
    for i in(0,1,2):
        m.entra(x+s*r*(.10+.20*i),0,z+r*(.32-.36*i),ry=s*(16+17*i)); q=r*(1.12-.07*i); m.torno(0,0,0,[(q*1.02,-.028),(q*1.05,0),(q*.86,r*.34),(q*.48,r*.60),(0,r*.68)],10,esc(c,1.05-.10*i)); m.torno(0,0,-.03,[(q*1.05,-.008),(q*1.10,.012),(q*1.04,.03)],10,aro); m.sai()
    if esp: m.mat='liso'; [m.tubo([(x+s*r*(.1+.35*i),y,z+r*(.80-.28*i)),(x+s*r*(.35+.55*i),y*1.3,z+r*(1.35-.25*i)),(x+s*r*(.42+.75*i),y*1.4,z+r*(2.05-.35*i))],[r*.24,r*.16,.001],esp,6) for i,y in((0,0),(1,-.05),(1,.06))]
    m.mat=None; m.mole=None
def corpo_m(m,p):
    r=p.get('roupa'); g=p.get('gordo',1.0); pele=p['pele']; o=p.get('ombro',.25); q=p.get('perna',.48); k=p.get('pesc',.88); L=p.get('braco',.34); cx=p.get('coxa',.1); rl=p.get('rp',.085); rb=p.get('rb',.068); nu=p.get('nu'); cab=p.get('cab'); H=k-q
    F_=m.faixas.append; magro=cab=='zumbi' or cab=='goblin'; mu=.86 if magro else 1.0; perna=p.get('calca') or (esc(r,.7) if r else pele); m.mole=True; prende(m,'quadril')
    m.bola(0,.0,q+.03,.150*g,perna if not nu else pele,ry=.115*g,rz=.095,sub=2); prende(m,'tronco'); cr=r or pele
    m.tubo([(0,0,q+.04),(0,.0,q+H*.35),(0,.015,k-H*.35)],[.125*g*mu,.128*g*mu,.150*g*mu],cr,12); m.bola(0,.02,k-H*.36,o*.80*mu,cr,ry=.150*g*mu,rz=H*.40,sub=2); m.bola(0,.055,k-H*.10,o*.62*mu,cr,ry=.095*mu,rz=.085,sub=2); m.tubo([(0,.03,k-.10),(0,-.01 if cab in('zumbi',) else -.03,k+.08)],[.095*mu,.078*mu],pele,9)
    if not magro: [m.bola(s*o*.36,-.088*g,k-H*.33,o*.42,cr,ry=.058,rz=.066,sub=2) for s in(-1,1)]; [m.bola(s*.043,-.113*g,q+H*(.20+.13*i),.040,cr,ry=.022,rz=.032,sub=2) for s in(-1,1) for i in(0,1,2)] if nu and g<1.2 else None
    else: [m.bola(s*o*.30,-.095*g,k-H*(.28+.11*i),o*.34,esc(cr,1.05),ry=.028,rz=.017,sub=2) for s in(-1,1) for i in(0,1,2)]
    if p.get('peito'): m.pinta.append(((0,-.17*g,q+H*.45),(o*.52,.14*g,H*.62),p['peito']))
    for s,n in((-1,'d'),(1,'e')):
        X=s*cx; m.mole=True; cp=pele if nu else perna; dig=cab in('gnoll','lagarto','kobold','demonio','goblin','lobo','raposa'); prende(m,'perna_'+n); m.tubo([(X*.92,0,q+.03),(X*1.12,-.022,q*.80),(X*1.06,-.012 if not dig else -.03,q*.52)],[rl*1.30*mu,rl*1.22*mu,rl*.80],cp,10); prende(m,'pe_'+n)
        m.tubo([(X*1.06,-.010 if not dig else -.03,q*.54),(X*1.08,.022 if not dig else .045,q*.34),(X*1.06,.012 if not dig else .030,.07)],[rl*.80,rl*.86*mu,rl*.56],cp,10)
        if nu: m.bola(X*1.08,-.045,.035,rl*.80,cp,ry=rl*1.35,rz=.042,sub=2); [m.bola(X*1.08+x*rl*.55,-.045-rl*1.15,.026,rl*.32,cp,ry=rl*.55,rz=.027,sub=1) for x in(-1,0,1)]; m.mole=False; m.mat='liso'; [m.tubo([(X*1.08+x*rl*.58,-.045-rl*1.5,.034),(X*1.08+x*rl*.66,-.045-rl*2.05,.006)],[.019,.001],p.get('corgarra','#2a2020'),5) for x in(-1,0,1)]; m.mat=None
        else: b=p.get('bota',COURO); m.mole=False; m.mat='couro'; m.torno(X*1.07,.012,.045,[(rl*.80,0),(rl*.78,.10),(rl*1.02,.19),(rl*1.10,.215)],9,b); m.bola(X*1.07,-.045,.045,rl*.86,b,ry=rl*1.55,rz=.050,sub=2,corte=-.8); m.caixa(X*1.07,-.045,0,rl*1.7,rl*3.0,.022,'#2a1c18'); m.mat='metal'; m.caixa(X*1.07,-.02-rl*.75,.15,.035,.02,.035,OURO_); m.mat=None
        m.mole=True; mg=(p.get('manga',r) if not nu else pele) or pele; z=k-.08; prende(m,'braco_'+n); bm=1.0 if not magro else .78; m.bola(s*(o-.005),.005,z+.005,rb*1.55*bm,mg,ry=rb*1.45*bm,rz=rb*1.5*bm,sub=2); m.tubo([(s*o,0,z),(s*(o+.022),-.004,z-L*.25),(s*(o+.03),0,z-L*.50)],[rb*1.25*bm,rb*1.28*bm,rb*.88],mg,10)
        prende(m,'mao_'+n); m.tubo([(s*(o+.03),0,z-L*.48),(s*(o+.037),-.004,z-L*.66),(s*(o+.037),-.010,z-L*.90)],[rb*.90,rb*1.12*bm,rb*.66],pele,10); cm=p.get('mao') or p.get('luva') or pele; hx,hz=s*(o+.038),z-L; m.bola(hx,-.014,hz-.005,rb*.86,cm,ry=rb*.80,rz=rb*1.0,sub=2)
        m.tubo([(hx-s*.02,-.05,hz+.02),(hx-s*.05,-.075,hz-.03)],[rb*.40,rb*.26],cm,6); [m.tubo([(hx+x*rb*.62,-.03,hz-.03),(hx+x*rb*.78,-.055,hz-rb*1.35),(hx+x*rb*.66,-.085,hz-rb*1.75)],[rb*.40,rb*.33,rb*.20],cm,6) for x in(-1,0,1)]
        if p.get('garra') or cab in('demonio','zumbi'): m.mole=False; m.mat='liso'; [m.tubo([(hx+x*rb*.66,-.082,hz-rb*1.7),(hx+x*rb*.70,-.125,hz-rb*2.45)],[rb*.24,.001],p.get('corgarra','#2a2020'),5) for x in(-1,0,1)]; m.mat=None
        # braçadeira de couro e joelheira enrolada
        cb=p.get('cb','#5a3826'); ax=s*(o+.036); F_(dict(p0=(ax,-.004,z-L*.60),p1=(ax,-.008,z-L*.84),a0=-179.9,a1=179.9,cor=cb,barra=OURO_ if p.get('ombreira') else None,esp=.012,mat=11,na=10,nu=3))
        if nu: F_(dict(p0=(X*1.08,.03 if dig else .01,q*.42),p1=(X*1.07,.03 if dig else .01,q*.18),a0=-179.9,a1=179.9,cor=esc(p.get('tanga') or cb,.95),esp=.011,mat=10,na=10,nu=4))
        if p.get('manga_larga'): m.mole=False; m.mat='pano'; prende(m,'mao_'+n); m.torno(s*(o+.036),-.004,z-L*.93,[(rb*2.3,0),(rb*2.05,.05),(rb*1.35,L*.36)],10,mg); m.torno(s*(o+.036),-.004,z-L*.935,[(rb*2.36,0),(rb*2.28,.026)],10,p.get('barra') or OURO_); m.mat=None
        if p.get('ombreira'): prende(m,'braco_'+n); ombreira(m,s,s*(o-.005),z+.03,rb*1.75,p['ombreira'],p.get('espinhos'))
    m.mole=None; cinto=p.get('corcinto','#4a3020'); zc=q+.075
    if nu or r: F_(dict(p0=(0,0,zc-.03),p1=(0,0,zc+.035),a0=-179.9,a1=179.9,cor=cinto,esp=.018,mat=11,nu=1,na=18)); prende(m,'quadril'); m.mole=False; m.mat='metal'; m.bola(0,-.152*g,zc,.045,OURO_,ry=.022,rz=.042,sub=2); m.mat='couro'; m.caixa(.115*g,-.115*g,zc-.10,.075,.055,.085,'#7a4c2e',tx=.9); m.caixa(.115*g,-.120*g,zc-.03,.085,.066,.03,cinto); m.mat=None; m.mole=None
    if p.get('faixa') or (nu and p.get('ombreira')): c=p.get('faixa') or '#5a3826'; d=Vector((.62,0,.78)); ce=Vector((0,.0,q+H*.52)); F_(dict(p0=ce-d*.035,p1=ce+d*.035,a0=-179.9,a1=179.9,cor=c,barra=None,esp=.020,mat=11,nu=1,na=20))
    if r:   # túnica rasgada
        F_(dict(p0=(0,0,q+.02),p1=(0,.0,k-H*.16),a0=-179.9,a1=179.9,cor=r,esp=.016,mat=10,na=18,nu=6))
        if p.get('colete'): F_(dict(p0=(0,0,q+.06),p1=(0,.0,k-H*.14),a0=24,a1=336,cor=p['colete'],barra='#c8a060',esp=.028,mat=11,na=16,nu=5))
    sa=p.get('saia') or (r if r else None); fr=p.get('frente')
    if sa: tiras(m,q+.07,.150*g,.125*g,(q-.02 if p.get('saia') or p.get('manga_larga') else q*.42),sa,11)
    if fr: tiras(m,q+.08,.170*g,.172*g,q*.92,fr,1,a0=245,a1=295)
    if p.get('tanga'): tiras(m,q+.075,.155*g,.130*g,.19,p['tanga'],9); tiras(m,q+.075,.172*g,.172*g,.30,esc(p['tanga'],1.12),1,a0=240,a1=300)
    if p.get('manga_larga'): prende(m,'tronco'); m.mole=False; m.mat='pano'; m.torno(0,.01,k-.10,[(o*.98,-.03),(o*.86,.05),(.135,.13),(.12,.15)],14,esc(r or sa,1.12)); m.torno(0,.01,k-.135,[(o*1.0,0),(o*.99,.028)],14,p.get('barra') or OURO_); m.mat='metal'; m.bola(0,-.17,k-.02,.04,OURO_,sub=1); m.mat=None; m.mole=None
def olhos(m,p,x,y,z,r,zangado=1):
    m.mole=False; m.mat='liso'; o=p.get('olho','#d8a03c'); y-=.06; z+=p.get('pesc',.88)+.15; prende(m,'cabeca')
    for s in(-1,1):
        m.bola(s*x,y+r*.25,z,r*1.25,'#160e10',ry=r*.8,rz=r*1.05,sub=2); m.brilho=1 if p.get('brilha') else .35; m.bola(s*x,y-r*.10,z,r*.88,o,ry=r*.65,rz=r*.66,sub=2); m.brilho=0
        if not p.get('brilha'): m.bola(s*x,y-r*.72,z,r*.26,'#120c0c',ry=r*.12,rz=r*.40,sub=1)
    m.mat=None; m.mole=None
def cabeca_m(m,p):
    pele=p['pele']; t=p.get('cab','normal'); k=p.get('pesc',.88); hy,hz=(-.06,k+.15); P=lambda x,y,z:(x,hy+y,hz+z); m.mole=True; prende(m,'cabeca'); esc2=esc(pele,.82); clar=mix(pele,'#fff0d8',.28); den='#f2e6cc'
    def dente(a,b,r): m.mole=False; m.mat='liso'; m.tubo([a,b],[r,.001],den,5); m.mat=None; m.mole=True
    if t=='caveira':
        m.mole=True; m.bola(*P(0,.035,.045),.125,pele,ry=.140,rz=.115,sub=2); [m.bola(*P(s*.078,-.055,-.030),.045,pele,ry=.050,rz=.030,sub=2) for s in(-1,1)]; [m.bola(*P(s*.055,-.085,.050),.052,pele,ry=.030,rz=.022,sub=2) for s in(-1,1)]; m.tubo([P(0,-.055,-.02),P(0,-.085,-.075)],[.062,.052],pele,10); m.pinta+= [(P(s*.052,-.12,.008),(.036,.062,.034),'#1a1216') for s in(-1,1)]+[(P(0,-.13,-.042),(.016,.05,.024),'#1a1216')]
        prende(m,'mandibula'); m.tubo([P(-.080,.0,-.07),P(-.062,-.075,-.128),P(0,-.105,-.140),P(.062,-.075,-.128),P(.080,.0,-.07)],[.020,.022,.026,.022,.020],esc(pele,.95),7); m.mole=False; m.mat='liso'; [m.caixa(*P(x,-.112+abs(x)*.5,-.125),.016,.016,.026,den) for x in(-.045,-.027,-.009,.009,.027,.045)]; prende(m,'cabeca'); [m.caixa(*P(x,-.120+abs(x)*.5,-.096),.017,.016,.030,den) for x in(-.045,-.027,-.009,.009,.027,.045)]
        m.brilho=1; [m.bola(*P(s*.052,-.088,.008),.019,p.get('olho','#e04030'),sub=1) for s in(-1,1)]; m.brilho=0; m.mat=None; m.mole=None; return
    if t in('gnoll','kobold','lagarto','lobo','raposa'):
        L=t in('lagarto','kobold'); m.bola(*P(0,.02,.02),.112,pele,ry=.125,rz=.100,sub=2); [m.bola(*P(s*.055,-.055,.050),.052,pele,ry=.055,rz=.024,sub=2) for s in(-1,1)]; f=.235 if L else .20; m.tubo([P(0,-.04,.0),P(0,-.12,-.012),P(0,-f,-.030)],[.092,.066 if not L else .078,.048 if not L else .056],pele,10); m.bola(*P(0,-f,-.028),.050,clar if not L else pele,ry=.045,rz=.036,sub=2)
        prende(m,'mandibula'); m.tubo([P(0,.0,-.070),P(0,-.10,-.098),P(0,-f*.93,-.092)],[.066,.050,.032],clar if L else esc2,9); m.mole=False; m.mat='liso'; [m.tubo([P(s*(.026+.012*i),-f*.93+.045*i,-.074),P(s*(.028+.012*i),-f*.95+.045*i,-.034)],[.0095,.001],den,5) for s in(-1,1) for i in(0,1,2)]; prende(m,'cabeca'); [m.tubo([P(s*(.030+.012*i),-f*.98+.045*i,-.048),P(s*(.032+.012*i),-f+.045*i,-.092)],[.0105,.001],den,5) for s in(-1,1) for i in(0,1,2)]
        if not L: m.bola(*P(0,-f-.042,-.008),.024,'#1c1418',ry=.018,rz=.018,sub=1)
        else: [m.bola(*P(s*.022,-f-.038,-.005),.008,'#1c1418',sub=0) for s in(-1,1)]
        m.mat=None; olhos(m,p,.062,-.088,.030,.024); prende(m,'cabeca')
        if not L:
            m.mole=False
            for s in(-1,1): m.tubo([P(s*.065,.05,.075),P(s*.115,.055,.160),P(s*.150,.075,.245)],[.050,.042,.002],esc(pele,.85),6); m.tubo([P(s*.070,.025,.090),P(s*.118,.030,.160),P(s*.146,.055,.215)],[.026,.022,.001],'#c89a88',5)
            m.pelo={'cabeca':(.095,150,lambda a,b,hy=hy:a[1]>hy-.02,(0,1,-.5)),'tronco':(.150,46,lambda a,b,k=k:a[2]>k-.20 or b[1]>.3,(0,.6,-1.)),**{x+n:(.105,55,lambda a,b,q=p.get('perna',.48):True,(0,.5,-1.)) for x in('braco_','perna_') for n in 'de'}}
            m.fios+=[((0,hy+.02+.035*i,hz+.105-.022*i),(R(m,-.3,.3),.8,.75-.12*i),.17,.075,p.get('crista') or '#4a3428','cabeca' if i<5 else 'tronco') for i in range(9)]
        else:
            m.mole=False; m.mat='liso'; cc=p.get('crista') or esc(pele,.62); [m.tubo([P(0,-.05+.045*i,.085-.008*i),P(0,-.01+.05*i,.165-.012*i),P(0,.05+.055*i,.205-.018*i)],[.034,.022,.001],cc,6) for i in range(5)]; [m.tubo([P(s*.095,.03,.02-.045*i),P(s*(.165-.015*i),.105,.045-.055*i)],[.022,.001],cc,5) for s in(-1,1) for i in(0,1)]; prende(m,'tronco'); [m.tubo([(0,.13,k-.02-.075*i),(0,.21,k+.005-.075*i),(0,.26,k+.03-.08*i)],[.036,.022,.001],cc,6) for i in range(5)]; m.pelo={'tronco':(.075,190,lambda a,b:b[1]>-.1 or abs(b[0])>.8,(0,.35,-1.),1.9),'cabeca':(.048,260,lambda a,b,hy=hy:a[1]>hy-.03,(0,1.,-.5),1.9),**{x+n:(.062,170,lambda a,b,w=x:w!='perna_' or abs(b[0])>.3,(0,.3,-1.),1.9) for x in('braco_','perna_') for n in 'de'},'cauda':(.075,190,None,(0,1.,-.4),1.9),'cauda2':(.060,220,None,(0,1.,-.1),1.9)}; m.mat=None
        m.mole=None; return
    if t=='goblin':
        m.bola(*P(0,.02,.02),.118,pele,ry=.115,rz=.100,sub=2); m.bola(*P(0,-.035,-.050),.095,pele,ry=.075,rz=.050,sub=2); [m.bola(*P(s*.050,-.080,.048),.050,pele,ry=.034,rz=.022,sub=2) for s in(-1,1)]; m.tubo([P(0,-.08,.02),P(0,-.17,-.02),P(0,-.165,-.055)],[.030,.032,.012],esc(pele,1.08),8); m.mole=False
        for s in(-1,1): m.tubo([P(s*.09,.02,.02),P(s*.19,.05,.075),P(s*.32,.09,.115)],[.036,.050,.002],esc(pele,.92),6); m.tubo([P(s*.11,.0,.03),P(s*.19,.022,.076),P(s*.27,.06,.10)],[.018,.026,.001],'#b87068',5)
        m.mat='liso'; m.bola(*P(0,-.095,-.066),.062,'#2a1014',ry=.022,rz=.017,sub=2); [m.tubo([P(x,-.112+abs(x)*.35,-.080 if i%2 else -.052),P(x*1.05,-.118+abs(x)*.35,-.052 if i%2 else -.080)],[.0085,.001],den,4) for i,x in enumerate((-.045,-.027,-.009,.009,.027,.045))]; m.mat=None; return olhos(m,p,.050,-.092,.020,.024)
    if t=='zumbi':
        m.bola(*P(0,.025,.035),.108,pele,ry=.120,rz=.105,sub=2); [m.bola(*P(s*.060,-.060,-.018),.036,pele,ry=.040,rz=.026,sub=2) for s in(-1,1)]; [m.bola(*P(s*.046,-.080,.050),.046,pele,ry=.028,rz=.018,sub=2) for s in(-1,1)]; m.tubo([P(0,-.05,-.01),P(0,-.075,-.060)],[.066,.050],pele,9); m.tubo([P(0,-.09,.02),P(0,-.112,-.018)],[.014,.016],esc2,7); m.pinta+= [(P(0,-.12,-.075),(.044,.055,.032),'#3a1418')]+[(P(s*.046,-.11,.014),(.030,.05,.026),esc(pele,.42)) for s in(-1,1)]
        prende(m,'mandibula'); m.tubo([P(-.070,.0,-.06),P(-.045,-.070,-.122),P(.045,-.070,-.122),P(.070,.0,-.06)],[.026,.028,.028,.026],esc(pele,.92),7); m.mole=False; m.mat='liso'; [m.caixa(*P(x,-.092,-.112),.014,.014,.022,'#d8c89a') for x in(-.036,-.012,.012,.03)]; prende(m,'cabeca'); [m.caixa(*P(x,-.118,-.076),.014,.014,.020,'#d8c89a') for x in(-.03,-.008,.014)]
        for s,r in((-1,.024),(1,.019)): m.bola(*P(s*.046,-.090,.014),r,'#f0ead0',sub=2); m.bola(*P(s*.046,-.090-r*.85,.012),r*.38,'#c03020',sub=1)
        m.mat=None; m.mole=None; return
    # demônio (e qualquer outro)
    m.bola(*P(0,.025,.030),.112,pele,ry=.122,rz=.105,sub=2); m.bola(*P(0,-.030,-.065),.092,pele,ry=.080,rz=.056,sub=2); [m.bola(*P(s*.066,-.050,-.012),.040,pele,ry=.045,rz=.028,sub=2) for s in(-1,1)]; [m.tubo([P(s*.012,-.112,.030),P(s*.060,-.100,.058),P(s*.098,-.050,.080)],[.022,.026,.012],esc2,8) for s in(-1,1)]; m.tubo([P(0,-.095,.03),P(0,-.125,-.018)],[.020,.026],pele,8); prende(m,'mandibula'); m.tubo([P(0,-.05,-.105),P(0,-.095,-.115),P(0,-.112,-.165)],[.060,.038,.010],pele,8); prende(m,'cabeca')
    m.mole=False; m.mat='liso'; m.bola(*P(0,-.104,-.066),.052,'#2a1014',ry=.020,rz=.013,sub=2); [m.tubo([P(s*.040,-.108,-.088),P(s*.050,-.128,-.060),P(s*.050,-.122,-.022)],[.015,.012,.001],den,6) for s in(-1,1)]; [m.tubo([P(x,-.120,-.056),P(x,-.124,-.078)],[.007,.001],den,4) for x in(-.020,0,.020)]; m.mat=None
    [m.tubo([P(s*.095,.01,.01),P(s*.160,.045,.045),P(s*.225,.085,.085)],[.030,.030,.001],esc(pele,.9),6) for s in(-1,1)]; olhos(m,p,.046,-.098,.022,.021)
def ossada(m,p):   # esqueleto: ossos soltos com juntas, costelas curvas, trapos
    O=p['pele']; o=p.get('ombro',.25); q=p.get('perna',.48); k=p.get('pesc',.88); L=p.get('braco',.34); cx=p.get('coxa',.1); H=k-q; m.mole=False; m.mat='liso'; o*=.92
    def oss(a,b,r=.026): a,b=Vector(a),Vector(b); d=b-a; m.tubo([a,a+d*.12,a+d*.30,a+d*.70,a+d*.88,b],[r*1.35,r*1.75,r*.95,r*.95,r*1.7,r*1.3],O,7)
    prende(m,'tronco'); [m.tubo([(0,.035,q+.06+.052*i),(0,.035,q+.10+.052*i)],[.034,.028],esc(O,.92+.08*(i%2)),6) for i in range(int((k-q)/.052))]; [m.tubo([(0,.055,q+.06+.052*i),(0,.095,q+.055+.052*i)],[.016,.004],O,4) for i in range(int((k-q)/.052))]
    for i in range(5):
        z=k-.10-.052*i; w=(.125,.150,.155,.145,.120)[i]; [m.tubo([(s*.02,.045,z+.02),(s*w*.75,.065,z+.015),(s*w,.0,z-.015),(s*w*.72,-.085,z-.035),(s*.022,-.105,z-.02)],[.014,.017,.018,.017,.012],esc(O,1.04-.05*i),6) for s in(-1,1)]
    m.tubo([(0,-.108,k-.09),(0,-.112,k-.32)],[.026,.016],O,6); [m.tubo([(0,-.09,k-.07),(s*o*.55,-.07,k-.045),(s*o,.0,k-.06)],[.018,.017,.024],O,6) for s in(-1,1)]; [m.bola(s*o*.52,.085,k-.13,.065,esc(O,.95),ry=.018,rz=.085,sub=1) for s in(-1,1)]
    prende(m,'quadril'); m.bola(0,.035,q+.045,.06,O,ry=.045,rz=.065,sub=2); [m.tubo([(0,.03,q+.03),(s*.085,.015,q+.075),(s*.125,-.02,q+.055),(s*.085,-.045,q-.01),(0,-.05,q-.015)],[.028,.034,.030,.024,.018],O,7) for s in(-1,1)]
    for s,n in((-1,'d'),(1,'e')):
        z=k-.08; prende(m,'braco_'+n); oss((s*o,0,z+.01),(s*(o+.03),0,z-L*.48)); prende(m,'mao_'+n); oss((s*(o+.018),.01,z-L*.5),(s*(o+.026),-.005,z-L*.93),.017); oss((s*(o+.045),-.012,z-L*.5),(s*(o+.052),-.015,z-L*.93),.015); m.bola(s*(o+.038),-.014,z-L,.036,O,ry=.030,rz=.036,sub=1); [m.tubo([(s*(o+.038)+x*.024,-.03,z-L-.02),(s*(o+.038)+x*.032,-.06,z-L-.075),(s*(o+.038)+x*.028,-.095,z-L-.105)],[.013,.012,.004],O,5) for x in(-1,0,1)]
        X=s*cx; prende(m,'perna_'+n); oss((X,0,q),(X*1.05,-.01,q*.50),.031); prende(m,'pe_'+n); m.bola(X*1.05,-.035,q*.50,.030,O,ry=.016,rz=.034,sub=1); oss((X*1.05,-.005,q*.49),(X*1.05,.01,.055),.027); m.bola(X*1.05,.02,.035,.035,O,ry=.045,rz=.033,sub=1); [m.tubo([(X*1.05+x*.018,-.01,.04),(X*1.05+x*.034,-.085,.022),(X*1.05+x*.042,-.145,.012)],[.017,.014,.004],O,5) for x in(-1,0,1)]
    m.mat='couro'; prende(m,'quadril'); m.torno(0,0,q+.05,[(.142,0),(.148,.022),(.142,.045)],14,'#4a3020'); m.mat='metal'; m.bola(0,-.146,q+.072,.034,'#b08a48',ry=.018,sub=1); m.mat=None; m.mole=None; c=p.get('roupa') or p.get('tanga') or '#6a4a3a'; tiras(m,q+.07,.142,.142,.26 if not p.get('saia') and not p.get('manga_larga') and p.get('arma',('',))[0]!='cajado' else q-.03,c,10)
    if p.get('ombreira'):
        for s,n in((-1,'d'),(1,'e')): prende(m,'braco_'+n); ombreira(m,s,s*o,k-.05,.10,p['ombreira'],p.get('espinhos'))
    if p.get('roupa') and p.get('arma',('',))[0]=='cajado': prende(m,'tronco'); m.mole=False; m.mat='pano'; m.torno(0,.01,k-.10,[(o*1.06,-.05),(o*.92,.05),(.135,.12),(.115,.14)],14,c); m.mat=None; tiras(m,k-.12,o*.98,o*.72,.26,esc(c,.92),13,osso='tronco')
def cauda_m(m,t,c,p):
    q=p.get('perna',.48); m.mole=True; prende(m,'cauda')
    if t=='lagarto': m.tubo([(0,.05,q+.05),(0,.20,q-.03),(0,.42,q-.18)],[.125,.110,.080],c,10); prende(m,'cauda2'); m.tubo([(0,.40,q-.17),(0,.62,q-.28),(0,.88,q-.26),(0,1.05,q-.20)],[.082,.058,.032,.004],c,9); m.mole=False; m.mat='liso'; [m.tubo([(0,.46+.1*i,q-.13-.03*i),(0,.53+.1*i,q-.06-.035*i)],[.024,.001],p.get('crista') or esc(c,.62),5) for i in range(4)]
    elif t=='fina': m.mole=False; m.tubo([(0,.06,q+.03),(0,.28,q-.06),(0,.42,q-.1)],[.042,.030,.026],c,7); prende(m,'cauda2'); m.tubo([(0,.4,q-.1),(0,.6,q-.02),(0,.72,q+.12)],[.026,.022,.018],c,7); m.mat='liso'; m.placa([(0,.70,q+.09),(.055,.71,q+.15),(0,.74,q+.29),(-.055,.71,q+.15)],p.get('ponta',esc(c,.7)),.022)
    else: return G.cauda(m,t,c,p)
    m.mat=None; m.mole=None
def humano(m,p):
    p.setdefault('pele','#f0c49a'); (ossada if p.get('ossos_') else corpo_m)(m,p); cabeca_m(m,p); k=p.get('pesc',.88); ac=lambda:(m.entra(0,-.055,k+.165-1.15*EC,e=EC),setattr(m,'mole',False))
    ac()
    if p.get('cabelo'): cabelo(m,*p['cabelo'])
    if p.get('capuz'): capuz(m,p['capuz'])
    if p.get('elmo'): m.mat='metal'; elmo(m,*p['elmo']); m.mat=None
    if p.get('chapeu'): m.mat='metal' if p['chapeu'][0]=='coroa' else None; chapeu(m,*p['chapeu']); m.mat=None
    m.sai(); m.mole=False
    if p.get('chifres'):
        t,c=p['chifres']; prende(m,'cabeca'); m.mat='liso'; Q={'boi':[(.07,0,.10),(.20,0,.13),(.25,-.03,.27)],'demo':[(.060,-.03,.10),(.120,-.03,.18),(.190,.02,.27),(.185,.08,.40),(.125,.11,.52)],'carneiro':[(.07,.0,.11),(.17,.07,.16),(.25,.07,.06),(.23,-.02,-.05),(.17,-.09,-.06),(.16,-.13,.02)],'curto':[(.055,-.05,.10),(.085,-.07,.20)],'alto':[(.05,-.02,.11),(.085,.02,.26),(.06,.07,.42)]}[t]; rs=[.046,.042,.034,.024,.012,.001]; rs=rs[:len(Q)-1]+[.001]
        for s in(-1,1): m.tubo([(s*x,-.06+y,k+.15+z) for x,y,z in Q],rs,c,8); [m.tubo([(s*x*1.0,-.06+y,k+.15+z-.008),(s*x*1.0,-.06+y,k+.15+z+.008)],[r*1.22]*2,esc(c,.75),8) for (x,y,z),r in list(zip(Q,rs))[:-1][:3]]
        m.mat=None
    if p.get('asas'):
        t,c,c2=p['asas'][:3]; e=p['asas'][3] if len(p['asas'])>3 else 1; z=k-.13
        for s,n in((-1,'d'),(1,'e')):
            p0=(s*.1,.13,z); p1=(s*(.12+.5*e),.20,z+.32*e); p2=(s*(.12+1.25*e),.27,z+.16*e); (AS.membrana if t=='morcego' else AS.penas)(m,s,n,p0,p1,p2,c,c2,.78*e,tras=(s*.10,.18,-1),nr=(0,1,.15))
    m.mole=None
    if p.get('capa'): capa(m,k,p['capa'],p.get('capa_h',.14))
    if p.get('cauda'): cauda_m(m,*p['cauda'],p)
    m.mole=False
    if p.get('arma'): arma_(m,*p['arma'],p)
    if p.get('arma2'): arma_(m,*p['arma2'],p,'e')
    if p.get('extra'): ac(); p['extra'](m,p); m.sai()
    m.mole=None; prende(m,None)
