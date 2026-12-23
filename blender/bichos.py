# BICHOS, MONSTROS DE FORMA PRÓPRIA, VEÍCULOS, BARCOS E OBJETOS VIVOS (mesmas peças, mesmo estilo)
from gente import *
from predios import bote
def quad(m,L=1,a=.55,b=.15,larg=.24,alt=.3,pesc=None,cab=None,pescgr=.12,cabt=(.15,.24,.15),cor='#888888',cor2=None,cabc=None,barriga=None,mancha=None,la=None,crina=None,juba=None,jubao=None,estrela=None,casco='#33282a',cascoalto=None,meia=None,orelha='lado',chifre=None,corchifre='#d8c8a8',focinho=None,tromba=None,presa=0,dente=0,rabo='toco',ubere=0,pintas=None,listra=None,barbicha=None,sela=0,luz=0,olho_='#181218',brilha=0,asas=None,penas=None,asa=1.0,espinha=None,bico=None,rabo_=None):
    pc=pesc or (-.42*L,a+.12); cb=cab or (-.6*L,a+.35); rb=rabo_ or (.5*L,a+.1); cabc=cabc or cor; W,H,C=cabt; m.brilho=luz; z=a+alt*.12
    prende(m,'corpo'); c2=cor2 or cor
    m.tubo([(0,-.52*L,z+.02),(0,-.42*L,z+.02),(0,-.1*L,z),(0,.25*L,z),(0,.45*L,z+.02),(0,.54*L,z+.02)],[larg*.45,larg*.86,larg*.95,larg*.98,larg*.85,larg*.4],cor,9)
    if alt>larg*1.1: m.bola(0,-.25*L,z+.03,larg*.95,cor,ry=.3*L,rz=alt*.72,sub=2); m.bola(0,.25*L,z+.02,larg*.95,c2,ry=.28*L,rz=alt*.68,sub=2)
    if barriga: m.bola(0,0,z-larg*.35,larg*.78,barriga,ry=.42*L,rz=larg*.72,sub=2)
    if la: [m.bola(R(m,-.6,.6)*larg,y*L,z+R(m,-.1,.7)*larg,larg*.62,esc(la,R(m,.94,1.06)),jit=.2) for y in(-.4,-.25,-.1,.05,.2,.35,.45) for _ in(0,1,2)]
    if mancha: [m.bola(s*larg*.72,y*L,z+dz,larg*.5,mancha,ry=.17*L,rz=larg*.55,sub=1) for s,y,dz in((1,-.2,.08),(-1,.12,.1),(1,.3,.05),(-1,-.36,.03))]
    if pintas: [m.bola(s*larg*.93,y*L,z+dz,.022,pintas,sub=0) for s in(-1,1) for y,dz in((-.3,.1),(-.12,.14),(.04,.08),(.2,.14),(.34,.08))]
    if listra: [m.torno(0,y*L,z,[(0,0)],3,listra) if 0 else m.caixa(0,y*L,z+larg*.72,larg*1.2,.04,larg*.24,listra) for y in(-.2,0,.2)]
    if ubere: m.bola(0,.28*L,a-.1,.11,'#f0b0b0',rz=.08)
    if espinha: [m.placa([(0,y*L-.07,z+larg*.85),(0,y*L+.09,z+larg*.85),(0,y*L+.1,z+larg*.85+.16)],espinha,.03) for y in(-.38,-.2,0,.2,.38)]
    if sela: zz=z+max(larg*.95,alt*.68); m.caixa(0,-.02*L,zz-.05,larg*1.7,.42,.06,'#a83a34',tx=.9); m.caixa(0,-.02*L,zz,larg*.9,.34,.06,'#5a3424'); m.caixa(0,.15*L,zz+.02,larg*.8,.07,.13,'#5a3424'); m.cil(0,-.2*L,zz+.02,.03,.1,OURO_,6); m.entra(0,-.02*L,z,rx=90,e=(1,1,1)); m.torno(0,0,-.03,[(larg*1.0,0),(larg*1.0,.06)],10,'#5a3424'); m.sai()
    for n,sx,y in(('fd',-1,-.33),('fe',1,-.33),('td',-1,.33),('te',1,.33)):
        g=larg*.3 if a>.45 else larg*.33; pr=meia or cor; prende(m,'p_'+n); m.cil(sx*b,y*L,a*.48,g*.8,a*.62,cor,7,r1=g*1.3)
        prende(m,'c_'+n); m.cil(sx*b,y*L,a*.1,g*.62,a*.42,cascoalto or pr,7,r1=g*.8); m.cil(sx*b,y*L-.01,0,g*.9,a*.13+.02,casco if not (meia or orelha in('pe','gato','caida','coelho','rato','nada')) or crina else (meia or esc(cor,.8)),7,r1=g*.72)
        if orelha in('nada',) or bico: [m.cil(sx*b+q,y*L-g,.02,.02,.05,'#f0e8d8',4,r1=0) for q in(-.05,0,.05)]
    prende(m,'pescoco'); yb=(0,-.4*L,z+.04); m.tubo([yb,(0,(yb[1]+cb[0])/2-.02,(yb[2]+cb[1])/2),(0,cb[0]+.02,cb[1])],[pescgr*1.35,pescgr*1.08,pescgr*.9],cabc if bico else cor,8)
    if crina: [m.tubo([(0,pc[0]+(cb[0]-pc[0])*t+pescgr*.7,pc[1]+(cb[1]-pc[1])*t+.12),(0.05*(i%2-.5),pc[0]+(cb[0]-pc[0])*t+pescgr*1.7,pc[1]+(cb[1]-pc[1])*t-.02)],[.07,.01],crina,4) for i,t in enumerate((0,.2,.4,.6,.8,1.0,1.12))]
    if juba: [m.bola(math.cos(q)*pescgr*1.05,pc[0]+.02,pc[1]+math.sin(q)*pescgr*1.1,pescgr*.62,esc(juba,R(m,.92,1.08)),jit=.3) for q in[.2+.55*i for i in range(6)]]; m.bola(0,-.2*L,z+larg*.75,larg*.5,juba,ry=.28*L,rz=larg*.42,jit=.3)
    if jubao: [m.bola(math.cos(q)*.21,cb[0]+.09,cb[1]+math.sin(q)*.22,.13,esc(jubao,R(m,.9,1.12)),jit=.3) for q in[.62*i for i in range(10)]]
    if barbicha: prende(m,'mandibula'); m.tubo([(0,cb[0]-H*.6,cb[1]-C*.8),(0,cb[0]-H*.6,cb[1]-C*1.9)],[.04,.004],barbicha,4)
    # cabeça
    prende(m,'cabeca'); y,zc=cb; m.bola(0,y-H*.2,zc+.02,W,cabc,ry=H*.72,rz=C,sub=2)
    fc=focinho or tromba or cabc
    if bico: m.tubo([(0,y-H*.7,zc+.02),(0,y-H*1.25,zc-.0),(0,y-H*1.4,zc-.1)],[W*.55,W*.38,.004],bico,6)
    elif tromba: m.entra(0,y-H*.75,zc-C*.18,rx=90); m.cil(0,0,0,W*.62,H*.42,cabc,9,r1=W*.48,topo=tromba); m.sai(); [m.bola(s*W*.18,y-H*1.18,zc-C*.18,.02,esc(tromba,.5),sub=0) for s in(-1,1)]
    else: m.caixa(0,y-H*.92,zc-C*.62,W*1.15,H*.75,C*.95,fc,tx=.84,ty=.8); m.caixa(0,y-H*1.27,zc+C*.02,W*.55,.05,C*.3,'#2a1c20' if not brilha else esc(fc,.5)); prende(m,'mandibula'); m.caixa(0,y-H*.88,zc-C*.9,W*.95,H*.66,C*.3,esc(fc,.85)); prende(m,'cabeca')
    if estrela: m.caixa(0,y-H*.62,zc+C*.28,W*.55,H*.9,C*.5,estrela,tx=.7)
    for s in(-1,1):
        ex,ey,ez=s*W*.72,y-H*.52,zc+C*.3
        if brilha: m.brilho=1; m.bola(ex,ey,ez,W*.24,olho_,sub=0); m.brilho=luz
        else: m.bola(ex,ey,ez,W*.22,olho_,sub=1); m.bola(ex+s*.01,ey-W*.17,ez+W*.09,W*.08,'#ffffff',sub=0)
        if presa: m.tubo([(s*W*.5,y-H*.95,zc-C*.5),(s*W*.72,y-H*1.1,zc-C*.3),(s*W*.66,y-H*1.12,zc+C*.15)],[.028,.024,.003],'#f4ecd8',5)
        if dente: m.cil(s*W*.2,y-H*1.24,zc-C*1.0,.022,.13,'#f0dca0',4)
        o=s*W; er=W*1.0
        if orelha=='lado': m.placa([(o*.8,y+.0,zc+C*.55),(o*1.9,y+.03,zc+C*.62),(o*1.75,y+.02,zc+C*.15),(o*.9,y,zc+C*.2)],cabc,.035)
        elif orelha=='caida': m.placa([(o*.55,y,zc+C*.95),(o*1.15,y+.02,zc+C*.8),(o*1.3,y-.02,zc-C*.35),(o*.95,y-.04,zc-C*.2)],esc(cabc,.78),.04)
        elif orelha in('pe','gato'): k=1.0 if orelha=='pe' else .8; m.tubo([(o*.55,y+.02,zc+C*.75),(o*.72,y+.02,zc+C*(.95+1.0*k))],[W*.36,.004],cabc,4); m.tubo([(o*.55,y-.01,zc+C*.78),(o*.7,y-.0,zc+C*(.95+.75*k))],[W*.24,.004],'#e8b0a8' if not luz else esc(cabc,1.1),4)
        elif orelha=='longa': m.tubo([(o*.5,y+.03,zc+C*.7),(o*.85,y+.05,zc+C*1.7),(o*.95,y+.05,zc+C*2.5)],[W*.24,W*.34,.004],cabc,5)
        elif orelha=='coelho': m.tubo([(o*.4,y+.03,zc+C*.7),(o*.62,y+.07,zc+C*1.9),(o*.68,y+.09,zc+C*3.0)],[W*.22,W*.34,.01],cabc,5); m.tubo([(o*.4,y+.0,zc+C*.8),(o*.6,y+.035,zc+C*1.8),(o*.65,y+.06,zc+C*2.6)],[W*.1,W*.2,.006],'#f0b0b0',4)
        elif orelha=='rato': m.entra(o*.85,y+.08,zc+C*.9,rx=78); m.cil(0,0,0,W*.62,.03,cabc,9); m.cil(0,0,.03,W*.42,.015,'#c87a80',9); m.sai()
        if chifre in('curto','toco','touro','bufalo','demo','cabra','galhada'):
            P={'curto':[(.45,.85),(.85,1.2),(.9,1.75)],'toco':[(.45,.85),(.5,1.35)],'touro':[(.5,.8),(1.5,1.1),(1.6,2.1)],'bufalo':[(.3,.85),(1.6,1.15),(2.5,.8),(2.3,2.0)],'demo':[(.45,.8),(.8,1.7),(.6,2.6)],'cabra':[(.35,.9),(.5,1.8),(.85,2.5)],'galhada':[(.35,.9),(.9,2.0),(1.1,3.2)]}[chifre]; r0={'bufalo':.075,'touro':.055,'demo':.05,'galhada':.03}.get(chifre,.038)
            Q=[(s*W*px,y+.05+(.13*i if chifre in('demo','cabra') else .02*i),zc+C*pz) for i,(px,pz) in enumerate(P)]; m.tubo(Q,[r0*(1-.25*i) for i in range(len(Q)-1)]+[.004],corchifre,6)
            if chifre=='galhada': [m.tubo([Q[1],(s*W*(1.5+.5*k),y-.05-.08*k,zc+C*(2.5+.4*k))],[.022,.003],corchifre,4) for k in(0,1)]; m.tubo([Q[0],(s*W*.8,y-.18,zc+C*1.8)],[.022,.003],corchifre,4)
    # rabo
    prende(m,'rabo'); r=(0,rb[0],rb[1]); r2=(0,rb[0]+.25*L,rb[1]-.1)
    if rabo=='toco': m.bola(0,rb[0]+.05,rb[1],.07,barriga or cor,rz=.08)
    elif rabo=='pompom': m.bola(0,rb[0]+.02,rb[1],.085,'#fbf8f4',jit=.2)
    elif rabo=='porco': m.tubo([(0,rb[0],rb[1]),(.05,rb[0]+.08,rb[1]+.04),(-.03,rb[0]+.13,rb[1]),(.03,rb[0]+.17,rb[1]+.07)],[.03,.026,.022,.008],cor,5)
    elif rabo=='cavalo': m.tubo([r,(0,rb[0]+.12*L,rb[1]-.02),r2],[.05,.07,.085],crina or cor,6); prende(m,'rabo2'); m.tubo([r2,(0,rb[0]+.3*L,rb[1]-.36),(0,rb[0]+.26*L,rb[1]-.58)],[.085,.075,.005],crina or cor,6)
    elif rabo=='tufo': m.tubo([r,(0,rb[0]+.14*L,rb[1]-.04),r2],[.035,.03,.028],cor,5); prende(m,'rabo2'); m.tubo([r2,(0,rb[0]+.3*L,rb[1]-.3)],[.028,.022],cor,5); m.bola(0,rb[0]+.31*L,rb[1]-.36,.06,jubao or crina or esc(cor,.6),rz=.11,jit=.2)
    elif rabo=='rato': m.tubo([r,(0,rb[0]+.14*L,rb[1]-.06),r2],[.05,.04,.034],'#c87a80',6); prende(m,'rabo2'); m.tubo([r2,(0,rb[0]+.55*L,rb[1]-.12),(0,rb[0]+.8*L,rb[1]+.08)],[.034,.024,.004],'#c87a80',5)
    elif rabo=='dragao': m.tubo([r,(0,rb[0]+.14*L,rb[1]-.07),r2],[larg*.6,larg*.48,larg*.4],cor,7); prende(m,'rabo2'); m.tubo([r2,(0,rb[0]+.55*L,rb[1]-.22),(0,rb[0]+.9*L,rb[1]-.12)],[larg*.4,larg*.24,.03],cor,7); m.placa([(0,rb[0]+.8*L,rb[1]-.15),(.13,rb[0]+.95*L,rb[1]-.12),(0,rb[0]+1.15*L,rb[1]-.05),(-.13,rb[0]+.95*L,rb[1]-.12)],espinha or cor,.03)
    else: # cão, raposa, gato
        g={'raposa':1.5,'cao':.8,'gato':.55}.get(rabo,1); m.tubo([r,(0,rb[0]+.12*L,rb[1]+.03),(0,rb[0]+.25*L,rb[1]+.06)],[.04*g,.07*g,.085*g],cor,6); prende(m,'rabo2'); m.tubo([(0,rb[0]+.25*L,rb[1]+.06),(0,rb[0]+.42*L,rb[1]+.17),(0,rb[0]+.55*L,rb[1]+.3)],[.085*g,.07*g,.004],barriga if rabo=='raposa' and barriga else cor,6)
    # asas grandes (montarias): duas partes
    if asas or penas:
        c,c2=(asas,esc(asas,.7)) if asas else penas; A=1.45; az=a+.2
        for s,n in((-1,'d'),(1,'e')):
            y0=-.1*L; p0=(s*b*.8,y0,az); p1=(s*(b+.8*asa),y0,a+.35); p2=(s*(b+1.75*asa),y0+.18,a+.35+.05)
            if asas:
                prende(m,'asa_'+n); m.tubo([p0,p1],[.06,.045],c2,6); m.placa([p0,p1,(p1[0]*.95,y0+.72*A,a+.2),(s*(b+.3*asa),y0+.55*A,az-.04),(s*b,y0+.45*A,az-.05)],c,.014)
                m.tubo([p1,(p1[0],y0-.14,p1[2]+.06)],[.04,.003],'#f0e4cc',4)
                prende(m,'ponta_'+n); m.tubo([p1,p2],[.04,.008],c2,6); m.placa([p1,p2,(s*(b+1.45*asa),y0+.5*A,a+.25),(s*(b+1.2*asa),y0+.62*A,a+.22),(p1[0]*.95,y0+.72*A,a+.2)],c,.014); [m.tubo([p1,q],[.025,.006],c2,4) for q in((s*(b+1.45*asa),y0+.5*A,a+.25),(p1[0]*.95,y0+.72*A,a+.2))]
            else:
                prende(m,'asa_'+n); m.tubo([p0,p1],[.075,.06],c,6); [m.placa([(p0[0]+(p1[0]-p0[0])*t,y0-.03,az+.15*t+.02),(p0[0]+(p1[0]-p0[0])*(t+.24),y0-.03,az+.15*t+.02),(p0[0]+(p1[0]-p0[0])*(t+.26),y0+.6*A*(.8+.2*t),az+.15*t-.05),(p0[0]+(p1[0]-p0[0])*(t+.04),y0+.55*A*(.8+.2*t),az+.15*t-.05)],c if i%2 else c2,.016) for i,t in enumerate((0,.19,.38,.57,.76))]
                prende(m,'ponta_'+n); m.tubo([p1,p2],[.06,.02],c,6); [m.placa([(p1[0]+(p2[0]-p1[0])*t,y0-.02+.18*t,p1[2]+.03),(p1[0]+(p2[0]-p1[0])*(t+.2),y0+.18*t,p1[2]+.03),(p1[0]+(p2[0]-p1[0])*(t+.34),y0+.62*A*(1-.35*t),p1[2]-.03),(p1[0]+(p2[0]-p1[0])*(t+.14),y0+.66*A*(1-.35*t),p1[2]-.04)],c2 if i%2 else c,.016) for i,t in enumerate((0,.17,.34,.51,.68,.82))]
    m.brilho=0; prende(m,None)
