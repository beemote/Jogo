# TEXTURAS PINTADAS: transforma as fotos livres (Poly Haven, CC0 — baixar_ph.py) em pintura de pincel largo (filtro de Kuwahara) e monta as folhas
# assets/pintado/chao_c.jpg e peca_c.jpg (4×4 quadros de 512; o Godot lê como Texture2DArray). A ordem dos quadros é a de CHAO e PECA.
import os,sys,numpy as np
from PIL import Image,ImageFilter
P=os.environ.get('PH','/home/user/ferramentas/real/ph'); O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','pintado'); os.makedirs(O,exist_ok=True); N=512
def box(a,r):   # média em quadrado (dá a volta na borda: continua sem emenda)
    for ax in(0,1):
        c=np.cumsum(np.concatenate([np.take(a,range(-r-1,0),ax),a,np.take(a,range(0,r),ax)],ax),ax,dtype=np.float64); n=a.shape[ax]; a=(np.take(c,range(2*r+1,n+2*r+1),ax)-np.take(c,range(0,n),ax))/(2*r+1)
    return a
def kuwahara(a,r):
    l=a.mean(2); h=r//2; m=box(a,h); v=box((l*l)[...,None],h)[...,0]-box(l[...,None],h)[...,0]**2; M=[];V=[]
    for dy in(-h,0,h):
        for dx in(-h,0,h):
            if dx or dy: M.append(np.roll(m,(dy,dx),(0,1))); V.append(np.roll(v,(dy,dx),(0,1)))
    M=np.stack(M); W=1/(np.stack(V)+1e-5)**2; W/=W.sum(0); return (M*W[...,None]).sum(0)
