# RECEITAS DA NATUREZA: árvores, arbustos, flores, capim, cogumelos, pedras, cristais, ossos, ruínas, plantas amaldiçoadas, troncos…
# Cada receita recebe (m = Malha, w, h = tamanho do desenho original em metros, p = Paleta tirada dele, k = id).
from malha import *
from cores import Paleta
import math
R=lambda m,a,b: m.r.uniform(a,b)
VERDE=lambda h,s,v:.17<h<.5 and s>.2 and v>.18
def neve_frac(p): return p.frac(lambda h,s,v:v>.75 and s<.25)

def _galho(m,p0,ang,inc,comp,r,cor,niv=2,curva=.3,n=5,ramos=3):
    p=Vector(p0); pts=[p.copy()]; a,i=ang,inc
    for _ in range(4):
        a+=R(m,-curva,curva); i=max(-.4,min(1.5,i+R(m,-curva,curva)*.7)); p=p+Vector((math.cos(a)*math.cos(i),math.sin(a)*math.cos(i),math.sin(i)))*comp/4; pts.append(p.copy())
    m.tubo(pts,[r,r*.8,r*.6,r*.42,.001],cor,n,False)
    if niv>0:
        for q in range(ramos): galho(m,pts[1+q%3],a+R(m,-1.4,1.4),i+R(m,-.5,.6),comp*R(m,.45,.65),r*.5,cor,niv-1,curva,max(3,n-1),2)
    return pts[-1]
def galho(m,*a,**k): v=m.mat; m.mat='casca'; r=_galho(m,*a,**k); m.mat=v; return r
def raizes(m,r,cor,n=5,comp=2.2):
    for i in range(n):
        a=2*math.pi*i/n+R(m,-.3,.3); m.tubo([(0,0,r*1.3),(math.cos(a)*r*1.1,math.sin(a)*r*1.1,r*.5),(math.cos(a)*r*comp,math.sin(a)*r*comp,-.02)],[r*.5,r*.42,r*.1],cor,5,False)
def _tronco(m,h,r,cor,torce=.12,n=8,lisa=False):
    pts=[];rs=[]; x=y=0
    for i in range(5):
        t=i/4; pts.append((x,y,h*t)); rs.append(r*(1.25-.75*t) if i else r*1.5); x+=R(m,-torce,torce)*h*.25; y+=R(m,-torce,torce)*h*.25
    m.tubo(pts,rs,cor,n,False); 
    if not lisa: raizes(m,r,cor)
    return Vector(pts[-1])
def tronco(m,*a,**k): v=m.mat; m.mat='casca'; r=_tronco(m,*a,**k); m.mat=v; return r
def folhas(m,c,rx,ry,rz,cor,claro,n,tam,vento=.4,baixo=-.35):   # folhas recortadas por cima de uma moita: escuras embaixo, claras em cima
    v0,m0=m.vento,m.mat; m.mat='folha'; c=Vector(c); escuro=mix(esc(cor,.62),'#27405a',.22)
    for i in range(n):
        z=1-(i+.5)/n*(1-baixo); a=i*2.39996+R(m,-.25,.25); k=math.sqrt(max(0,1-z*z)); N=Vector((math.cos(a)*k,math.sin(a)*k,z)); p=c+Vector((N.x*rx,N.y*ry,N.z*rz))*R(m,.88,1.08)
        t=Vector((-math.sin(a),math.cos(a),0)); q=(N.cross(t)*-1 if z>.2 else N.cross(t)*-1); q=(q*R(m,.5,1)*(-1)+N*R(m,.15,.6)+t*R(m,-.7,.7)); q=Vector((q.x,q.y,q.z)).normalized(); l=(N.cross(q)).normalized() if N.cross(q).length>.05 else t; s_=tam*R(m,.75,1.25); w=s_*.34
        cc=mix(mix(escuro,cor,min(1,max(0,(z+.55)*1.3))),claro,max(0,min(1,(z-.15)*1.3))*R(m,.55,1)); m.vento=vento
        o=p-q*s_*.35; B=[o,o+q*s_*.38+l*w,o+q*s_*.62+l*w*.9+N*s_*.05,o+q*s_*1.05-N*s_*.10,o+q*s_*.62-l*w*.9+N*s_*.05,o+q*s_*.38-l*w]; I=[m.P(x) for x in B]; m.F((I[0],I[1],I[2],I[3]),cc); m.F((I[0],I[3],I[4],I[5]),esc(cc,.90))
    m.vento,m.mat=v0,m0