def ave(m,h=.3,w=.15,cor='#fff',cor2=None,barr=None,cabc=None,bico='#e8a03c',bicop=0,crista=None,calda=None,corcalda=None,pata=None,pescoco=0,luz=0,bravo=0,aberta=0):
    cor2=cor2 or cor; cabc=cabc or cor; pata=pata or bico; m.brilho=luz; prende(m,'corpo'); m.bola(0,0,h+w*.3,w,cor,ry=w*1.3,rz=w*1.02,sub=2,cima=cor2 if not barr else cor); m.bola(0,-w*.45,h+w*.15,w*.72,barr or mix(cor,'#ffffff',.2),ry=w*.75,rz=w*.75)
    hz=h+w*1.5+pescoco; hy=-w*.95; prende(m,'cabeca'); m.tubo([(0,-w*.6,h+w*.5),(0,hy*.95,h+w*.95+pescoco*.5),(0,hy,hz)],[w*.62,w*.42,w*.42],cabc,7); m.bola(0,hy,hz,w*.52,cabc,sub=2)
    if bicop: m.caixa(0,hy-w*.7,hz-w*.18,w*.5,w*.6,w*.16,bico,tx=.8)
    else: m.tubo([(0,hy-w*.4,hz-w*.02),(0,hy-w*.95,hz-w*.12)],[w*.2,.002],bico,5)
    [m.bola(s*w*.38,hy-w*.3,hz+w*.12,w*.12,'#181218',sub=0) for s in(-1,1)]
    if bravo: [(m.entra(s*w*.3,hy-w*.42,hz+w*.26,ry=s*22),m.caixa(0,0,0,w*.32,w*.1,w*.07,'#4a88d8'),m.sai()) for s in(-1,1)]
    if crista: [m.bola(0,hy+w*(.18-.24*i),hz+w*(.55+.1*(i==1)),w*.15,crista,rz=w*.22,sub=0) for i in(0,1,2)]; m.bola(0,hy-w*.42,hz-w*.42,w*.12,crista,rz=w*.2,sub=0)
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'asa_'+n); z=h+w*.55
        if aberta:
            A=aberta*w; [m.placa([(s*(w*.7+A*t),-w*.35,z+w*.1),(s*(w*.7+A*(t+.22)),-w*.35+w*.1*t,z+w*.1),(s*(w*.7+A*(t+.3)),w*(1.5-.5*t),z-w*.05),(s*(w*.7+A*(t+.1)),w*(1.6-.5*t),z-w*.05)],(cor2 if i%2 else (barr or cor)),w*.09) for i,t in enumerate((0,.16,.32,.48,.64,.78))]; m.tubo([(s*w*.6,-w*.3,z+w*.1),(s*(w*.7+A*.55),-w*.42,z+w*.14),(s*(w*.7+A),-w*.2,z+w*.12)],[w*.2,w*.16,w*.05],cor,6)
        else: m.placa([(s*w*.9,-w*.5,z+w*.1),(s*w*.98,w*.5,z),(s*w*.85,w*1.5,z-w*.5),(s*w*1.0,w*.4,z-w*1.0),(s*w*1.05,-w*.4,z-w*.75)],cor2,w*.14); m.placa([(s*w*1.02,w*.2,z-w*.2),(s*w*.95,w*1.7,z-w*.7),(s*w*1.05,w*.4,z-w*.95)],esc(cor2,.82),w*.1)
        prende(m,'perna_'+n); m.cil(s*w*.4,0,.02,w*.09,h*.8,pata,5); [m.tubo([(s*w*.4,0,.025),(s*w*.4+q*w*.35,-w*.6,.012)],[w*.09,w*.04],pata,4) for q in(-1,0,1)]
        if bicop: m.placa([(s*w*.4-w*.38,-w*.62,.015),(s*w*.4+w*.38,-w*.62,.015),(s*w*.4,.02,.02)],pata,.012)
    prende(m,'rabo'); y=w*1.15; z=h+w*.45; c=corcalda or cor2
    if calda=='galinha': [m.placa([(0,y*.8,z-w*.2),(q*w*.3,y+w*.7,z+w*.75),(q*w*.12,y+w*.9,z+w*.2)],c,.02) for q in(-1,0,1)]
    elif calda=='galo': [m.tubo([(0,y*.8,z),(q*w*.15,y+w*.6,z+w*(1.1+.2*q)),(q*w*.3,y+w*1.3,z+w*.8),(q*w*.35,y+w*1.5,z-w*.1)],[w*.14,w*.16,w*.13,.002],mix(c,'#3f9a7a',(q+1)*.3),5) for q in(-1,0,1)]
    elif calda=='leque': [m.placa([(0,y*.7,z),(math.cos(q)*w*1.25,y+w*.25,z+math.sin(q)*w*1.4),(math.cos(q+.3)*w*1.25,y+w*.25,z+math.sin(q+.3)*w*1.4)],c if i%2 else esc(c,.75),.02) for i,q in enumerate([.15+.29*j for j in range(9)])]
    elif calda=='fenix': [m.tubo([(0,y*.8,z),(q*w*.4,y+w*1.4,z+w*.2),(q*w*.8,y+w*2.6,z-w*.3),(q*w*.9,y+w*3.3,z+w*.1)],[w*.16,w*.17,w*.14,.002],mix('#f04a1c','#ffd84a',(q+1)*.5),5) for q in(-1,-.5,0,.5,1)]
    else: m.placa([(-w*.35,y*.8,z),(w*.35,y*.8,z),(w*.2,y+w*.55,z+w*.12),(-w*.2,y+w*.55,z+w*.12)],c,w*.12)
    m.brilho=0; prende(m,None)
