# LIVRO DO BESTIÁRIO: as folhas pequenas (302×207) viram pintura lisa 4× maior; as animações, 2×. Rodar uma vez só (não mexe nas prontas).
import glob,os
from PIL import Image
from pintar_icones import pinta
for f in glob.glob(os.path.dirname(os.path.abspath(__file__))+'/../assets/ui/bestiario/*.png'):
    im=Image.open(f).convert('RGBA'); w,h=im.size
    if w==1088:
        o=Image.new('RGBA',(w*2,h*2))
        for y in range(0,h,272):
            for x in range(0,w,272): o.paste(pinta(im.crop((x,y,x+272,y+272)),544),(x*2,y*2))
        o.save(f,optimize=True)
    elif w<=302 and not (w%4==0 and h%4==0 and im.getcolors(9999) is None): pinta(im,max(w,h)*4).save(f,optimize=True)
