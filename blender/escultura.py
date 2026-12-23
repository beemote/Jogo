# ESCULTURA DOS BICHOS E MONSTROS: funde as peças de carne da receita (corpo, pernas, cabeça…) numa forma só, sem emenda, com dobra macia nas juntas,
# tufos de pelo por cima e luz pintada no vértice. O que é duro (chifre, sela, olho, arma, asa) fica como peça à parte, com quina chanfrada.
# Uso: m=Malha(..); receita(m); esculpir(m,armadura). Na receita: m.mole=True marca carne à força, False = peça dura, None = decide pelo formato.
#   m.faixas=[dict(p0,p1,a0,a1,cor,barra,esp)] pano/correia/armadura que veste o corpo em volta do eixo p0→p1, do ângulo a0 a a1 (0 = em cima)  ·  m.pinta=[(centro, raios, cor)]
#   m.pelo={osso:(comprimento, tufos por m²)}  ·  m.fios=[(ponto, direção, comprimento, largura, cor, osso)] (crina, juba, rabo)
import math,random,zlib,bpy,bmesh,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from malha import C,MAT,mat_da_cor,tom as _tom,mix,esc
import colorsys
def tom(c,k):   # tintas de bicho: verdes puxados para o oliva e nada berrante
    h,t,v=colorsys.rgb_to_hsv(*[max(0,min(1,x/255)) for x in _tom(c,k)])
    if .24<h<.44: h=h-.07*min(1,(h-.24)/.08); t*=.80
    return tuple(255*x for x in colorsys.hsv_to_rgb(h,min(t,.74),v))
def pintar(V,F,CO,N,alt):   # claro em cima e nas saliências, frio e escuro embaixo
    n=len(V); S_=np.zeros((n,3)); K=np.zeros(n)
    for f in F:
        for a,b in zip(f,f[1:]+f[:1]): S_[a]+=V[b]; S_[b]+=V[a]; K[a]+=1; K[b]+=1
    K[K==0]=1; c=((V-S_/K[:,None])*N).sum(1)
    for _ in range(3):
        A=np.zeros(n); 
        for f in F: A[f]+=c[f].mean()
        c=.4*c+.6*A/np.maximum(1,K/2)
    c=np.clip(c/(np.percentile(np.abs(c),88)+1e-9),-1.2,1.2); z=V[:,2]/max(.1,alt); up=N[:,2]
    k=1.02+.26*c*(c>0)+.42*c*(c<0)+.20*up+.46*(z-.62); o=CO*k[:,None]; f=np.clip(-up*.35+(.35-z)*.35,0,.38)[:,None]; return np.clip(o*(1-f)+o*np.array([.72,.74,1.05])*f,0,1)
def pedacos(m):
    p=list(range(len(m.v)))
    def r(i):
        while p[i]!=i: p[i]=p[p[i]]; i=p[i]
        return i
    for f in m.f:
        a=r(f[0])
        for i in f[1:]: p[r(i)]=a
    d={}
    for k,f in enumerate(m.f): d.setdefault(r(f[0]),[]).append(k)
    return list(d.values())