def gosma(m,cor,olho_='#223',h=.5,brilha=0,fogo_=None,rachas=None,chif=None,dentes=0,bolhas=None,osso_=0,pavio=0,orelhas_=None,raios=None,nuv=None,folhas=None,luz=.08,jit=.05):
    r=.36; m.brilho=luz; prende(m,'corpo'); m.bola(0,0,r*.86,r,cor,ry=r*.95,rz=r*.9,sub=2,corte=-.92,cima=mix(cor,'#ffffff',.35),jit=jit); m.brilho=.5; m.bola(-r*.42,-r*.55,r*1.4,r*.13,'#ffffff',ry=r*.08,rz=r*.09,sub=1); m.brilho=luz
    prende(m,'olhos'); y=-r*.86
    for s in(-1,1):
        x=s*r*.4
        if brilha: m.brilho=1; m.caixa(x,y-.02,r*.82,r*.3,.05,r*.24,olho_); m.brilho=luz
        else: m.bola(x,y+.02,r*.95,r*.2,'#f8f4ec',ry=r*.1,rz=r*.22,sub=1); m.bola(x,y-.015,r*.93,r*.13,olho_,ry=r*.08,rz=r*.15,sub=1); m.bola(x-.02,y-.045,r*1.02,r*.045,'#ffffff',sub=0)
    m.caixa(0,y-.015,r*.55,r*.3,.03,r*.06,esc(cor,.4)); 
    if dentes: [m.cil(s*r*.12,y-.03,r*.45,.02,.07,'#fff4dc',4,r1=0) for s in(-1,1)]
    prende(m,'corpo')
    if rachas: m.brilho=1; [m.tubo([(math.cos(a)*r*.93,math.sin(a)*r*.9,r*z),(math.cos(a+.25)*r*.9,math.sin(a+.25)*r*.87,r*(z+.4)),(math.cos(a+.1)*r*.7,math.sin(a+.1)*r*.66,r*(z+.75))],.018,rachas,4) for a,z in((0,.6),(1.2,.7),(2.4,.5),(3.4,.8),(5.6,.7))]; m.brilho=0
    if chif: [m.tubo([(s*r*.6,0,r*1.45),(s*r*1.05,0,r*1.7),(s*r*1.0,0,r*2.15)],[.08,.06,.004],chif,5) for s in(-1,1)]
    if orelhas_: [m.placa([(s*r*.8,0,r*1.1),(s*r*1.45,.03,r*1.4),(s*r*1.4,.05,r*.9)],orelhas_,.05) for s in(-1,1)]
    if osso_: osso(m,(-r*1.4,0,r*1.05),(r*1.4,.02,r*1.0),.045)
    if pavio: m.tubo([(0,0,r*1.7),(.05,0,r*2.0),(.12,0,r*2.1)],.025,'#c8a878',5); prende(m,'solto'); m.brilho=1; m.bola(.13,0,r*2.15,.05,'#ffd04a',jit=.4); m.brilho=0
    if raios: m.brilho=1; [m.tubo([(math.cos(a)*r*.9,0,r*.9+math.sin(a)*r*.8),(math.cos(a+.2)*r*1.25,0,r*.9+math.sin(a+.2)*r*1.1),(math.cos(a)*r*1.45,0,r*.9+math.sin(a)*r*1.35)],[.025,.02,.002],raios,4) for a in(.1,1.2,2.2,3.0,4.2)]; m.brilho=0
    if nuv: [m.bola(math.cos(a)*r*.75,math.sin(a)*r*.6+.05,r*(1.1+.3*math.sin(a*2)),r*.42,nuv,jit=.2) for a in(.2,1.1,2.0,2.9)]
    if folhas: [m.folha((s*r*.4,.05,r*1.5),(.5 if s>0 else 2.6),.34,.17,folhas,1.1,.5,2) for s in(-1,1)]; m.folha((r*.7,0,r*.8),.1,.24,.13,folhas,.6,.4,2)
    if fogo_: prende(m,'solto'); fogo(m,0,.05,r*1.5,r*.5,fogo_)
    prende(m,'solto'); 
    if bolhas: m.bola(r*.8,0,r*2.0,r*.17,bolhas); prende(m,'solto2'); m.bola(r*1.05,.02,r*2.35,r*.11,bolhas)
    m.brilho=0; prende(m,None)
