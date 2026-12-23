# DA FICHA PARA A PESSOA: lê a mesma ficha de cada personagem (pele, cabelo, roupa, armadura, arma — blender/ficha.py) e veste uma pessoa realista (real.py).
import colorsys
import conjuntos,armadura
from real import *
def fio(c):   # cor de cabelo que existe
    r,g,b=[x/255 for x in C(c)]; h,S,V=colorsys.rgb_to_hsv(r,g,b)
    if h>.93 or h<.035: h=.04; S*=.75
    if not .02<h<.16 and S>.3: S*=.45
    r,g,b=colorsys.hsv_to_rgb(h,min(.8,S*.95),V*.82); return '#%02x%02x%02x'%tuple(int(255*x) for x in(r,g,b))
def cor(c,s=.86,v=.92):   # as cores vivas das fichas viram tinta de tecido de verdade
    r,g,b=[x/255 for x in C(c)]; h,S,V=colorsys.rgb_to_hsv(r,g,b)
    if S>.28:   # tinta de tecido: roxo vira ameixa, azul vira marinho, verde vira oliva, vermelho vira vinho
        if .68<h<.95: S*=.60; V=V*.52+.03
        elif .48<h<=.68: S*=.98; V=V*.62+.03; h=h*.7+.60*.3
        elif .18<h<=.48: S*=.80; V*=.70; h=h*.75+.24*.25
        elif h<.045 or h>=.95: V=V*.70; S*=.94
        elif S>.55 and V>.72: V*=.80; S*=.86; h=h*.7+.095*.3
    r,g,b=colorsys.hsv_to_rgb(h,min(.82,S*s),max(.05,V*v)); return '#%02x%02x%02x'%tuple(int(255*x) for x in(r,g,b))
