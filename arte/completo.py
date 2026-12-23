"""Depois de comeco.py: entradas de masmorra, pesca, sítio, arena e trono. completo.py <dados> <mundo.json> <bloqueio.png>"""
import sys, json, math, numpy as np; from PIL import Image; from scipy.ndimage import distance_transform_edt as dte, binary_dilation, label
sai, ent, blo = sys.argv[1:4]; d = json.load(open(ent)); B = np.asarray(Image.open(blo).convert('L')).copy(); A = np.fromfile(f'{sai}/altura.bin', '<u2').astype(float).reshape(641, 641) * 60 / 65535 - 10; G = np.asarray(Image.open(f'{sai}/regiao.png').convert('L'))
R = np.random.default_rng(5); M = 320; O = d['objetos']; hip = math.hypot; X, Z = np.meshgrid(np.arange(640) + .5 - M, np.arange(640) + .5 - M); D = np.hypot(X, Z); al = A[:640, :640]
tier = lambda x, z: 1 + sum(hip(x, z) > v for v in (72, 112, 165, 220, 268))
def bloqueia(x, z, r, v=255): B[np.hypot(X - x, Z - z) < r] = v
def limpa(x, z, r, fica=('muralha', 'torre', 'portao', 'poste', 'ponte')):
    for k in O:
        if k not in fica: O[k] = [o for o in O[k] if hip(o[0] - x, o[1] - z) > r]
    d['recursos'] = [q for q in d['recursos'] if hip(q[2] - x, q[3] - z) > r]; d['criaturas'] = [c for c in d['criaturas'] if hip(c['x'] - x, c['z'] - z) > r + 9 or c.get('chefe')]; d['baus'] = [b for b in d['baus'] if hip(b[0] - x, b[1] - z) > r]
    m = (np.hypot(X - x, Z - z) < r) & (al > d['agua'] + .3); B[m] = 0
rug = np.zeros((640, 640)); 
for dx, dz in ((6, 0), (-6, 0), (0, 6), (0, -6), (12, 0), (-12, 0), (0, 12), (0, -12)): rug = np.maximum(rug, abs(np.roll(al, (dz, dx), (0, 1)) - al))
seco = dte(al > d['agua'] + .4); P = d['pouso']
def principal():  # maior área onde se anda
    L, n = label(B < 128); c = np.bincount(L.ravel()); c[0] = 0; return L == L[int(M), int(M + 8)] if L[int(M), int(M + 8)] else L == c.argmax()
# ---- sítio: terreno plano e seco perto do portão sul
c = (D > 66) & (D < 98) & (seco > 19) & (np.hypot(X - P[0], Z - P[1]) > 48); nota = np.where(c, rug, 99); j, i = np.unravel_index(nota.argmin(), nota.shape); sx, sz = float(X[j, i]), float(Z[j, i]); print('sitio', sx, sz, 'desnivel', nota.min().round(2), 'nivel', tier(sx, sz))
limpa(sx, sz, 18); d['sitio'] = [round(sx, 1), round(sz, 1)]
O.setdefault('cerca', [])
for k in range(-7, 8):
    for a, b, r in ((k * 2.1, -14.7, 0), (k * 2.1, 14.7, 0), (-14.7, k * 2.1, math.pi / 2), (14.7, k * 2.1, math.pi / 2)):
        if abs(k) <= 1 and b == 14.7 and r == 0: continue
        O['cerca'].append([round(sx + a, 2), round(sz + b, 2), r, 1.0]); bloqueia(sx + a, sz + b, .8)
        if r: bloqueia(sx + a, sz + b + .7, .7); bloqueia(sx + a, sz + b - .7, .7)
        else: bloqueia(sx + a + .7, sz + b, .7); bloqueia(sx + a - .7, sz + b, .7)
# ---- arena, junto ao portão norte por fora, e trono
def acha(cond, passo=0, livre=5., n=400):
    q = np.argwhere(cond & (dte(B < 128) > livre) & (rug < 2.6) & (seco > 5) & principal()); return q[R.integers(len(q))] if len(q) else None
