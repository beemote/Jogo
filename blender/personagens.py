# EXPORTA OS PERSONAGENS: python personagens.py <parte> <total> | anims | <regex>   → assets/modelos/chars/<id>.glb e assets/modelos/anim/<família>.glb
import sys,os,json,re
import numpy as np
from ficha import *
import esqueleto as E, malha, escultura as ES
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); OC=os.environ.get('SAI') or D+'/assets/modelos/chars'; OA=D+'/assets/modelos/anim'; os.makedirs(OC,exist_ok=True); os.makedirs(OA,exist_ok=True); os.makedirs('indice_partes',exist_ok=True)
GENTE=re.compile(r'^(CHR|NPC)_|GOBLIN|ORC_|VAMPIRO|BOSS_MALGRATH_v|BOSS_MORPHEIA_v')   # quem tem corpo de pessoa; os monstros de corpo próprio seguem a ficha
VIVOS={'quad':{},'ave':dict(faces=3400,junta=.06),'aranha':dict(junta=.03),'peixe':dict(faces=1800),'humano':dict(faces=6500,junta=.045),'voa':dict(faces=5200,junta=.03),'planta':dict(junta=.04),'gosma':dict(faces=3000,junta=.09),'veiculo':dict(faces=4200,junta=.03)}   # quem é esculpido (escultura.py)
def fazer(i):
    fam,anim,e,fn,osso=F[i]; malha.limpar()
    if fam=='humano' and GENTE.search(i): return gente(i,anim,e,osso)
    if fam=='humano' and 'pele' in osso: e*=1.15   # a cabeça nova é menor: cresce o corpo para a altura continuar a mesma
    m=Malha(i); fn(m)
    if not m.v: return None
    ob=E.armar(fam,osso)
    if fam in VIVOS: ES.esculpir(m,ob,i,**VIVOS[fam])
    else: E.vestir(m,ob)
    nb={b.name for b in ob.data.bones}; fora={b for b in m.vg if b and b not in nb}
    if fora: print('OSSO QUE NÃO EXISTE',i,fora)
    malha.exportar(f'{OC}/{i}.glb',export_skins=True,export_all_influences=False,export_normals=fam in VIVOS)
    xs=[v[0] for v in m.v]; ys=[v[1] for v in m.v]; zs=[v[2] for v in m.v]
    r={'fam':fam,'esc':round(e,3),'alt':round(max(zs)*e,2),'raio':round(min(max(xs)-min(xs),max(ys)-min(ys))*e/2,2)}
    if anim: r['anim']=anim
    if fam=='humano': r['cab']=round(osso.get('pesc',.88)*e,2)
    return r
def gente(i,anim,e,p):   # pessoa realista (gente_real.py): 1 = 1,75 m; a ficha antiga dizia o tamanho em relação ao herói
    import gente_real as GR, conjuntos
    est=conjuntos.de(i,p) or {}
    g=GR.humano_real(i,p); g.objeto(); malha.exportar(f'{OC}/{i}.glb',export_skins=True,export_all_influences=False,export_normals=True); V=np.concatenate([np.array(x['v'])[:,:3] for x in g.partes]); ek=1+(e-1)*.8
    r={'fam':'gente','esc':round(ek,3),'alt':round(g.alto*ek,2),'raio':round(.34*ek,2),'cab':round(g.J['neck01'][2]*ek,2)}
    a=(p.get('arma') or ('',))[0]; a2=(p.get('arma2') or ('',))[0]; j='h' if a in('lanca','tridente','alabarda','foice','cajado','vara') else 'e' if a in('espada','espadao','cimitarra','adaga','serrada','osso','bastarda','machado','martelo','picareta','clava') else ''; pn=('c' if (est.get('capa') if est else p.get('capa')) else '')+(('ft' if est['tipo'] in('placa','pano') or est.get('comp') is not None or est['tipo']=='couro' else '') if est else (p.get('panos_') or ''))   # jeito de carregar a arma e panos soltos (corpo_vivo.gd)
    if j: r['jeito']=j
    if pn: r['pano']=pn
    if anim: r['anim']=anim
    return r
def anims():
    d={}
    for fam in E.ANIM:
        malha.limpar(); ob=E.armar(fam,{}); d[fam]=E.animar(ob,fam); fam in ('gente','humano') and d[fam].update({'_passos':E.golpes.passos(E.ossos_gente({}))}); malha.exportar(f'{OA}/{fam}.glb',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=False,export_optimize_animation_size=True)
    return d
a=sys.argv[1:]
if a[0]=='anims': json.dump({'familias':anims()},open('indice_partes/anims.json','w'))
else:
    L=list(F)[int(a[0])::int(a[1])] if len(a)==2 else [i for i in F if re.search(a[0],i)]; L=L[int(a[1])::int(a[2])] if len(a)==3 else L; R={}
    for i in L:
        try: R[i]=fazer(i)
        except Exception as x: import traceback; print('ERRO',i,repr(x),traceback.extract_tb(x.__traceback__)[-1].line[:200], traceback.extract_tb(x.__traceback__)[-1].lineno)
    json.dump({'personagens':R},open(f'indice_partes/p{a[0]}.json' if len(a)==2 else f'indice_partes/pr{a[1] if len(a)==3 else 0}.json','w'))