def cor(h): return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
def quadro(nome,rep,r,alvo,contr,croma,girar=0):   # rep: quantas vezes a foto cabe no quadro; alvo: cor média pintada
    im=Image.open(f'{P}/{nome}/Diffuse.jpg').convert('RGB'); k=N//rep; r=r*N//512; im=im.resize((k,k),Image.LANCZOS); a=np.tile(np.asarray(im,np.float64)/255,(rep,rep,1))
    if girar: a=np.rot90(a).copy()
    baixo=box(box(a,60),60); a=a-baixo+a.mean((0,1))   # tira mancha grande (não aparece a repetição)
    a=kuwahara(a,r); a=kuwahara(a,max(4,r//2)); m=a.mean((0,1)); l=a.mean(2,keepdims=True); d=(l-l.mean()); s=max(.02,d.std()); T=cor(alvo)
    c=T*(1+contr*d/s)+croma*(a-l-(m-m.mean())); q=kuwahara(np.clip(c,0,1),4); g=q.mean(2); e=np.clip((np.roll(g,-2,0)-np.roll(g,2,0))*.9,-.10,.12)   # luz de pincel na beirada de cima
    return np.clip(q-e[...,None],0,1)
#        foto                    rep  pincel  cor      contraste croma
CHAO=[('leafy_grass',1,16,'#8a9440',.055,.30),('forrest_ground_01',1,16,'#66803a',.07,.28),('park_dirt',1,16,'#b08a55',.09,.35),('coast_sand_01',1,18,'#d9b679',.06,.3),
 ('red_sand',1,14,'#dd9a58',.10,.3),('cobblestone_floor_08',1,8,'#c2a677',.13,.25),('rocky_terrain',1,12,'#94866f',.14,.35),('snow_02',1,18,'#dfe8f4',.05,.3),
 ('brown_mud_leaves_01',1,14,'#66683c',.10,.35),('mud_cracked_dry_03',1,10,'#8c7a66',.12,.3),('burned_ground_01',1,14,'#4c4148',.13,.3),('aerial_rocks_02',1,12,'#7f8a6a',.14,.4),
 ('monastery_stone_floor',1,8,'#bfa070',.13,.3),('farm_soil',1,12,'#7a5434',.14,.3),('coast_sand_rocks_02',1,14,'#5c4d68',.10,.3),('lichen_rock',1,12,'#5b5a70',.16,.4)]
PECA=[('plastered_wall_04',1,20,'#808080',.03,.1),('weathered_planks',1,8,'#808080',.16,.2),('old_wood_floor',1,8,'#808080',.12,.2),('white_plaster_02',1,22,'#808080',.06,.2),
 ('castle_wall_slates',1,8,'#808080',.15,.25),('rock_face_03',1,16,'#808080',.14,.25),('clay_roof_tiles_02',1,7,'#808080',.15,.2),('reed_roof_04',1,7,'#808080',.16,.2),
 ('bark_brown_02',1,9,'#808080',.17,.25),('rusty_metal_02',1,16,'#808080',.07,.05),('hessian_230',1,12,'#808080',.04,.1),('brown_leather',1,14,'#808080',.06,.1),
 ('castle_brick_07',1,7,'#808080',.15,.2),('grey_roof_tiles_02',1,7,'#808080',.13,.2),('marble_01',1,10,'#808080',.09,.15),('leafy_grass',1,12,'#808080',.12,.3)]
def folha(L,arq):
    from concurrent.futures import ProcessPoolExecutor
    global N; N=1024 if arq=='chao_c.jpg' else 512   # o chão tem o dobro de detalhe
    W=Image.new('RGB',(4*N,4*N))
    with ProcessPoolExecutor(3) as ex:
        for i,a in enumerate(ex.map(_q,L)): W.paste(Image.fromarray((a*255).astype(np.uint8)),((i%4)*N,(i//4)*N))
    W.save(f'{O}/{arq}',quality=92); print(arq)
def _q(a):
    import pintar_chao as T
    M={'leafy_grass':lambda:T.relva(1024,3,'#66702e','#7f8a38','#a0a44a','#c3bd5c',9000,'#c9a85a'),'forrest_ground_01':lambda:T.relva(1024,5,'#44592c','#5a7434','#7b8e40','#9bab4c',8200,None,140),
     'park_dirt':lambda:T.terra(1024,7,'#8f6b45','#a98357','#c39f6e','#a99a88',210),'cobblestone_floor_08':lambda:T.lajes(1024,11,9,['#c6ab7c','#b89d72','#cdb68b','#aa9474'],'#7d6242',1.,.30),
     'monastery_stone_floor':lambda:T.lajes(1024,6,12,['#cbb184','#c2a678','#d3bc92','#b99f74'],'#80663f',1.,.45)}
    if a[0] in M and N==1024: return M[a[0]]()
    return quadro(*a)
def ids():   # assets/chao/*.png (cores dos ladrilhos) → assets/pintado/id_*.png: qual pintura do chão vai em cada ponto (vermelho = número × 16)
    import glob,colorsys
    G={'floresta':1,'campo':0,'pantano':8,'relevo':0,'praia':0,'neve':0}
    for f in glob.glob(os.path.join(O,'..','chao','*.png')):
        n=os.path.basename(f)[:-4]; a=np.asarray(Image.open(f).convert('RGBA')); o=np.zeros_like(a); cache={}
        for y,x in np.argwhere(a[...,3]>90):
            c=tuple(int(v) for v in a[y,x,:3]); k=cache.get(c)
            if k is None:
                h,t,v=colorsys.rgb_to_hsv(*[q/255 for q in c])
                if n[:4]=='est_': k={'est_Road1':5,'est_Road3':5,'est_Road4':12,'est_Road5':12}[n[:9]]
                elif n=='estrada': k=12 if v>.72 and h<.2 else 5 if h>.4 or t<.25 else 2
                elif n=='cidade': k=5 if h>.4 else 12
                elif .17<h<.45 and t>.25: k=G.get(n,1)
                elif n in('mortos','vulcao','amaldicoada','rochoso','deserto'): k={'mortos':15,'vulcao':10,'amaldicoada':14 if h>.9 or h<.05 or v<.4 else 9,'rochoso':11 if t<.3 else 6,'deserto':4 if v>.62 else 2}[n]
                elif h>.45 and t<.45 and v>.6: k=7
                elif t<.22 and v>.8: k=7
                elif n=='relevo' and v<.36: k=15
                elif v>.74 and h<.2: k=4 if n=='relevo' else 3 if n=='praia' else 2
                elif v<.36: k=6
                else: k=6 if n=='neve' else 13 if n=='pantano' else 2
                cache[c]=k
            o[y,x]=(k*16+8,0,0,255)
        Image.fromarray(o).save(f'{O}/id_{n}.png')
if __name__=='__main__': ids(); folha(CHAO,'chao_c.jpg'); folha(PECA,'peca_c.jpg')