def beholder(m,cor,iris,colho,espi=None,tent=None):
    h,r=1.15,.46; prende(m,'corpo'); m.bola(0,0,h,r,cor,sub=2,jit=.06,cima=esc(cor,1.15)); prende(m,'olho'); olho(m,0,-r*.72,h+.08,r*.42,'#140c14',(0,-1,0),iris); prende(m,'corpo')
    m.placa([(-.26,-r*.98,h-.17),(-.18,-r*.9,h-.31),(.18,-r*.9,h-.31),(.26,-r*.98,h-.17)],'#2a0c14',.06); [m.cil(-.2+.08*i,-r*1.02,h-.24,.032,.09,'#fff4dc',4,r1=0) for i in range(6)]; prende(m,'mandibula'); m.caixa(0,-r*.78,h-.4,.4,.16,.09,esc(cor,.85)); [m.cil(-.16+.08*i,-r*.98,h-.32,.03,.1,'#fff4dc',4,r1=0) for i in range(5)]
    for i in range(8):
        a=.785*i+.39; dx,dz=math.cos(a),math.sin(a)
        if i in(5,6): dz*=.8
        prende(m,f't{i}'); m.tubo([(dx*r*.85,.05,h+dz*r*.85),(dx*r*1.3,.02,h+dz*r*1.35),(dx*r*1.6,0,h+dz*r*1.6)],[.05,.04,.035],esc(cor,.85),5); prende(m,f'u{i}'); m.tubo([(dx*r*1.6,0,h+dz*r*1.6),(dx*r*1.85,-.05,h+dz*r*1.9)],[.035,.03],esc(cor,.85),5)
        if tent and i%2: m.tubo([(dx*r*1.85,-.05,h+dz*r*1.9),(dx*r*2.4,0,h+dz*r*2.15)],[.045,.004],tent,4)
        else: olho(m,dx*r*1.92,-.07,h+dz*r*1.98,.095,'#180c18',(dx*.4,-1,dz*.4),colho)
    if espi: prende(m,'corpo'); [m.tubo([(math.cos(a)*r*.85,.02,h+math.sin(a)*r*.85),(math.cos(a)*r*1.5,.02,h+math.sin(a)*r*1.5)],[.09,.004],espi,5) for a in(0.0,.785,1.57,2.36,3.14)]
    prende(m,None)