def copa(m,c,rx,rz,cor,claro,n=7,jit=.35,vento=.35,sub=1):   # várias moitas de folhas; o miolo escuro só tapa os vãos
    v0,m0=m.vento,m.mat; m.mat='folha'; esq=mix(esc(cor,.60),'#27405a',.20); f=max(.24,min(.62,rx*.30)); L=[(c[0],c[1],c[2],rx*.66,rz*.70)]
    for i in range(n):
        a=2*math.pi*i/n+R(m,-.3,.3); z=R(m,-.45,.55); k=math.sqrt(max(0,1-z*z))*.62; rr=R(m,.38,.50)*rx; L.append((c[0]+math.cos(a)*rx*k,c[1]+math.sin(a)*rx*k,c[2]+z*rz*.75,rr,rr*.86))
    L.append((c[0],c[1],c[2]+rz*.62,rx*.46,rz*.44))
    for x,y,z,r1,r2 in L:
        m.vento=vento*.7; m.brilho=.02; m.bola(x,y,z,r1*.86,esq,rz=r2*.84,jit=jit*.4,sub=1,cima=cor); m.brilho=0; folhas(m,(x,y,z),r1,r1,r2,cor,claro,max(12,min(34,int(r1*r1*60))),f,vento)
    m.vento,m.mat=0,m0
def frutas(m,c,rx,rz,cor,n=12,r=.09,brilho=0):
    m.brilho=brilho; m.vento=.35
    for i in range(n):
        a=R(m,0,6.28); z=R(m,-.5,.8); k=math.sqrt(1-z*z)*1.0; m.bola(c[0]+math.cos(a)*rx*k,c[1]+math.sin(a)*rx*k,c[2]+z*rz,r,cor,sub=0)
    m.brilho=m.vento=0
def casco(m,x,y,z,rx,ry,rz,cor,claro=None,n=16,inc=0,mat='rocha'):   # pedra talhada: poucos planos grandes, topo claro e pé frio
    import bmesh
    bm=bmesh.new(); giro=R(m,0,6.28); claro=claro or esc(cor,1.2); frio=mix(esc(cor,.74),'#5d5a78',.30)
    for i in range(n):
        h=1-2*(i+.5)/n; a=i*2.39996+giro; k=math.sqrt(1-h*h); q=R(m,.80,1.10); h2=max(-.45,h*1.02)
        if h>.55: h2=.80+R(m,-.10,.14)   # topo achatado
        px,py=math.cos(a)*k*rx*q,math.sin(a)*k*ry*q; bm.verts.new((px+inc*h2*rz,py,h2*rz))
    q=bmesh.ops.convex_hull(bm,input=list(bm.verts)); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bmesh.ops.dissolve_limit(bm,angle_limit=.20,verts=list(bm.verts),edges=list(bm.edges)); bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces)); bm.normal_update()
    v0=m.mat; m.mat=mat; I={v:m.P((x+v.co.x,y+v.co.y,z+v.co.z)) for v in bm.verts}
    for f in bm.faces:
        if f.normal.z<-.8: continue
        t=f.normal.z*.5+.5+f.normal.x*-.16; m.F(tuple(I[v] for v in f.verts),esc(mix(frio,cor,min(1,t*1.7)) if t<.6 else mix(cor,claro,min(1,(t-.6)*2.6)),R(m,.94,1.06)))
    bm.free(); m.mat=v0
def redonda(m,w,h,verde,claro,marrom,fr=None,nf=12,moitas=7):
    ht=h*.42; t=tronco(m,ht,w*.062,marrom); c=(t.x,t.y,h*.64); 
    for i in range(3): a=2.1*i+R(m,0,1); m.tubo([t*.8,(math.cos(a)*w*.2,math.sin(a)*w*.2,h*.6)],[w*.04,w*.02],marrom,5,False)
    copa(m,c,w*.44,h*.34,verde,claro,moitas)
    if fr: frutas(m,c,w*.45,h*.33,fr,nf)
def pinheiro(m,w,h,verde,claro,marrom,neve=False,and_=5):
    v0=m.mat; m.mat='casca'; m.cil(0,0,0,w*.075,h*.34,marrom,7,r1=w*.055); raizes(m,w*.065,marrom,5); m.mat='folha'; and_=max(5,and_+1); esq=mix(esc(verde,.55),'#22384e',.25)
    for i in range(and_):   # saias de ramos largos, escuros por dentro e claros na ponta
        t=i/and_; r=w*.52*(1-t*.80); z=h*(.20+.70*t); m.vento=.15+.25*t; hh=h*.26*(1-t*.3)
        m.brilho=.02; m.cil(0,0,z-.03*h,r*.72,hh,esq,9,r1=.01); m.brilho=0
        for k,(n,q,dz,c) in enumerate(((11,1.0,0,mix(verde,claro,.15)),(9,.76,.055,mix(verde,claro,.5)),(7,.50,.115,claro))):
            c='#eef4fb' if neve and k>0 else c
            for j in range(n): a=6.2832*j/n+i*.7+k*.35+R(m,-.1,.1); l=r*q*R(m,.92,1.1); m.folha((math.cos(a)*r*.10,math.sin(a)*r*.10,z+hh*(.40+dz*3)),a,l,l*.52,esc(c,R(m,.92,1.08)),ergue=.05,cai=.42,seg=3,corta=True)
    m.vento=0; m.mat=v0
