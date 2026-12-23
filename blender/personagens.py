# EXPORTA OS PERSONAGENS: python personagens.py <parte> <total> | anims | <regex>   → assets/modelos/chars/<id>.glb e assets/modelos/anim/<família>.glb
import sys,os,json,re
import numpy as np
from ficha import *
import esqueleto as E, malha
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); OC=D+'/assets/modelos/chars'; OA=D+'/assets/modelos/anim'; os.makedirs(OC,exist_ok=True); os.makedirs(OA,exist_ok=True); os.makedirs('indice_partes',exist_ok=True)
GENTE=re.compile(r'^(CHR|NPC)_|GOBLIN|ORC_|VAMPIRO|BOSS_MALGRATH_v|BOSS_MORPHEIA_v')   # quem tem corpo de pessoa; os monstros de corpo próprio seguem a ficha
def fazer(i):
    fam,anim,e,fn,osso=F[i]; malha.limpar()
    if fam=='humano' and GENTE.search(i): return gente(i,anim,e,osso)
    m=Malha(i); fn(m)
    if not m.v: return None
    ob=E.armar(fam,osso); E.vestir(m,ob); nb={b.name for b in ob.data.bones}; fora={b for b in m.vg if b and b not in nb}
    if fora: print('OSSO QUE NÃO EXISTE',i,fora)
    malha.exportar(f'{OC}/{i}.glb',export_skins=True,export_all_influences=False)
    xs=[v[0] for v in m.v]; ys=[v[1] for v in m.v]; zs=[v[2] for v in m.v]
    r={'fam':fam,'esc':round(e,3),'alt':round(max(zs)*e,2),'raio':round(min(max(xs)-min(xs),max(ys)-min(ys))*e/2,2)}
    if anim: r['anim']=anim
    if fam=='humano': r['cab']=round(osso.get('pesc',.88)*e,2)
    return r
def gente(i,anim,e,p):   # pessoa realista (gente_real.py): 1 = 1,75 m; a ficha antiga dizia o tamanho em relação ao herói
    import gente_real as GR
    g=GR.humano_real(i,p); g.objeto(); malha.exportar(f'{OC}/{i}.glb',export_skins=True,export_all_influences=False,export_normals=True); V=np.concatenate([np.array(x['v'])[:,:3] for x in g.partes]); ek=1+(e-1)*.8
    r={'fam':'gente','esc':round(ek,3),'alt':round(g.alto*ek,2),'raio':round(.34*ek,2),'cab':round(g.J['neck01'][2]*ek,2)}
    if anim: r['anim']=anim
    return r
def anims():
    d={}
    for fam in E.ANIM:
        malha.limpar(); ob=E.armar(fam,{}); d[fam]=E.animar(ob,fam); malha.exportar(f'{OA}/{fam}.glb',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=False,export_optimize_animation_size=True)
    return d
a=sys.argv[1:]
if a[0]=='anims': json.dump({'familias':anims()},open('indice_partes/anims.json','w'))
else:
    L=list(F)[int(a[0])::int(a[1])] if len(a)==2 else [i for i in F if re.search(a[0],i)]; R={}
    for i in L:
        try: R[i]=fazer(i)
        except Exception as x: import traceback; print('ERRO',i,repr(x),traceback.extract_tb(x.__traceback__)[-1].line[:200], traceback.extract_tb(x.__traceback__)[-1].lineno)
    json.dump({'personagens':R},open(f'indice_partes/p{a[0]}.json' if len(a)==2 else 'indice_partes/pr.json','w'))