def fantasma(m,cor,cor2,olho_,luz=.15,capuz_=None,manto=None,coroa=None):
    h=1.0; m.brilho=luz; prende(m,'corpo'); m.bola(0,0,h+.12,.29,cor,ry=.27,rz=.31,sub=2); m.torno(0,.02,.5,[(.16,0,cor2),(.23,.2,cor),(.22,.42,cor),(.16,.52,cor)],9,cor); [m.tubo([(s*.2,0,.86),(s*.4,-.1,.8),(s*.5,-.2,.9)],[.07,.055,.02],cor,6) for s in(-1,1)]
    for i in range(8): a=.785*i; prende(m,f't{i}'); m.tubo([(math.cos(a)*.14,math.sin(a)*.11,.56),(math.cos(a)*.18,math.sin(a)*.14+.04,.36),(math.cos(a+.3)*.12,math.sin(a+.3)*.12+.14,.12+.05*(i%2))],[.08,.055,.003],mix(cor,cor2,.4+.4*(i%2)),4)
    m.brilho=1; prende(m,'olho'); [m.bola(s*.11,-.24,h+.13,.065,olho_,ry=.04,rz=.075) for s in(-1,1)]; m.brilho=0; m.caixa(0,-.27,h-.05,.09,.03,.05,esc(cor2,.35)); prende(m,'corpo')
    if capuz_: m.bola(0,.07,h+.16,.345,capuz_,ry=.3,rz=.34,sub=2); m.torno(0,.02,h-.2,[(.3,0),(.22,.12)],9,capuz_)
    if manto: m.torno(0,.03,.52,[(.36,0),(.28,.25),(.2,.4)],9,manto); [m.bola(s*.27,0,.88,.13,coroa or manto,rz=.09) for s in(-1,1)]
    if coroa: m.torno(0,.02,h+.3,[(.29,0),(.3,.08)],10,coroa); [m.cil(.29*math.cos(a),.02+.29*math.sin(a),h+.37,.05,.2,coroa,4,r1=0) for a in[-1.57+.9*i for i in range(7)]]
    prende(m,None)
