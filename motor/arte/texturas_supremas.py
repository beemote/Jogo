"""Texturas das habilidades supremas: ruídos que se repetem sem emenda, círculos de magia, runas e números. Tudo calculado aqui."""
import numpy as np, math, random, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.join(os.path.dirname(__file__), '..', 'texturas', 'sup')
rng = np.random.default_rng(7)
def perlin(n, c, cy=None, seed=0):
    cy = cy or c; g = np.random.default_rng(seed).uniform(0, 2*np.pi, (cy, c)); gx, gy = np.cos(g), np.sin(g)
    X = np.arange(n)/n*c; Y = np.arange(n)/n*cy; xi = X.astype(int); yi = Y.astype(int); xf = (X-xi)[None, :]; yf = (Y-yi)[:, None]
    def d(ix, iy): return gx[np.ix_((yi+iy) % cy, (xi+ix) % c)]*(xf-ix)+gy[np.ix_((yi+iy) % cy, (xi+ix) % c)]*(yf-iy)
    f = lambda t: t*t*t*(t*(t*6-15)+10)
    u, v = f(xf), f(yf); return (d(0,0)*(1-u)+d(1,0)*u)*(1-v)+(d(0,1)*(1-u)+d(1,1)*u)*v
def fbm(n, c, o, seed, cy=None): return sum(perlin(n, c*2**k, (cy or c)*2**k, seed+k)*0.5**k for k in range(o))
def nor(a, p=0.5):
    lo, hi = np.percentile(a, [p, 100-p]); return np.clip((a-lo)/(hi-lo), 0, 1)
def amostra(a, x, y):
    n = a.shape[0]; x = x % n; y = y % n; x0 = x.astype(int); y0 = y.astype(int); fx = x-x0; fy = y-y0; x1 = (x0+1) % n; y1 = (y0+1) % n; x0 %= n; y0 %= n
    return (a[y0,x0]*(1-fx)+a[y0,x1]*fx)*(1-fy)+(a[y1,x0]*(1-fx)+a[y1,x1]*fx)*fy
N = 512; Y, X = np.mgrid[0:N, 0:N].astype(float)
liso = nor(fbm(N, 4, 6, 11))
w1, w2 = fbm(N, 3, 4, 21), fbm(N, 3, 4, 31)
cris = sum((1-np.abs(perlin(N, 5*2**k, None, 41+k))*2.6).clip(0, 1)**5*0.62**k for k in range(4)); filete = nor(amostra(cris, X+w1*110, Y+w2*110))**1.25
pts = rng.uniform(0, N, (70, 2)); F1 = np.full((N, N), 1e9); F2 = F1.copy()
for px, py in pts:
    dx = np.abs(X-px); dx = np.minimum(dx, N-dx); dy = np.abs(Y-py); dy = np.minimum(dy, N-dy); d = np.hypot(dx, dy); F2 = np.where(d < F1, F1, np.minimum(F2, d)); F1 = np.minimum(F1, d)
cel = 1-nor(F2-F1); teia = nor(amostra(cel, X+w1*55, Y+w2*55))**2.6
risco = nor(sum(perlin(N, 3*2**k, 24*2**k, 61+k)*0.6**k for k in range(4)))
Image.fromarray((np.dstack([liso, filete, teia, risco])*255).astype(np.uint8), 'RGBA').save(f'{D}/ruido4.png')

# ---------- círculos de magia (desenho próprio)
FT = os.path.join(os.path.dirname(__file__), '..', 'fontes')
def novo(n): im = Image.new('L', (n, n), 0); return im, ImageDraw.Draw(im)
def anel(d, c, r, w, v=255): d.ellipse([c[0]-r, c[1]-r, c[0]+r, c[1]+r], outline=v, width=w)
def pol(c, r, a): return (c[0]+r*math.cos(a), c[1]+r*math.sin(a))
def runa(d, c, r, a, h, s, w, v=255):   # letra inventada: hastes retas dentro de uma célula 3x4
    R = random.Random(s); P = [(x, y) for x in (-.32, 0, .32) for y in (-.5, -.17, .17, .5)]
    L = [((-.32, -.5), (-.32, .5))] if R.random() < .7 else [((0, -.5), (0, .5))]
    for _ in range(R.choice([2, 3, 3])): L.append((R.choice(P), R.choice(P)))
    for p, q in L:
        o = []
        for x, y in (p, q): o.append(pol(c, r+y*h, a+x*h/r))
        d.line(o, fill=v, width=w)
n = 2048; c = (n/2, n/2); random.seed(5)
# 1) círculo de sangue: anéis, trançado de estrelas, dentes e dois satélites
im, d = novo(n); R0 = n*.40
for r, w in ((1, 10), (.965, 4), (.80, 7), (.775, 3), (.56, 7), (.535, 3), (.33, 8), (.20, 5)): anel(d, c, R0*r, int(w*2))
for s, o in ((3, 0), (3, math.pi/3), (4, 0.2)):
    p = [pol(c, R0*.965, o+k*2*math.pi/s) for k in range(s)]; d.line(p+[p[0]], fill=210, width=12)
