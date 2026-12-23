# ARMADURAS TRABALHADAS (placa, couro e pano) para os heróis e a gente armada: peças duras em camadas, com friso, rebites, gola, ombreira grande, saiote,
# tabardo solto, capa com barra e pele. Tudo é medido no corpo da própria pessoa (real.py) e pintado à mão no vértice (quina clara, vão escuro).
import math,random,re,numpy as np
from mathutils import Vector,noise
from real import NM,lin,C,mix,esc,base
pi=math.pi
def cl(c,k=1.): return np.clip(np.array(lin(C(c))[:3])*k,0,1)
def ss(a,b,x): t=max(0.,min(1.,(x-a)/(b-a) if b!=a else float(x>a))); return t*t*(3-2*t)
def lp(a,b,t): return a+(b-a)*t
class Corpo:   # medidas do corpo já na pose do jogo
    def __init__(s,g):
        s.g=g; s.j={k:np.array(v,float) for k,v in g.juntas().items()}; J=g.J; s.zq=J['upperleg01.L'][2]; s.zc=J['spine04'][2]; s.zp=J['neck01'][2]; s.zo=J['upperarm01.L'][2]; V=np.einsum('ikl,il->ik',np.einsum('ij,jkl->ikl',g.W,g.X),np.c_[g.V,np.ones(len(g.V))])[:,:3]; so=np.zeros(len(V),bool); so[sorted({i for f,k in zip(base()[2],base()[4]) if k=='body' for i in f})]=True; s.V=V; s.so=so; m=(g.classe==0)&so; P=V[m]; s.Z=np.linspace(s.zq-.06,s.zp+.02,26); W=[];Fy=[];By=[]
        for z in s.Z:
            q=P[np.abs(P[:,2]-z)<.022]; q=q if len(q)>3 else P[np.abs(P[:,2]-z)<.06]; W.append(np.abs(q[:,0]).max()); c=q[np.abs(q[:,0])<.09]; c=c if len(c) else q; Fy.append(c[:,1].min()); By.append(c[:,1].max())
        za=s.zo-.075; ia=int(np.argmin(np.abs(s.Z-za))); W=np.array(W); W=np.minimum(W,W[ia]*1.02)
        for i,z in enumerate(s.Z):
            if z>za: W[i]=lp(W[ia],.115,ss(za,s.zp,z))
        f=np.array([.25,.5,.25]); E={}
        for l,L in(('d','.R'),('e','.L')): E['braco_'+l]=[g.JP[b+L] for b in('upperarm01','lowerarm01','wrist')]; E['perna_'+l]=[g.JP[b+L] for b in('upperleg01','lowerleg01','foot')]
        al=lambda a:np.convolve(np.r_[a[0],a,a[-1]],f,'valid'); s.W=al(al(W)); s.F=al(al(np.array(Fy))); s.B=al(al(np.array(By))); s.R={}
        for l,c1,c2 in(('d',1,3),('e',2,4)):
            for k,c in(('braco_',c1),('perna_',c2)):
                m=(g.classe==c)&so; t=g.t[m]; Q=V[m]; r=[]
                for x in np.linspace(0,2,21):
                    q=Q[np.abs(t-x)<.09]; ax=E[k+l]; p=ax[0]+(ax[1]-ax[0])*x if x<=1 else ax[1]+(ax[2]-ax[1])*(x-1); d=(ax[1]-ax[0]) if x<=1 else (ax[2]-ax[1]); d=d/np.linalg.norm(d); w=q-p; w=w-np.outer(w@d,d); r.append(np.percentile(np.linalg.norm(w,axis=1),88) if len(q) else .05)
                s.R[k+l]=np.convolve(np.r_[r[0],r,r[-1]],f,'valid')
    def tr(s,a,z,off):   # ponto no tronco: a = ângulo (−90° = frente), z = altura, off = distância da pele
        w=np.interp(z,s.Z,s.W)+off; f=np.interp(z,s.Z,s.F)-off; b=np.interp(z,s.Z,s.B)+off; c,q=math.cos(a),math.sin(a); e=.84; x=w*math.copysign(abs(c)**e,c); y=(f+b)/2+((b-f)/2)*math.copysign(abs(q)**e,q); return np.array([x,y,z])
    def raio(s,m,t): return float(np.interp(t,np.linspace(0,2,21),s.R[m]))
    def limbo(s,m,t):   # centro e eixo do braço/perna na pose
        l=m[-1]; a=['braco_','mao_','punho_'] if m[0]=='b' else ['perna_','pe_','tornozelo_']; p=[s.j[x+l] for x in a]; i=0 if t<=1 else 1; d=p[i+1]-p[i]; return p[i]+d*(t-i),d/np.linalg.norm(d)
def pesos(w,n):
    if isinstance(w,str): a=np.zeros((n,len(NM)),np.float32); a[:,NM.index(w)]=1; return a
    return w
