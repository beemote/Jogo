# Folhinhas pintadas que se repetem (assets/pintado/folhinhas.png): R = recorte, G = luz de cada folha.   python pintar_folhas.py
from PIL import Image,ImageDraw
import random,math,os,numpy as np
random.seed(4); N=2048; A=Image.new('L',(N,N),0); L=Image.new('L',(N,N),120); da=ImageDraw.Draw(A); dl=ImageDraw.Draw(L); G=11
for camada,(t0,t1) in enumerate(((80,125),(120,170),(165,235))):
    pts=[(i,j) for i in range(G) for j in range(G)]; random.shuffle(pts)
    for i,j in pts:
        x=(i+.5+random.uniform(-.45,.45))*N/G; y=(j+.5+random.uniform(-.45,.45))*N/G; a=random.uniform(0,6.28); c=N/G*random.uniform(.90,1.25); w=c*random.uniform(.46,.60); t=random.randint(t0,t1); n=14
        if random.random()<(.25,.35,.45)[camada]: continue
        q=[w*math.sin(math.pi*(k/n)**.8)**.9*.5 for k in range(n+1)]; X0=[(k/n-.5)*c for k in range(n+1)]
        def pol(d,X,Y,l0,l1,v): d.polygon([(X+u*math.cos(a)-h*math.sin(a),Y+u*math.sin(a)+h*math.cos(a)) for u,h in [(u,h*l0) for u,h in zip(X0,q)]+[(u,h*l1) for u,h in zip(X0,q)][::-1]],fill=v)
        for X in(x-N,x,x+N):
            for Y in(y-N,y,y+N):
                if not(-c<X<N+c and -c<Y<N+c): continue
                pol(da,X,Y,1,-1,255); pol(dl,X,Y,1.0,-1.0,int(t*.5)); pol(dl,X,Y,.84,0,t); pol(dl,X,Y,0,-.84,int(t*.78)); pol(dl,X,Y,.05,-.05,min(255,t+30))
A=A.resize((512,512),Image.LANCZOS); L=L.resize((512,512),Image.LANCZOS); print('cobre',np.asarray(A).mean()/255,'luz',np.asarray(L).mean())
Image.merge('RGB',(A,L,A)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../assets/pintado/folhinhas.png'))
