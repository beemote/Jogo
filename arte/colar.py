import sys; from PIL import Image
L=sys.argv[3:]; c=int(sys.argv[2]); I=[Image.open(f).convert('RGB') for f in L]; w,h=I[0].size
W=Image.new('RGB',(w*c,h*((len(I)+c-1)//c))); [W.paste(i,(w*(k%c),h*(k//c))) for k,i in enumerate(I)]; W.save(sys.argv[1])
