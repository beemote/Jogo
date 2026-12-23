"""O continente: grafo de zonas e um arquivo .zn por zona (relevo, tinta, colisão, mapa e povoamento, tudo comprimido).
uso: continente.py grafo | continente.py zona id1,id2 | continente.py lote k n   (lote k de n)"""
import numpy as np, json, os, sys, math, io, zlib, struct
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt as dte, label
AQ = os.path.dirname(os.path.abspath(__file__)); SAI = os.path.join(AQ, '..', 'dados'); W_, H_ = 19, 13; P2 = math.pi / 2; hip = math.hypot
st = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
# 0 mata 1 chapada 2 brejo 3 serra 4 campina 5 ipezal 6 cinzal 7 lumeeira
BIO = ['mata', 'chapada', 'brejo', 'serra', 'campina', 'ipezal', 'cinzal', 'lumeeira']
NOM = [(['Mata', 'Capão', 'Bosque', 'Trilha', 'Clareira', 'Grota'], ['do Cambará', 'do Sabiá', 'da Peroba', 'do Jequitibá', 'do Macuco', 'da Embira', 'do Cipó', 'da Imbuia', 'do Tucano', 'do Mutum', 'da Canjerana', 'da Paca', 'do Bugio', 'do Pau-ferro', 'da Aroeira', 'do Xaxim']),
       (['Chapada', 'Mesa', 'Barranco', 'Lajedo', 'Quebrada', 'Talhado'], ['Rubra', 'do Gavião', 'do Mandacaru', 'da Seriema', 'do Carcará', 'do Umbuzeiro', 'da Cascavel', 'do Sol Alto', 'do Calango', 'do Xique-xique', 'da Pedra Quente', 'do Vaqueiro', 'da Poeira', 'do Teiú', 'do Angico', 'da Sede']),
       (['Brejo', 'Charco', 'Igarapé', 'Várzea', 'Lagoa', 'Banhado'], ['Fundo', 'do Socó', 'da Sucuri', 'das Taboas', 'do Jaburu', 'da Neblina', 'do Sapo-ferreiro', 'da Garça', 'do Lodo', 'dos Afogados', 'da Traíra', 'da Lua Baixa', 'do Aguapé', 'do Caboclo', 'da Capivara', 'do Silêncio']),
       (['Serra', 'Pico', 'Garganta', 'Encosta', 'Passo', 'Cume'], ['Branca', 'do Sincelo', 'da Araucária', 'do Vento Sul', 'da Geada', 'do Urso', 'do Pinhão', 'da Neve Velha', 'do Falcão', 'dos Monges', 'do Granizo', 'da Cerração', 'do Lobo', 'do Frio', 'da Pedra Lisa', 'do Eco']),
       (['Campo', 'Coxilha', 'Pago', 'Rincão', 'Invernada', 'Querência'], ['do Quero-quero', 'da Ema', 'do Tropeiro', 'do Trigo Bravo', 'do Potro', 'da Boiada', 'do Minuano', 'do Laço', 'do João-de-barro', 'da Estância', 'do Butiá', 'do Capim-ouro', 'da Cancela', 'da Tapera', 'do Umbu', 'do Pealo']),
       (['Ipezal', 'Jardim', 'Alameda', 'Vale', 'Florada', 'Recanto'], ['Rosado', 'da Primavera', 'do Beija-flor', 'das Pétalas', 'da Jacutinga', 'da Quaresmeira', 'do Manacá', 'da Paineira', 'da Cigarra', 'da Borboleta', 'do Perfume', 'da Noiva', 'da Sanhaço', 'da Mirra', 'do Orvalho', 'da Aurora']),
       (['Cinzal', 'Fornalha', 'Ermo', 'Queimada', 'Cratera', 'Desterro'], ['Velho', 'do Carvão', 'da Fuligem', 'dos Ossos', 'do Breu', 'da Brasa Morta', 'do Urubu', 'do Lamento', 'da Escória', 'do Ferro Frio', 'sem Nome', 'da Última Fogueira', 'dos Enforcados', 'do Rei Caído', 'da Ferrugem', 'do Açoite']),
       (['Lumeeira', 'Véu', 'Espelho', 'Campo de Luz', 'Sonho', 'Coroa'], ['das Estrelas', 'da Lua Nova', 'do Cristal', 'dos Vaga-lumes', 'da Boitatá', 'da Mãe-do-ouro', 'do Fogo-fátuo', 'Violeta', 'do Encanto', 'da Aurora Fria', 'da Iara', 'do Curupira', 'dos Encantados', 'do Quartzo', 'do Eclipse', 'do Silfo'])]
CID = [('porto_ipe', 'Porto Ipê', 0, 9, 10, [[1., 1., 1.], 0]), ('barro_alto', 'Barro Alto', 1, 14, 9, [[.86, .55, .22], 1]), ('palafitas', 'Palafitas', 2, 5, 11, [[.30, .50, .40], 2]), ('santa_nevoa', 'Santa Névoa', 3, 3, 7, [[.34, .46, .66], 3]),
       ('estancia', 'Estância Dourada', 4, 13, 11, [[.80, .66, .26], 1]), ('vila_florada', 'Vila Florada', 5, 6, 5, [[.74, .34, .56], 2]), ('forte_cinza', 'Forte Cinza', 6, 10, 4, [[.27, .25, .30], 3]), ('lumiar', 'Lumiar', 7, 15, 5, [[.46, .36, .78], 1])]