def fronde(m,p,ang,comp,larg,verde,claro,ergue):   # folha de palmeira dobrada ao meio, com a beirada recortada em dentes
    v0,mt=m.vento,m.mat; m.mat='folha'; n=8; dx,dy=math.cos(ang),math.sin(ang); px,py=-dy,dx; E=[];A=[]
    for i in range(n+1):
        t=i/n; q=comp*t; z=p[2]+comp*(ergue*t-.95*t*t*.82); E.append((p[0]+dx*q,p[1]+dy*q,z)); A.append(larg*math.sin(math.pi*(.10+.88*t))**.8 if i<n else .01)
    for i in range(n):
        m.vento=.2+.6*i/n; a,b=E[i],E[i+1]; c=mix(mix(esc(verde,.80),verde,i/3 if i<3 else 1),claro,max(0,(i-2)/n)*R(m,.7,1.1))
        for sg in(-1,1):
            w0,w1=A[i],A[i+1]; ex=.10*comp   # cada dente aponta para a ponta da folha
            u=(a[0]+px*sg*w0+dx*ex*.2,a[1]+py*sg*w0+dy*ex*.2,a[2]-w0*.42); v=(b[0]+px*sg*(w1*1.30)+dx*ex,b[1]+py*sg*(w1*1.30)+dy*ex,b[2]-w1*.62-.03*comp); x=(b[0]+px*sg*w1*.72,b[1]+py*sg*w1*.72,b[2]-w1*.30); I=[m.P(k) for k in((a,u,v,x,b) if sg<0 else (b,x,v,u,a))]
            m.F(tuple(I),c if sg<0 else esc(c,.86))
    m.vento=v0; m.mat='madeira'; m.tubo([tuple(k) for k in E[:6]],[.035,.03,.026,.02,.014,.006],mix(claro,'#d8c878',.4),4,False); m.mat=mt
