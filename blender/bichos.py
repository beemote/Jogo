# BICHOS, MONSTROS DE FORMA PRÓPRIA, VEÍCULOS, BARCOS E OBJETOS VIVOS (mesmas peças, mesmo estilo)
from gente import *
import asas as AS
from predios import bote
def quad(m,L=1,a=.55,b=.15,larg=.24,alt=.3,pesc=None,cab=None,pescgr=.12,cabt=(.15,.24,.15),cor='#888888',cor2=None,cabc=None,barriga=None,mancha=None,la=None,crina=None,juba=None,jubao=None,estrela=None,casco='#33282a',cascoalto=None,meia=None,orelha='lado',chifre=None,corchifre='#d8c8a8',focinho=None,tromba=None,presa=0,dente=0,rabo='toco',ubere=0,pintas=None,listra=None,barbicha=None,sela=0,luz=0,olho_='#181218',brilha=0,asas=None,penas=None,asa=1.0,espinha=None,bico=None,rabo_=None):
    pc=pesc or (-.42*L,a+.12); cb=cab or (-.6*L,a+.35); rb=rabo_ or (.5*L,a+.1); cabc=cabc or cor; W,H,C=cabt; m.brilho=luz; z=a+alt*.12
    prende(m,'corpo'); c2=cor2 or cor; drag=orelha=='nada' and rabo=='dragao'; peludo=(not crina and orelha in('pe','gato','caida','coelho','rato') and (not tromba or bool(juba))) or (bool(bico) and False); pata=not crina and not tromba and orelha in('pe','gato','caida','coelho','rato','nada','lado_pata') and chifre not in('touro','bufalo','curto','toco'); m.mole=True
    g=larg*(.30 if a>.45 else .33); cx=.98 if not pata else .92   # tronco: peito fundo, barriga recolhida, anca forte e cernelha
    m.bola(0,-.27*L,z,larg*cx,cor,ry=.27*L,rz=alt*.66,sub=2); m.bola(0,.03*L,z-(0 if not pata else -alt*.06),larg*(.92 if not pata else .76),cor,ry=.36*L,rz=alt*(.56 if not pata else .46),sub=2); m.bola(0,.31*L,z+.01,larg*.92,c2,ry=.24*L,rz=alt*.60,sub=2); m.bola(0,-.27*L,z+alt*.42,larg*.42,cor,ry=.20*L,rz=alt*.26,sub=2)
    if barriga: m.bola(0,-.02*L,z-alt*.30,larg*.72,barriga,ry=.44*L,rz=alt*.36,sub=2)
    if la: [m.bola(R(m,-.6,.6)*larg,y*L,z+R(m,-.1,.7)*larg,larg*.62,esc(la,R(m,.94,1.06)),jit=.2) for y in(-.4,-.25,-.1,.05,.2,.35,.45) for _ in(0,1,2)]
    if mancha: [m.bola(s*larg*.60,y*L,z+dz,larg*.45,mancha,ry=.17*L,rz=larg*.55,sub=2) for s,y,dz in((1,-.2,.08),(-1,.12,.1),(1,.3,.05),(-1,-.36,.03))]
    if pintas: [m.bola(s*larg*.93,y*L,z+dz,.022,pintas,sub=0) for s in(-1,1) for y,dz in((-.3,.1),(-.12,.14),(.04,.08),(.2,.14),(.34,.08))]
    if listra: [m.torno(0,y*L,z,[(0,0)],3,listra) if 0 else m.caixa(0,y*L,z+larg*.72,larg*1.2,.04,larg*.24,listra) for y in(-.2,0,.2)]
    if ubere: m.bola(0,.28*L,a-.1,.11,'#f0b0b0',rz=.08)
    if espinha:   # crista de espinhos do pescoço ao rabo e placas na barriga
        m.mole=False; m.mat='liso'; [m.tubo([(0,y*L-.02,z+alt*.52),(0,y*L+.05*L,z+alt*.52+t),(0,y*L+.13*L,z+alt*.52+t*1.25)],[larg*.20,larg*.12,.001],espinha,6) for y,t in((-.40,.12),(-.30,.13),(.20,.13),(.30,.12),(.40,.10),(.48,.08))]; prende(m,'pescoco'); [m.tubo([(0,p[1]+.05,p[2]+pescgr*1.0),(0,p[1]+.15,p[2]+pescgr*1.9)],[pescgr*.30,.001],espinha,6) for t in(.1,.4,.7,.95) for p in[(0,pc[0]+(cb[0]-pc[0])*t,pc[1]+(cb[1]-pc[1])*t)]]; prende(m,'corpo'); m.mole=None; m.mat=None
        if barriga: [m.faixas.append(dict(p0=(0,(-.36+.115*i)*L,z),p1=(0,(-.255+.115*i)*L,z),a0=138,a1=222,cor=esc(barriga,.94+.03*(i%2)),esp=.014,mat=0,na=4,nu=1)) for i in range(6)]; [m.faixas.append(dict(p0=(0,pc[0]+(cb[0]-pc[0])*t,pc[1]+(cb[1]-pc[1])*t),p1=(0,pc[0]+(cb[0]-pc[0])*(t+.13),pc[1]+(cb[1]-pc[1])*(t+.13)),a0=130,a1=230,cor=esc(barriga,.94+.03*(i%2)),esp=.012,mat=0,na=4,nu=1)) for i,t in enumerate((.25,.40,.55,.70))]
    if sela:   # montaria aparelhada: manta com barra de metal, sela, bolsas, rolo, peitoral e cabresto
        cm,cb2,mt=sela if isinstance(sela,tuple) else('#a83a34','#e0a83a',10); y0=-.02*L; zz=z+alt*.60; cr='#5a3424'; F_=m.faixas.append
        F_(dict(p0=(0,-.25*L,z),p1=(0,.24*L,z),a0=-112,a1=112,cor=cm,barra=cb2,esp=.022,mat=mt,pontas=.10)); F_(dict(p0=(0,y0-.03,z),p1=(0,y0+.04,z),a0=-179.9,a1=179.9,cor=cr,esp=.040,mat=11)); F_(dict(p0=(0,-.18*L,z),p1=(0,.16*L,z),a0=-44,a1=44,cor='#7a4a2c',esp=.05,mat=11))
        F_(dict(p0=(0,pc[0]+(cb[0]-pc[0])*.05,pc[1]+(cb[1]-pc[1])*.05),p1=(0,pc[0]+(cb[0]-pc[0])*.22,pc[1]+(cb[1]-pc[1])*.22),a0=-179.9,a1=179.9,cor=cm,barra=cb2,esp=.022,mat=mt))
        m.mole=False; m.mat='couro'; m.bola(0,.0,zz+.035,larg*.52,'#7a4a2c',ry=.17*L,rz=.055,sub=2); m.bola(0,-.17*L,zz+.05,larg*.36,cr,ry=.035*L,rz=.10,sub=2); m.bola(0,.165*L,zz+.05,larg*.58,cr,ry=.03*L,rz=.13,sub=2); m.mat='metal'; m.bola(0,-.175*L,zz+.155,.028,cb2,sub=1); m.mat='couro'
        for s in(-1,1):
            X=s*larg*1.06; m.caixa(X,.17*L,z-alt*.16,larg*.34,.20*L,alt*.44,'#7a4c2e',tx=.9); m.caixa(X+s*larg*.05,.17*L,z+alt*.14,larg*.40,.22*L,alt*.16,cr); m.mat='metal'; m.caixa(X+s*larg*.19,.17*L,z+alt*.04,.02,.035,alt*.16,cb2); m.mat='couro'
            m.tubo([(s*larg*1.05,-.03*L,z+alt*.25),(s*larg*1.18,-.03*L,z-alt*.30)],.012,cr,4); m.mat='metal'; m.tubo([(s*larg*1.18,-.03*L-.05,z-alt*.48),(s*larg*1.18,-.03*L-.035,z-alt*.32),(s*larg*1.18,-.03*L+.035,z-alt*.32),(s*larg*1.18,-.03*L+.05,z-alt*.48),(s*larg*1.18,-.03*L-.05,z-alt*.48)],.011,cb2,5); m.mat='couro'
        m.mat='pano'; m.tubo([(-larg*.95,.27*L,zz+.05),(larg*.95,.27*L,zz+.05)],[larg*.24]*2,esc(cm,.8),9); m.mat='couro'; [m.tubo([(q*larg*.5-.012,.27*L,zz+.05),(q*larg*.5+.012,.27*L,zz+.05)],[larg*.27]*2,cr,9) for q in(-1,1)]; m.mat=None; m.mole=True
    for n,sx,y in(('fd',-1,-.33),('fe',1,-.33),('td',-1,.33),('te',1,.33)):   # pernas com ombro, joelho, jarrete e casco/pata
        y*=L; X=sx*b; pr=meia or cor; bx=cascoalto or pr; tr=n[0]=='t'; m.mole=True; prende(m,'corpo'); kt=c2 if tr else cor
        if tr: m.bola(X*.92,y-.02*L,a*.96,larg*.50,kt,ry=.19*L,rz=alt*.70+a*.10,sub=2)
        else: m.bola(X*.95,y+.02*L,a*1.0,larg*.44,kt,ry=.15*L,rz=alt*.62+a*.08,sub=2)
        prende(m,'p_'+n); dy=[(-.02,-.06,.02),(.02,.04,0)][0 if tr else 1]; m.tubo([(X,y+dy[0]*L,a*.98),(X*1.04,y+dy[1]*L,a*.72),(X,y+dy[2]*L,a*.48)],[g*(1.9 if tr else 1.6),g*(1.45 if tr else 1.25),g*.86],kt if not cascoalto else pr,10)
        prende(m,'c_'+n); dz=[(.02,.055,.035,.01),(0,0,.005,-.01)][0 if tr else 1]; m.tubo([(X,y+dz[0]*L,a*.52),(X,y+dz[1]*L,a*.42),(X,y+dz[2]*L,a*.22),(X,y+dz[3]*L,a*.08)],[g*.86,g*.90,g*(.60 if not pata else .72),g*(.72 if not pata else .85)],bx,10)
        if pata: m.bola(X,y+dz[3]*L-g*.55,g*.55,g*1.12,bx if not meia else meia,ry=g*1.55,rz=g*.62,sub=2); [m.bola(X+q*g*.62,y+dz[3]*L-g*1.75,g*.42,g*.42,bx if not meia else meia,ry=g*.55,rz=g*.42,sub=1) for q in(-1,0,1)]; m.mole=False; [m.tubo([(X+q*g*.62,y+dz[3]*L-g*2.1,g*.42),(X+q*g*.66,y+dz[3]*L-g*2.55,.004)],[g*.17,.001],'#2c2422' if orelha!='nada' else '#efe4cc',5) for q in(-1,0,1)]
        else: m.mole=False; m.cil(X,y+dz[3]*L-g*.12,0,g*1.05,a*.11+.02,casco,10,r1=g*.76)
    m.mole=True
    prende(m,'pescoco'); yb=(0,-.4*L,z+.04); m.tubo([yb,(0,(yb[1]+cb[0])/2-.02,(yb[2]+cb[1])/2),(0,cb[0]+.02,cb[1])],[pescgr*1.75,pescgr*1.34,pescgr*1.0],cabc if bico else cor,12); m.mole=None
    def linha(t): return (0,pc[0]+(cb[0]-pc[0])*t,pc[1]+(cb[1]-pc[1])*t)
    if crina:   # crina em mechas caindo para os dois lados
        dy,dz=cb[0]-pc[0],cb[1]-pc[1]; q=math.hypot(dy,dz); ny,nz=dz/q,-dy/q; ny,nz=(ny,nz) if nz>0 else (-ny,-nz)
        for i in range(22):
            t=-.15+1.3*i/21; p=linha(t); sg=1 if i%3 else -1; gr=pescgr*(1.2-.25*t); m.fios.append(((sg*.01,p[1]+ny*gr,p[2]+nz*gr),(sg*R(m,.35,.8),ny*.5+.35,nz*.2-R(m,.35,.8)),pescgr*R(m,2.0,2.8),pescgr*1.15,esc(crina,R(m,.85,1.2)),'pescoco' if t<.95 else 'cabeca'))
        for i in range(5): m.fios.append(((R(m,-.03,.03),cb[0]-H*.05,cb[1]+C*.8),(R(m,-.4,.4),-1,-.35),H*.8,W*.7,esc(crina,R(m,.9,1.2)),'cabeca'))
    if juba: [m.fios.append(((math.cos(q)*pescgr*.9,p[1],p[2]+math.sin(q)*pescgr*1.1),(math.cos(q)*.9,.8,math.sin(q)*.6-.35),pescgr*R(m,1.6,2.1),pescgr*1.3,esc(juba,R(m,.8,1.2)),'pescoco')) for t in(.1,.35,.6,.85) for p in[linha(t)] for q in[-.6+.5*i for i in range(9)]]
    if jubao: [m.fios.append(((math.cos(q)*W*(.75+.12*k),cb[0]+H*(.12+.30*k),cb[1]-C*.1*k+math.sin(q)*C*(.75+.12*k)),(math.cos(q)*1.0,.45+.35*k,math.sin(q)*1.0-.25),W*R(m,1.5,2.0),W*1.05,esc(jubao,R(m,.75,1.0)+.12*(2-k)),'cabeca' if k<2 else 'pescoco')) for k in(0,1,2,3) for q in[.45*i+.2*k for i in range(14)]]
    if barbicha: prende(m,'mandibula'); m.tubo([(0,cb[0]-H*.6,cb[1]-C*.8),(0,cb[0]-H*.6,cb[1]-C*1.9)],[.04,.004],barbicha,4)
    # cabeça
    y,zc=cb
    if drag: AS.dragao(m,y,zc,W,H,C,cabc,barriga or esc(cabc,1.2),corchifre,olho_,prende,luz)
    prende(m,'cabeca'); m.mole=True; fc=focinho or tromba or cabc
    if not drag: m.bola(0,y-H*.10,zc+C*.06,W*.88,cabc,ry=H*.56,rz=C*.80,sub=2); [m.bola(s*W*.42,y-H*.20,zc-C*.18,W*.50,cabc,ry=H*.40,rz=C*.55,sub=2) for s in(-1,1)]; [m.bola(s*W*.48,y-H*.48,zc+C*.44,W*.30,cabc,ry=H*.22,rz=C*.17,sub=2) for s in(-1,1)]   # crânio, bochecha e sobrancelha
    if drag: pass
    elif bico: m.mole=False; m.mat='liso'; m.tubo([(0,y-H*.45,zc+.02),(0,y-H*.95,zc+C*.08),(0,y-H*1.25,zc-C*.10),(0,y-H*1.34,zc-C*.62)],[W*.62,W*.50,W*.30,.004],bico,9); prende(m,'mandibula'); m.tubo([(0,y-H*.45,zc-C*.25),(0,y-H*1.08,zc-C*.34)],[W*.40,.004],esc(bico,.8),7); prende(m,'cabeca'); m.mat=None
    elif tromba: m.tubo([(0,y-H*.35,zc),(0,y-H*.85,zc-C*.22),(0,y-H*1.2,zc-C*.30)],[W*.74,W*.52,W*.46],cabc,12); m.mole=False; m.entra(0,y-H*1.17,zc-C*.30,rx=90); m.cil(0,0,0,W*.50,H*.07,tromba,12,r1=W*.46); m.sai(); [m.bola(s*W*.17,y-H*1.25,zc-C*.28,W*.10,esc(tromba,.45),ry=.01,rz=W*.14,sub=1) for s in(-1,1)]; m.mole=True; prende(m,'mandibula'); m.tubo([(0,y-H*.3,zc-C*.62),(0,y-H*.95,zc-C*.72)],[W*.46,W*.26],esc(cabc,.86),9); prende(m,'cabeca')
    else:
        fino=.62 if pata else .80; m.tubo([(0,y-H*.35,zc+C*.02),(0,y-H*.80,zc-C*.20),(0,y-H*1.16,zc-C*.30)],[W*.76,W*fino*.92,W*fino*.74],cabc,12); m.bola(0,y-H*1.08,zc-C*.30,W*fino*.80,fc,ry=H*.27,rz=C*.40,sub=2)
        m.mole=False; m.bola(0,y-H*1.32,zc-C*.16,W*(.24 if pata else .10),'#241a1c' if not brilha else esc(fc,.5),ry=H*.07,rz=C*(.17 if pata else .06),sub=1)
        if not pata: [m.bola(s*W*.28,y-H*1.27,zc-C*.20,W*.12,esc(fc,.35),ry=H*.05,rz=C*.12,sub=1) for s in(-1,1)]
        m.mole=True; prende(m,'mandibula'); m.tubo([(0,y-H*.25,zc-C*.58),(0,y-H*.75,zc-C*.72),(0,y-H*1.08,zc-C*.70)],[W*.50,W*fino*.60,W*fino*.42],esc(fc,.86),10); m.mole=False; [m.tubo([(s*W*fino*.40,y-H*1.12,zc-C*.55),(s*W*fino*.42,y-H*1.16,zc-C*.20)],[W*.075,.001],'#efe6d0',5) for s in(-1,1)] if pata and orelha in('pe','nada','gato') else None; prende(m,'cabeca')
    m.mole=None
    if estrela: m.pinta.append(((0,y-H*.75,zc+C*.45),(W*.42,H*.75,C*.62),estrela))
    if sela and not bico: [m.faixas.append(dict(p0=(0,y-H*q0,zc-C*w0),p1=(0,y-H*q1,zc-C*w1),a0=-179.9,a1=179.9,cor='#5a3424',esp=.010,mat=11,na=12,lim=max(W,C)*1.25)) for q0,q1,w0,w1 in((.98,1.08,.26,.30),(.16,.26,.0,.05))]
    for s in(() if drag else (-1,1)):
        ex,ey,ez=s*W*.66,y-H*.56,zc+C*.20; m.mole=False
        if brilha: m.brilho=1; m.bola(ex,ey,ez,W*.20,olho_,ry=H*.09,rz=C*.13,sub=1); m.brilho=luz
        else: m.bola(ex-s*W*.03,ey,ez,W*.20,'#1a1214',ry=H*.10,rz=C*.13,sub=2); m.bola(ex+s*W*.03,ey-H*.015,ez,W*.145,olho_ if olho_!='#181218' else '#5a3a1c',ry=H*.075,rz=C*.10,sub=2); m.brilho=.6; m.bola(ex+s*W*.14,ey-H*.05,ez+C*.05,W*.035,'#ffffff',sub=0); m.brilho=luz
        m.mole=None
        if presa: m.tubo([(s*W*.5,y-H*.95,zc-C*.5),(s*W*.72,y-H*1.1,zc-C*.3),(s*W*.66,y-H*1.12,zc+C*.15)],[.028,.024,.003],'#f4ecd8',5)
        if dente: m.cil(s*W*.2,y-H*1.24,zc-C*1.0,.022,.13,'#f0dca0',4)
        o=s*W; er=W*1.0
        if jubao: m.mole=True; m.bola(o*.78,y+.02,zc+C*.86,W*.34,esc(cabc,.9),ry=W*.20,rz=W*.34,sub=2); m.pinta.append(((o*.78,y-W*.22,zc+C*.86),(W*.22,W*.2,W*.22),'#6a4030')); m.mole=None   # orelha redonda de leão
        elif orelha=='lado': m.placa([(o*.8,y+.0,zc+C*.55),(o*1.9,y+.03,zc+C*.62),(o*1.75,y+.02,zc+C*.15),(o*.9,y,zc+C*.2)],cabc,.035)
        elif orelha=='caida': m.placa([(o*.55,y,zc+C*.95),(o*1.15,y+.02,zc+C*.8),(o*1.3,y-.02,zc-C*.35),(o*.95,y-.04,zc-C*.2)],esc(cabc,.78),.04)
        elif orelha in('pe','gato'): k=1.0 if orelha=='pe' else .8; m.tubo([(o*.55,y+.02,zc+C*.75),(o*.72,y+.02,zc+C*(.95+1.0*k))],[W*.36,.004],cabc,4); m.tubo([(o*.56,y-W*.10,zc+C*.80),(o*.70,y-W*.02,zc+C*(.95+.66*k))],[W*.19,.004],'#e8b0a8' if not luz else esc(cabc,1.1),4)
        elif orelha=='longa': m.tubo([(o*.5,y+.03,zc+C*.7),(o*.85,y+.05,zc+C*1.7),(o*.95,y+.05,zc+C*2.5)],[W*.24,W*.34,.004],cabc,5)
        elif orelha=='coelho': m.tubo([(o*.4,y+.03,zc+C*.7),(o*.62,y+.07,zc+C*1.9),(o*.68,y+.09,zc+C*3.0)],[W*.22,W*.34,.01],cabc,5); m.tubo([(o*.4,y+.0,zc+C*.8),(o*.6,y+.035,zc+C*1.8),(o*.65,y+.06,zc+C*2.6)],[W*.1,W*.2,.006],'#f0b0b0',4)
        elif orelha=='rato': m.entra(o*.85,y+.08,zc+C*.9,rx=78); m.cil(0,0,0,W*.62,.03,cabc,9); m.cil(0,0,.03,W*.42,.015,'#c87a80',9); m.sai()
        if chifre: m.mole=False; m.mat='liso'
        if chifre in('curto','toco','touro','bufalo','demo','cabra','galhada'):
            P={'curto':[(.45,.85),(.85,1.2),(.9,1.75)],'toco':[(.45,.85),(.5,1.35)],'touro':[(.5,.8),(1.5,1.1),(1.6,2.1)],'bufalo':[(.3,.85),(1.6,1.15),(2.5,.8),(2.3,2.0)],'demo':[(.45,.8),(.8,1.7),(.6,2.6)],'cabra':[(.35,.9),(.5,1.8),(.85,2.5)],'galhada':[(.35,.9),(.9,2.0),(1.1,3.2)]}[chifre]; r0={'bufalo':.075,'touro':.055,'demo':.05,'galhada':.03}.get(chifre,.038)
            Q=[(s*W*px,y+.05+(.13*i if chifre in('demo','cabra') else .02*i),zc+C*pz) for i,(px,pz) in enumerate(P)]; m.tubo(Q,[r0*(1-.25*i) for i in range(len(Q)-1)]+[.001],corchifre,8)
            if chifre=='galhada': [m.tubo([Q[1],(s*W*(1.5+.5*k),y-.05-.08*k,zc+C*(2.5+.4*k))],[.022,.003],corchifre,4) for k in(0,1)]; m.tubo([Q[0],(s*W*.8,y-.18,zc+C*1.8)],[.022,.003],corchifre,4)
    # rabo
    m.mole=None; m.mat=None; prende(m,'rabo'); r=(0,rb[0],rb[1]); r2=(0,rb[0]+.25*L,rb[1]-.1)
    if rabo=='toco': m.bola(0,rb[0]+.05,rb[1],.07,barriga or cor,rz=.08)
    elif rabo=='pompom': m.bola(0,rb[0]+.02,rb[1],.085,'#fbf8f4',jit=.2)
    elif rabo=='porco': m.tubo([(0,rb[0],rb[1]),(.05,rb[0]+.08,rb[1]+.04),(-.03,rb[0]+.13,rb[1]),(.03,rb[0]+.17,rb[1]+.07)],[.03,.026,.022,.008],cor,5)
    elif rabo=='cavalo': m.tubo([r,(0,rb[0]+.12*L,rb[1]-.02),r2],[.05,.07,.085],crina or cor,6); prende(m,'rabo2'); [m.fios.append(((R(m,-.04,.04),rb[0]+(.06+.02*(i%9))*L,rb[1]-.012*(i%9)),(R(m,-.25,.25),R(m,.25,.7),-1),R(m,.42,.66)*(a/.6),.15,esc(crina or cor,R(m,.8,1.2)),'rabo' if i%3 else 'rabo2')) for i in range(22)]; m.tubo([r2,(0,rb[0]+.29*L,rb[1]-.3)],[.07,.02],crina or cor,6)
    elif rabo=='tufo': m.tubo([r,(0,rb[0]+.14*L,rb[1]-.04),r2],[.035,.03,.028],cor,5); prende(m,'rabo2'); m.tubo([r2,(0,rb[0]+.3*L,rb[1]-.3)],[.028,.022],cor,5); [m.fios.append(((0,rb[0]+.30*L,rb[1]-.28),(math.cos(q)*.35,math.sin(q)*.35+.1,-1),.20,.075,esc(jubao or crina or esc(cor,.6),R(m,.85,1.2)),'rabo2')) for q in[.9*i for i in range(7)]]
    elif rabo=='rato': m.tubo([r,(0,rb[0]+.14*L,rb[1]-.06),r2],[.05,.04,.034],'#c87a80',6); prende(m,'rabo2'); m.tubo([r2,(0,rb[0]+.55*L,rb[1]-.12),(0,rb[0]+.8*L,rb[1]+.08)],[.034,.024,.004],'#c87a80',5)
    elif rabo=='dragao': m.tubo([r,(0,rb[0]+.14*L,rb[1]-.07),r2],[larg*.6,larg*.48,larg*.4],cor,7); prende(m,'rabo2'); m.tubo([r2,(0,rb[0]+.55*L,rb[1]-.22),(0,rb[0]+.9*L,rb[1]-.12)],[larg*.4,larg*.24,.03],cor,7); m.placa([(0,rb[0]+.8*L,rb[1]-.15),(.13,rb[0]+.95*L,rb[1]-.12),(0,rb[0]+1.15*L,rb[1]-.05),(-.13,rb[0]+.95*L,rb[1]-.12)],espinha or cor,.03)
    else: # cão, raposa, gato
        g={'raposa':1.75,'cao':.85,'gato':.5}.get(rabo,1); q=barriga if rabo=='raposa' and barriga else cor; m.mole=True; m.tubo([r,(0,rb[0]+.12*L,rb[1]+.03),(0,rb[0]+.25*L,rb[1]+.06)],[.045*g,.07*g,.095*g],cor,9); prende(m,'rabo2'); m.tubo([(0,rb[0]+.23*L,rb[1]+.05),(0,rb[0]+.36*L,rb[1]+.13),(0,rb[0]+.46*L,rb[1]+.22)],[.095*g,.10*g,.085*g],cor,9); m.tubo([(0,rb[0]+.44*L,rb[1]+.20),(0,rb[0]+.52*L,rb[1]+(.31 if rabo=='raposa' else .27)),(0,rb[0]+(.68 if rabo=='raposa' else .55)*L,rb[1]+(.46 if rabo=='raposa' else .34))],[.088*g,.055*g,.004],q,9); m.mole=None
    # asas grandes (montarias): duas partes
    if asas or penas:
        A=1.45*(L/1.15); az=a+.2
        for s,n in((-1,'d'),(1,'e')):
            y0=-.1*L; p0=(s*b*.8,y0,az); p1=(s*(b+.8*asa),y0,a+.35); p2=(s*(b+1.75*asa),y0+.18,a+.40)
            if asas: AS.membrana(m,s,n,p0,p1,p2,asas,esc(asas,.72),A)
            else: AS.penas(m,s,n,p0,p1,p2,penas[0],penas[1],A)
    if peludo:   # quem é peludo
        l=larg*1.05*(.6 if orelha in('gato','coelho') else .72 if jubao else .58 if tromba or orelha=='rato' else .8 if L>.9 else 1); D_=4.2/(l*l); rd=(0,1,.12) if rabo!='raposa' else (0,1,.55)
        if orelha in('gato','caida','coelho'): l*=.85; D_*=.42 if orelha!='caida' else .55   # pelo curto
        m.pelo={'corpo':(l,D_*(.45 if jubao else .8)),'pescoco':(l*1.1,D_*1.5),'cabeca':(l*.55,D_*(2.0 if not tromba and orelha!='rato' else .001),lambda p,n,y=y,H=H:p[1]>y-H*.25),'rabo':(l*1.2,D_*1.8,None,rd),**({'rabo2':(l*(1.5 if rabo=='raposa' else 1.1),D_*1.6,None,rd)} if rabo in('raposa','cao') else {}),**{'p_'+q:(l*.8,D_*.8,lambda p,n:p[2]>a*.55) for q in('fd','fe','td','te')}}
    elif drag: l=larg*.36; sc=2.4/(l*l); m.pelo={'corpo':(l,sc,lambda p,n:n[2]>-.25,(0,1,-.5),1.9),'pescoco':(l*.8,sc*1.5,lambda p,n:n[1]>-.35,(0,1,-.8),1.9),'rabo':(l*.9,sc*1.2,None,(0,1,-.2),1.9),'rabo2':(l*.7,sc*1.6,None,(0,1,0),1.9),**{'p_'+q:(l*.8,sc*1.2,lambda p,n:p[2]>a*.5 and abs(n[0])>.3,(0,.4,-1),1.9) for q in('fd','fe','td','te')}}
    if chifre in('galhada',) or orelha=='longa' and not crina: m.pelo={'pescoco':(pescgr*1.1,60,lambda p,n:n[1]<.3),'corpo':(larg*.42,26)}
    m.brilho=0; prende(m,None)