def grafo():
    R = np.random.default_rng(431); n1 = gaussian_filter(R.normal(0, 1, (H_, W_)), 1.1); n1 /= n1.std(); Z = {}
    cc = {(c[3], c[4]): c for c in CID}; centros = [(c[3], c[4], c[2]) for c in CID] + [(2, 10, 2), (8, 8, 2), (17, 8, 1), (1, 4, 3), (4, 2, 3), (8, 1, 6), (12, 1, 6), (16, 2, 7), (9, 12, 4), (11, 7, 0), (4, 9, 0), (17, 5, 2), (13, 6, 1), (6, 3, 5), (12, 10, 5), (10, 6, 5), (7, 7, 4)]
    for y in range(H_):
        for x in range(W_):
            if (x, y) not in cc and ((x - 9) / 9.6) ** 2 + ((y - 6) / 6.7) ** 2 + .13 * n1[y, x] > 1.0: continue
            d = sorted((hip(x - a, (y - b) * 1.15) + R.uniform(0, .55), k) for a, b, k in centros); bio = d[0][1]
            t = int(np.clip(round(2.2 + (11.4 - y) * .57 + .45 * n1[y, x]), 2, 8)); cd = hip(x - 9, y - 10)
            if cd < 1.6: t = 2 if cd < 1.1 else 3
            Z[(x, y)] = dict(gx=x, gy=y, bio=bio, t=t, tipo='ermo', viz={})
    for k, c in cc.items(): Z[k] = dict(gx=k[0], gy=k[1], bio=c[2], t=2, tipo='cidade', id=c[0], nome=c[1], cor=c[5][0], planta=c[5][1], viz={})
    usados = set()
    for k in Z:
        z = Z[k]
        if 'id' in z: continue
        while True:
            a, b = NOM[z['bio']]; i, j = R.integers(len(a)), R.integers(len(b)); nm = a[i] + ' ' + b[j]
            if nm not in usados: break
        usados.add(nm); z['nome'] = nm; z['id'] = f'z{k[0]:02d}{k[1]:02d}'
    # estradas: árvore que cobre tudo + parte das ligações que sobram
    L = [(k, (k[0] + dx, k[1] + dy), s, o) for k in Z for dx, dy, s, o in ((1, 0, 'L', 'O'), (0, 1, 'S', 'N')) if (k[0] + dx, k[1] + dy) in Z]; R.shuffle(L); L = [tuple(map(lambda v: tuple(int(q) for q in v) if not isinstance(v, str) else v, l)) for l in L]
    pai = {k: k for k in Z}
    def raiz(a):
        while pai[a] != a: a = pai[a]
        return a
    for a, b, s, o in L:
        ra, rb = raiz(a), raiz(b); fica = ra != rb
        if fica: pai[ra] = rb
        if fica or 'cidade' in (Z[a]['tipo'], Z[b]['tipo']) or R.random() < .62: Z[a]['viz'][s] = Z[b]['id']; Z[b]['viz'][o] = Z[a]['id']
    ilha = {raiz(k) for k in Z}; print('zonas', len(Z), 'pedaços', len(ilha), 'por nível', {t: sum(z['t'] == t for z in Z.values()) for t in range(2, 9)}, 'por bioma', [sum(z['bio'] == b for z in Z.values()) for b in range(8)])
    # covis dos grandes chefes: a zona mais funda de cada bioma
    CH = [('Mãe-da-Mata', 'ente', 3.0), ('Tatu-Montanha', 'golem', 3.0), ('Cobra-Grande', 'sucuri', 2.6), ('Avô do Inverno', 'urso_neve', 3.2), ('Touro de Bronze', 'touro', 2.6), ('Onça-Pajé', 'onca', 3.4), ('Cavaleiro sem Rosto', 'rei_ferro', 1.0), ('Boitatá', 'boitata', 2.8)]
    usa = set()
    for b in range(8):
        c = [z for z in Z.values() if z['bio'] == b and z['tipo'] == 'ermo']; m = max(c, key=lambda z: (z['t'], -z['gy'])); m['covil'] = [CH[b][0], CH[b][1], CH[b][2]]; usa.add(m['id'])
    for z in Z.values():
        if z['tipo'] == 'cidade' or 'covil' in z: continue
        q = ['ruina', 'aldeia', 'fortaleza', 'cemiterio', 'cristais', 'santuario', 'mina', 'feira']; z['cenas'] = [str(s) for s in R.choice(q, 3 if z['t'] > 3 else 2, replace=False)]
    json.dump(sorted(Z.values(), key=lambda z: (z['gy'], z['gx'])), open(f'{SAI}/continente.json', 'w'), ensure_ascii=False, separators=(',', ':'))

TAM = dict(casa_a=(2.5, 2.2), casa_b=(2.9, 2.3), casa_c=(2.2, 2.0), casa_torre=(3.0, 2.8), prefeitura=(3.6, 2.9), forja=(2.6, 1.9), fornalha=(1.7, 1.7), serraria=(2.6, 1.5), curtume=(2.4, 1.5), tear=(2.2, 1.5), cantaria=(2.2, 1.6), mercado=(4.2, 1.2), banco=(2.8, 2.6), estabulo=(3.1, 1.8), muralha=(4.0, .9), tenda=(1.6, 1.6), tenda_b=(1.6, 1.6), barraca=(1.2, .6), barraca_b=(1.2, .6), carroca=(.8, 1.2), palicada=(1.8, .3), muro_ruina=(1.8, .4), cerca=(1.1, .25))
RAIO = dict(torre=1.9, fonte=2.4, poco=1.0, fogueira=.7, totem=.5, poste=.25, caixotes=.7, barris=.7, coluna=.5, coluna_inteira=.5, rocha=.7, rocha_grande=1.2, rocha_rubra=.7, rocha_rubra_grande=1.2, rocha_neve=.7, rocha_neve_grande=1.2, rocha_cinza=.7, rocha_cinza_grande=1.2, rocha_luz=.7, cristal=.7, cristal_luz=.8, ossada=1.2, tronco_caido=.7, carvalho=.4, carvalho_b=.4, pinheiro=.4, pinheiro_neve=.4, pinheiro_luz=.4, morta=.4, morta_b=.4, morta_c=.4, salgueiro=.45, acacia=.35, mandacaru=.35, ipe_amarelo=.4, ipe_rosa=.4, ipe_branco=.4, buriti=.35, ninho=.8)
VEG = [dict(carvalho=.24, carvalho_b=.22, pinheiro=.16, buriti=.08, samambaia=.08, arbusto=.10, rocha=.04, rocha_grande=.03, tronco_caido=.03, cogumelos=.02), dict(acacia=.24, mandacaru=.18, arbusto_seco=.22, rocha_rubra=.22, rocha_rubra_grande=.12, ossada=.02), dict(morta=.12, morta_b=.10, salgueiro=.28, buriti=.10, junco=.20, cogumelos_azul=.07, tronco_caido=.05, rocha=.08), dict(pinheiro_neve=.60, pinheiro=.08, rocha_neve=.20, rocha_neve_grande=.10, cristal=.02),
       dict(acacia=.22, carvalho_b=.16, arbusto=.20, arbusto_seco=.22, rocha=.10, rocha_grande=.05, tronco_caido=.05), dict(ipe_amarelo=.24, ipe_rosa=.26, ipe_branco=.08, carvalho_b=.10, arbusto=.14, samambaia=.10, rocha=.08), dict(morta_c=.42, morta_b=.10, rocha_cinza=.26, rocha_cinza_grande=.14, ossada=.05, tronco_caido=.03), dict(pinheiro_luz=.44, cristal_luz=.10, cogumelos_azul=.18, samambaia=.08, rocha_luz=.20)]
