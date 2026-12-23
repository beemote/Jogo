"""Gera o mundo: relevo, tinta do chão, água, estradas, cidade, recursos, criaturas e enfeites."""
import numpy as np, json, os, sys, math
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt
R = np.random.default_rng(2024); T = 640; M = T // 2; SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
yy, xx = np.mgrid[0:T + 1, 0:T + 1].astype(float); X, Z = xx - M, yy - M; RA = np.hypot(X, Z)
def nz(e, s): r = np.random.default_rng(s).normal(0, 1, (T + 1, T + 1)); g = gaussian_filter(r, e, mode='reflect'); return g / g.std()
def st(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# regiões: 0 mata (norte) 1 chapada (leste) 2 brejo (sul) 3 serra (oeste)
an = np.arctan2(X, -Z) + .10 * nz(22, 3); pesos = np.stack([np.exp(3.4 * np.cos(an - k * math.pi / 2)) for k in range(4)]); pesos /= pesos.sum(0)
mata, chap, brejo, serra = pesos; fora = st(56, 120, RA)
H = 2 + fora * (nz(26, 1) * 1.6 + nz(9, 2) * .35) + fora * serra * (st(90, 300, RA) * 15 + nz(14, 5) * 2.2) + fora * mata * (nz(18, 6) * 1.5 + 2 * st(100, 300, RA))
mesa = nz(20, 8); H += fora * chap * (4.2 * st(.25, .42, mesa) + 4.0 * st(.95, 1.1, mesa) + 1.5 * st(80, 250, RA)); H -= fora * brejo * (1.7 + .9 * st(-.1, .8, nz(13, 9)))
borda = st(296, 318, np.maximum(abs(X), abs(Z))); H += borda * (11 + 3 * nz(6, 10))
# estradas
def curva(p, n=400):
    p = np.array(p, float); t = np.linspace(0, len(p) - 1, n); o = []
    for v in t: i = min(int(v), len(p) - 2); f = v - i; a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]; o.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(o)
def dist(c): m = np.ones((T + 1, T + 1)); i = np.clip(np.round(c + M).astype(int), 0, T); m[i[:, 1], i[:, 0]] = 0; return distance_transform_edt(m)
EST = [curva(p, 900) for p in ([(0, -44), (0, -75), (18, -120), (-14, -165), (10, -215), (0, -268)], [(44, 0), (78, 0), (120, -16), (168, 14), (220, -8), (268, 0)], [(0, 44), (0, 76), (-20, 120), (14, 168), (-8, 218), (0, 268)], [(-44, 0), (-78, 0), (-122, 18), (-170, -12), (-218, 10), (-268, 0)],
       [(18, -120), (70, -110), (110, -70), (120, -16)], [(-14, -165), (-80, -150), (-130, -100), (-122, 18)], [(-20, 120), (-75, 105), (-122, 18)], [(168, 14), (150, 80), (90, 130), (14, 168)])]