def polvo(m,cor,olho_):
    h=1.2; prende(m,'corpo'); m.bola(0,.02,h+.1,.45,cor,ry=.42,rz=.46,sub=2,cima=esc(cor,1.25),jit=.04); [m.bola(x,y,h+.1+z,.05,esc(cor,1.35),sub=0) for x,y,z in((.2,-.1,.4),(-.15,-.2,.36),(.05,.1,.45),(.32,.05,.28),(-.3,.0,.3))]; prende(m,'olho')
    for s in(-1,1): m.bola(s*.17,-.34,h+.04,.13,olho_,ry=.09,rz=.17,sub=2); m.caixa(s*.17,-.44,h-.06,.045,.03,.2,'#181018'); m.entra(s*.17,-.4,h+.2,ry=s*18); m.caixa(0,0,0,.26,.08,.05,esc(cor,.7)); m.sai()
    for i in range(8): a=.785*i+.2; x,y=math.cos(a),math.sin(a); prende(m,f't{i}'); m.tubo([(x*.26,y*.24,.98),(x*.33,y*.31,.78),(x*.34,y*.32,.72)],[.13,.1,.095],cor,7); prende(m,f'u{i}'); m.tubo([(x*.34,y*.32,.72),(x*.42,y*.4,.45),(x*.6,y*.56,.22),(x*.72,y*.68,.34)],[.095,.07,.045,.006],esc(cor,.92),7); [m.bola(x*(.36+.08*k),y*(.34+.08*k),.62-.14*k,.03,'#d8b0f0',sub=0) for k in(0,1,2)]
    prende(m,None)
def nuvem(m):
    h=1.5; prende(m,'corpo'); [m.bola(x,y,h+z,r,c,sub=2,jit=.12,rz=r*.72) for x,y,z,r,c in((0,0,0,.42,'#6a7080'),(-.42,.03,-.04,.32,'#5a6070'),(.42,.02,-.03,.33,'#646a7a'),(-.2,.05,.18,.32,'#8a90a0'),(.22,.04,.16,.33,'#7f8698'),(-.7,.02,-.1,.2,'#5a6070'),(.7,.02,-.09,.21,'#5a6070'))]; m.brilho=1
    prende(m,'t0'); m.placa([(-.05,0,h-.2),(.16,0,h-.2),(.04,0,h-.52),(.2,0,h-.52),(-.14,0,h-1.1),(-.02,0,h-.64),(-.16,0,h-.64)],'#ffe04a',.07); prende(m,'t3'); m.placa([(-.5,0,h-.24),(-.4,0,h-.24),(-.46,0,h-.44),(-.38,0,h-.44),(-.55,0,h-.75)],'#fff08a',.04); m.brilho=0; prende(m,None)
def bolha(m): prende(m,'corpo'); m.brilho=.35; m.bola(0,0,.8,.45,'#8ad0f4',sub=3,cima='#d8f4ff'); m.brilho=.9; m.bola(-.17,-.36,1.0,.09,'#ffffff',ry=.05,rz=.07,sub=1); m.bola(-.27,-.33,.86,.04,'#ffffff',sub=1); m.brilho=0; prende(m,'t0'); m.bola(.5,0,1.15,.09,'#a8e0f8',sub=1); prende(m,'t3'); m.bola(-.52,.05,.5,.07,'#a8e0f8',sub=1); prende(m,None)
def sangue(m):
    prende(m,'corpo'); m.torno(0,0,0,[(.5,0),(.44,.1),(.3,.35),(.27,.6),(.18,.78)],11,'#a8244a'); m.bola(0,0,.76,.22,'#c02c54',sub=2); [m.tubo([(math.cos(a)*.35,math.sin(a)*.3,.12),(math.cos(a)*.6,math.sin(a)*.5,.06),(math.cos(a)*.75,math.sin(a)*.64,.02)],[.12,.08,.01],'#8a1c3c',5) for a in[.9*i for i in range(7)]]; prende(m,'olhos'); m.placa([(-.17,-.24,.74),(.17,-.24,.74),(.12,-.31,.42),(-.12,-.31,.42)],'#2a0814',.05); [m.cil(-.12+.06*i,-.29,.64,.026,.11,'#fff0e0',4,r1=0) for i in range(5)]; [m.cil(-.09+.06*i,-.33,.42,.024,.1,'#fff0e0',4,r1=0) for i in range(4)]; m.brilho=1; [m.bola(s*.08,-.19,.86,.035,'#ffd0d8',sub=0) for s in(-1,1)]; m.brilho=0; prende(m,None)
def planta_m(m,cor,cor2,folha_,boca,petalas=None):
    h=1.4; prende(m,'c1'); m.tubo([(0,0,0),(.03,.02,.25),(0,.05,h*.36)],[.11,.09,.085],folha_,7); prende(m,'c2'); m.tubo([(0,.05,h*.35),(-.02,.03,h*.5),(0,0,h*.62)],[.085,.08,.1],folha_,7)
    for i in range(4): a=1.57*i+.8; prende(m,f'f{i}'); m.folha((math.cos(a)*.08,math.sin(a)*.08,h*.12),a,.62,.24,folha_,.8,.6,4,0)
    prende(m,'cabeca'); z=h*.68; m.bola(0,.02,z+.17,.34,cor,ry=.34,rz=.3,sub=2,corte=-.15,cima=cor2 if not petalas else esc(cor,1.2)); m.bola(0,-.02,z+.13,.31,boca,ry=.31,rz=.06,sub=1); [m.cil(.3*math.cos(a),-.02+.3*math.sin(a),z+.03,.035,.12,'#fff4dc',4,r1=.002) if 0 else m.tubo([(.3*math.cos(a),-.02+.3*math.sin(a),z+.14),(.3*math.cos(a),-.03+.3*math.sin(a),z-.0)],[.035,.002],'#fff4dc',4) for a in[3.5+.38*i for i in range(7)]]
    if petalas: [m.placa([(math.cos(a-.3)*.26,.08,z+.2+math.sin(a-.3)*.26),(math.cos(a+.3)*.26,.08,z+.2+math.sin(a+.3)*.26),(math.cos(a)*.62,.12,z+.2+math.sin(a)*.62)],petalas if i%2 else esc(petalas,.8),.05) for i,a in enumerate([-.3+.63*i for i in range(7)])]
    else: [m.folha((0,.05,z+.42),a,.42,.17,folha_,.7,.9,3,0) for a in(.4,1.6,2.8)]
    m.brilho=1; [m.bola(s*.13,-.29,z+.27,.04,'#fff08a',sub=0) for s in(-1,1)]; m.brilho=0
    prende(m,'mandibula'); m.bola(0,0,z+.05,.31,esc(cor,.82),ry=.32,rz=.24,sub=2,corte=None); m.bola(0,-.04,z+.12,.26,boca,ry=.27,rz=.05); [m.tubo([(.28*math.cos(a),-.02+.29*math.sin(a),z+.06),(.28*math.cos(a),-.03+.3*math.sin(a),z+.18)],[.032,.002],'#fff4dc',4) for a in[3.7+.38*i for i in range(6)]]; prende(m,None)