MIU = [['flor_a', 'flor_b', 'flor_c', 'samambaia', 'seixos'], ['seixos', 'arbusto_seco', 'flor_c', 'seixos'], ['junco', 'samambaia', 'cogumelos', 'junco', 'seixos'], ['seixos', 'seixos', 'arbusto_seco', 'flor_a'], ['tufo_alto', 'flor_c', 'tufo_alto', 'flor_a', 'arbusto_seco'], ['flor_b', 'flor_b', 'flor_a', 'samambaia', 'flor_c'], ['seixos', 'arbusto_seco', 'seixos'], ['cogumelos_azul', 'flor_a', 'samambaia', 'seixos']]
FAV = [dict(madeira=.52, fibra=.24, pedra=.12, minerio=.12), dict(pedra=.44, minerio=.24, fibra=.22, madeira=.10), dict(fibra=.46, madeira=.26, pedra=.12, minerio=.16), dict(minerio=.48, pedra=.26, madeira=.18, fibra=.08), dict(fibra=.50, madeira=.12, pedra=.26, minerio=.12), dict(madeira=.40, fibra=.34, pedra=.14, minerio=.12), dict(minerio=.38, pedra=.38, madeira=.14, fibra=.10), dict(minerio=.28, fibra=.28, madeira=.26, pedra=.18)]
# bichos por bioma: (nome, nível mínimo, nível máximo)
BIX = [[('javali', 1, 4), ('lobo', 2, 6), ('capivara', 1, 3), ('aranha', 3, 7), ('ente', 5, 8), ('druida', 4, 8)], [('capivara', 1, 3), ('onca', 2, 6), ('bandido', 3, 8), ('escorpiao', 3, 7), ('golem_brasa', 5, 8), ('tatu', 2, 6)], [('sapo', 1, 5), ('jacare', 2, 7), ('esqueleto', 3, 8), ('esqueleto_mago', 4, 8), ('sucuri', 5, 8)], [('javali', 1, 3), ('lobo_neve', 2, 6), ('urso_neve', 4, 8), ('golem', 4, 7), ('golem_gelo', 5, 8), ('monge', 4, 8)],
       [('cervo', 1, 3), ('javali', 1, 4), ('touro', 3, 7), ('bandido', 3, 8), ('onca', 4, 8), ('ema_brava', 2, 5)], [('cervo', 1, 3), ('vespa', 2, 6), ('onca', 3, 7), ('druida', 4, 8), ('ente', 5, 8), ('aranha', 3, 6)], [('esqueleto', 2, 8), ('golem_brasa', 4, 8), ('cavaleiro', 4, 8), ('escorpiao', 3, 7), ('esqueleto_mago', 4, 8)], [('lobo', 2, 5), ('vespa', 3, 7), ('ente', 4, 8), ('encantado', 4, 8), ('golem_gelo', 5, 8)]]
GENTE = ('bandido', 'esqueleto', 'esqueleto_mago', 'druida', 'monge', 'cavaleiro', 'encantado')
COR = np.array([(116, 148, 72), (150, 118, 80), (128, 122, 116), (188, 178, 160), (196, 112, 74), (234, 240, 248), (92, 98, 66), (104, 116, 58)], float)
TOM = [(1, 1, 1), (1, 1, 1), (1, 1, 1), (1, 1, 1), (1.22, 1.06, .62), (1.06, 1.02, .92), (.62, .56, .60), (.72, .82, 1.16)]
AGUA = .35
def curva(p, n=500):
    p = np.array(p, float); o = []
    for v in np.linspace(0, len(p) - 1, n): i = min(int(v), len(p) - 2); f = v - i; a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]; o.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(o)
