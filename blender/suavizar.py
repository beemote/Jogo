# LUZ REDONDA: calcula a normal de cada vértice (faces vizinhas a menos de 52° viram uma curva só; quina de verdade continua quina) e grava no .glb.
# Sem isto a luz sai por face e tudo parece low-poly.   python suavizar.py arquivo.glb…   (só mexe nos que ainda não têm)
import sys,json,struct,numpy as np
from multiprocessing import Pool
T={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}; COS=np.cos(np.radians(52))
def suave(P,I):
    F=I.reshape(-1,3); A=P[F[:,1]]-P[F[:,0]]; fn=np.cross(A,P[F[:,2]]-P[F[:,0]]).astype(np.float64); ar=np.linalg.norm(fn,axis=1); u=fn/np.maximum(ar,1e-12)[:,None]
    K=np.round(P*1000).astype(np.int64); _,pid=np.unique(K,axis=0,return_inverse=True); pid=pid.ravel(); c=pid[F].ravel(); fc=np.repeat(np.arange(len(F)),3); o=np.argsort(c,kind='stable'); cs=c[o]; ini=np.searchsorted(cs,np.arange(pid.max()+2)); tam=np.diff(ini)
    out=np.zeros((len(P),3)); vert=F.ravel()
    # pares (canto i, canto j) no mesmo ponto
    t=tam[c]; rep=np.repeat(np.arange(len(c)),np.minimum(t,64)); des=np.arange(len(rep))-np.repeat(np.concatenate([[0],np.cumsum(np.minimum(t,64))[:-1]]),np.minimum(t,64)); j=o[ini[c[rep]]+des]
    for a in range(0,len(rep),4_000_000):
        r=rep[a:a+4_000_000]; q=j[a:a+4_000_000]; f1,f2=fc[r],fc[q]; ok=(u[f1]*u[f2]).sum(1)>COS; r,f2=r[ok],f2[ok]
        for k in range(3): out[:,k]+=np.bincount(vert[r],u[f2,k]*np.minimum(ar[f2],.5),len(P))
    l=np.linalg.norm(out,axis=1); out[l<1e-9]=(0,1,0); return (out/np.maximum(l,1e-9)[:,None]).astype(np.float32)
def fazer(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); B=bytearray(b[28+n:]); mexeu=0
    def ler(i):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; c=N[a['type']]; d=T[a['componentType']]; of=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0)
        if st and st!=c*np.dtype(d).itemsize: return np.ndarray((a['count'],c),d,bytes(B),of,(st,np.dtype(d).itemsize)).copy()
        return np.frombuffer(bytes(B[of:of+a['count']*c*np.dtype(d).itemsize]),d).reshape(-1,c).copy()
    for m in g.get('meshes',[]):
        for p in m['primitives']:
            if 'NORMAL' in p['attributes'] or p.get('mode',4)!=4: continue
            P=ler(p['attributes']['POSITION']); I=ler(p['indices']).ravel().astype(np.int64) if 'indices' in p else np.arange(len(P)); nn=np.round(suave(P,I)*127).clip(-127,127).astype(np.int8); nn=np.concatenate([nn,np.zeros((len(nn),1),np.int8)],1)
            while len(B)%4: B.append(0)
            g['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':nn.nbytes,'byteStride':4,'target':34962}); g['accessors'].append({'bufferView':len(g['bufferViews'])-1,'componentType':5120,'normalized':True,'count':len(P),'type':'VEC3'}); p['attributes']['NORMAL']=len(g['accessors'])-1; B+=nn.tobytes(); mexeu+=1
    if not mexeu: return 0
    while len(B)%4: B.append(0)
    g['buffers'][0]['byteLength']=len(B); ex=set(g.get('extensionsUsed',[]))|{'KHR_mesh_quantization'}; g['extensionsUsed']=sorted(ex); j=json.dumps(g,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
    open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(B))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(B),0x004E4942)+bytes(B)); return mexeu
if __name__=='__main__':
    with Pool(4) as p: print(sum(p.map(fazer,sys.argv[1:],1)),'malhas com luz redonda')