def ave(m,h=.3,w=.15,cor='#fff',cor2=None,barr=None,cabc=None,bico='#e8a03c',bicop=0,crista=None,calda=None,corcalda=None,pata=None,pescoco=0,luz=0,bravo=0,aberta=0):
    cor2=cor2 or cor; cabc=cabc or cor; pata=pata or bico; m.brilho=luz; q0=barr or mix(cor,'#ffffff',.2); m.mole=True
    prende(m,'corpo'); m.bola(0,.05*w,h+w*.35,w*.95,cor,ry=w*1.30,rz=w*.92,sub=2); m.bola(0,-w*.62,h+w*.30,w*.80,q0,ry=w*.72,rz=w*.80,sub=2); m.bola(0,w*.95,h+w*.42,w*.5,cor2,ry=w*.6,rz=w*.45,sub=2)
    hz=h+w*1.5+pescoco; hy=-w*.95; prende(m,'cabeca'); m.tubo([(0,-w*.62,h+w*.45),(0,hy*.98,h+w*.95+pescoco*.5),(0,hy,hz)],[w*.72,w*.44,w*.40],cabc,10); m.bola(0,hy-w*.06,hz+w*.02,w*.46,cabc,ry=w*.52,rz=w*.45,sub=2); m.mole=False; m.mat='liso'
    if bicop: m.bola(0,hy-w*.74,hz-w*.10,w*.24,bico,ry=w*.46,rz=w*.10,sub=2); m.bola(0,hy-w*.5,hz,w*.2,bico,ry=w*.26,rz=w*.17,sub=2)
    else: m.tubo([(0,hy-w*.36,hz-w*.0),(0,hy-w*.72,hz-w*.02),(0,hy-w*.98,hz-w*.20)],[w*.20,w*.13,.002],bico,8)
    for s in(-1,1): m.bola(s*w*.36,hy-w*.24,hz+w*.10,w*.115,'#16100e',sub=1); m.brilho=.6; m.bola(s*w*.43,hy-w*.30,hz+w*.15,w*.035,'#ffffff',sub=0); m.brilho=luz
    if bravo: [(m.entra(s*w*.3,hy-w*.42,hz+w*.26,ry=s*22),m.caixa(0,0,0,w*.32,w*.1,w*.07,'#4a88d8'),m.sai()) for s in(-1,1)]
    if crista: [m.tubo([(0,hy+w*(.20-.22*i),hz+w*.36),(0,hy+w*(.28-.22*i),hz+w*(.62+.14*(i==1))),(0,hy+w*(.42-.22*i),hz+w*(.76+.16*(i==1)))],[w*.13,w*.12,.002],crista,6) for i in(0,1,2,3)]; [m.bola(s*w*.10,hy-w*.42,hz-w*.42,w*.10,crista,rz=w*.22,sub=1) for s in(-1,1)]
    m.mat='pano'
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'asa_'+n); z=h+w*.55; m.mole=False
        if aberta: A=aberta*w; AS.penas(m,s,n,(s*w*.6,-w*.3,z+w*.1),(s*(w*.7+A*.50),-w*.45,z+w*.42),(s*(w*.7+A*1.05),-w*.05,z+w*.38),cor,cor2,A*.85,osso2=False)
        else:   # asa fechada: três fileiras de penas sobre o flanco
            for lin,(co,la,ca,dy,dz,qt) in enumerate(((1.45,.42,esc(cor2,.80),.05,-.30,4),(1.0,.42,esc(cor2,.95),-.25,-.05,4),(.70,.42,mix(cor,cor2,.5),-.55,.18,4))):
                for i in range(qt): t=i/(qt-1); AS.pena(m,(s*w*(.93+.03*lin-.10*t*(1 if dz+.0>0 else -.3)),w*(dy-.05*i),z+w*(dz+.30-.52*t)),(s*-.10,1,-.20-.18*t),w*co*(1-.12*t),w*la,esc(ca,R(m,.93,1.07)),(s,0,.25))
        m.mole=True; prende(m,'perna_'+n); m.tubo([(s*w*.42,.02,h+w*.1),(s*w*.42,.0,h*.62)],[w*.34,w*.16],cor,8); m.mole=False; m.mat='liso'; m.tubo([(s*w*.42,0,h*.68),(s*w*.42,.015,h*.4),(s*w*.42,0,.02)],[w*.12,w*.09,w*.10],pata,7); [m.tubo([(s*w*.42,0,.03),(s*w*.42+q*w*.22,-w*.38,.03),(s*w*.42+q*w*.36,-w*.66,.008)],[w*.10,w*.075,w*.02],pata,6) for q in(-1,0,1)]; m.tubo([(s*w*.42,0,.03),(s*w*.42,w*.32,.01)],[w*.08,w*.02],pata,5)
        if bicop: m.placa([(s*w*.42-w*.34,-w*.60,.014),(s*w*.42+w*.34,-w*.60,.014),(s*w*.42,.02,.02)],pata,.012)
        m.mat='pano'
    prende(m,'rabo'); y=w*1.05; z=h+w*.55; c=corcalda or cor2; cu=(0,0,1)
    if calda=='galinha': [AS.pena(m,(q*w*.10,y*.8,z),(q*.28,.75,.75),w*R(m,1.1,1.35),w*.40,esc(c,R(m,.88,1.1)),(0,-.7,.7)) for q in(-1.5,-1,-.5,0,.5,1,1.5)]
    elif calda=='galo': [m.tubo([(q*w*.08,y*.75,z),(q*w*.18,y+w*.45,z+w*(1.15+.22*(1-abs(q)))),(q*w*.32,y+w*1.15,z+w*(1.0+.2*(1-abs(q)))),(q*w*.42,y+w*1.6,z+w*.15)],[w*.12,w*.15,w*.12,.002],mix(c,'#3f9a7a',(q+1)*.3),6) for q in(-1,-.6,-.2,.2,.6,1)]
    elif calda=='leque': [AS.pena(m,(0,y*.7+.02*k,z),(math.cos(q),.22,math.sin(q)),w*(1.75-.45*k),w*.62,c if (i+k)%2 else esc(c,.72),(0,-1,.2)) for k in(0,1) for i,q in enumerate([.05+.275*j for j in range(12)])]
    elif calda=='fenix':
        m.mole=False
        for q in(-1,-.5,0,.5,1): Q=[(0,y*.8,z),(q*w*.4,y+w*1.4,z+w*.2),(q*w*.8,y+w*2.6,z-w*.3),(q*w*.9,y+w*3.3,z+w*.1)]; m.tubo(Q,[w*.13,w*.11,w*.07,.002],'#f8a030',6); [AS.pena(m,AS.lerp(Q[i],Q[i+1],t),(k*.6+q*.3,1,.1),w*(1.0-.12*i),w*.32,mix('#f04a1c','#ffd84a',(i+t)/3),cu) for i in(0,1,2) for t in(.2,.6) for k in(-1,1)]
    else: [AS.pena(m,(q*w*.14,y*.8,z),(q*.25,1,.22),w*.95,w*.42,esc(c,R(m,.88,1.08)),cu) for q in(-1.5,-.75,0,.75,1.5)]
    m.mat=None; m.mole=None; l=w*.62; m.pelo={'corpo':(l,1.9/(l*l),lambda p,n:abs(n[0])<.86 or p[1]<-w*.4,(0,1.,-.3)),'cabeca':(l*.62,3.0/(l*l),lambda p,n:p[2]<hz-w*.2,(0,.5,-1.))}
    m.brilho=0; prende(m,None)
