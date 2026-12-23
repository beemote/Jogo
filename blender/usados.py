# lista tudo que o mapa e as salas usam (peças do catálogo e desenhos próprios das salas) → blender/usados.json
import json,gzip,glob,re,os
from PIL import Image
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O=os.environ.get('ELYNDRA_2D','/home/user/elyndra-godot')
C=json.load(open(R+'/dados/assets_catalog.json'))['props']; U=set()
for a in glob.glob(R+'/mapa/pedacos/*.gz'):
    for m in re.findall(rb'"id":"([^"]+)"',gzip.open(a).read()): U.add(m.decode())
I=json.load(open(R+'/dados/interiors.json')); U|={k for k in re.findall(r'"([A-Z][A-Za-z0-9_]+)"',json.dumps(I)) if k in C}
for f in('masmorras','bosses','game','fishing','veiculos','missions','quests'):
    p=R+f'/dados/{f}.json'
    if os.path.exists(p): U|={k for k in re.findall(r'"((?:OBJ|DEC)_[A-Za-z0-9_]+)"',open(p).read()) if k in C}
# recursos (tocos, estágios) citados pelo código
for a in glob.glob(R+'/**/*.gd',recursive=True): U|={k for k in re.findall(r'"((?:OBJ|DEC)_[A-Za-z0-9_]+)"',open(a).read()) if k in C}
S={}
for r in I['rooms'].values():
    for s in r.get('sprites',[]):
        if s.get('image') and not s.get('prop'):
            try: w,h=Image.open(O+'/'+s['image']).size
            except Exception: continue
            S['S:'+s['image']]=['S:'+s['image'],s['image'],int(s.get('fw',w)),int(s.get('fh',h))]
json.dump({'props':sorted(U),'salas':sorted(S.values())},open(os.path.dirname(__file__)+'/usados.json','w'),indent=0); print(len(U),len(S))