d['entradas'] = []; usados = [(sx, sz), tuple(P)] + [(c['x'], c['z']) for c in d['criaturas'] if c.get('chefe')]
def longe(x, z, k=38): return all(hip(x - a, z - b) > k for a, b in usados)
def entrada(cond, **k):
    for tent in range(300):
        q = acha(cond)
        if q is None: print('sem lugar', k); return
        x, z = float(X[q[0], q[1]]), float(Z[q[0], q[1]])
        if longe(x, z): break
    limpa(x, z, 5.5); usados.append((x, z)); bloqueia(x, z - 1.0, 2.4); bloqueia(x - 1.8, z - .3, 1.); bloqueia(x + 1.8, z - .3, 1.); d['entradas'].append(dict(x=round(x, 1), z=round(z, 1), t=k.pop('t', tier(x, z)), **k)); print(d['entradas'][-1])
ang = np.arctan2(Z, X); reg = np.round(G / 60).astype(int)
entrada((D > 52) & (D < 64) & (abs(X) > 13) & (abs(X) < 34) & (Z < 0), tipo='arena', nome='Arena do Ipê', t=1)
FX = {2: (78, 108), 3: (118, 160), 4: (170, 214), 5: (226, 262), 6: (272, 300)}
NOMES = [['Toca das Raízes', 'Cripta do Cambará', 'Coração da Mata'], ['Mina Abandonada', 'Forno dos Antigos', 'Ventre da Chapada'], ['Poço dos Afogados', 'Templo Submerso', 'Fossa do Brejo'], ['Gruta do Sincelo', 'Salão Gelado', 'Abismo Branco']]
for r in range(4):
    for n, t in enumerate(((2, 4, 6), (3, 5, 6), (3, 4, 5), (2, 4, 5))[r]): entrada((D > FX[t][0]) & (D < FX[t][1]) & (reg == r), tipo='masmorra', nome=NOMES[r][n], reg=r, t=t)
entrada((D > 250) & (abs(abs(X) - abs(Z)) < 60) & (abs(X) < 300) & (abs(Z) < 300), tipo='trono', nome='Trono de Ferro', t=6, reg=1)
# ---- pesca: água a até 4 m de chão livre
liv = principal() & (al > d['agua'] + .08); dl = dte(~liv); fundo = al < d['agua'] - .25; n = {}; pts = []
for t, a, b, q in ((1, 0, 82, 9), (2, 72, 112, 14), (3, 112, 165, 16), (4, 165, 220, 16), (5, 220, 268, 12), (6, 268, 318, 9)):
    c = np.argwhere(fundo & (B > 127) & (dl > 1.8) & (dl < 5.0) & (D > a) & (D < b)); R.shuffle(c)
    for j, i in c:
        x, z = float(X[j, i]), float(Z[j, i])
        if n.get(t, 0) >= q: break
        if all(hip(x - u, z - v) > 13 for u, v in pts): pts.append((x, z)); n[t] = n.get(t, 0) + 1; d['recursos'].append(['peixe', t, round(x, 1), round(z, 1), round(float(R.uniform(0, 6)), 2), 1.0])
perto = sorted((q for q in d['recursos'] if q[0] == 'peixe' and q[1] == 2), key=lambda q: hip(q[2], q[3]))
for q in perto[:5]: q[1] = 1   # não há água na primeira faixa: os poços mais perto da cidade dão lambari
print('pesca', n, [(q[2], q[3]) for q in perto[:5]])
# ---- caçadores: gente armada nas terras mortais
c = 0
for g in d['criaturas']:
    if g['t'] >= 5 and not g.get('chefe') and not g.get('lider') and R.random() < .16: g['tipo'] = 'cacador'; g['n'] = int(R.integers(1, 3)); c += 1
for _ in range(16):
    q = acha((D > 226) & (D < 300), livre=2.5)
    if q is not None: x, z = float(X[q[0], q[1]]), float(Z[q[0], q[1]]); d['criaturas'].append(dict(tipo='cacador', t=tier(x, z), x=round(x, 1), z=round(z, 1), n=int(R.integers(1, 3)), r=5., lider=False)); c += 1
print('caçadores', c)
CH = [c for c in d['criaturas'] if c.get('chefe')]; d['criaturas'] = [g for g in d['criaturas'] if g.get('chefe') or all(hip(g['x'] - c['x'], g['z'] - c['z']) > 34 for c in CH)]   # chefe luta sem bando colado
json.dump(d, open(f'{sai}/mundo.json', 'w'), separators=(',', ':'), ensure_ascii=False); Image.fromarray(B).save(f'{sai}/bloqueio.png')
