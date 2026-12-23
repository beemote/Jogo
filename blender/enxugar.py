# ENXUGA OS .glb: cor e peso dos ossos em 8 bits, medidas arredondadas (meio milímetro) → arquivos bem menores, mesma aparência.   python enxugar.py arquivo.glb…
import sys,json,struct,numpy as np
T={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def enxugar(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); B=b[28+n:]
    if g.get('extras',{}).get('enxuto'): return
    uso={}
    for m in g.get('meshes',[]):
        for p in m['primitives']:
            for k,a in p['attributes'].items(): uso[a]=k
    img={i['bufferView'] for i in g.get('images',[]) if 'bufferView' in i}; o=bytearray(); bv=[]
    for i in sorted(img): pass
    for i,a in enumerate(g['accessors']):
        if 'bufferView' not in a: continue
        v=g['bufferViews'][a['bufferView']]; c=N[a['type']]; d=T[a['componentType']]; x=np.frombuffer(B,d,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c).copy(); k=uso.get(i,''); q={}
        if k[:5]=='COLOR':
            if d==np.float32: x=np.clip(np.round(x*255),0,255).astype(np.uint8)
            elif d==np.uint16: x=np.round(x/257).astype(np.uint8)
            a['componentType']=5121; a['normalized']=True
        elif k[:7]=='WEIGHTS' and d==np.float32:
            y=np.round(x*255); y[np.arange(len(y)),y.argmax(1)]+=255-y.sum(1); x=np.clip(y,0,255).astype(np.uint8); a['componentType']=5121; a['normalized']=True
        elif k=='POSITION': x=np.round(x*2048)/2048; x=x.astype(np.float32); a['min']=[float(t) for t in x.min(0)]; a['max']=[float(t) for t in x.max(0)]
        elif k=='NORMAL': y=np.round(x*127)/127; y/=np.maximum(np.linalg.norm(y,axis=1,keepdims=True),1e-6); x=y.astype(np.float32)
        elif k[:8]=='TEXCOORD': x=(np.round(x*4096)/4096).astype(np.float32)
        while len(o)%4: o.append(0)
        q={'buffer':0,'byteOffset':len(o),'byteLength':x.nbytes}
        if 'target' in v: q['target']=v['target']
        if k and x.itemsize*x.shape[1]%4: q['byteStride']=4*((x.itemsize*x.shape[1]+3)//4)
        o+=x.tobytes(); a['bufferView']=len(bv); a.pop('byteOffset',None); bv.append(q)
    if img: raise SystemExit('tem imagem dentro: '+f)
    while len(o)%4: o.append(0)
    g['bufferViews']=bv; g['buffers']=[{'byteLength':len(o)}]; g['extras']={'enxuto':1}; j=json.dumps(g,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
    open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(o))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(o),0x004E4942)+bytes(o))
if __name__=='__main__':
    for f in sys.argv[1:]: enxugar(f)
