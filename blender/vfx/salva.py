import json
# grava dados/vfx.json no formato do arquivo (um efeito/habilidade por linha)
def ler(): return json.load(open('dados/vfx.json'))
def gravar(V):
    j=lambda o: json.dumps(o,ensure_ascii=False,separators=(',',':')); L=[]
    for k,v in V.items(): L.append(j(k)+':'+(('{\n'+',\n'.join(j(a)+':'+j(b) for a,b in v.items())+'\n}') if isinstance(v,dict) else j(v)))
    open('dados/vfx.json','w').write('{\n'+',\n'.join(L)+'\n}\n')