def aranha(m,cor,cor2,luz=0):
    h,r=.45,.26; m.brilho=luz; prende(m,'corpo'); m.bola(0,.22,h+.08,.32,cor,ry=.38,rz=.28,sub=2,cima=cor2); m.bola(0,-.1,h,.2,cor,sub=1); prende(m,'cabeca'); m.bola(0,-.32,h,.17,cor2,sub=2); m.brilho=1; [m.bola(x,-.47,h+z,.03,'#ffffff',sub=0) for x,z in((-.09,.05),(.09,.05),(-.04,.1),(.04,.1))]; m.brilho=luz; [m.tubo([(s*.05,-.46,h-.06),(s*.07,-.54,h-.16)],[.03,.003],'#e8f8ff',4) for s in(-1,1)]
    for i in range(8): s=-1 if i<4 else 1; y=-.24+.16*(i%4); prende(m,f'p{i}'); m.tubo([(s*.14,y,h),(s*(r+.35),y*2.0,h+.25)],[.045,.036],cor,5); prende(m,f'q{i}'); m.tubo([(s*(r+.35),y*2.0,h+.25),(s*(r+.62),y*2.6,h*.4),(s*(r+.68),y*2.8,0)],[.036,.026,.004],cor2,5)
    m.brilho=0; prende(m,None)
def peixe_a(m,cor,L=.6): prende(m,'corpo'); m.bola(0,0,0,.09,cor,ry=.24,rz=.13,sub=2,cima=esc(cor,.8)); m.placa([(0,-.08,.1),(0,.1,.1),(0,.08,.2)],cor,.02); [m.bola(s*.07,-.16,.03,.02,'#fff',sub=0) if 0 else m.bola(s*.07,-.16,.03,.02,'#ffffff',sub=0) for s in(-1,1)]; prende(m,'rabo'); m.placa([(0,.2,0),(0,.36,.13),(0,.31,0),(0,.36,-.13)],cor,.02); prende(m,None)
# --- golem, ent e cogumelo usam o esqueleto de gente
GO=dict(ombro=.46,braco=.6,perna=.42,pesc=1.02,coxa=.17); GC=dict(ombro=.24,braco=.34,perna=.2,pesc=.5,coxa=.12)
def golem(m,cor,cor2,olho_,lava=None,cristal_=None,lamina=None,musgo=None):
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
    c2=esc(cor,.75); prende(m,'quadril'); m.torno(0,0,.38,[(.27,0),(.25,.16)],8,cor); prende(m,'tronco'); m.torno(0,0,.5,[(.25,0),(.3,.2),(.32,.42),(.24,.6)],9,cor); [m.tubo([(math.cos(a)*.27,math.sin(a)*.24,.5),(math.cos(a+.2)*.31,math.sin(a+.2)*.28,.8),(math.cos(a)*.27,math.sin(a)*.25,1.08)],.03,c2,4) for a in[.9*i for i in range(7)]]
    prende(m,'cabeca'); m.torno(0,0,1.02,[(.24,0),(.25,.16),(.17,.34)],9,cor); m.brilho=1; [m.placa([(s*.05,-.25,1.17),(s*.16,-.22,1.22),(s*.13,-.24,1.13)],olho_,.04) for s in(-1,1)]; m.brilho=0; m.placa([(-.12,-.26,1.07),(.12,-.26,1.07),(.07,-.27,1.02),(0,-.27,1.05),(-.07,-.27,1.02)],'#1c100c',.03)
    G=[]
    for i in range(3 if galhos==1 else 6): a=6.28*i/(3 if galhos==1 else 6)+.4; G.append(galho(m,(math.cos(a)*.1,math.sin(a)*.1,1.28),a,1.15,.5 if galhos==1 else .78,.07,cor,1 if galhos>1 else 0,.35)); m.osso='cabeca'
    if folha: [m.folha((g.x,g.y,g.z-.05),a,.22,.12,folha,.8,.6,2,.3) for g in G for a in(0,1.6,3.1,4.7)]
    if copa_: [copa(m,(g.x*1.05,g.y,g.z),.36,.26,copa_,esc(copa_,1.3),4) for g in G]; [m.tubo([(g.x*1.1,g.y,g.z-.1),(g.x*1.15,g.y,g.z-.6)],[.03,.004],'#4a9a4a',4) for g in G[::2]]
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'braco_'+n); m.tubo([(s*.3,0,.98),(s*.47,0,.94),(s*.52,0,.66)],[.12,.1,.085],cor,7); m.tubo([(s*.44,.02,1.0),(s*.62,.05,1.18)],[.05,.004],c2,4); prende(m,'mao_'+n); m.tubo([(s*.51,0,.68),(s*.54,-.03,.42),(s*.55,-.05,.34)],[.085,.09,.1],cor,7); [m.tubo([(s*.55+x,-.06,.34),(s*.55+x*1.8,-.13,.2),(s*.55+x*1.5,-.12,.1)],[.036,.028,.003],c2,4) for x in(-.07,0,.07)]
        prende(m,'perna_'+n); m.tubo([(s*.16,0,.44),(s*.19,0,.2)],[.13,.12],cor,7); prende(m,'pe_'+n); m.tubo([(s*.19,0,.24),(s*.19,-.02,.06)],[.12,.14],cor,7); [m.tubo([(s*.19,0,.07),(s*.19+math.cos(a)*.24,math.sin(a)*.26-.03,.02)],[.06,.006],c2,4) for a in(3.6,4.4,5.2,5.9,1.4)]
    prende(m,None)