def esculpir(m,ob,nome='M',faces=3400,vox=None,junta=.055,liso=4,duro_ossos=('arma_d','arma_e','capa','capa2')):
    alt=max(v[2] for v in m.v)-min(0,min(v[2] for v in m.v)); tam=max(alt,.3); vox=vox or tam/62; V=[Vector(v) for v in m.v]; mole=[];duro=[]
    for fs in pedacos(m):
        vs={i for f in fs for i in m.f[f]}; P=np.array([m.v[i] for i in vs]); d=P.max(0)-P.min(0); ar={}
        for f in fs:
            q=m.f[f]
            for a,b in zip(q,q[1:]+q[:1]): ar[frozenset((a,b))]=ar.get(frozenset((a,b)),0)+1
        # espessura de verdade: volume ÷ área
        vol=0;area=0
        for f in fs:
            q=[V[i] for i in m.f[f]]
            for i in range(1,len(q)-1): vol+=q[0].dot(q[i].cross(q[i+1]))/6; area+=(q[i]-q[0]).cross(q[i+1]-q[0]).length/2
        esp=abs(vol)/max(area,1e-9)*3; mk=m.moles[fs[0]]; osso=m.vg[m.f[fs[0]][0]]
        ok=mk if mk is not None else (m.uv[fs[0]][1]<.3 and esp>vox*1.15 and d.min()>vox*2.6 and osso not in duro_ossos)
        (mole if ok else duro).extend(fs)
    VV=[];FF=[];CC=[];MM=[];WW=[];BR=[];SM=[]; ossos=sorted({b or 'raiz' for b in m.vg}); ix={b:i for i,b in enumerate(ossos)}; rng=np.random.default_rng(zlib.crc32(nome.encode()))
    if mole:
        me=bpy.data.meshes.new('t'); u=sorted({i for f in mole for i in m.f[f]}); mp={a:b for b,a in enumerate(u)}; me.from_pydata([m.v[i] for i in u],[],[[mp[i] for i in m.f[f]] for f in mole]); bm=bmesh.new(); bm.from_mesh(me)
        be=[e for e in bm.edges if e.is_boundary]; 
        if be: bmesh.ops.holes_fill(bm,edges=be,sides=0)
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new('t',me); bpy.context.scene.collection.objects.link(o)
        a=o.modifiers.new('r','REMESH'); a.mode='VOXEL'; a.voxel_size=vox; a.adaptivity=0; b=o.modifiers.new('s','SMOOTH'); b.factor=.5; b.iterations=liso
        dg=bpy.context.evaluated_depsgraph_get(); n=len(o.evaluated_get(dg).data.polygons); c=o.modifiers.new('d','DECIMATE'); c.ratio=min(1,faces/max(1,n*2)); dg.update(); e=o.evaluated_get(dg); q=e.to_mesh()
        P=np.array([v.co[:] for v in q.vertices]); N=np.array([v.normal[:] for v in q.vertices]); F=[list(f.vertices) for f in q.polygons]; e.to_mesh_clear(); bpy.data.objects.remove(o)
        T=BVHTree.FromPolygons(V,[m.f[f] for f in mole]); cf=np.array([[max(0,min(1,x/255)) for x in (tom(m.c[f],0) if m.uv[f][1]<.3 else C(m.c[f]))] for f in mole]); cf=np.minimum(cf,.90); br=np.array([m.uv[f][1] for f in mole])
        k=[T.find_nearest(Vector(p))[2] for p in P]; co=cf[k]; bb=br[k]
        por={}
        for f in mole: por.setdefault(m.vg[m.f[f][0]] or 'raiz',[]).append(m.f[f])
        W=np.zeros((len(P),len(ossos)))
        for b,fs in por.items():
            t=BVHTree.FromPolygons(V,fs); dd=np.array([t.find_nearest(Vector(p))[3] for p in P]); W[:,ix[b]]=np.exp(-(dd/(junta*tam))**2)+1e-9/(1e-6+dd)
        W/=W.sum(1)[:,None]; W[W<.06]=0
        s=np.argsort(W,1)[:,:-4]; np.put_along_axis(W,s,0,1); W/=W.sum(1)[:,None]
        for ce,ra,c in m.pinta: q=(((P-np.array(ce))/np.array(ra))**2).sum(1)<1; co[q]=np.array([x/255 for x in tom(c,0)])
        A=np.zeros_like(co);K=np.zeros(len(P))   # beirada das manchas um pouco macia
        for f in F: A[f]+=co[f].mean(0); K[f]+=1
        co=co*.5+.5*A/np.maximum(K,1)[:,None]; gr=1+.05*np.sin(P[:,0]*23/tam+np.sin(P[:,1]*17/tam)*2)*np.sin(P[:,2]*19/tam); cl=pintar(P,F,co*gr[:,None],N,alt)
        VV+=P.tolist(); FF+=F; WW+=list(W); CC+=[[cl[i].tolist() for i in f] for f in F]; MM+=[10]*len(F); BR+=[float(bb[f].mean()) for f in F]; SM+=[True]*len(F)
        # ---- panos, correias e placas que vestem o corpo
        TB=BVHTree.FromPolygons([Vector(p) for p in P],F); vest=[]
        for fx in m.faixas:
            p0,p1=Vector(fx['p0']),Vector(fx['p1']); ax=(p1-p0); cp=ax.length; ax.normalize(); up=Vector((0,0,1)); up=(up-ax*up.dot(ax)).normalized(); la=ax.cross(up); a0,a1=math.radians(fx['a0']),math.radians(fx['a1']); e=fx.get('esp',.02); nu=max(1,int(cp/(.055*tam))) if not fx.get('nu') else fx['nu']; na=fx.get('na') or max(3,int((a1-a0)/.26)); cor=fx['cor']; bar=fx.get('barra'); k=fx.get('mat',10); vest.append((p0,ax,up,la,cp,a0,a1)); G=[]
            us=[0,.0+min(.3,e*1.6/cp)]+[i/nu for i in range(1,nu)]+[1-min(.3,e*1.6/cp),1] if bar else [i/nu for i in range(nu+1)]; us=sorted(set(us)); fr=min(.2,e*1.9/(.25*max(.3,a1-a0))); vs=[0,fr]+[i/na for i in range(1,na) if fr<i/na<1-fr]+[1-fr,1] if bar and a1-a0<6.2 else [i/na for i in range(na+1)]
            pt=fx.get('pontas',0)
            for i,u in enumerate(us):
                ln=[]
                for v in vs:
                    vv=v if not pt else .5+(v-.5)*(1+pt*(abs(math.sin(u*math.pi*fx.get('dentes',3)))-.5)); a=a0+(a1-a0)*vv; d=up*math.cos(a)+la*math.sin(a); o=p0+ax*(cp*u); h=TB.ray_cast(o,d,fx.get('lim',9)); ln.append((h[0] if h[0] else o+d*(ln[-1][1] if ln else min(.1,fx.get('lim',9))),(h[0]-o).length if h[0] else (ln[-1][1] if ln else .1),d))
                G.append(ln)
            nl=len(vs); k0=len(VV)
            for nivel in(1,0):
                for i,ln in enumerate(G):
                    for j,(p,_,d) in enumerate(ln):
                        viz=[G[x][y] for x in range(max(0,i-1),min(len(G),i+2)) for y in range(max(0,j-1),min(nl,j+2))]; ds=max((q[1] for q in viz)) if nivel else ln[j][1]; o=p-d*ln[j][1]; VV.append(tuple(o+d*(ln[j][1]*.45+ds*.55+e if nivel else ln[j][1]-.004))); W2=W[TB.find_nearest(p)[2] is not None and F[TB.find_nearest(p)[2]][0]]; WW.append(W2)
            n1=len(G)*nl
            for i in range(len(G)-1):
                for j in range(nl-1):
                    b_=bar and (i in(0,len(G)-2) or (a1-a0<6.2 and j in(0,nl-2))); cc=bar if b_ else cor; x=fx.get('xadrez'); 
                    if x and not b_ and (i+j)%2: cc=x
                    base=np.array([y/255 for y in tom(cc,9 if b_ else k)]); q=[k0+i*nl+j,k0+i*nl+j+1,k0+(i+1)*nl+j+1,k0+(i+1)*nl+j]; FF.append(q); CC.append([(np.clip(base*(.72+.42*max(0,min(1,VV[z][2]/alt*1.1))),0,1)).tolist() for z in q]); MM.append(9 if b_ else k); BR.append(0.); SM.append(False)
            for A_ in([(i*nl+j,i*nl+j+1) for i in(0,) for j in range(nl-1)],[((len(G)-1)*nl+j+1,(len(G)-1)*nl+j) for j in range(nl-1)],[((i+1)*nl,i*nl) for i in range(len(G)-1)],[(i*nl+nl-1,(i+1)*nl+nl-1) for i in range(len(G)-1)]):
                base=np.array([y/255 for y in tom(bar or cor,9 if bar else k)])*.62
                for a,b in A_: FF.append([k0+b,k0+a,k0+n1+a,k0+n1+b]); CC.append([base.tolist()]*4); MM.append(9 if bar else k); BR.append(0.); SM.append(False)
        def coberto(p):
            for p0,ax,up,la,cp,a0,a1 in vest:
                q=Vector(p)-p0; u=q.dot(ax)
                if -.01<u<cp+.01:
                    a=math.atan2(q.dot(la),q.dot(up))
                    if a0-.12<a<a1+.12: return True
            return False
        # ---- pelo: tufos largos deitados para trás
        def tufo(p,n,d,l,w,c,ow,br_=0.,ponta=1.18):
            d=d/(np.linalg.norm(d)+1e-9); s=np.cross(d,n); s/=np.linalg.norm(s)+1e-9; k=len(VV); 
            VV.extend([(p-s*w*.30).tolist(),(p+s*w*.30).tolist(),(p+d*l*.45+s*w*.52+n*l*.06).tolist(),(p+d*l*.45-s*w*.52+n*l*.06).tolist(),(p+d*l*.42+n*(l*.05+w*.16)).tolist(),(p+d*l-n*l*.05).tolist(),(p+n*w*.08-d*l*.05).tolist()]); WW.extend([ow]*7); c=np.asarray(c); c0=np.clip(c*.86,0,1).tolist(); c1=np.clip(c*1.0,0,1).tolist(); c2=np.clip(c*ponta+.03,0,1).tolist()
            for f,cc in (((0,3,4,6),(c0,c1,c1,c0)),((6,4,2,1),(c0,c1,c1,c0)),((3,5,4),(c1,c2,c2)),((4,5,2),(c2,c2,c1))): FF.append([k+i for i in f]); CC.append([list(x) for x in cc]); MM.append(10); BR.append(br_); SM.append(False)
        if getattr(m,'pelo',None):
            Pp=np.array([P[f[0]]+(P[f[1]]-P[f[0]])*0 for f in F]); ce=np.array([P[f].mean(0) for f in F]); nf=np.array([N[f].mean(0) for f in F]); ar=np.array([np.linalg.norm(np.cross(P[f[1]]-P[f[0]],P[f[2]]-P[f[0]]))/2 for f in F]); dom=W[[f[0] for f in F]].argmax(1)
            for b,x in m.pelo.items():
                if b not in ix: continue
                l,dens=x[:2]; cond=x[2] if len(x)>2 else None; sel=np.nonzero((dom==ix[b])&(np.array([cond(q,r) for q,r in zip(ce,nf)]) if cond else True))[0]
                if not len(sel): continue
                q=int(ar[sel].sum()*dens); 
                postos=[]
                for i in rng.choice(sel,size=q*4,p=ar[sel]/ar[sel].sum()):   # espalhado por igual, sem amontoar
                    if len(postos)>=q: break
                    f=F[i]; a=rng.random(3); a/=a.sum(); p=(P[f[:3]]*a[:,None]).sum(0)
                    if coberto(p) or any((p[0]-o[0])**2+(p[1]-o[1])**2+(p[2]-o[2])**2<(l*.30)**2 for o in postos): continue
                    postos.append(p)
                    n=nf[i]/(np.linalg.norm(nf[i])+1e-9); fl=np.array(x[3] if len(x)>3 else (0,1.,-.45)); d=fl-n*(fl@n); d=d/(np.linalg.norm(d)+1e-6)+n*(.13 if len(x)<5 else .05)+rng.normal(0,.09 if len(x)<5 else .04,3); ll=l*rng.uniform(.7,1.25); tufo(p,n,d,ll,ll*rng.uniform(.40,.55)*(x[4] if len(x)>4 else 1),co[f[0]]*rng.uniform(.93,1.07)*(1+.12*n[2]),W[f[0]],float(bb[f[0]]))
    else:
        def tufo(*a,**k): pass
    for p,d,l,w,c,b in getattr(m,'fios',[]):
        d=np.array(d,float); n=np.cross(d,np.cross(np.array([0,0,1.]) if abs(d[2])<.9*np.linalg.norm(d) else np.array([0,1.,0]),d)); n/=np.linalg.norm(n)+1e-9; ow=np.zeros(len(ossos)); ow[ix.setdefault(b,ix.get(b,0))]=1
        if mole: tufo(np.array(p,float),n,d,l,w,[x/255 for x in tom(c,0)],ow)
    # ---- peças duras
    if duro:
        bm=bmesh.new(); lc=bm.loops.layers.float_color.new('c'); lm=bm.faces.layers.int.new('m'); lb=bm.faces.layers.float.new('b'); lo=bm.verts.layers.int.new('o'); mp={}
        for f in duro:
            for i in m.f[f]:
                if i not in mp: mp[i]=bm.verts.new(m.v[i]); mp[i][lo]=ix[m.vg[i] or 'raiz']
            try: q=bm.faces.new([mp[i] for i in m.f[f]])
            except ValueError: continue
            k=m.mts[f]; c=m.c[f]; b=m.uv[f][1]; c=C(c) if b>=.3 or max(C(c))<228 else esc(c,228/max(C(c))); k=mat_da_cor(c,.1) if k is None else k; k=10 if k==15 else k; q[lm]=k; q[lb]=b; c=[max(0,min(1,x/255)) for x in (tom(c,k) if b<.3 else C(c))]
            for l in q.loops: l[lc]=(*c,1)
        bm.normal_update(); ed=[e for e in bm.edges if len(e.link_faces)==2 and e.is_convex and not any(len(x.verts)==3 for x in e.link_faces) and e.calc_length()>.05*tam and e.calc_face_angle(0)>.6 and min(x.calc_area() for x in e.link_faces)>.0006*tam*tam]
        if ed:
            q=bmesh.ops.bevel(bm,geom=ed,offset=.011*tam,offset_type='OFFSET',segments=1,profile=.5,affect='EDGES',clamp_overlap=True,material=-1,loop_slide=True)
            for f in q['faces']:
                for l in f.loops: x=l[lc]; l[lc]=(min(1,x[0]*1.25+.02),min(1,x[1]*1.25+.02),min(1,x[2]*1.22+.02),1)
        k0=len(VV); bm.verts.index_update(); bm.normal_update()
        for v in bm.verts: w=np.zeros(len(ossos)); w[v[lo]]=1; WW.append(w); VV.append(tuple(v.co))
        for f in bm.faces:
            z=f.calc_center_median().z/alt; g=(1+.16*f.normal.z+.22*(z-.6)) if f[lb]<.3 else 1; FF.append([k0+v.index for v in f.verts]); CC.append([[max(0,min(1,l[lc][i]*g)) for i in range(3)] for l in f.loops]); MM.append(f[lm]); BR.append(f[lb]); SM.append(False)
        bm.free()
    me=bpy.data.meshes.new(nome); me.from_pydata(VV,[],FF); at=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); uv=me.uv_layers.new(name='UVMap'); u2=me.uv_layers.new(name='Tinta'); col=[];a=[];b=[]
    if len(me.polygons)!=len(FF): print('FACES PERDIDAS',nome)
    for p in me.polygons:
        n=p.normal; e=int(np.argmax(np.abs(n[:]))); i=p.index
        for q,c in zip(p.vertices,CC[i]): v=me.vertices[q].co; col+=[*c,(MM[i]+.5)/16]; a+=[0.,BR[i]]; b+=[(v.y,v.z),(v.x,v.z),(v.x,v.y)][e]
    at.data.foreach_set('color',col); uv.data.foreach_set('uv',a); u2.data.foreach_set('uv',b); me.polygons.foreach_set('use_smooth',SM); me.color_attributes.active_color=at; me.color_attributes.render_color_index=0
    mt=bpy.data.materials.new('bicho'); mt.use_nodes=True; nt=mt.node_tree; bs=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); vc=nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name='Col'; nt.links.new(vc.outputs[0],bs.inputs['Base Color']); me.materials.append(mt); me.update()
    o=bpy.data.objects.new(nome,me); bpy.context.scene.collection.objects.link(o); o.parent=ob; W=np.array(WW); W[W<.05]=0; W/=W.sum(1)[:,None]
    for j,bn in enumerate(ossos):
        if not W[:,j].any(): continue
        g=o.vertex_groups.new(name=bn)
        for i in np.nonzero(W[:,j])[0]: g.add([int(i)],float(W[i,j]),'REPLACE')
    md=o.modifiers.new('Armature','ARMATURE'); md.object=ob; o['tris']=sum(len(f)-2 for f in FF); return o