def gosma(m,cor,olho_='#223',h=.5,brilha=0,fogo_=None,rachas=None,chif=None,dentes=0,bolhas=None,osso_=0,pavio=0,orelhas_=None,raios=None,nuv=None,folhas=None,luz=.08,jit=.05):
    # gosma viva: massa escorrida com poças, bolhas e núcleo aceso; olhos fundos e boca rasgada
    r=.36; m.brilho=0; m.mole=True; cl=mix(cor,'#ffffff',.30); es=esc(cor,.62); prende(m,'corpo')
    m.bola(0,.02,r*.62,r*1.02,cor,ry=r*.98,rz=r*.62,sub=2); m.bola(0,.03,r*1.10,r*.72,cor,ry=r*.70,rz=r*.60,sub=2); m.bola(.03,.05,r*1.52,r*.36,cl,ry=r*.36,rz=r*.30,sub=2); m.bola(0,0,r*.10,r*1.22,es,ry=r*1.18,rz=r*.13,sub=2)
    for i in range(9): a=.7*i+R(m,-.2,.2); q=r*R(m,1.15,1.5); m.tubo([(math.cos(a)*r*.75,math.sin(a)*r*.72,r*R(m,.45,.95)),(math.cos(a)*r*1.06,math.sin(a)*r*1.0,r*.28),(math.cos(a)*q,math.sin(a)*q,r*.05)],[r*.15,r*.17,r*.10],mix(cor,es,.35),8)
    for i in range(7): a=.95*i+.4; m.bola(math.cos(a)*r*.86,math.sin(a)*r*.80,r*R(m,.55,1.15),r*R(m,.10,.19),cl,sub=2)
    prende(m,'olhos'); y=-r*.86; m.tubo([(-r*.62,y+.03,r*1.10),(-r*.30,y-.04,r*1.16),(0,y-.03,r*1.02),(r*.30,y-.04,r*1.16),(r*.62,y+.03,r*1.10)],[r*.08,r*.13,r*.10,r*.13,r*.08],esc(cor,.9),8); m.mole=False; m.mat='liso'; ol=olho_ if brilha or max(C(olho_))>120 else '#ffe07a'
    for s in(-1,1): m.bola(s*r*.36,y+.01,r*.92,r*.19,'#120c14',ry=r*.12,rz=r*.15,sub=2); m.brilho=1; m.bola(s*r*.35,y-r*.06,r*.91,r*.11,ol,ry=r*.07,rz=r*.08,sub=2); m.brilho=0
    m.bola(0,y-.01,r*.52,r*.42,'#160c14',ry=r*.10,rz=r*.12,sub=2); [m.tubo([(x*r,y-.045+abs(x)*.05,r*(.62 if i%2 else .42)),(x*r*.96,y-.055+abs(x)*.05,r*(.46 if i%2 else .57))],[r*.045,.001],'#f4ead2',5) for i,x in enumerate((-.30,-.18,-.06,.06,.18,.30))]
    m.mat=None; prende(m,'corpo'); m.brilho=.55; [m.bola(math.cos(a)*r*.97,math.sin(a)*r*.93,r*z,r*k,mix(cor,'#ffffff',.55),sub=1) for a,z,k in((5.2,.9,.07),(4.3,.42,.06),(.5,.9,.08),(2.6,.8,.07),(3.4,.5,.05))]; m.brilho=0
    if rachas: m.brilho=1; [m.tubo([(math.cos(a)*r*1.0,math.sin(a)*r*.97,r*z),(math.cos(a+.25)*r*.93,math.sin(a+.25)*r*.90,r*(z+.36)),(math.cos(a+.1)*r*.72,math.sin(a+.1)*r*.70,r*(z+.70))],[.010,.020,.004],rachas,5) for a,z in((0,.6),(1.2,.7),(2.4,.5),(3.4,.8),(5.6,.7))]; m.brilho=0
    if chif: m.mat='liso'; [m.tubo([(s*r*.5,0,r*1.35),(s*r*.95,.0,r*1.65),(s*r*1.0,.03,r*2.05),(s*r*.8,.05,r*2.35)],[.075,.058,.034,.001],chif,8) for s in(-1,1)]; m.mat=None
    if orelhas_: [m.tubo([(s*r*.6,0,r*1.2),(s*r*1.1,.03,r*1.45),(s*r*1.55,.06,r*1.35)],[.07,.075,.002],orelhas_,7) for s in(-1,1)]
    if osso_: osso(m,(-r*1.3,.02,r*1.45),(r*1.3,.02,r*1.30),.040)
    if pavio: m.tubo([(0,0,r*1.7),(.05,0,r*2.0),(.12,0,r*2.1)],.022,'#c8a878',6); prende(m,'solto'); m.brilho=1; m.bola(.13,0,r*2.15,.05,'#ffd04a',jit=.4); m.brilho=0
    if raios: m.brilho=1; [m.tubo([(math.cos(a)*r*.9,0,r*.9+math.sin(a)*r*.8),(math.cos(a+.2)*r*1.25,0,r*.9+math.sin(a+.2)*r*1.1),(math.cos(a)*r*1.45,0,r*.9+math.sin(a)*r*1.35)],[.025,.02,.002],raios,5) for a in(.1,1.2,2.2,3.0,4.2)]; m.brilho=0
    if nuv: [m.bola(math.cos(a)*r*.75,math.sin(a)*r*.6+.05,r*(1.1+.3*math.sin(a*2)),r*.42,nuv,jit=.2) for a in(.2,1.1,2.0,2.9)]
    if folhas: m.mole=False; m.mat='pano'; [AS.pena(m,(math.cos(a)*.03,.05+math.sin(a)*.03,r*1.72),(math.cos(a),math.sin(a),.55),r*R(m,.9,1.2),r*.42,esc(folhas,R(m,.85,1.12)),(0,0,1)) for a in[1.05*i for i in range(6)]]; m.mat=None; m.mole=None
    if fogo_: prende(m,'solto'); fogo(m,0,.05,r*1.5,r*.5,fogo_)
    prende(m,'solto')
    if bolhas: m.mole=False; m.brilho=.35; m.bola(r*.8,0,r*2.0,r*.17,bolhas,sub=2); prende(m,'solto2'); m.bola(r*1.05,.02,r*2.35,r*.11,bolhas,sub=2); m.brilho=0
    m.mole=None; prende(m,None)