def zona(z):
    cid = z['tipo'] == 'cidade'; T = 288 if cid else 384; M = T // 2; bio = z['bio']; t0 = z['t']; sem = zlib.crc32(z['id'].encode()); R = np.random.default_rng(sem)
    yy, xx = np.mgrid[0:T + 1, 0:T + 1].astype(float); X, Z = xx - M, yy - M; RA = np.hypot(X, Z); mx = np.maximum(abs(X), abs(Z))
    def nz(e, s): g = gaussian_filter(np.random.default_rng(sem + s).normal(0, 1, (T + 1, T + 1)), e, mode='reflect'); return g / g.std()
    aberto = st(52, 78, mx) if cid else 1.; H = 2 + aberto * (nz(24, 1) * 1.4 + nz(9, 2) * .35)
    if bio in (3, 7): H += aberto * (st(-.6, 1.6, nz(30, 5)) * (7 if bio == 3 else 4) + nz(14, 6) * 1.4)
    if bio in (1, 6): m = nz(18, 8); H += aberto * (3.6 * st(.35, .5, m) + 3.2 * st(1.05, 1.2, m))
    if bio == 2: H -= aberto * (1.5 + .9 * st(-.1, .8, nz(12, 9)))
    if bio == 4: H = 2 + aberto * (nz(30, 1) * 1.7 + 1.2)
    L = M - 24; borda = st(L, M - 6, mx); H += borda * (10 + 3 * nz(6, 10))
    # saídas e estradas
    PS = {}
    for s in z['viz']: k = 0. if cid else float(R.uniform(-.5, .5) * M); PS[s] = {'N': (k, -L), 'S': (k, L), 'L': (L, k), 'O': (-L, k)}[s]
    centro = (0., 0.) if cid else (float(R.uniform(-.25, .25) * M), float(R.uniform(-.25, .25) * M)); EST = []
    for s, p in PS.items():
        de = {'N': (0, -44), 'S': (0, 44), 'L': (44, 0), 'O': (-44, 0)}[s] if cid else centro
        d = np.subtract(p, de); n = np.array([-d[1], d[0]]) / (hip(*d) + 1e-6); q = [np.add(de, d * f) + n * R.uniform(-1, 1) * (6 if cid else 26) * (0 < f < 1) for f in (0, .35, .7, 1)]
        v = {'N': (0, -1), 'S': (0, 1), 'L': (1, 0), 'O': (-1, 0)}[s]; q[2] = q[2] if cid else np.array([p[0] - v[0] * 34, p[1] - v[1] * 34]) + n * R.uniform(-6, 6); EST.append(curva(q + [np.add(p, np.multiply(v, 14))]))
    def dist(c): m = np.ones((T + 1, T + 1)); i = np.clip(np.round(c + M).astype(int), 0, T); m[i[:, 1], i[:, 0]] = 0; return dte(m)
    dE = np.minimum.reduce([dist(c) for c in EST]) if EST else np.full((T + 1, T + 1), 99.); suave = np.minimum(gaussian_filter(H, 8), 2.6 + 12 * (bio in (3, 7))); k = 1 - st(3, 11, dE); H = H * (1 - k) + suave * k
    # água
    prob = [.6, .25, 1., .4, .45, .6, .15, .5][bio]; lag = []
    if R.random() < prob:
        a = R.uniform(0, 6.28); p = [(math.cos(a) * M * 1.2, math.sin(a) * M * 1.2)] + [(math.cos(a) * M * f + R.uniform(-45, 45), math.sin(a) * M * f + R.uniform(-45, 45)) for f in (.6, .1, -.5)] + [(-math.cos(a) * M * 1.2, -math.sin(a) * M * 1.2)]
        if cid: b = a + P2; p = [(q[0] * 1. + math.cos(b) * 84, q[1] + math.sin(b) * 84) for q in p]
        r = 4 + 2 * st(0, 1, nz(26, 12)); f = 1 - st(r - 1.5, r + 8, dist(curva(p, 1400))); H = H * (1 - f) - 1.6 * f
    for _ in range(int(R.integers(0, 3)) + 3 * (bio == 2)):
        x, y, r = *R.uniform(-.7 * M, .7 * M, 2), R.uniform(10, 21)
        if hip(x - centro[0], y - centro[1]) < (92 if cid else 34) or dist(np.array([[x, y]]))[dE < 6].min(initial=99) < r + 6: continue
        f = 1 - st(r - 5, r + 7, np.hypot(X - x, (Z - y) * R.uniform(.8, 1.3))); H = H * (1 - f) - 1.5 * f
    if cid: c = 1 - st(50, 64, mx * .75 + RA * .25); H = H * (1 - c) + 2. * c
    # platô das saídas e do covil
    for s, p in PS.items(): q = np.hypot(X - p[0], Z - p[1]); f = 1 - st(6, 15, q); H = H * (1 - f) + 2.2 * f
    cov = None
    if 'covil' in z:
        cov = max(((x, y) for x in np.arange(-M + 60, M - 60, 12.) for y in np.arange(-M + 60, M - 60, 12.)), key=lambda c: min([hip(c[0] - p[0], c[1] - p[1]) for p in PS.values()]) + min(0, dE[int(c[1] + M), int(c[0] + M)] - 34) * 4); q = np.hypot(X - cov[0], Z - cov[1]); f = 1 - st(20, 32, q); H = H * (1 - f) + 2.4 * f
    H = np.clip(H, -2.2, 49); gy, gx = np.gradient(H); incl = np.hypot(gx, gy)
    W = np.zeros((8, T + 1, T + 1)); q = nz(9, 20)
    W[0] = [1, .22, .7, .30, 1.1, 1.05, .10, .85][bio]
    if bio == 0: W[7] = st(.2, 1., nz(8, 23)) * .9
    if bio == 1: W[4] = 1.5 * st(-1.2, .2, q); W[1] += .4 * st(.4, 1.2, nz(7, 24))
    if bio == 2: W[6] = 1.0 * st(-.4, .8, q) + st(.95, .4, H) * 1.5
    if bio == 3: W[5] = 2. * st(-1.0, .1, q + .25 * (H - 3)); W[7] = .3
    if bio == 4: W[1] += .5 * st(.7, 1.5, nz(7, 24)); W[7] = .3 * st(.2, 1., nz(8, 23))
    if bio == 5: W[7] = .55 * st(.3, 1.1, nz(8, 23)); W[1] += .3 * st(.9, 1.6, nz(7, 24))
    if bio == 6: W[1] += .9; W[2] += .7 * st(-.3, .8, q); W[6] += .7 * st(.2, 1., nz(8, 23))
    if bio == 7: W[7] = .4 * st(.2, 1., nz(8, 23)); W[2] += .5 * st(.7, 1.4, q); W[5] += .5 * st(.9, 1.6, nz(10, 25))
    pd = st(.62, .95, incl); W *= 1 - pd * .95; W[2] += pd * 1.3; e = 1 - st(2., 4.2, dE + .7 * nz(3, 25)); W *= 1 - e * .92; W[1] += e
    if cid:
        dentro = mx < 45; pl = z['planta']; rua = dentro & ((abs(X) < 4.2) | (abs(Z) < 4.2) | (mx < 12.5) | ((abs(abs(X) - 22.5) < 1.9) & (mx < 41)) | ((abs(abs(Z) - 22.5) < 1.9) & (mx < 41)))
        if pl == 2: rua |= abs(RA - 23) < 2.4
        rs = gaussian_filter(rua.astype(float), 1.); W *= 1 - rs; W[3] += rs; W[1] += .35 * (dentro & ~rua) * st(-.2, .8, nz(4, 26))
    if cov: q = np.hypot(X - cov[0], Z - cov[1]); f = (1 - st(17, 23, q)) * .7; W *= 1 - f; W[2 if bio != 6 else 1] += f
    W = np.maximum(W, 0) ** 1.3; W /= W.sum(0) + 1e-6
    blq = (H[:T, :T] < -.55) | (incl[:T, :T] > 1.25) | (mx[:T, :T] > L + 6); ocup = np.zeros((T, T), bool); OBJ = {}
    def janela(x, z_, q): return [int(np.clip(v, 0, T)) for v in (x + M - q, x + M + q + 1, z_ + M - q, z_ + M + q + 1)]
    def disco(m, x, z_, r, v=True): a, b, c, d = janela(x, z_, r + 1); m[c:d, a:b][np.hypot(X[c:d, a:b] + .5 - x, Z[c:d, a:b] + .5 - z_) <= r] = v
    def caixa(m, x, z_, w, p, r, f=0.):
        a, b, c, d = janela(x, z_, w + p + f + 2); u, v = X[c:d, a:b] + .5 - x, Z[c:d, a:b] + .5 - z_; m[c:d, a:b] |= (abs(u * math.cos(r) - v * math.sin(r)) <= w + f) & (abs(u * math.sin(r) + v * math.cos(r)) <= p + f)
    def por(n, x, z_, r=0., e=1., solido=True):
        OBJ.setdefault(n, []).append([round(float(x), 2), round(float(z_), 2), round(float(r), 3), round(float(e), 3)])
        if solido and n in TAM: caixa(blq, x, z_, TAM[n][0] * e, TAM[n][1] * e, r); caixa(ocup, x, z_, TAM[n][0] * e, TAM[n][1] * e, r, 1.2)
        elif solido and n in RAIO: disco(blq, x, z_, RAIO[n] * e); disco(ocup, x, z_, RAIO[n] * e + .8)
        if n == 'portao': [disco(blq, x + s * 3 * math.cos(r), z_ - s * 3 * math.sin(r), 1.7) for s in (-1, 1)]
    if cid:
        G = [('mercado', 17.5, -15.5, 0), ('casa_torre', 33, -33, 0), ('prefeitura', -14.5, -16.5, 0), ('banco', -33, -13, P2), ('casa_c', -15, -34, 0), ('forja', -13.5, 14.5, math.pi), ('fornalha', -30, 13, math.pi), ('cantaria', -14, 31, 0), ('curtume', -32, 31, 0), ('tear', 13.5, 14.5, math.pi), ('serraria', 31, 13.5, math.pi), ('estabulo', 15, 32, math.pi)]
        pq = [i for i, g in enumerate(G) if g[0] not in ('mercado', 'casa_torre', 'prefeitura', 'banco')]; tr = list(pq); R.shuffle(tr); gr = [i for i in range(len(G)) if i not in pq]; tg = [gr[1], gr[0], gr[3], gr[2]] if pl == 3 else gr; sw = dict(zip(pq, tr)); sw.update(dict(zip(gr, gr)))
        fl = -1 if pl in (1, 3) else 1
        for i, g in enumerate(G): p = G[sw[i]]; por(g[0], p[1] * fl, p[2], p[3] * fl if p[3] != math.pi else p[3])
        for n, x, y, r in (('casa_a', 16, -34, 0), ('casa_b', 35, -14, -P2), ('casa_a', -34, -33, 0), ('casa_b', 33, 32, P2), ('fonte', 0, 0, 0), ('poco', 27, -26.5, .4), ('barraca', 9, -8.5, -.5), ('barraca_b', -8.8, -9, .5), ('barraca_b', 9, 8.2, math.pi + .5), ('barraca', -8.8, 8.4, math.pi - .5), ('carroca', -22, 38, 1.2), ('carroca', 38, 5.5, 1.5), ('caixotes', 24.5, -10, 0), ('barris', -8, 19, 0), ('caixotes', 38, 20, 1), ('barris', 11, -39, 0), ('barris', -38, -22, 0), ('caixotes', -38, 22, 2), ('caixotes', 7, 38, .5)): por(n, x * fl, y, r * fl)
        for s in (-1, 1):
            for k in range(5): u = 8.55 + k * 7.88; [por('muralha', s * u, zz, 0 if zz > 0 else math.pi) for zz in (-46, 46)]; [por('muralha', q, s * u, P2 if q > 0 else -P2) for q in (-46, 46)]
            [por('torre', s * 46, q * 46) for q in (-1, 1)]
        for s, (x, y, r) in dict(N=(0, -46, math.pi), S=(0, 46, 0), L=(46, 0, P2), O=(-46, 0, -P2)).items():
            por('portao', x, y, r)
            if s not in PS: por('carroca', x * .98 + (1.2 if x == 0 else 0), y * .98, r); por('caixotes', x - (1.4 if x == 0 else 0), y - (1.4 if y == 0 else 0), 1.); disco(blq, x, y, 3.)
        for x, y in ((6, -6), (-6, 6), (6, 6), (-6, -6), (5.2, -30), (-5.2, 30), (30, 5.2), (-30, -5.2), (5.2, 38), (-5.2, -38), (22.5, -22.5), (-22.5, 22.5), (22.5, 22.5), (-22.5, -22.5)): por('poste', x, y, math.atan2(-x, -y) - P2)
        arv = [q for q in VEG[bio] if 'rocha' not in q and q not in ('ossada', 'tronco_caido', 'junco', 'cristal', 'cristal_luz')] + MIU[bio]
        for _ in range(420):
            x, y = R.uniform(-43, 43, 2)
            if rua[int(y + M), int(x + M)] or ocup[int(y + M), int(x + M)]: continue
            n = str(R.choice(arv)); por(n, x, y, R.uniform(0, 6.28), R.uniform(.75, 1.) if n not in RAIO else R.uniform(.7, .85)); disco(ocup, x, y, 1.6 if n in RAIO else .8)
        ocup |= mx[:T, :T] < 49
    ocup |= (dE[:T, :T] < 4) | (H[:T, :T] < .7) | (incl[:T, :T] > .85) | (mx[:T, :T] > L - 4)
    if cov: disco(ocup, *cov, 23)
    for p in PS.values(): disco(ocup, *p, 13)
    for c in EST:
        ult = None; hh = lambda p: H[int(np.clip(p[1] + M, 0, T - 1)), int(np.clip(p[0] + M, 0, T - 1))]
        for a, b in zip(c, c[4:]):
            if hh(a) < .2 and (ult is None or np.hypot(*(a - ult)) > 26):
                d = b - a; u = d / (np.hypot(*d) + 1e-6); p, q = a.copy(), a - u; n = 0
                while hh(p) < .9 and n < 70: p += u * .5; n += 1
                n = 0
                while hh(q) < .9 and n < 70: q -= u * .5; n += 1
                m = (p + q) / 2; LL = np.hypot(*(p - q)); ult = a
                if LL < 50: OBJ.setdefault('ponte', []).append([round(m[0], 2), round(m[1], 2), round(math.atan2(u[0], u[1]), 3), round((LL + 2) / 6.6, 3), 1.0]); k = np.zeros((T, T), bool); caixa(k, m[0], m[1], 1.5, LL / 2 + 1.5, math.atan2(u[0], u[1])); blq[k] = False
    # aterro: onde a estrada ainda bate em água funda ou degrau, o chão sobe e o caminho abre
    jp = np.zeros((T, T), bool)
    for o in OBJ.get('ponte', []): caixa(jp, o[0], o[1], 7, o[3] * 3.3, o[2])
    def saidas_soltas():
        Lb, _ = label(~blq); vi = [Lb[int(np.clip(p[1] + M - np.sign(p[1]) * 5 * (abs(p[1]) >= L - 1), 0, T - 1)), int(np.clip(p[0] + M - np.sign(p[0]) * 5 * (abs(p[0]) >= L - 1), 0, T - 1))] for p in PS.values()]
        pr = max(set(vi), key=vi.count); return sum(v != pr or v == 0 for v in vi)
    for forte in (False, True):
        if forte and not saidas_soltas(): break
        for c in EST:
            for x, y in c[::2]:
                i, j = int(x + M), int(y + M)
                if max(abs(x), abs(y)) > L + 1 or not (0 <= i < T and 0 <= j < T) or not blq[j, i] or (jp[j, i] and not forte) or (cid and max(abs(x), abs(y)) < 50): continue
                A_, B_, C_, D_ = janela(x, y, 8); D_ += 1; B_ += 1; rr_ = np.hypot(X[C_:D_, A_:B_] - x, Z[C_:D_, A_:B_] - y); sub = H[C_:D_, A_:B_]; f = 1 - st(2.6, 7, rr_); alvo_ = np.maximum(sub, 1.0) if sub.min() < .2 else sub * .4 + sub.mean() * .6; H[C_:D_, A_:B_] = sub * (1 - f) + alvo_ * f; disco(blq, x, y, 2.4, False)
    livre = lambda x, y: abs(x) < L - 5 and abs(y) < L - 5 and not ocup[int(y + M), int(x + M)] and not blq[int(y + M), int(x + M)]
    MOB, BAU, ENT, REC, SAIDAS = [], [], [], [], []
    for s, p in PS.items(): r = {'N': 0, 'S': math.pi, 'L': -P2, 'O': P2}[s]; SAIDAS.append(dict(l=s, x=round(p[0], 1), z=round(p[1], 1), r=round(r, 3), para=z['viz'][s])); [disco(blq, p[0] + k * 2.0 * math.cos(r), p[1] - k * 2.0 * math.sin(r), .8) for k in (-1, 1)]
    tn = lambda: int(np.clip(t0 + R.choice([-1, 0, 0, 0, 1], p=[.22, .2, .2, .2, .18]), 1, 8))
    def bicho(t, gente=False):
        c = [b for b, a, d in BIX[bio] if a <= t <= d and (not gente or b in GENTE)]; return str(R.choice(c)) if c else ('bandido' if gente else 'javali')
    def grupo(x, y, t, lider=False, n=None, b=None, r=6., **k): b = b or bicho(t); MOB.append(dict(tipo=b, t=int(t), x=round(float(x), 1), z=round(float(y), 1), n=int(n or (2 if t < 5 else int(R.integers(1, 3)))), r=r, lider=lider, **k)); return b
    def lugar(r, tent=900, dm=0):
        for _ in range(tent):
            x, y = R.uniform(-L + 16, L - 16, 2)
            if cid and max(abs(x), abs(y)) < 62: continue
            if all(livre(x + r * a, y + r * b) for a, b in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7))) and all(hip(x - m['x'], y - m['z']) > dm for m in MOB): return float(x), float(y)
        return None
    if cov:
        nome, tp, es = z['covil']; grupo(*cov, 8, n=1, b=tp, r=2., chefe=nome, esc=es)
        for k in range(12): a = k * math.tau / 12; x, y = cov[0] + 19 * math.cos(a), cov[1] + 19 * math.sin(a); (por(['coluna', 'coluna_inteira', 'totem'][k % 3], x, y, a) if dE[int(y + M), int(x + M)] > 4 else None)
    # portas de masmorra e arena
    def porta(tipo, nome, t, r=5.5, **k):
        p = lugar(r, dm=20) or lugar(3.5)
        if not p: return
        x, y = p; disco(ocup, x, y, 9); disco(blq, x, y - 1., 2.4); disco(blq, x - 1.8, y - .3, 1.); disco(blq, x + 1.8, y - .3, 1.); ENT.append(dict(tipo=tipo, nome=nome, t=int(t), reg=[0, 1, 2, 3, 1, 0, 1, 3][bio], x=round(x, 1), z=round(y, 1), **k))
    MA, MB = ['Cripta', 'Toca', 'Mina', 'Templo', 'Poço', 'Galeria', 'Catacumba', 'Cova', 'Subterrâneo', 'Santuário'], ['dos Esquecidos', 'do Eco', 'da Raiz Negra', 'dos Sinos', 'do Rei Menino', 'das Sete Portas', 'do Ferro Podre', 'da Serpente', 'dos Mil Passos', 'da Vela Apagada', 'do Penitente', 'da Noite Funda', 'das Correntes', 'do Garimpeiro', 'da Água Preta', 'do Último Tropeiro']
    if cid: porta('arena', 'Arena de ' + z['nome'], 1); porta('masmorra', f"{R.choice(MA)} {R.choice(MB)}", 3)
    else:
        for k in range(1 + (R.random() < .6) + (t0 >= 6)): porta('masmorra', f"{R.choice(MA)} {R.choice(MB)}", max(2, min(8, t0 + (k == 2))))
        if t0 >= 4 and R.random() < .55: porta('fenda', 'Fenda ' + str(R.choice(['Partida', 'Faminta', 'Escarlate', 'sem Fundo', 'do Traidor', 'da Vingança'])), min(8, t0 + 1))
    # lugares marcantes
    def cena(q):
        g = dict(ruina=12, aldeia=13, fortaleza=14, cemiterio=10, cristais=10, santuario=10, mina=9, feira=9)[q]; p = lugar(g * .85, dm=26) or lugar(g * .6, dm=16)
        if not p: return
        x, y = p; t = min(8, t0 + (q == 'fortaleza')); A = lambda n, a, d, r=0., e=1.: por(n, x + d * math.cos(a), y + d * math.sin(a), r, e); g0 = 'bandido' if bio in (0, 1, 4, 5) else bicho(t, True)
        if q == 'ruina': [A(['coluna', 'coluna_inteira', 'coluna'][k % 3], k * math.tau / 10, 9.5, k) for k in range(10) if k not in (2, 7)]; A('arco_ruina', 1.2, 10.5, -1.2 + P2); A('muro_ruina', 3.4, 6, 1.); A('muro_ruina', 5.2, 5, .3); grupo(x, y, t, True, 4)
        if q == 'aldeia': [A(['casa_a', 'casa_b', 'casa_c'][k % 3], k * math.tau / 4 + .4, 9, P2 - (k * math.tau / 4 + .4) - math.pi) for k in range(4)]; A('poco', 0, 0); A('carroca', 2., 5, 1.); A('barris', 4., 4.5); [A('cerca', a, 13, P2 - a) for a in np.arange(0, 6.2, .19) if int(a / .19) % 9 < 6]; grupo(x + 3, y + 3, t, True, 5, g0)
        if q == 'fortaleza': [A('palicada', a, 13, P2 - a) for a in np.arange(.35, 5.95, .27)]; A('tenda', 1.2, 7, 2.); A('tenda_b', 2.6, 7.5, .6); A('tenda', 4., 7, 5.); A('fogueira', 0, 0); A('torre', 3.3, 9.5, 0, .7); A('totem', .5, 9); A('totem', -.5, 9); A('caixotes', 5., 6); grupo(x, y, t, True, 6, g0); grupo(x + 9, y, t, False, 2, g0)
        if q == 'cemiterio': [por('coluna', x + i * 3.2, y + j * 3.4, 0, .55) for i in range(-2, 3) for j in range(-1, 2) if (i + j) % 4]; A('ossada', 1, 6.5); A('ossada', 4, 7); A('morta', 2.4, 9); A('arco_ruina', P2, 9.5); grupo(x, y, t, True, 5, 'esqueleto' if t < 6 else 'esqueleto_mago')
        if q == 'cristais': [A('cristal' if bio != 7 else 'cristal_luz', a, d, a, e) for a, d, e in ((0, 0, 1.6), (1, 5, 1.1), (2.4, 6, 1.3), (3.9, 5, .9), (5.2, 6.5, 1.2))]; REC.extend([['minerio', max(2, t), round(x + 3.4 * math.cos(a), 2), round(y + 3.4 * math.sin(a), 2), round(a, 2), 1.1] for a in (.5, 2.6, 4.6)]); grupo(x, y + 4, t, True, 3)
        if q == 'santuario': A('fonte', 0, 0); [A('coluna_inteira', k * math.tau / 6, 6.5) for k in range(6)]; [A('flor_b', a, 4.2) for a in np.arange(0, 6.2, .5)]; grupo(x + 7, y + 5, t, True, 4, bicho(t, True) if t > 3 else None)
        if q == 'mina': [REC.append([str(R.choice(['minerio', 'pedra'])), max(2, t), round(x + d * math.cos(a), 2), round(y + d * math.sin(a), 2), round(a, 2), 1.15]) for a, d in ((.3, 5), (1.5, 6), (2.7, 5), (3.8, 6.5), (5., 5.5))]; A('carroca', 0.9, 1.8, .7); A('caixotes', 3., 2.6); grupo(x, y, t, True, 4, 'golem' if t >= 4 else None)
        if q == 'feira': [A(n, a, 5.5, P2 - a + math.pi) for n, a in (('barraca', .4), ('barraca_b', 1.9), ('carroca', 3.4), ('barraca', 4.9))]; A('fogueira', 0, 0); grupo(x, y, t, True, 4, g0)
        a = R.uniform(0, 6.28); BAU.append([round(x + 3. * math.cos(a), 1), round(y + 3. * math.sin(a), 1), t]); disco(ocup, x, y, g + 1.5)
    for q in z.get('cenas', []): cena(q)
    if t0 >= 5 and not cid and not cov:
        p = lugar(12, dm=30) or lugar(7, dm=20)
        if p: b = bicho(t0); grupo(*p, t0, n=1, b=b, r=2., chefe=str(R.choice(['Velho', 'Terror', 'Flagelo', 'Senhor', 'Carrasco'])) + ' ' + z['nome'].split(' ', 1)[-1], esc=1.9 if b not in GENTE else 1.35, mini=True); disco(ocup, *p, 12)
    n = 0; alvo = 16 if cid else 44
    while len(MOB) < alvo and n < 6000:
        n += 1; x, y = R.uniform(-L + 8, L - 8, 2)
        if not livre(x, y) or (cid and max(abs(x), abs(y)) < 58) or any(hip(x - m['x'], y - m['z']) < (36 if m.get('chefe') else 22) for m in MOB) or any(hip(x - p[0], y - p[1]) < 24 for p in PS.values()): continue
        t = tn(); grupo(x, y, t, lider=R.random() < .16, n=int(R.integers(2, 5)) if t < 5 else int(R.integers(1, 4))); disco(ocup, x, y, 2)
        if t >= 5 and R.random() < .14: MOB[-1].update(tipo='cacador', n=int(R.integers(1, 3)), lider=False)
    grade = {}
    def perto(x, y, d): i, j = int(x // 8), int(y // 8); return any(hip(x - a, y - b) < d for u in (-1, 0, 1) for v in (-1, 0, 1) for a, b in grade.get((i + u, j + v), []))
    def bota(x, y): grade.setdefault((int(x // 8), int(y // 8)), []).append((x, y))
    [bota(r[2], r[3]) for r in REC]; [(disco(ocup, r[2], r[3], 1.3), disco(blq, r[2], r[3], .7)) for r in REC]
    n = 0; alvo = 110 if cid else 260
    while n < 9000 and len(REC) < alvo:
        n += 1; x, y = R.uniform(-L + 6, L - 6, 2)
        if not livre(x, y) or (cid and max(abs(x), abs(y)) < 54) or perto(x, y, 3.4): continue
        f = FAV[bio]; tp = str(R.choice(list(f), p=list(f.values()))); t = tn(); t = max(2, t) if tp == 'minerio' else t
        for k in range(int(R.integers(2, 6))):
            a, d = R.uniform(0, 6.28), 0 if k == 0 else R.uniform(3, 6.5); u, v = x + d * math.cos(a), y + d * math.sin(a)
            if not livre(u, v) or perto(u, v, 2.6): continue
            REC.append([tp, t, round(u, 2), round(v, 2), round(R.uniform(0, 6.28), 2), round(R.uniform(.85, 1.15), 2)]); bota(u, v); disco(ocup, u, v, 1.3); disco(blq, u, v, .55 if tp != 'fibra' else .35)
    dens = nz(14, 40); n = tot = 0; alvo = (560 if cid else 1500) * [1.1, .8, .9, 1., .55, 1., .75, .95][bio]
    while tot < alvo and n < 24000:
        n += 1; x, y = R.uniform(-M + 3, M - 3, 2); i, j = int(x + M), int(y + M)
        if ocup[j, i] and mx[j, i] < L - 4 or dE[j, i] < 4 or H[j, i] < .7 or R.random() > .3 + .7 * st(-.8, .8, dens[j, i]) or perto(x, y, 2.2): continue
        v = VEG[bio]; b = str(R.choice(list(v), p=np.array(list(v.values())) / sum(v.values()))); por(b, x, y, R.uniform(0, 6.28), R.uniform(.8, 1.3) if 'rocha' not in b else R.uniform(.7, 1.5)); bota(x, y); disco(ocup, x, y, 1.1); tot += 1
    for _ in range(320 if cid else 950):
        x, y = R.uniform(-L, L, 2); i, j = int(x + M), int(y + M)
        if H[j, i] < .8 or blq[j, i] or dE[j, i] < 3 or (cid and mx[j, i] < 49): continue
        por(str(R.choice(MIU[bio])), x, y, R.uniform(0, 6.28), R.uniform(.7, 1.2), False)
    # só fica o que dá para alcançar a pé
    seco = ~blq; Lb, _ = label(seco); ref = PS and list(PS.values())[0]; vi = [Lb[int(np.clip(p[1] + M - np.sign(p[1]) * 5 * (abs(p[1]) >= L - 1), 0, T - 1)), int(np.clip(p[0] + M - np.sign(p[0]) * 5 * (abs(p[0]) >= L - 1), 0, T - 1))] for p in PS.values()]
    pr = max(set(vi), key=vi.count); ok = Lb == pr; do = dte(~ok); ruim = sum(v != pr for v in vi)
    al = lambda x, y, d=3.: do[int(np.clip(y + M, 0, T - 1)), int(np.clip(x + M, 0, T - 1))] <= d
    f0 = len(MOB), len(REC), len(ENT); MOB = [m for m in MOB if al(m['x'], m['z'])]; REC = [r for r in REC if al(r[2], r[3], 1.8)]; BAU = [b for b in BAU if al(b[0], b[1], 1.5)]; ENT = [e for e in ENT if al(e['x'], e['z'] + 2.5, 1.5)]
    # pesca
    alag = H[:T, :T]; c = np.argwhere((alag < AGUA - .25) & blq & (dte(~(ok & (alag > AGUA + .08))) > 1.8) & (dte(~(ok & (alag > AGUA + .08))) < 5)); R.shuffle(c); pts = []
    for j, i in c:
        x, y = X[j, i], Z[j, i]
        if len(pts) >= 9: break
        if all(hip(x - u, y - v) > 14 for u, v in pts): pts.append((x, y)); REC.append(['peixe', max(1, tn()), round(float(x), 1), round(float(y), 1), 0., 1.])
    im = np.tensordot(W, COR, (0, 0)) * np.array(TOM[bio]); s = np.clip(1 + (gx * -.6 + gy * -.6), .55, 1.45); im = im * s[..., None]; ag = H < AGUA; im[ag] = np.array([70, 128, 150]) * (1 + .12 * np.clip(H[ag], -2, 0))[:, None]
    I = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)[:T, :T]).resize((768, 768), Image.LANCZOS); D = ImageDraw.Draw(I); e = 768 / T; pt = lambda x, y: ((x + M) * e, (y + M) * e)
    CV = dict(carvalho=(62, 104, 44), carvalho_b=(80, 122, 50), pinheiro=(48, 88, 58), pinheiro_neve=(120, 150, 150), pinheiro_luz=(92, 80, 160), salgueiro=(70, 92, 52), acacia=(150, 150, 70), morta=(72, 66, 58), morta_b=(72, 66, 58), morta_c=(38, 34, 38), ipe_amarelo=(226, 178, 40), ipe_rosa=(206, 104, 160), ipe_branco=(226, 220, 226), buriti=(70, 120, 60))
    for n, LL in OBJ.items():
        if n in CV:
            for o in LL: x, y = pt(o[0], o[1]); D.ellipse([x - 3, y - 3, x + 3, y + 3], fill=CV[n])
        if n in TAM and n not in ('palicada', 'cerca', 'barraca', 'barraca_b', 'carroca'):
            w, p = TAM[n]; c = tuple(int(255 * v) for v in z.get('cor', (.62, .36, .26)))
            for o in LL: D.polygon([pt(o[0] + u * math.cos(o[2]) + v * math.sin(o[2]), o[1] - u * math.sin(o[2]) + v * math.cos(o[2])) for u, v in ((-w, -p), (w, -p), (w, p), (-w, p))], fill=(120, 110, 100) if n == 'muralha' else c)
        if n == 'torre': [D.ellipse([pt(o[0], o[1])[0] - 5, pt(o[0], o[1])[1] - 5, pt(o[0], o[1])[0] + 5, pt(o[0], o[1])[1] + 5], fill=(104, 96, 90)) for o in LL]
    b = io.BytesIO(); I.save(b, 'WEBP', quality=72); mapa = b.getvalue()
    q = (W * 15).round().astype(np.uint8)[:, :T, :T] * 17; ch = [np.dstack(q[i:i + 4]).tobytes() for i in (0, 4)]
    a = np.round((H + 10) / 60 * 16383).astype(np.int32); da = np.diff(a, axis=1, prepend=0).astype('<i2').tobytes()
    js = json.dumps(dict(objetos=OBJ, recursos=REC, criaturas=MOB, baus=BAU, entradas=ENT, saidas=SAIDAS, agua=AGUA, centro=[round(c, 1) for c in centro]), separators=(',', ':'), ensure_ascii=False).encode()
    B = [da, ch[0], ch[1], np.packbits(blq.ravel()).tobytes(), js, mapa]
    with open(f"{SAI}/z/{z['id']}.zn", 'wb') as f:
        f.write(struct.pack('<4sI', b'ZN01', T))
        for x in B: c = zlib.compress(x, 9); f.write(struct.pack('<II', len(x), len(c))); f.write(c)
    print(z['id'], z['nome'], BIO[bio], 't', t0, 'kB', os.path.getsize(f"{SAI}/z/{z['id']}.zn") // 1024, 'mobs', len(MOB), f0[0], 'rec', len(REC), f0[1], 'ent', len(ENT), f0[2], 'peixe', len(pts), 'objs', sum(map(len, OBJ.values())), 'saidas isoladas', ruim, flush=True)
if __name__ == '__main__':
    if sys.argv[1] == 'grafo': grafo(); sys.exit()
    Z = json.load(open(f'{SAI}/continente.json')); Z = [z for z in Z if z['id'] != 'porto_ipe']
    if sys.argv[1] == 'zona': Z = [z for z in Z if z['id'] in sys.argv[2].split(',')]
    else: Z = Z[int(sys.argv[2])::int(sys.argv[3])]
    for z in Z: zona(z)
