# CORES TIRADAS DO DESENHO ORIGINAL: lê o PNG da peça (repositório do jogo 2D, só leitura) e devolve as cores que mandam nele.
# Depois de gerado, o resultado fica guardado em blender/cores.json — o Blender não precisa mais do jogo 2D para refazer os modelos.
import json,os,colorsys
AQUI=os.path.dirname(os.path.abspath(__file__)); ORIG=os.environ.get('ELYNDRA_2D','/home/user/elyndra-godot')
ARQ=os.path.join(AQUI,'cores.json'); _c=json.load(open(ARQ)) if os.path.exists(ARQ) else {}
def _px(img):
    from PIL import Image
    im=Image.open(os.path.join(ORIG,img)).convert('RGBA'); return im
def ler(img,caixa=None):
    k=img+(str(list(caixa)) if caixa else '')
    if k in _c: return _c[k]
    from PIL import Image
    try: im=_px(img)
    except Exception: _c[k]=[[1,[128,128,128],.5]]; return _c[k]
    if caixa: im=im.crop(caixa)
    px=[(x,y,im.getpixel((x,y))) for y in range(0,im.height) for x in range(0,im.width)]
    px=[(x,y,p) for x,y,p in px if p[3]>200]
    if not px: _c[k]=[[1,[60,60,60],.5]]; return _c[k]
    q=Image.new('RGB',(len(px),1)); q.putdata([p[:3] for *_,p in px]); q=q.quantize(12,method=0,kmeans=1)
    pal=q.getpalette(); idx=list(q.getdata()); ac={}
    for (x,y,p),i in zip(px,idx): a=ac.setdefault(i,[0,0]); a[0]+=1; a[1]+=y/max(1,im.height)
    _c[k]=sorted([[round(n/len(px),4),pal[i*3:i*3+3],round(sy/n,3)] for i,(n,sy) in ac.items()],reverse=True); return _c[k]
def salvar(): json.dump(_c,open(ARQ,'w'),separators=(',',':'))
def hsv(c): return colorsys.rgb_to_hsv(*(x/255 for x in c))
class Paleta:
    def __init__(s,img,caixa=None): s.l=ler(img,caixa)
    def f(s,cond,padrao,claro=.6):   # cor que atende a condição: média pesada, puxando para as mais claras
        l=[(n,c) for n,c,_ in s.l if cond(*hsv(c))]
        if not l: return hexa(padrao) if isinstance(padrao,str) else padrao
        l.sort(key=lambda t:-sum(t[1])); tot=sum(n for n,_ in l); ac=0; w=0; out=[0,0,0]
        for n,c in l:
            if ac>tot*claro and w: break
            ac+=n; w+=n; out=[o+n*x for o,x in zip(out,c)]
        return tuple(o/w for o in out)
    def frac(s,cond): return sum(n for n,c,_ in s.l if cond(*hsv(c)))
    def verde(s,p='#4c8c3c'): return s.f(lambda h,sa,v:.17<h<.5 and sa>.2 and v>.2,p)
    def marrom(s,p='#7a4a2c'): return s.f(lambda h,sa,v:(h<.12 or h>.96) and .2<sa<.85 and .2<v<.8,p)
    def geral(s,p='#808080'): return s.f(lambda h,sa,v:v>.28,p,.7)
    def clara(s,p='#c0c0c0'): return s.f(lambda h,sa,v:v>.28,p,.2)
    def viva(s,p='#c04040'):
        l=[(n*(hsv(c)[1]**2)*hsv(c)[2],c) for n,c,_ in s.l]; m=max(l); return tuple(m[1]) if m[0]>0 else hexa(p)
def hexa(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16) for i in (0,2,4))