def olhao(m,x,y,z,r,iris,d,palp):   # olho de monstro: globo, íris em dois tons, fenda e pálpebra pesada
    d=Vector(d).normalized(); P=lambda k,dz=0:(x+d.x*r*k,y+d.y*r*k,z+d.z*r*k+dz*r); m.mole=False; m.mat='liso'; m.bola(*P(0),r,'#e8dcc4',sub=2); m.bola(*P(.42),r*.70,esc(iris,.6),sub=2); m.brilho=.45; m.bola(*P(.56),r*.58,iris,sub=2); m.brilho=0; m.bola(*P(.98),r*.17,'#120c10',rz=r*.36,ry=r*.17,sub=1); m.brilho=.6; m.bola(x+d.x*r*1.02+r*.22,y+d.y*r*1.02,z+d.z*r*1.02+r*.26,r*.08,'#ffffff',sub=0); m.brilho=0; m.mat=None
def beholder(m,cor,iris,colho,espi=None,tent=None):
    h,r=1.15,.46; es=esc(cor,.72); m.mole=True; prende(m,'corpo'); m.bola(0,.04,h,r*.98,cor,ry=r*.94,rz=r*.94,sub=2)
    [m.bola(math.cos(a)*r*.80,R(m,.0,.30),h+math.sin(a)*r*.80,R(m,.06,.12),es,sub=2) for a in[.52*i for i in range(12)]]
    ring=[(math.cos(a)*r*.60,-r*.72+.03*math.cos(2*a),h+.09+math.sin(a)*r*.56) for a in[2*math.pi*i/14 for i in range(15)]]; m.tubo(ring,.058,es,8)   # pálpebra em anel
    m.tubo([(-r*.66,-r*.70,h+.23),(-r*.34,-r*.98,h+.30),(0,-r*.92,h+.20),(r*.34,-r*.98,h+.30),(r*.66,-r*.70,h+.23)],[.05,.085,.06,.085,.05],esc(cor,.86),9)
    prende(m,'olho'); olhao(m,0,-r*.52,h+.085,r*.52,iris,(0,-1,0),cor); prende(m,'corpo'); m.mole=False; m.mat='liso'
    m.bola(0,-r*.72,h-.25,.27,'#2a0c14',ry=.13,rz=.10,sub=2); [m.tubo([(x,-r*.96+abs(x)*.45,h-.165-abs(x)*.12),(x*1.02,-r*1.05+abs(x)*.45,h-.30-abs(x)*.10)],[.028,.001],'#f4e8cc',6) for x in(-.23,-.155,-.08,0,.08,.155,.23)]; m.mat=None
    prende(m,'mandibula'); m.mole=True; m.tubo([(-.30,-r*.35,h-.26),(-.20,-r*.80,h-.36),(0,-r*.92,h-.395),(.20,-r*.80,h-.36),(.30,-r*.35,h-.26)],[.06,.075,.080,.075,.06],es,9); m.mole=False; m.mat='liso'; [m.tubo([(x,-r*.98+abs(x)*.5,h-.35),(x*1.02,-r*1.04+abs(x)*.5,h-.225)],[.026,.001],'#f4e8cc',6) for x in(-.19,-.115,-.04,.04,.115,.19)]; m.mat=None
    for i in range(8):
        a=.785*i+.39; dx,dz=math.cos(a),math.sin(a)
        if i in(5,6): dz*=.8
        m.mole=True; prende(m,f't{i}'); m.tubo([(dx*r*.75,.08,h+dz*r*.75),(dx*r*1.15,.06,h+dz*r*1.22),(dx*r*1.6,0,h+dz*r*1.6)],[.085,.055,.044],es,9); prende(m,f'u{i}'); m.tubo([(dx*r*1.55,.0,h+dz*r*1.56),(dx*r*1.85,-.05,h+dz*r*1.9)],[.044,.052],es,9)
        if tent and i%2: m.tubo([(dx*r*1.85,-.05,h+dz*r*1.9),(dx*r*2.25,-.03,h+dz*r*2.0),(dx*r*2.4,0,h+dz*r*2.3)],[.050,.036,.006],tent,9)
        else: m.bola(dx*r*1.95,-.02,h+dz*r*2.01,.098,es,ry=.085,sub=2); olhao(m,dx*r*1.95,-.065,h+dz*r*2.0,.078,colho,(dx*.35,-1,dz*.35),es)
        m.mole=False; m.mat='liso'; prende(m,f't{i}'); m.torno(0,0,0,[(0,0)],3,es) if 0 else None; m.mat=None
    if espi: prende(m,'corpo'); m.mat='liso'; m.mole=False; [m.tubo([(math.cos(a)*r*.85,.10+y,h+math.sin(a)*r*.85),(math.cos(a)*r*1.18,.13+y,h+math.sin(a)*r*1.2),(math.cos(a+.15)*r*1.5,.20+y,h+math.sin(a+.15)*r*1.5)],[.080,.052,.001],espi,7) for y in(0,.2) for a in(0.0,.785,1.57,2.36,3.14)]; m.mat=None
    m.mole=None; prende(m,None)
def fantasma(m,cor,cor2,olho_,luz=.15,capuz_=None,manto=None,coroa=None):
    # assombração: manto rasgado em camadas, capuz fundo com rosto de caveira aceso, mãos de osso
    from monstro import tiras
    h=1.0; ca=capuz_ or mix(cor2,'#20283a',.45); ma=manto or ca; prende(m,'corpo'); m.mole=False; m.mat='pano'; m.brilho=0
    m.torno(0,.02,.52,[(.17,0),(.21,.14),(.25,.28),(.17,.40),(.12,.46)],14,ma); m.torno(0,.02,.80,[(.29,-.05),(.27,.05),(.17,.14),(.14,.17)],14,esc(ma,1.12))
    q=[]   # capuz aberto na frente, com ponta caída
    for i in range(9):
        a=-1.0+i*(2*math.pi-1.14)/8-.5
    N=12; aneis=[]
    for y,rx,rz,z in((-.215,.150,.175,h+.10),(-.225,.185,.215,h+.105),(-.10,.225,.255,h+.12),(.06,.225,.255,h+.13),(.18,.15,.19,h+.13),(.28,.05,.08,h+.10)): aneis.append([m.P((math.cos(2*math.pi*k/N)*rx,.03+y,z+math.sin(2*math.pi*k/N)*rz)) for k in range(N)])
    for i,(A,B) in enumerate(zip(aneis,aneis[1:])): [m.F((A[k],A[(k+1)%N],B[(k+1)%N],B[k]),esc(ca,1.25 if i==0 else R(m,.92,1.08))) for k in range(N)]
    m.F(aneis[-1],ca); m.mat='liso'; m.bola(0,-.10,h+.09,.150,'#0e0c16',ry=.06,rz=.175,sub=2)
    m.brilho=luz; m.bola(0,-.150,h+.12,.095,cor,ry=.055,rz=.090,sub=2); m.bola(0,-.165,h+.035,.060,cor,ry=.040,rz=.040,sub=2); [m.bola(s*.040,-.200,h+.115,.030,'#0c0a12',ry=.014,rz=.026,sub=2) for s in(-1,1)]; m.brilho=1; prende(m,'olho'); [m.bola(s*.040,-.212,h+.113,.017,olho_,ry=.010,rz=.012,sub=1) for s in(-1,1)]; m.brilho=0; prende(m,'corpo'); [m.caixa(x,-.205,h+.012,.010,.006,.026,'#0c0a12') for x in(-.024,-.008,.008,.024)]
    for s in(-1,1):   # mangas largas e mãos
        m.mat='pano'; m.tubo([(s*.20,0,.88),(s*.36,-.07,.80),(s*.46,-.17,.80)],[.075,.085,.115],esc(ma,1.05),9); m.mat='liso'; m.brilho=luz; m.tubo([(s*.44,-.15,.80),(s*.51,-.24,.80)],[.026,.030],cor,6); [m.tubo([(s*.51+x,-.24,.80),(s*.53+x*1.7,-.32,.79),(s*.52+x*2.1,-.37,.73)],[.014,.012,.002],cor,5) for x in(-.024,0,.024)]; m.brilho=0
    tiras(m,.60,.17,.16,.24,ma,9,osso='corpo')
    m.mole=False; m.mat='pano'
    for i in range(8):
        a=.785*i; c,s=math.cos(a),math.sin(a); prende(m,f't{i}'); AS.pena(m,(c*.13,s*.11+.02,.64),(c*.16,s*.12+.10,-1),.50+.08*(i%2),.22,mix(ma,cor2,.35*(i%2)),(c,s,0)); AS.pena(m,(c*.09,s*.08+.03,.52),(c*.10,s*.1+.22,-1),.46+.06*((i+1)%2),.13,mix(cor2,cor,.4),(c,s,0))
    prende(m,'corpo')
    if coroa: m.mat='metal'; m.torno(0,.02,h+.30,[(.205,0),(.205,.05)],12,coroa); [m.tubo([(.20*math.cos(a),.02+.20*math.sin(a),h+.34),(.23*math.cos(a),.02+.23*math.sin(a),h+.46+.05*(i%2))],[.026,.001],coroa,5) for i,a in enumerate([-1.57+.785*i for i in range(8)])]; [m.bola(s*.25,0,.90,.095,coroa,rz=.06,sub=1) for s in(-1,1)]
    m.mat=None; m.mole=None; prende(m,None)
