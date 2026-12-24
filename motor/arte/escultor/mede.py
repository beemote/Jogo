import sys,glob,numpy as np
from PIL import Image
def m(fs):
    r=[]
    for f in fs:
        a=np.asarray(Image.open(f).convert('RGB').resize((640,360)),float)/255; l=a@[.2126,.7152,.0722]; mx=a.max(2);mn=a.min(2); s=(mx-mn)/(mx+1e-4)
        p=np.percentile(l,[5,25,50,75,95,99]); esc=l<p[1]; cl=l>p[3]
        g=np.abs(np.diff(l,axis=1)).mean()
        r.append(list(p)+[s[(l>.05)].mean() if (l>.05).any() else 0,g]+list(a[esc].mean(0))+list(a[cl].mean(0)))
    return np.mean(r,0)
print('%-24s p5   p25  p50  p75  p95  p99 | sat  detalhe | sombra RGB        | luz RGB'%'')
for k in sys.argv[1:]:
    n,g=k.split('=',1); v=m(sorted(glob.glob(g))); print('%-24s'%n,' '.join('%.2f'%x for x in v[:6]),'| %.2f %.3f |'%(v[6],v[7]),' '.join('%.2f'%x for x in v[8:11]),'|',' '.join('%.2f'%x for x in v[11:14]))
