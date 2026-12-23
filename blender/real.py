# GENTE REALISTA: monta cada pessoa sobre a malha livre do MakeHuman (CC0) — corpo por idade/sexo/força, rosto próprio, pele fotográfica, cabelo —
# e corta a roupa em cima do corpo (casca afastada da pele, com bainha, dobras e costura). Só dados CC0; nada do programa MakeHuman é usado.
import bpy,bmesh,numpy as np,json,gzip,os,math,random,glob,re
from mathutils import Vector,Matrix,Quaternion
from malha import lin,C,esc,mix,limpar,exportar
MH=os.environ.get('MH','/home/user/ferramentas/real/mh/makehuman/data'); AR=os.environ.get('AR','/home/user/ferramentas/real/npm/ara3d-data/package/assets')
_c={}
def _uma(f):   # guarda o que já leu
    def g(*a):
        k=(f.__name__,)+a
        if k not in _c: _c[k]=f(*a)
        return _c[k]
    return g
@_uma
def base():
    V=[];T=[];F=[];FT=[];G=[];g=''
    for l in open(MH+'/3dobjs/base.obj'):
        a=l.split()
        if not a: continue
        if a[0]=='v': V.append([float(x) for x in a[1:4]])
        elif a[0]=='vt': T.append([float(x) for x in a[1:3]])
        elif a[0]=='g': g=a[1]
        elif a[0]=='f': q=[x.split('/') for x in a[1:]]; F.append([int(x[0])-1 for x in q]); FT.append([int(x[1])-1 if len(x)>1 and x[1] else 0 for x in q]); G.append(g)
    return np.array(V,dtype=np.float64),np.array(T),F,FT,np.array(G)
@_uma
def alvo(n):
    p=f'{MH}/targets/{n}.target'
    if not os.path.exists(p): print('SEM ALVO',n); return np.zeros(0,int),np.zeros((0,3))
    L=[l.split() for l in open(p) if l.strip() and l[0]!='#']; return np.array([int(a[0]) for a in L]),np.array([[float(x) for x in a[1:4]] for a in L])
@_uma
def rig():
    d=json.load(open(MH+'/rigs/default.mhskel')); w=json.load(open(MH+'/rigs/default_weights.mhw'))['weights']; B=[]; 
    def poe(b):
        if b in B: return
        if d['bones'][b]['parent']: poe(d['bones'][b]['parent'])
        B.append(b)
    for b in d['bones']: poe(b)
    ix={b:i for i,b in enumerate(B)}; W=np.zeros((19158,len(B)),np.float32)
    for b,l in w.items():
        for v,x in l: W[int(v),ix[b]]+=x
    s=W.sum(1); W[s<1e-6,ix['root']]=1; W/=W.sum(1)[:,None]; return d,B,ix,W
@_uma
def pacote(n):
    b=gzip.decompress(open(f'{AR}/proxies/{n}.pack','rb').read()); h=int.from_bytes(b[4:8],'little'); m=json.loads(b[8:8+h]); o=8+h; o+=(-o)%4; r={'meta':m['meta']}; T={'Uint32Array':np.uint32,'Float32Array':np.float32,'Uint8Array':np.uint8,'Uint16Array':np.uint16}
    for a in m['arrays']: r[a['name']]=np.frombuffer(b,T[a['type']],a['length'],o+a['offset'])
    return r
# osso do MakeHuman → osso do jogo
def _meu(b):
    l='_e' if b.endswith('.L') else '_d'; n=b.split('.')[0]
    for k,v in (('clavicle','ombro'),('shoulder01','ombro'),('upperarm','braco'),('lowerarm','mao'),('wrist','punho'),('metacarpal','punho'),('finger','punho'),('upperleg','perna'),('lowerleg','pe'),('foot','tornozelo'),('toe','dedos')):
        if n.startswith(k): return v+l
    if n in('root','pelvis','spine05'): return 'quadril'
    if n in('spine04','spine03'): return 'tronco'
    if n in('spine02','spine01','breast'): return 'peito'
    if n.startswith('neck'): return 'pescoco'
    if n in('jaw','special03','special06') or n.startswith('tongue') or n in('oris04','oris05','oris06','oris07','risorius03','risorius02x'): return 'mandibula'
    return 'cabeca'