def polvo(m,cor,olho_):
    h=1.2; es=esc(cor,.70); cl=mix(cor,'#ffd8e8',.35); m.mole=True; prende(m,'corpo'); m.bola(0,.10,h+.18,.42,cor,ry=.46,rz=.44,sub=2); m.bola(0,.30,h+.36,.30,cor,ry=.30,rz=.28,sub=2); m.bola(0,-.06,h-.10,.36,cor,ry=.32,rz=.22,sub=2)
    [m.bola(x,y,h+z,k,cl,sub=2) for x,y,z,k in((.2,-.12,.52,.06),(-.16,-.05,.58,.08),(.05,.12,.62,.07),(.34,.05,.36,.07),(-.36,.02,.32,.08),(-.28,.30,.48,.06),(.25,.32,.52,.08))]
    [m.tubo([(s*.03,-.36,h+.12),(s*.17,-.40,h+.22),(s*.34,-.24,h+.28)],[.05,.075,.04],es,9) for s in(-1,1)]; prende(m,'olho')
    for s in(-1,1): m.mole=True; m.bola(s*.19,-.24,h+.08,.145,es,ry=.09,rz=.13,sub=2); olhao(m,s*.19,-.29,h+.07,.095,olho_,(s*.25,-1,0),es)
    prende(m,'corpo'); m.mole=False; m.mat='liso'; m.tubo([(0,-.30,h-.16),(0,-.42,h-.20),(0,-.40,h-.32)],[.085,.055,.001],'#3a2a30',8); m.mat='metal'; m.torno(0,.14,h+.50,[(.20,0),(.215,.06)],12,OURO_); [m.tubo([(.21*math.cos(a),.14+.21*math.sin(a),h+.54),(.25*math.cos(a),.14+.25*math.sin(a),h+.70+.08*(i%2))],[.032,.001],OURO_,5) for i,a in enumerate([.785*i for i in range(8)])]; m.mat=None
    for i in range(8):
        a=.785*i+.2; x,y=math.cos(a),math.sin(a); px,py=-y,x; m.mole=True; prende(m,f't{i}'); m.tubo([(x*.24,y*.22,1.02),(x*.36,y*.34,.86),(x*.35,y*.33,.72)],[.15,.115,.095],cor,10); prende(m,f'u{i}'); m.tubo([(x*.35,y*.33,.74),(x*.44,y*.42,.45),(x*.64,y*.60,.18),(x*.86,y*.82,.12),(x*.94,y*.90,.30),(x*.84,y*.80,.38)],[.095,.080,.060,.042,.026,.006],esc(cor,.92),10); m.mole=False; [m.bola(x*q-x*.03,y*q*.95-y*.03,z,k,'#f0b8c8',sub=1) for q,z,k in((.38,.55,.036),(.44,.38,.034),(.54,.22,.030),(.68,.105,.026),(.80,.085,.022))]
    m.mole=None; prende(m,None)
def nuvem(m):
    h=1.5; prende(m,'corpo'); [m.bola(x,y,h+z,r,c,sub=2,jit=.12,rz=r*.72) for x,y,z,r,c in((0,0,0,.42,'#6a7080'),(-.42,.03,-.04,.32,'#5a6070'),(.42,.02,-.03,.33,'#646a7a'),(-.2,.05,.18,.32,'#8a90a0'),(.22,.04,.16,.33,'#7f8698'),(-.7,.02,-.1,.2,'#5a6070'),(.7,.02,-.09,.21,'#5a6070'))]; m.brilho=1
    prende(m,'t0'); m.placa([(-.05,0,h-.2),(.16,0,h-.2),(.04,0,h-.52),(.2,0,h-.52),(-.14,0,h-1.1),(-.02,0,h-.64),(-.16,0,h-.64)],'#ffe04a',.07); prende(m,'t3'); m.placa([(-.5,0,h-.24),(-.4,0,h-.24),(-.46,0,h-.44),(-.38,0,h-.44),(-.55,0,h-.75)],'#fff08a',.04); m.brilho=0; prende(m,None)
def bolha(m):   # bolhão com cara: olhos grandes, sorriso, brilho de sabão e bolhinhas em volta
    prende(m,'corpo'); m.brilho=.12; m.bola(0,0,.8,.45,'#5fb4e8',sub=3,cima='#c4ecff'); m.brilho=.25
    for k,(c,z,w) in enumerate((('#f0a8e0',1.02,.030),('#a8f0d0',.94,.024),('#fff0a0',.60,.026),('#c8a8f8',.52,.022))):   # faixas furta-cor
        r=math.sqrt(max(0,.452**2-(z-.8)**2)); Q=[(math.cos(a)*r,math.sin(a)*r,z+.03*math.sin(a*2+k)) for a in[.35+2.4*t/11+k*.9 for t in range(12)]]; m.tubo(Q,[w*math.sin(math.pi*(t+.4)/11.8) for t in range(12)],c,6)
    m.brilho=0
    for sx in(-1,1): m.bola(sx*.155,-.385,.86,.092,'#ffffff',ry=.055,rz=.115,sub=2); m.bola(sx*.150,-.430,.855,.054,'#1c3a6a',ry=.026,rz=.075,sub=2); m.brilho=.8; m.bola(sx*.150-.018,-.455,.885,.018,'#ffffff',ry=.008,sub=1); m.brilho=0; m.bola(sx*.27,-.345,.72,.050,'#ff9ab8',ry=.030,rz=.026,sub=1)
    m.tubo([(-.09,-.435,.735),(-.05,-.452,.700),(0,-.458,.688),(.05,-.452,.700),(.09,-.435,.735)],[.008,.015,.017,.015,.008],'#1c3a6a',7)
    m.brilho=.9; m.bola(-.24,-.20,1.12,.085,'#ffffff',ry=.05,rz=.05,sub=1); m.bola(-.33,-.18,1.00,.034,'#ffffff',sub=1); m.brilho=.2
    prende(m,'t0'); m.bola(.52,0,1.15,.09,'#a8e0f8',sub=2); m.bola(.62,-.05,.98,.045,'#c8ecfc',sub=1); prende(m,'t3'); m.bola(-.54,.05,.5,.075,'#a8e0f8',sub=2); m.bola(-.62,-.04,.66,.04,'#c8ecfc',sub=1); m.brilho=0; prende(m,None)
def sangue(m):
    prende(m,'corpo'); m.torno(0,0,0,[(.5,0),(.44,.1),(.3,.35),(.27,.6),(.18,.78)],11,'#a8244a'); m.bola(0,0,.76,.22,'#c02c54',sub=2); [m.tubo([(math.cos(a)*.35,math.sin(a)*.3,.12),(math.cos(a)*.6,math.sin(a)*.5,.06),(math.cos(a)*.75,math.sin(a)*.64,.02)],[.12,.08,.01],'#8a1c3c',5) for a in[.9*i for i in range(7)]]; prende(m,'olhos'); m.placa([(-.17,-.24,.74),(.17,-.24,.74),(.12,-.31,.42),(-.12,-.31,.42)],'#2a0814',.05); [m.cil(-.12+.06*i,-.29,.64,.026,.11,'#fff0e0',4,r1=0) for i in range(5)]; [m.cil(-.09+.06*i,-.33,.42,.024,.1,'#fff0e0',4,r1=0) for i in range(4)]; m.brilho=1; [m.bola(s*.085,-.195,.87,.046,'#ffe9a0',ry=.030,sub=2) for s in(-1,1)]; m.brilho=0; [(m.bola(s*.080,-.228,.866,.018,'#2a0814',ry=.010,rz=.032,sub=1),m.tubo([(s*.02,-.232,.895),(s*.08,-.235,.925),(s*.14,-.19,.955)],[.012,.020,.006],'#6a1430',6)) for s in(-1,1)]; prende(m,None)
def planta_m(m,cor,cor2,folha_,boca,petalas=None):
    # planta carnívora: caule torcido com espinhos, folhas serradas, bocarra com dentes e pétalas em camadas
    h=1.4; esp='#e8d8a8'; m.mole=True; prende(m,'c1'); m.tubo([(0,0,0),(.06,.03,.16),(.03,.07,.34),(0,.05,h*.36)],[.15,.11,.09,.085],folha_,10); [m.tubo([(math.cos(a)*.06,math.sin(a)*.06,.10),(math.cos(a)*.24,math.sin(a)*.24,.05),(math.cos(a+.3)*.40,math.sin(a+.3)*.40,.0)],[.07,.05,.01],esc(folha_,.7),7) for a in[1.05*i for i in range(6)]]
    prende(m,'c2'); m.tubo([(0,.05,h*.34),(-.05,.06,h*.45),(-.02,.03,h*.55),(0,0,h*.64)],[.085,.080,.090,.13],folha_,10); m.mole=False; m.mat='liso'; [(prende(m,'c1' if z<.48 else 'c2'),m.tubo([(math.cos(a)*.07,.05+math.sin(a)*.07,z),(math.cos(a)*.17,.05+math.sin(a)*.17,z+.04)],[.022,.001],esp,5)) for a,z in((.3,.2),(2.2,.28),(4.0,.36),(1.2,.5),(3.2,.6),(5.3,.68))]
    m.mat='pano'
    for i in range(4):
        a=1.57*i+.8; c,s=math.cos(a),math.sin(a); prende(m,f'f{i}'); [AS.pena(m,(c*.08,s*.08,h*.12),(math.cos(a+k),math.sin(a+k),.42-.35*abs(k)),.62-.20*abs(k)*2,.24-.1*abs(k),esc(folha_,1.05-.25*abs(k)),(0,0,1)) for k in(-.42,0,.42)]; m.mat='liso'; m.mat='pano'
    z=h*.68; prende(m,'cabeca'); pc=petalas or folha_   # coroa de pétalas/sépalas atrás da boca
    for cam,(n,l,w,y) in enumerate(((9,.66,.26,.16),(8,.50,.22,.10))): [AS.pena(m,(math.cos(a)*.16,y,z+.16+math.sin(a)*.16),(math.cos(a),.30-.25*cam,math.sin(a)),l*R(m,.9,1.08),w,esc(pc,(.72 if cam==0 else 1.05)*R(m,.92,1.08)),(0,-1,0)) for a in[2*math.pi*(i+.5*cam)/n for i in range(n)]]
    m.mat=None; m.mole=True; m.bola(0,.05,z+.20,.31,cor,ry=.30,rz=.24,sub=2); m.bola(0,-.16,z+.24,.25,mix(cor,cor2,.5),ry=.20,rz=.13,sub=2); [m.bola(s*.13,-.22,z+.34,.085,cor2,ry=.08,rz=.07,sub=2) for s in(-1,1)]; [m.pinta.append(((math.cos(a)*.27,.02,z+.27+.05*math.sin(a*3)),(.06,.09,.05),cor2)) for a in(.2,1.0,2.1,2.9)]
    m.mole=False; m.mat='liso'; m.bola(0,-.10,z+.12,.255,boca,ry=.235,rz=.06,sub=2); [m.tubo([(.255*math.cos(a),-.10+.255*math.sin(a),z+.16),(.27*math.cos(a),-.12+.27*math.sin(a),z+.02)],[.030,.001],'#f6ecd2',6) for a in[3.35+.30*i for i in range(10)]]
    for s in(-1,1): m.bola(s*.13,-.285,z+.345,.045,'#120c10',ry=.03,rz=.036,sub=2); m.brilho=1; m.bola(s*.13,-.302,z+.342,.030,'#ffe04a',ry=.018,rz=.022,sub=1); m.brilho=0
    prende(m,'mandibula'); m.mat=None; m.mole=True; m.bola(0,-.06,z-.02,.27,esc(cor,.84),ry=.28,rz=.13,sub=2); m.mole=False; m.mat='liso'; m.bola(0,-.09,z+.055,.235,esc(boca,.8),ry=.235,rz=.04,sub=2); m.tubo([(0,.02,z+.08),(0,-.20,z+.10),(.03,-.36,z+.05),(.05,-.44,z-.04)],[.06,.065,.045,.006],mix(boca,'#ff9ab0',.5),8); [m.tubo([(.25*math.cos(a),-.09+.265*math.sin(a),z+.02),(.262*math.cos(a),-.105+.285*math.sin(a),z+.14)],[.028,.001],'#f6ecd2',6) for a in[3.5+.32*i for i in range(9)]]
    m.mat=None; m.mole=None; prende(m,None)
def aranha(m,cor,cor2,luz=0):
    h,r=.45,.26; es=esc(cor,.70); m.mole=True; prende(m,'corpo'); m.bola(0,.28,h+.12,.30,cor,ry=.36,rz=.27,sub=2); m.bola(0,.40,h+.22,.20,cor2,ry=.22,rz=.17,sub=2); m.bola(0,-.10,h,.18,cor,ry=.19,rz=.14,sub=2); prende(m,'cabeca'); m.bola(0,-.32,h+.01,.145,cor2,ry=.14,rz=.12,sub=2); [m.tubo([(s*.06,-.40,h-.04),(s*.075,-.50,h-.08),(s*.05,-.50,h-.16)],[.050,.046,.030],es,8) for s in(-1,1)]
    m.mole=False; m.mat='liso'; [m.tubo([(s*.05,-.50,h-.15),(s*.03,-.53,h-.24),(s*.012,-.48,h-.31)],[.028,.018,.001],'#20161a',6) for s in(-1,1)]; [m.bola(x,y,h+z,k*1.35,'#120c10',sub=1) for x,y,z,k in((-.05,-.445,.045,.026),(.05,-.445,.045,.026),(-.105,-.40,.055,.018),(.105,-.40,.055,.018),(-.035,-.43,.095,.015),(.035,-.43,.095,.015))]; m.brilho=.9; [m.bola(x,y-.018,h+z,k,'#bff4ff',sub=1) for x,y,z,k in((-.05,-.445,.045,.026),(.05,-.445,.045,.026),(-.105,-.40,.055,.018),(.105,-.40,.055,.018),(-.035,-.43,.095,.015),(.035,-.43,.095,.015))]; m.brilho=0
    prende(m,'corpo'); [m.tubo([(R(m,-.02,.02),.18+.09*i,h+.34+.02*math.sin(i)),(0,.24+.10*i,h+.48-.03*i)],[.045,.001],mix(cor2,'#ffffff',.4),6) for i in range(5)]; m.mat=None
    for i in range(8):
        s=-1 if i<4 else 1; y=-.24+.16*(i%4); m.mole=True; prende(m,f'p{i}'); m.tubo([(s*.10,y*.7,h),(s*(r*.9),y*1.3,h+.08),(s*(r+.35),y*2.0,h+.25)],[.060,.066,.044],cor,8); prende(m,f'q{i}'); m.tubo([(s*(r+.35),y*2.0,h+.25),(s*(r+.50),y*2.3,h*.95),(s*(r+.62),y*2.6,h*.40)],[.050,.052,.036],es,8); m.mole=False; m.mat='liso'; m.tubo([(s*(r+.61),y*2.58,h*.44),(s*(r+.68),y*2.8,0)],[.036,.002],'#2a2830',7); m.mat=None
    m.pelo={'corpo':(.14,85,lambda p,n:n[2]>-.4),**{f'{k}{i}':(.085,150,None,(0,0,-1)) for k in 'pq' for i in range(8)}}; m.mole=None; prende(m,None)
