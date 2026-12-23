# ELMOS E ARMAS TRABALHADOS dos heróis (usa a mesma chapa com friso de armadura.py). Arma: lâmina para +z, fio em y, medidas em metros na mão.
import math,numpy as np
from mathutils import Matrix,Vector
from armadura import cl,lp,ss,pi,mix,esc
def elmo(f,H,t,c,c2,M,T,lz=None):
    o=H['c']; a,b,h=H['rx']+.020,H['ry']+.024,H['rz']+.026; zb=.010; W='cabeca'
    D=lambda an,v,k=0.:o+np.array([math.cos(an)*(a+k)*math.cos(v*pi/2)**.82,math.sin(an)*(b+k)*math.cos(v*pi/2)**.82,zb+(h-zb+k)*math.sin(v*pi/2)])
    f.folha(lambda u,v:D(2*pi*u,v*.985),32,10,*M,W,friso=.004,lados='',esp=.004,verso=False,uv=(.6,.3)); fech=t in('fechado','sombrio')
    for k in range(-2,3):   # nervuras do casco
        if k==0: continue
        f.cordao([D(-pi/2+k*.62+(0 if i<9 else 0),i/10,.004) for i in range(10)],[.0055*(1-i/12) for i in range(10)],*M,W,seg=6,curva=1)
    al=.050 if t in('fechado','coroado') else .026   # crista de metal no meio
    MID=lambda q:(lambda an,v:D(an,v))(-pi/2 if q<.5 else pi/2,(q*2 if q<.5 else 2-q*2)*.999)
    def cr(u,v): q=.06+.80*u; p=MID(q); n=(p-o); n[0]=0; n/=np.linalg.norm(n); return p+n*(al*v*math.sin(min(1,u*1.6+.15)*pi/2)*(1-ss(.8,1,u)*.6)-.004)
    for sg in(1,-1): f.folha(lambda u,v,sg=sg:cr(u,v)+np.array([sg*.005,0,0]),18,2,*T,W,sinal=-sg,friso=.006,cf=T[1],mf=T[0],lados='t',esp=.004,alto=.003,verso=False)
    f.folha(lambda u,v:(lambda an:D(an,0,.004)+np.array([0,0,-.014+.036*v-.016*max(0,1-abs(an+pi/2)*3.2)*(1-v)+.026*max(0,1-abs(an+pi/2)*2.6)*v]))(2*pi*u),44,2,*T,W,friso=.006,cf=mix(T[1],'#ffffff',.2),mf=T[0],lados='tb',esp=.006,alto=.003,verso=False)   # testeira
    if lz: p=D(-pi/2,.10,.014); n=np.array([0,-1.,.25]); f.gota(p,n,.015,*T,W,alt=.4,seg=8); f.gota(p+n*.004,n,.010,'luz',lz,W,seg=8)
    if t=='aberto': pass
    else:
        for k in range(2): f.folha(lambda u,v,k=k:(lambda an,q:o+np.array([math.cos(an)*(a+.004+.030*q),math.sin(an)*(b+.004+.050*q),zb-.010-.120*q]))(pi*(-.02+1.04*u),(k+1-v)/2*1.06),18,3,*M,W,friso=.008,cf=T[1],mf=T[0],lados='b',esp=.006,alto=.004)   # nuca
        for sg in(-1,1):   # bochecha
            def S(u,v,sg=sg): q=1-v; a0=.50-.30*ss(.35,.8,q)*(1 if not fech else .2)+.10*ss(0,.2,q)*0; an=-pi/2+sg*lp(a0,1.72,u); z=zb-.006-(.150-.045*u)*q; r=1-.10*q*q; return o+np.array([math.cos(an)*(a+.010)*r,math.sin(an)*(b+.012)*r,z])
            f.folha(S,8,9,*M,W,sinal=sg,friso=.009,cf=T[1],mf=T[0],lados='lb',esp=.007,alto=.004)
        if fech:   # viseira: bico, fresta dos olhos e respiros
            def Vs(u,v): x=2*u-1; q=1-v; an=-pi/2+x*1.02; z=zb-.056-.105*q+.030*abs(x)**1.5*v-.020*(1-abs(x))*q; k=.030*(1-abs(x))**1.3*(1-.35*q); r=1-.13*q*q; return o+np.array([math.cos(an)*(a+.018)*r,math.sin(an)*(b+.018)*r-k,z])
            f.folha(Vs,20,8,*M,W,friso=.010,cf=T[1],mf=T[0],lados='tb',esp=.008,alto=.004)
            f.folha(lambda u,v:o+np.array([math.cos(-pi/2+(2*u-1)*1.1)*(a-.004),math.sin(-pi/2+(2*u-1)*1.1)*(b-.004),zb-.075+.075*v]),14,2,'couro','#050507',W,lados='',verso=False,luz=(.3,.3))
            for sx in(-1,1):
                for i in range(4): p=Vs(.5+sx*(.10+.055*i),.52-.02*i); f.placa2([(-.0035,.022),(.0035,.022),(.0035,-.022),(-.0035,-.022)],p+np.array([0,-.010,0]),(p-o)*np.array([1,1,0]),.002,'couro','#08080a',W)
                if lz: p=o+np.array([sx*.030,-(b+.002),zb-.030]); f.placa2([(-.014,.001),(0,.007),(.014,.004),(.010,-.004),(-.010,-.005)] if sx>0 else [(-.014,.004),(0,.007),(.014,.001),(.010,-.005),(-.010,-.004)],p,np.array([sx*.2,-1.,0]),.002,'luz',lz,W)
        else: f.folha(lambda u,v:o+np.array([(2*u-1)*(.010+.007*(1-v)),-(b+.018+.006*(1-abs(2*u-1))),zb-.066+.075*v]),4,4,*T,W,friso=.003,cf=T[1],mf=T[0],esp=.006,alto=.002)
    if t=='coroado':
        for i in range(9): an=-pi/2+(i-4)*.46; p=D(an,.02,.012); al=.075+.045*(i==4)-.01*abs(i-4)*.5; d=np.array([math.cos(an)*.28,math.sin(an)*.28,1.]); f.cordao([p,p+d*al*.55,p+d*al],[.014,.010,.0008],*T,W,seg=6)
    if t in('viking',):
        for sx in(-1,1): f.cordao([o+np.array(q)*np.array([sx,1,1]) for q in((a*.92,0,.045),(a+.055,-.006,.055),(a+.105,-.020,.100),(a+.110,-.045,.170),(a+.075,-.070,.225))],[.030,.028,.022,.013,.0012],'chifre','#e2d6b8',W,seg=10,curva=4); f.anel(o+np.array([sx*(a+.012),0,.047]),np.array([sx,0,.15]),.031,.008,*T,W); f.anel(o+np.array([sx*(a+.075),-.012,.072]),np.array([sx,-.3,.7]),.025,.005,*T,W)
    if t=='alado':
        for sx in(-1,1):
            for k in range(4): f.folha(lambda u,v,k=k,sx=sx:o+np.array([sx*(a+.012+.010*k*0+.035*v*(1-k*.1)+.012*math.sin(u*pi)),-.030+.030*k+(u-.5)*.046*(1-v*.55)+.075*v,.035-.010*k+(.185-.038*k)*v]),4,7,*T,W,sinal=sx,friso=.004,cf=mix(T[1],'#ffffff',.35),mf=T[0],lados='lrt',esp=.004+.003*k,alto=.002)
