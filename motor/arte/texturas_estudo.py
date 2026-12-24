# Selos e emblemas das vinte habilidades do segundo estudo. Sai em texturas/sup/*.png (tons de cinza).
import math, random, os
from PIL import Image, ImageDraw, ImageFilter
D = os.path.join(os.path.dirname(__file__), '..', 'texturas', 'sup'); N = 2048; C = (N/2, N/2); pi = math.pi
def novo(): im = Image.new('L', (N, N), 0); return im, ImageDraw.Draw(im)
def pol(r, a, c=C): return (c[0]+r*math.cos(a), c[1]+r*math.sin(a))
def aro(d, r, w, a0=0, a1=2*pi, f=255, c=C):
    n = max(8, int(abs(a1-a0)*60)); p = [pol(r, a0+(a1-a0)*k/n, c) for k in range(n+1)]; d.line(p, fill=f, width=w, joint='curve')
def fecha(d, p, w, f=255): d.line(p+[p[0], p[1]], fill=f, width=w, joint='curve')
def grava(im, nome, t=1024, brilho=14):
    g = im.filter(ImageFilter.GaussianBlur(brilho)); im = Image.eval(im, lambda v: v); im = Image.blend(im, Image.merge('L', [im]), 0)
    px = Image.new('L', im.size); from PIL import ImageChops; px = ImageChops.lighter(im, Image.eval(g, lambda v: int(v*.55))); px.resize((t, t), Image.LANCZOS).save(f'{D}/{nome}.png')
def glifo(d, c, r, s, w):   # sinal inventado, de traços em grade
    R = random.Random(s); g = [(x, y) for x in (-.6, 0, .6) for y in (-.8, 0, .8)]; u = math.atan2(c[1]-C[1], c[0]-C[0])+pi/2
    def P(q): return (c[0]+r*(q[0]*math.cos(u)-q[1]*math.sin(u)), c[1]+r*(q[0]*math.sin(u)+q[1]*math.cos(u)))
    for a, b in R.sample([(0, 1), (1, 2), (0, 3), (3, 6), (6, 7), (7, 8), (2, 5), (5, 8), (3, 4), (4, 5), (1, 4), (4, 7), (0, 4), (4, 8)], 6): d.line([P(g[a]), P(g[b])], fill=255, width=w)
R0 = N*.47
# tecno: anéis segmentados e trilhas de circuito
im, d = novo(); R = random.Random(3)
for r, w, n, f in ((.60, 16, 1, 1), (.52, 8, 24, .6), (.44, 30, 6, .72), (.34, 8, 1, 1), (.27, 18, 3, .7), (.16, 10, 1, 1), (.10, 24, 4, .5)):
    for k in range(n): aro(d, R0*r, w, 2*pi*k/n, 2*pi*(k+f)/n)
for k in range(72): a = 2*pi*k/72; d.line([pol(R0*.62, a), pol(R0*(.65 if k % 6 else .69), a)], fill=230, width=8)
for k in range(40):
    a = 2*pi*(k+R.random()*.6)/40; r1 = R.uniform(.72, .84); r2 = R.uniform(.86, .98); b = a+R.choice((-1, 1))*R.uniform(.05, .13)
    d.line([pol(R0*.70, a), pol(R0*r1, a), pol(R0*(r1+.03), b), pol(R0*r2, b)], fill=235, width=9, joint='curve'); q = pol(R0*r2, b); s = 13; d.ellipse([q[0]-s, q[1]-s, q[0]+s, q[1]+s], fill=255)
grava(im, 'tecno')
# mira: retículo com quatro garras
im, d = novo()
aro(d, R0*.92, 14); aro(d, R0*.62, 8)
for k in range(4): a = k*pi/2+pi/4; aro(d, R0*.80, 46, a-.42, a+.42); d.polygon([pol(R0*.70, a-.09), pol(R0*.70, a+.09), pol(R0*.42, a)], fill=255); d.line([pol(R0*.92, a+pi/4), pol(R0*.70, a+pi/4)], fill=255, width=16)
for k in range(60): a = k*pi/30; d.line([pol(R0*.94, a), pol(R0*.985, a)], fill=200, width=10)
grava(im, 'mira', 512)
# astro: astrolábio com constelação
im, d = novo(); R = random.Random(12)
for r, w in ((.97, 12), (.90, 6), (.66, 10), (.36, 8)): aro(d, R0*r, w)
for k in range(24): aro(d, R0*.935, 26, 2*pi*k/24, 2*pi*(k+.55)/24, 220)
for k in range(48): a = k*pi/24; d.line([pol(R0*.66, a), pol(R0*(.70 if k % 4 else .75), a)], fill=220, width=9)
p = [pol(R0*(.80+.055*math.sin(k*2.7)), k*2*pi/13+.06*math.sin(k*5)) for k in range(13)]; fecha(d, p, 9)
q = [pol(R0*(.50+.10*math.sin(k*3.1+1)), k*2*pi/9) for k in range(9)]; d.line(q[:6], fill=240, width=9); d.line([q[2], pol(R0*.18, 1.2), q[7], q[8]], fill=240, width=9)
for x in p+q+[pol(R0*.18, 1.2)]:
    s = R.choice((16, 22, 30)); d.polygon([(x[0]+(s*1.7 if j % 2 == 0 else s*.4)*math.cos(j*pi/4), x[1]+(s*1.7 if j % 2 == 0 else s*.4)*math.sin(j*pi/4)) for j in range(8)], fill=255)