dE = np.minimum.reduce([dist(c) for c in EST]); suave = gaussian_filter(H, 7); k = 1 - st(2.5, 9, dE); H = H * (1 - k) + suave * k
# rio e lagos
RIO = curva([(-300, -160), (-240, -135), (-185, -70), (-150, -40), (-92, 40), (-88, 92), (-60, 150), (-90, 205), (-40, 250), (-20, 300)], 1600); dR = dist(RIO); larg = 5 + 2 * st(0, 1, nz(30, 12)); leito = 1 - st(larg - 1.5, larg + 9, dR); AGUA = .35
nivel_rio = np.minimum(gaussian_filter(H, 5), 2.0); H = H * (1 - leito) + (-1.6) * leito
for cx, cz, r in ((62, 205, 20), (-150, 225, 24), (130, 236, 22), (90, -200, 17), (30, 285, 20)): q = np.hypot(X - cx, (Z - cz) * 1.2); f = 1 - st(r - 5, r + 7, q); H = H * (1 - f) + (-1.5) * f
cid = 1 - st(50, 66, np.maximum(abs(X), abs(Z)) * .75 + RA * .25); H = H * (1 - cid) + 2.0 * cid
H = np.maximum(H, -2.2); gy, gx = np.gradient(H); incl = np.hypot(gx, gy)
# clareiras dos chefes
CHEFES = [('rainha_raiz', 0, -285), ('golem_brasa', 285, 0), ('sapo', 0, 287), ('golem', -285, 0)]
for _, cx, cz in CHEFES: q = np.hypot(X - cx, Z - cz); f = 1 - st(17, 28, q); h = max(H[int(cz + M), int(cx + M)], 1.2); H = H * (1 - f) + h * f
gy, gx = np.gradient(H); incl = np.hypot(gx, gy)
# tinta do chão: 8 camadas -> duas imagens RGBA. grama, terra, pedra, calçada | areia rubra, neve, lama, folhas
W = np.zeros((8, T + 1, T + 1)); W[0] = 1 * (mata + (1 - fora)) + .55 * chap * (1 - st(75, 190, RA)) + .8 * brejo * (1 - st(80, 210, RA)) + .9 * serra * (1 - st(75, 170, RA)); W[4] = fora * chap * st(60, 170, RA + 16 * nz(9, 20)) * 1.7; W[5] = fora * serra * st(80, 175, RA + 18 * nz(8, 21) + 2.5 * H) * 2.1; W[6] = fora * brejo * st(80, 200, RA + 22 * nz(9, 22)) * 1.1 + st(.95, .4, H) * (chap < .6) * 1.6; W[7] = fora * mata * st(.2, 1.0, nz(8, 23)) * .8
pd = st(.62, .95, incl); W *= (1 - pd * .95); W[2] += pd * 1.3; W[1] += .55 * st(.7, 1.6, nz(7, 24)) * fora * (1 - chap) * (1 - serra)
e = 1 - st(2.0, 4.2, dE + .7 * nz(3, 25)); W *= (1 - e * .92); W[1] += e
mx = np.maximum(abs(X), abs(Z)); dentro = mx < 45; rua = dentro & ((abs(X) < 4.2) | (abs(Z) < 4.2) | (np.maximum(abs(X), abs(Z)) < 12.5) | ((abs(abs(X) - 22.5) < 1.9) & (mx < 41)) | ((abs(abs(Z) - 22.5) < 1.9) & (mx < 41))); rs = gaussian_filter(rua.astype(float), 1.0); W *= (1 - rs); W[3] += rs; pt = dentro & ~rua; W[1] += .35 * pt * st(-.2, .8, nz(4, 26))
W = np.maximum(W, 0) ** 1.3; W /= W.sum(0) + 1e-6
os.makedirs(f'{SAI}/dados', exist_ok=True)
A = (W * 255).round().astype(np.uint8)[:, :T, :T]; [Image.fromarray(np.dstack(A[i:i + 4]), 'RGBA').save(f'{SAI}/dados/chao_{j}.png') for j, i in ((0, 0), (1, 4))]
np.round((H + 10) / 60 * 65535).astype('<u2').tofile(f'{SAI}/dados/altura.bin')
# ---------------- colisão e colocação
blq = (H[:T, :T] < -.55) | (incl[:T, :T] > 1.25) | (np.maximum(abs(X), abs(Z))[:T, :T] > 306)
ocup = np.zeros((T, T), bool)
def disco(m, x, z, r): a, b, c, d = [int(np.clip(v, 0, T)) for v in (x + M - r - 1, x + M + r + 2, z + M - r - 1, z + M + r + 2)]; q = np.hypot(X[c:d, a:b] + .5 - x, Z[c:d, a:b] + .5 - z) <= r; m[c:d, a:b] |= q
def caixa(m, x, z, w, p, r, f=0.):
    q = w + p + f + 2; a, b, c, d = [int(np.clip(v, 0, T)) for v in (x + M - q, x + M + q, z + M - q, z + M + q)]; u, v = X[c:d, a:b] + .5 - x, Z[c:d, a:b] + .5 - z; lx = u * math.cos(r) - v * math.sin(r); lz = u * math.sin(r) + v * math.cos(r); m[c:d, a:b] |= (abs(lx) < w + f) & (abs(lz) < p + f)