def peixe_a(m,cor,L=.6):
    m.mole=True; prende(m,'corpo'); m.bola(0,-.02,0,.085,cor,ry=.20,rz=.115,sub=2); m.bola(0,-.02,-.05,.070,mix(cor,'#f4ecd8',.7),ry=.17,rz=.075,sub=2); m.bola(0,-.17,-.01,.055,cor,ry=.07,rz=.065,sub=2); prende(m,'rabo'); m.tubo([(0,.12,0),(0,.23,0)],[.065,.028],cor,9); m.mole=False; m.mat='pano'
    [AS.pena(m,(0,.20,0),(0,1,k),.20,.10,esc(cor,.78),(1,0,0)) for k in(-.75,-.3,.3,.75)]; prende(m,'corpo'); [AS.pena(m,(0,-.10+.05*i,.085),(0,.9,1),.14-.012*i,.07,esc(cor,.75),(1,0,0)) for i in range(5)]; [AS.pena(m,(s*.075,-.06,-.02),(s*.7,1,-.35),.13,.07,esc(cor,.85),(0,0,1)) for s in(-1,1)]; m.mat='liso'
    for s in(-1,1): m.bola(s*.055,-.155,.022,.022,'#f0e6c8',sub=1); m.bola(s*.069,-.158,.022,.012,'#140e10',sub=1)
    m.mat=None; m.mole=None; m.pelo={'corpo':(.045,420,None,(0,1,0),1.9)}; prende(m,None)
# --- golem, ent e cogumelo usam o esqueleto de gente
GO=dict(ombro=.46,braco=.6,perna=.42,pesc=1.02,coxa=.17); GC=dict(ombro=.24,braco=.34,perna=.2,pesc=.5,coxa=.12)
def golem(m,cor,cor2,olho_,lava=None,cristal_=None,lamina=None,musgo=None):
    m.mole=False; m.mat='rocha'
    P=lambda x,y,z,r,c=cor,rz=None: m.bola(x,y,z,r,c,ry=r*.86,rz=rz or r,sub=1,jit=.35,cima=esc(c,1.15))
    prende(m,'quadril'); P(0,0,.46,.24,cor2,.16); prende(m,'tronco'); P(0,0,.86,.42,cor,.36); P(0,-.05,.66,.3,cor2,.2); P(-.3,.03,1.08,.25); P(.3,.03,1.08,.25); prende(m,'cabeca'); P(0,-.14,1.2,.2,cor,.17); m.caixa(0,-.31,1.21,.26,.06,.05,esc(cor2,.6)); m.brilho=1; [m.caixa(s*.075,-.34,1.15,.07,.03,.05,olho_) for s in(-1,1)]; m.brilho=0; prende(m,'mandibula'); m.caixa(0,-.24,1.03,.2,.14,.07,cor2)
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'braco_'+n); P(s*.48,0,.96,.2); P(s*.5,0,.76,.15,cor2,.18); prende(m,'mao_'+n); P(s*.52,-.02,.52,.2,cor,.24); P(s*.53,-.05,.3,.21,cor2,.17); [P(s*.53+x,-.2,.26,.07) for x in(-.1,0,.1)]
        prende(m,'perna_'+n); P(s*.17,0,.32,.14,cor,.17); prende(m,'pe_'+n); P(s*.18,-.03,.1,.17,cor2,.13)
        if cristal_: prende(m,'tronco'); m.brilho=.5; [m.tubo([(s*x,.06,1.18),(s*(x+.14*k),.14,1.18+h)],[.08,.004],cristal_,5) for x,k,h in((.14,.3,.5),(.3,1,.44),(.42,1.8,.3))]; prende(m,'mao_'+n); m.tubo([(s*.62,0,.5),(s*.82,.05,.75)],[.09,.004],cristal_,5); m.brilho=0
        if lamina: prende(m,'braco_'+n); [m.placa([(s*.55,.02,1.05-.1*i),(s*(.92-.05*i),.04,1.25-.16*i),(s*.6,.02,.94-.1*i)],lamina,.05) for i in range(3)]; prende(m,'mao_'+n); [m.placa([(s*.62,0,.5-.1*i),(s*.88,0,.66-.12*i),(s*.64,0,.4-.1*i)],lamina,.05) for i in range(2)]
    if cristal_: prende(m,'cabeca'); m.brilho=.5; m.tubo([(0,-.06,1.32),(0,0,1.62)],[.07,.004],cristal_,5); m.brilho=0
    if lava: prende(m,'tronco'); m.brilho=1; m.tubo([(0,-.39,1.0),(0,-.41,.72)],.03,lava,4); m.tubo([(-.14,-.38,.88),(.14,-.38,.88)],.03,lava,4); [m.tubo([(0,-.41,.88),(sx*.2,-.36,1.04)],[.02,.012],lava,4) for sx in(-1,1)]; m.brilho=0
    if musgo: prende(m,'tronco'); [m.bola(x,y,z,.13,musgo,rz=.05,jit=.4) for x,y,z in((-.3,.0,1.31),(.28,.05,1.32),(.1,.1,1.22))]
    prende(m,None)
def ent(m,cor,olho_,galhos=1,folha=None,copa_=None):
    m.mole=False; m.mat='casca'; c2=esc(cor,.75); prende(m,'quadril'); m.torno(0,0,.38,[(.27,0),(.25,.16)],8,cor); prende(m,'tronco'); m.torno(0,0,.5,[(.25,0),(.3,.2),(.32,.42),(.24,.6)],9,cor); [m.tubo([(math.cos(a)*.27,math.sin(a)*.24,.5),(math.cos(a+.2)*.31,math.sin(a+.2)*.28,.8),(math.cos(a)*.27,math.sin(a)*.25,1.08)],.03,c2,4) for a in[.9*i for i in range(7)]]
    prende(m,'cabeca'); m.torno(0,0,1.02,[(.24,0),(.25,.16),(.17,.34)],9,cor); m.brilho=1; [m.placa([(s*.05,-.25,1.17),(s*.16,-.22,1.22),(s*.13,-.24,1.13)],olho_,.04) for s in(-1,1)]; m.brilho=0; m.placa([(-.12,-.26,1.07),(.12,-.26,1.07),(.07,-.27,1.02),(0,-.27,1.05),(-.07,-.27,1.02)],'#1c100c',.03)
    G=[]
    for i in range(3 if galhos==1 else 6): a=6.28*i/(3 if galhos==1 else 6)+.4; G.append(galho(m,(math.cos(a)*.1,math.sin(a)*.1,1.28),a,1.15,.5 if galhos==1 else .78,.07,cor,1 if galhos>1 else 0,.35)); m.osso='cabeca'
    if folha: [m.folha((g.x,g.y,g.z-.05),a,.22,.12,folha,.8,.6,2,.3) for g in G for a in(0,1.6,3.1,4.7)]
    prende(m,'tronco'); [m.placa([(math.cos(q)*.30-math.sin(q)*w,math.sin(q)*.28+math.cos(q)*w,z),(math.cos(q)*.30+math.sin(q)*w,math.sin(q)*.28-math.cos(q)*w,z),(math.cos(q)*.33+math.sin(q)*w*.7,math.sin(q)*.31-math.cos(q)*w*.7,z+.24),(math.cos(q)*.36,math.sin(q)*.34,z+.33),(math.cos(q)*.33-math.sin(q)*w*.7,math.sin(q)*.31+math.cos(q)*w*.7,z+.22)],esc(cor,R(m,.8,1.25)),.03) for i in range(16) for q,z,w in[(i*2.4,.52+.028*i,.075)]]; m.mat='folha'
    [AS.pena(m,(s*x,y,1.08),(s*R(m,.2,1),R(m,-.6,.6),-.35),.17,.11,esc(folha or '#7f9a3a',R(m,.8,1.2)),(0,0,1)) for s in(-1,1) for x,y in((.18,0),(.26,.08),(.24,-.1),(.32,.0),(.12,.16),(.30,.14),(.2,-.18))]; m.mat='casca'; prende(m,'cabeca'); [m.tubo([(s*.03,-.27,1.235),(s*.12,-.27,1.27),(s*.22,-.2,1.33)],[.03,.04,.01],c2,6) for s in(-1,1)]; m.tubo([(0,-.25,1.2),(0,-.33,1.13),(0,-.30,1.09)],[.03,.045,.02],c2,7)
    if copa_: [copa(m,(g.x*1.05,g.y,g.z),.36,.26,copa_,esc(copa_,1.3),4) for g in G]; [m.tubo([(g.x*1.1,g.y,g.z-.1),(g.x*1.15,g.y,g.z-.6)],[.03,.004],'#4a9a4a',4) for g in G[::2]]
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'braco_'+n); m.tubo([(s*.3,0,.98),(s*.47,0,.94),(s*.52,0,.66)],[.12,.1,.085],cor,7); m.tubo([(s*.44,.02,1.0),(s*.62,.05,1.18)],[.05,.004],c2,4); prende(m,'mao_'+n); m.tubo([(s*.51,0,.68),(s*.54,-.03,.42),(s*.55,-.05,.34)],[.085,.09,.1],cor,7); [m.tubo([(s*.55+x,-.06,.34),(s*.55+x*1.8,-.13,.2),(s*.55+x*1.5,-.12,.1)],[.036,.028,.003],c2,4) for x in(-.07,0,.07)]
        prende(m,'perna_'+n); m.tubo([(s*.16,0,.44),(s*.19,0,.2)],[.13,.12],cor,7); prende(m,'pe_'+n); m.tubo([(s*.19,0,.24),(s*.19,-.02,.06)],[.12,.14],cor,7); [m.tubo([(s*.19,0,.07),(s*.19+math.cos(a)*.24,math.sin(a)*.26-.03,.02)],[.06,.006],c2,4) for a in(3.6,4.4,5.2,5.9,1.4)]
    prende(m,None)
def cogumelo_m(m,chap,pinta=None,olho_='#33405a',filhos=0):
    c='#d8c6a4'; e=esc(c,.72); m.mole=True; prende(m,'quadril'); m.bola(0,0,.22,.24,c,ry=.22,rz=.12,sub=2); prende(m,'tronco'); m.tubo([(0,0,.20),(0,.01,.36),(0,0,.56)],[.235,.215,.19],c,12); prende(m,'cabeca'); m.bola(0,0,.62,.235,c,ry=.22,rz=.17,sub=2); [m.tubo([(s*.02,-.235,.655),(s*.09,-.245,.685),(s*.17,-.19,.72)],[.024,.032,.016],e,8) for s in(-1,1)]; m.bola(0,-.225,.58,.035,c,rz=.03,sub=2)
    m.mole=False; m.mat='liso'
    for s in(-1,1): m.bola(s*.092,-.205,.635,.044,'#140e10',ry=.03,rz=.034,sub=2); m.brilho=.8; m.bola(s*.092,-.226,.632,.026,olho_ if max(C(olho_))>150 else '#ffd24a',ry=.014,rz=.018,sub=1); m.brilho=0
    m.bola(0,-.205,.515,.085,'#2a1210',ry=.03,rz=.028,sub=2); [m.tubo([(x,-.232+abs(x)*.25,.50),(x,-.240+abs(x)*.25,.535)],[.012,.001],'#f4ead2',5) for x in(-.055,-.02,.02,.055)]
    m.mat='pano'; [AS.pena(m,(math.cos(a)*.15,math.sin(a)*.14,.735),(math.cos(a),math.sin(a),.10),.31,.085,'#c8b48c' if i%2 else '#a08a66',(0,0,-1)) for i,a in enumerate([2*math.pi*i/22 for i in range(22)])]; m.torno(0,0,.50,[(.27,-.05),(.24,.02),(.20,.05)],13,esc(c,1.08))
    m.mat=None; m.mole=True; m.bola(0,.02,.86,.47,chap,ry=.45,rz=.17,sub=2,corte=-.25); m.bola(0,.05,1.00,.33,chap,ry=.32,rz=.20,sub=2); m.bola(.03,.09,1.16,.17,esc(chap,1.12),ry=.16,rz=.12,sub=2)
    for i in range(11): a=i*2.4; q=.44-.030*i; m.bola(math.cos(a)*q,.03+math.sin(a)*q*.95,.90+.030*i,.075-.003*i,pinta or esc(chap,1.35),rz=.035,sub=2)
    if filhos: [(m.tubo([(x*.8,0,z-.08),(x,0,z+.10)],[.045,.035],c,8),m.bola(x,0,z+.14,.13,chap,rz=.07,sub=2)) for x,z in((-.36,.60),(.38,.52))]
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'braco_'+n); m.tubo([(s*.18,0,.44),(s*.25,0,.40),(s*.275,0,.24)],[.075,.07,.055],c,9); prende(m,'mao_'+n); m.tubo([(s*.27,0,.26),(s*.28,-.01,.10)],[.055,.080],c,9); m.mole=False; [m.tubo([(s*.28+x,-.04,.10),(s*.28+x*1.5,-.10,.05),(s*.28+x*1.4,-.13,-.02)],[.028,.022,.001],e,6) for x in(-.05,0,.05)]; m.mole=True
        prende(m,'perna_'+n); m.tubo([(s*.11,0,.22),(s*.12,0,.08)],[.095,.085],c,9); prende(m,'pe_'+n); m.bola(s*.12,-.03,.045,.095,e,ry=.13,rz=.05,sub=2); m.mole=False; [m.tubo([(s*.12+x*.5,-.10,.04),(s*.12+x,-.20,.01)],[.034,.002],e,6) for x in(-.08,0,.08)]; m.mole=True
    m.mole=None; prende(m,None)