class Mao:   # monta a peça no quadro da mão
    def __init__(s,f,mao,e,rx): s.f=f; s.W='arma_'+mao; s.T=Matrix.Translation(Vector(f.g.juntas()['arma_'+mao]))@Matrix.Scale(e,4)@Matrix.Rotation(math.radians(rx),4,'X'); s.p=f.por; f.por=s.por
    def por(s,V,F,U,mat,cor,w): R=np.array(s.T); V=np.asarray(V,float); s.p(V@R[:3,:3].T+R[:3,3],F,U,mat,cor,s.W)
    def fim(s): s.f.por=s.p
def lamina(f,L,w,th,M,vao,luz=None,estilo='reta',z0=.085):   # fio claro, bisel, canal pintado e runas
    n=30; cb=cl(M[1]); cv=cl(vao)
    def hw(t):
        if estilo=='serrada': return w*(1.05+.22*math.sin(t*3.1)+.26*(1-((t*7)%1)))*(1-ss(.86,1,t))**.8
        if estilo=='larga': return w*(1.0-.18*math.sin(t*pi)+.34*ss(.45,.80,t))*(1-ss(.80,1,t))**.75
        if estilo=='cimitarra': return w*(.80+.65*ss(.2,.75,t))*(1-ss(.76,1,t))**.8
        return w*(1.08-.22*t)*(1-ss(.84,1,t))**.8
    cy=lambda t:-.17*L*t**2.2 if estilo=='cimitarra' else 0.
    R=((1.,0,1.75,0),(.80,.45,1.05,0),(.34,1.,1.35,0),(.27,.62,.55,1),(0.,.60,.75,1))
    for sx in(-1,1):
        for sy in(-1,1):
            for (y0,x0,k0,c0),(y1,x1,k1,c1) in zip(R,R[1:]):
                can=c0 or c1; V=[];K=[]
                for y,x,k in((y0,x0,k0),(y1,x1,k1)):
                    for i in range(n+1): t=i/n; h=hw(t); V.append((sx*th*x*min(1,h/w*1.4),cy(t)+sy*max(.0006,h)*y,z0+L*t)); K.append((cv if can and y<.33 else cb)*k*(.78+.34*t))
                F=[[i,i+1,n+2+i,n+1+i] for i in range(n)]; F=F if sx*sy>0 else [q[::-1] for q in F]; f.por(V,F,[[(k%(n+1)/n,k//(n+1)*.03) for k in q] for q in F],M[0],np.clip(K,0,1),'x')
    if luz:
        for sx in(-1,1): [f.placa2([(0,.022),(w*.16,0),(0,-.022),(-w*.16,0)],np.array([sx*th*.75,cy(t),z0+L*t]),np.array([sx,0,0]),.0015,'luz',luz,'x') for t in((.10,.22,.34,.46,.58) if L>.6 else(.2,.42))]
def arma(f,t,c,c2,p,mao,est,M,T):
    e=1.18*p.get('arma_e',1)*est.get('arma_e',1); lz=est.get('gema'); A=('aco',mix(c,'#dfe6f0',.45)); co='#4a2f20'; q=lambda *a:np.array(a,float)
    def cabo(z0,z1,r=.0165,cc=co):
        f.cordao([q(0,0,z0),q(0,0,(z0+z1)/2),q(0,0,z1)],[r*.95,r*1.08,r*.95],'couro',cc,'x',seg=10); n=int((z1-z0)/.020)
        for i in range(n): f.anel(q(0,0,z0+.010+i*.020),q(0,.22,1),r*1.07,.0032,'couro',esc(cc,1.7),'x',10)
    if t in('espada','espadao','cimitarra','adaga','serrada','bastarda'):
        L,w,G,k,es=dict(espada=(.80,.040,.115,.05,'reta'),espadao=(1.14,.066,.165,.14,'larga'),bastarda=(.98,.050,.140,.11,'reta'),cimitarra=(.80,.036,.095,.05,'cimitarra'),adaga=(.36,.026,.062,.0,'reta'),serrada=(.96,.052,.135,.11,'serrada'))[t]; m=Mao(f,mao,e,66); lamina(f,L,w,.012 if L>.5 else .008,A,mix(c,'#1c2440',.35),lz,es); cabo(-.075-k,.050); z=-.092-k
        f.gota(q(0,0,z),(0,0,-1.),.027,*T,'x',alt=.9,seg=10); f.gota(q(0,0,z),(0,0,1.),.027,*T,'x',alt=.6,seg=10); lz and [f.gota(q(sx*.020,0,z-.004),(sx,0,0),.013,'luz',lz,'x') for sx in(-1,1)]
        for sg in(-1,1): f.cordao([q(0,0,.066),q(0,sg*G*.45,.060),q(0,sg*G*.85,.076),q(0,sg*G*1.04,.112),q(0,sg*G*.92,.140)],[.020,.0165,.0145,.011,.001],*T,'x',seg=8,curva=4); f.anel(q(0,sg*G*.42,.061),(0,1.,.05),.0165,.005,*T,'x',10); f.cordao([q(0,sg*.018,.075),q(0,sg*w*1.0,.098),q(0,sg*w*.75,.150)],[.012,.010,.0008],*T,'x',seg=6)
        for sx in(-1,1): f.placa2([(0,.050),(.030,.0),(0,-.030),(-.030,0)],q(sx*.016,0,.072),q(sx,0,0),.010,*T,'x'); f.gota(q(sx*.024,0,.074),(sx,0,0),.0125,'luz' if lz else 'seda',lz or est['tecido'],'x',seg=8)
        m.fim(); return True
    if t in('machado',):
        m=Mao(f,mao,e,66); f.cordao([q(0,0,-.24),q(0,.006,0),q(0,-.005,.35),q(0,0,.70)],[.018,.0165,.016,.0185],'cabo','#5b3f26','x',seg=10); cabo(-.12,.07,.0175); z=.56
        for sg in(-1,1):
            for sx in(-1,1):
                def S(u,v,sg=sg,sx=sx): k=2*u-1; y=lp(.018,.205-.055*k*k,v); return q(sx*(.020*(1-v)**.7+.0006),sg*y,z+k*lp(.042,.175,v**1.6)+.02*v)
                f.folha(S,14,6,*A,'x',sinal=-sx*sg,friso=.012,cf='#eef2f8',mf='aco',lados='t',esp=.001,alto=.001,verso=False,luz=(.55,1.2)); f.folha(lambda u,v:S(.18+.64*u,.18+.34*v),6,3,*T,'x',sinal=-sx*sg,friso=.005,cf=T[1],mf=T[0],esp=.004,alto=.002,verso=False)
        f.cordao([q(0,0,z-.08),q(0,0,z-.02),q(0,0,z+.05),q(0,0,z+.10),q(0,0,z+.22)],[.024,.032,.030,.022,.001],*T,'x',seg=8); f.gota(q(0,0,-.25),(0,0,-1.),.026,*T,'x'); lz and [f.gota(q(sx*.030,0,z+.01),(sx,0,0),.020,'luz',lz,'x') for sx in(-1,1)]; m.fim(); return True
    if t=='cajado':
        m=Mao(f,mao,e,0); z=.72; cb=p.get('cabo','#5b3f26'); lu=c; P=[q(.010*math.sin(i*1.3),.010*math.cos(i*1.7),lp(-.56,z,i/9)) for i in range(10)]; f.cordao(P,[.013,.015,.016,.016,.0155,.016,.017,.018,.020,.024],'cabo',cb,'x',seg=9)
        f.cordao([p_+q(.017*math.cos(i*1.1),.017*math.sin(i*1.1),0) for i,p_ in enumerate(P[4:])],[.003,.006,.007,.007,.006,.003],'cabo',esc(cb,1.35),'x',seg=6); cabo(-.09,.09,.0185)
        for zz in(-.50,-.12,.12,.50,.66): f.anel(q(0,0,zz),(0,0,1),.0195,.0060,*T,'x',12)
        f.cordao([q(0,0,-.55),q(0,0,-.60),q(0,0,-.66)],[.018,.014,.001],*T,'x'); o=q(0,0,z+.145)
        if c2=='gancho' or est['friso'] is None:
            f.cordao([q(0,0,z-.03),q(.0,-.055,z+.05),q(0,-.100,z+.14),q(0,-.060,z+.24),q(0,.040,z+.26),q(0,.085,z+.19),q(0,.050,z+.13)],[.024,.026,.024,.021,.017,.012,.002],'cabo',cb,'x',seg=9,curva=4); [f.placa2([(0,.030),(.014,.004),(0,-.026),(-.014,.004)],q(sx*.012,y,zz),q(sx,.2,.3),.003,'seda','#5aa040','x') for sx in(-1,1) for y,zz in((-.108,z+.17),(-.02,z+.275),(.075,z+.235),(-.075,z+.08))]
        else:
            for sg in(-1,1): f.cordao([q(0,0,z),q(0,sg*.060,z+.035),q(0,sg*.108,z+.110),q(0,sg*.100,z+.205),q(0,sg*.050,z+.285)],[.022,.021,.018,.013,.001],*T,'x',seg=8,curva=4); f.cordao([q(0,sg*.104,z+.12),q(0,sg*.150,z+.155),q(0,sg*.165,z+.215)],[.013,.009,.0008],*T,'x',seg=6); f.cordao([q(sg*.010,0,z+.01),q(sg*.050,0,z+.045),q(sg*.058,0,z+.095)],[.013,.009,.0008],*T,'x',seg=6)
        if c2=='cristal':
            for (x,y,al,r) in((0,0,.21,.040),(.040,.018,.13,.022),(-.034,-.026,.11,.020),(.010,-.045,.10,.018)): f.cordao([q(x*.5,y*.5,z+.04),q(x,y,z+.04+al*.35),q(x*1.3,y*1.3,z+.04+al)],[r*.7,r,.0006],'luz',lu,'x',seg=6,curva=1)
        else: [f.gota(o,(0,0,sz),.050,'luz',lu,'x',alt=1.,seg=16,an=6) for sz in(-1.,1.)]; [f.placa2([(0,.030),(.011,0),(0,-.030),(-.011,0)],o+q(.085*math.cos(a),.0,.085*math.sin(a))*1.0+q(0,.03*math.sin(a*2),0),q(.2,-1,0),.007,'luz',lu,'x') for a in(.2,1.57,2.94,)]
        f.anel(q(0,0,z-.01),(0,0,1),.026,.010,*T,'x',14); m.fim(); return True
    if t=='arco':
        m=Mao(f,mao,e,0); cc=c; P=[(0,-.72,.25),(0,-.68,.17),(0,-.50,.045),(0,-.24,-.045),(0,-.09,-.012),(0,.09,-.012),(0,.24,-.045),(0,.50,.045),(0,.68,.17),(0,.72,.25)]; f.cordao([q(*x) for x in P],[.002,.012,.019,.023,.017,.017,.023,.019,.012,.002],'cabo',cc,'x',seg=10,curva=5)
        f.cordao([q(0,-.68,.17),q(0,0,.155),q(0,.68,.17)],.0022,'seda','#f0ead8','x',seg=4)
        for sg in(-1,1):
            for y,z,r in((.11,-.015,.020),(.24,-.045,.026),(.40,.004,.0225),(.55,.072,.018)): f.anel(q(0,sg*y,z),(0,sg,.35 if y>.3 else -.2),r,.0055,*T,'x',12)
            f.cordao([q(0,sg*.16,-.035),q(0,sg*.27,-.085),q(0,sg*.40,-.075)],[.014,.013,.0008],*T,'x',seg=6); f.cordao([q(0,sg*.46,.010),q(0,sg*.58,.030),q(0,sg*.68,.085)],[.011,.010,.0008],*T,'x',seg=6); lz and f.gota(q(0,sg*.24,-.068),(0,0,-1.),.014,'luz',lz,'x')
        f.cordao([q(0,-.075,-.012),q(0,0,-.006),q(0,.075,-.012)],[.0205,.022,.0205],'couro',co,'x',seg=10); m.fim(); return True
    if t in('escudo','redondo'):
        s=-1 if mao=='d' else 1; m=Mao(f,mao,e,0); m.T=m.T@Matrix.Translation((s*.075,-.03,.08))@Matrix.Rotation(math.radians(s*72),4,'Z'); red=t=='redondo'
        def B(u,v,h=0.):   # campo do escudo: y para fora = −y
            x=2*u-1
            if red: r=.30*(1-v); a=2*pi*u; return q(r*math.cos(a),-.075*(1-(r/.30)**2)-h,r*math.sin(a))
            w=1.0 if v>.62 else math.sqrt(max(0,1-((.62-v)/.625)**2)); return q(x*.27*w,-.085*math.cos(x*1.25)-h,-.40+.74*v+.045*(1-abs(x))*ss(.8,1,v)-.0)
        f.folha(B,28 if red else 16,8 if red else 18,'aco' if not red else 'cabo',c if red else mix(c,'#ffffff',.1),'x',sinal=-1 if red else 1,friso=.026,cf=T[1],mf=T[0],lados='b' if red else 'lrtb',esp=.016,alto=.008,rebite=10 if red else 0,uv=(.6,.8))
        if not red: f.folha(lambda u,v:B(.5+(u-.5)*.62,.20+.66*v,.014),12,12,'seda',est['tecido'],'x',friso=.010,cf=T[1],mf=T[0],esp=.004,alto=.004,verso=False); o=q(0,-.112,.02); n=q(0,-1.,0); f.placa2([(-.016,.17),(.016,.17),(.016,.05),(.10,.05),(.10,.016),(.016,.016),(.016,-.19),(-.016,-.19),(-.016,.016),(-.10,.016),(-.10,.05),(-.016,.05)],o,n,.008,*T,'x'); f.gota(o+q(0,-.006,.033),n,.042,*T,'x',alt=.5,seg=12); f.gota(o+q(0,-.020,.033),n,.024,'luz' if lz else 'aco',lz or '#e8eef6','x',seg=10)
        else: f.gota(q(0,-.075,0),(0,-1.,0),.085,*T,'x',alt=.7,seg=16,an=5)
        m.fim(); return True
    return False