for k in range(8): p0, p1 = pol(c, R0*.56, k*math.pi/4), pol(c, R0*.965, k*math.pi/4+.5); d.line([p0, p1], fill=170, width=10)
for k in range(16):   # sol central de pontas
    a = k*math.pi/8; r = R0*(.33 if k % 2 else .47); d.polygon([pol(c, R0*.215, a-.13), pol(c, r, a), pol(c, R0*.215, a+.13)], fill=235)
for k in range(72): a = k*math.pi/36; d.line([pol(c, R0*.80, a), pol(c, R0*(.835 if k % 3 else .87), a)], fill=200, width=10)
for k in range(44): runa(d, c, R0*.90, k*2*math.pi/44, R0*.085, k, 9, 220)
for k in range(30): runa(d, c, R0*.655, k*2*math.pi/30, R0*.13, 100+k, 11, 200)
for a0, f in ((2.55, .30), (.42, .30)):
    q = pol(c, R0*1.02, a0); r = R0*f; d.ellipse([q[0]-r*.62, q[1]-r*.62, q[0]+r*.62, q[1]+r*.62], fill=0)
    for g, w in ((.62, 6), (.55, 3), (.30, 5)): anel(d, q, r*g, w*2)
    for k in range(12): a = k*math.pi/6; p = pol(q, r*.80, a); d.ellipse([p[0]-r*.10, p[1]-r*.10, p[0]+r*.10, p[1]+r*.10], fill=235)
    for k in range(6): d.line([pol(q, r*.30, k*math.pi/3), pol(q, r*.55, k*math.pi/3+.4)], fill=220, width=10)
im = im.resize((1024, 1024), Image.LANCZOS); im.save(f'{D}/circulo_sangue.png')
# 2) círculo arcano: anéis finos com quatro discos na borda
im, d = novo(n); R0 = n*.44
for r, w in ((1, 16), (.94, 5), (.74, 9), (.70, 4), (.36, 8), (.31, 4)): anel(d, c, R0*r, w)
for s in range(2):
    p = [pol(c, R0*.72, s*math.pi/4+k*math.pi/2) for k in range(4)]; d.line(p+[p[0]], fill=230, width=7)
for k in range(28): runa(d, c, R0*.835, k*2*math.pi/28, R0*.13, 300+k, 8)
for k in range(5):
    q = pol(c, R0*.84, k*2*math.pi/5+.3); r = R0*.17; d.ellipse([q[0]-r, q[1]-r, q[0]+r, q[1]+r], fill=0); anel(d, q, r, 9); anel(d, q, r*.6, 5)
    p = [pol(q, r*.6, j*4*math.pi/5+k) for j in range(5)]; d.line(p+[p[0]], fill=230, width=5)
im.resize((1024, 1024), Image.LANCZOS).save(f'{D}/circulo_arcano.png')
# 3) faixa de runas grossas (corre em volta do círculo grande)
W, H = 2048, 128; im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im); R = random.Random(9); x = 14
while x < W-70:
    l = R.choice([34, 44, 52]); P = [(x, 22), (x+l, 22), (x, H//2), (x+l, H//2), (x, H-22), (x+l, H-22)]
    for a, b in R.sample([(0, 1), (0, 2), (2, 4), (4, 5), (1, 3), (3, 5), (2, 3), (0, 3), (3, 4)], R.choice([4, 5])): d.line([P[a], P[b]], fill=255, width=11)
    x += l+R.choice([18, 18, 18, 60])
im.save(f'{D}/runas.png')
# 4) números 4x4 vazados
im = Image.new('L', (512, 512), 0); d = ImageDraw.Draw(im); f = [x for x in os.listdir(FT) if x.endswith(('.ttf', '.otf'))]; F = ImageFont.truetype(f'{FT}/{sorted(f)[0]}', 104)
for k, ch in enumerate('0123456789<>+=#7'): d.text((k % 4*128+64, k//4*128+64), ch, font=F, fill=0, stroke_width=6, stroke_fill=255, anchor='mm')
im.save(f'{D}/numeros.png')
# 5) lua: manchas próprias para esfera
m = nor(fbm(512, 3, 5, 91)); cr = np.zeros((512, 512))
for _ in range(60):
    px, py, r = *rng.uniform(0, 512, 2), rng.uniform(5, 34); dx = np.abs(X-px); dx = np.minimum(dx, 512-dx); q = np.hypot(dx, Y-py)/r; cr += np.where(q < 1, -.18*(1-q**4), 0)+.22*np.exp(-((q-1)/.13)**2)
Image.fromarray((np.clip(.25+.6*(m > .52)*m+.25*m+cr, 0, 1)*255).astype(np.uint8)).save(f'{D}/lua.png')
