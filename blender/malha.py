# OFICINA DE MODELOS (Blender/bpy): a "Malha" junta peças simples (caixa, cilindro, bola, torno, tubo, telhado, folha, recorte) com cor por
# face e vira um objeto do Blender. Medidas em METROS (1 m = 1 ladrilho de 32 px do jogo). Eixos do Blender: X direita, -Y frente (câmera), Z cima.
# Cor: atributo de vértice "Col". UV: U = quanto balança no vento (0–1), V = quanto brilha sozinho (0–1) — lidos pelos shaders do jogo.
import bpy, math, random, zlib
from mathutils import Matrix, Vector, noise

def lin(c):   # sRGB 0–255 → linear 0–1
    return tuple(((x/255)/12.92 if x/255 <= .04045 else ((x/255+.055)/1.055)**2.4) for x in c[:3])
def hexa(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16) for i in (0,2,4))
def C(c): return hexa(c) if isinstance(c,str) else tuple(c[:3])
def mix(a,b,t): a,b=C(a),C(b); return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
def esc(c,f): c=C(c); return tuple(max(0,min(255,x*f)) for x in c)

# PINTURAS (blender/pintado.py, folha PECA): qual pincelada vai em cada face. Sem indicação (m.mat=None), a cor decide.
MAT=dict(liso=0,tabua=1,madeira=2,reboco=3,muro=4,rocha=5,telha=6,palha=7,casca=8,metal=9,pano=10,couro=11,tijolo=12,ardosia=13,laje=14,folha=15)
def tipo_telha(c):   # palha amarelada, ardósia azul ou telha de barro
    r,g,b=C(c); return 'palha' if g>r*.68 and b<g*.8 and r>140 else 'ardosia' if b>=r*.95 else 'telha'
def tom(c,k):   # paleta do jogo: terra, oliva, tijolo queimado, azul-petróleo; nada de cor de brinquedo
    import colorsys
    h,t,v=colorsys.rgb_to_hsv(*[max(0,min(1,x/255)) for x in C(c)])
    if t>.30:
        if h<.035 or h>.90: h=(h if h<.5 else h-1)*.4+.012; t*=.78; v*=.80
        elif .17<h<.46: h-=.028; t=min(.72,t*.86); v*=.86
        elif .50<h<.70: h=h*.6+.57*.4; t*=.70; v*=.88
        elif .70<=h<=.90: t*=.70; v*=.82
        elif k in(1,2,8): t*=.80; v*=.74
        else: t*=.86; v*=.95
    elif v>.8: v*=.93
    return tuple(255*x for x in colorsys.hsv_to_rgb(h%1,t,v))
def mat_da_cor(c,area):
    import colorsys
    h,t,v=colorsys.rgb_to_hsv(*[max(0,min(1,x/255)) for x in C(c)])
    if .17<h<.45 and t>.25: return 15
    if t<.17 or (.5<h<.72 and t<.34): return 3 if v>.80 else 4 if area>1.1 else 5
    if .07<h<.17 and t<.42 and v>.72: return 3
    if .09<h<.16 and t>.55 and v>.72: return 9
    if h<.125 and v<.84 and t<.85: return 2
    return 0