# --- montarias sem patas
def vassoura(m):   # vassoura voadora: cabo torto de galho, palha amarrada em feixe, selinha e faíscas
    prende(m,'corpo'); m.mat='madeira'; m.tubo([(0,-1.10,.70),(.02,-.85,.63),(-.02,-.5,.57),(0,-.1,.55),(0,.5,.55)],[.022,.036,.040,.045,.052],MAD,9); m.tubo([(.01,-.72,.60),(.10,-.80,.68),(.13,-.90,.70)],[.018,.014,.004],esc(MAD,1.1),6)
    m.mat='palha'
    for i in range(54):
        a=2.39996*i; k=math.sqrt((i+.5)/54); dx,dz=math.cos(a)*k,math.sin(a)*k; L=1.32-.16*k*k+.10*math.sin(i*5.1); c=mix('#a8742c','#f0cc70',.25+.75*max(0,dz*.5+.5)*(.7+.3*math.sin(i*3.7)))
        m.tubo([(dx*.045,.42,.55+dz*.045),(dx*.13,.62,.55+dz*.13),(dx*.21,.86,.55+dz*.20),(dx*.15,L,.53+dz*.14)],[.020,.030,.034,.006],c,5)
    m.mat='pano'
    for y,r in((.50,.105),(.60,.142)):
        for q in range(12): a,b=.5236*q,.5236*(q+1); m.tubo([(math.cos(a)*r,y,.55+math.sin(a)*r),(math.cos(b)*r,y,.55+math.sin(b)*r)],.022,'#8a3a94',5,False)
    m.mat='couro'; m.bola(0,-.06,.595,.15,'#8a3a94',ry=.22,rz=.045,sub=2); m.bola(0,-.06,.60,.165,'#e0b448',ry=.235,rz=.030,sub=2); m.mat='liso'
    prende(m,'gira'); m.brilho=1; [m.bola(.3*math.cos(a),.95+.1*math.sin(a),.55+.22*math.sin(a),.022+.012*(i%2),'#f8e06a',sub=1) for i,a in enumerate([.785*i for i in range(8)])]; m.brilho=0; prende(m,None)
def nuvem_mont(m): prende(m,'corpo'); m.brilho=.12; [m.bola(x,y,.3+z,r,'#f4f8ff',rz=r*.55,sub=2,jit=.1,cima='#ffffff') for x,y,z,r in((0,0,0,.46),(-.36,.1,-.03,.32),(.36,.06,-.02,.33),(-.18,-.4,0,.32),(.2,-.38,.0,.3),(0,.45,.0,.34),(.05,.8,-.03,.22),(-.05,1.05,-.05,.13))]; m.brilho=0; prende(m,None)
# --- veículos
def cavalo_puxa(m,y,cor,boi):   # cavalo ou boi de tração, esculpido, com arreio, coleira e viseira
    e=esc(cor,.74); cr='#5a3424'; b=.17 if not boi else .20; crn='#2c1c1c'; m.mole=True; prende(m,'corpo'); prende(m,'raiz')
    m.bola(0,y-.34,.86,.25 if not boi else .30,cor,ry=.30,rz=.27,sub=2); m.bola(0,y+.02,.84,.24 if not boi else .30,cor,ry=.40,rz=.24,sub=2); m.bola(0,y+.36,.88,.24 if not boi else .28,cor,ry=.27,rz=.25,sub=2); m.bola(0,y-.30,1.06,.12 if not boi else .20,cor,ry=.22,rz=.10 if not boi else .16,sub=2)
    for i,(sx,yy) in enumerate(((-1,-.33),(1,-.33),(-1,.33),(1,.33))):
        prende(m,f'pa{i}'); X,Y=sx*b,y+yy*1.1; t=.045 if yy>0 else 0; m.mole=True; m.tubo([(X,Y,.84),(X,Y+t*.5,.60),(X,Y+t,.42),(X,Y+t*.6,.22),(X,Y,.10)],[.125 if yy>0 else .105,.085,.058,.045,.055],cor if i%2 or boi else cor,9); m.mole=False; m.cil(X,Y-.01,0,.080,.12,'#33282a',10,r1=.058)
        if not boi: m.mole=False; m.mat='pano'; [AS.pena(m,(X+math.cos(a)*.045,Y+math.sin(a)*.045,.24),(math.cos(a)*.35,math.sin(a)*.35,-1),.19,.07,esc(crn,1.3),(math.cos(a),math.sin(a),0)) for a in[1.05*k for k in range(6)]]; m.mat=None
    prende(m,'cabeca'); m.mole=True; hz=1.36 if not boi else 1.10; hy=y-.74; m.tubo([(0,y-.40,.92),(0,y-.56,1.10 if not boi else 1.02),(0,y-.68,hz)],[.21,.15 if not boi else .19,.115 if not boi else .15],cor,10); W=.115 if not boi else .155
    m.bola(0,hy,hz+.02,W,cor,ry=.16,rz=.13,sub=2); m.tubo([(0,hy-.06,hz),(0,hy-.20,hz-.09),(0,hy-.33,hz-.16)],[W*.9,W*.70,W*.62],cor,10); m.bola(0,hy-.33,hz-.16,W*.70,esc(cor,.7) if not boi else '#c89080',ry=.07,rz=.075,sub=2); m.mole=False
    for s in(-1,1):
        m.bola(s*W*.80,hy-.09,hz+.035,.026,'#140e10',sub=1); m.bola(s*W*.30,hy-.385,hz-.15,.018,'#1a1012',sub=1)
        if boi: m.mat='liso'; m.tubo([(s*.09,hy+.02,hz+.12),(s*.27,hy,hz+.16),(s*.36,hy-.05,hz+.28),(s*.33,hy-.08,hz+.42)],[.050,.042,.026,.001],'#e8dcc0',8); m.mat=None; m.tubo([(s*.12,hy+.04,hz+.06),(s*.24,hy+.05,hz+.05),(s*.30,hy+.05,hz-.02)],[.035,.055,.002],e,6)
        else: m.tubo([(s*.05,hy+.04,hz+.11),(s*.075,hy+.03,hz+.19),(s*.07,hy+.02,hz+.27)],[.032,.034,.001],cor,6); m.mat='couro'; m.placa([(s*(W+.012),hy-.02,hz+.08),(s*(W+.03),hy-.13,hz+.08),(s*(W+.02),hy-.13,hz-.01),(s*(W+.008),hy-.02,hz)],cr,.014); m.mat=None
    if not boi: m.fios+=[((0,y-.42-.017*i,1.06+.022*i),((1 if i%3 else -1)*R(m,.4,.9),.5,-R(m,.3,.7)),R(m,.24,.32),.14,esc(crn,R(m,.85,1.3)),'cabeca') for i in range(18)]+[((R(m,-.02,.02),hy+.02,hz+.12),(R(m,-.3,.3),-1,-.4),.20,.08,crn,'cabeca') for i in range(4)]
    m.fios+=[((R(m,-.03,.03),y+.60,.98-.02*(i%5)),(R(m,-.2,.2),.35,-1),R(m,.4,.6),.13,esc(crn if not boi else e,R(m,.85,1.2)),'raiz') for i in range(12)]
    prende(m,'raiz'); F_=m.faixas.append; F_(dict(p0=(0,y-.10,.86),p1=(0,y-.02,.86),a0=-179.9,a1=179.9,cor=cr,esp=.016,mat=11)); F_(dict(p0=(0,y+.24,.86),p1=(0,y+.30,.86),a0=-120,a1=120,cor=cr,esp=.016,mat=11)); F_(dict(p0=(0,y-.44,.95),p1=(0,y-.50,1.03),a0=-179.9,a1=179.9,cor='#7a4a2c',barra='#c89a48',esp=.045,mat=11,nu=3))
    F_(dict(p0=(0,hy-.24,hz-.11),p1=(0,hy-.27,hz-.125),a0=-179.9,a1=179.9,cor=cr,esp=.009,mat=11,na=12,lim=.2)); m.mat='couro'; [m.tubo([(s*(b+.12),y-.45,.92),(s*(b+.13),y,.86),(s*(b+.15),y+.62,.80)],.018,cr,6) for s in(-1,1)]; m.mat=None; m.mole=False
def carroca_v(m,tipo,animal,boi=0):
    L,W={'leve':(1.7,1.2),'mercante':(2.0,1.3),'caravana':(2.4,1.4),'feno':(1.8,1.3),'carga':(2.2,1.4)}[tipo]; r=.42; cavalo_puxa(m,-L*.5-.9,animal,boi); prende(m,'corpo'); c='#a8703c' if tipo!='caravana' else '#8a5a34'
    m.caixa(0,0,.5,W*.9,L,.1,MAD); [m.caixa(s*W*.44,0,.58,.07,L,.36,c) for s in(-1,1)]; [m.caixa(0,s*L*.49,.58,W*.9,.07,.36,esc(c,.92)) for s in(-1,1)]; m.caixa(0,-L*.46,.8,W*.8,.32,.08,'#7a4a30')
    if tipo in('mercante','caravana'):
        co='#f0e6cc' if tipo=='mercante' else '#c8402c'; n=8
        for i in range(n): a,b=math.pi*i/n,math.pi*(i+1)/n; R0=W*.5; m.placa([(math.cos(a)*R0,-L*.36,.92+math.sin(a)*.8),(math.cos(a)*R0,L*.49,.92+math.sin(a)*.8),(math.cos(b)*R0,L*.49,.92+math.sin(b)*.8),(math.cos(b)*R0,-L*.36,.92+math.sin(b)*.8)],esc(co,.94+.06*(i%2)),.03,esc(co,.7))
        [m.tubo([(math.cos(math.pi*i/8)*W*.51,y,.92+math.sin(math.pi*i/8)*.82) for i in range(9)],.03,MAD,5) for y in(-L*.36,L*.07,L*.49)]; m.perfil([(math.cos(math.pi*i/8)*W*.47,.92+math.sin(math.pi*i/8)*.74) for i in range(9)],L*.42,L*.44,'#3a2a24'); [caixote(m,x,-.05,.6,.4,.4,.4) for x in(-.25,.25)]
    if tipo=='feno': [m.bola(x,y,1.0,.42,'#e8c04a',rz=.34,jit=.3,sub=2,cima='#f4d870') for x,y in((-.2,-.35),(.2,.1),(-.1,.5))]
    if tipo=='carga': [caixote(m,x,y,.6,.52,.52,.5) for x,y in((-.3,-.35),(.3,-.3),(-.28,.3),(.32,.35))]; caixote(m,0,0,1.1,.55,.55,.5); saco(m,.35,.0,1.1,.22)
    if tipo=='leve': caixote(m,-.2,.1,.6,.5,.5,.42); saco(m,.28,.35,.6,.2); saco(m,.3,-.1,.6,.18)
    for i,(sx,yy) in enumerate(((-1,-.3),(1,-.3),(-1,.3),(1,.3))):
        prende(m,f'roda{i}'); m.entra(sx*W*.55,yy*L,r,ry=90); m.torno(0,0,-.05,[(r-.09,0),(r,0),(r,.1),(r-.09,.1),(r-.09,0)],12,'#5a3a2a' if tipo!='feno' else '#6a7898'); m.cil(0,0,-.08,.08,.16,'#7a5a40',7); [(m.entra(0,0,0,rz=45*k),m.caixa(r*.5,0,-.03,r*.85,.06,.06,'#a87444'),m.sai()) for k in range(8)]; m.sai()
    prende(m,None)
