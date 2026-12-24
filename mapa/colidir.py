#!/usr/bin/env python3
"""COLISÃO DO MAPA PELA FORMA DOS MODELOS 3D. Lê dados/pegadas.json (testes/pegadas.gd) e grava em cada pedaço do mapa:
  COL0 = a colisão antiga (só uma faixa de 1 casa por peça) · CB = o que não vem de peça (água, barranco, muro do terreno) → jogador bate nisso + nas formas exatas
  COL  = CB + casas tampadas pelas formas → monstros, teleporte e servidor.
Uso: python3 mapa/colidir.py          (depois confere sozinho se alguma porta ou NPC ficou trancado)"""
import json,gzip,glob,base64,collections,os,sys,time
from multiprocessing import Pool
A=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T=32; CH=32
C=json.load(open(A+'/dados/assets_catalog.json'))['props']; P=json.load(open(A+'/dados/pegadas.json')); LIVRE=set(json.load(open(A+'/dados/pegadas_livres.json'))) if os.path.exists(A+'/dados/pegadas_livres.json') else set()
def b8(s): return bytearray(base64.b64decode(s)) if s else bytearray(CH*CH)
def formas(p):   # formas da peça em metros do mundo
    f=P.get(p['id'])
    if not f or p.get('oid') in LIVRE: return
    c=C.get(p['id'],{}); e=(p['s']/(c.get('scale') or 1)) if p.get('s') else 1; x,y=p['x']/T,p['y']/T
    for a,b,r in f.get('c',()): yield ('c',x+a*e,y+b*e,r*e)
    for a,b,c_,d in f.get('r',()): yield ('r',x+a*e,y+b*e,x+c_*e,y+d*e)
def caixa(q): return (q[1]-q[3],q[2]-q[3],q[1]+q[3],q[2]+q[3]) if q[0]=='c' else q[1:]
def dentro(q,x,y,folga=0.): 
    if q[0]=='c': return (x-q[1])**2+(y-q[2])**2<(q[3]+folga)**2
    return q[1]-folga<x<q[3]+folga and q[2]-folga<y<q[4]+folga