grava(im, 'astro')
# relogio: mostrador de doze casas com sol e lua no meio
im, d = novo()
for r, w in ((.98, 22), (.78, 14), (.74, 6), (.56, 12), (.38, 14)): aro(d, R0*r, w)
for k in range(12): a = k*pi/6; d.line([pol(R0*.78, a), pol(R0*.98, a)], fill=255, width=13); glifo(d, pol(R0*.88, a+pi/12), R0*.075, 40+k, 17)
for k in range(24): a = k*pi/12+.06; glifo(d, pol(R0*.65, a), R0*.05, 70+k, 10)
for k in range(8): a = k*pi/4; d.line([pol(R0*.38, a), pol(R0*.56, a)], fill=230, width=9)
s = R0*.31; d.ellipse([C[0]-s, C[1]-s, C[0]+s, C[1]+s], fill=250); o = pol(s*.42, -.7); u = s*.80; d.ellipse([o[0]-u, o[1]-u, o[0]+u, o[1]+u], fill=0)
o = pol(s*.44, -.7); d.polygon([pol(s*(.40 if j % 2 == 0 else .20), j*pi/8, o) for j in range(16)], fill=255)
grava(im, 'relogio')
# carta: moldura, sol raiado, olho e estrelas (retângulo no meio da folha)
im, d = novo(); W, H = N*.30, N*.47
for g, w in ((1, 26), (.93, 9), (.86, 9)): d.rounded_rectangle([C[0]-W*g, C[1]-H*(1-(1-g)*W/H), C[0]+W*g, C[1]+H*(1-(1-g)*W/H)], 60*g, outline=255, width=w)
o = (C[0], C[1]-H*.18)
for k in range(24): a = k*pi/12; d.polygon([pol(W*.30, a-.07, o), pol(W*(.72 if k % 2 == 0 else .52), a, o), pol(W*.30, a+.07, o)], fill=235)
aro(d, W*.27, 16, c=o); d.polygon([pol(W*.22, a, o) if j % 2 == 0 else pol(W*.10, a, o) for j, a in enumerate([k*pi/8 for k in range(16)])], fill=255)
for k in range(5): x = C[0]+(k-2)*W*.34; y = C[1]+H*(.55+.10*math.cos((k-2)*1.2)); r = W*(.12 if k != 2 else .18); d.polygon([pol(r if j % 2 == 0 else r*.35, j*pi/4-pi/2, (x, y)) for j in range(8)], fill=255)
d.line([(C[0]-W*.7, C[1]+H*.36), (C[0]+W*.7, C[1]+H*.36)], fill=220, width=9)
for s in (-1, 1): aro(d, W*.5, 9, *( (.2, 1.3) if s > 0 else (pi-1.3, pi-.2)), c=(C[0]+s*W*.18, C[1]+H*.22))
grava(im, 'carta', 512)
# asas: emblema com oito penas de cada lado e estrela de quatro pontas
im, d = novo()
for s in (-1, 1):
    for k in range(9):
        a = -.62+k*.16; L = R0*(1.0-.055*abs(k-1.5)); b = R0*(.16+.02*k); w = .055
        P = [pol(b, a-.16), pol(L*.62, a-w*1.25), pol(L, a-.05), pol(L*.66, a+w*.55), pol(b, a+.02)]; P = [(C[0]+s*(x-C[0]), y) for x, y in P]; d.polygon(P, fill=250-6*k)
        m = [pol(b, a-.07), pol(L*.86, a-.04)]; d.line([(C[0]+s*(x-C[0]), y) for x, y in m], fill=70, width=7)
d.polygon([pol(R0*(.62 if j % 4 == 2 else .26 if j % 4 == 0 else .07), j*pi/4) for j in range(8)], fill=255); aro(d, R0*.17, 12)
grava(im, 'asas', 512, 20)
# estrela: selo de seis pontas de fogo
im, d = novo()
for r, w in ((.80, 20), (.74, 7), (.48, 12), (.43, 5)): aro(d, R0*r, w)
for o in (0, pi/6, pi/3): fecha(d, [pol(R0*.74, o+k*pi/2) for k in range(4)], 9)
for k in range(6): a = k*pi/3+pi/6; q = pol(R0*.86, a); d.polygon([pol(R0*(.13 if j % 2 == 0 else .035), a+j*pi/4, q) for j in range(8)], fill=255)
for k in range(6): a = k*pi/3; aro(d, R0*.30, 34, a+.12, a+.92, 230)
grava(im, 'estrela')