def casco(m,L,W,H,cor,faixa_=None,conves='#a87850',conv=.55):
    n=11; prev=None
    for i in range(n):
        t=i/(n-1)*2-1; b=W/2*(1-abs(t)**(2.6 if t>0 else 2.2))**.7 if abs(t)<1 else .02; up=.42*H*abs(t)**2.6; y=t*L/2; Z=[(b*1.0,H+up),(b*.98,H*.72+up*.9),(b*.72,H*.25+up*.6),(.02,up*.5-.12)]
        an=[m.P((-x,y,z)) for x,z in Z]+[m.P((x,y,z)) for x,z in Z[::-1]]; cv=[m.P((-b*.93,y,H*conv+up*.6)),m.P((b*.93,y,H*conv+up*.6))]; bi=[m.P((-b*.93,y,H+up)),m.P((b*.93,y,H+up))]
        if prev:
            pa,pc,pb,pt=prev
            for k in range(7): m.F((pa[k],pa[k+1],an[k+1],an[k]),faixa_ if faixa_ and k in(0,6) else esc(cor,1-.09*min(k,6-k)))
            m.F((pc[0],pc[1],cv[1],cv[0]),esc(conves,.94+.1*(i%2))); m.F((cv[0],pc[0],pb[0],bi[0])[::-1],esc(cor,.8)); m.F((pc[1],cv[1],bi[1],pb[1])[::-1],esc(cor,.8)); m.F((pa[0],an[0],bi[0],pb[0]),esc(cor,1.25)); m.F((an[7],pa[7],pb[1],bi[1]),esc(cor,1.25))
        prev=(an,cv,bi,t)
def vela(m,y,z0,z1,w,cor,cor2=None):
    n=5; m.vento=.35; 
    for i in range(n):
        a,b=i/n,(i+1)/n; f=lambda t:-.42*math.sin(math.pi*t)*w*.3; wa,wb=w*(1-.18*a),w*(1-.18*b)
        for k in range(4): xa,xb=-.5+k/4,-.5+(k+1)/4; g=lambda x:1-4*x*x*.6; q=[(xa*wa,y+f(a)*g(xa),z0+(z1-z0)*a),(xb*wa,y+f(a)*g(xb),z0+(z1-z0)*a),(xb*wb,y+f(b)*g(xb),z0+(z1-z0)*b),(xa*wb,y+f(b)*g(xa),z0+(z1-z0)*b)]; c=cor2 if cor2 and k%2 else cor; v=[m.P(p) for p in q]; m.F(v,c); m.F(v[::-1],esc(c,.86))
    m.vento=0; m.tubo([(-w*.55,y+.05,z0-.04),(w*.55,y+.05,z0-.04)],.05,MAD,5); m.tubo([(-w*.46,y+.05,z1+.04),(w*.46,y+.05,z1+.04)],.05,MAD,5)
def barco_(m,tipo):
    prende(m,'corpo')
    if tipo in('bote','pesca'):
        L,W=(3.2,1.35) if tipo=='bote' else (3.4,1.45); casco(m,L,W,.55,'#8a5a30' if tipo=='bote' else '#a86848','#c89a5c',conv=.28); [m.caixa(0,y*L,.36,W*.86,.24,.07,'#c08a50') for y in(-.18,.05,.28)]
        for s in(-1,1): m.tubo([(s*W*.35,.1,.62),(s*W*.9,.25,.32)],.03,'#c89a62',5); m.placa([(s*W*.88,.14,.34),(s*W*.92,.38,.32),(s*W*1.22,.42,.18),(s*W*1.18,.2,.2)],'#c89a62',.03)
        if tipo=='pesca': caixote(m,0,1.0,.2,.6,.45,.35); peixe=[m.bola(R(m,-.2,.2),1.0+R(m,-.12,.12),.58,.08,'#5a88c8',ry=.14,rz=.05) for _ in range(5)]
        return prende(m,None)
    D={'exploracao':(6.4,2.0,1.0,'#8a5230','#6b3f24','#f0e4cc',None),'galeao':(7.6,2.5,1.25,'#a85a30','#8fb8d8','#f4ead4','#d8c8a8'),'mercante':(7.6,2.5,1.25,'#3a64b8','#e0c04a','#8ab0f0','#dfe8fa')}[tipo]; L,W,H,c,f,v1,v2=D
    casco(m,L,W,H,c,f); z=H*.55; m.tubo([(0,-L*.46,H*1.25),(0,-L*.66,H*1.75)],[.09,.05],MAD,6)
    for y,h,w in(((0,4.2,2.5),) if tipo=='exploracao' else ((-L*.17,4.2,2.6),(L*.12,4.9,3.0))): m.cil(0,y,z,.1,h,'#7a4a2c',7,r1=.06); vela(m,y-.14,z+1.2,z+h-.35,w,v1,v2); m.cil(0,y,z+h-.7,.24,.22,MAD,8); [m.tubo([(0,y,z+h-.2),(s*W*.48,y+.5,H+.05)],.014,'#c8b088',3) for s in(-1,1)]; m.vento=.8; m.placa([(0,y,z+h+.02),(0,y,z+h+.32),(0,y+.6,z+h+.17)],'#c83a34',.02); m.vento=0
    if tipo!='exploracao': m.caixa(0,L*.34,z,W*.62,L*.2,.95,esc(c,.85)); m.caixa(0,L*.34,z+.95,W*.7,L*.22,.1,'#b8845a'); [janela_p(m,x*W,L*.34+L*.1+.02,z+.35) for x in(-.18,.18)]; m.entra(0,L*.36,z+1.05); m.cil(0,-.3,0,.05,.5,MAD,5); m.entra(0,-.36,.62,rx=90); m.torno(0,0,-.03,[(.24,0),(.3,0),(.3,.06),(.24,.06),(.24,0)],10,'#a87444'); m.sai(); m.sai()
    [barril(m,s*W*.24,-L*.02+.3*s,z,.2,.5) for s in(-1,1)]; caixote(m,.2,-L*.27,z,.5,.5,.45); [saco(m,-.3,-L*.24+.35*i,z,.18) for i in(0,1)]
    m.cil(0,L*.47,H*1.35,.04,.5,MAD,5); m.brilho=1; m.bola(0,L*.47,H*1.35+.58,.1,'#ffe08a'); m.brilho=0; prende(m,None)
def janela_p(m,x,y,z): m.brilho=.6; m.caixa(x,y,z,.3,.05,.32,'#ffe08a'); m.brilho=0
# --- objetos vivos
def caldeirao(m): prende(m,'corpo'); [pedra(m,.34,.24,'#8a8078',None,1) if 0 else m.bola(math.cos(a)*.66,math.sin(a)*.6,.1,.19,esc('#8a7a6a',R(m,.85,1.1)),jit=.3) for a in[.57*i for i in range(11)]]; m.torno(0,0,.16,[(.3,0),(.5,.2),(.55,.45),(.44,.7),(.52,.78),(.52,.84)],12,'#3a3a44'); m.brilho=.25; m.cil(0,0,.9,.46,.04,'#7ac04a',12); [m.bola(x,y,.95,r,'#a8e070') for x,y,r in((.15,.1,.08),(-.2,-.05,.1),(.05,-.2,.06))]; m.brilho=0; fogo(m,0,0,.0,.34); prende(m,'a'); m.tubo([(.15,.05,.9),(.42,.15,1.7)],.035,MAD,5); prende(m,None)
def maquina(m): prende(m,'corpo'); m.caixa(0,.2,.5,1.7,.7,.08,'#6b4028'); [m.caixa(sx*.75,.2+sy*.28,0,.09,.09,.5,ESC) for sx in(-1,1) for sy in(-1,1)]; m.caixa(0,.25,.58,1.2,.55,.75,'#7a4a30'); m.caixa(0,-.04,.75,.7,.06,.3,'#33303a'); m.caixa(0,.2,1.33,1.3,.62,.08,OURO_); m.torno(-.3,.25,1.4,[(.08,0),(.22,.35),(.24,.35)],9,'#8a98b0'); m.cil(.42,.3,1.4,.07,.45,'#4a4a56',7); prende(m,'gira'); m.entra(.5,-.1,.95,rx=90) if 0 else m.entra(0,0,0); m.sai(); prende(m,'corpo'); m.entra(.45,-.08,.98,rx=90); m.torno(0,0,0,[(.17,0),(.17,.06)],8,'#a8b4c8'); m.sai(); caixote(m,-.55,-.0,.58,.3,.26,.24); prende(m,None)
def correio(m): prende(m,'corpo'); m.caixa(0,0,0,.36,.36,.07,ESC); m.caixa(0,0,.07,.11,.11,.8,MAD); m.caixa(0,0,.85,.62,.44,.3,'#2f5fc8'); m.entra(0,0,1.15,rx=90); m.cil(0,0,-.22,.31,.44,'#3a70e0',12); m.sai(); m.caixa(0,-.235,1.12,.34,.03,.06,'#14182c'); m.caixa(0,-.235,.93,.24,.03,.1,OURO_); prende(m,'a'); m.caixa(.34,0,1.0,.04,.05,.32,'#c83a2c'); m.caixa(.34,-.1,1.22,.05,.18,.12,'#e0483a'); prende(m,None)
def armadilha(m): prende(m,'corpo'); m.torno(0,0,0,[(.42,0),(.46,0),(.46,.05),(.42,.05),(.42,0)],16,'#6f82a8'); m.caixa(0,0,.01,.8,.09,.04,'#5a6888'); [m.cil(.43*math.cos(a),.43*math.sin(a),.04,.035,.14,'#a8b8d8',4,r1=0) for a in[.393*i for i in range(16)]]; prende(m,None)
def globo(m): prende(m,'corpo'); [m.tubo([(0,0,.08),(math.cos(a)*.42,math.sin(a)*.42,0)],[.05,.04],MAD,5) for a in(.5,2.6,4.7)]; m.cil(0,0,.05,.05,.3,MAD,6); m.torno(0,0,.66,[(.53,0),(.6,0),(.6,.06),(.53,.06),(.53,0)],18,MAD); [m.tubo([(math.cos(a)*.56,math.sin(a)*.56,.68),(math.cos(a)*.3,math.sin(a)*.3,.1)],.035,MAD,5) for a in(.8,2.36,3.93,5.5)]; prende(m,'gira'); m.bola(0,0,.7,.5,'#3f74d0',sub=3); [m.bola(.5*math.cos(a)*math.cos(b),.5*math.sin(a)*math.cos(b),.7+.5*math.sin(b),r,'#5a9a4a',jit=.5) if 0 else m.bola(.41*math.cos(a)*math.cos(b),.41*math.sin(a)*math.cos(b),.7+.41*math.sin(b),r,'#5a9a4a',jit=.4) for a,b,r in((0,.3,.13),(1.1,-.2,.14),(2.2,.5,.13),(3.1,-.1,.14),(4.2,.2,.13),(5.2,-.5,.13),(2,1.2,.14))]; prende(m,None)
def altar_(m): prende(m,'corpo'); m.caixa(0,0,0,1.9,.7,.7,'#9a4440'); m.caixa(0,0,.7,2.2,.85,.12,'#cfe0ff'); m.caixa(0,-.43,.42,2.15,.03,.32,'#a8c4f0'); livro(m,0,0,.82,'#2f4f9a',0,True,1.6); [(m.cil(s*.85,0,.82,.05,.22,'#f8f4e8',7),fogo(m,s*.85,0,1.04,.05)) for s in(-1,1)]; prende(m,None)
def flecha_(m): prende(m,'corpo'); [(m.tubo([(x,y,.1+.0*i),(x+.02,y,.85)],.018,'#c8a06a',4),m.cil(x,y,0,.03,.12,'#8fa9d6',4,r1=.001),m.placa([(x-.05,y,.85),(x+.05,y,.85),(x+.05,y,.7),(x,y,.62),(x-.05,y,.7)],'#e04838',.012)) for i,(x,y) in enumerate(((0,0),(.35,.2),(-.3,.25)))]; prende(m,None)
def bau_banco(m,c,c2,g,n):
    W,D,H=1.3,.85,.95; prende(m,'corpo'); m.caixa(0,0,0,W,D,H*.55,c); [m.caixa(x*W,0,-.0,.14,D+.05,H*.57,c2) for x in(-.44,.44)]; m.caixa(0,-D*.5,0,W,.05,.1,c2); m.caixa(0,-D*.5,H*.46,W,.06,.1,c2); prende(m,'a'); N=7
    for i in range(N): a,b=math.pi*i/N,math.pi*(i+1)/N; q=lambda t,e:(math.cos(t)*(D*.5+e),H*.56+math.sin(t)*(.36+e)); m.placa([(-W/2,*q(a,0)),(W/2,*q(a,0)),(W/2,*q(b,0)),(-W/2,*q(b,0))],esc(c,1.0+.1*(i%2)),.03); [m.placa([(x*W-.07,*q(a,.03)),(x*W+.07,*q(a,.03)),(x*W+.07,*q(b,.03)),(x*W-.07,*q(b,.03))],c2,.03) for x in(-.44,.44,0)]
    [m.placa([(s*W*.495,*q(math.pi*i/N,0)) for i in range(N+1)],esc(c,.85),.03) for s in(-1,1)]; m.caixa(0,-D*.55,H*.36,.3,.08,.34,c2); 
    if g: m.brilho=.6; m.entra(0,-D*.62,H*.55); m.bola(0,0,0,.1,g,ry=.05,sub=0,rz=.13); m.sai(); m.brilho=0
    else: m.caixa(0,-D*.6,H*.44,.08,.05,.12,'#24202a')
    prende(m,None)