def bases(lista):
    out=[]
    for f in lista:
        d=json.load(gzip.open(f)); fs=[]
        for k,c in d['pedacos'].items():
            cx,cy=map(int,k.split(',')); col=b8(c.get('COL0') or c.get('COL')); base=bytearray(col)
            for p in c.get('props',[]):
                g=C.get(p['id'],{})
                if (g.get('collide') or 'NOB_38' in p['id']) and p['id'] in P:   # a fonte do castelo tinha 5 casas marcadas à mão
                    fonte='NOB_38' in p['id']; tx,ty=int(p['x']//T)-cx*CH,int(p['y']//T)-cy*CH-(2 if fonte else 0); w=5 if fonte else (g.get('footprint') or [1])[0]
                    for a in range(w):
                        x=tx-(w>>1)+a
                        if 0<=x<CH and 0<=ty<CH: base[ty*CH+x]=0
                fs+=list(formas(p))
            out.append((k,bytes(col),bytes(base)))
        out.append((None,fs,None))
    return out
def gravar(a):
    f,tam=a; d=json.load(gzip.open(f)); n=0
    for k,c in d['pedacos'].items():
        if k not in tam: continue
        col0,base,novo=tam[k]; c['COL0']=base64.b64encode(col0).decode(); c['CB']=base64.b64encode(base).decode(); c['COL']=base64.b64encode(novo).decode(); n+=1
    with open(f,'wb') as o: o.write(gzip.compress(json.dumps(d,ensure_ascii=False,separators=(',',':')).encode(),9,mtime=0))
    return n
if __name__=='__main__':
    t=time.time(); L=sorted(glob.glob(A+'/mapa/pedacos/*.gz')); base={}; velho={}; FS=[]
    with Pool(4) as po:
        for r in po.imap_unordered(bases,[L[i::16] for i in range(16)]):
            for k,a,b in r:
                if k is None: FS+=a
                else: velho[k]=a; base[k]=bytearray(b)
        # casas tampadas
        cob=collections.defaultdict(int); PT=[(i+.5)/4 for i in range(4)]; porcasa=collections.defaultdict(list)
        for q in FS:
            x0,y0,x1,y1=caixa(q)
            if q[0]=='c' and q[3]>.2: cob[int(q[1]),int(q[2])]=0xffff   # tronco/poste/pedra: a casa do meio barra sempre
            for ty in range(int(y0),int(y1)+1):
                for tx in range(int(x0),int(x1)+1):
                    m=0
                    for i,v in enumerate(PT):
                        for j,u in enumerate(PT):
                            if dentro(q,tx+u,ty+v): m|=1<<(i*4+j)
                    porcasa[tx,ty].append(q)
                    if m: cob[tx,ty]|=m
        novo={k:bytearray(b) for k,b in base.items()}
        for (tx,ty),m in cob.items():
            if bin(m).count('1')>=6:
                k=f'{tx//CH},{ty//CH}'
                if k in novo: novo[k][(ty%CH)*CH+tx%CH]=1
        s=lambda d:sum(sum(1 for z in v if z) for v in d.values()); print('formas',len(FS),'| casas que barram: antes',s(velho),'terreno',s(base),'agora',s(novo),round(time.time()-t,1),'s')
        idx={k:(velho[k],bytes(base[k]),bytes(novo[k])) for k in base}
        def do(f):
            _,bx,by=os.path.basename(f)[:-8].split('_'); bx,by=int(bx),int(by); return {f'{x},{y}':idx[f'{x},{y}'] for x in range(bx*8,bx*8+8) for y in range(by*8,by*8+8) if f'{x},{y}' in idx}
        npcs=[n for r in [json.load(gzip.open(f))['pedacos'] for f in L] for c in r.values() for n in c.get('npcs',[])]
        if '--so-conferir' not in sys.argv: print('pedaços gravados',sum(po.map(gravar,[(f,do(f)) for f in L])))
    # ---- alguém ficou trancado? meia casa por passo, com o corpo do herói (14×10 px)
    def bl(d,tx,ty):
        c=d.get(f'{tx//CH},{ty//CH}'); return True if c is None else c[(ty%CH)*CH+tx%CH]!=0
    G=4
    def livre(x,y,novo_):
        X,Y=(x+.5)/G,(y+.5)/G
        for dx in(-.2,.2):
            for dy in(-.14,.14):
                if bl(base if novo_ else velho,int(X+dx),int(Y+dy)): return False
        if novo_:
            for q in porcasa.get((int(X),int(Y)),()):
                if dentro(q,X,Y,.18): return False
        return True
    R=26*G; ruim=[]
    def solto(px,py,novo_,perto):   # de algum ponto perto dá para sair a 26 casas de distância?
        ini=[(int(px*G)+i,int(py*G)+j) for i in range(-perto*G,perto*G+1) for j in range(-perto*G,perto*G+1) if i*i+j*j<=(perto*G)**2]; vis=set(); cx,cy=int(px*G),int(py*G)
        for a in sorted(ini,key=lambda a:(a[0]-cx)**2+(a[1]-cy)**2):
            if a in vis or not livre(*a,novo_): continue
            pi=[a]; vis.add(a)
            while pi:
                x,y=pi.pop()
                if abs(x-cx)>=R or abs(y-cy)>=R: return True
                for b in((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
                    if b not in vis and livre(*b,novo_): vis.add(b); pi.append(b)
        return False
    for n in npcs:
        if n.get('decor') or n.get('top'): continue
        x,y=n['x']/T,n['y']/T
        if not solto(x,y,True,2): ruim.append((n.get('oid'),n.get('label'),round(x),round(y),'antes dava' if solto(x,y,False,2) else 'antes também não'))
    print('NPCs e portas conferidos',len(npcs),'| trancados:',len(ruim)); [print('  ',r) for r in ruim[:40]]; print(round(time.time()-t,1),'s')