OSSOS=[('raiz',None),('quadril','raiz'),('tronco','quadril'),('peito','tronco'),('pescoco','peito'),('cabeca','pescoco'),('mandibula','cabeca')]+[x for l in 'de' for x in((f'ombro_{l}','peito'),(f'braco_{l}',f'ombro_{l}'),(f'mao_{l}',f'braco_{l}'),(f'punho_{l}',f'mao_{l}'),(f'arma_{l}',f'punho_{l}'),(f'perna_{l}','quadril'),(f'pe_{l}',f'perna_{l}'),(f'tornozelo_{l}',f'pe_{l}'),(f'dedos_{l}',f'tornozelo_{l}'),(f'asa_{l}','peito'),(f'ponta_{l}',f'asa_{l}'))]+[('capa','peito'),('capa2','capa'),('capa3','capa2'),('aba_f','quadril'),('aba_t','quadril'),('cauda','quadril'),('cauda2','cauda')]
NM=[o for o,_ in OSSOS]
def bl(v): v=np.asarray(v); return np.stack([v[...,0],-v[...,2],v[...,1]],-1)*.1   # dm, Y para cima → m, Z para cima, olhando para −Y

# ESTILO: proporção heroica (cabeça pequena, ombro largo, antebraço, mão, canela e pé grandes), com luz pintada na cor do vértice
ESTILO={'quadril':(1.06,1.08,1),'tronco':(1.08,1.08,1.0),'peito':(1.24,1.18,1.02),'pescoco':(1.3,1.3,.62),'cabeca':(1.13,1.12,1.08),'mandibula':(1.13,1.12,1.08),**{f'{b}_{l}':v for l in 'de' for b,v in dict(ombro=(1.24,1.18,1.02),dedos=(1.36,1.26,1.25),braco=(1.22,1.22,1.0),mao=(1.42,1.42,.98),punho=(1.42,1.42,1.3),arma=(1.3,1.3,1.2),perna=(1.21,1.21,.93),pe=(1.30,1.30,.93),tornozelo=(1.36,1.26,1.25),asa=(1,1,1),ponta=(1,1,1)).items()},'capa':(1.3,1.1,.95),'capa2':(1.4,1.1,.94),'capa3':(1.4,1.1,.94),'aba_f':(1.06,1.08,.94),'aba_t':(1.06,1.08,.94),'cauda':(1,1,1),'cauda2':(1,1,1)}
def estilizar(V,W,j):
    H={};N={}
    for n,p in OSSOS:
        o=np.array(j[n],float); H[n]=o if p is None else H[p]+np.array(ESTILO.get(p,(1,1,1)))*(o-np.array(j[p],float))
    Q=np.zeros_like(V); T=W.sum(1,keepdims=True)
    for i,n in enumerate(NM):
        k=W[:,i]>0
        if k.any(): Q[k]+=W[k,i:i+1]*(H[n]+np.array(ESTILO.get(n,(1,1,1)))*(V[k]-np.array(j[n],float)))
    Q/=T; b=Q[:,2].min(); Q[:,2]-=b; H={n:tuple(float(x) for x in(h-np.array([0,0,b if n!='raiz' else 0]))) for n,h in H.items()}; return Q,H
def pintar(V,F,CO,forca=1.):   # claro nas quinas, escuro nos vãos e embaixo: a pintura à mão das peças
    from collections import defaultdict
    ch={};ig=np.zeros(len(V),int)
    for i,v in enumerate(np.round(V,4)): ig[i]=ch.setdefault(tuple(v),len(ch))
    n=len(ch); P=np.zeros((n,3)); P[ig]=V; S_=np.zeros((n,3)); K=np.zeros(n); N=np.zeros((n,3))
    for f in F:
        q=ig[f]; nn=np.cross(P[q[2]]-P[q[0]],P[q[-1]]-P[q[1]] if len(q)>3 else P[q[2]]-P[q[1]]); N[q]+=nn
        for a,b in zip(q,np.roll(q,-1)): S_[a]+=P[b]; S_[b]+=P[a]; K[a]+=1; K[b]+=1
    K[K==0]=1; l=np.linalg.norm(N,axis=1,keepdims=True); N/=np.where(l<1e-12,1,l); c=((P-S_/K[:,None])*N).sum(1)
    for _ in range(2):
        A=np.zeros(n);
        for f in F: q=ig[f]; A[q]+=c[q].mean()*len(q)
        c=.5*c+.5*A/np.maximum(1,K*1.)*1.
    s_=np.percentile(np.abs(c),85)+1e-9; c=np.clip(c/s_,-1.2,1.2)[ig]; z=V[:,2]/max(.1,V[:,2].max()); up=N[ig][:,2]
    k=1+forca*(.24*c*(c>0)+.34*c*(c<0)+.10*up+.34*(z-.65)); return np.clip(CO*k[:,None],0,1)