def palmeira(m,w,h,verde,claro,marrom,cocos=True,folhas=11,baixa=False):
    pts=[];r=w*.055; cur=R(m,-.12,.12); ht=h*(.35 if baixa else .72)
    for i in range(8): t=i/7; pts.append((cur*h*t*t,0,ht*t))
    for i in range(7):   # anéis do tronco
        a,b=pts[i],pts[i+1]; m.tubo([a,b],[r*(1.5-.5*i/7)*1.12,r*(1.45-.5*i/7)*.88],esc(marrom,1.05 if i%2 else .9),8,False)
    t=pts[-1]
    if cocos and not baixa:
        for i in range(4): a=1.57*i; m.bola(t[0]+math.cos(a)*r*1.6,math.sin(a)*r*1.6,t[2]-r*.6,r*1.1,'#6b4226',sub=1)
    for i in range(folhas):
        a=2*math.pi*i/folhas+R(m,-.15,.15); m.folha((t[0],t[1],t[2]),a,w*.52*R(m,.9,1.1),w*.30,mix(verde,claro,R(m,0,1)),ergue=R(m,.45,.8),cai=R(m,.55,.75),seg=5,vento=.7) if False else fronde(m,t,a,w*.56*R(m,.9,1.1),w*.17,verde,claro,R(m,.35,.62))
    for i in range(folhas//2): a=6.28*i/(folhas//2)+.3; m.folha((t[0],t[1],t[2]),a,w*.36,w*.16,claro,ergue=1.1,cai=.5,seg=4,vento=.6)
def salgueiro(m,w,h,verde,claro,marrom):
    t=tronco(m,h*.5,w*.07,marrom); c=(t.x,t.y,h*.72); copa(m,c,w*.4,h*.24,verde,claro,6)
    for i in range(26):
        a=2*math.pi*i/26+R(m,-.1,.1); r=w*R(m,.3,.46); x,y=math.cos(a)*r,math.sin(a)*r; l=h*R(m,.28,.5); m.vento=.9
        m.tubo([(x*.8,y*.8,c[2]+h*.05),(x*1.05,y*1.05,c[2]-l*.4),(x*1.1,y*1.1,c[2]-l)],[w*.055,w*.05,.001],mix(verde,claro,R(m,0,1)),4,False)
    m.vento=0
def seca(m,w,h,cor,ramos=6,curva=.35,torce=.2,r=.06,neve=False):
    t=tronco(m,h*.42,w*r,cor,torce); m.vento=.08
    for i in range(ramos): galho(m,t*R(m,.75,1),2*math.pi*i/ramos+R(m,-.4,.4),R(m,.5,1.15),h*R(m,.42,.58),w*r*.62,esc(cor,R(m,.92,1.08)),2,curva)
    m.vento=0
def torta(m,w,h,cor,espiral=False,pernas=0,claro=None):   # tronco grosso retorcido (deserto, amaldiçoada)
    pts=[];rs=[];n=10
    for i in range(n+1):
        t=i/n; pts.append((math.sin(t*4+m.r.random()*.3)*w*.16*t*1.2,math.cos(t*3.3)*w*.08*t,h*.62*t)); rs.append(w*.12*(1-t*.72)*(1.35 if i==0 else 1))
    m.tubo(pts,rs,cor,8,False); raizes(m,w*.1,cor,6,2.6)
    if espiral:
        c=pts[-1]; q=[]; 
        for i in range(12): a=i*.62; rr=w*.2*(1-i/13); q.append((c[0]+w*.18-math.cos(a)*rr,c[1],c[2]+math.sin(a)*rr+h*.05))
        m.tubo([c]+q,[w*.045]+[w*.045*(1-i/13) for i in range(12)],cor,6)
    for i in range(5): galho(m,pts[6+i%5],R(m,0,6.28),R(m,.4,1.2),h*R(m,.25,.42),w*.035,esc(cor,1.06),1,.55)
def arbusto(m,w,h,verde,claro,fr=None,n=6):
    m.vento=.3
    v0=m.mat; m.mat='folha'; esq=mix(esc(verde,.60),'#27405a',.2); L=[(0,0,h*.46,w*.33,h*.48)]; tam=max(.13,min(.46,w*.26))
    for i in range(n): a=2*math.pi*i/n+R(m,-.4,.4); rr=w*R(m,.19,.26); L.append((math.cos(a)*w*.27,math.sin(a)*w*.22,rr*.75*h/w,rr,rr*h/w*.95))
    for x,y,z,r1,r2 in L: m.bola(x,y,z,r1*.84,esq,rz=r2*.84,jit=.2,sub=0,cima=verde,corte=-.9); folhas(m,(x,y,z),r1,r1,r2,verde,claro,max(9,min(26,int(r1*r1*90)+7)),tam,.3,-.15)
    m.mat=v0
    if fr: frutas(m,(0,0,h*.42),w*.42,h*.42,fr,9,.05)
    m.vento=0
def pedra(m,w,h,cor,claro=None,n=1,jit=.42,musgo=None):
    claro=claro or esc(cor,1.2); tall=h/w
    def um(x,y,rx,rz): casco(m,x,y,rz*.36,rx,rx*R(m,.72,.95),rz*.66,cor,claro,R(m,13,19).__int__())
    um(0,0,w*(.46 if n==1 else .36),h*.95)
    for i in range(n-1): a=R(m,3.6,5.8) if i%2 else R(m,0,6.28); rr=w*R(m,.14,.24); um(math.cos(a)*w*.3,math.sin(a)*w*.25,rr,rr*R(m,1.2,1.9))
    if musgo: 
        for i in range(4): m.bola(R(m,-.25,.25)*w,R(m,-.2,.1)*w,h*R(m,.5,.85),w*.13,musgo,rz=w*.05,jit=.3,sub=1)
def blocos(m,w,h,cor,claro,n=4):   # rocha em blocos facetados (rocha clara, gelo)
    for i in range(n):
        a=2*math.pi*i/n+R(m,-.3,.3); d=w*(.18 if i else 0); hh=h*(1 if i==0 else R(m,.45,.8)); m.cil(math.cos(a)*d*1.3,math.sin(a)*d,0,w*R(m,.22,.3),hh*.86,cor,6,r1=w*R(m,.17,.25),topo=claro,rot=R(m,0,1))
        m.cil(math.cos(a)*d*1.3,math.sin(a)*d,hh*.86,w*.22,hh*.1,claro,6,r1=w*.12,topo=claro,rot=R(m,0,1))
def capim(m,w,h,cor,claro,n=14,larg=.07):
    for i in range(n):
        a=R(m,0,6.28); r=w*.35*math.sqrt(m.r.random()); m.folha((math.cos(a)*r,math.sin(a)*r*.7,0),a+R(m,-.6,.6),h*R(m,.6,1.05),larg,mix(cor,claro,m.r.random()),ergue=R(m,.9,1.5),cai=R(m,.15,.4),seg=3,vento=1)
def flor(m,w,h,pet,centro='#f7d24a',cabo='#4c8c3c',n=3,petalas=5,r=None,brilho=0):
    for i in range(n):
        a=6.28*i/n+R(m,-.4,.4); d=0 if n==1 else w*.28; x,y=math.cos(a)*d,math.sin(a)*d*.7; hh=h*R(m,.72,1); rr=r or min(w*.3,h*.24); m.vento=.7
        m.tubo([(x*.4,y*.4,0),(x,y,hh)],[.022,.014],cabo,4,False); m.brilho=brilho
        for q in range(petalas):
            b=6.28*q/petalas+a; c,s_=math.cos(b),math.sin(b); t=.35
            P=[(x,y,hh),(x+c*rr*.6-s_*rr*.38,y+s_*rr*.6+c*rr*.38,hh+rr*t),(x+c*rr,y+s_*rr,hh+rr*t*.7),(x+c*rr*.6+s_*rr*.38,y+s_*rr*.6-c*rr*.38,hh+rr*t)]
            m.placa(P,esc(pet,1+.08*(q%2)),verso=esc(pet,.8))
        m.bola(x,y,hh+rr*.12,rr*.28,centro,rz=rr*.2,sub=0); m.brilho=0
        m.folha((x*.4,y*.4,0),a+1,h*.45,.09,cabo,1,.5,2)
    m.vento=0
def cogumelo(m,x,y,h,r,chapeu,cabo,claro=None,pintas=None,plano=.55,torce=0,brilho=0,lam=None):
    t=(x+torce*h,y,h*.72); m.tubo([(x,y,0),(x+torce*h*.3,y,h*.35),t],[r*.34,r*.24,r*.28],cabo,8,False); m.brilho=brilho
    m.torno(t[0],t[1],t[2]-h*.02,[(r*.3,.0,lam or esc(cabo,.9)),(r*.92,-h*.02,lam or esc(cabo,.9)),(r,h*.04,chapeu),(r*.86,r*plano*.55,chapeu),(r*.5,r*plano*.95,claro or esc(chapeu,1.15)),(0,r*plano*1.08,claro or esc(chapeu,1.2))],10); m.brilho=0
    if pintas:
        for i in range(7): a=6.28*i/7+R(m,-.3,.3); d=r*R(m,.45,.8); z=r*plano*math.sqrt(max(0,1-(d/r)**2))*1.03; m.bola(t[0]+math.cos(a)*d,t[1]+math.sin(a)*d,t[2]+z,r*.13,pintas,rz=r*.06,sub=0)
def cacto(m,w,h,verde,claro,flor_=None,braco=True):
    def gomo(x,y,z,r,hh):
        n=12; ant=None
        for i in range(7):
            t=i/6; rr=r*math.sin(math.pi*min(.97,.22+t*.76)); an=[m.P((x+math.cos(6.28*q/n)*rr*(1 if q%2 else .82),y+math.sin(6.28*q/n)*rr*(1 if q%2 else .82),z+hh*t)) for q in range(n)]
            if ant: m.faixa(ant,an,verde if i%2 else esc(verde,1.07))
            ant=an
        m.F(ant,claro)
    if braco:
        gomo(0,0,0,w*.24,h*.95); gomo(-w*.3,0,h*.12,w*.13,h*.5); gomo(w*.3,0,h*.28,w*.13,h*.55); m.tubo([(-w*.3,0,h*.2),(0,0,h*.15)],w*.08,verde,6); m.tubo([(w*.3,0,h*.36),(0,0,h*.3)],w*.08,verde,6)
    else: gomo(0,0,0,w*.46,h*(.7 if flor_ else .95))
    if flor_:
        for i in range(9): a=6.28*i/9; m.folha((0,0,h*.62),a,h*.36,w*.16,mix(flor_,'#ffffff',.2*(i%2)),ergue=1.3,cai=.4,seg=3,vento=.2)
OSSO='#e8e2cf'
def cranio(m,x,y,z,r,cor=OSSO,olho='#1c1512',brilho=0,rz=0,chifre=0):
    m.entra(x,y,z,rz=rz); m.bola(0,r*.15,r*.95,r,cor,ry=r*1.05,rz=r*.88,sub=2); m.caixa(0,-r*.55,0,r*1.05,r*.8,r*.62,esc(cor,.95),tx=1.15)
    m.brilho=brilho
    for s in(-1,1): m.bola(s*r*.4,-r*.78,r*.85,r*.27,olho,ry=r*.22)
    m.brilho=0; m.placa([(-r*.1,-r*.99,r*.4),(r*.1,-r*.99,r*.4),(0,-r*.99,r*.62)],'#1c1512')
    for i in range(4): m.caixa((i-1.5)*r*.24,-r*.96,.0,r*.17,r*.06,r*.26,'#f7f2e2')
    if chifre:
        for s in(-1,1): m.tubo([(s*r*.75,0,r*1.4),(s*r*1.35,0,r*1.7),(s*r*1.5,0,r*(1.7+chifre))],[r*.24,r*.17,.001],esc(cor,.85),6)
    m.sai()
def osso(m,a,b,r=.07,cor=OSSO):
    m.tubo([a,b],r,cor,6); 
    for p in(a,b): m.bola(p[0],p[1],p[2],r*1.7,cor,sub=1)
def costelas(m,w,h,n=4,cor=OSSO,x0=None):
    m.tubo([(-w*.5,0,.12),(0,0,.2),(w*.5,0,.1)],[.06,.11,.05],cor,6)
    for i in range(n):
        x=-w*.4+w*.8*i/max(1,n-1); hh=h*(.7+.3*math.sin(3.14*i/max(1,n-1)))
        for s in(-1,1): m.tubo([(x,0,.15),(x+.05,s*h*.38,hh*.45),(x+.1,s*h*.36,hh*.85),(x+.14,s*h*.1,hh)],[.07,.06,.045,.001],cor,5)
def serpente_ossos(m,w,h,cor=OSSO,cab=True):
    pts=[]
    for i in range(15): t=i/14; pts.append(Vector((-w*.42+w*.84*t,math.sin(t*5.5)*h*.32+h*.2,.18+.22*abs(math.sin(t*7)))))
    m.tubo(pts,[.12*(1-.7*i/14) for i in range(15)],cor,6)
    for i,p in enumerate(pts[1:-1]): 
        l=.42*(1-.6*i/14); m.placa([(p.x-.05,p.y,p.z+.05),(p.x+.05,p.y,p.z+.05),(p.x+.02,p.y+.02,p.z+l)],cor,.03)
        for s in(-1,1): m.tubo([p,p+Vector((.05,s*l*.8,.05)),p+Vector((.1,s*l,-.15))],[.045,.035,.001],cor,4)
    if cab: cranio(m,pts[0].x-.2,pts[0].y,0,.36,cor,rz=-70)
def cristal(m,w,h,cor,claro,n=5,brilho=.45,inc=.5,base=None):
    m.brilho=brilho
    for i in range(n):
        a=6.28*i/n+R(m,-.3,.3); k=0 if i==0 else 1; hh=h*(1 if i==0 else R(m,.45,.8)); r=w*(.13 if i==0 else R(m,.07,.11)); d=k*w*.14; t=k*inc*R(m,.6,1.1)
        dx,dy=math.cos(a),math.sin(a); p0=Vector((dx*d,dy*d,0)); ax=Vector((dx*math.sin(t),dy*math.sin(t),math.cos(t)))
        m.tubo([p0,p0+ax*hh*.72,p0+ax*hh],[r*.85,r,.001],mix(cor,claro,.5*(i%3)),6,False)
    m.brilho=0
    if base: 
        for i in range(6): a=1.05*i; m.bola(math.cos(a)*w*.28,math.sin(a)*w*.24,0,w*.13,base,rz=w*.08,jit=.3)
def lapide(m,w,h,cor,estilo=0,cova=False,terra='#3a3230'):
    if cova: m.bola(0,-.75,0,w*.42,terra,ry=.8,rz=.16,jit=.4); y=.2
    else: y=0; m.bola(0,0,-.02,w*.5,terra,ry=.28,rz=.08,jit=.4)
    ww=w*(.52 if cova else .8); hh=h*(.62 if cova else .92)
    m.caixa(0,y,0,ww*1.2,.36,.14,esc(cor,.85)); pts={0:[(-.5,0),(.5,0),(.5,.7),(.34,.93),(0,1),(-.34,.93),(-.5,.7)],1:[(-.5,0),(.5,0),(.5,.9),(-.5,1)],2:[(-.55,0),(.55,0),(.4,.55),(0,.95),(-.4,.55)]}[estilo%3]
    m.perfil([(a*ww,.12+b*(hh-.12)) for a,b in pts],y-.11,y+.11,cor); m.perfil([(a*ww*.72,.2+b*(hh-.3)*.8) for a,b in pts],y-.135,y-.1,esc(cor,.8))
def caixao(m,w,h,cor,aberto=False,topo=None):
    pts=[(-.28,0),(.28,0),(.5,.66),(.3,1),(-.3,1),(-.5,.66)]; L=max(1.6,h*.8); W=w*.8
    m.entra(0,L*.5,.0,rz=0); V=[(a*W,(b-.5)*L,0) for a,b in pts]; m.placa([(x,y,.2) for x,y,_ in V],cor,.4)
    m.placa([(x*.85,y*.88,.42) for x,y,_ in V],topo or esc(cor,1.25),.06)
    if aberto: cranio(m,0,L*.25,.4,.2); osso(m,(0,L*.1,.5),(0,-L*.25,.5),.05); [osso(m,(-.25,L*(.08-.08*i),.5),(.25,L*(.08-.08*i),.5),.03) for i in range(3)]
    m.sai()
def toco(m,w,h,casca,miolo,alto=False):
    r=w*.27; hh=h*(.62 if not alto else .85); m.torno(0,0,0,[(r*1.5,0),(r*1.12,hh*.3),(r,hh*.96)],10,casca); m.cil(0,0,hh*.96,r*.98,.05,casca,10,topo=miolo)
    for q in(.72,.45,.2): m.cil(0,0,hh*.96+.05,r*q,.004,esc(miolo,.82 if q!=.45 else 1),10,topo=esc(miolo,.85 if q!=.45 else 1.02))
    raizes(m,r*.9,casca,6,1.9)
    if alto: [m.cil(math.cos(a)*r*.7,math.sin(a)*r*.7,hh,r*.2,hh*.22,casca,5,r1=0) for a in(0.3,2,4)]
def tora(m,w,h,casca,miolo,galhos=False):
    r=min(.5,h*.28); L=w*.86; m.entra(0,0,r,ry=90); m.cil(0,0,-L/2,r*1.05,L,casca,9,r1=r*(.55 if galhos else .95),topo=miolo); m.sai(); m.entra(0,0,r,ry=90); m.cil(0,0,-L/2-.02,r*.8,.03,miolo,9,fundo=True); m.sai()
    for i in range(3): galho(m,(R(m,-.3,.3)*L,0,r*1.5),R(m,0,6),.8,h*.35,.07,casca,0)
    if galhos: [galho(m,(L*.42,0,r),R(m,-.6,.6),R(m,-.1,.6),w*.22,.1,casca,1) for _ in range(4)]
def montinho(m,w,h,cor,n=4):
    for i in range(n): a=6.28*i/n; r=w*R(m,.12,.22); m.bola(math.cos(a)*w*.24,math.sin(a)*w*.16,0,r,cor,rz=r*.35,jit=.3,corte=-.1)
def chao(m,w,h,cor,n=11,z=.015,jit=.18):   # mancha rente ao chão
    P=[(math.cos(6.28*i/n)*w*.48*(1+R(m,-jit,jit)),math.sin(6.28*i/n)*h*.48*(1+R(m,-jit,jit)),z) for i in range(n)]; m.F([m.P(q) for q in P],cor)
def parede_ruina(m,w,h,cor,claro,forma='muro',hera=None,neve=False,arvores=None):
    b=.42
    def coluna(x,y,hh,r=.0):
        z=0; i=0
        while z<hh: bh=min(b,hh-z+.05); m.caixa(x+R(m,-.03,.03),y+R(m,-.03,.03),z,.52+r,.52+r,bh,esc(cor,R(m,.88,1.08)),topo=claro); z+=bh; i+=1
    if forma=='torre':
        rr=w*.38; n=13; 
        for i in range(n):
            a=6.28*i/n; hh=h*(.45+.35*abs(math.sin(i*1.3))) if i not in(9,10) else .1; z=0
            while z<hh: m.entra(math.cos(a)*rr,math.sin(a)*rr+rr,z,rz=math.degrees(a)+90); m.caixa(0,0,0,6.28*rr/n*1.02,.42,b*.97,esc(cor,R(m,.86,1.08)),topo=claro); m.sai(); z+=b
    elif forma=='arco':
        coluna(-w*.34,0,h*.62,.15); coluna(w*.34,0,h*.62,.15); n=9
        for i in range(n):
            a=math.pi*i/(n-1); m.entra(math.cos(a)*w*.33,0,h*.55+math.sin(a)*h*.33,ry=-math.degrees(a)+90); m.caixa(0,0,-.2,w*.34*3.14/n*1.15,.6,.45,esc(cor,R(m,.88,1.08)),topo=claro); m.sai()
    elif forma=='pilar':
        m.caixa(0,0,0,w*.6,w*.6*.8,.35,cor,topo=claro); m.cil(0,0,.35,w*.2,h*.65,cor,8,r1=w*.17); m.caixa(0,0,.35+h*.65,w*.5,w*.42,.3,cor,topo=claro)
    elif forma=='idolo':
        m.torno(0,0,0,[(w*.48,0),(w*.46,h*.14),(w*.36,h*.18),(w*.34,h*.3)],8,cor); m.torno(0,0,h*.3,[(w*.24,0),(w*.28,h*.2),(w*.16,h*.36)],8,cor); m.bola(0,0,h*.78,w*.2,claro,rz=h*.17,sub=2); [m.bola(s*w*.08,-w*.17,h*.8,.07,'#2a1c14') for s in(-1,1)]
    else:
        nn=max(2,int(w/.55))
        for i in range(nn): x=-w*.45+w*.9*i/(nn-1); coluna(x,0,h*(.35+.55*abs(math.sin(i*1.9+w))))
    for i in range(5): a=R(m,3.3,6.1); m.caixa(math.cos(a)*w*.4,math.sin(a)*w*.22,0,.38,.34,.28,esc(cor,.95),topo=claro,tx=.8,ty=.8)
    if hera: heras(m,w*.7,h*.8,hera)
    if arvores:
        for i in range(3): x=(-.36,.38,.05)[i]*w; hh=h*(.55,.75,.95)[i]; m.tubo([(x,.2,0),(x*.95,.1,hh*.8)],[.09,.05],'#6b3e26',5); copa(m,(x*.95,.1,hh),w*.17,h*.12,arvores,esc(arvores,1.25),4)
def heras(m,w,h,cor,y=-.3,n=26):
    m.vento=.15
    m.mat='folha'
    for i in range(int(n*2.2)):   # folhas de hera grudadas na parede, mais juntas embaixo
        z=h*R(m,.02,1)**1.3; x=R(m,-.5,.5)*w*(1-.5*z/max(h,.01))+math.sin(z*1.7)*w*.12; t=R(m,.16,.30); a=R(m,-1.2,1.2); cc=mix(esc(cor,R(m,.75,1)),'#b5c04a',R(m,0,.5)); q=[(-.5,.35),(0,.95),(.5,.35),(.32,-.35),(-.32,-.35)]
        m.F([m.P((x+t*(u*math.cos(a)-v*math.sin(a)),y-R(m,.0,.05)-.10*t*(1+v),z+t*(u*math.sin(a)+v*math.cos(a)))) for u,v in q[::-1]],cc)
    m.mat=None
    m.vento=0
def bonecao(m,w,h,k):   # boneco de neve
    r=w*.3; m.bola(0,0,h*.24,r*1.15,'#dfeaf5',rz=h*.27,sub=2,cima='#ffffff'); m.bola(0,0,h*.62,r*.82,'#e6f0fa',rz=h*.19,sub=2,cima='#ffffff')
    for s in(-1,1): m.bola(s*r*.28,-r*.72,h*.67,.05,'#20242c')
    m.tubo([(0,-r*.75,h*.61),(0,-r*1.35,h*.59)],[.07,.001],'#ee7a2c',6); [m.bola(0,-r*(1.12-.05*i),h*(.38-.1*i),.045,'#20242c') for i in range(2)]
    n=int(k.split('_')[-2]) if k.split('_')[-2].isdigit() else 1
    if n!=2: [galho(m,(s*r*.9,0,h*.4),0 if s>0 else 3.14,.35,w*.35,.035,'#6b3a24',0) for s in(-1,1)]
    if n in(1,3): m.torno(0,0,h*.46,[(r*.75,0),(r*.86,h*.03),(r*.72,h*.07)],10,'#c8382e' if n==1 else '#2f9a86')
    if n==1: m.torno(0,0,h*.74,[(r*.8,0,'#f0b030'),(r*.82,h*.05,'#c8382e'),(r*.45,h*.17,'#c8382e'),(.02,h*.22,'#c8382e')],10); m.bola(0,0,h*.98,.12,'#f0b030')
    if n==2: m.torno(0,0,h*.74,[(r*.7,0),(r*.72,h*.12),(r*.5,h*.2)],10,'#6a5048')
    if n==3: m.torno(0,0,h*.74,[(r*1.25,0),(r*1.25,.05),(r*.6,.06),(r*.55,h*.18)],10,'#2a3f7a')
def tentaculos(m,w,h,cor,ponta,n=9,r=.12,brilho=0):
    for i in range(n):
        a=6.28*i/n+R(m,-.2,.2); pts=[];hh=h*R(m,.6,1); c,s=math.cos(a),math.sin(a)
        for q in range(9):
            t=q/8; rr=w*.42*t+(math.sin(t*7)*.08*w if t>.5 else 0); z=hh*math.sin(min(1,t*1.25)*1.57)-(hh*.18*max(0,t-.75)*4); pts.append((c*rr,s*rr,z))
        m.vento=.4; m.tubo(pts[:5],[r,r*.9,r*.75,r*.6,r*.5],cor,5,False); m.tubo(pts[4:],[r*.5,r*.4,r*.3,r*.2,.001],ponta,5,False); m.vento=0
def olho(m,x,y,z,r,iris='#58b868',dirc=(0,-1,0),branco='#f3efe6'):
    d=Vector(dirc).normalized(); m.bola(x,y,z,r,branco,sub=2); m.bola(x+d.x*r*.62,y+d.y*r*.62,z+d.z*r*.62,r*.52,iris,sub=1); m.bola(x+d.x*r*.98,y+d.y*r*.98,z+d.z*r*.98,r*.24,'#14100e',sub=0)
def dragao_ossos(m,w,h,asas=True,corpo=True):
    if corpo:
        m.entra(0,.6,0,e=1); serpente_ossos(m,w*.55,h*.4); m.sai(); cranio(m,-w*.33,.3,0,.6,chifre=.8,rz=-40)
    if asas:
        for s in((-1,1) if corpo else (1,)):
            b=(s*w*.12 if corpo else -w*.4,h*.1+1,.2); 
            for i in range(4): a=(.25+.32*i); L=w*.42; m.tubo([b,(b[0]+s*math.cos(a)*L*.6,b[1]+math.sin(a)*L*.5,.5),(b[0]+s*math.cos(a)*L,b[1]+math.sin(a)*L*.8,.02)],[.12,.08,.001],OSSO,5)
