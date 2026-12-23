import sys; from PIL import Image
o,c=sys.argv[1],int(sys.argv[2]); L=sys.argv[3:]; w=1920//c; h=w*9//16; W=Image.new('RGB',(1920,h*((len(L)+c-1)//c)))
for i,n in enumerate(L): W.paste(Image.open(n).convert('RGB').resize((w,h),Image.LANCZOS),(w*(i%c),h*(i//c)))
W.save(o)
