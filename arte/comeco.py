"""Depois do mundo.py: monta o Pouso do Tropeiro (começo do jogo), povoa os níveis I a III e espalha ruínas com baús.
uso: comeco.py ../dados [mundo.json de entrada] [bloqueio.png de entrada]"""
import sys, json, math, numpy as np
from PIL import Image
sai = sys.argv[1]; ent = sys.argv[2] if len(sys.argv) > 2 else f'{sai}/mundo.json'; blo = sys.argv[3] if len(sys.argv) > 3 else f'{sai}/bloqueio.png'
d = json.load(open(ent)); assert 'pouso' not in d, 'rode mundo.py antes'
B = np.asarray(Image.open(blo).convert('L')).copy(); A = np.fromfile(f'{sai}/altura.bin', '<u2').astype(float).reshape(641, 641) * 60 / 65535 - 10; G = np.asarray(Image.open(f'{sai}/regiao.png').convert('L'))
R = np.random.default_rng(77); M = 320; O = d['objetos']; X, Z = np.meshgrid(np.arange(640) + .5 - M, np.arange(640) + .5 - M)
RAIO = dict(fogueira=.7, carroca=1.3, caixotes=.7, barris=.7, tenda=1.7, tenda_b=1.7, tronco_caido=.9, muro_ruina=1.6, coluna=.5, coluna_inteira=.5, arco_ruina=1.6)
hip = math.hypot
def por(n, x, z, r=0., e=1.):
    O.setdefault(n, []).append([round(x, 2), round(z, 2), round(r, 3), e])
    if n in RAIO: B[np.hypot(X - x, Z - z) <= RAIO[n] * e] = 255
def tier(x, z): return 1 + sum(hip(x, z) > v for v in (72, 112, 165, 220, 268))
PX, PZ = 92., -16.
# limpa a clareira
FICA = ('muralha', 'torre', 'portao', 'poste', 'ponte')
for n in O:
    if n not in FICA: O[n] = [o for o in O[n] if hip(o[0] - PX, o[1] - PZ) > 13]
d['recursos'] = [r for r in d['recursos'] if hip(r[2] - PX, r[3] - PZ) > 13]
for r in d['recursos']:
    if hip(r[2] - PX, r[3] - PZ) < 34 and r[0] != 'minerio': r[1] = 1
B[np.hypot(X - PX, Z - PZ) < 13] = 0
por('fogueira', PX, PZ); por('tenda', PX - 6, PZ - 4, .9); por('tenda_b', PX + 6.5, PZ - 4.5, -.8); por('carroca', PX + 7, PZ + 4, 2.2); por('caixotes', PX - 6.5, PZ + 2.5, .3); por('barris', PX + 3.4, PZ - 7, 0); por('caixotes', PX + 4.6, PZ + 7.2, 1.1); por('tronco_caido', PX - 3.2, PZ + 3.6, .7)
for a in np.linspace(2.4, 5.6, 9): por('cerca', PX + 11.5 * math.cos(a), PZ + 11.5 * math.sin(a), math.pi / 2 - a)
livre = lambda x, z, f=1.5: abs(x) < 296 and abs(z) < 296 and A[int(z + M), int(x + M)] > .8 and not (B[np.hypot(X - x, Z - z) <= f] > 0).any()
# recursos do aprendizado
ocup = [(r[2], r[3]) for r in d['recursos']]
for tp, q in (('madeira', 11), ('pedra', 9), ('fibra', 10)):
    n = 0
    while n < q:
        a, k = R.uniform(0, 6.283), R.uniform(14.5, 27); x, z = PX + k * math.cos(a), PZ + k * math.sin(a)
        if not livre(x, z) or any(hip(x - u, z - v) < 3 for u, v in ocup): continue
        d['recursos'].append([tp, 1, round(x, 2), round(z, 2), round(a, 2), 1.0]); ocup.append((x, z)); n += 1
        if tp != 'fibra': B[np.hypot(X - x, Z - z) <= .8] = 255
C = d['criaturas']
def bando(tp, t, x, z, n, r=6., lider=False, **k): C.append(dict(tipo=tp, t=t, x=round(float(x), 1), z=round(float(z), 1), n=n, r=r, lider=lider, **k))
C[:] = [c for c in C if hip(c['x'] - PX, c['z'] - PZ) > 40]
def lugar(k0, k1, a0, a1):
    while True:
        a, k = R.uniform(a0, a1), R.uniform(k0, k1); x, z = PX + k * math.cos(a), PZ + k * math.sin(a)
        if livre(x, z, 2.5) and all(hip(x - c['x'], z - c['z']) > 12 for c in C): return x, z
bando('cervo', 1, *lugar(20, 25, -2.6, -1.8), 3); bando('cervo', 1, *lugar(20, 26, .9, 1.7), 3); bando('javali', 1, *lugar(23, 28, -.8, .0), 2)
v = lugar(33, 38, -1.6, -.8); bando('javali', 1, *v, 3, 5., True, nome='Queixada Velho', id='queixada')
# povoa perto da cidade
TAB = {1: [['cervo', 'javali'], ['cervo', 'capivara'], ['cervo', 'javali'], ['cervo', 'javali']], 2: [['javali', 'lobo', 'aranha'], ['capivara', 'bandido', 'javali'], ['sapo', 'aranha', 'capivara'], ['lobo_neve', 'javali']], 3: [['lobo', 'aranha', 'bandido'], ['onca', 'bandido'], ['sapo', 'esqueleto'], ['lobo_neve', 'urso_neve']]}
for t, qt in ((1, 13), (2, 24), (3, 16)):
    n = 0; k = 0
    while n < qt and k < 6000:
        k += 1; x, z = R.uniform(-165, 165, 2)
        if tier(x, z) != t or hip(x, z) < 57 or max(abs(x), abs(z)) < 56 or hip(x - PX, z - PZ) < 42 or not livre(x, z, 2.5) or any(hip(x - c['x'], z - c['z']) < 17 for c in C): continue
        tp = R.choice(TAB[t][int(round(G[int(z + M), int(x + M)] / 60))]); lid = t > 1 and R.random() < .3; bando(str(tp), t, x, z, 3 if lid else 2, 6., bool(lid)); n += 1
    print('nivel', t, n)
for c in C:
    if c['tipo'] == 'golem': c['tipo'] = 'golem_gelo'
# ruínas com baú
n = k = 0; feito = []
while n < 22 and k < 8000:
    k += 1; x, z = R.uniform(-285, 285, 2)
    if hip(x, z) < 66 or hip(x - PX, z - PZ) < 40 or not livre(x, z, 6) or any(hip(x - a, z - b) < 45 for a, b in feito) or any(hip(x - r[2], z - r[3]) < 7 for r in d['recursos']): continue
    a = R.uniform(0, 6.28); por('arco_ruina', x + 3.6 * math.cos(a), z + 3.6 * math.sin(a), math.pi / 2 - a); por('muro_ruina', x - 4 * math.cos(a + .7), z - 4 * math.sin(a + .7), a)
    for q in (1.6, 2.9, 4.4): por('coluna' if R.random() < .6 else 'coluna_inteira', x + 5 * math.cos(a + q), z + 5 * math.sin(a + q), a)
    d['baus'].append([round(x, 1), round(z, 1), min(6, tier(x, z))]); feito.append((x, z)); n += 1
print('ruinas', n)
d['pouso'] = [PX, PZ]; json.dump(d, open(f'{sai}/mundo.json', 'w'), separators=(',', ':')); Image.fromarray(B).save(f'{sai}/bloqueio.png')