TAM = dict(casa_a=(2.5, 2.2), casa_b=(2.9, 2.3), casa_c=(2.2, 2.0), casa_torre=(3.0, 2.8), prefeitura=(3.6, 2.9), forja=(2.6, 1.9), fornalha=(1.7, 1.7), serraria=(2.6, 1.5), curtume=(2.4, 1.5), tear=(2.2, 1.5), cantaria=(2.2, 1.6), mercado=(4.2, 1.2), banco=(2.8, 2.6), estabulo=(3.1, 1.8), muralha=(4.0, .9), tenda=(1.6, 1.6), tenda_b=(1.6, 1.6), barraca=(1.2, .6), barraca_b=(1.2, .6), carroca=(.8, 1.2), palicada=(1.8, .3), portal=(1.9, .6), arco_ruina=(0, 0), muro_ruina=(1.8, .4))
RAIO = dict(torre=1.9, fonte=2.4, poco=1.0, fogueira=.7, totem=.5, poste=.25, caixotes=.7, barris=.7, coluna=.5, coluna_inteira=.5, rocha=.7, rocha_grande=1.2, rocha_rubra=.7, rocha_rubra_grande=1.2, rocha_neve=.7, rocha_neve_grande=1.2, cristal=.7, ossada=1.2, tronco_caido=.7, carvalho=.4, carvalho_b=.4, pinheiro=.4, pinheiro_neve=.4, morta=.4, morta_b=.4, salgueiro=.45, acacia=.35, mandacaru=.35, ninho=.8)
OBJ = {}
def alt(x, z): i, j = int(np.clip(x + M, 0, T - 1)), int(np.clip(z + M, 0, T - 1)); return float(H[j, i])
def por(n, x, z, r=0., e=1., solido=True, y=None):
    OBJ.setdefault(n, []).append([round(x, 2), round(z, 2), round(r, 3), round(e, 3)] + ([y] if y is not None else []))
    if solido and n in TAM: caixa(blq, x, z, TAM[n][0] * e, TAM[n][1] * e, r); caixa(ocup, x, z, TAM[n][0] * e, TAM[n][1] * e, r, 1.2)
    elif solido and n in RAIO: disco(blq, x, z, RAIO[n] * e); disco(ocup, x, z, RAIO[n] * e + .8)
    if n == 'portao':
        for s in (-1, 1): disco(blq, x + s * 3 * math.cos(r), z - s * 3 * math.sin(r), 1.7)
P2 = math.pi / 2
for n, x, z, r in (('mercado', 17.5, -15.5, 0), ('casa_torre', 33, -33, 0), ('casa_a', 16, -34, 0), ('casa_b', 35, -14, -P2), ('prefeitura', -14.5, -16.5, 0), ('banco', -33, -13, P2), ('casa_c', -15, -34, 0), ('casa_a', -34, -33, 0), ('forja', -13.5, 14.5, math.pi), ('fornalha', -30, 13, math.pi), ('cantaria', -14, 31, 0), ('curtume', -32, 31, 0), ('tear', 13.5, 14.5, math.pi), ('serraria', 31, 13.5, math.pi), ('estabulo', 15, 32, math.pi), ('casa_b', 33, 32, P2), ('fonte', 0, 0, 0), ('poco', 27, -26.5, .4), ('barraca', 9, -8.5, -.5), ('barraca_b', -8.8, -9, .5), ('barraca_b', 9, 8.2, math.pi + .5), ('carroca', -22, 38, 1.2), ('carroca', 38, 5.5, 1.5), ('caixotes', 24.5, -10, 0), ('barris', -8, 19, 0), ('caixotes', 38, 20, 1), ('barris', 11, -39, 0), ('barris', -38, -22, 0), ('caixotes', -38, 22, 2), ('caixotes', 7, 38, .5), ('portal', -38, 0.01, P2) ): 
    if n != 'portal': por(n, x, z, r)
