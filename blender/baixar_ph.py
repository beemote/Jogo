# BAIXA DO POLY HAVEN (tudo CC0, livre para uso comercial): python3 baixar_ph.py tex|mod nome…   → /home/user/ferramentas/real/ph/<nome>/
import sys,json,os,urllib.request,concurrent.futures as cf,hashlib
D=os.environ.get('PH','/home/user/ferramentas/real/ph'); UA={'User-Agent':'Mozilla/5.0 (game asset fetch)'}
def pega(u):
    for k in range(3):
        try: return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
        except Exception as x: e=x
    raise e
def baixa(a):
    u,p,md=a
    if os.path.exists(p) and hashlib.md5(open(p,'rb').read()).hexdigest()==md: return 0
    b=pega(u); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(b); return len(b)
def lista(t,n):
    f=json.loads(pega('https://api.polyhaven.com/files/'+n)); L=[]
    if t=='tex':
        for m in('Diffuse','nor_gl','arm','Rough','AO','Displacement'):
            if m in f and '1k' in f[m] and 'jpg' in f[m]['1k'] and not(m in('Rough','AO') and 'arm' in f): x=f[m]['1k']['jpg']; L.append((x['url'],f'{D}/{n}/{m}.jpg',x['md5']))
    else:
        r='1k'; x=f['gltf'][r]['gltf']; L.append((x['url'],f'{D}/{n}/{n}.gltf',x['md5'])); L+=[(v['url'],f'{D}/{n}/{k}',v['md5']) for k,v in x['include'].items()]
    return L
t,N=sys.argv[1],sys.argv[2:]
with cf.ThreadPoolExecutor(8) as ex:
    L=[]
    for n,r in zip(N,ex.map(lambda n:_t(n),N)) if False else [(n,None) for n in N]: pass
    fs={ex.submit(lista,t,n):n for n in N}
    for f in cf.as_completed(fs):
        try: L+=f.result()
        except Exception as e: print('FALHOU',fs[f],e)
    tot=0
    for f in cf.as_completed([ex.submit(baixa,a) for a in L]):
        try: tot+=f.result()
        except Exception as e: print('ERRO',e)
print(t,len(L),'arquivos',tot//1000000,'MB')
