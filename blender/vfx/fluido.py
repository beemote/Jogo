# SIMULADOR DE FOGO, FUMAÇA E ENERGIA (nosso, feito do zero): resolve o fluido em 3D de verdade e guarda os quadros numa folha 8×8.
# Canais da folha: R = calor (o que brilha) · G = luz (o lado claro da fumaça) · B = miúdo (fiapos) · A = quanto tampa.
# Uso: python blender/vfx/fluido.py explosao|fogo|anel|fumo|jato|coluna|energia [pasta]   (precisa de numpy, numba e pillow)
import sys,os,time
import numpy as np
from numba import njit,prange
from PIL import Image

@njit(parallel=True,fastmath=True,cache=True)
def leva(q,u,v,w,dt,fora):
    X,Y,Z=q.shape; r=np.empty_like(q)
    for i in prange(X):
        for j in range(Y):
            for k in range(Z):
                x=i-dt*u[i,j,k]; y=j-dt*v[i,j,k]; z=k-dt*w[i,j,k]
                if x<0 or y<0 or z<0 or x>X-1.001 or y>Y-1.001 or z>Z-1.001:
                    if fora: r[i,j,k]=0; continue
                    x=min(max(x,0.0),X-1.001); y=min(max(y,0.0),Y-1.001); z=min(max(z,0.0),Z-1.001)
                a=int(x); b=int(y); c=int(z); fx=x-a; fy=y-b; fz=z-c
                r[i,j,k]=((q[a,b,c]*(1-fz)+q[a,b,c+1]*fz)*(1-fy)+(q[a,b+1,c]*(1-fz)+q[a,b+1,c+1]*fz)*fy)*(1-fx)+((q[a+1,b,c]*(1-fz)+q[a+1,b,c+1]*fz)*(1-fy)+(q[a+1,b+1,c]*(1-fz)+q[a+1,b+1,c+1]*fz)*fy)*fx
    return r
@njit(parallel=True,fastmath=True,cache=True)
def _mc(q,q1,q2,u,v,w,dt):   # MacCormack preso aos vizinhos: segura o detalhe fino
    X,Y,Z=q.shape; r=q1.copy()
    for i in prange(1,X-1):
        for j in range(1,Y-1):
            for k in range(1,Z-1):
                x=min(max(i-dt*u[i,j,k],0.0),X-1.001); y=min(max(j-dt*v[i,j,k],0.0),Y-1.001); z=min(max(k-dt*w[i,j,k],0.0),Z-1.001); a=int(x); b=int(y); c=int(z)
                lo=1e9; hi=-1e9
                for p in range(2):
                    for s in range(2):
                        for t in range(2):
                            e=q[a+p,b+s,c+t]; lo=min(lo,e); hi=max(hi,e)
                r[i,j,k]=min(max(q1[i,j,k]+0.5*(q[i,j,k]-q2[i,j,k]),lo),hi)
    return r
def leva2(q,u,v,w,dt,fora=True): q1=leva(q,u,v,w,dt,fora); return _mc(q,q1,leva(q1,u,v,w,-dt,fora),u,v,w,dt)
@njit(parallel=True,fastmath=True,cache=True)
def redemoinha(u,v,w,eps):   # devolve os rodopios que a conta amacia
    X,Y,Z=u.shape; cx=np.zeros_like(u); cy=np.zeros_like(u); cz=np.zeros_like(u); m=np.zeros_like(u)
    for i in prange(1,X-1):
        for j in range(1,Y-1):
            for k in range(1,Z-1):
                a=(w[i,j+1,k]-w[i,j-1,k]-v[i,j,k+1]+v[i,j,k-1])*.5; b=(u[i,j,k+1]-u[i,j,k-1]-w[i+1,j,k]+w[i-1,j,k])*.5; c=(v[i+1,j,k]-v[i-1,j,k]-u[i,j+1,k]+u[i,j-1,k])*.5
                cx[i,j,k]=a; cy[i,j,k]=b; cz[i,j,k]=c; m[i,j,k]=np.sqrt(a*a+b*b+c*c)
    for i in prange(2,X-2):
        for j in range(2,Y-2):
            for k in range(2,Z-2):
                a=(m[i+1,j,k]-m[i-1,j,k])*.5; b=(m[i,j+1,k]-m[i,j-1,k])*.5; c=(m[i,j,k+1]-m[i,j,k-1])*.5; l=np.sqrt(a*a+b*b+c*c)+1e-5; a/=l; b/=l; c/=l
                u[i,j,k]+=eps*(b*cz[i,j,k]-c*cy[i,j,k]); v[i,j,k]+=eps*(c*cx[i,j,k]-a*cz[i,j,k]); w[i,j,k]+=eps*(a*cy[i,j,k]-b*cx[i,j,k])