for s in (-1, 1):
    for k in range(5): u = 8.55 + k * 7.88; [por('muralha', s * u, zz, 0 if zz > 0 else math.pi) for zz in (-46, 46)]; [por('muralha', xx_, s * u, P2 if xx_ > 0 else -P2) for xx_ in (-46, 46)]
    [por('torre', s * 46, q * 46) for q in (-1, 1)]
por('portao', 0, -46, math.pi); por('portao', 0, 46, 0); por('portao', 46, 0, P2); por('portao', -46, 0, -P2)
for x, z in ((6, -6), (-6, 6), (6, 6), (-6, -6), (5.2, -30), (-5.2, 30), (30, 5.2), (-30, -5.2), (5.2, 38), (-5.2, -38), (22.5, -22.5), (-22.5, 22.5), (22.5, 22.5), (-22.5, -22.5)): por('poste', x, z, math.atan2(-x, -z) - P2)
for _ in range(400):
    x, z = R.uniform(-43, 43, 2)
    if rua[int(z + M), int(x + M)] or ocup[int(z + M), int(x + M)]: continue
    n = R.choice(['carvalho_b', 'arbusto', 'arbusto', 'flor_a', 'flor_b', 'flor_c', 'flor_c'], p=[.10, .16, .14, .15, .15, .15, .15]); por(n, x, z, R.uniform(0, 6.28), R.uniform(.8, 1.1)); disco(ocup, x, z, 1.6 if n == 'carvalho_b' else .9)
dentro_b = np.maximum(abs(X), abs(Z))[:T, :T] < 49; ocup |= dentro_b | (dE[:T, :T] < 4) | (H[:T, :T] < .7) | (incl[:T, :T] > .85)
# pontes onde a estrada cruza o rio
for c in EST:
    ult = None
    for a, b in zip(c, c[4:]):
        i, j = int(np.clip(a[0] + M, 0, T - 1)), int(np.clip(a[1] + M, 0, T - 1))
        if H[j, i] < .2 and (ult is None or np.hypot(*(a - ult)) > 26):
            d = b - a; u = d / np.hypot(*d); p = a.copy(); n = 0
            while H[int(np.clip(p[1] + M, 0, T - 1)), int(np.clip(p[0] + M, 0, T - 1))] < .9 and n < 60: p += u * .5; n += 1
            q = a - u; n = 0
            while H[int(np.clip(q[1] + M, 0, T - 1)), int(np.clip(q[0] + M, 0, T - 1))] < .9 and n < 60: q -= u * .5; n += 1
            m = (p + q) / 2; L = np.hypot(*(p - q)); 
            if L < 48: OBJ.setdefault('ponte', []).append([round(m[0], 2), round(m[1], 2), round(math.atan2(u[0], u[1]), 3), round((L + 2) / 6.6, 3), 1.0]); caixa_m = np.zeros((T, T), bool); caixa(caixa_m, m[0], m[1], 1.5, L / 2 + 2, math.atan2(u[0], u[1])); blq &= ~caixa_m; ult = a.copy()