FEM=re.compile(r'LAVRADORA|PESCADORA|ARTESA_v|HEALER|DANCER|HERBAL|GUEST2|PARISHIONER|CIDADAO_0[24]|READER4|PUPIL16|ICE_MAGE|HOST|MORPHEIA|THALASSA|VIBORA_v|CURANDEIRO')
VELHO=re.compile(r'VELHO|OLD_MAN|LIBRARIAN|LIDER|CAP_MON1|TRADER_MAGIC|MAGO_MERCADOR|DRUID'); CRI=re.compile(r'MENINO|PUPIL')
OSSO='#d8cba8'; COURO='#5a3a22'; FERRO='#8f959c'; OURO='#c79a3e'; PAU='#5b3f26'
class Peca:   # peças duras (arma, elmo, fivela): superfícies lisas, presas em um osso
    def __init__(s,g,osso,o=(0,0,0),e=1.): s.g=g; s.osso=osso; s.T=[Matrix.Translation(Vector(o))@Matrix.Scale(e,4)]
    def entra(s,x=0,y=0,z=0,rx=0,ry=0,rz=0,e=(1,1,1)):
        e=(e,)*3 if not isinstance(e,tuple) else e; s.T.append(s.T[-1]@Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Rotation(math.radians(ry),4,'Y')@Matrix.Rotation(math.radians(rx),4,'X')@Matrix.Diagonal((*e,1))); return s
    def sai(s): s.T.pop(); return s
    def poe(s,V,F,U,mat,c,osso=None): s.g.parte(mat,[(s.T[-1]@Vector(v))[:] for v in V],F,U,osso or s.osso,c,True)
    def grade(s,f,nu,nv,mat,c,fecha=True,uv=(1,1),osso=None,dentro=False):   # superfície f(u,v)
        V=[f(i/nu,j/nv) for j in range(nv+1) for i in range(nu+1)]; w=nu+1; F=[];U=[]
        for j in range(nv):
            for i in range(nu):
                q=[j*w+i,j*w+i+1,(j+1)*w+i+1,(j+1)*w+i]; q=q[::-1] if dentro else q; F.append(q); U.append([((k%w)/nu*uv[0],(k//w)/nv*uv[1]) for k in q])
        s.poe(V,F,U,mat,c,osso)
    def torno(s,perfil,mat,c,seg=20,ex=1.,ey=1.,a0=0,a1=1):   # perfil [(raio,z)]
        L=[0]
        for a,b in zip(perfil,perfil[1:]): L.append(L[-1]+math.hypot(a[0]-b[0],a[1]-b[1]))
        n=len(perfil)-1; V=[];w=seg+1
        for r,z in perfil:
            for i in range(w): a=2*math.pi*(a0+(a1-a0)*i/seg); V.append((r*math.cos(a)*ex,r*math.sin(a)*ey,z))
        R=max(p[0] for p in perfil)*6.28; F=[[j*w+i,j*w+i+1,(j+1)*w+i+1,(j+1)*w+i] for j in range(n) for i in range(seg)]; s.poe(V,F,[[((k%w)/seg*R,L[k//w]) for k in q] for q in F],mat,c)
    def tubo(s,P,R,mat,c,seg=10):
        P=[Vector(p) for p in P]; R=R if isinstance(R,(list,tuple)) else [R]*len(P); 
        if len(P)>2:   # curva suave
            Q=[];RR=[]
            for i in range(len(P)-1):
                a,b,d,e=P[max(0,i-1)],P[i],P[i+1],P[min(len(P)-1,i+2)]
                for k in range(4): t=k/4; Q.append(.5*((2*b)+(d-a)*t+(2*a-5*b+4*d-e)*t*t+(3*b-a-3*d+e)*t**3)); RR.append(R[i]+(R[i+1]-R[i])*t)
            P=Q+[P[-1]]; R=RR+[R[-1]]
        V=[];l=0;Ls=[]; up=Vector((1,0,0))
        for i,p in enumerate(P):
            d=(P[min(i+1,len(P)-1)]-P[max(0,i-1)]).normalized(); x=up-d*up.dot(d); x=(x if x.length>.05 else Vector((0,1,0))-d*d.y).normalized(); up=x; y=d.cross(x); l+=(p-P[i-1]).length if i else 0; Ls.append(l)
            for k in range(seg+1): a=6.2832*k/seg; V.append((p+(x*math.cos(a)+y*math.sin(a))*R[i])[:])
        w=seg+1; F=[[j*w+i,j*w+i+1,(j+1)*w+i+1,(j+1)*w+i] for j in range(len(P)-1) for i in range(seg)]; s.poe(V,F,[[((k%w)/seg*R[0]*6.28,Ls[k//w]) for k in q] for q in F],mat,c)
        for j,inv in((0,1),(len(P)-1,0)):
            if R[j]>.004: q=list(range(j*w,j*w+seg)); s.poe([V[k] for k in q],[list(range(seg))[::-1] if inv else list(range(seg))],[[(0,0)]*seg],mat,c)
    def caixa(s,cx,cy,cz,a,b,h,mat,c,ch=.12,tx=1.,ty=1.):   # caixa com quinas chanfradas; (cx,cy) centro, cz base
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts: k=(tx,ty) if v.co.z>0 else (1,1); v.co=Vector((cx+v.co.x*a*k[0],cy+v.co.y*b*k[1],cz+(v.co.z+.5)*h))
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(a,b,h)*ch,segments=2,affect='EDGES',profile=.6); bm.verts.index_update(); V=[v.co[:] for v in bm.verts]; F=[[v.index for v in f.verts] for f in bm.faces]; bm.normal_update(); U=[]
        for f in bm.faces: n=f.normal; i=max(range(3),key=lambda k:abs(n[k])); U.append([(v.co[(i+1)%3],v.co[(i+2)%3]) for v in f.verts])
        bm.free(); s.poe(V,F,U,mat,c)
    def bola(s,x,y,z,r,mat,c,ry=None,rz=None,seg=16,corte=-1.):
        ry=ry or r; rz=rz or r; v0=math.acos(max(-1,min(1,-corte)))/math.pi if corte>-1 else 0; s.grade(lambda u,v:(x+r*math.cos(6.2832*u)*math.sin(math.pi*(v0+(1-v0)*v)),y+ry*math.sin(6.2832*u)*math.sin(math.pi*(v0+(1-v0)*v)),z-rz*math.cos(math.pi*(v0+(1-v0)*v))),seg,max(4,seg//2),mat,c,uv=(r*6,r*3))
    def lamina(s,T,w,e,mat,c,ponta=.12,curva=0.,sulco=True,z0=.09,serra=0):   # lâmina de losango com sulco no meio e fio fino, no plano YZ
        n=22; V=[];F=[];U=[]
        for i in range(n+1):
            t=i/n; z=z0+(T-z0)*t; k=1.0-.18*t; q=max(0,(t-(1-ponta/ T*1.4))/(ponta/T*1.4)); k*=(1-q**1.7); cy=curva*(t**2)*T; ww=w*max(k,.0); ee=e*(1-.45*t)*(1-q*.6); d=(serra*(abs(((t*9)%1)-.5)*2-.5)*w) if serra and 0<t<.9 else 0; sul=.45 if sulco and t<.72 else 1.
            V+=[(0,cy-ww,z),(ee*.8,cy-ww*.45,z),(ee*sul,cy,z),(ee*.8,cy+ww*.45,z),(0,cy+ww+d,z),(-ee*.8,cy+ww*.45,z),(-ee*sul,cy,z),(-ee*.8,cy-ww*.45,z)]
        for i in range(n):
            for k in range(8): a,b=i*8+k,i*8+(k+1)%8; F.append([a,b,b+8,a+8]); U.append([(k*.03,V[a][2]),((k+1)*.03,V[a][2]),((k+1)*.03,V[a+8][2]),(k*.03,V[a+8][2])])
        s.poe(V,F,U,mat,c)
    def perfil_(s,P,esp,mat,c):   # contorno (x,z) saindo para a frente, com miolo alto
        n=len(P); V=[(x,0,z) for x,z in P]+[(x*.8,-esp,z*.8) for x,z in P]; F=[]
        for i in range(n): j=(i+1)%n; F.append([i,j,n+j,n+i])
        F.append(list(range(n,2*n))); s.poe(V,F,[[(V[k][0],V[k][2]) for k in q] for q in F],mat,c)
    def chapa(s,P,esp,mat,c):   # contorno (y,z) no plano YZ com fio nas bordas (machado, foice)
        n=len(P); cy=sum(p[0] for p in P)/n; cz=sum(p[1] for p in P)/n; V=[(0,y,z) for y,z in P]+[(esp,cy+(y-cy)*.72,cz+(z-cz)*.72) for y,z in P]+[(-esp,cy+(y-cy)*.72,cz+(z-cz)*.72) for y,z in P]; F=[]
        for i in range(n): j=(i+1)%n; F+=[[i,j,n+j,n+i],[j,i,2*n+i,2*n+j]]
        F+=[list(range(n,2*n)),list(range(2*n,3*n))[::-1]]; s.poe(V,F,[[(V[k][1],V[k][2]) for k in f] for f in F],mat,c)
def metal_de(c):   # aço claro ou escuro conforme a cor; o que era dourado vira latão
    r,g,b=[x/255 for x in C(c)]; h,S,V=colorsys.rgb_to_hsv(r,g,b)
    return ('ouro',cor(c,.7,.95)) if S>.45 and .08<h<.17 else ('aco',cor(mix(c,'#c4c8cc',.45),.32,1.0))
def arma(g,t,c,c2,p,mao):
    j=g.juntas(); m=Peca(g,'arma_'+mao,j['arma_'+mao],1.18*p.get('arma_e',1)); s=-1 if mao=='d' else 1; M,mc=metal_de(c); M2,mc2=metal_de(c2) if isinstance(c2,str) and c2[:1]=='#' else ('ouro',OURO)
    if t in('espada','espadao','cimitarra','adaga','serrada','osso','bastarda'):
        T={'espada':.80,'espadao':1.12,'cimitarra':.76,'adaga':.34,'serrada':.95,'osso':.7,'bastarda':.94}[t]; w={'espadao':.042,'adaga':.017,'serrada':.036,'cimitarra':.028}.get(t,.024); lg=.12 if t in('espadao','bastarda','serrada') else .05; m.entra(rx=66)
        m.torno([(.0,-.075-lg),(.013,-.072-lg),(.015,-lg*.6),(.0165,-.01),(.0145,.055),(.0,.055)],'couro',COURO,14)
        [m.torno([(.0165,-.055-lg+i*.022),(.0182,-.05-lg+i*.022),(.0165,-.045-lg+i*.022)],'couro','#3a2616',12) for i in range(int((.09+lg)/.022))]
        m.torno([(0,-.112-lg),(.018,-.108-lg),(.026,-.092-lg),(.02,-.074-lg),(0,-.07-lg)],M2,mc2,16)
        if t=='osso': m.tubo([(0,0,.05),(0,.02,.3),(0,-.015,.55),(0,0,T)],[.024,.018,.02,.03],'dentefosco',OSSO); return m.sai()
        G=.052 if t=='adaga' else .115 if t!='espadao' else .15; m.tubo([(0,-G,.082),(0,-G*.5,.066),(0,0,.064),(0,G*.5,.066),(0,G,.082)],[.011,.0085,.012,.0085,.011],M2,mc2,8); m.caixa(0,0,.05,.034,.05,.03,M2,mc2,.25)
        m.lamina(T,w,.0065 if t!='espadao' else .009,M,mc,ponta=.1 if t!='cimitarra' else .2,curva=-.16 if t=='cimitarra' else 0,serra=.9 if t=='serrada' else 0,sulco=t!='adaga'); m.sai()
    elif t in('machado','martelo','picareta','clava'):
        m.entra(rx=66); m.tubo([(0,0,-.22),(0,.008,.0),(0,-.006,.3),(0,0,.66)],[.017,.0155,.015,.0165],'cabo',PAU); [m.torno([(.0175,-.12+i*.02),(.02,-.112+i*.02),(.0175,-.104+i*.02)],'couro',COURO,12) for i in range(9)]
        if t=='machado':
            for sg in((1,-1) if c2=='duplo' or p.get('arma_e',1)>1 else (-1,)): m.chapa([(sg*y,z) for y,z in((.0,.50),(.055,.505),(.115,.455),(.165,.40),(.188,.47),(.196,.55),(.188,.63),(.165,.70),(.115,.645),(.055,.60),(0,.605))][::(1 if sg>0 else -1)],.013,M,mc)
            m.caixa(0,0,.49,.042,.05,.125,M,mc,.2); m.torno([(.018,.655),(.02,.67),(0,.75)],M,mc,8)
        elif t=='martelo': m.caixa(0,.0,.50,.10,.23,.12,M,mc,.16); [m.caixa(0,sg*.115,.49,.118,.05,.14,M2,mc2,.2) for sg in(-1,1)]
        elif t=='picareta': m.tubo([(0,-.26,.5),(0,-.13,.6),(0,0,.63),(0,.13,.6),(0,.26,.5)],[.003,.016,.022,.016,.003],M,mc); m.caixa(0,0,.59,.045,.06,.07,M,mc,.2)
        else: m.torno([(.02,.25),(.055,.36),(.075,.5),(.07,.62),(.035,.68),(0,.69)],'cabo',PAU,14); [m.tubo([(.06*math.cos(a),.06*math.sin(a),.42+.05*(i%4)),(.105*math.cos(a),.105*math.sin(a),.43+.05*(i%4))],[.013,.001],'aco',FERRO,6) for i,a in enumerate([.8*i for i in range(16)])]
        m.sai()
    elif t in('lanca','tridente','alabarda','foice','cajado','varinha','vara'):
        b=-.55; al={'cajado':1.25,'foice':1.35,'alabarda':1.6,'varinha':.3,'vara':1.5}.get(t,1.5); cb=cor(p.get('cabo',PAU))
        if t=='vara': m.entra(rx=58); m.tubo([(0,0,-.25),(0,0,.2),(0,0,.9),(0,-.05,1.6)],[.014,.012,.007,.003],'cabo',cb); m.tubo([(0,-.05,1.6),(0,-.75,1.2)],.0016,'seda','#d8d8d8',4); m.entra(0,.03,.08,ry=90); m.torno([(.0,-.02),(.032,-.02),(.034,-.014),(.018,-.012),(.018,.012),(.034,.014),(.032,.02),(0,.02)],'aco',FERRO,16); m.sai(); m.sai(); return
        if t=='varinha': b=-.1
        z=b+al; m.tubo([(0,0,b),(.005,.004,b+al*.3),(-.004,-.003,b+al*.65),(0,0,z)],[.013,.0145,.0145,.016] if t!='varinha' else [.009,.008,.007,.005],'cabo',cb); m.torno([(.0,b-.06),(.012,b-.02),(.0165,b),(.0165,b+.05)],'aco',FERRO,12) if t!='varinha' else 0
        [m.torno([(.0155,-.09+i*.018),(.019,-.083+i*.018),(.0155,-.076+i*.018)],'couro',COURO,12) for i in range(10)] if t!='varinha' else 0
        if t=='lanca': m.torno([(.0175,z-.07),(.022,z-.05),(.02,z)],M2,mc2,12); m.entra(0,0,z-.04); m.lamina(.32,.036,.012,M,mc,ponta=.2,z0=.03); m.sai()
        elif t=='tridente': m.torno([(.0175,z-.06),(.024,z-.04),(.02,z+.02)],M2,mc2,12); m.tubo([(-.105,0,z+.13),(-.095,0,z+.04),(0,0,z),(.095,0,z+.04),(.105,0,z+.13)],.011,M,mc); [(m.entra(x,0,z+.02),m.lamina(.3 if x==0 else .26,.016,.007,M,mc,ponta=.1,z0=0),m.sai()) for x in(-.105,0,.105)]
        elif t=='alabarda': m.chapa([(0,z-.22),(-.09,z-.25),(-.17,z-.31),(-.205,z-.2),(-.2,z-.1),(-.17,z-.02),(-.08,z-.06),(0,z-.08)],.011,M,mc); m.chapa([(0,z-.1),(.06,z-.12),(.17,z-.2),(.06,z-.19),(0,z-.2)][::-1],.011,M,mc); m.entra(0,0,z-.05); m.lamina(.36,.022,.01,M,mc,z0=0); m.sai(); m.torno([(.018,z-.3),(.021,z-.28),(.021,z-.03),(.018,z-.01)],M2,mc2,12)
        elif t=='foice': m.chapa([(.02,z-.03),(-.14,z+.045),(-.32,z+.03),(-.48,z-.08),(-.58,z-.26),(-.44,z-.12),(-.3,z-.05),(-.14,z-.045),(.02,z-.09)][::-1],.009,M,mc)
        elif t=='varinha': m.bola(0,0,z,.018,'luz',c)
        else:
            est=c2; lz=cor(c,.95,1.0)
            if est=='gancho': m.tubo([(0,0,z-.02),(0,-.075,z+.07),(0,-.06,z+.18),(0,.05,z+.19),(0,.06,z+.1),(0,.02,z+.07)],[.016,.018,.017,.015,.011,.006],'cabo',cb); m.bola(0,0,z+.1,.03,'luz',lz)
            elif est=='caveira': m.bola(0,0,z+.06,.055,'dentefosco',OSSO,rz=.06); m.caixa(0,-.02,z-.015,.05,.05,.04,'dentefosco',OSSO,.25); [m.bola(sx*.021,-.045,z+.06,.013,'luz',lz) for sx in(-1,1)]
            elif est=='aro': [m.tubo([(.09*math.cos(a),0,z+.1+.09*math.sin(a)) for a in[-1.35+.36*i for i in range(16)]],.008,'ouro',OURO,8)]; m.bola(0,0,z+.1,.042,'luz',lz); m.torno([(.017,z-.06),(.024,z-.03),(.018,z)],'ouro',OURO,12)
            else:
                if est=='cristal': m.torno([(0,z),(.032,z+.045),(.036,z+.11),(0,z+.22)],'luz',lz,6)
                else: m.bola(0,0,z+.065,.047,'luz',lz)
                [m.tubo([(.014*math.cos(a),.014*math.sin(a),z-.07),(.045*math.cos(a+.5),.045*math.sin(a+.5),z+.0),(.058*math.cos(a+.9),.058*math.sin(a+.9),z+.07),(.03*math.cos(a+1.3),.03*math.sin(a+1.3),z+.14)],[.011,.011,.008,.002],'cabo',cb,8) for a in(0,1.57,3.14,4.71)]
    elif t in('arco','besta'): P=[(0,-.66,.17),(0,-.6,.12),(0,-.42,.02),(0,-.2,-.035),(0,0,-.005),(0,.2,-.035),(0,.42,.02),(0,.6,.12),(0,.66,.17)]; m.tubo(P,[.005,.008,.012,.015,.017,.015,.012,.008,.005],'cabo',cor(c)); m.tubo([P[1],P[-2]],.0016,'linho','#d8ccb0',4); m.entra(rx=90); m.torno([(.0185,-.06),(.02,-.05),(.02,.05),(.0185,.06)],'couro',COURO,14); m.sai()
    elif t in('escudo','redondo'):
        ca,cb=cor(c),cor(c2); m.entra(s*.075,-.03,.08,rz=s*72)
        if t=='escudo':
            f=lambda u,v:((lambda w:((u-.5)*2*.25*w,-.05*math.cos((u-.5)*2.6)*1.0,.30-.70*v))(1.0 if v<.35 else math.sqrt(max(0,1-((v-.35)/.66)**2)))); m.grade(f,14,16,'cabo',ca,uv=(.5,.7),dentro=True); m.grade(lambda u,v:(lambda q:(q[0],q[1]+.014,q[2]))(f(u,v)),14,16,'cabo',PAU,uv=(.5,.7))
            B=[f(0,i/16) for i in range(17)]+[f(1,1-i/16) for i in range(17)]; m.tubo(B[::2]+[B[-1]],.011,'aco',FERRO,8); m.tubo([f(0,0),f(.5,0),f(1,0)],.011,'aco',FERRO,8); m.tubo([f(.5,.03),f(.5,.95)],.009,M2,mc2,8); m.tubo([f(.05,.3),f(.5,.3),f(.95,.3)],.009,M2,mc2,8); m.entra(0,-.05,.09,rx=90); m.torno([(.06,0),(.055,.018),(.03,.035),(0,.04)],M2,mc2,18); m.sai()
        else: m.entra(rx=90); m.torno([(0,.012),(.29,-.006),(.29,-.02),(0,-.004)][::-1],'cabo',ca,28); m.torno([(.28,-.024),(.302,-.014),(.302,.008),(.28,.016)],'aco',FERRO,28); m.torno([(.085,.012),(.075,.035),(.04,.06),(0,.066)],M2,mc2,20); [m.bola(.265*math.cos(a),.265*math.sin(a),.012,.009,'aco',FERRO,seg=8) for a in[.524*i for i in range(12)]]; m.sai()
        m.sai()
    elif t=='caneca': m.torno([(0,-.06),(.042,-.06),(.045,-.05),(.041,.065),(.044,.07),(.037,.07),(.036,.05),(0,.05)],'cabo',PAU,16); [m.torno([(.0455,z),(.0475,z+.005),(.0455,z+.012)],'aco',FERRO,16) for z in(-.045,.04)]; m.bola(0,0,.055,.037,'la','#f4ecd8',rz=.02)
    elif t=='livro': m.entra(-.10*s,-.12,.03,rx=-35); m.caixa(0,0,0,.26,.19,.012,'couro',cor(c),.2); [m.caixa(sx*.062,0,.012,.12,.175,.016,'linho','#e8dcc0',.1) for sx in(-1,1)]; m.sai()
    elif t=='tocha': m.tubo([(0,0,-.2),(0,-.01,.25)],[.014,.02],'cabo',PAU); m.torno([(.02,.2),(.036,.24),(.034,.32),(.015,.35)],'couro','#2a1a10',12); m.torno([(.02,.29),(.05,.35),(.035,.43),(.012,.52),(0,.56)],'luz','#ff8a2a',10)
    elif t=='alaude': m.entra(-.17*s,-.13,.1,ry=s*58); m.bola(0,0,0,.125,'cabo',cor(c),ry=.075,rz=.165,seg=20); m.entra(0,-.052,.0,rx=90); m.torno([(0,.006),(.04,.006)],'cabo','#1c120c',16); m.sai(); m.caixa(0,-.045,.12,.036,.022,.36,'cabo',cor(esc(c,.6)),.2); m.entra(0,-.045,.47,rx=-55); m.caixa(0,0,0,.05,.018,.12,'cabo',PAU,.2); m.sai(); [m.tubo([(x,-.072,-.09),(x,-.06,.47)],.0011,'seda','#e0d8c0',4) for x in(-.012,-.004,.004,.012)]; m.sai()
    elif t=='flauta': m.tubo([(-.06*s+.2,-.05,.03),(-.06*s-.2,-.05,.045)],.0095,'cabo',cor(c))
    elif t=='cesta': m.torno([(0,-.2),(.09,-.2),(.125,-.07),(.13,-.06),(.118,-.065),(.085,-.18)],'cabo','#8a6a40',18); m.tubo([(-.12,0,-.07),(-.08,0,.03),(0,0,.06),(.08,0,.03),(.12,0,-.07)],.008,'cabo','#8a6a40'); [m.bola(x,y,-.08,.036,'seda',cor(c2),seg=12) for x,y in((0,0),(.06,.03),(-.055,.04),(.02,-.06),(-.04,-.045))]
    elif t=='saco': m.torno([(0,-.42),(.09,-.4),(.14,-.3),(.12,-.17),(.04,-.07),(.03,-.04),(.055,.0)],'linho','#8a7450',16); m.torno([(.036,-.07),(.042,-.055),(.036,-.04)],'cabo',PAU,12)
    elif t=='bengala': m.tubo([(0,-.04,-.78),(0,-.02,-.2),(0,-.02,.02),(0,.05,.05)],[.009,.012,.013,.012],'cabo',PAU)
def elmo_(g,H,t,c,c2):
    M,mc=metal_de(c); M2,mc2=metal_de(c2); m=Peca(g,'cabeca',H['c']); a,b,h=H['rx']+.017,H['ry']+.02,H['rz']+.02
    def cas(z0,z1,corte=None,mat=M,cc=mc,f=1.): m.grade(lambda u,v:(lambda q:(a*f*math.cos(6.2832*u)*q,b*f*math.sin(6.2832*u)*q,z0+(z1-z0)*v))(math.sqrt(max(0,1-max(0,(z0+(z1-z0)*v)/h)**2))),28,14,mat,cc,uv=(.6,.3))
    zb=.012
    if t=='astro': m.bola(0,0,-.02,H['ry']*1.35,'seda','#e8eef4',seg=24); m.entra(0,-.045,0); m.bola(0,0,0,H['ry']*1.2,'aco','#8a6a2a',seg=24); m.sai(); return
    cas(zb,h*.9995); m.torno([(1.0,zb-.012),(1.035,zb-.008),(1.035,zb+.016),(1.0,zb+.02)],M2,mc2,32,a,b); m.tubo([(0,-b*math.cos(x)*1.01,max(zb,h*math.sin(x))*1.01) for x in[.12+.29*i for i in range(11)]],.006,M2,mc2,8)
    if t!='aberto':   # guarda da nuca e das bochechas
        m.grade(lambda u,v:(a*(1.0+.10*v*v)*math.cos(math.pi*(-.18+1.36*u)),b*(1.0+.22*v*v)*math.sin(math.pi*(-.18+1.36*u)),zb-.15*v),24,6,M,mc,uv=(.4,.15),dentro=True); m.grade(lambda u,v:(a*(1.0+.10*v*v)*math.cos(math.pi*(-.18+1.36*u))*.985,b*(1.0+.22*v*v)*math.sin(math.pi*(-.18+1.36*u))*.985,zb-.15*v),24,6,'couro',COURO)
        if t!='sombrio' and t!='fechado': [m.chapa([],0,M,mc) for _ in()] ; [m.grade(lambda u,v,sx=sx:(sx*a*(1.03-.10*v)*math.cos(.25+.75*u*(1-.35*v)),-b*(1.03)*math.sin(.25+.75*u*(1-.35*v)),zb-.115*v),6,6,M,mc,dentro=sx<0) for sx in(-1,1)]
    if t in('nasal','viking','conico','aberto','coroado'): m.caixa(0,-b*1.02,zb-.07,.019,.009,.105,M2,mc2,.25,tx=1.3)
    if t in('fechado','sombrio'):   # viseira inteira com fresta
        fz=lambda v:zb+.03-.19*v
        for v0,v1 in((0,.27),(.40,1)): m.grade(lambda u,v,v0=v0,v1=v1:(lambda w,an:(a*(1.05-.12*w)*math.cos(an),-b*(1.06+.16*math.sin(an)**8*(1-abs(w-.45)))*math.sin(an),fz(w)))(v0+(v1-v0)*v,math.pi*(-.04+1.08*u)),26,8,M,mc,uv=(.4,.15),dentro=True)
        m.grade(lambda u,v:(a*.99*math.cos(math.pi*u),-b*.99*math.sin(math.pi*u),fz(.2+.3*v)),14,2,'couro','#050505',dentro=True); [m.caixa(sx*.03,-b*(1.12),zb-.105-.018*i,.004,.02,.012,'couro','#050505',.1) for sx in(-1,1) for i in range(3)]
        if t=='sombrio': [m.bola(sx*.032,-b*1.0,fz(.335),.0085,'luz','#ff4020',seg=8) for sx in(-1,1)]; [m.tubo([(sx*a*.8,0,h*.6),(sx*a*1.25,.02,h*1.0),(sx*a*1.2,.05,h*1.65)],[.022,.016,.001],M,mc) for sx in(-1,1)]
    if t=='conico': m.torno([(.05,h*.84),(.03,h*1.1),(.008,h*1.35),(0,h*1.42)],M,mc,18)
    if t=='viking': chifre(g,H,'boi','#d8c8a0')
    if t=='coroado': [m.tubo([(a*1.03*math.cos(x),b*1.03*math.sin(x),zb+.01),(a*1.1*math.cos(x),b*1.1*math.sin(x),zb+(.12 if i else .17))],[.011,.001],M2,mc2,6) for i,x in enumerate([-1.571+.785*i for i in range(8)])]
    if t=='alado': [m.grade(lambda u,v,sx=sx:(sx*(a*1.05+.05*v),.02+.11*u+.05*v,zb+.02+.20*v*(1-.45*u)),6,6,M2,mc2) for sx in(-1,1)]; [m.grade(lambda u,v,sx=sx:(sx*(a*1.05+.05*v),.02+.11*u+.05*v,zb+.02+.20*v*(1-.45*u)),6,6,M2,mc2,dentro=True) for sx in(-1,1)]
    if t=='samurai': [m.grade(lambda u,v,k=k:(a*(1.06+.30*(k+v)/3)*math.cos(math.pi*(-.12+1.24*u)),b*(1.06+.34*(k+v)/3)*math.sin(math.pi*(-.12+1.24*u)),zb+.01-.05*(k+v)),22,2,M,mc,dentro=True) for k in range(3)]; [m.tubo([(sx*.01,-b*1.05,h*.45),(sx*.07,-b*1.12,h*.75),(sx*.10,-b*1.05,h*1.5)],[.007,.008,.001],M2,mc2) for sx in(-1,1)]
def chifre(g,H,t,c):
    a,b,h=H['rx'],H['ry'],H['rz']; m=Peca(g,'cabeca',H['c']); P={'boi':[(a*.95,0,.05),(a*1.7,-.01,.07),(a*2.0,-.03,.16),(a*1.9,-.04,.23)],'demo':[(a*.55,-b*.45,h*.72),(a*.95,-b*.3,h*1.2),(a*1.15,.0,h*1.7),(a*.9,.05,h*2.2)],'carneiro':[(a*.7,-.02,h*.65),(a*1.45,.05,h*.85),(a*1.75,.09,h*.1),(a*1.45,.0,-h*.45),(a*1.55,-.08,-h*.15)],'curto':[(a*.5,-b*.55,h*.72),(a*.62,-b*.75,h*1.05),(a*.55,-b*.8,h*1.3)],'alto':[(a*.4,-b*.2,h*.85),(a*.6,.03,h*1.6),(a*.4,.08,h*2.4)]}[t]
    [m.tubo([(sx*x,y,z) for x,y,z in P],[.026*(1-i/(len(P)-1))+.001 for i in range(len(P))],'chifre',cor(c),12) for sx in(-1,1)]
def chapeu_(g,H,t,c,c2):
    a,b,h=H['rx']+.012,H['ry']+.014,H['rz']+.01; m=Peca(g,'cabeca',H['c']); m.entra(0,.006,.016,rx=-9); c=cor(c); c2=cor(c2) if c2 else OURO; Z=.035
    def copa(z1,r1,mat,cc,amassa=0.): m.grade(lambda u,v:((a*(1+(r1-1)*v)*math.cos(6.2832*u)),(b*(1+(r1-1)*v)*math.sin(6.2832*u)),Z+z1*v-amassa*v*math.cos(12.566*u)*.02),28,8,mat,cc,uv=(.6,z1)); m.grade(lambda u,v:(a*r1*(1-v)*math.cos(6.2832*u),b*r1*(1-v)*math.sin(6.2832*u),Z+z1-amassa*(1-v)*math.cos(12.566*u)*.02-.02*math.sin(v*1.57)*(1 if amassa else -.4)),28,4,mat,cc,uv=(.3,.1))
    def aba(R,mat,cc,q=0.,cai=0.,espessa=.006):
        f=lambda u,v:(lambda r,an:(a*r*math.cos(an),b*r*math.sin(an),Z+q*(v**2)*(abs(math.cos(an))**2)*.12-cai*v*v*.09+.006*math.sin(an*3)*v))(1+(R-1)*v,6.2832*u); m.grade(f,32,6,mat,cc,uv=(1,.3)); m.grade(lambda u,v:(lambda p:(p[0],p[1],p[2]-espessa))(f(u,v)),32,6,mat,cc,uv=(1,.3),dentro=True)
    def fita(h0=.0,al=.026,cc=c2,mat='couro',k=1.015): m.torno([(k,Z+h0),(k+.02,Z+h0+.003),(k+.02,Z+h0+al-.003),(k,Z+h0+al)],mat,cc,30,a,b)
    if t in('mago','bruxa'): aba(2.1,'la',c,cai=.5); fita(0,.03); m.grade(lambda u,v:(lambda r:(a*r*math.cos(6.2832*u)+.02*math.sin(v*9)*v,b*r*math.sin(6.2832*u)+.17*max(0,v-.45)**1.6,Z+.42*v-.10*max(0,v-.7)))((1-v)**.85*(1+.05*math.sin(v*21))),26,18,'la',c,uv=(.7,.5)); m.caixa(0,-b*1.03,Z+.002,.036,.01,.03,'ouro',OURO,.2)
    elif t=='palha': aba(2.05,'palha','#c9a660',cai=.35); copa(.095,.82,'palha','#c9a660'); fita(0,.022)
    elif t=='mosqueteiro': aba(1.95,'couro',c,q=.9); copa(.10,.86,'couro',c,.8); fita(0,.022); pena(m,(a*.95,.03,Z+.02),(a*1.3,.24,Z+.17),c2)
    elif t=='gorro': g.casco(H,'la',c,.016); m.torno([(1.02,-.012),(1.09,-.004),(1.10,.022),(1.03,.034)],'la',c2,30,a,b)
    elif t=='arqueiro': copa(.10,.7,'la',c,1.2); m.grade(lambda u,v:(lambda an:(a*(1+.12*v)*math.cos(an),b*(1.02+(.95*max(0,-math.sin(an))**3+.1)*v)*math.sin(an),Z+.03*v*math.sin(an)))(6.2832*u),30,5,'la',c); m.grade(lambda u,v:(lambda an:(a*(1+.12*v)*math.cos(an),b*(1.02+(.95*max(0,-math.sin(an))**3+.1)*v)*math.sin(an),Z-.004+.03*v*math.sin(an)))(6.2832*u),30,5,'la',c,dentro=True); pena(m,(a*1.0,.02,Z+.02),(a*1.35,.17,Z+.16),c2)
    elif t=='pescador': copa(.08,.84,'linho',c); aba(1.6,'linho',c,cai=1.0); fita(0,.018)
    elif t=='boina': m.grade(lambda u,v:(lambda an,r:(a*r*math.cos(an)+.03*v,b*r*math.sin(an)+.01,Z+.055*math.sin(min(1,v*1.0)*math.pi)**.8*(1 if v<.5 else 1)+(.012 if v>.5 else 0)))(6.2832*u,1+.28*math.sin(min(1,v*1.6)*1.57) if v<.62 else 1.28*(1-(v-.62)/.38)),26,12,'la',c); fita(-.004,.016,c,'la')
    elif t=='mitra': [m.grade(lambda u,v,sg=sg:(a*1.03*math.cos(math.pi*u)*(1+.12*math.sin(v*3)),sg*b*1.03*math.sin(math.pi*u)*(1-.8*v),Z-.01+(.26*(1-.62*abs(2*u-1)**1.4))*v),18,8,'seda',c,dentro=sg<0) for sg in(-1,1)]; fita(-.01,.03,OURO,'ouro',1.03); m.caixa(0,-b*.78,Z+.03,.016,.012,.15,'ouro',OURO,.2); m.entra(0,-b*.72,Z+.11); m.caixa(0,0,0,.07,.012,.016,'ouro',OURO,.2); m.sai()
    elif t=='coroa': m.torno([(1.0,-.005),(1.03,-.003),(1.045,.03),(1.02,.032)],'ouro',cor(c,.9,1),32,a,b); [(m.tubo([(a*1.03*math.cos(x),b*1.03*math.sin(x),.028),(a*1.09*math.cos(x),b*1.09*math.sin(x),.068+(.018 if i%2==0 else 0))],[.010,.002],'ouro',cor(c,.9,1),8),m.bola(a*1.09*math.cos(x),b*1.09*math.sin(x),.072+(.018 if i%2==0 else 0),.0065,'ouro',cor(c,.9,1),seg=8),m.bola(a*1.055*math.cos(x+.31),b*1.055*math.sin(x+.31),.013,.0055,'seda','#a01828',seg=8)) for i,x in enumerate([-1.571+.628*i for i in range(10)])]
    elif t=='halo': m.torno([(.115,h*1.45),(.122,h*1.45+.006),(.115,h*1.45+.012),(.108,h*1.45+.006),(.115,h*1.45)],'luz','#ffdf8a',32)
    elif t in('flores','galhos'): 
        for i in range(16):
            x=.393*i; m.tubo([(a*1.03*math.cos(x),b*1.03*math.sin(x),.045),(a*1.08*math.cos(x+.25),b*1.08*math.sin(x+.25),.052),(a*1.03*math.cos(x+.5),b*1.03*math.sin(x+.5),.045)],.005,'cabo',PAU,6); [m.grade(lambda u,v,x=x+.13*k:((a*1.05+.02*(u-.5)*0+.028*v)*math.cos(x+(u-.5)*.22*math.sin(v*3.14)),(b*1.05+.028*v)*math.sin(x+(u-.5)*.22*math.sin(v*3.14)),.05+.03*v*(1 if k else -.4)),2,4,'seda','#4a6a2c') for k in(0,1)]
            if t=='flores' and i%2==0: [m.bola(a*1.1*math.cos(x)+.009*math.cos(y),b*1.1*math.sin(x),.052+.009*math.sin(y),.008,'seda',[c,c2][i//2%2],seg=8) for y in[1.257*k for k in range(5)]]
        if t=='galhos': [m.tubo([(sx*a*.8,0,h*.5),(sx*a*1.3,.02,h*1.1),(sx*a*1.2,.03,h*1.7),(sx*a*1.6,.04,h*2.2)],[.013,.010,.007,.002],'cabo',PAU) or m.tubo([(sx*a*1.27,.02,h*1.3),(sx*a*1.75,-.02,h*1.5),(sx*a*1.9,-.03,h*1.85)],[.008,.006,.001],'cabo',PAU) for sx in(-1,1)]
def pena(m,p,q,c): 
    p,q=Vector(p),Vector(q); M_=(p+q)/2+Vector((.03,0,.05)); m.tubo([p,M_,q],[.003,.002,.0008],'dentefosco',OSSO,6)
    def f(u,v): x=p*(1-v)**2+M_*2*v*(1-v)+q*v*v; w=.028*math.sin(math.pi*min(1,v*.92+.06))**.7; return (x.x+(u-.5)*w*.6,x.y-(u-.5)*w*1.2,x.z+(u-.5)*w*1.0)
    m.grade(f,4,12,'seda',c); m.grade(f,4,12,'seda',c,dentro=True)
CAB={'curto':['short02','short04'],'espetado':['short04','short03'],'medio':['short03','bob02','short01'],'longo':['long01','bob01'],'calvo':[],'coque':['rehmanpolanski_hair_bun_brown'],'marias':['braid01'],'grisalho_solto':['long01'],'rabo':['ponytail01'],'moicano':['short04'],'careca':[],'tranca':['braid01'],'trancas_afro':['afro01']}
def casco(s,H,mat,c,esp):   # touca justa: a própria cabeça acima da testa
    m=Peca(s,'cabeca',H['c']); a,b,h=H['rx']+esp,H['ry']+esp,H['rz']+esp; m.grade(lambda u,v:(a*math.cos(6.2832*u)*math.cos(1.571*v),b*math.sin(6.2832*u)*math.cos(1.571*v)+.012*v,h*math.sin(1.571*v)*1.02),28,12,mat,c,uv=(.6,.25))
Gente.casco=casco
def cabeca_de(g):   # centro e tamanho do crânio (na altura da testa)
    m=(g.WM[:,NM.index('cabeca')]>.8)&np.isin(np.arange(19158),np.unique([i for f,x in zip(base()[2],base()[4]) if x=='body' for i in f])); P=g.V[m]; topo=P[:,2].max(); olho=g.J['eye.L'][2]; z=olho+.028; q=P[(abs(P[:,2]-z)<.012)]; q2=q[abs(q[:,0])<.02]; c=np.array([0,(q2[:,1].min()+q2[:,1].max())/2,z]); return dict(c=c,rx=abs(q[:,0]).max(),ry=(q2[:,1].max()-q2[:,1].min())/2,rz=topo-z,olho=olho,frente=q2[:,1].min())
def barba_(g,H,c,tam):
    Vb,T,F,FT,G=base(); bo=np.mean([g.J[b] for b in('oris01','oris02','oris05','oris06') if b in g.J],0); r=random.Random(5); L={0:.012,1:.032,2:.085,3:.17}.get(tam,.05); V=[];FF=[];U=[];W=[]; can=[]
    q=np.array([x for x,y in zip(F,G) if y=='body' and len(x)==4]); ce=g.V[q].mean(1); no=g.N[q].mean(1); xb,zb=ce[:,0],ce[:,2]-bo[2]; fr=ce[:,1]-bo[1]
    ok=(g.classe[q[:,0]]==7)&(zb<.030)&(zb>-.075)&(fr<.085)&(no[:,1]<.45)&~((abs(xb)<.030)&(abs(zb)<.0085)&(fr<.02))&~((zb>.0)&(abs(xb)>.028)&(abs(xb)<.058))&~((zb<-.03)&(fr>.055))
    ar=np.linalg.norm(np.cross(g.V[q[:,2]]-g.V[q[:,0]],g.V[q[:,3]]-g.V[q[:,1]]),axis=1)*ok; idx=np.nonzero(ok)[0]
    if not len(idx): return
    pr=ar[idx]/ar[idx].sum(); rg=np.random.default_rng(3); pick=rg.choice(idx,size=760,p=pr)
    for k,i in enumerate(pick):
        a,b=rg.random(2); v=q[i]; P=(g.V[v[0]]*(1-a)+g.V[v[1]]*a)*(1-b)+(g.V[v[3]]*(1-a)+g.V[v[2]]*a)*b; n=no[i]/np.linalg.norm(no[i]); w=g.W[v].mean(0)
        l=L*rg.uniform(.7,1.15)*(1 if zb[i]<-.012 else .42 if zb[i]<.012 else .32)*(1 if abs(xb[i])<.05 else .5); d=n*.55+np.array([-xb[i]*3*(tam>1),-.12,-1.0]); d/=np.linalg.norm(d); s=np.cross(d,n); s/=np.linalg.norm(s)+1e-6; s=s*(.0055+.055*l)
        n0=len(V)
        for t in(0,.5,1.): o=P+n*.0008+d*l*t+n*(.35*l*t*(1-t)); V+=[o-s*(1-.35*t),o+s*(1-.35*t)]; W+=[w,w]
        FF+=[[n0,n0+1,n0+3,n0+2],[n0+2,n0+3,n0+5,n0+4]]; U+=[[(0,1),(1,1),(1,.5),(0,.5)],[(0,.5),(1,.5),(1,0),(0,0)]]
    g.parte('barba-fios',V,FF,U,np.array(W),fio(c)); s=set(q[ok].ravel().tolist()); g.sombra_barba=(s,c)
def correia(g,mat,c,larg=.05,lado=1,esp=.006,fivela=True):   # correia atravessada no peito, do ombro ao quadril, por fora de tudo
    J=g.J; br=[j for j,b in enumerate(g.B) if any(x in b for x in('arm','wrist','hand','finger','metacarpal'))]; P=np.concatenate([q['v'][q['w'][:,br].sum(1)<.55] for q in g.partes if isinstance(q['w'],np.ndarray) and q['w'].ndim==2]); zo=J['upperarm01.L'][2]; zc=g.cintura; zm=(zo+.05+zc-.03)/2; xs=.125; inc=lado*(zo+.05-zc+.03)/2/xs/1.35
    k=(P[:,2]>zc-.10)&(P[:,2]<zo+.10)&(np.abs(P[:,0])<.21); P=P[k]; cy=float((P[:,1].min()+P[:,1].max())/2); n=48; A=np.linspace(-math.pi,math.pi,n,endpoint=False); R_=np.zeros(n); an=np.arctan2(P[:,1]-cy,P[:,0]); rr=np.hypot(P[:,0],P[:,1]-cy)
    zp=np.clip(zm+inc*P[:,0]*1.,zc-.03,zo+.05)
    for i,a in enumerate(A): d=np.abs((an-a+math.pi)%(2*math.pi)-math.pi); q=(d<.2)&(np.abs(P[:,2]-zp)<.05); R_[i]=rr[q].max() if q.any() else 0
    R_=np.where(R_<.05,np.median(R_[R_>.05]),R_)
    for _ in range(5): R_=np.maximum(R_*.99,(np.roll(R_,1)+2*R_+np.roll(R_,-1))/4)
    R_+=.005
    def f(u,v): u=1-u; i=u*n; j=int(i)%n; t=i-int(i); q=R_[j]*(1-t)+R_[(j+1)%n]*t+(0,esp,esp,0)[min(3,int(v*3+.01))]; a=-math.pi+u*2*math.pi; x=q*math.cos(a); z=min(zo+.06,max(zc-.05,zm+inc*x)); return (x,cy+q*math.sin(a),z+(v-.5)*larg)
    g.solta(mat,c,f,n,3,lambda v,p:(lambda k:{'spine05':1-k,'spine02':k})(min(1,max(0,(p[2]-zc)/(zo-zc)))),(1.2,larg),False)
    if fivela: m=Peca(g,'peito',f(.75,.5)); m.entra(ry=-lado*40); m.caixa(0,-.004,-.03,.062,.010,.06,'ouro',OURO,.2); m.caixa(0,-.009,-.016,.034,.008,.032,'couro','#2a1a10',.2); m.sai()
def couraca(g,p,zc,zp,zq):   # peitoral trabalhado: friso dourado, quilha, placas no quadril e joelheira
    M,mc=metal_de(p['peito']); D=('ouro',OURO); g.casca(*D,.039,tronco=(zp-.066,zp-.046),alisa=9,cobre=False)
    y=lambda z:g.frente(z)-.043; m=Peca(g,'peito',(0,0,0)); H_=zp-zc
    m.tubo([(0,y(zc+.02)-.006,zc+.02),(0,y(zc+H_*.45)-.010,zc+H_*.45),(0,y(zc+H_*.72)-.004,zc+H_*.72)],.007,*D,6)
    z=zc+H_*.60; m.entra(0,y(z)-.012,z); m.perfil_([( -.050,.0),(0,-.062),(.050,.0),(0,.062)],.012,*D); m.perfil_([(-.030,0),(0,-.038),(.030,0),(0,.038)],.022,'esmalte' if False else 'couro',cor(p.get('capa') or p.get('roupa') or '#7a2a2a',1,1)); m.sai()
    c2=cor(p.get('capa') or p.get('cachecol') or p.get('roupa') or '#6a2a2a')
    for i,(a,b,e) in enumerate(((zc-.105,zc-.045,.040),(zc-.17,zc-.095,.034))): g.casca(M,mc,e,grupo='helper-skirt',tudo=True,tronco=(a,b),cobre=False,infla=0); g.casca(*D,e+.006,grupo='helper-skirt',tudo=True,tronco=(a,a+.010),cobre=False,infla=0)
    g.casca(M,mc,.040,perna=(.90,1.10),alisa=8,cobre=False); g.casca(*D,.043,perna=(.90,.925),alisa=4,cobre=False); g.casca(*D,.043,perna=(1.075,1.10),alisa=4,cobre=False); g.casca(*D,.030,perna=(1.13,1.155),alisa=4,cobre=False)
    g.casca(*D,.030,braco=(1.22,1.25),alisa=4,cobre=False); g.casca(*D,.030,braco=(1.86,1.9),alisa=4,cobre=False); g.casca(M,mc,.034,braco=(.93,1.08),alisa=6,cobre=False)
def bolsas(g,zc,r,n=2):   # bolsinhas, frasco e rolo presos no cinto
    y0=g.frente(zc); 
    for k,(x,rz) in enumerate(((.115,38),(-.125,-42),(.155,85))[:n]):
        m=Peca(g,'tronco',(x,y0+(.035 if abs(x)<.13 else .10),zc-.105)); m.entra(rz=rz); c=cor(['#6a4226','#7a5230','#553420'][k]); m.caixa(0,-.030,0,.078,.050,.082,'couro',c,.25); m.caixa(0,-.036,.046,.086,.058,.042,'couro',cor(esc('#6a4226',.72)),.25); m.caixa(0,-.066,.040,.018,.008,.022,'ouro',OURO,.2); m.sai()
def humano_real(i,p):
    est=conjuntos.de(i,p); p=dict(p); p.update((est or {}).get('ficha',{})); (est and [p.pop(k,None) for k in('ombreira','espinhos','capa','saia','barra','frente','colete','peito','cachecol','gola','faixa','manga','manga_larga','avental','arregaca')]); sem=re.sub(r'_(IDLE|WALK|PRAY|SPEECH|INSIDE|OUTSIDE|TAKING|LEAVING|KNIFE|TANS|FEATHER|SPINS|FORJA|ORDENS|NO_SADOW|ARREMESSA|OLHANDO|ACENANDO|ESPANTADO)(?=_)','',i); r=random.Random(sem); cb=p.get('cabelo') or ('careca','#4a3626'); cab=p.get('cab','normal'); fem=(bool(FEM.search(i)) or cb[0] in('marias','coque')) and not p.get('barba') and cab in('normal','elfo','vampiro'); crian=bool(CRI.search(i)); velho=(bool(VELHO.search(i)) or cb[0]=='grisalho_solto')
    pele=p.get('pele','#e8b890'); lum=sum(C(pele))/765; h,sa,_=colorsys.rgb_to_hsv(*[x/255 for x in C(pele)]); humana=(.02<h<.12 and sa>.15) and cab in('normal','elfo','vampiro'); extra=[]; musc=.25; peso=(p.get('gordo',1)-1)*2.2; alt=0
    if re.search(r'GUERREIRO|TANK|BERSERK|ESPADACHIM|KNIGHT|VIKING|GUARD|FERREIRO|LUMBER|FIGHTER|ORC|DEMONIO|SAMURAI|ARMEIRO',i): musc=.75; alt=.25
    if re.search(r'MAGO|MAGE|BRUXO|WARLOCK|PRIEST|MON\dK|CLERIC|LIBRAR',i): musc=-.1
    if cab=='orc': extra=[('chin/chin-prominent-incr',.9),('chin/chin-width-incr',.9),('nose/nose-scale-horiz-incr',.8),('head/head-square',.6),('forehead/forehead-nubian-decr',.6),('neck/neck-scale-horiz-incr',.8),('l-ear','')]; musc=1.; alt=.5
    if cab=='goblin': extra=[('nose/nose-scale-depth-incr',1.),('nose/nose-scale-vert-incr',.8),('chin/chin-prominent-incr',.8),('head/head-invertedtriangular',.8)]; musc=.1; alt=-1.
    if cab in('orc','goblin','elfo','vampiro','demonio','kobold','lagarto'): extra=[x for x in extra if x[0]!='l-ear']+[(f'ears/{l}-ear-shape-pointed',1.) for l in 'lr']+([(f'ears/{l}-ear-scale-incr',1.) for l in 'lr']+[(f'ears/{l}-ear-wing-incr',.8) for l in 'lr'] if cab in('goblin','orc','elfo') else [])
    if cab=='zumbi': extra=[('head/head-fat-decr',1.),('cheek/l-cheek-volume-decr',1.),('cheek/r-cheek-volume-decr',1.)]; musc=-.4; peso=-.6
    raca='african' if humana and lum<.42 else 'asian' if 'SAMURAI' in i or 'NINJA' in i else 'caucasian'; idade='child' if crian else 'old' if velho else 'young'
    g=Gente(sem,fem,idade,musc,max(-1,min(1,peso+r.gauss(0,.12))),alt+r.gauss(0,.18),((raca,1.),),1.,extra); J=g.J; H=cabeca_de(g); zq=J['upperleg01.L'][2]; zc=J['spine04'][2]+.0; zp=J['neck01'][2]; zo=J['upperarm01.L'][2]; g.H=H; g.cintura=zc-.012
    nu=p.get('nu') or (p.get('ossos_')); R=p.get('roupa'); saia=p.get('saia'); arm=p.get('peito'); metal=bool(p.get('ombreira')) and not saia; tec='seda' if re.search(r'NOB|ARISTOC|GUEST|MITRA',i) else r.choice(['linho','linho','la']); hero=i.startswith('CHR') or 'GUARD' in i or 'FIGHT' in i or 'KNIGHT' in i
    aut=not nu and cab in('normal','elfo','vampiro') and not est; rico=hero or saia or re.search(r'NOB|ARISTOC|LIDER|MITRA|MAREN|MAGO|CAP_',i)
    if aut:
        A=['#d8b56a','#e6dcc0','#b5532e','#3f6078','#7c8a46']; p.setdefault('barra','#c79a3e' if rico else r.choice(A)) if saia else 0
        if saia and not p.get('frente'): p['frente']=r.choice(['#e6dcc4','#c79a3e','#8a3026','#2f4a62'])
        if not saia and not arm and not p.get('colete') and not p.get('avental'): p['colete']=r.choice(['#5a3a24','#4a4038','#6b4a2c','#3d3a34','#6a3426']); p.setdefault('manga',r.choice(['#e2d6ba','#d2c3a0','#cfc6b8'])); p['arregaca']=not hero
        if not arm and not p.get('gola') and not p.get('capuz') and not p.get('cachecol') and not p.get('capa') and r.random()<.55: p['cachecol']=r.choice(['#a83e2a','#c08a34','#3f6078','#6f7c3c'])
    g.enxuga=.38 if hero else .55
    if est: R=est.get('baixo') or (mix(est['tecido'],'#2a2a34',.45) if est['tipo'] in('placa','pano') else mix(est['tecido'],'#d8c8a4',.35))
    cr=cor(R or '#7a6a58'); cc=cor(p.get('calca') or esc(R or '#7a6a58',.6),.6,.62); bo=cor(p.get('bota') or COURO,.7,.8) if not(est and est['tipo']=='placa') else esc(est['metal'][1],.62); z0=None
    # ---- pernas e pés
    if not nu or (p.get('calca') and not p.get('ossos_')):
        curta=saia and p.get('saia_h',.04)<.2
        if est and est['tipo']=='pano': g.casca('la',cc,.009,perna=(1.05,1.72),alisa=3,dobra=.006); cl=g.classe; ok=(((cl==3)|(cl==4))&(g.t<1.1))|((cl==0)&(g.V[:,2]<zc-.06)); g.cobre|=np.array([y=='body' and ok[q].all() for q,y in zip(base()[2],base()[4])])
        elif not saia or not curta: g.casca('la' if tec!='seda' else 'linho',cc,.009,perna=(None,1.72),tronco=(None,zc+.02),alisa=3,dobra=.006,semente=r.random()*50)
        g.proxy('shoes_shoes01','bota-shoes01',bo)
        if not saia: g.casca('couro',bo,.013,perna=(1.28 if hero else 1.5,1.90),alisa=5,dobra=.004); g.casca('couro',cor(esc(bo,.8),1,1),.018,perna=(1.28 if hero else 1.5,1.36 if hero else 1.56),alisa=3,cobre=False)
        if metal: g.casca(metal_de(p['ombreira'])[0],metal_de(p['ombreira'])[1],.024,perna=(1.12,1.84),alisa=9,cobre=False); j=0
    elif p.get('tanga'):
        tc=p['tanga'] if isinstance(p['tanga'],str) or isinstance(p['tanga'][0],(int,float)) else p['tanga'][0]; g.casca('couro',cor(tc),.012,perna=(None,.16),tronco=(None,zc-.03),alisa=3,dobra=.004); g.casca('couro',cor(esc(tc,.85)),.02,grupo='helper-skirt',tudo=True,tronco=(zq-.24,zc-.03),dobra=.012,cobre=False)
    # ---- tronco e braços
    if not nu:
        mg=p.get('manga'); lar=p.get('manga_larga'); longa=p.get('manga_longa',1); t1=1.93 if longa else .62; t1=1.18 if p.get('arregaca') and longa else t1
        z_aba=zq-.30 if not saia else max(.03,p.get('saia_h',.04)*1.6)
        cs=cor(saia) if saia else cr
        g.casca(tec,cr,.013,braco=(None,t1),tronco=(zc-.03,None),alisa=5,dobra=.007,boca=.085 if lar else 0.,semente=r.random()*50)
        if mg: g.casca(tec,cor(mg),.018,braco=(.2,t1-.01),alisa=5,dobra=.007,cobre=False)
        if not est: g.casca(tec,cs,.016,grupo='helper-skirt',tudo=True,tronco=(z_aba,zc+.03),dobra=.020 if saia else .012,infla=.4,cobre=False,semente=r.random()*50)
        if saia: b=cor(p.get('barra') or esc(saia,.75)); g.casca('seda',b,.021,grupo='helper-skirt',tudo=True,tronco=(z_aba,z_aba+.055),dobra=.020,infla=.4,cobre=False,semente=0) if p.get('barra') else 0; cl=g.classe; zc_=g.V[:,2]; ok=((cl==3)|(cl==4)|(cl==0))&(zc_>z_aba+.08)&(zc_<zc); g.cobre|=np.array([y=='body' and ok[q].all() for q,y in zip(base()[2],base()[4])])
        if aut:
            T=('ouro',OURO) if rico else ('couro',cor('#5a3a22')) ; g.casca(*T,.0225 if mg else .0175,braco=(t1-.055,t1+.004),alisa=3,cobre=False) if not lar else g.casca('seda',cor(p.get('barra') or '#c79a3e'),.018,braco=(t1-.07,t1),alisa=3,boca=.085,cobre=False)
            if not saia: g.casca(tec,cor(p.get('barra') or (OURO if rico else esc(R or '#7a6a58',.55))),.021,grupo='helper-skirt',tudo=True,tronco=(z_aba,z_aba+.026),dobra=.012,infla=.4,cobre=False,semente=0)
            if saia:   # sobretudo por cima da túnica: mais curto, aberto na cor da ficha, com barra
                g.casca(tec,cor(esc(saia,.72)),.026,tronco=(zc-.02,zp-.05),alisa=8,cobre=False,braco=(None,.42)); g.casca('ouro',OURO,.029,braco=(.40,.43),alisa=3,cobre=False); g.casca('ouro',OURO,.030,tronco=(zp-.066,zp-.05),alisa=5,cobre=False)
        if p.get('cinto',1) and not est: fr_=g.anel('couro',cor(p.get('corcinto','#4a3020')),zc-.036,zc+.012,folga=.010 if arm else 0); f=Peca(g,'tronco',(0,fr_-.004,zc-.036)); f.entra(rx=0); f.caixa(0,0,.0,.052,.008,.048,'ouro',OURO,.2); f.caixa(0,-.004,.010,.030,.008,.028,'couro','#2a1a10',.2); f.sai(); (f.entra(.11,.045,-.055,rz=35),f.caixa(0,0,0,.065,.035,.075,'couro',cor(COURO),.22),f.caixa(0,-.004,.045,.070,.036,.036,'couro',cor(esc(COURO,.8)),.25),f.sai()) if not saia else 0
        if p.get('luva'): p['luva']=mix(p['luva'],COURO,.55); g.casca('couro',cor(p['luva']),.0035,grupo='body',braco=(1.55,None),mao=True,alisa=0); None if est else g.casca('couro',cor(esc(p['luva'],.85)),.021,braco=(1.45,1.93),alisa=4,cobre=False)
        elif hero and not lar and longa and not est: g.casca('couro',cor(COURO),.019,braco=(1.30,1.9),alisa=5,cobre=False)
        if p.get('colete'):
            g.casca('couro',cor(p['colete']),.026,tronco=(zc-.02,zp-.055),alisa=6,cobre=False,braco=(None,.10)); g.casca('couro',cor(mix(p['colete'],'#e0b878',.35)),.029,tronco=(zp-.070,zp-.055),alisa=5,cobre=False); y_=g.frente(zc+.12)-.034; m=Peca(g,'peito',(0,0,0)); z9=zc+.05
            while z9<zp-.12: y9=g.frente(z9)-.033; m.tubo([(-.030,y9,z9+.012),(0,y9-.006,z9),(.030,y9,z9+.012)],.0042,'couro','#d8c090',5); m.tubo([(-.030,y9,z9-.006),(0,y9-.007,z9+.006),(.030,y9,z9-.006)],.0042,'couro','#d8c090',5); z9+=.042
        if p.get('avental'): g.casca('linho',cor(p['avental']),.03,tronco=(zc-.02,zo-.10),alisa=9,cobre=False) if False else 0; g.avental(cor(p['avental']),zc,zo,zq)
        if p.get('frente'): g.avental(cor(p['frente']),zc,zo,zq,.075,z_aba+.02,'seda')
        if p.get('faixa') or p.get('cachecol'): g.manto(H,cor(p.get('faixa') or p['cachecol']),.05,'la')
        if p.get('gola'): g.manto(H,cor(p['gola']),.035,'seda')
    if arm and metal:
        M,mc=metal_de(arm); g.casca('malha','#9aa0a6',.021,braco=(None,.55),tronco=(zc-.05,None),alisa=5,cobre=False); g.casca(M,mc,.034,tronco=(zc-.005,zp-.05),alisa=22,cobre=False); g.casca('malha','#9aa0a6',.027,grupo='helper-skirt',tudo=True,tronco=(zq-.12,zc+.0),cobre=False,dobra=.004)
        g.casca(M,mc,.024,braco=(1.22,1.9),alisa=9,cobre=False); couraca(g,p,zc,zp,zq)
    elif arm: g.casca('couro',cor(arm),.022,tronco=(zc-.0,zp-.05),alisa=10,cobre=False,braco=(None,.12))
    if aut and not p.get('avental'):
        if (arm and not metal) or p.get('aljava') or p.get('mochila') or (not saia and r.random()<.55): correia(g,'couro',cor('#5a3820'),.046,r.choice([1,-1]))
        if not (arm and metal): bolsas(g,zc,r,r.choice([1,2,2]) if not saia else 1)
    # ---- cabeça
    olhos={'azul':'blue','verde':'green','cinza':'grey','castanho':'brown'}; ol=p.get('olho'); on=r.choice(['brown','brown','darkbrown','blue','green','grey'])
    g.proxy('eyes_low-poly','olholuz-x' if p.get('brilha') and ol else 'olho-'+('ice' if not humana else on),cor(ol,.9,1) if p.get('brilha') and ol else ('#ffffff' if humana else cor(ol or '#c8b040')))
    tapado=p.get('capuz') or (p.get('elmo') and p['elmo'][0]!='aberto') ; pc=cb[1] if cb[0]!='careca' else '#4a3626'
    if velho and not p.get('capuz'): pc=mix(pc,'#b8b4ac',.7)
    if cab!='zumbi': g.proxy(f'eyebrows_eyebrow{(3,5,8)[r.randrange(3)] if fem else (1,2,6)[r.randrange(3)]:03d}',f'sobr-eyebrow{0:03d}',cor(esc(pc,.6),.8,.7)); g.partes[-1]['mat']='sobr-eyebrow%03d'%g_ult(g)
    g.proxy('eyelashes_eyelashes01','cilio-eyelashes01','#181010')
    if cb[0] in CAB and CAB[cb[0]] and not(est and p.get('elmo')) and not(p.get('elmo') and p['elmo'][0]!='aberto') and not p.get('capuz'):
        L=CAB[cb[0]]; n=r.choice(L); n='short03' if n=='long01' and not fem and False else n; justo=p.get('chapeu') and p['chapeu'][0] in('mago','gorro','palha','pescador','bruxa','mosqueteiro','boina','arqueiro'); n={'short04':'short02'}.get(n,n) if justo else n; g.proxy('hair_'+n,'cabelo-'+n,fio(pc),desl=-.035 if justo else 0)
    if p.get('barba'): b=p['barba']; b=b if isinstance(b,tuple) else (b,); barba_(g,H,mix(b[0],'#b8b4ac',.5) if velho else b[0],b[1] if len(b)>1 else 1)
    elif not fem and humana and r.random()<.35 and not crian and not p.get('capuz') and not est: barba_(g,H,pc,0)
    if p.get('capuz'): g.capuz(H,cor(p['capuz']),tec if tec!='seda' else 'la',bool(est))
    pn=f"{'young' if crian else idade}_{raca}_{'female' if fem else 'male'}"; tp='#d8d2ce' if humana else cor(pele,1.0,1.15); tp=mix(tp,'#c8c4d8',.5) if cab=='vampiro' else tp
    if humana and raca=='caucasian' and lum<.6: tp=mix('#ffffff',pele,.55)
    g.pele(pn,tp)
    if hasattr(g,'sombra_barba'): pass
    # ---- pose e peças duras
    g.posar(fechada=(bool(p.get('arma')),bool(p.get('arma2')))); d=g.JP['head']-J['head']; H=dict(H); H['c']=H['c']+d
    feito=armadura.vestir(g,H,i,p,est) if est else ()
    if p.get('elmo') and 'elmo' not in feito: elmo_(g,H,p['elmo'][0],p['elmo'][1],p['elmo'][2] if len(p['elmo'])>2 else OURO)
    if p.get('chapeu') and p['chapeu'][0]: chapeu_(g,H,p['chapeu'][0],p['chapeu'][1],p['chapeu'][2] if len(p['chapeu'])>2 else None)
    if p.get('chifres'): chifre(g,H,*p['chifres'][:2])
    if p.get('mascara'): m=Peca(g,'cabeca',H['c']); m.grade(lambda u,v:((H['rx']+.004)*math.cos(math.pi*u)*(1-.12*v),-(H['ry']+.018-.008*v)*math.sin(math.pi*u),-.05-.075*v),20,6,'linho',cor(p['mascara']),dentro=True)
    if p.get('ombreira'): ombreiras(g,p)
    if p.get('capa'): capa(g,H,cor(p['capa']),zo,tec)
    if p.get('mochila'): m=Peca(g,'peito',(0,.0,0)); y=g.costas(zc+.2)+.10; m.caixa(0,y,zc+.02,.30,.16,.34,'couro',cor(p['mochila']),.2); m.caixa(0,y+.09,zc+.06,.2,.05,.16,'couro',cor(esc(p['mochila'],.85)),.25)
    if p.get('aljava'): m=Peca(g,'peito',(.06,g.costas(zo-.15)+.055,zc+.10)); m.entra(ry=24); m.torno([(0,0),(.042,.0),(.048,.03),(.05,.38),(.054,.385),(.054,.40),(.044,.40)],'couro',cor(p['aljava']),16); [(m.tubo([(x,y_,.2),(x*1.1,y_*1.1,.50+z)],.003,'cabo',PAU,6),[m.grade(lambda u,v,a=a:(x*1.1+.016*u*math.cos(a)*(1-abs(v-.5)),y_*1.1+.016*u*math.sin(a)*(1-abs(v-.5)),.42+z+.075*v),1,4,'seda',c) for a in(0,2.09,4.19)]) for x,y_,z,c in((-.02,0,.02,'#d8d0c0'),(.02,.012,0,'#a03028'),(0,-.02,.035,'#d8d0c0'),(.012,-.012,-.01,'#a03028'))]; m.sai()
    if p.get('tapaolho'): m=Peca(g,'cabeca',(J['eye.L'][0]+d[0],J['eye.L'][1]+d[1]-.014,J['eye.L'][2]+d[2])); m.bola(0,0,0,.022,'couro','#15100c',ry=.008,rz=.019); m=Peca(g,'cabeca',H['c']); m.torno([(1.0,-.012),(1.012,-.006),(1.0,.0)],'couro','#15100c',28,H['rx'],H['ry'])
    if cab in('orc','demonio','goblin','vampiro'): k={'orc':1.5,'demonio':1.2,'goblin':.9,'vampiro':.6}[cab]; o=np.mean([g.JP[b] for b in('oris01','oris05')],0); y0=g.J['oris05'][1]; m=Peca(g,'mandibula' if cab!='vampiro' else 'cabeca',(0,g.frente_boca()+d[1]+.004,o[2])); sg=1 if cab!='vampiro' else -1; [m.tubo([(sx*.017*k,0,-.004*sg),(sx*.020*k,-.006*k,.008*k*sg),(sx*.019*k,-.007*k,.020*k*sg)],[.0036*k,.003*k,.0004],'dentefosco','#e4d8b8',8) for sx in(-1,1)]
    for k,mao in(('arma','d'),('arma2','e')):
        if p.get(k) and k not in feito: a=p[k]; arma(g,a[0],(a[1] or FERRO) if len(a)>1 else FERRO,a[2] if len(a)>2 else OURO,p,mao)
    return g
def g_ult(g): return int(re.search(r'(\d{3})',_ult[0]).group(1))
_ult=['']
_px=Gente.proxy
def _proxy(s,n,*a,**k): _ult[0]=n; return _px(s,n,*a,**k)
Gente.proxy=_proxy
def frente(s,z): m=(abs(s.V[:,2]-z)<.03)&(abs(s.V[:,0])<.04)&(s.classe==0); return float(s.V[m][:,1].min())
def costas(s,z): m=(abs(s.V[:,2]-z)<.03)&(abs(s.V[:,0])<.05)&(s.classe==0); return float(s.V[m][:,1].max())
def frente_boca(s): z=s.J['oris05'][2]; m=(abs(s.V[:,2]-z)<.02)&(abs(s.V[:,0])<.02)&(s.classe==7); return float(s.V[m][:,1].min())
Gente.frente=frente; Gente.costas=costas; Gente.frente_boca=frente_boca
def solta(s,mat,c,f,nu,nv,pesos,uv,dupla=True):   # pano solto na pose A: f(u,v) → ponto ; pesos(v,ponto) → {osso do MH: peso}
    V=[f(i/nu,j/nv) for j in range(nv+1) for i in range(nu+1)]; w=nu+1; F=[];U=[]; W=np.zeros((len(V),len(s.B)),np.float32)
    for k,p in enumerate(V):
        for b,x in pesos((k//w)/nv,p).items(): W[k,s.ix[b]]+=x
    for j in range(nv):
        for i in range(nu): q=[j*w+i,(j+1)*w+i,(j+1)*w+i+1,j*w+i+1]; F.append(q); U.append([((k%w)/nu*uv[0],(k//w)/nv*uv[1]) for k in q])
    s.parte(mat,V,F,U,W,c)
    if dupla: s.parte(mat,V,[q[::-1] for q in F],[u[::-1] for u in U],W,esc(c,.75))
def avental(s,c,zc,zo,zq,larg=.15,z1=None,mat='linho'):
    z0=zo-.09 if mat=='linho' else zc+.0; z1=z1 if z1 is not None else zq-.36; from mathutils import noise
    def f(u,v): z=z0+(z1-z0)*v; x=(u-.5)*2*larg*(1 if z<zc else .72+.28*max(0,min(1,(z0-z)/max(.01,z0-zc)))); y=(s.frente(z) if z>zq else s.frente(zq)-.05*min(1,(zq-z)/.5))-.036-.02*(z<zc)*min(1,(zc-z)*8)+x*x*1.6; return (x,y-.006*noise.noise(Vector((x*12,0,z*4))),z)
    s.solta(mat,c,f,10,22,lambda v,p:{'spine03':1.} if p[2]>zc else (lambda k:{'root':1-k*.8,'upperleg01.L':k*(.4+(p[0]>0)*.0),'upperleg01.R':k*.4})(min(1,(zc-p[2])/.3)),(larg*2,z0-z1))
def anel(s,mat,c,z0,z1,n=56,folga=0.):   # cinto: volta que passa por fora de toda a roupa já vestida naquela altura; devolve o y da frente
    P=[]
    br=[j for j,b in enumerate(s.B) if any(x in b for x in('arm','wrist','hand','finger','metacarpal','clavicle','shoulder'))]
    for q in s.partes:
        v=q['v']; k=(v[:,2]>z0-.03)&(v[:,2]<z1+.03)
        if k.any(): k&=q['w'][:,br].sum(1)<.3; P.append(v[k])
    P=np.concatenate(P); cy=float((P[:,1].min()+P[:,1].max())/2); an=np.arctan2(P[:,1]-cy,P[:,0]); r=np.hypot(P[:,0],P[:,1]-cy); A=np.linspace(-math.pi,math.pi,n,endpoint=False); R_=np.zeros(n)
    for i,a in enumerate(A): d=np.abs((an-a+math.pi)%(2*math.pi)-math.pi); R_[i]=(r*(d<.16)).max()
    R_=np.where(R_<.05,np.median(R_),R_)
    for _ in range(6): R_=np.maximum(R_*.995,(np.roll(R_,1)+2*R_+np.roll(R_,-1))/4)
    R_+=.0035+folga; fr=int(np.argmin(np.abs(A+math.pi/2)))
    def f(u,v): u=1-u; i=u*n; j=int(i)%n; t=i-int(i); rr=R_[j]*(1-t)+R_[(j+1)%n]*t; e=(0,.004,.004,0)[min(3,int(v*3+.01))]; a=-math.pi+u*2*math.pi; return ((rr+e)*math.cos(a),cy+(rr+e)*math.sin(a),(z0,z0+.003,z1-.003,z1)[min(3,int(v*3+.01))])
    s.solta(mat,c,f,n,3,lambda v,p:{'spine05':.5,'root':.5},(.9,.05),False); return cy-R_[fr]-.004
def manto(s,H,c,esp,mat):   # cachecol / gola em volta do pescoço
    n=s.J['neck01']; b=s.J['neck02']; from mathutils import noise
    def f(u,v): a=6.2832*u; k=6.2832*v; r=.078+esp*.45*math.cos(k)+.006*noise.noise(Vector((math.cos(a)*2,math.sin(a)*2,v*6))); return (r*math.cos(a)*1.05,n[1]+.005+r*math.sin(a),n[2]+.035+esp*.75*math.sin(k)-.02*math.sin(a)*-1*.8)
    s.solta(mat,c,f,28,10,lambda v,p:{'neck01':.6,'spine01':.4},(.5,esp*4),False)
def capuz(s,H,c,mat,curto=False):
    from mathutils import noise; o=H['c']; k0=.012 if curto else 0; a,b=H['rx']+.028+k0,H['ry']+.030+k0; h=H['rz']+.035+k0; zo=s.J['upperarm01.L'][2]; za=o[2]-(zo-.035)
    def ponto(ab,v):   # ab: volta da cabeça (0 e 1 = frente); v: 0 topo → 1 ombros
        an=-math.pi/2+ab*6.2832; k=min(1,v/.45)
        if v<.45: r=math.sin(k*1.571); z=h*math.cos(k*1.571); x,y=a*r*math.cos(an),b*r*math.sin(an)+.02*(1-k)
        else: k=(v-.45)/.55; q=k**1.7; x=(a*(1-.10*math.sin(k*3.14))+((.150 if curto else .225)-a)*q)*math.cos(an); y=(b*(1-.06*math.sin(k*3.14))+((.118 if curto else .155)-b)*q)*math.sin(an)+.03*q; z=-za*k
        if curto and v<.62: q_=max(0,1-abs(v-.18)/.40)*max(0,-math.cos(6.2832*ab)*1.0)**1.5; y+=.060*q_; z+=.012*q_   # bico do capuz para trás
        y-=(.052 if curto else .03)*max(0,1-min(ab,1-ab)*6)*(1 if z>-.14 else 0)*min(1,v/.3); d=.10*(.03+k*.05)*(noise.noise(Vector((x*14,y*14,z*5)))+.5*math.cos(an*9+z*6)*max(0,v-.45)); return (o[0]+x*(1+d),o[1]+y*(1+d),o[2]+z)
    def abre(v):   # meia abertura do rosto em cada altura (oval, sem degraus)
        z=(h*math.cos(min(1,v/.45)*1.571) if v<.45 else -za*(v-.45)/.55); t=(z+.052)/.098; return .215*math.sqrt(max(0,1-t*t))
    nu,nv=44,46; V=[];w=nu+1; F=[];U=[]
    for j in range(nv+1):
        v=j/nv; e=abre(v)
        for i in range(nu+1): V.append(ponto(e+(1-2*e)*i/nu,v))
    for j in range(nv):
        for i in range(nu): q=[j*w+i,(j+1)*w+i,(j+1)*w+i+1,j*w+i+1]; F.append(q); U.append([((k%w)/nu*.7,(k//w)/nv*.5) for k in q])
    W=np.zeros((len(V),len(s.B)),np.float32)
    for k,p in enumerate(V): t=max(0,min(1,(p[2]-(o[2]-.20))/.10)); t2=max(0,min(1,(p[2]-(zo-.03))/.1)); W[k,s.ix['head']]=t; W[k,s.ix['neck01']]=(1-t)*t2; W[k,s.ix['spine01']]=(1-t)*(1-t2)
    s.parte(mat,V,F,U,W,c); s.parte(mat,[(p[0]*.985,o[1]+(p[1]-o[1])*.985,p[2]-.002) for p in V],[q[::-1] for q in F],[u[::-1] for u in U],W,esc(c,.45))
    for sg in(0,nu):   # debrum em volta do rosto
        L=[V[j*w+sg] for j in range(nv+1) if abre(j/nv)>.02]; L=L[::2]
        B=[];BF=[];BU=[];BW=[]
        for k,p in enumerate(L):
            for m in range(7): an=m/6*6.2832; B.append((p[0]+.0065*math.cos(an),p[1]+.0065*math.sin(an),p[2])); BW.append(W[0]*0+np.eye(1,len(s.B),s.ix['head'],dtype=np.float32)[0] if p[2]>o[2]-.13 else np.eye(1,len(s.B),s.ix['neck01'],dtype=np.float32)[0])
        for k in range(len(L)-1):
            for m in range(6): q=[k*7+m,(k+1)*7+m,(k+1)*7+m+1,k*7+m+1]; BF+=[q,q[::-1]]; BU+=[[(x%7*.006,x//7*.02) for x in q],[(x%7*.006,x//7*.02) for x in q[::-1]]]
        s.parte('couro',B,BF,BU,np.array(BW),esc(c,.6))
Gente.anel=anel; Gente.solta=solta; Gente.avental=avental; Gente.manto=manto; Gente.capuz=capuz
def ombreiras(g,p):
    M,mc=metal_de(p['ombreira']); j=g.juntas()
    for l,sx in(('d',-1),('e',1)):
        o=np.array(j['braco_'+l]); m=Peca(g,'braco_'+l,o)
        for k in range(3): m.entra(sx*(.018+.010*k),.0,.035-.045*k,ry=sx*(14+10*k)); e=1.22-.06*k; m.grade(lambda u,v,e=e:(sx*(.092*e*math.sin(1.571*v)*math.cos(math.pi*(u-.5)) if True else 0)*1.0,.098*e*math.sin(1.571*v)*math.sin(math.pi*(u-.5)),.055*math.cos(1.571*v)-.03*v),16,7,M,mc,uv=(.25,.14),dentro=sx>0); m.tubo([(sx*.092*e*math.cos(math.pi*(u-.5)),.098*e*math.sin(math.pi*(u-.5)),-.03) for u in[i/8 for i in range(9)]],.0085,'ouro',OURO,6); m.sai()
        if p.get('espinhos'): [m.tubo([(sx*(.045+.03*i),0,.075-.03*i),(sx*(.075+.055*i),0,.17-.045*i)],[.014,.0008],*metal_de(p['espinhos']),10) for i in(0,1)]
def capa(g,H,c,zo,tec):
    j=g.juntas(); o=np.array(j['capa']); from mathutils import noise; z1=.10; z0=o[2]+.02; V=[];F=[];U=[]; nu,nv=22,20; W=[]; w=nu+1; dorso=g.costas(zo-.1)
    for k in range(nv+1):
        v=k/nv
        for i in range(nu+1): u=i/nu*2-1; la=.17+.17*v**.7; z=z0+(z1-z0)*v-.05*u*u*(1-v); y=o[1]-.045*u*u*(1-v)+max(0,.075*min(1,v*5))*1.0+.09*v+(.012+.030*v)*math.cos(u*13+v*1.2)+.012*noise.noise(Vector((u*3,v*4,1)))-.05*(1-min(1,v*6)); V.append((la*u,y,z)); t=min(1,max(0,v*5)); q=min(2,max(0,(o[2]-z)/.40-.0)); s2=min(1,q); s3=max(0,q-1); a=np.zeros(len(NM),np.float32); a[NM.index('peito')]=1-t; a[NM.index('capa')]=t*(1-s2); a[NM.index('capa2')]=t*(s2-s3); a[NM.index('capa3')]=t*s3; W.append(a)
    for k in range(nv):
        for i in range(nu): q=[k*w+i,(k)*w+i+1,(k+1)*w+i+1,(k+1)*w+i]; F.append(q); U.append([((x%w)/nu*.7,(x//w)/nv*1.3) for x in q])
    W=np.array(W); g.parte('la' if tec!='seda' else 'seda',V,F,U,W,c,True); g.parte('seda',[(x,y-.006,z) for x,y,z in V],[q[::-1] for q in F],[u[::-1] for u in U],W,esc(c,.6),True)
    m=Peca(g,'peito',(0,0,0)); [m.bola(sx*.155,o[1]-.10,z0-.02,.018,'ouro',OURO,ry=.012,seg=12) for sx in(-1,1)]