class Caixa:
    def __init__(s,X,Y,Z,seed=1):
        s.d=(X,Y,Z); s.u=np.zeros(s.d,np.float32); s.v=s.u.copy(); s.w=s.u.copy(); s.fumo=s.u.copy(); s.calor=s.u.copy(); s.fio=s.u.copy(); s.r=np.random.default_rng(seed)
        kx=np.fft.fftfreq(X)[:,None,None]*2*np.pi; ky=np.fft.fftfreq(Y)[None,:,None]*2*np.pi; kz=np.fft.rfftfreq(Z)[None,None,:]*2*np.pi
        s.k=[np.sin(kx).astype(np.float32),np.sin(ky).astype(np.float32),np.sin(kz).astype(np.float32)]; k2=s.k[0]**2+s.k[1]**2+s.k[2]**2; k2[k2<1e-6]=1e9; s.k2=k2
        s.x,s.y,s.z=np.meshgrid(*[np.arange(n,dtype=np.float32) for n in s.d],indexing="ij",sparse=True)
        b=np.minimum.reduce(np.broadcast_arrays(s.x,X-1-s.x,Y-1-s.y,s.z,Z-1-s.z)); s.borda=np.clip(b/6,0,1).astype(np.float32)
    def ruido(s,cel,seed):   # ruído macio, -1..1
        r=np.random.default_rng(seed); X,Y,Z=s.d; g=r.standard_normal((X//cel+3,Y//cel+3,Z//cel+3)).astype(np.float32)
        def ax(q,n,e): t=np.arange(n)/cel; i=t.astype(int); f=(t-i); f=(f*f*(3-2*f)).astype(np.float32); sh=[1,1,1]; sh[e]=n; f=f.reshape(sh); return np.take(q,i,e)*(1-f)+np.take(q,i+1,e)*f
        g=ax(g,X,0); g=ax(g,Y,1); g=ax(g,Z,2); return g/1.2
    def turb(s,seed,cel=24,n=3): return sum(s.ruido(max(3,cel>>i),seed*31+i)*.55**i for i in range(n))
    def agita(s,seed,cel,f,mask=1.0):   # empurrões tortos: é o que faz a fumaça abrir em couve-flor
        a,b,c=[sum(s.ruido(max(4,cel>>i),seed*97+n*7+i)*.6**i for i in range(3)) for n in range(3)]
        s.u+=(f*mask*(np.gradient(c,axis=1)-np.gradient(b,axis=2))*cel*.4).astype(np.float32); s.v+=(f*mask*(np.gradient(a,axis=2)-np.gradient(c,axis=0))*cel*.4).astype(np.float32); s.w+=(f*mask*(np.gradient(b,axis=0)-np.gradient(a,axis=1))*cel*.4).astype(np.float32)
    def aperta(s,fonte=None):   # tira a compressão (ou põe, onde a explosão empurra)
        U=np.fft.rfftn(s.u).astype(np.complex64),np.fft.rfftn(s.v).astype(np.complex64),np.fft.rfftn(s.w).astype(np.complex64)
        D=1j*(s.k[0]*U[0]+s.k[1]*U[1]+s.k[2]*U[2])
        if fonte is not None: D=D-np.fft.rfftn(fonte)
        P=-D/s.k2; s.u,s.v,s.w=[np.fft.irfftn(U[i]-1j*s.k[i]*P,s.d,axes=(0,1,2)).astype(np.float32) for i in range(3)]
    def passo(s,dt=1.0,sobe=.0,peso=0.,eps=.25,atrito=.995,esfria=.98,some=.99,fonte=None,forca=None):
        s.v+=dt*(sobe*s.calor-peso*s.fumo)
        if forca: forca(s,dt)
        redemoinha(s.u,s.v,s.w,eps*dt); s.aperta(fonte)
        for q in (s.u,s.v,s.w): q*=s.borda*atrito
        u,v,w=s.u,s.v,s.w; s.u=leva2(u,u,v,w,dt,False); s.v=leva2(v,u,v,w,dt,False); s.w=leva2(w,u,v,w,dt,False)
        s.fumo=np.maximum(leva2(s.fumo,u,v,w,dt),0)*some; s.calor=np.maximum(leva2(s.calor,u,v,w,dt),0)*esfria; s.fio=np.maximum(leva2(s.fio,u,v,w,dt),0)*some
    def foto(s,eixo="z",denso=.09,luzk=.05,quente=.10,corte=.0):   # atravessa a caixa com luz vinda de cima
        f=np.maximum(s.fumo-corte,0); h=s.calor; L=np.exp(-luzk*np.cumsum(f[:,::-1,:],1)[:,::-1,:]); L=.30+.70*L
        L=L*(.72+.28*np.exp(-luzk*np.cumsum(f,0)))
        if eixo=="z": ax=2; f,h,L,b=f,h,L,s.fio
        else: ax=1; f,h,L,b=[q[:,::-1,:] for q in (f,h,np.exp(-luzk*np.cumsum(f,0))*.6+.4,s.fio)]
        tr=np.exp(-denso*np.cumsum(f,ax)); a0=1-np.exp(-denso*f); ant=np.concatenate([np.ones_like(np.take(tr,[0],ax)),np.take(tr,range(tr.shape[ax]-1),ax)],ax)
        A=1-np.take(tr,-1,ax); G=(ant*a0*L).sum(ax)/np.maximum(A,1e-3); R=(ant**.6*h).sum(ax)*quente; B=(ant**.5*b).sum(ax)*quente
        im=np.stack([1-np.exp(-R),G,1-np.exp(-B),A],-1); im=np.transpose(im,(1,0,2)); return im[::-1] if eixo=="z" else im
def folha(qs,nome,pasta,cel=256,col=8):
    lin=(len(qs)+col-1)//col; T=np.zeros((lin*cel,col*cel,4),np.uint8)
    for n,q in enumerate(qs):
        ch=[np.asarray(Image.fromarray((np.clip(q[...,c],0,1)*65535).astype(np.uint16).astype(np.int32),"I").convert("F").resize((cel,cel),Image.BICUBIC))/65535 for c in range(4)]; im=np.stack(ch,-1)
        g=np.minimum(np.arange(cel),np.arange(cel)[::-1])/ (cel*.06); g=np.clip(g,0,1); g=g*g*(3-2*g); m=(g[:,None]*g[None,:])[...,None]; im[...,[0,2,3]]*=m   # nunca encosta na beira do quadro
        y,x=divmod(n,col); T[y*cel:(y+1)*cel,x*cel:(x+1)*cel]=(np.clip(im,0,1)*255+.5).astype(np.uint8)
    os.makedirs(pasta,exist_ok=True); Image.fromarray(T,"RGBA").save(f"{pasta}/{nome}.png"); print(nome,T.shape,flush=True)
def laco(qs,n):   # emenda o fim no começo: vira ciclo
    m=len(qs)-n; return [qs[i]*(i/m)+qs[i+n]*(1-i/m) if i<m else qs[i] for i in range(n)]

def explosao(p):
    N=160; c=Caixa(N,N,N,3); tb=c.turb(5,28,4); r=np.sqrt((c.x-N/2)**2+(c.y-N*.40)**2+(c.z-N/2)**2)+tb*9; bola=np.clip((17-r)/5,0,1).astype(np.float32); fora=np.clip((25-r)/9,0,1).astype(np.float32); T=np.clip(c.turb(9,16,3)*.8+.75,0,2.2)
    q=[]
    for i in range(32):
        if i<4: c.calor+=bola*T*.75; c.fumo+=bola*.9; c.fio+=bola*np.maximum(T-.9,0)
        if i<6: c.agita(70+i,34,.75,fora)
        f=(fora*(.62 if i<3 else .22)*(.25+T)).astype(np.float32) if i<6 else None
        for _ in range(3): c.passo(1.0,sobe=.016,eps=.55,atrito=.972,esfria=.950,some=.976,fonte=f)
        q.append(c.foto(denso=.15,luzk=.11,quente=.085))
    folha(q,"explosao",p)
def fogo(p):
    X,Y,Z=112,160,112; c=Caixa(X,Y,Z,5); r=np.sqrt((c.x-X/2)**2+(c.z-Z/2)**2); q=[]
    for i in range(110):
        tb=c.ruido(12,900+i//3)*.5+c.ruido(7,1700+i//2)*.5; b=np.clip((17+tb*9-r)/6,0,1)*np.exp(-((c.y-12)/6)**2); b=b.astype(np.float32)
        c.calor=np.maximum(c.calor,b*1.25); c.fumo=np.maximum(c.fumo,b*.8); c.fio=np.maximum(c.fio,b*np.maximum(tb,0))
        def fz(s,dt): s.u+=tb*.10*b; s.w-=tb*.10*b
        for _ in range(2): c.passo(1.0,sobe=.075,eps=.5,atrito=.985,esfria=.955,some=.965,forca=fz)
        if i>=62: q.append(c.foto(denso=.05,luzk=.04,quente=.12))
    q=laco(q,32); m=(Y-X)//2; q=[np.pad(a[:, :],((0,0),(m,m),(0,0))) for a in q]; folha(q,"fogo",p)
def anel(p):   # visto de cima: poeira/fogo/energia que se abre rente ao chão
    N=176; H=40; c=Caixa(N,H,N,7); r=np.sqrt((c.x-N/2)**2+(c.z-N/2)**2); a=np.arctan2(c.x-N/2,c.z-N/2); tb=c.turb(4,11,3)*.8; q=[]
    ser=np.exp(-((r-(16+tb*5))/4.5)**2)*np.exp(-((c.y-7)/5)**2); ser=ser.astype(np.float32)
    ux=((c.x-N/2)/np.maximum(r,1)).astype(np.float32); uz=((c.z-N/2)/np.maximum(r,1)).astype(np.float32)
    for i in range(32):
        if i<4: v=(ser*(3.4+tb*1.3)).astype(np.float32); c.u+=ux*v; c.w+=uz*v; c.fumo+=ser*(.8+tb*.4).clip(0,2); c.calor+=ser*(.7+tb*.8).clip(0,2); c.fio+=ser*np.maximum(tb,0); c.agita(9+i,20,.6,ser)
        fo=(np.exp(-(r/20)**2)*np.exp(-((c.y-6)/6)**2)*(1.9 if i<4 else .6)).astype(np.float32) if i<9 else None
        for _ in range(2): c.passo(1.0,fonte=fo,sobe=.004,eps=.45,atrito=.978,esfria=.955,some=.972)
        q.append(c.foto("y",denso=.34,luzk=.09,quente=.24))
    folha(q,"anel",p)
def fumo(p):
    N=144; c=Caixa(N,N,N,11); q=[]; tb=c.turb(13,22,4); r=np.sqrt((c.x-N/2)**2+((c.y-N*.40)*1.5)**2+(c.z-N/2)**2)+tb*9; b=np.clip((20-r)/6,0,1).astype(np.float32); lo=np.clip((30-r)/9,0,1).astype(np.float32)
    for i in range(32):
        if i<4: c.fumo+=b*.8; c.calor+=b*.16*np.clip(tb+.6,0,2); c.fio+=b*np.maximum(tb,0)
        if i<7: c.agita(40+i,30,.85,lo)
        f=(lo*np.clip(.6+tb,0,2)*(.85 if i<3 else .35)).astype(np.float32) if i<7 else None
        for _ in range(3): c.passo(1.0,sobe=.030,eps=.55,atrito=.976,esfria=.965,some=.978,fonte=f)
        q.append(c.foto(denso=.12,luzk=.14,quente=.1))
    folha(q,"fumo",p)
def jato(p):   # sopro para a direita
    X,Y,Z=192,112,96; c=Caixa(X,Y,Z,17); q=[]
    for i in range(100):
        tb=c.ruido(11,300+i//2)*.6+c.ruido(6,2700+i)*.4; r=np.sqrt((c.y-Y/2)**2+(c.z-Z/2)**2); b=(np.clip((8.5+tb*4-r)/4,0,1)*np.exp(-((c.x-11)/6)**2)).astype(np.float32)
        c.calor=np.maximum(c.calor,b*1.3); c.fumo=np.maximum(c.fumo,b*.9); c.fio=np.maximum(c.fio,b*np.maximum(tb,0))
        def fz(s,dt): s.u+=b*(2.9-s.u)*.8; s.v+=b*tb*.55; s.w+=b*np.roll(tb,9,0)*.55
        for _ in range(2): c.passo(1.0,sobe=.012,eps=.5,atrito=.992,esfria=.968,some=.975,forca=fz)
        if i>=52: q.append(c.foto(denso=.07,luzk=.04,quente=.12))
    q=laco(q,32); m=(X-Y)//2; q=[np.pad(a,((m,m),(0,0),(0,0))) for a in q]; folha(q,"jato",p)
def coluna(p):   # pilar que sobe rodando (vento, luz, furacão)
    X,Y,Z=104,160,104; c=Caixa(X,Y,Z,23); dx=c.x-X/2; dz=c.z-Z/2; r=np.sqrt(dx**2+dz**2); abre=14+c.y*.13; q=[]
    for i in range(100):
        tb=c.ruido(10,500+i//2); ang=np.arctan2(dx,dz)-i*.32; fios=np.clip(np.sin(ang*3)*1.6-.3+tb*.7,0,2); b=(np.exp(-((r-15)/4)**2)*np.exp(-((c.y-11)/6)**2)*fios).astype(np.float32)
        c.calor=np.maximum(c.calor,b*.9); c.fumo=np.maximum(c.fumo,b*.8); c.fio=np.maximum(c.fio,b*.8)
        an=np.exp(-((r-abre)/9)**2).astype(np.float32); ax=(dz/np.maximum(r,1)).astype(np.float32); az=(-dx/np.maximum(r,1)).astype(np.float32)
        def fz(s,dt): s.u+=an*(ax*2.6-s.u)*.16; s.w+=an*(az*2.6-s.w)*.16; s.v+=an*(1.9-s.v)*.16
        for _ in range(2): c.passo(1.0,sobe=.01,eps=.35,atrito=.995,esfria=.978,some=.978,forca=fz)
        if i>=52: q.append(c.foto(denso=.05,luzk=.03,quente=.075))
    q=laco(q,32); m=(Y-X)//2; q=[np.pad(a,((0,0),(m,m),(0,0))) for a in q]; folha(q,"coluna",p)
def energia(p):   # estouro mágico: braços de energia que saem do meio girando e se desfiam (fino como tinta na água)
    N=320; D=9; c=Caixa(N,N,D,29); dx=c.x-N/2; dy=c.y-N/2; r=np.sqrt(dx**2+dy**2); a=np.arctan2(dy,dx); q=[]; ux=dx/np.maximum(r,1); uy=dy/np.maximum(r,1); c.borda=np.broadcast_to(np.clip(np.minimum(np.minimum(c.x,N-1-c.x),np.minimum(c.y,N-1-c.y))/8,0,1),c.d).astype(np.float32); tb=c.turb(3,26,4)
    for i in range(32):
        g=a-i*.16+r*.012; raios=np.clip(np.sin(g*5+tb*1.5)*1.3+np.sin(g*11+tb*2.4)*.8-.35,0,2.2)
        if i<13: k=1.0 if i<8 else .5; ser=(np.exp(-((r-(17+tb*4))/8)**2)*(.12+raios)*k).astype(np.float32); c.calor+=ser*.85; c.fumo+=ser*.55; c.fio+=ser*raios*.5
        if i<13: emp=np.exp(-((r-22)/14)**2).astype(np.float32); c.u+=(emp*(-uy*1.15)).astype(np.float32); c.v+=(emp*(ux*1.15)).astype(np.float32); c.agita(5+i,30,.42,emp)
        fo=(np.clip((26-r)/14,0,1)*(.30+raios*1.1)*(1.5 if i<6 else .8 if i<13 else 0)).astype(np.float32) if i<13 else None
        for _ in range(2): c.passo(1.0,eps=.42,atrito=.980,esfria=.966,some=.966,fonte=fo); c.w*=0
        q.append(c.foto(denso=.18,luzk=.0,quente=.42))
    folha(q,"energia",p)
if __name__=="__main__":
    t=time.time(); globals()[sys.argv[1]](sys.argv[2] if len(sys.argv)>2 else "assets/vfx"); print("%.0fs"%(time.time()-t))