PONTES = OBJ.get('ponte', [])
# recursos por nível e região
def tier(x, z): r = math.hypot(x, z); return 1 + sum(r > v for v in (72, 112, 165, 220, 268))
def reg(x, z): return int(pesos[:, int(np.clip(z + M, 0, T)), int(np.clip(x + M, 0, T))].argmax())
FAV = [dict(madeira=.52, fibra=.24, pedra=.12, minerio=.12), dict(pedra=.44, minerio=.24, fibra=.22, madeira=.10), dict(fibra=.46, madeira=.26, pedra=.12, minerio=.16), dict(minerio=.48, pedra=.26, madeira=.18, fibra=.08)]
REC = []; livre = lambda x, z: abs(x) < 298 and abs(z) < 298 and not ocup[int(z + M), int(x + M)] and not blq[int(z + M), int(x + M)]
for _, cx, cz in CHEFES: disco(ocup, cx, cz, 15)
MOB = []; ACAMP = []
TAB = [[('javali', 1), ('javali', 2), ('lobo', 3), ('aranha', 4), ('ente', 5), ('ente', 6)], [('cervo', 1), ('capivara', 2), ('onca', 3), ('bandido', 4), ('golem_brasa', 5), ('golem_brasa', 6)], [('cervo', 1), ('sapo', 2), ('sapo', 3), ('esqueleto', 4), ('esqueleto_mago', 5), ('esqueleto', 6)], [('cervo', 1), ('javali', 2), ('lobo_neve', 3), ('urso_neve', 4), ('golem', 5), ('golem', 6)]]
def camp(x, z, t, g):
    if t >= 4 or R.random() < .35:
        por('fogueira', x, z); por('tenda' if g != 3 else 'tenda_b', x + 4.5, z + 1.5, R.uniform(0, 6)); por('tenda_b', x - 3.5, z + 4, R.uniform(0, 6)); por('totem', x - 4, z - 3); por('caixotes', x + 3.5, z - 3.2)
        for k in range(5): a = k * .42 + R.uniform(0, 6); por('palicada', x + 9.5 * math.cos(a), z + 9.5 * math.sin(a), P2 - a)
n = 0
while len(ACAMP) < 46 and n < 4000:
    n += 1; x, z = R.uniform(-290, 290, 2); t = tier(x, z)
    if t < 3 or not livre(x, z) or any(math.hypot(x - a, z - b) < 38 for a, b, *_ in ACAMP): continue
    g = reg(x, z); b = TAB[g][t - 1][0]; hum = b in ('bandido', 'esqueleto', 'esqueleto_mago'); ACAMP.append((round(x, 1), round(z, 1), t, b)); 
    if hum: camp(x, z, t, g)
    elif g == 0 and b == 'aranha': [por('ninho', x + R.uniform(-5, 5), z + R.uniform(-5, 5)) for _ in range(3)]
    elif t >= 4: por('muro_ruina', x + 6, z - 5, R.uniform(0, 6)); por('coluna', x - 5, z - 5, R.uniform(0, 6)); por('coluna_inteira', x - 6, z + 4)
    MOB.append(dict(tipo=b, t=t, x=round(x, 1), z=round(z, 1), n=int(4 if t < 5 else 3) + (1 if hum else 0), r=7.5, lider=True)); disco(ocup, x, z, 9)
n = 0
while len(MOB) < 125 and n < 9000:
    n += 1; x, z = R.uniform(-290, 290, 2); t = tier(x, z)
    if not livre(x, z) or math.hypot(x, z) < 56 or any(math.hypot(x - m['x'], z - m['z']) < 23 for m in MOB): continue
    b = TAB[reg(x, z)][t - 1][0]; MOB.append(dict(tipo=b, t=t, x=round(x, 1), z=round(z, 1), n=2 if t < 5 else 1, r=6., lider=False)); disco(ocup, x, z, 2)
