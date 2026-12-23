# MOVIMENTO DE GENTE: pega o movimento gravado (Universal Animation Library 1 e 2, do Quaternius, CC0 — docs/CREDITOS) e passa para os nossos ossos.
# Só o movimento é aproveitado (ângulo de cada osso no tempo); corpo, roupa e arma são os do jogo.   UAL=pasta com UAL1_Standard.glb e UAL2_Standard.glb
import json,struct,os,math,numpy as np
D=os.environ.get('UAL','/home/user/ferramentas/ual')
B=np.array([[1,0,0],[0,0,-1],[0,1,0]],float)   # glTF (Y para cima, olha +Z) → Blender (Z para cima, olha −Y)
def qm(q):
    x,y,z,w=np.moveaxis(np.asarray(q,float),-1,0); return np.stack([np.stack([1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],-1),np.stack([2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],-1),np.stack([2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)],-1)],-2)
def arco(a,b):   # menor giro que leva a em b
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b
    if c<-.9999: return np.diag([-1.,1,-1])
    K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def eixo(ax,g):   # giro em graus
    a=np.asarray(ax,float); a=a/np.linalg.norm(a); r=math.radians(g); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+math.sin(r)*K+(1-math.cos(r))*K@K
def euler(g): return eixo((0,0,1),g[2])@eixo((0,1,0),g[1])@eixo((1,0,0),g[0])
class Fonte:
    def __init__(s,f):
        d=open(f'{D}/{f}','rb').read(); n=struct.unpack('<I',d[12:16])[0]; s.g=j=json.loads(d[20:20+n]); s.b=d[28+n:]; s.no=j['nodes']; s.pai={c:i for i,x in enumerate(s.no) for c in x.get('children',[])}; s.id={x['name']:i for i,x in enumerate(s.no)}; s.an={a['name']:a for a in j['animations']}; s.ord=[]
        def anda(i): s.ord.append(i); [anda(c) for c in s.no[i].get('children',[])]
        [anda(i) for i in range(len(s.no)) if i not in s.pai]
        s.R0,s.P0=s.global_({},None)
    def ac(s,i):
        a=s.g['accessors'][i]; v=s.g['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]; assert a['componentType']==5126; return np.frombuffer(s.b,np.float32,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
    def dur(s,n): return max(float(s.ac(x['input'])[-1,0]) for x in s.an[n]['samplers'])
    def global_(s,rot,pos):
        G={};P={}
        for i in s.ord:
            x=s.no[i]; r=qm(rot.get(i,x.get('rotation',[0,0,0,1]))); p=np.array((pos or {}).get(i,x.get('translation',[0,0,0])),float); a=s.pai.get(i)
            if a is None: G[i],P[i]=r,p
            else: G[i],P[i]=G[a]@r,P[a]+G[a]@p
        return {s.no[i]['name']:B@G[i]@B.T for i in G},{s.no[i]['name']:B@P[i] for i in P}
    def ver(s,nome,T):   # poses nos tempos T → lista de (giro, posição) de cada osso no mundo
        rot={};pos={}; a=s.an[nome]
        for c in a['channels']:
            sm=a['samplers'][c['sampler']]; t=s.ac(sm['input'])[:,0]; v=s.ac(sm['output']).astype(float); q=c['target']['path']
            if q=='scale': continue
            i=np.clip(np.searchsorted(t,T,'right')-1,0,max(0,len(t)-2)); k=np.clip((T-t[i])/np.maximum(t[np.minimum(i+1,len(t)-1)]-t[i],1e-6),0,1)[:,None]; A=v[i]; C=v[np.minimum(i+1,len(t)-1)]
            if q=='rotation': C=np.where((A*C).sum(1,keepdims=True)<0,-C,C); r=A*(1-k)+C*k; r/=np.linalg.norm(r,axis=1,keepdims=True); rot[c['target']['node']]=r
            else: pos[c['target']['node']]=A*(1-k)+C*k
        return [s.global_({i:r[n] for i,r in rot.items()},{i:p[n] for i,p in pos.items()}) for n in range(len(T))]
_f={}
def fonte(n):
    for f in('UAL1_Standard.glb','UAL2_Standard.glb'):
        if f not in _f: _f[f]=Fonte(f)
        if n in _f[f].an: return _f[f]
    raise KeyError(n)
# osso nosso → (osso da fonte, fim do osso na fonte, fim do osso nosso)
MAPA={'quadril':('pelvis',),'tronco':('spine_02',),'peito':('spine_03',),'pescoco':('neck_01',),'cabeca':('Head',)}
for l,L in(('d','r'),('e','l')): MAPA.update({'ombro_'+l:('clavicle_'+L,),'braco_'+l:('upperarm_'+L,'lowerarm_'+L,'mao_'+l),'mao_'+l:('lowerarm_'+L,'hand_'+L,'punho_'+l),'punho_'+l:('hand_'+L,),'perna_'+l:('thigh_'+L,'calf_'+L,'pe_'+l),'pe_'+l:('calf_'+L,'foot_'+L,'tornozelo_'+l),'tornozelo_'+l:('foot_'+L,),'dedos_'+l:('ball_'+L,)})
def cadeia(ossos): return {n:p for n,p,_ in ossos},{n:np.array(c,float) for n,_,c in ossos}
def fk(G,pai,J,ordem,at=np.zeros(3)):   # onde fica cada junta, com os giros do mundo G
    P={}
    for n in ordem: p=pai[n]; P[n]=J[n]+at if p is None else P[p]+G[p]@(J[n]-J[p])
    return P
def passar(ossos,nome,t0=0.,t1=None,fps=30,laco=False,fase=0.,dur=None,chao=True,extra=None,gira=0.):
    """→ (duração, [ {osso: matriz local 3×3, '@': deslocamento} ])   extra(k,G) mexe nos giros do mundo antes de fechar a pose (k = 0..1)"""
    F=fonte(nome); D0=F.dur(nome); t1=D0 if t1 is None else min(t1,D0); L=t1-t0; dur=dur or L; n=max(2,round(dur*fps)+1); k=np.linspace(0,1,n); T=t0+((k+fase)%1.0 if laco else k)*L
    if laco: T=np.where(np.arange(n)==n-1,T[0],T)
    pai,J=cadeia(ossos); ordem=[o[0] for o in ossos]; po=F.ver(nome,T); A={}; vira=eixo((0,0,1),gira)
    for o,m in MAPA.items():
        if len(m)>1: A[o]=arco(J[m[2]]-J[o],F.P0[m[1]]-F.P0[m[0]])
        else: A[o]=np.eye(3)
    for l in 'de': A['punho_'+l]=A['mao_'+l]
    esc=(J['quadril'][2]-J['tornozelo_e'][2])/(F.P0['pelvis'][2]-F.P0['foot_l'][2]); R=[]
    for i,(Gs,Ps) in enumerate(po):
        G={'raiz':np.eye(3)}
        for o in ordem[1:]: G[o]=vira@Gs[MAPA[o][0]]@F.R0[MAPA[o][0]].T@A[o] if o in MAPA else G[pai[o]]
        if extra: extra(k[i],G,pai,ordem)
        at=vira@(Ps['pelvis']-F.P0['pelvis'])*esc
        if chao:
            P=fk(G,pai,J,ordem); pes=lambda P,G,a,b,h: min(min((P[a+l]+G[a+l]@v)[2],(P[b+l]+G[b+l]@w)[2]) for l in h for v,w in((np.array([0,.05,-J['tornozelo_e'][2]]),np.array([0,-.075,-J['dedos_e'][2]])),))
            meu=pes(P,G,'tornozelo_','dedos_','de'); seu=min(min(Ps['foot_'+L][2]-F.P0['foot_'+L][2],Ps['ball_'+L][2]-F.P0['ball_'+L][2]) for L in 'lr'); at=np.array([at[0],at[1],max(0,seu)*esc-meu])
        d={'@':at}
        for o in ordem[1:]: d[o]=G[pai[o]].T@G[o]
        R.append(d)
    return dur,R
def passada(nome):   # velocidade natural (m/s, no nosso tamanho) e o momento em que o pé esquerdo está mais à frente
    F=fonte(nome); L=F.dur(nome); n=120; T=np.arange(n)/n*L; po=F.ver(nome,T); y=np.array([p['foot_l'][1]-p['pelvis'][1] for _,p in po]); z=np.array([p['ball_l'][2] for _,p in po]); v=np.gradient(y,L/n); ap=z<z.min()+.02; return float(np.median(v[ap])),float(np.argmin(y)/n)
if __name__=='__main__':
    for n in('Walk_Loop','Walk_Formal_Loop','Jog_Fwd_Loop','Sprint_Loop','Crouch_Fwd_Loop','Zombie_Walk_Fwd_Loop','Walk_Carry_Loop'): print(n,fonte(n).dur(n),passada(n))
    F=fonte('Walk_Loop'); print({k:np.round(v,2).tolist() for k,v in F.P0.items() if 'leaf' not in k and k[:3] not in('ind','mid','rin','pin','thu')})