class Gente:
    enxuga=.5   # quanto tira de triângulos das peças duras
    def __init__(s,sem,fem=False,idade='young',musc=0.,peso=0.,alt=0.,raca=(('caucasian',1.),),rosto=1.,extra=()):
        s.r=random.Random(sem); V=base()[0].copy(); g='female' if fem else 'male'; s.fem=fem; s.idade=idade
        def ap(n,k):
            i,d=alvo(n)
            if len(i): V[i]+=d*k
        for rc,k in raca: ap(f'macrodetails/{rc}-{g}-{idade}',k)
        ms=[('average',1-abs(musc)),('max' if musc>0 else 'min',abs(musc))]; ps=[('average',1-abs(peso)),('max' if peso>0 else 'min',abs(peso))]
        for m,a in ms:
            for p,b in ps:
                if a*b>.01:
                    ap(f'macrodetails/universal-{g}-{idade}-{m}muscle-{p}weight',a*b)
                    if abs(alt)>.02: ap(f'macrodetails/height/{g}-{idade}-{m}muscle-{p}weight-{"max" if alt>0 else "min"}height',a*b*abs(alt))
                    ap(f'macrodetails/proportions/{g}-{idade}-{m}muscle-{p}weight-idealproportions' ,a*b*.6) if os.path.exists(f'{MH}/targets/macrodetails/proportions/{g}-{idade}-{m}muscle-{p}weight-idealproportions.target') else None
        P=['nose/nose-scale-horiz','nose/nose-scale-vert','nose/nose-scale-depth','nose/nose-hump','nose/nose-curve','nose/nose-width1','chin/chin-width','chin/chin-height','chin/chin-prominent','head/head-scale-horiz','head/head-scale-vert','head/head-fat','mouth/mouth-scale-horiz','cheek/cheek-bones','cheek/cheek-volume','eyes/eye-scale','eyes/eye-bag','ears/ear-scale','eyebrows/eyebrows-trans','forehead/forehead-scale-vert']   # um rosto para cada um
        for p in P:
            k=s.r.gauss(0,.33)*rosto; k=max(-.7,min(.7,k)); pasta,n=p.split('/')
            for l in(('l-','r-') if pasta in('cheek','eyes','ears') else ('',)):
                for up,dn in(('incr','decr'),('up','down'),('convex','concave')):
                    a=f'{pasta}/{l}{n}-{up if k>0 else dn}'
                    if os.path.exists(f'{MH}/targets/{a}.target'): ap(a,abs(k)); break
        for n,k in extra: ap(n,k)
        s.M=V; s.partes=[]; s.cobre=np.zeros(len(base()[2]),bool); d,B,ix,W=rig(); J={b:V[d['joints'][d['bones'][b]['head']]].mean(0) for b in B}; s.ch=min(V[i][1] for f,g_ in zip(base()[2],base()[4]) if g_=='body' for i in f)
        s.M[:,1]-=s.ch; J={b:bl(j-np.array([0,s.ch,0])) for b,j in J.items()}; s.J=J; s.V=bl(s.M); s.W=W; s.B=B; s.ix=ix
        meu=np.zeros((len(B),len(NM)),np.float32)
        for i,b in enumerate(B): meu[i,NM.index(_meu(b))]=1
        s.meu=meu; s.WM=W@meu; s.normais(); s.campos()
    def normais(s):
        F=[f for f,g in zip(base()[2],base()[4]) if len(f)==4 or len(f)==3]; Q=np.array([f if len(f)==4 else f+[f[2]] for f in F]); n=np.cross(s.V[Q[:,2]]-s.V[Q[:,0]],s.V[Q[:,3]]-s.V[Q[:,1]]); N=np.zeros_like(s.V)
        for i in range(4): np.add.at(N,Q[:,i],n)
        s.N=N/np.maximum(np.linalg.norm(N,axis=1),1e-9)[:,None]
    def campos(s):   # posição ao longo do braço e da perna: 0 = ombro/quadril, 1 = cotovelo/joelho, 2 = punho/tornozelo
        J=s.J; s.eixo={}
        for l,L in(('d','.R'),('e','.L')): s.eixo['braco_'+l]=[J['upperarm01'+L],J['lowerarm01'+L],J['wrist'+L]]; s.eixo['perna_'+l]=[J['upperleg01'+L],J['lowerleg01'+L],J['foot'+L]]
        W=s.WM; ib=lambda *n: sum(W[:,NM.index(x)] for x in n); s.classe=np.zeros(len(s.V),int)   # 0 tronco 1/2 braço d/e 3/4 perna d/e 5 mão 6 pé 7 cabeça/pescoço
        A=np.stack([ib('quadril','tronco','peito','ombro_d','ombro_e'),ib('braco_d','mao_d'),ib('braco_e','mao_e'),ib('perna_d','pe_d'),ib('perna_e','pe_e'),ib('punho_d','punho_e'),ib('tornozelo_d','tornozelo_e','dedos_d','dedos_e'),ib('cabeca','pescoco','mandibula')],1); s.classe=A.argmax(1)
        s.t=np.zeros(len(s.V))
        for k,c in(('braco_d',1),('braco_e',2),('perna_d',3),('perna_e',4)):
            m=s.classe==c; s.t[m]=s.ao_longo(k,s.V[m])
    def ao_longo(s,k,P):
        a,b,c=s.eixo[k]; t1=((P-a)@(b-a))/((b-a)@(b-a)); t2=((P-b)@(c-b))/((c-b)@(c-b)); return np.where(t1<1,np.minimum(t1,1),1+np.maximum(t2,0))
    def ponto(s,k,t): a,b,c=s.eixo[k]; return (a+(b-a)*t,(b-a)) if t<=1 else (b+(c-b)*(t-1),(c-b))
    # ---- junta uma parte: v (n,3) na pose A; f lista de faces; uv por canto; w pesos (n, ossos do MH) ou nome de osso do jogo
    def parte(s,mat,v,f,uv,w,cor='#ffffff',livre=False):
        if not len(v) or not len(f): return
        cs=np.array(cor) if isinstance(cor,np.ndarray) else np.tile(np.array(lin(C(cor))[:3]),(len(v),1)); s.partes.append(dict(mat=mat,v=np.asarray(v,float),f=f,uv=uv,w=w,cor=cs,livre=livre))
    def proxy(s,n,mat,cor='#ffffff',esconde=True,desl=0.):
        p=pacote(n); R=p['refs'].reshape(-1,3); w=p['weights'].reshape(-1,3); o=p['offsets'].reshape(-1,3); sc=np.ones(3); e=p['meta'].get('scale')
        if e:
            for i,x in enumerate(e):
                if x: sc[i]=abs(s.M[int(x[0]),i]-s.M[int(x[1]),i])/x[2]
        v=(s.M[R]*w[:,:,None]).sum(1)+o*sc
        W=np.clip((s.W[R]*w[:,:,None]).sum(1),0,None); W/=np.maximum(W.sum(1),1e-6)[:,None]; V=bl(v)
        if desl: c=V.mean(0); V=c+(V-c)*(1+desl)
        f=[];uv=[];k=0; U=p['uvs'].reshape(-1,2)
        for q in map(int,p['faceSizes']): a=[int(x) for x in p['faceVerts'][k:k+q]]; t=[U[int(x)] for x in p['faceUVs'][k:k+q]]; k+=q; (f.append(a),uv.append(t)) if len(set(a))==len(a) else None
        s.parte(mat,V,f,uv,W,cor)
        if esconde and 'deleteVerts' in p and len(p['deleteVerts']):
            m=np.zeros(19158,bool); m[p['deleteVerts']]=True; s.cobre|=np.array([m[q].all() for q in base()[2]])
        return V
    def casca(s,mat,cor,esp,braco=None,perna=None,tronco=None,alisa=0,dobra=.0,grupo='helper-tights',tudo=False,boca=0.,uvk=1.0,bainha=True,cobre=True,fz=None,infla=0.,frente_aberta=0.,mao=False,pescoco=0.0,wmax=None,semente=0):
        """roupa: casca afastada `esp` metros da pele. braco/perna=(t0,t1); tronco=(z0,z1)."""
        Vb,T,F,FT,G=base(); cl=s.classe; J=s.J; fs=[]
        if grupo=='body': pass
        for i,f in enumerate(F):
            if G[i]!=grupo: continue
            c=np.bincount(cl[f],minlength=8).argmax()
            if tudo: fs.append((f,0)); continue
            if (c==0 and tronco) or (c in(1,2) and braco) or (c in(3,4) and perna) or (c==5 and (mao or (braco and grupo!='body' and braco[1]>1.9))) or (c==6 and perna and perna[1]>1.95) or (c==7 and tronco and pescoco): fs.append((f,c))
        if not fs: return
        bm=bmesh.new(); dl=bm.verts.layers.deform.new(); cx=bm.faces.layers.int.new('c'); mp={}
        for f,c in fs:
            vs=[]
            for i in f:
                if i not in mp:
                    mp[i]=v=bm.verts.new(s.V[i])
                    for j in np.nonzero(s.W[i]>.004)[0]: v[dl][int(j)]=float(s.W[i,j])
                vs.append(mp[i])
            try: q=bm.faces.new(vs); q[cx]=int(c)
            except ValueError: pass
        def corta(cls,p,n):   # tira o que está do lado de n
            g=[x for x in bm.faces if x[cx] in cls]; es={e for x in g for e in x.edges}; vs={v for x in g for v in x.verts}
            if g: bmesh.ops.bisect_plane(bm,geom=list(vs)+list(es)+g,plane_co=Vector(p),plane_no=Vector(n),clear_outer=True,dist=1e-4)
        for k,c,r in(('braco_d',(1,5),braco),('braco_e',(2,5),braco),('perna_d',(3,6),perna),('perna_e',(4,6),perna)):
            if not r: continue
            sx=-1 if k[-1]=='d' else 1
            for t,sg in((r[0],-1),(r[1],1)):
                if t is None: continue
                p,n=s.ponto(k,t); g=[x for x in bm.faces if x[cx] in c and x.calc_center_median().x*sx>0]
                if g: bmesh.ops.bisect_plane(bm,geom=list({v for x in g for v in x.verts})+list({e for x in g for e in x.edges})+g,plane_co=Vector(p),plane_no=Vector(n*sg),clear_outer=True,dist=1e-4)
        if tronco:
            z0,z1=tronco; cc=(0,3,4) if perna is None or perna[0] is None else (0,)
            if z0 is not None: corta((0,) if perna else (0,3,4),(0,0,z0),(0,0,-1))
            if z1 is not None: corta((0,7),(0,0,z1),(0,0,1))
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
        bd=[v for v in bm.verts if v.is_boundary]; viz={v:[e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in bd}   # borda sem serrilhado
        for _ in range(0 if tudo else 10):
            nv={v:v.co*.4+sum((x.co for x in viz[v]),Vector())*(.6/len(viz[v])) for v in bd if len(viz[v])==2}
            for v,c in nv.items(): v.co=c
        ori=[(v,v.co.copy()) for v in bm.verts]
        for _ in range(alisa): bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        if alisa:   # alisar não pode afundar a roupa na pele
            bm.normal_update()
            for v,o in ori:
                k=(o-v.co).dot(v.normal)
                if k>0: v.co+=v.normal*k
            for _ in range(alisa//5): bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=.4,use_axis_x=True,use_axis_y=True,use_axis_z=True)
        bm.normal_update(); from mathutils import noise; cx_v=bm.verts.layers.float.new('t')
        if boca:
            for v in bm.verts:
                cs={x[cx] for x in v.link_faces}
                for k,c in(('braco_d',1),('braco_e',2)):
                    if c in cs or 5 in cs: v[cx_v]=float(s.ao_longo(k if v.co.x*(-1 if c==1 else 1)>0 else ('braco_e' if c==1 else 'braco_d'),np.array([v.co[:]]))[0])
        for v,n in [(v,v.normal.copy()) for v in bm.verts]:
            q=v.co*9+Vector((semente,0,0)); e=esp*(1+infla*max(0,noise.noise(v.co*4+Vector((semente,3,1)))))
            ap=1. if not cobre and not tudo or getattr(s,'cintura',None) is None else max(.12,min(1,(abs(v.co.z-s.cintura)-.03)/.12)); e=esp+(e-esp)*ap
            if boca and v[cx_v]>1: e+=boca*(v[cx_v]-1)**2
            if dobra: e+=dobra*ap*(noise.noise(Vector((q.x*1.4,q.y*1.4,q.z*.55)))+.5*noise.noise(q*2.3))
            v.co+=n*max(e,.0022)
        if bainha:   # dobra a borda para dentro (o pano tem espessura)
            bd=[e for e in bm.edges if e.is_boundary]; r=bmesh.ops.extrude_edge_only(bm,edges=bd); nv=[x for x in r['geom'] if isinstance(x,bmesh.types.BMVert)]; bm.normal_update()
            for v in nv:
                viz=[e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in nv]
                if viz: v.co=viz[0].co-viz[0].normal*min(esp*.9,.012)
        bm.verts.index_update(); bm.normal_update(); vs=list(bm.verts); V=np.array([v.co[:] for v in vs]); W=np.zeros((len(vs),len(s.B)),np.float32)
        for i,v in enumerate(vs):
            for j,x in v[dl].items(): W[i,j]=x
        W/=np.maximum(W.sum(1),1e-6)[:,None]; f=[[v.index for v in x.verts] for x in bm.faces]; cs=[x[cx] for x in bm.faces]; bm.free()
        s.parte(mat,V,f,[s.uv_(V[q],c,uvk) for q,c in zip(f,cs)],W,cor)
        if cobre:   # some com a pele que ficou escondida
            m=5e-3; ok=np.zeros(19158,bool); zc=s.V[:,2]
            if tronco: ok|=(cl==0)&(zc>(tronco[0] if tronco[0] is not None else -1)+.02)&(zc<(tronco[1] or 9)-.03)
            if braco: ok|=((cl==1)|(cl==2))&(s.t>(braco[0] or -9)+.06)&(s.t<(braco[1] if braco[1] is not None else 9)-.07)
            if perna: ok|=((cl==3)|(cl==4))&(s.t>(perna[0] if perna[0] is not None else -9)+.05)&(s.t<(perna[1] if perna[1] is not None else 9)-.05)
            if mao: ok|=cl==5
            s.cobre|=np.array([g=='body' and ok[q].all() for q,g in zip(F,G)])
    def uv_(s,P,c,k):
        if c in(1,2,5): L='d' if P[:,0].mean()<0 else 'e'; a,b=s.eixo['braco_'+L][0],s.eixo['braco_'+L][2]; r=.05
        elif c in(3,4,6): L='d' if P[:,0].mean()<0 else 'e'; a,b=s.eixo['perna_'+L][0],s.eixo['perna_'+L][2]; r=.075
        else: a,b=np.array([0,.0,2.]),np.array([0,.0,0.]); r=.15
        d=(b-a)/np.linalg.norm(b-a); x=np.cross(d,[0,1,0]); x/=np.linalg.norm(x); y=np.cross(d,x); q=P-a; v=q@d; an=np.arctan2(q@x,q@y); an=np.where(an-an[0]>math.pi,an-2*math.pi,np.where(an-an[0]<-math.pi,an+2*math.pi,an)); return [(float(A*r*k*1.0),float(-B*k)) for A,B in zip(an,v)]
    def pele(s,nome,cor):
        Vb,T,F,FT,G=base(); f=[];uv=[]; us={}
        for i,(q,t) in enumerate(zip(F,FT)):
            if G[i]=='body' and not s.cobre[i]: f.append(q); uv.append([T[x] for x in t])
        ids=sorted({x for q in f for x in q}); m={x:i for i,x in enumerate(ids)}; s.partes.insert(0,dict(mat='pele-'+nome,v=s.V[ids],f=[[m[x] for x in q] for q in f],uv=uv,w=s.W[ids],cor=np.tile(np.array(lin(C(cor))[:3]),(len(ids),1)),livre=False))
    # ---- pose: braços caídos ao lado do corpo e dedos fechados (o jogo anima a partir daqui)
    def posar(s,abre=9.,dedos=52.,fechada=(True,True)):
        J=s.J; d,B,ix,W=rig(); R={}
        for L,sx in(('.L',1),('.R',-1)):
            a,b,c=J['upperarm01'+L],J['lowerarm01'+L],J['wrist'+L]; g=math.radians(abre)
            q1=Vector(b-a).rotation_difference(Vector((sx*math.sin(g),.02,-math.cos(g)))); m1=q1.to_matrix(); R['shoulder01'+L]=Quaternion().slerp(q1,.12).to_matrix(); rest=(R['shoulder01'+L].inverted()@m1); R['upperarm01'+L]=rest
            d2=m1@Vector(c-b); q2=d2.rotation_difference(Vector((sx*math.sin(g*.5),-.13,-1))); R['lowerarm01'+L]=m1.inverted()@q2.to_matrix()@m1
            acc=q2.to_matrix()@m1
            h,jo,pe=J['upperleg01'+L],J['lowerleg01'+L],J['foot'+L]; qp=Vector(pe-h).rotation_difference(Vector((sx*.035,(pe-h)[1]*.5,(pe-h)[2]))); R['upperleg01'+L]=qp.to_matrix(); R['foot'+L]=qp.inverted().to_matrix()
            if d['bones'].get('finger2-1'+L):
                k1=acc@Vector(J['finger5-1'+L]-J['finger2-1'+L]); eixo=k1.normalized(); eixo=eixo if eixo.cross(acc@Vector(J['finger3-3'+L]-J['finger3-1'+L])).dot(Vector((-sx,0,0)))>0 else -eixo   # os nós dos dedos: do indicador ao mínimo
                fe=dedos if fechada[0 if L=='.R' else 1] else 16.
                for n in range(2,6):
                    for j in(1,2,3): ang=fe*(1.0 if j<3 else .7)*(1+.06*(n-2)); R[f'finger{n}-{j}'+L]=('ac',eixo,math.radians(ang))
                R['finger1-2'+L]=('ac',eixo,math.radians(fe*.35)); R['finger1-3'+L]=('ac',eixo,math.radians(fe*.5))
        X={}
        for b in B:
            p=d['bones'][b]['parent']; h=Vector(J[b]); m=R.get(b); P=X[p] if p else Matrix.Identity(4)
            if m is None: X[b]=P; continue
            if isinstance(m,tuple):
                e=P.to_3x3().inverted()@m[1] if False else m[1]; acc=P.to_3x3(); m=(acc.inverted()@Matrix.Rotation(m[2],3,e)@acc)
            X[b]=P@Matrix.Translation(h)@m.to_4x4()@Matrix.Translation(-h)
        s.X=np.array([[list(r) for r in X[b]] for b in B]); s.JP={b:np.array(X[b]@Vector(J[b])) for b in B}
        for p in s.partes:
            if isinstance(p['w'],str) or p['livre']: continue
            h=np.c_[p['v'],np.ones(len(p['v']))]; M=np.einsum('ij,jkl->ikl',p['w'],s.X); p['v']=np.einsum('ikl,il->ik',M,h)[:,:3]
        return s
    def juntas(s):   # onde fica cada osso do jogo, depois da pose
        P=s.JP; c=lambda b: P[b]; j={'raiz':(0,0,0),'quadril':(P['upperleg01.L']+P['upperleg01.R'])/2*np.array([0,1,1]),'tronco':c('spine04'),'peito':c('spine02'),'pescoco':c('neck01'),'cabeca':c('head'),'mandibula':c('jaw')}
        for l,L in(('d','.R'),('e','.L')):
            m=np.mean([P[f'finger{n}-1'+L]*.62+P[f'finger{n}-3'+L]*.38 for n in(2,3,4,5)],0); j.update({'ombro_'+l:c('clavicle'+L),'dedos_'+l:c('toe2-1'+L),'braco_'+l:c('upperarm01'+L),'mao_'+l:c('lowerarm01'+L),'punho_'+l:c('wrist'+L),'arma_'+l:m,'perna_'+l:c('upperleg01'+L),'pe_'+l:c('lowerleg01'+L),'tornozelo_'+l:c('foot'+L)})
            sx=-1 if l=='d' else 1; o=c('spine01'); j['asa_'+l]=o+np.array([sx*.07,.11,0]); j['ponta_'+l]=o+np.array([sx*.8,.2,.25])
        o=c('spine01'); j['capa']=o+np.array([0,.1,.06]); j['capa2']=j['capa']+np.array([0,.05,-.40]); j['capa3']=j['capa2']+np.array([0,.04,-.40]); j['aba_f']=j['quadril']+np.array([0,-.12,.03]); j['aba_t']=j['quadril']+np.array([0,.13,.03]); j['cauda']=j['quadril']+np.array([0,.1,.02]); j['cauda2']=j['cauda']+np.array([0,.42,-.2]); return {k:tuple(float(x) for x in v) for k,v in j.items()}
    def objeto(s,nome='M',escala=1.0):
        j=s.juntas(); s.zmax=0
        def pesos(p):
            n=len(p['v']); w=np.zeros((n,len(NM)),np.float32)
            if isinstance(p['w'],str): w[:,NM.index(p['w'])]=1; return w
            return p['w'] if p['w'].shape[1]==len(NM) and p['livre'] else p['w']@s.meu
        VV,j2=estilizar(np.concatenate([p['v'] for p in s.partes]),np.concatenate([pesos(p) for p in s.partes]),j); k=0
        for p in s.partes: p['w2']=pesos(p); n=len(p['v']); p['v']=VV[k:k+n]; k+=n; p['cor']=pintar(p['v'],p['f'],p['cor'],.35 if p['mat'][:4] in('pele','olho','sobr','cili','dent') else .55 if p.get('fixo') else 1.)
        j=j2; ad=bpy.data.armatures.new('R'); ob=bpy.data.objects.new('R',ad); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; bpy.ops.object.mode_set(mode='EDIT'); eb={}
        for n,p in OSSOS: b=ad.edit_bones.new(n); b.head=[x*escala for x in j[n]]; b.tail=(b.head[0],b.head[1],b.head[2]+.1); b.roll=0; b.parent=eb[p] if p else None; eb[n]=b
        bpy.ops.object.mode_set(mode='OBJECT'); mats=[]; V=[];F=[];U=[];MI=[];CO=[];WW=[]; k=0
        for p in s.partes:
            if p['mat'] not in mats: mats.append(p['mat'])
            mi=mats.index(p['mat']); V.append(p['v']); F+=[[i+k for i in q] for q in p['f']]; U+=[t for q in p['uv'] for t in q]; MI+=[mi]*len(p['f']); CO.append(p['cor']); n=len(p['v'])
            WW.append(p['w2']); k+=n
        V=np.concatenate(V)*escala; W=np.concatenate(WW); CO=np.concatenate(CO); me=bpy.data.meshes.new(nome); me.from_pydata(V.tolist(),[],F); 
        for m in mats: q=bpy.data.materials.get(m) or bpy.data.materials.new(m); me.materials.append(q)
        me.polygons.foreach_set('material_index',MI); me.polygons.foreach_set('use_smooth',[True]*len(F)); uv=me.uv_layers.new(name='UV'); uv.data.foreach_set('uv',np.array(U,np.float32).ravel()); cl=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); cl.data.foreach_set('color',np.c_[CO,np.ones(len(CO))].astype(np.float32).ravel()); me.validate(); o=bpy.data.objects.new(nome,me); bpy.context.scene.collection.objects.link(o); o.parent=ob
        o4=np.argsort(-W,1)[:,:4]; g=[o.vertex_groups.new(name=n) for n in NM]
        for i in range(len(W)):
            t=W[i,o4[i]]; t=t/t.sum()
            for a,x in zip(o4[i],t):
                if x>.01: g[a].add([i],float(x),'REPLACE')
        a_=len(me.polygons); bpy.context.view_layer.objects.active=o; o.select_set(True); L0=set();L1=set();L2=set(); k=0   # menos polígonos: roupa e corpo bem menos, cabeça só um pouco, olhos e barba não mexe
        for p in s.partes:
            n=len(p['v']); hd=p['w2'][:,[NM.index('cabeca'),NM.index('mandibula')]].sum(1)
            if p.get('fixo') is True and n>=60: L2.update(range(k,k+n))
            if not(p['mat'][:4] in('olho','sobr','cili','dent','barb') or n<150 or p.get('fixo')):
                for i in range(n): (L0 if hd[i]<.3 else L1).add(k+i)
            k+=n
        gs=[]
        for nm,L in(('_a',L0),('_b',L1),('_c',L2)): gr=o.vertex_groups.new(name=nm); gr.add(list(L),1.0,'REPLACE'); gs.append(gr.index)
        for nm,gi,corta in(('_a',gs[0],.80),('_b',gs[1],.62),('_c',gs[2],s.enxuga)):
            li={v.index for v in o.data.vertices for x in v.groups if x.group==gi and x.weight>.5}; tt=[len(q.vertices)-2 for q in o.data.polygons]; so=sum(t for t,q in zip(tt,o.data.polygons) if all(v in li for v in q.vertices))
            if so: dc=o.modifiers.new('D','DECIMATE'); dc.ratio=1-corta*so/sum(tt); dc.vertex_group=nm; bpy.ops.object.modifier_apply(modifier='D')
        for nm in('_a','_b','_c'): o.vertex_groups.remove(o.vertex_groups[nm])
        s.tris=(a_,sum(len(q.vertices)-2 for q in o.data.polygons))
        md=o.modifiers.new('A','ARMATURE'); md.object=ob; s.alto=float(V[:,2].max()); return ob,o