for (b, x, z), e, nome in zip(CHEFES, (2.6, 2.7, 3.2, 2.7), ('Rainha-Raiz', 'Colosso de Brasa', 'Sapo-Rei do Brejo', 'Colosso da Serra')):
    MOB.append(dict(tipo=b, t=6, x=x, z=z, n=1, r=2., chefe=nome, esc=e))
    for k in range(9): a = k * math.tau / 9; sx, sz = x + 16 * math.cos(a), z + 16 * math.sin(a); (por('coluna' if k % 2 else 'coluna_inteira', sx, sz, a) if dE[int(np.clip(sz + M, 0, T)), int(np.clip(sx + M, 0, T))] > 4 else None)
    por('cristal', x + 11, z + 9 * (1 if z <= 0 else -1), 0, 1.3)
QT = {1: 70, 2: 120, 3: 150, 4: 140, 5: 105, 6: 60}; ct = {k: 0 for k in QT}; n = 0; ult = []
grade = {}
def perto(x, z, d):
    i, j = int(x // 8), int(z // 8)
    return any(math.hypot(x - a, z - b) < d for u in (-1, 0, 1) for v in (-1, 0, 1) for a, b in grade.get((i + u, j + v), []))
while n < 60000 and any(ct[k] < QT[k] for k in QT):
    n += 1; x, z = R.uniform(-296, 296, 2); t = tier(x, z)
    if ct[t] >= QT[t] or not livre(x, z) or perto(x, z, 3.2): continue
    f = FAV[reg(x, z)]; tp = R.choice(list(f), p=list(f.values())); q = int(R.integers(2, 5)) if tp != 'madeira' else int(R.integers(2, 6)); tt = max(1, t - (R.random() < .3)); 
    if tp == 'minerio': tt = max(2, tt)
    for k in range(q):
        a, d = R.uniform(0, 6.28), 0 if k == 0 else R.uniform(3, 6.5); u, v = x + d * math.cos(a), z + d * math.sin(a)
        if not livre(u, v) or perto(u, v, 2.6): continue
        REC.append([tp, int(tt), round(u, 2), round(v, 2), round(R.uniform(0, 6.28), 2), round(R.uniform(.85, 1.15), 2)]); grade.setdefault((int(u // 8), int(v // 8)), []).append((u, v)); disco(ocup, u, v, 1.3); disco(blq, u, v, .55 if tp in ('madeira',) else (.95 if tp != 'fibra' else .0)); ct[t] += 1
# vegetação e pedras
VEG = [dict(carvalho=.26, carvalho_b=.24, pinheiro=.22, samambaia=.08, arbusto=.10, rocha=.04, rocha_grande=.02, tronco_caido=.02, cogumelos=.02), dict(acacia=.24, mandacaru=.18, arbusto_seco=.22, rocha_rubra=.22, rocha_rubra_grande=.12, ossada=.02), dict(morta=.18, morta_b=.16, salgueiro=.28, junco=.18, cogumelos_azul=.07, tronco_caido=.05, rocha=.08), dict(pinheiro_neve=.60, pinheiro=.08, rocha_neve=.20, rocha_neve_grande=.10, cristal=.02)]
n = 0; tot = 0
dens = nz(16, 40)
while tot < 3900 and n < 60000:
    n += 1; x, z = R.uniform(-316, 316, 2); i, j = int(x + M), int(z + M)
    if ocup[j, i] or R.random() > .35 + .65 * st(-.8, .8, dens[j, i]) or perto(x, z, 2.2): continue
    g = reg(x, z) if R.random() < float(fora[j, i]) else 0; v = VEG[g]; b = R.choice(list(v), p=np.array(list(v.values())) / sum(v.values())); por(b, x, z, R.uniform(0, 6.28), R.uniform(.8, 1.3) if 'rocha' not in b else R.uniform(.7, 1.5)); grade.setdefault((int(x // 8), int(z // 8)), []).append((x, z)); disco(ocup, x, z, 1.1 if b not in ('samambaia', 'junco') else .5); tot += 1
for _ in range(26):
    x, z = R.uniform(-280, 280, 2)
    if livre(x, z) and RA[int(z + M), int(x + M)] > 90: por(R.choice(['arco_ruina', 'muro_ruina', 'coluna']), x, z, R.uniform(0, 6.28)); disco(ocup, x, z, 3)
# enfeite miúdo sem colisão
nm = 0
while nm < 2600:
    x, z = R.uniform(-300, 300, 2); i, j = int(x + M), int(z + M)
    if H[j, i] < .8 or blq[j, i] or dentro_b[j, i] or dE[j, i] < 3: nm += 1; continue
    g = reg(x, z) if fora[j, i] > .5 else 0; b = R.choice([['flor_a', 'flor_b', 'flor_c', 'samambaia', 'seixos'], ['seixos', 'arbusto_seco', 'flor_c', 'seixos', 'seixos'], ['junco', 'samambaia', 'cogumelos', 'junco', 'seixos'], ['seixos', 'seixos', 'arbusto_seco', 'flor_a', 'seixos']][g]); por(b, x, z, R.uniform(0, 6.28), R.uniform(.7, 1.2), False); nm += 1
BAUS = []
for a in ACAMP[::2]: BAUS.append([round(a[0] + 2.5, 1), round(a[1] + 2.5, 1), a[2]])
Image.fromarray((blq * 255).astype(np.uint8)).save(f'{SAI}/dados/bloqueio.png'); Image.fromarray(np.where(pesos.max(0) > 0, pesos.argmax(0), 0).astype(np.uint8)[:T, :T] * 60).save(f'{SAI}/dados/regiao.png')
json.dump(dict(objetos=OBJ, recursos=REC, criaturas=MOB, baus=BAUS, agua=AGUA, acampamentos=ACAMP), open(f'{SAI}/dados/mundo.json', 'w'), separators=(',', ':'))
# mapa ilustrado
COR = np.array([(116, 148, 72), (150, 118, 80), (128, 122, 116), (188, 178, 160), (196, 112, 74), (234, 240, 248), (92, 98, 66), (104, 116, 58)], float); im = np.tensordot(W, COR, (0, 0)); s = np.clip(1 + (gx * -.6 + gy * -.6), .55, 1.45); im = im * s[..., None]; ag = H < AGUA; im[ag] = np.array([70, 128, 150]) * (1 + .12 * np.clip(H[ag], -2, 0))[:, None]; ps = np.clip(im, 0, 255).astype(np.uint8)[:T, :T]
from PIL import ImageDraw
I = Image.fromarray(ps).resize((1280, 1280), Image.LANCZOS); D = ImageDraw.Draw(I); pt = lambda x, z: ((x + M) * 2, (z + M) * 2)
for n, L in OBJ.items():
    c = dict(carvalho=(62, 104, 44), carvalho_b=(80, 122, 50), pinheiro=(48, 88, 58), pinheiro_neve=(120, 150, 150), salgueiro=(70, 92, 52), acacia=(150, 150, 70), morta=(72, 66, 58), morta_b=(72, 66, 58)).get(n)
    if c: [D.ellipse([pt(o[0], o[1])[0] - 3, pt(o[0], o[1])[1] - 3, pt(o[0], o[1])[0] + 3, pt(o[0], o[1])[1] + 3], fill=c) for o in L]
    if n in TAM and n != 'palicada':
        w, p = TAM[n]; [D.polygon([pt(o[0] + u * math.cos(o[2]) + v * math.sin(o[2]), o[1] - u * math.sin(o[2]) + v * math.cos(o[2])) for u, v in ((-w, -p), (w, -p), (w, p), (-w, p))], fill=(120, 110, 100) if n == 'muralha' else (170, 74, 56), outline=(50, 40, 36)) for o in L]
I.save(f'{SAI}/dados/mapa.png'); print('rec', len(REC), 'mobs', len(MOB), 'objs', sum(map(len, OBJ.values())), 'pontes', len(PONTES), {k: len(v) for k, v in OBJ.items() if len(v) > 60})