def cogumelo_m(m,chap,pinta=None,olho_='#33405a',filhos=0):
    c='#ece0cc'; prende(m,'quadril'); m.torno(0,0,.14,[(.22,0),(.25,.12)],9,c); prende(m,'tronco'); m.torno(0,0,.24,[(.25,0),(.24,.16),(.2,.3)],9,c); prende(m,'cabeca'); m.bola(0,0,.6,.27,c,ry=.25,rz=.2,sub=2); [m.caixa(s*.1,-.245,.56,.075,.03,.09,olho_) for s in(-1,1)]; [(m.entra(s*.1,-.25,.67,ry=s*20),m.caixa(0,0,0,.12,.03,.03,'#6b4a34'),m.sai()) for s in(-1,1)]; m.caixa(0,-.25,.47,.12,.02,.025,'#6b2a24')
    m.torno(0,.03,.74,[(.22,0,'#d8c8ac'),(.44,.03),(.46,.09),(.4,.24),(.26,.37),(.08,.44)],12,chap)
    if pinta: [m.bola(math.cos(a)*r,math.sin(a)*r,.74+z,.06,pinta,rz=.04,sub=0) for a,r,z in[(i*1.9,.42-.033*i,.13+.034*i) for i in range(9)]]
    if filhos: [(m.torno(x,.0,z,[(.03,0),(.03,.13)],6,c),m.torno(x,0,z+.12,[(.12,0),(.1,.07),(.02,.12)],8,chap)) for x,z in((-.42,.66),(.44,.58))]
    for s,n in((-1,'d'),(1,'e')):
        prende(m,'braco_'+n); m.bola(s*.25,0,.42,.08,c); m.cil(s*.265,0,.24,.055,.18,c,6); prende(m,'mao_'+n); m.cil(s*.27,-.01,.1,.075,.16,c,7,r1=.055); [m.tubo([(s*.27+x,-.05,.12),(s*.27+x*1.5,-.1,.0)],[.026,.003],'#d8c4a4',4) for x in(-.05,0,.05)]
        prende(m,'perna_'+n); m.cil(s*.12,0,.08,.075,.14,c,7); prende(m,'pe_'+n); m.caixa(s*.12,-.03,0,.16,.22,.09,'#c8b494',tx=.8)
    prende(m,None)
# --- montarias sem patas
def vassoura(m): prende(m,'corpo'); m.tubo([(0,-1.0,.62),(0,-.2,.55),(0,.5,.55)],[.035,.045,.05],MAD,7); m.torno(0,0,0,[(0,0)],3,MAD) if 0 else None; m.entra(0,.48,.55,rx=-90); m.torno(0,0,0,[(.07,0),(.17,.2),(.2,.42),(.12,.7)],10,'#d8a84a'); m.torno(0,0,.06,[(.11,0),(.12,.06)],10,'#8a3a94'); m.sai(); m.caixa(0,-.05,.57,.22,.34,.06,'#8a3a94'); prende(m,'gira'); m.brilho=1; [m.bola(.3*math.cos(a),.8+.1*math.sin(a),.55+.18*math.sin(a),.03,'#f8e06a',sub=0) for a in[1.05*i for i in range(6)]]; m.brilho=0; prende(m,None)
def nuvem_mont(m): prende(m,'corpo'); m.brilho=.12; [m.bola(x,y,.3+z,r,'#f4f8ff',rz=r*.55,sub=2,jit=.1,cima='#ffffff') for x,y,z,r in((0,0,0,.46),(-.36,.1,-.03,.32),(.36,.06,-.02,.33),(-.18,-.4,0,.32),(.2,-.38,.0,.3),(0,.45,.0,.34),(.05,.8,-.03,.22),(-.05,1.05,-.05,.13))]; m.brilho=0; prende(m,None)
# --- veículos
def cavalo_puxa(m,y,cor,boi):
    prende(m,'corpo'); prende(m,'raiz'); c2=esc(cor,.6); m.tubo([(0,y-.55,.8),(0,y-.35,.84),(0,y+.3,.82),(0,y+.52,.82)],[.1,.23,.24,.1],cor,9)
    for i,(sx,yy) in enumerate(((-1,-.33),(1,-.33),(-1,.33),(1,.33))): prende(m,f'pa{i}'); m.cil(sx*.13,y+yy,.08,.055,.6,cor,6,r1=.085); m.cil(sx*.13,y+yy,0,.07,.09,'#2c2224',6)
    prende(m,'cabeca'); b=(0,y-.45,.95); h=(0,y-.72,1.36 if not boi else 1.08); m.tubo([b,h],[.17,.12],cor,7); m.bola(h[0],h[1]-.05,h[2],.13,cor,ry=.2,rz=.14,sub=2); m.caixa(0,h[1]-.27,h[2]-.12,.16,.2,.14,esc(cor,1.2),tx=.85); [m.bola(s*.1,h[1]-.14,h[2]+.05,.027,'#141014',sub=0) for s in(-1,1)]
    if boi: [m.tubo([(s*.08,h[1],h[2]+.1),(s*.27,h[1],h[2]+.16),(s*.28,h[1]-.02,h[2]+.34)],[.045,.035,.003],'#e8dcc0',5) for s in(-1,1)]
    else: [m.tubo([(s*.07,h[1]+.03,h[2]+.1),(s*.08,h[1]+.03,h[2]+.27)],[.04,.004],cor,4) for s in(-1,1)]; [m.tubo([(0,b[1]+(h[1]-b[1])*t+.08,b[2]+(h[2]-b[2])*t+.12),(0,b[1]+(h[1]-b[1])*t+.2,b[2]+(h[2]-b[2])*t+.02)],[.06,.006],c2,4) for t in(0,.33,.66,1)]
    prende(m,'raiz'); m.tubo([(0,y+.52,.86),(0,y+.62,.6),(0,y+.6,.4)],[.05,.05,.004],c2,5); m.torno(0,0,0,[(0,0)],3,cor) if 0 else None; m.entra(0,y-.36,.84,rx=80); m.torno(0,0,-.05,[(.26,0),(.27,.1)],10,'#5a3424'); m.sai(); [m.tubo([(s*.27,y-.36,.8),(s*.32,y+.6,.62),(s*.36,y+1.0,.56)],.026,MAD,5) for s in(-1,1)]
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