class Ferreiro:
    def __init__(s,g,pal):
        s.g=g; s.c=Corpo(g); s.p=pal; s.r=random.Random(len(pal))
    def por(s,V,F,U,mat,cor,w):
        V=np.asarray(V,float)
        if callable(w):
            W=np.zeros((len(V),len(NM)),np.float32)
            for i,v in enumerate(V):
                for k,x in w(v).items(): W[i,NM.index(k)]+=x
            W/=np.maximum(W.sum(1),1e-6)[:,None]
        else: W=pesos(w,len(V))
        s.g.parte(mat,V,F,U,W,np.asarray(cor,float) if not isinstance(cor,str) else cor,True); s.g.partes[-1]['fixo']=True
    def folha(s,S,nu,nv,mat,c,w,sinal=1,esp=.012,friso=.012,cf=None,mf='ouro',alto=.007,uv=(.3,.3),luz=(.78,1.18),verso=True,rebite=0,lados='lrtb'):
        """chapa curva com espessura: S(u,v)→ponto (v=0 embaixo, v=1 em cima). friso = largura do friso em volta; lados = onde o friso aparece (l r t b)."""
        e=1e-3
        def N(u,v):
            u=min(1-e,max(e,u)); v=min(1-e,max(e,v)); a=np.asarray(S(u+e,v))-np.asarray(S(u-e,v)); b=np.asarray(S(u,v+e))-np.asarray(S(u,v-e)); n=np.cross(a,b); return sinal*n/max(1e-9,np.linalg.norm(n))
        P=lambda u,v,h:np.asarray(S(u,v),float)+N(u,v)*h; Lu=sum(np.linalg.norm(np.asarray(S((i+1)/6,.5))-np.asarray(S(i/6,.5))) for i in range(6)); Lv=sum(np.linalg.norm(np.asarray(S(.5,(i+1)/6))-np.asarray(S(.5,i/6))) for i in range(6)); fu,fv=min(.3,friso/max(Lu,1e-4)),min(.3,friso/max(Lv,1e-4)); bu0=fu if 'l' in lados else 0; bu1=1-fu if 'r' in lados else 1; bv0=fv if 'b' in lados else 0; bv1=1-fv if 't' in lados else 1; cb=cl(c,.82 if mat in('seda','la') else 1.); cT=cl(cf or '#c79a3e')
        def malha(p,n1,n2,cor,m,inv=False):   # p(i,j)
            V=[p(i,j) for j in range(n2+1) for i in range(n1+1)]; K=[cor(i,j) for j in range(n2+1) for i in range(n1+1)]; a=n1+1; F=[];U=[]
            for j in range(n2):
                for i in range(n1):
                    q=[j*a+i,j*a+i+1,(j+1)*a+i+1,(j+1)*a+i]; q=q if (sinal>0)!=inv else q[::-1]; F.append(q); U.append([((k%a)/n1*uv[0],(k//a)/n2*uv[1]) for k in q])
            s.por(V,F,U,m,K,w)
        def campo(i,j):
            u,v=i/nu,j/nv; d=min(u if 'l' in lados else 1,1-u if 'r' in lados else 1,v if 'b' in lados else 1,1-v if 't' in lados else 1); return cb*(lp(luz[0],luz[1],v)*(1-.42*max(0,1-d/.10)))
        malha(lambda i,j:P(lp(bu0,bu1,i/nu),lp(bv0,bv1,j/nv),esp),nu,nv,campo,mat)
        if verso: malha(lambda i,j:P(i/nu,j/nv,-.001),nu,nv,lambda i,j:cb*.28,mat,True)
        def tira(A,B,n,hor):   # friso: sobe, plano e desce até a borda
            for (t0,h0,k0),(t1,h1,k1) in(((0,esp,.62),(.12,esp+alto,1.18)),((.12,esp+alto,1.22),(.80,esp+alto,1.0)),((.80,esp+alto,1.45),(1.,esp*.45,.85)),((1.,esp*.45,.6),(1.,-.001,.4))):
                V=[];K=[]
                for t,h,k in((t0,h0,k0),(t1,h1,k1)):
                    for i in range(n+1): x=i/n; a=A(x); b=B(x); q=(lp(a[0],b[0],t),lp(a[1],b[1],t)); V.append(P(*q,h)); K.append(cT*(k*lp(.86,1.14,q[1])))
                F=[[i,i+1,n+2+i,n+1+i] for i in range(n)]
                n0=np.cross(V[1]-V[0],V[n+1]-V[0]); ref=N(*A(.02)); 
                if t1==1. and h1<0: ref=P(*B(.5),0)-P(*A(.5),0)
                if n0@ref<0: F=[q[::-1] for q in F]
                s.por(V,F,[[((k%(n+1))/n*.4,(k//(n+1))*.02) for k in q] for q in F],mf,K,w)
        if 'b' in lados: tira(lambda x:(lp(bu0,bu1,x),bv0),lambda x:(x,0),nu,1)
        if 't' in lados: tira(lambda x:(lp(bu0,bu1,x),bv1),lambda x:(x,1),nu,1)
        if 'l' in lados: tira(lambda x:(bu0,lp(bv0,bv1,x)),lambda x:(0,x),nv,0)
        if 'r' in lados: tira(lambda x:(bu1,lp(bv0,bv1,x)),lambda x:(1,x),nv,0)
        if rebite:
            for i in range(rebite): u=(i+.5)/rebite; [s.gota(P(u,v,esp+alto*.6),N(u,v),friso*.42,mf,cT*1.25,w) for v in((bv0*.5,) if 'b' in lados else ())+((1-(1-bv1)*.5,) if 't' in lados and Lv>.08 else ())]
        return P
    def gota(s,p,n,r,mat,c,w,alt=.7,seg=7,an=3,lado=None):   # rebite, botão, pedra
        n=np.asarray(n,float); n/=np.linalg.norm(n); x=np.cross(n,[0,0,1.]) if abs(n[2])<.9 else np.cross(n,[0,1.,0]); x/=np.linalg.norm(x); y=np.cross(n,x); c=np.asarray(c) if isinstance(c,np.ndarray) else cl(c); rx,ry=(r,r) if lado is None else (r*lado[0],r*lado[1]); V=[];K=[];a=seg+1
        for j in range(an+1):
            f=j/an*pi/2
            for i in range(a): t=2*pi*i/seg; V.append(p+(x*math.cos(t)*rx+y*math.sin(t)*ry)*math.cos(f)+n*r*alt*math.sin(f)); K.append(c*(.7+.6*math.sin(f)))
        F=[[j*a+i,j*a+i+1,(j+1)*a+i+1,(j+1)*a+i] for j in range(an) for i in range(seg)]; s.por(V,F,[[(0,0)]*4]*len(F),mat,np.clip(K,0,1),w)
    def cordao(s,P_,r,mat,c,w,seg=7,curva=3):   # tubo que segue pontos (r pode ser lista)
        P_=[np.asarray(p,float) for p in P_]; R=r if isinstance(r,(list,tuple)) else [r]*len(P_); Q=[];RR=[]
        for i in range(len(P_)-1):
            a,b,d,e=P_[max(0,i-1)],P_[i],P_[i+1],P_[min(len(P_)-1,i+2)]
            for k in range(curva): t=k/curva; Q.append(.5*((2*b)+(d-a)*t+(2*a-5*b+4*d-e)*t*t+(3*b-a-3*d+e)*t**3)); RR.append(lp(R[i],R[i+1],t))
        Q.append(P_[-1]); RR.append(R[-1]); V=[];K=[];cc=c if isinstance(c,np.ndarray) else cl(c); up=np.array([.3,.2,1.]); a=seg+1
        for i,p in enumerate(Q):
            d=Q[min(i+1,len(Q)-1)]-Q[max(0,i-1)]; d/=max(1e-9,np.linalg.norm(d)); x=up-d*(up@d); x/=max(1e-6,np.linalg.norm(x)); up=x; y=np.cross(d,x)
            for k in range(a): t=2*pi*k/seg; o=x*math.cos(t)+y*math.sin(t); V.append(p+o*RR[i]); K.append(cc*(1+.28*o[2]))
        F=[[j*a+i,j*a+i+1,(j+1)*a+i+1,(j+1)*a+i] for j in range(len(Q)-1) for i in range(seg)]; s.por(V,F,[[((k%a)/seg*.05,k//a*.03) for k in q] for q in F],mat,np.clip(K,0,1),w)
    def tufos(s,pts,c,comp=.09,larg=.03,w='peito',cai=.6,mat='la'):   # pele/plumagem: mechas grossas em camadas
        c0,c1=cl(c,.55),cl(c,1.25); V=[];F=[];U=[];K=[]
        for p,n in pts:
            p=np.asarray(p,float); n=np.asarray(n,float); n/=np.linalg.norm(n); d=n*(1-cai)+np.array([0,0,-1.])*cai; d+=np.array([s.r.uniform(-.25,.25),s.r.uniform(-.25,.25),0]); d/=np.linalg.norm(d); x=np.cross(d,n); x/=max(1e-6,np.linalg.norm(x)); L=comp*s.r.uniform(.8,1.25); b=len(V); k=s.r.uniform(.88,1.12)
            for t,l,h in((0,.75,0),(.45,1.,.016),(1.,.0,.004)):
                m=p+d*L*t+n*(h+.004); V+=[m-x*larg*l,m+n*.012*(l>0),m+x*larg*l]; q=(c0*(1-t)+c1*t)*k; K+=[q*.8,q*1.12,q*.8]
            for a in(0,3):
                for i in(0,1): F.append([b+a+i,b+a+i+1,b+a+i+4,b+a+i+3]); U.append([(0,0),(.05,0),(.05,.05),(0,.05)])
            nf=np.cross(V[b+1]-V[b],V[b+4]-V[b])
            if nf@n<0: 
                for i in range(1,5): F[-i]=F[-i][::-1]
        s.por(V,F,U,mat,np.clip(K,0,1),w); s.g.partes[-1]['fixo']='mecha'
    # ------------------------------------------------ peças
    def w_tronco(s,v): z=v[2]; c=s.c; t=ss(c.zc-.02,c.zc+.17,z); q=1-ss(c.zc-.10,c.zc+.02,z); return {'quadril':q,'tronco':(1-q)*(1-t),'peito':(1-q)*t}
    def peitoral(s,M,T,off=.030,bico=.05,decote=.055,emblema='losango',gema=None,costas=True):
        c=s.c; zb=c.zc-.005; zt=c.zp-.03
        def S(u,v,f=1):
            a=-pi/2+(u-.5)*pi*1.04; q=abs(u-.5)*2; z0=zb-bico*(1-q)**1.6; z1=zt-decote*max(0,1-q/.42)**1.3-(c.zp-c.zo+.075)*ss(.62,1.,q); z=lp(z0,z1,v); h=(z-zb)/(zt-zb); o=off+.018*math.exp(-((h-.62)/.22)**2)*(1-q*.6)+.014*max(0,1-q*5)*(1-ss(.75,1,h)); return c.tr(a*1. if f>0 else -a,z,o)
        s.folha(lambda u,v:S(u,v),22,12,*M,s.w_tronco,friso=.016,cf=T[1],mf=T[0],uv=(.5,.4))
        if costas: s.folha(lambda u,v:c.tr(pi/2+(u-.5)*pi*1.04,lp(zb,zt-.02-(c.zp-c.zo+.075)*ss(.62,1.,abs(u-.5)*2),v),off),16,9,*M,s.w_tronco,friso=.016,cf=T[1],mf=T[0],uv=(.5,.4))
        for k in range(3): s.folha(lambda u,v,k=k:S(.5+(u-.5)*(.80-.06*k),.02+.125*k+.15*v-.05*(abs(u-.5)*2)**2)+np.array([0,-.010+.003*k,0]),18,3,*M,s.w_tronco,friso=.007,cf=T[1],mf=T[0],esp=.007,alto=.003,verso=False,lados='t')
        p=S(.5,.68); n=np.array([0,-1.,.12])
        if emblema=='losango': s.placa2([(0,.075),(.052,0),(0,-.075),(-.052,0)],p+n*.030,n,.010,*T,'peito'); s.placa2([(0,.045),(.030,0),(0,-.045),(-.030,0)],p+n*.040,n,.012,*(('luz',gema) if gema else ('seda',s.p['tecido'])),'peito')
        elif emblema=='sol': s.placa2([((.075 if i%2==0 else .040)*math.sin(pi*i/8),(.075 if i%2==0 else .040)*math.cos(pi*i/8)) for i in range(16)],p+n*.026,n,.010,*T,'peito'); s.gota(p+n*.036,n,.026,*(('luz',gema) if gema else ('seda',s.p['tecido'])),'peito',seg=10)
        elif emblema=='leao': s.placa2([(0,.08),(.06,.055),(.066,-.01),(.035,-.06),(0,-.085),(-.035,-.06),(-.066,-.01),(-.06,.055)],p+n*.026,n,.010,*T,'peito'); s.placa2([(0,.055),(.018,.02),(.045,.03),(.03,-.005),(.034,-.03),(0,-.058),(-.034,-.03),(-.03,-.005),(-.045,.03),(-.018,.02)],p+n*.036,n,.010,'seda',s.p['tecido'],'peito')
        [s.cordao([S(.5+sg*x,y)+np.array([0,-.016,0]) for x,y in((.02,.50),(.12,.56),(.22,.66),(.30,.80))],[.004,.0075,.0075,.003],*T,s.w_tronco) for sg in(-1,1)]
        return S
    def placa2(s,P,o,n,esp,mat,c,w):   # contorno plano (x,z) voltado para n, com quina chanfrada
        n=np.asarray(n,float); n/=np.linalg.norm(n); x=np.cross([0,0,1.],n); x/=np.linalg.norm(x); x=-x if x[0]<0 else x; y=np.cross(n,x); y=-y if y[2]<0 else y; cc=cl(c); m=len(P); 
        an=lambda k,h,f:([o+x*a*k+y*b*k+n*h for a,b in P],[cc*f*(1+.25*(b>0)) for a,b in P])
        for (k0,h0,f0),(k1,h1,f1) in(((1.,-esp*.8,.5),(1.,esp*.35,.8)),((1.,esp*.35,1.3),(.80,esp,1.05))):
            A,ka=an(k0,h0,f0); B,kb=an(k1,h1,f1); F=[[i,(i+1)%m,m+(i+1)%m,m+i] for i in range(m)]; V=A+B; q=F[0]; nn=np.cross(V[q[1]]-V[q[0]],V[q[3]]-V[q[0]]); fora=(V[0]+V[1])/2-o
            if nn@(fora+n*.01)<0: F=[f[::-1] for f in F]
            s.por(V,F,[[(0,0),(.05,0),(.05,.02),(0,.02)]]*m,mat,np.clip(ka+kb,0,1),w)
        A,ka=an(.80,esp,.98); V=[o+n*esp*1.15]+A; F=[[0,1+i,1+(i+1)%m] for i in range(m)]; nn=np.cross(V[1]-V[0],V[2]-V[0]); F=[f[::-1] for f in F] if nn@n<0 else F; s.por(V,F,[[(0,0),(.05,0),(.05,.05)]]*m,mat,np.clip([cc*1.1]+ka,0,1),w)
    def gola(s,M,T,h=.075,abre=.05,r=.088):   # gola de metal em volta do pescoço
        n=s.c.j['pescoco']; z=s.c.zp-.055; w=lambda v:{'peito':1.}
        s.folha(lambda u,v:np.array([(r+abre*(1-v)**1.6+.012*v)*math.cos(2*pi*u)*1.08,n[1]+.004+(r+abre*(1-v)**1.6+.012*v)*math.sin(2*pi*u),z+h*v-.022*(1-math.sin(2*pi*u))*.5*v]),30,5,*M,w,friso=.011,cf=T[1],mf=T[0],lados='tb',uv=(.5,.1))
    def ombreira(s,M,T,e=1.,lames=2,sobe=.0,crista=False,espinho=0,gema=None,rebite=6,lados='de',mlam=None):
        for l in lados:
            sx=-1 if l=='d' else 1; o=s.c.j['braco_'+l]+np.array([sx*.012,.004,.012]); R=.122*e; w=lambda v,l=l:{'ombro_'+l:.45,'braco_'+l:.55}; wb=lambda v,l=l:{'ombro_'+l:.15,'braco_'+l:.85}
            def D(u,v,k=0,sx=sx,o=o):   # cúpula: v=1 perto do pescoço, v=0 na beirada de fora
                f=(u-.5)*pi*1.18; th=lp(1.72,.06,v); q=1+.20*(1-v)**5+.10*sobe*(1-v)**3; r=R*q; p=np.array([sx*math.cos(f)*math.sin(th)*r*1.10,math.sin(f)*math.sin(th)*r*1.12,math.cos(th)*r*.92+.055*sobe*(1-v)**3]); return o+p
            for k in range(lames,0,-1):
                def L(u,v,k=k,sx=sx,o=o): f=(u-.5)*pi*1.02; r=R*(1.02-.07*k); zz=-.022-.040*k+.052*v; return o+np.array([sx*math.cos(f)*r*(1.12-.06*v),math.sin(f)*r*1.08,zz-.018*math.cos(f)*0+(.0)])
                s.folha(L,14,3,*(mlam or M),wb,sinal=sx,friso=.010,cf=T[1],mf=T[0],lados='b',esp=.008,alto=.005,rebite=0)
            s.folha(lambda u,v:D(u,v),18,10,*M,w,sinal=sx,friso=.017*e,cf=T[1],mf=T[0],lados='blrt',esp=.012,rebite=rebite)
            if crista:   # crista alta do lado do pescoço, segura o golpe
                s.folha(lambda u,v:o+np.array([sx*(-.030+.03*v+.030*math.cos((u-.5)*2.4)),(u-.5)*R*2.0,.092*e+.085*e*v*(1-(2*u-1)**2*.75)]),10,4,*M,w,sinal=-sx,friso=.010,cf=T[1],mf=T[0],lados='tlr')
            for i in range(espinho): f=(i-(espinho-1)/2)*.75; p=o+np.array([sx*math.cos(f)*R*.80,math.sin(f)*R*.85,R*.62]); d=np.array([sx*math.cos(f)*.75,math.sin(f)*.75,.8]); s.cordao([p,p+d*.05*e,p+d*.12*e+np.array([0,0,.02])],[.020*e,.013*e,.0008],*T,w,seg=6)
            if gema: p=D(.5,.42); n=p-o; s.gota(p+n/np.linalg.norm(n)*.012,n,.030*e,*T,w,alt=.35,seg=10); s.gota(p+n/np.linalg.norm(n)*.018,n,.020*e,'luz',gema,w,alt=.9,seg=8)
    def pele_ombros(s,c,comp=.10,z=.0,frente=True,so=None,dens=1.):   # gola de pele por cima dos ombros
        P=[]; n0=s.c.j['pescoco']
        for k in range(4):
            r=.105+.036*k; m=int((44+13*k)*dens)
            for i in range(m):
                a=2*pi*(i+.5*(k%2))/m; 
                if so and math.copysign(1,math.cos(a))!=(-1 if so=='d' else 1): continue
                if not frente and math.sin(a)<-.75: continue
                P.append((np.array([r*1.45*math.cos(a),n0[1]+.01+r*math.sin(a)*.92,s.c.zp+.022-.030*k-.028*abs(math.cos(a))*k*.7+z]),np.array([math.cos(a),math.sin(a),.75])))
        s.tufos(P,c,comp,.017,lambda v:{'peito':1-.55*ss(.13,.24,abs(v[0])),('ombro_d' if v[0]<0 else 'ombro_e'):.55*ss(.13,.24,abs(v[0]))},cai=.55)
    def saiote(s,M,T,n=3,comp=.15,off=.045,lam=True):   # faixas de metal no quadril + duas placas em cada coxa
        c=s.c
        for k in range(n): s.folha(lambda u,v,k=k:c.tr(2*pi*u,c.zc-.045-.040*k-.010+.055*v+.012*math.sin(2*pi*u),off+.012*k*(1-v*.6)+.004),32,2,*M,lambda v:{'quadril':1.},friso=.008,cf=T[1],mf=T[0],lados='b',esp=.007,alto=.004,uv=(1.,.06),sinal=1)
        z0=c.zc-.055-.040*(n-1)
        for l,sx in(('d',-1),('e',1)):
            for a0,la in((-.62,.50),(.10,.52)):   # frente-lado e lado-costas
                def S(u,v,a0=a0,la=la,sx=sx): a=a0+(u-.5)*la*(1-.10*(1-v)); a=a if sx>0 else pi-a; q=abs(2*u-1); z=z0-comp*(1-v)*(1.0+.28*(1-q)); p=c.tr(a,max(z,c.zq-.05),off+.010+.055*(1-v)); p[2]=z; return p
                s.folha(S,8,6,*M,lambda v,l=l:{'quadril':.45,'perna_'+l:.55},sinal=sx,friso=.011,cf=T[1],mf=T[0],lados='lrb',rebite=0,luz=(.85,1.1))
    def cinto(s,c='#5a3820',fiv='#d8a848',z=0.,alt=.052,off=.050,bolsas=0,caveira=False):
        q=s.c; w=lambda v:{'quadril':.5,'tronco':.5}; s.folha(lambda u,v:q.tr(2*pi*u,q.zc-.050+z+alt*v,off),32,2,'couro',c,w,friso=.008,cf=esc(c,1.5) if False else mix(c,'#e0b070',.35),mf='couro',lados='tb',esp=.008,alto=.003,uv=(1.2,.06))
        p=q.tr(-pi/2,q.zc-.050+z+alt/2,off+.012); n=np.array([0,-1.,0]); s.placa2([(-.045,.034),(.045,.034),(.045,-.034),(-.045,-.034)],p,n,.012,'ouro',fiv,w); s.placa2([(-.026,.018),(.026,.018),(.026,-.018),(-.026,-.018)],p+n*.010,n,.006,'couro',esc(c,.55),w); s.placa2([(-.004,.022),(.004,.022),(.004,-.022),(-.004,-.022)],p+n*.014,n,.006,'ouro',fiv,w)
        for i in range(8): a=-pi/2+(i-3.5)*.34; (abs(i-3.5)>1) and s.gota(q.tr(a,q.zc-.050+z+alt/2,off+.010),q.tr(a,0+q.zc,1.)-q.tr(a,q.zc,0),.0075,'ouro',fiv,w)
        for i in range(bolsas):
            a=(-.45,pi+.45,.35,pi-.30)[i]; p=q.tr(a,q.zc-.06+z,off+.004); d=q.tr(a,q.zc,1.)-q.tr(a,q.zc,0); d[2]=0; d/=np.linalg.norm(d); cc=(c,'#7a5230','#6a4226',c)[i]; x=np.array([-d[1],d[0],0]); L='d' if p[0]<0 else 'e'; wp=lambda v,L=L:{'quadril':.8,'perna_'+L:.2}
            for h0,h1,la,es,k in((-.105,0.,.047,.052,.85),(-.045,.012,.052,.060,1.15)):
                def S(u,v,h0=h0,h1=h1,la=la,es=es): t=(u-.5)*pi; return p+x*la*math.copysign(abs(math.sin(t))**.55,math.sin(t))+d*es*abs(math.cos(t))**.45+np.array([0,0,lp(h0,h1,v)])*(1.)-d*.012*(v>.9)
                s.folha(S,10,4,'couro',esc(cc,k),wp,friso=.006,cf=esc(cc,1.35),mf='couro',esp=.004,alto=.002,verso=False,uv=(.2,.12))
            s.gota(p+d*.066+np.array([0,0,-.030]),d,.011,'ouro',fiv,wp)
    def tabardo(s,c,cb,larg=.095,comp=.46,simbolo=None,tras=True,off=.066,pontas='v',barra=.016,mat='seda',saia=0.,curta=False):   # pano solto na frente e atrás, com barra e desenho
        q=s.c
        for lado,osso in((-1,'aba_f'),(1,'aba_t')):
            if lado>0 and not tras: continue
            z1=q.zc-.050; y0=q.tr(lado*pi/2,z1,off)[1]; y1=q.tr(lado*pi/2,q.zq,off+.02)[1]
            def S(u,v):
                k=1-v; x=(u-.5)*2*larg*(1+.22*k); e=abs(2*u-1); dz=comp*k; b={'v':.22*(1-e),'w':.22*(1-abs(2*e-1)),'reto':0}[pontas]*comp*k**6; y=lp(y0,y1,min(1,k*3))+lado*(.05*k*(saia==0)+saia*(comp*k/.95)**.85*1.05+(.022*min(1,k*5) if saia else 0)+.012*math.sin(u*9+k*2)*k)-lado*x*x*2.2; return np.array([x,y,z1-dz-b])
            def wc(v): k=ss(.02,.20,q.zc+.012-v[2]); e=ss(-.09,.09,v[0]); return {'quadril':1-k+1e-4,'perna_e':k*e,'perna_d':k*(1-e)}
            s.folha(S,12,14,mat,c,wc if curta else lambda v,o=osso:{'quadril':1-ss(0,.10,z1-v[2]),o:ss(0,.10,z1-v[2])+1e-4},sinal=-lado*1,friso=barra,cf=cb,mf='ouro' if mat=='seda' else 'couro',lados='lrb',esp=.004,alto=.003,uv=(larg*3,comp*1.6),luz=(.72,1.15))
            if simbolo and lado<0:
                p=S(.5,.52)+np.array([0,-.012,0]); w=lambda v:{'aba_f':1.}
                F={'cruz':[(-.012,.05),(.012,.05),(.012,.015),(.040,.015),(.040,-.008),(.012,-.008),(.012,-.075),(-.012,-.075),(-.012,-.008),(-.040,-.008),(-.040,.015),(-.012,.015)],'gota':[(0,.065),(.030,.01),(.026,-.025),(0,-.042),(-.026,-.025),(-.030,.01)],'lua':[(.02,.055),(-.022,.035),(-.038,0),(-.022,-.035),(.02,-.055),(-.004,-.025),(-.012,0),(-.004,.025)],'estrela':[((.055 if i%2==0 else .022)*math.sin(pi*i/4),(.075 if i%2==0 else .022)*math.cos(pi*i/4)) for i in range(8)],'folha':[(0,.07),(.028,.03),(.034,-.01),(.012,-.045),(0,-.075),(-.012,-.045),(-.034,-.01),(-.028,.03)],'torre':[(-.034,.055),(-.034,.03),(-.022,.022),(-.026,-.05),(.026,-.05),(.022,.022),(.034,.03),(.034,.055),(.018,.055),(.018,.042),(.008,.042),(.008,.055),(-.008,.055),(-.008,.042),(-.018,.042),(-.018,.055)]}[simbolo]; s.placa2(F,p,np.array([0,-1.,.1]),.004,'ouro',cb,w)
    def bracal(s,M,T,t0=1.10,t1=1.93,abre=.022,cot=True,off=.010,espinho=False,correias=None,lados='de'):   # antebraço de metal (ou couro) e cotoveleira
        for l in lados:
            m='braco_'+l; sx=-1 if l=='d' else 1
            def S(u,v):
                t=lp(t1,t0,v); p,d=s.c.limbo(m,min(t,1.999) if t>1 else 1.001); x=np.cross(d,[0,1.,0]); x/=np.linalg.norm(x); y=np.cross(d,x); r=s.c.raio(m,t)+off+abre*v**2.5+.010*(1-v)**4; a=2*pi*u; pt=.022*max(0,math.cos(a-(0 if sx<0 else pi)))**3*v**4; return p+x*math.cos(a)*r+y*math.sin(a)*r-d*pt*2
            sg=1 if np.cross(S(.51,.5)-S(.49,.5),S(.5,.55)-S(.5,.45))@(S(.5,.5)-S(0,.5))>0 else -1
            s.folha(S,18,7,*M,'mao_'+l,sinal=sg,friso=.012,cf=T[1],mf=T[0],lados='tb',uv=(.35,.25))
            s.folha(lambda u,v:S(u,.40+.12*v),18,2,*T,'mao_'+l,sinal=sg,friso=.005,cf=mix(T[1],'#ffffff',.25),mf=T[0],lados='tb',esp=.008,alto=.003,verso=False) if not correias else [s.folha(lambda u,v,k=k:S(u,.18+.26*k+.10*v),18,1,'couro',correias,'mao_'+l,sinal=sg,friso=.004,cf=mix(correias,'#e0b070',.4),mf='couro',lados='tb',esp=.010,alto=.002,verso=False) for k in range(3)]
            if cot:
                p,d=s.c.limbo(m,1.0); o=np.array([sx*.35,.95,0]); o/=np.linalg.norm(o); r=s.c.raio(m,1.)+.012; q=p+o*(r*.55); s.gota(q,o,.062,*M,'mao_'+l,alt=.75,seg=12,an=4); s.anel(q+o*.004,o,.060,.0085,*T,'mao_'+l)
                if espinho: s.cordao([q+o*.03,q+o*.09+np.array([0,0,.012]),q+o*.15+np.array([0,0,.04])],[.020,.012,.0008],*T,'mao_'+l,seg=6)
                else: s.gota(q+o*.040,o,.016,*T,'mao_'+l,seg=8)
    def anel(s,o,n,r,gr,mat,c,w,seg=16):
        n=np.asarray(n,float)/np.linalg.norm(n); x=np.cross(n,[0,0,1.] if abs(n[2])<.9 else [0,1.,0]); x/=np.linalg.norm(x); y=np.cross(n,x); s.cordao([o+(x*math.cos(2*pi*i/seg)+y*math.sin(2*pi*i/seg))*r for i in range(seg+1)],gr,mat,c,w,seg=6,curva=1)
    def manopla(s,M,T,garra=False):   # costas da mão e nós dos dedos
        for l,sx in(('d',-1),('e',1)):
            L_='.R' if l=='d' else '.L'; J=s.g.JP; a=J['wrist'+L_]; b=J['finger3-1'+L_]; d=b-a; L=np.linalg.norm(d); d/=L; y=J['finger5-1'+L_]-J['finger2-1'+L_]; o=np.cross(d,y); o/=np.linalg.norm(o); o=-o if (J['finger3-3'+L_]-b)@o>0 else o; y=np.cross(d,o); m=(s.c.g.classe==5)&s.c.so&(np.sign(s.c.V[:,0])==sx); Q=s.c.V[m]-a; k_=np.abs(Q@d-L*.6)<L*.35; h=np.percentile(Q[k_]@o,96); la=np.percentile(np.abs((Q[k_]-b+a)@y),85)*.62+.012; sn=1 if np.cross(y,-d)@o>0 else -1
            for k in range(2): s.folha(lambda u,v,k=k:a+d*L*(.02+.34*k+.44*(1-v))+o*(h*(.18+.42*math.cos((u-.5)*2.4))+.004+.005*(1-v))+y*(u-.5)*2*la*(.74+.07*k),8,3,*M,'punho_'+l,sinal=sn,friso=.006,cf=T[1],mf=T[0],lados='b',esp=.006,alto=.003)
    def greva(s,M,T,t0=1.12,t1=1.86,abre=.012,joelho=True,ponta=.0,off=.014,correias=None,coxa=True):
        for l,sx in(('d',-1),('e',1)):
            m='perna_'+l
            def S(u,v):
                t=lp(t1,t0,v); p,d=s.c.limbo(m,min(t,1.999)); x=np.array([1.,0,0])-d*d[0]; x/=np.linalg.norm(x); y=np.cross(d,x); y=y if y[1]>0 else -y; r=s.c.raio(m,t)*lp(.90,1.,ss(1.12,1.55,t))+off+abre*v**3+.012*(1-v)**3; a=2*pi*u; f=max(0,-math.sin(a)); return p+x*math.cos(a)*r+y*math.sin(a)*r*(1+.16*f**6)-d*(.050*f**5*v**4)
            sg=1 if np.cross(S(.76,.5)-S(.74,.5),S(.75,.55)-S(.75,.45))@np.array([0,-1.,0])>0 else -1
            s.folha(S,20,8,*M,'pe_'+l,sinal=sg,friso=.013,cf=T[1],mf=T[0],lados='tb',uv=(.45,.35))
            if correias: [s.folha(lambda u,v,k=k:S(u,.12+.27*k+.09*v),20,1,'couro',correias,'pe_'+l,sinal=sg,friso=.004,cf=mix(correias,'#e0b070',.4),mf='couro',lados='tb',esp=.010,alto=.002,verso=False) for k in range(3)]
            else: s.folha(lambda u,v:S(.75+(u-.5)*.20,.14+.70*v),6,7,*M,'pe_'+l,sinal=sg,friso=.008,cf=T[1],mf=T[0],esp=.024,alto=.004,verso=False)
            if joelho:
                p,d=s.c.limbo(m,.985); r=s.c.raio(m,1.); o=np.array([sx*.10,-1.,.05]); o/=np.linalg.norm(o); q=p+o*r*.60; w=lambda v,l=l:{'perna_'+l:.45,'pe_'+l:.55}
                s.gota(q,o,.082,*M,w,alt=.72,seg=14,an=4,lado=(.92,1.05)); s.anel(q+o*.006,o,.080,.0095,*T,w,18); s.placa2([(0,.062),(.032,.0),(0,-.062),(-.032,0)],q+o*.052,o,.012,*T,w)
                if ponta: s.cordao([q+o*.055,q+o*.10+np.array([0,0,.03]),q+o*.12+np.array([0,0,.03+ponta])],[.018,.012,.0008],*T,w,seg=6)
                s.folha(lambda u,v:s.c.limbo(m,.80+.12*(1-v))[0]+np.array([math.cos(pi+pi*u)*(r+.022+.01*v)*1.02,math.sin(pi+pi*u)*(r+.024+.01*v),0]),12,2,*M,lambda v,l=l:{'perna_'+l:1.},friso=.008,cf=T[1],mf=T[0],lados='tb',esp=.008,alto=.004)
            if coxa: s.folha(lambda u,v:(lambda t:s.c.limbo(m,t)[0]+np.array([math.cos(1.08*pi+.94*pi*u*1.)*(s.c.raio(m,t)+off+.010)*1.02+0,math.sin(1.08*pi+.94*pi*u)*(s.c.raio(m,t)+off+.012),0]))(lp(.78,.34,v)-.05*(1-abs(2*u-1))*v),12,6,*M,'perna_'+l,friso=.011,cf=T[1],mf=T[0])
    def sapato(s,M,T,n=4,bico=.0,V=None):   # escamas de metal por cima da bota
        for l,sx in(('d',-1),('e',1)):
            Q=[p for p in s.g.partes if p['mat'][:4]=='bota']; 
            if not Q: return
            P=np.concatenate([p['v'] for p in Q]); P=P[P[:,0]*sx>0]; cx=s.c.j['tornozelo_'+l]; y1=P[:,1].min(); y0=cx[1]-.02
            def fat(y): q=P[np.abs(P[:,1]-y)<.018]; q=q if len(q) else P[np.abs(P[:,1]-y)<.05]; return (q[:,0].min()+q[:,0].max())/2,(q[:,0].max()-q[:,0].min())/2,q[:,2].max()
            for k in range(n):
                a=k/n; b=(k+1.45)/n
                def S(u,v,a=a,b=b,k=k):
                    y=lp(y0,y1+.004,min(1,lp(b,a,v))); mx,la,h=fat(max(y,y1+.012)); h=min(h,.135-.05*a)*((1-(1-v)**2*.95) if k==n-1 else 1); f=(u-.5)*pi*1.02; return np.array([mx+math.sin(f)*(la+.010+.004*k*0),y-(.012+bico*(k==n-1))*(1-v)*math.cos(f),max(.010,math.cos(f)*(h+.012+.006*(1-v))+.012)])
                s.folha(S,10,3,*M,('dedos_'+l) if a>.55 else ('tornozelo_'+l),sinal=-1,friso=.008,cf=T[1],mf=T[0],lados='b',esp=.006,alto=.004)
    def botao(s,c,cv=None,t0=1.20,off=.007,lados=''):   # cano alto de couro com dobra e tiras
        cv=cv or mix(c,'#e0b070',.25)
        for l in 'de':
            m='perna_'+l
            def S(u,v,o=0.,z0=t0,z1=1.93):
                t=lp(z1,z0,v); p,d=s.c.limbo(m,min(t,1.999)); a=2*pi*u; r=s.c.raio(m,t)*lp(.92,1.,ss(1.2,1.6,t))+off+o; return p+np.array([math.cos(a)*r,math.sin(a)*r,0])
            s.folha(lambda u,v:S(u,v,.018*v**4),18,8,'couro',c,'pe_'+l,friso=.010,cf=esc(c,1.4),mf='couro',lados='tb',uv=(.45,.35)); s.folha(lambda u,v:S(u,v,.016-.006*v+.004*math.sin(2*pi*u*3),t0-.02,t0+.17),18,3,'couro',cv,'pe_'+l,friso=.008,cf=esc(cv,1.35),mf='couro',lados='tb',uv=(.45,.1))
            for k in(1.48,1.66,1.82): s.folha(lambda u,v,k=k:S(u,v,.008,k-.035,k),18,1,'couro',esc(c,.62),'pe_'+l,friso=.003,cf=esc(c,1.2),mf='couro',lados='tb',esp=.006,alto=.002,verso=False); p=S(.75,.5,.018,k-.035,k); s.placa2([(-.018,.014),(.018,.014),(.018,-.014),(-.018,-.014)],p,np.array([0,-1.,0]),.006,'ouro','#d8a848','pe_'+l)
    def capa(s,c,cb,forro=None,larg=.20,abre=.18,z1=.12,barra=.020,rasgo=0.,mat='la',broche='#d8a848',brasao=None):
        g=s.g; j=s.c.j; o=j['capa']; zt=s.c.zo+.045; dorso=max(np.interp(s.c.zo-.08,s.c.Z,s.c.B),o[1]-.06); L=zt-z1
        def S(u,v):
            k=1-v; x_=2*u-1; la=larg+abre*k**.8; an=x_*1.15; y=dorso+.052+.055*min(1,k*4)+.10*k-.075*x_*x_*(1-k*.6)+(.010+.026*k)*math.cos(x_*11+k*1.1)*ss(0,.25,k)+.010*noise.noise(Vector((x_*3,k*4,1))); z=zt-L*k-.045*x_*x_*(1-k); z+=rasgo*k**8*abs(math.sin(x_*17+1))*L if rasgo else -.03*k**6*math.cos(x_*pi*1.0); return np.array([la*x_,y,z])
        def w(v): d=(zt-v[2])/L; t=ss(0,.14,d); q=min(2.,max(0.,(zt-.05-v[2])/(L*.36))); s2=min(1,q); s3=max(0,q-1); return {'peito':1-t+1e-5,'capa':t*(1-s2),'capa2':t*(s2-s3),'capa3':t*s3}
        s.folha(S,26,20,mat,c,w,sinal=-1,friso=barra if barra else .008,cf=cb,mf='seda',lados='lrb',esp=.004,alto=.003,uv=(.9,1.5),luz=(.62,1.12),verso=False)
        V=[S(i/20,j_/14) for j_ in range(15) for i in range(21)]; K=[cl(forro or esc(c,.55),.45+.6*(j_/14)) for j_ in range(15) for i in range(21)]; F=[[a*21+i,a*21+i+1,(a+1)*21+i+1,(a+1)*21+i] for a in range(14) for i in range(20)]; n=np.cross(V[1]-V[0],V[21]-V[0]); F=[f[::-1] for f in F] if n[1]>0 else F; s.por(V,F,[[((k%21)/20*.8,(k//21)/14*1.4) for k in f] for f in F],'seda',K,w)
        if brasao:
            p=S(.5,.55)+np.array([0,.016,0]); P=brasao; s.placa2(P,p,np.array([0,1.,.12]),.004,'ouro',cb,w)
        if broche:
            for sx in(-1,1): p=s.c.tr(-pi/2+sx*.80,s.c.zo+.015,.050); s.gota(p,np.array([sx*.3,-1,.3]),.028,'ouro',broche,'peito',alt=.45,seg=10); s.cordao([p,s.c.tr(-pi/2+sx*.35,s.c.zo-.035,.060),s.c.tr(-pi/2,s.c.zo-.050,.062)],.0075,'ouro',broche,'peito')
    def manto(s,c,cb,camadas=2,comp=.17,pontas=8,mat='la',sobe=0.,larg=1.):   # murça: camadas de pano com pontas sobre os ombros
        n0=s.c.j['pescoco']
        for k in range(camadas,0,-1):
            def S(u,v,k=k):
                a=2*pi*u; q=1-v; R=.084+(.150*larg+.022*k)*math.sin(q*1.45)*(1+.05*math.cos(a*11+k)*ss(.2,1,q)); dz=(comp*(.55+.45*k/camadas))*q**1.35*(1.25 if True else 1); b=.050*q**4*(1-abs(((u*pontas)%1)*2-1)) if pontas else 0; ex=1.0+.34*abs(math.cos(a))*ss(0,.8,q); return np.array([R*math.cos(a)*ex,n0[1]+.012+.012*q+R*math.sin(a)*lp(1.,.74 if math.sin(a)<0 else .78,ss(0,.6,q)),s.c.zp+.020+.012*k+sobe*v-dz-b])
            s.folha(S,40,6,mat,c if k%2 else mix(c,cb,.0) if False else esc(c,1.0 if k==camadas else 1.22),lambda v:(lambda t:{'peito':1-t*.6,('ombro_d' if v[0]<0 else 'ombro_e'):t*.6})(ss(.10,.26,abs(v[0]))),sinal=1,friso=.013,cf=cb,mf='ouro',lados='b',esp=.005,alto=.003,uv=(1.2,.3))
    def saia(s,c,cb,z1=.06,abre=.16,fenda=.0,mat='la',barra=.024,dobras=9,sobre=None,off=.040,bordado=True,mf='ouro',curta=False):   # saia de túnica: gira com as pernas sem esticar
        q=s.c; z0=q.zc+.012; L=z0-z1
        def S(u,v,o=0.,za=0.,zb=1.):
            v=lp(za,zb,v); k=1-v; a=-pi/2+2*pi*(fenda/2+u*(1-fenda)); z=z0-L*k; p=q.tr(a,max(z,q.zq-.02),off+o); r=1+0*k; d=np.array([math.cos(a),math.sin(a)*1.05,0]); return np.array([p[0],p[1],z])+d*(abre*k**.85+(.004+.020*k)*math.cos(a*dobras+.6*math.sin(a*2))*ss(0,.3,k))
        def w(p):
            if curta: k=ss(.02,.30,(z0-p[2])/L); e=ss(-.09,.09,p[0]); return {'quadril':1-k+1e-4,'perna_e':k*e,'perna_d':k*(1-e)}
            k=ss(.02,.45,(z0-p[2])/L); a=math.atan2(p[1]-q.j['quadril'][1],p[0]); f=max(0,-math.sin(a))**.9; t=max(0,math.sin(a))**.9; l=max(0,1-f-t); L_='perna_e' if p[0]>0 else 'perna_d'; return {'quadril':1-k+k*l*.30+1e-4,'aba_f':k*f,'aba_t':k*t,L_:k*l*.70}
        s.folha(S,56,12,mat,c,w,sinal=1,friso=barra,cf=cb,mf=mf,lados='b' if fenda<=0 else 'blr',esp=.004,alto=.004,uv=(1.8,1.2),luz=(.66,1.14),verso=True)
        if bordado:
          for q_,rr in((.085,.0045),(.115,.0028)): s.cordao([S(i/56,q_)+(lambda n_:n_/np.linalg.norm(n_)*.008)(np.array([S(i/56,q_)[0],S(i/56,q_)[1],0])) for i in range(57)],rr,'ouro',cb,w,seg=5,curva=1)
          for i in range(26): p=S((i+.5)/26,.048); n=np.array([p[0],p[1],0]); s.placa2([(0,.017),(.012,0),(0,-.017),(-.012,0)],p+n/np.linalg.norm(n)*.010,n,.003,'ouro',mix(cb,'#ffffff',.35),w)
        if sobre:   # saia de cima, mais curta, aberta na frente
            fenda2=.24
            def S2(u,v): k=1-v; a=-pi/2+2*pi*(fenda2/2*(1+.5*k)+u*(1-fenda2*(1+.5*k))); L2=L*.66*(1+.10*math.cos(u*2*pi*5)*k); z=z0-L2*k; p=q.tr(a,max(z,q.zq-.02),off+.022); d=np.array([math.cos(a),math.sin(a)*1.05,0]); kk=(z0-z)/L; return np.array([p[0],p[1],z])+d*(abre*kk**.85+.014+(.004+.020*kk)*math.cos(a*dobras+.6*math.sin(a*2))*ss(0,.3,kk))
            s.folha(S2,48,9,mat,sobre,w,sinal=1,friso=.018,cf=cb,mf='ouro',lados='blr',esp=.005,alto=.004,uv=(1.8,.9),luz=(.72,1.14))
    def casaco(s,c,cb,comp=.40,abre=.07,rasgo=0.,mat='couro',off=.036):   # abas do casaco: quatro panos que balançam
        q=s.c; z0=q.zc-.02
        for a0,la,ossos in((-.62,.95,('aba_f','perna_e')),(pi+.62,.95,('aba_f','perna_d')),(.62,.98,('aba_t','perna_e')),(pi-.62,.98,('aba_t','perna_d'))):
            def S(u,v): k=1-v; a=a0+(u-.5)*la*(1+.10*k); z=z0-comp*k*(1+(.16*(1-abs(2*u-1)) if not rasgo else rasgo*abs(math.sin(u*9)))); p=q.tr(a,max(z,q.zq-.02),off); d=np.array([math.cos(a),math.sin(a),0]); return np.array([p[0],p[1],z])+d*(abre*k**1.2+.008*math.cos(u*14)*k)
            w=lambda p,o=ossos:(lambda k:{'quadril':1-k+1e-4,o[0]:k*.6,o[1]:k*.4})(ss(.03,.2,z0-p[2])); s.folha(S,10,9,mat,c,w,sinal=1,friso=.012,cf=cb,mf='couro' if mat=='couro' else 'ouro',lados='blr',esp=.005,alto=.003,uv=(.3,.5),luz=(.7,1.12))
    def gibao(s,c,cb,off=.026,mat='couro',cordao=True,lapela=None,tachas=True):   # colete de couro trabalhado: gomos, tachas, cordão e lapela
        q=s.c; zb=q.zc-.02; zt=q.zp-.035
        def S(u,v,o=0.): a=-pi/2+(u-.5)*2*pi; e=abs(math.cos(a)); f=max(0,-math.sin(a)); z=lp(zb,zt-.050*max(0,(f-.80)/.2)-(q.zp-q.zo+.060)*ss(.72,1.,e),v); return q.tr(a,z,off+o+.006*math.exp(-(((v-.6)/.2)**2))*f)
        s.folha(S,40,12,mat,c,s.w_tronco,friso=.013,cf=cb,mf='couro',lados='tb',uv=(1.2,.5))
        for k in range(3): s.folha(lambda u,v,k=k:S(u,.12+.22*k+.05*v,.006),40,1,mat,esc(c,.62),s.w_tronco,friso=.003,cf=cb,mf='couro',lados='tb',esp=.005,alto=.002,verso=False,uv=(1.2,.04))
        if tachas:
            for k in range(3):
                for i in range(12): u=.5+(i-5.5)*.052; s.gota(S(u,.235+.22*k,.012),S(u,.3,1.)-S(u,.3,0.),.008,'ouro',s.p['friso'],s.w_tronco,seg=6,an=2)
        if cordao:
            for k in range(6): v=.14+.115*k; [s.cordao([S(.5-sg*.030,v,.016),S(.5,v+.030,.024),S(.5+sg*.030,v+.060,.016)],.0050,'couro',cb,s.w_tronco,seg=5) for sg in(-1,1)]
        if lapela: [s.folha(lambda u,v,sg=sg:S(.5+sg*(.035+.02*v+(.030+.085*v)*u),.42+.55*v,.016),6,8,'seda',lapela,s.w_tronco,sinal=sg,friso=.009,cf=s.p['friso'],mf='ouro',esp=.006,alto=.003) for sg in(-1,1)]
        return S
    def correia(s,c,lado=1,larg=.045,off=.050,frascos=0,facas=0):   # tira atravessada com frascos ou facas
        q=s.c; zm=(q.zc+q.zo)/2+.01; H=(q.zo-q.zc)*.62
        def S(u,v,o=0.): a=-pi/2+2*pi*(u-.5); z=zm+lado*H*math.cos(a)*1.0+(v-.5)*larg; return q.tr(a,min(z,q.zp-.02),off+o)
        s.folha(S,44,1,'couro',c,s.w_tronco,friso=.006,cf=mix(c,'#e0b070',.35),mf='couro',lados='tb',esp=.006,alto=.002,uv=(1.4,.05))
        p=S(.5,.5,.012); s.placa2([(-.030,.030),(.030,.030),(.030,-.030),(-.030,-.030)],p,np.array([0,-1.,.1]),.010,'ouro',s.p['friso'],s.w_tronco)
        for i in range(frascos): u=.5-.10+.052*i+(.05 if i>=2 else 0); p=S(u,.5,.018); s.cordao([p+np.array([0,0,-.030]),p+np.array([0,0,-.010]),p+np.array([0,0,.018]),p+np.array([0,0,.034])],[.017,.018,.010,.009],'luz',['#5ae06a','#e05a4a','#5aa8f0','#e0c04a'][i%4],s.w_tronco,seg=8); s.gota(p+np.array([0,0,.034]),(0,0,1.),.011,'cabo','#7a5230',s.w_tronco)
        for i in range(facas): u=.5-.13+.05*i+(.06 if i>=2 else 0); p=S(u,.5,.016); d=np.array([.25*lado,0,1.]); s.cordao([p-d*.055,p-d*.02,p+d*.012],[.002,.011,.011],'aco','#c8d0dc',s.w_tronco,seg=5); s.cordao([p+d*.012,p+d*.055],[.008,.008],'couro','#4a3020',s.w_tronco,seg=6); s.gota(p+d*.055,d,.010,'ouro',s.p['friso'],s.w_tronco)
    def amuleto(s,c,z=-.10,gema='#5ad0ff'):
        q=s.c; p=q.tr(-pi/2,q.zo+z,.062); [s.cordao([q.tr(-pi/2+sg*.95,q.zp-.045,.045),q.tr(-pi/2+sg*.45,q.zo-.02,.055),p],.0055,'ouro',c,'peito') for sg in(-1,1)]; n=np.array([0,-1.,.1]); s.gota(p,n,.036,'ouro',c,'peito',alt=.35,seg=12); s.gota(p+n*.008,n,.023,'luz',gema,'peito',alt=.8,seg=10)
    def punho(s,c,cb,t=1.0):   # manga dobrada
        for l in 'de':
            m='braco_'+l
            def S(u,v): x=lp(t+.17,t-.02,v); p,d=s.c.limbo(m,min(x,1.999)); a=2*pi*u; r=s.c.raio(m,x)*.94+.007+.004*math.sin(a*3); return p+np.array([math.cos(a)*r,math.sin(a)*r,0])
            s.folha(S,16,3,'linho',c,'mao_'+l,sinal=1,friso=.008,cf=cb,mf='couro',lados='tb',esp=.008,alto=.002,uv=(.4,.1))
    def lenco(s,c):   # lenço no pescoço: volta torcida, nó e duas pontas
        n=s.c.j['pescoco']; z=s.c.zp-.02; w=lambda v:{'peito':.7,'pescoco':.3}
        for k in range(2): s.cordao([np.array([(.092+.012*k)*1.12*math.cos(2*pi*i/14),n[1]+.008+(.092+.012*k)*math.sin(2*pi*i/14),z-.024*k-.020*(1-math.sin(2*pi*i/14))+.004*math.sin(i*2.4)]) for i in range(15)],[.021+.003*math.sin(i*1.9+k) for i in range(15)],'la',esc(c,1.-.12*k),w,seg=9)
        o=s.c.tr(-pi/2,s.c.zp-.075,.040); s.gota(o,(0,-1.,0),.022,'la',c,'peito',alt=1.); [s.folha(lambda u,v,sg=sg:o+np.array([sg*(.010+.034*(1-v))+(u-.5)*(.030+.028*(1-v)),-.004-.008*math.cos(u*3),-.115*(1-v)]),5,5,'la',c,'peito',sinal=1,friso=.006,cf=esc(c,1.35),mf='couro',lados='lrb',esp=.004,alto=.002) for sg in(-1,1)]
    def manga(s,c,cb,t0=1.05,abre=.10,mat='la',off=.022,comp=1.97):   # manga larga de mago, com barra
        for l in 'de':
            m='braco_'+l
            def S(u,v): t=lp(comp,t0,v); p,d=s.c.limbo(m,min(t,1.999)); a=2*pi*u; k=1-v; r=s.c.raio(m,min(t,1.95))+off+abre*k**2.2; x=np.array([1.,0,0]); q=p+np.array([math.cos(a)*r*.80,math.sin(a)*r*1.05+.02*k,-.075*k**3*max(0,math.sin(a))]); return q
            s.folha(S,22,8,mat,c,'mao_'+l,friso=.022,cf=cb,mf='ouro',lados='b',uv=(.6,.4),luz=(.8,1.1))
    def penacho(s,H,c,alt=.20,comp=.26,mat='seda'):   # penacho do elmo
        o=H['c']+np.array([0,-.01,H['rz']-.045]); P=[]
        for k in range(26): t=k/25; a=t*2.3; y=-.05+comp*t*.9; z=alt*math.sin(min(1,t*1.5+.25)*1.571)-max(0,t-.55)**2*alt*4.2; P.append((o+np.array([0,y,z-.02]),np.array([0,.4+t,.9-t*.9])))
        s.tufos([(p+np.array([dx,0,0]),n+np.array([dx*9,0,0])) for p,n in P for dx in(-.022,0,.022)],c,.10,.030,'cabeca',cai=.30,mat=mat)
# ---------------------------------------------------------------- conjuntos por classe
def vestir(g,H,i,p,est):
    """est = receita do conjunto (dict). Só acrescenta as peças; a roupa de baixo vem de gente_real.py."""
    f=Ferreiro(g,est); M=est['metal']; T=('ouro',est['friso']); c=est['tecido']; c2=est.get('tecido2',c); k=est['tipo']; r=random.Random(i)
    if k=='placa':
        f.saiote(M,T,3,est.get('saiote',.16)); f.peitoral(M,T,emblema=est.get('emblema','losango'),gema=est.get('gema')); f.gola(M,T); f.cinto(est.get('couro','#5a3820'),est['friso'],bolsas=est.get('bolsas',0)); f.tabardo(c,est['friso'],simbolo=est.get('simbolo'),comp=est.get('tab',.46),pontas=est.get('pontas','v'))
        f.ombreira(M,T,est.get('ombro',1.25),est.get('lames',2),est.get('sobe',.4),est.get('crista',False),est.get('espinho',0),est.get('gema')); f.bracal(M,T,espinho=bool(est.get('espinho'))); f.manopla(M,T); f.greva(M,T,ponta=.05 if est.get('espinho') else 0); f.sapato(M,T,bico=est.get('bico',0))
        if est.get('capa'): f.capa(est['capa'],est['friso'],est.get('forro'),rasgo=est.get('rasgo',0))
        if est.get('pelo'): f.pele_ombros(est['pelo'],so=est.get('pelo_lado'))
    elif k=='couro':
        f.gibao(est['couro'],mix(est['couro'],'#e8c08a',.45),lapela=est.get('lapela')); f.casaco(est.get('aba',est['couro']),mix(est['couro'],'#e8c08a',.35),est.get('comp',.42),rasgo=est.get('rasgo',0)); f.cinto(esc(est['couro'],.7),est['friso'],bolsas=est.get('bolsas',3))
        f.ombreira(est.get('mombro',('couro',est['couro'])),est.get('tombro',('ouro',est['friso'])),est.get('ombro',1.02),est.get('lames',3),est.get('sobe',.1),espinho=est.get('espinho',0),rebite=7,lados=est.get('ombros','de'),gema=est.get('gema'))
        f.bracal(('couro',est['couro']),('ouro',est['friso']),cot=False,abre=.018,correias=esc(est['couro'],.6)); f.botao(esc(est['couro'],.85)); f.correia(esc(est['couro'],.75),est.get('lado',1),frascos=est.get('frascos',0),facas=est.get('facas',0))
        if est.get('joelho',True): f.greva(('couro',est['couro']),T,t0=1.16,t1=1.17,joelho=True,coxa=False) if False else None
        if est.get('tab'): f.tabardo(c,est['friso'],larg=.075,comp=est['tab'],simbolo=est.get('simbolo'),tras=False)
        if est.get('capa'): f.capa(est['capa'],est.get('barra',est['friso']),est.get('forro'),z1=est.get('capa_z',.35),rasgo=est.get('rasgo',0),larg=.18,abre=.14)
        if est.get('manto'): f.manto(est['manto'],est['friso'],1,.15,est.get('pontas_m',7))
        if est.get('pelo'): f.pele_ombros(est['pelo'],so=est.get('pelo_lado'),comp=.085)
    elif k=='povo':
        fe=g.fem and not re.search('CAC|FERREIRO',i); q=f.c; co=est['couro']; bar=est['barra']
        f.saia(c,bar,.10 if fe else q.zq-.33,.17 if fe else .085,dobras=9 if fe else 7,bordado=False,off=.030 if fe else .042,barra=.018,mf='couro',curta=not fe); f.gibao(co,mix(co,'#e8c08a',.45),tachas=False,lapela=None,off=.028); f.cinto(esc(co,.7),est['friso'],bolsas=est['bolsas'],off=.050)
        f.punho(est['camisa'],bar,1.62); f.botao(mix(co,'#4a3020',.5)) if not fe else None
        if est.get('avental'): f.tabardo(est['avental'],mix(est['avental'],'#6a4a2c',.5),larg=.15,comp=.60 if fe else .36,tras=False,off=.058 if fe else .072,pontas='reto',mat='linho',saia=.17 if fe else .085,curta=not fe)
        if est.get('lenco'): f.lenco(est['lenco'])
        if est.get('capa'): f.capa(est['capa'],mix(est['capa'],'#e0c080',.4),est.get('forro'),z1=.35,larg=.18,abre=.13)
    else:
        f.saia(c,est['friso'],est.get('z1',.06),est.get('abre',.17),sobre=c2,mat=est.get('mat','la'),bordado=est.get('bordado',True)); f.gibao(c2,est['friso'],mat='seda',cordao=False,lapela=None,tachas=False,off=.024); f.manga(c2,est['friso'],abre=est.get('manga',.10)); f.cinto(est.get('couro','#5a3820'),est['friso'],bolsas=est.get('bolsas',2),off=.046)
        f.tabardo(est.get('estola','#e8dcc0'),est['friso'],larg=.085,comp=est.get('tab',.66),simbolo=est.get('simbolo','estrela'),tras=False,off=.062,pontas=est.get('pontas','v'),saia=est.get('abre',.17)); f.manto(est.get('manto',c),est['friso'],est.get('camadas',2),est.get('manto_c',.18),est.get('pontas_m',8)); None if p.get("capuz") else f.gola(('seda',est.get('manto',c)),T,h=est.get('gola',.095),abre=.035)
        if est.get('joia',True): f.amuleto(est['friso'],gema=est.get('gema','#5ad0ff'))
        if est.get('ombro'): f.ombreira(M,T,est['ombro'],est.get('lames',1),est.get('sobe',.8),gema=est.get('gema'),espinho=est.get('espinho',0),rebite=0)
        if est.get('capa'): f.capa(est['capa'],est['friso'],est.get('forro'),z1=est.get('capa_z',.10),larg=.19,abre=.20,rasgo=est.get('rasgo',0))
        if est.get('pelo'): f.pele_ombros(est['pelo'],comp=.085)
    return cabeca_e_armas(f,g,H,p,est)
def cabeca_e_armas(f,g,H,p,est):   # devolve o que já fez, para gente_real.py não repetir
    import forja; feito=set(); T=('ouro',est['friso'])
    e=est.get('elmo') or (p.get('elmo') and p['elmo'][0])
    if e in('fechado','sombrio','aberto','nasal','viking','coroado','alado','conico'):
        M=est.get('melmo') or (est['metal'] if est['tipo']=='placa' else est['metal']); forja.elmo(f,H,e,None,None,M,T,est.get('gema') if e not in('aberto',) else None); feito.add('elmo')
        if est.get('penacho'): f.penacho(H,est['penacho'])
    for k,mao in(('arma','d'),('arma2','e')):
        a=p.get(k)
        if a and forja.arma(f,a[0],(a[1] if len(a)>1 and a[1] else '#c8ced8'),a[2] if len(a)>2 else None,p,mao,est,est['metal'],T): feito.add(k)
    return feito