class Malha:
    def __init__(s, semente='x'):
        s.v=[]; s.f=[]; s.c=[]; s.uv=[]; s.g=[]; s.r=random.Random(zlib.crc32(str(semente).encode()))
        s.M=Matrix(); s.pilha=[]; s.vento=0.0; s.brilho=0.0; s.var=.05; s.osso=None; s.vg=[]; s.liso=False; s.lisos=[]; s.ja=set(); s.mat=None; s.mts=[]; s.quina=.045; s.mole=None; s.moles=[]; s.pelo={}; s.fios=[]; s.faixas=[]; s.pinta=[]
    # --- transformação
    def entra(s, x=0,y=0,z=0, rz=0,rx=0,ry=0, e=1):
        s.pilha.append(s.M.copy())
        ee=e if isinstance(e,(tuple,list)) else (e,e,e)
        s.M=s.M@Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Rotation(math.radians(ry),4,'Y')@Matrix.Rotation(math.radians(rx),4,'X')@Matrix.Diagonal((*ee,1))
        return s
    def sai(s): s.M=s.pilha.pop(); return s
    def __enter__(s): return s
    def __exit__(s,*a): s.sai()
    def P(s,p):
        s.v.append(tuple(s.M@Vector(p))); s.vg.append(s.osso); return len(s.v)-1
    def F(s, idx, cor, topo=None):
        k=1+s.r.uniform(-s.var,s.var)
        q=frozenset(idx)
        if len(q)<len(idx) or len(q)<3 or q in s.ja: return   # face repetida ou torta: o Blender apagaria e as cores sairiam do lugar
        s.ja.add(q); s.f.append(tuple(idx)); s.c.append(esc(cor,k)); s.uv.append((s.vento,s.brilho)); s.lisos.append(s.liso); s.mts.append(MAT[s.mat] if s.mat else None); s.moles.append(s.mole)
    def faixa(s,a,b,cor,fecha=True):
        n=len(a)
        for i in range(n if fecha else n-1): j=(i+1)%n; s.F((a[i],a[j],b[j],b[i]),cor)
    # --- peças
    def caixa(s,x,y,z,w,d,h,cor,topo=None,tx=1,ty=1,base=None):   # centro x,y; z = base; tx/ty afinam o topo
        a,b=w/2,d/2; q=[]
        for (k,zz,ex,ey) in ((0,z,1,1),(1,z+h,tx,ty)):
            q.append([s.P((x+sx*a*ex,y+sy*b*ey,zz)) for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1))])
        s.faixa(q[0],q[1],cor); s.F(q[1],topo or esc(cor,1.12)); s.F(q[0][::-1],base or esc(cor,.6)); return s
    def cil(s,x,y,z,r,h,cor,n=8,r1=None,topo=None,rot=0,fundo=True):
        r1=r if r1 is None else r1
        A=[s.P((x+r*math.cos(rot+2*math.pi*i/n),y+r*math.sin(rot+2*math.pi*i/n),z)) for i in range(n)]
        if r1<=1e-4:
            t=s.P((x,y,z+h))
            for i in range(n): s.F((A[i],A[(i+1)%n],t),cor)
        else:
            B=[s.P((x+r1*math.cos(rot+2*math.pi*i/n),y+r1*math.sin(rot+2*math.pi*i/n),z+h)) for i in range(n)]
            s.faixa(A,B,cor); s.F(B,topo or esc(cor,1.12))
        if fundo: s.F(A[::-1],esc(cor,.6))
        return s
    def torno(s,x,y,z,perfil,n=10,cor='#888888',rot=0):   # perfil [(r,z[,cor da faixa])]
        ant=None
        for p in perfil:
            r,zz=p[0],p[1]; cc=p[2] if len(p)>2 else cor
            an=[s.P((x+max(r,.002)*math.cos(rot+2*math.pi*i/n),y+max(r,.002)*math.sin(rot+2*math.pi*i/n),z+zz)) for i in range(n)]
            if ant: s.faixa(ant,an,cc)
            else: s.F(an[::-1],esc(cc,.6))
            ant=an
        s.F(ant,esc(cc,1.1)); return s
    def bola(s,x,y,z,rx,cor,ry=None,rz=None,jit=0,sub=1,corte=None,cima=None):   # icosfera; cima = cor das faces de cima
        ry=ry or rx; rz=rz or rx; V,FF=ICO[sub]
        off=Vector((s.r.random()*50,s.r.random()*50,s.r.random()*50)); ids=[]
        for p in V:
            k=1+(noise.noise(p*1.7+off)*jit*1.6 if jit else 0)
            zz=p.z*k
            if corte is not None and zz<corte: zz=corte
            ids.append(s.P((x+p.x*rx*k,y+p.y*ry*k,z+zz*rz)))
        for t in FF:
            nz=(V[t[0]].z+V[t[1]].z+V[t[2]].z)/3
            cc=mix(cor,cima,max(0,min(1,(nz-.25)*3))) if cima else esc(cor,1+nz*.14)
            s.F([ids[i] for i in t],cc)
        return s
    def tubo(s,pts,raios,cor,n=6,ponta=True):
        pts=[Vector(p) for p in pts]; ant=None
        if not isinstance(raios,(list,tuple)): raios=[raios]*len(pts)
        up=Vector((0,0,1))
        for i,p in enumerate(pts):
            d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]); d=d.normalized() if d.length>1e-6 else Vector((0,0,1))
            a=d.cross(up if abs(d.z)<.95 else Vector((1,0,0))).normalized(); b=d.cross(a)
            r=raios[i]
            if r<=.0015 and i==len(pts)-1:
                t=s.P(p)
                for k in range(n): s.F((ant[k],ant[(k+1)%n],t),cor)
                return s
            an=[s.P(p+a*math.cos(2*math.pi*k/n)*r+b*math.sin(2*math.pi*k/n)*r) for k in range(n)]
            if ant: s.faixa(ant,an,cor)
            elif ponta: s.F(an[::-1],cor)
            ant=an
        if ponta: s.F(ant,cor)
        return s
    def placa(s,pts,cor,esp=0.0,verso=None):   # polígono 3D (convexo ou não) com espessura opcional pela normal
        V=[Vector(p) for p in pts]; n=(V[1]-V[0]).cross(V[2]-V[0]).normalized()
        if esp:
            a=[s.P(p+n*esp/2) for p in V]; b=[s.P(p-n*esp/2) for p in V]
            s.F(a,cor); s.F(b[::-1],verso or cor)
            m=len(V)
            for i in range(m): s.F((b[i],b[(i+1)%m],a[(i+1)%m],a[i]),esc(cor,.85))
        else:
            s.F([s.P(p) for p in V],cor); s.F([s.P(p-n*.004) for p in V][::-1],verso or esc(cor,.85))
        return s
    def perfil(s,pts,y0,y1,cor,lado=None):   # polígono no plano XZ extrudado em Y (frente y0 menor)
        a=[s.P((p[0],y0,p[1])) for p in pts]; b=[s.P((p[0],y1,p[1])) for p in pts]; m=len(pts)
        s.F(a,cor); s.F(b[::-1],cor)
        for i in range(m): s.F((a[(i+1)%m],a[i],b[i],b[(i+1)%m]),lado or esc(cor,.85))
        return s
    def folha(s,p0,ang,comp,larg,cor,ergue=.6,cai=.5,seg=3,vento=.6,corta=False):   # corta = o shader recorta em folhinhas; senão a lâmina fica inteira (brilho .06 = marca)
        # folha comprida que sobe e cai (palmeira, samambaia, capim)
        v0,b0=s.vento,s.brilho; s.brilho=b0 or (0 if corta else .06); dx,dy=math.cos(ang),math.sin(ang); px,py=-dy,dx; ant=None
        for i in range(seg+1):
            t=i/seg; r=comp*t; z=p0[2]+comp*(ergue*t-cai*t*t*1.6); w=larg*math.sin(math.pi*(.18+.82*t))*.5 if i<seg else 0
            c0=(p0[0]+dx*r,p0[1]+dy*r,z); s.vento=vento*t
            an=(s.P((c0[0]+px*w,c0[1]+py*w,z-w*.25)),s.P((c0[0],c0[1],z+w*.15)),s.P((c0[0]-px*w,c0[1]-py*w,z-w*.25)))
            if ant:
                for k in (0,1):
                    q=(ant[k],ant[k+1],an[k+1],an[k]); s.F(q,cor if k else esc(cor,.86)); s.F(q[::-1],esc(cor,.72))
            ant=an
        s.vento,s.brilho=v0,b0; return s
    def _telhado(s,x,y,z,w,d,h,cor,beiral=.35,eixo='x',parede=None,esp=.14,fiadas=0,cumeeira=None):   # duas águas; eixo = direção da cumeeira
        rz=0 if eixo=='x' else 90
        if eixo=='y': w,d=d,w
        s.entra(x,y,z,rz=rz); a,b=w/2+beiral,d/2; k=h/b; bb=b+beiral
        solta=tipo_telha(cor)!='palha'; mt=s.mat
        for sg in(-1,1):
            nf=fiadas or max(2,int(round(bb/(.60 if solta else .45))))
            for i in range(nf):   # fiadas de telha
                y0,y1=bb*(1-i/nf),bb*(1-(i+1)/nf); z0,z1=h-k*y0,h-k*y1; ff=.05
                if solta:   # telha grossa, uma a uma, cada qual um pouco torta e de outro tom
                    s.mat='reboco'; nt=max(2,int(round(2*a/.66))); lt=2*a/nt; de=(i%2)*.5
                    for q in range(nt+(i%2)):
                        x0=max(-a,-a+(q-de)*lt)+.012; x1=min(a,-a+(q+1-de)*lt)-.012
                        if x1-x0<.08: continue
                        e0=.15+s.r.uniform(-.03,.05); e1=.055; d0=s.r.uniform(-.06,.05); t0=s.r.uniform(-.02,.03); cc=mix(esc(cor,s.r.uniform(.80,1.16)),'#7c86a0',s.r.uniform(0,.16)); yb=y0+d0; zb=h-k*yb; yt=max(0,y1-.10); zt=h-k*yt
                        A=[(x0,sg*yb,zb+e0+t0),(x1,sg*yb,zb+e0-t0),(x1,sg*yt,zt+e1),(x0,sg*yt,zt+e1)]; B=[(x0,sg*yb,zb-.02),(x1,sg*yb,zb-.02),(x1,sg*yt,zt),(x0,sg*yt,zt)]
                        I=[s.P(p) for p in A]; J=[s.P(p) for p in B]
                        for f_,c_ in(((0,1,2,3),cc),): s.F([I[w] for w in(f_ if sg<0 else f_[::-1])],c_)
                        for (u_,w_),c_ in(((0,1),esc(cc,1.22)),((1,2),esc(cc,.7)),((3,0),esc(cc,.8))): g_=(J[u_],J[w_],I[w_],I[u_]); s.F(g_ if sg<0 else g_[::-1],c_)
                    s.mat=mt; continue
                p=[(-a*sg*-1,sg*y0,z0+ff+esp),(a*sg*-1,sg*y0,z0+ff+esp),(a*sg*-1,sg*y1,z1+esp),(-a*sg*-1,sg*y1,z1+esp)]
                cc=esc(cor,.9+.2*((i*7+3)%5)/5)
                s.F([s.P(q) for q in p],cc)
                s.F([s.P(q) for q in((-a*sg*-1,sg*y0,z0+esp-.06),(a*sg*-1,sg*y0,z0+esp-.06),(a*sg*-1,sg*y0,z0+ff+esp),(-a*sg*-1,sg*y0,z0+ff+esp))],esc(cor,.7))
            s.F([s.P(q) for q in((a*sg*-1,sg*bb,h-k*bb),(-a*sg*-1,sg*bb,h-k*bb),(-a*sg*-1,0,h),(a*sg*-1,0,h))],esc(cor,.45))
        for sg in(-1,1):   # beirais (tábua de testada)
            for l in(-1,1):
                pts=[(sg*a,l*bb,h-k*bb-.02),(sg*a,l*bb,h-k*bb+esp+.06),(sg*a,0,h+esp+.06),(sg*a,0,h-.02)]
                if sg*l<0: pts=pts[::-1]
                s.mat='madeira'; s.F([s.P(q) for q in pts],esc(cumeeira or '#7a4a2c',.95)); s.mat=mt; s.F([s.P((q[0]-sg*.06,q[1],q[2])) for q in pts][::-1],esc(cor,.5))
        s.mat='madeira'; s.caixa(0,0,h+esp-.06,2*a+.24,.30,.24,cumeeira or '#7a4a2c'); s.mat=mt
        if parede:
            for sg in(-1,1):
                pts=[(sg*w/2,-b,0),(sg*w/2,b,0),(sg*w/2,0,h)]
                s.mat='reboco' if mat_da_cor(parede,9)==3 else None; s.F([s.P(q) for q in (pts if sg>0 else pts[::-1])],parede); s.mat=mt
        s.sai(); return s
    def _ponta4(s,x,y,z,w,d,h,cor,beiral=.3,n=4,rot=None):   # telhado de pirâmide
        rot=math.pi/4 if rot is None else rot; f=math.sqrt(2) if n==4 else 1
        s.entra(x,y,z,e=((w/2+beiral)*f,(d/2+beiral)*f,1)); k=4
        for i in range(k):
            r0,r1=1-i/k,1-(i+1)/k; s.cil(0,0,h*i/k,r0,h/k+.02,esc(cor,.92+.12*(i%2)),n,r1=max(r1,0),rot=rot,fundo=i==0)
        s.sai(); return s
    def telhado(s,*a,**k):
        a=list(a); v=s.mat; c=a[6]; s.mat=v or tipo_telha(c)
        if s.mat!='palha' and v is None:
            import colorsys; h_,t_,v_=colorsys.rgb_to_hsv(*[x/255 for x in C(c)])
            if t_>.35 and (h_<.09 or h_>.86): a[6]='#8a5136' if int(a[3]*10+a[4]*7)%4==1 else '#4f8698'   # telha azul-petróleo; uma em cada quatro casas tem telha de madeira
        s._telhado(*a,**k); s.mat=v; cx,cy,z0,w,d,h=a[:6]; eixo=a[8] if len(a)>8 else k.get('eixo','x')
        if w*d<7 or v: return s
        from natureza import folhas   # musgo e trepadeira em cima da telha
        L,D=(w,d) if eixo=='x' else (d,w); q0=s.quina
        for i in range(int(2+L*D/9)):
            u=s.r.uniform(-.46,.46)*L; t=s.r.uniform(-.98,.98); r=s.r.uniform(.28,.72); x,y=(u,t*D/2) if eixo=='x' else (t*D/2,u); z=z0+h*(1-abs(t))+.16; g=s.r.choice(['#7f8c34','#93983a','#6d8238'])
            s.mat='folha'; s.bola(cx+x,cy+y,z,r,esc(g,.72),rz=.14,jit=.3,sub=1,cima=g); folhas(s,(cx+x,cy+y,z+.02),r*.9,r*.9,.13,g,'#c2bb58',int(8+r*20),.24,.1,.2)
        s.mat=v; return s
    def ponta4(s,*a,**k):
        a=list(a); v=s.mat
        if len(a)>6 and v is None: import colorsys; h_,t_,_v=colorsys.rgb_to_hsv(*[x/255 for x in C(a[6])]); a[6]='#4f8698' if t_>.35 and (h_<.09 or h_>.86) else a[6]
        s.mat=v or tipo_telha(a[6] if len(a)>6 else k.get('cor')); s._ponta4(*a,**k); s.mat=v; return s
    # --- efeitos no conjunto
    def neve(s,limiar=.45,cor='#eef6ff',forca=.92):   # pinta de neve as faces viradas para cima
        for i,f in enumerate(s.f):
            a,b,c=(Vector(s.v[f[k]]) for k in(0,1,2)); n=(b-a).cross(c-a)
            if n.length>1e-9 and n.normalized().z>limiar and s.uv[i][1]<.3 and a.z>.12: s.c[i]=mix(s.c[i],cor,forca)
        return s
    def ajusta(s,w=None,h=None):   # escala para a largura/altura do desenho original
        if not s.v: return s
        xs=[p[0] for p in s.v]; zs=[p[2] for p in s.v]; ex=w/max(.01,max(xs)-min(xs)) if w else None; ez=h/max(.01,max(zs)) if h else None
        ex=ex or ez or 1; ez=ez or ex; s.v=[(p[0]*ex,p[1]*ex,p[2]*ez) for p in s.v]; return s
    def ao(s,alt=.5,forca=.22):   # sombra de contato perto do chão
        for i,f in enumerate(s.f):
            z=min(s.v[k][2] for k in f)
            if z<alt and s.uv[i][1]<.3: s.c[i]=esc(s.c[i],1-forca*(1-max(0,z)/alt))
        return s
    def malha(s,nome):
        import bmesh; import numpy as np
        me=bpy.data.meshes.new(nome); me.from_pydata(s.v,[],s.f); me.validate(clean_customdata=False)
        if len(me.polygons)!=len(s.f): print('FACES PERDIDAS',nome,len(s.f)-len(me.polygons))
        at=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); uv=me.uv_layers.new(name='UVMap'); u2=me.uv_layers.new(name='Tinta')
        col=[];uu=[];uk=[]
        for p in me.polygons:
            c=[max(0,min(1,x/255)) for x in C(s.c[p.index])]; k=s.mts[p.index]; V=[me.vertices[i].co for i in p.vertices]; n=p.normal   # cor em sRGB; o shader converte
            if k is None: k=mat_da_cor(s.c[p.index],p.area)
            if s.mts[p.index] is None and k in(0,2,4,5) and n.z>.9 and p.area>4 and p.center.z<.3: k=14; s.c[p.index]=mix(s.c[p.index],'#cdb88f',.72)   # pátio e calçada: lajes
            if s.uv[p.index][1]<.3: c=[max(0,min(1,x/255)) for x in tom(s.c[p.index],k)]
            ed=max(((V[(i+1)%len(V)]-V[i]) for i in range(len(V))),key=lambda e:e.length)
            if k in(1,2,8,7): y=ed.normalized() if ed.length>1e-6 else Vector((0,0,1))   # o veio acompanha o comprimento da peça
            elif k in(6,13): y=(Vector((0,0,1))-n*n.z); y=y.normalized() if y.length>.05 else Vector((0,1,0))
            else: y=Vector((0,0,1)) if abs(n.z)<.8 else Vector((0,1,0)); y=(y-n*y.dot(n)).normalized()
            x=n.cross(y); x=x.normalized() if x.length>1e-6 else Vector((1,0,0)); d=((p.index*37)%64)/9. if k in(1,2,8) else 0
            if k==2: x,y=y,x   # esta pintura tem o veio deitado
            for v in V: col+=[*c,(k+.5)/16]; uu+=s.uv[p.index]; uk+=[v.dot(x)+d,v.dot(y)+d]
        at.data.foreach_set('color',col); uv.data.foreach_set('uv',uu); u2.data.foreach_set('uv',uk)
        me.polygons.foreach_set('use_smooth',[bool(s.lisos[p.index]) for p in me.polygons]); me.color_attributes.active_color=at; me.color_attributes.render_color_index=0
        me.materials.append(material())
        if s.quina and len(s.f)<9000:   # quina chanfrada e clara: o traço de luz pintado à mão nas madeiras e pedras
            bm=bmesh.new(); bm.from_mesh(me); cl=bm.loops.layers.float_color['Col']; ed=[]
            for e in bm.edges:
                if len(e.link_faces)!=2 or e.calc_length()<.16 or not e.is_convex: continue
                fa,fb=e.link_faces
                if e.calc_face_angle(0)<.62 or fa.loops[0][cl][3]>.93 or min(fa.calc_area(),fb.calc_area())<.004: continue
                ed.append(e)
            if ed:
                q=bmesh.ops.bevel(bm,geom=ed,offset=s.quina,offset_type='OFFSET',segments=1,profile=.5,affect='EDGES',clamp_overlap=True,material=-1,loop_slide=True)
                for fc in q['faces']:
                    if fc.normal.z<-.5: continue
                    for l in fc.loops: x=l[cl]; k=1.20+.16*max(0,fc.normal.z); l[cl]=(min(1,x[0]*k+.02),min(1,x[1]*k+.02),min(1,x[2]*k+.01),x[3])
            bm.to_mesh(me); bm.free()
            if ed and any(s.vg):   # o chanfro cria pontos novos: cada um fica com o osso do ponto de origem (senão ele não anda junto)
                from mathutils.kdtree import KDTree
                kd=KDTree(len(s.v)); [kd.insert(p,i) for i,p in enumerate(s.v)]; kd.balance(); s.vg=[s.vg[kd.find(v.co)[1]] for v in me.vertices]
        me.update(); return me
    def objeto(s,nome,colecao=None):
        o=bpy.data.objects.new(nome,s.malha(nome)); (colecao or bpy.context.scene.collection).objects.link(o); return o
    def tris(s): return sum(len(f)-2 for f in s.f)

def _ico():
    import bmesh
    out={}
    for sub in(0,1,2,3):
        bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub+1 if sub else 1,radius=1)
        bm.verts.ensure_lookup_table(); out[sub]=([v.co.copy() for v in bm.verts],[tuple(v.index for v in f.verts) for f in bm.faces]); bm.free()
    return out
ICO=_ico()

def material():
    m=bpy.data.materials.get('elyndra')
    if m: return m
    m=bpy.data.materials.new('elyndra')
    m.use_nodes=True; nt=m.node_tree; b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'); a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'
    nt.links.new(a.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.9
    return m

def limpar(): bpy.ops.wm.read_factory_settings(use_empty=True)
def exportar(arq,**k):
    op=dict(filepath=arq,export_format='GLB',export_yup=True,export_apply=False,export_normals=False,export_texcoords=True,export_vertex_color='ACTIVE',export_materials='EXPORT',export_cameras=False,export_lights=False,export_animations=False)
    op.update(k); bpy.ops.export_scene.gltf(**op)
