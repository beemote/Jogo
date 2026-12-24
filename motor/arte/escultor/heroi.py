"""Herói em proporção real (1,88 m, quase oito cabeças). Mesmos nomes de ossos do jogo: todas as animações servem.
uso: heroi.py <pasta de trabalho> <peça> [tamanho da textura]"""
from motor import *; from motor import _uniao; import pickle
OMB, COT, PUL, MAO = (.190, .012, 1.520), (.292, .030, 1.245), (.372, -.028, 1.005), (.402, -.050, .915)
QDL, JOE, TOR, PON = (.095, 0, .985), (.118, -.014, .535), (.128, .032, .095), (.145, -.165, .030)
def ossos():
    O = {'raiz': (None, (0, 0, 0), (0, 0, .2)), 'quadril': ('raiz', (0, 0, .98), (0, 0, 1.10)), 'coluna': ('quadril', (0, 0, 1.10), (0, 0, 1.28)), 'peito': ('coluna', (0, 0, 1.28), (0, 0, 1.54)), 'cabeca': ('peito', (0, .012, 1.60), (0, 0, 1.88))}
    for s, x in (('L', 1), ('R', -1)):
        m = lambda v: (v[0] * x, v[1], v[2])
        O |= {f'braco.{s}': ('peito', m(OMB), m(COT)), f'antebraco.{s}': (f'braco.{s}', m(COT), m(PUL)), f'mao.{s}': (f'antebraco.{s}', m(PUL), m(MAO)), f'arma.{s}': (f'mao.{s}', (MAO[0] * x, MAO[1] - .005, MAO[2] - .01), (MAO[0] * x, MAO[1] - .305, MAO[2] - .01)),
              f'coxa.{s}': ('quadril', m(QDL), m(JOE)), f'canela.{s}': (f'coxa.{s}', m(JOE), m(TOR)), f'pe.{s}': (f'canela.{s}', m(TOR), m(PON))}
    O |= {'capa1': ('peito', (0, .125, 1.50), (0, .17, 1.10)), 'capa2': ('capa1', (0, .17, 1.10), (0, .22, .55)), 'saia.F': ('quadril', (0, -.115, 1.0), (0, -.15, .5)), 'saia.T': ('quadril', (0, .115, 1.0), (0, .15, .5))}; return O
OSSOS = ossos()
ACO, ACO2, ACO3, LATAO = '#5d5c5b', '#43444a', '#7b7a78', '#8a6a35'
COURO, COURO2, COURO3, GIBAO, RUBRO, CAPUZ = '#3b2619', '#24170f', '#5a3b24', '#2b2722', '#4b1613', '#23231f'
def V3(a, b, t): return tuple(np.array(a) + (np.array(b) - np.array(a)) * t)
def lado(x, y): return 'saia.F' if y < -.45 else 'saia.T' if y > .45 else ('coxa.L' if x > 0 else 'coxa.R')
def volta(g, z, rx, ry, r, osso, n=20, y0=0, **k):   # anel de contas (rebites, costura)
    for i in range(n): a = i * T2 / n; g.elip((S(a) * rx, y0 + C(a) * ry, z), r, osso=osso, **k)
def tira(g, pts, w, e, osso, cor=None):   # cinta chata ao longo de pontos: w meia largura, e meia espessura; pontos = (p, normal)
    for (p, n), (q, m) in zip(pts, pts[1:]):
        p, q, n = np.array(p, float), np.array(q, float), np.array(n, float) + np.array(m, float); d = q - p; L = np.linalg.norm(d); d /= L; n = n - d * (n @ d); n /= np.linalg.norm(n); s = np.cross(d, n); g.caixa((p + q) / 2, (w, e, L / 2 + e), e * .8, R=np.column_stack((s, n, d)), osso=osso, cor=cor)
def fivela(g, c, R=None, osso='quadril', t=1.):
    R = np.eye(3) if R is None else R; c = np.array(c, float)
    for x, z, hx, hz in ((0, .024, .026, .005), (0, -.024, .026, .005), (.022, 0, .005, .024), (-.022, 0, .005, .024), (0, 0, .004, .024)): g.caixa(c + R @ np.array([x, 0, z]) * t, np.array([hx, .006, hz]) * t, .003, R=R, osso=osso)
def maos(mat, cor, r=0., lados='LR', **k):
    """Mãos fechadas em punho, dedo por dedo."""
    g = G(mat, cor, k=.005, res=.0052, dec=.30, **k); f = lambda n, *a, **q: g.esp(n, *a, **q)
    f('caixa', (.392, -.045, .925), (.0165 + r, .038 + r, .040 + r), .014, R=rot(0, -17, 0), osso='mao.L'); f('cap', PUL, (.386, -.040, .955), .029 + r, .030 + r, osso='mao.L')
    for i in range(4):
        y = -.080 + i * .0205; l = (.0, .004, .003, -.003)[i]; a, b, c, d = (.407, y, .895), (.408, y, .868 - l), (.386, y, .853 - l), (.372, y, .872); f('cap', a, b, .0115 + r, .0108 + r, osso='mao.L'); f('cap', b, c, .0108 + r, .0100 + r, osso='mao.L'); f('cap', c, d, .0098 + r, .0088 + r, osso='mao.L')
    f('cap', (.380, -.072, .940), (.366, -.092, .905), .0145 + r, .0125 + r, osso='mao.L'); f('cap', (.366, -.092, .905), (.372, -.090, .875), .0118 + r, .0100 + r, osso='mao.L'); return g
# ---------------------------------------------------------------- tronco
OURO = np.array(hexa('#a07c42'))
def M_(P): return P * np.array([-1., 1, 1])
def tronco(P, f=0.):   # superfície do corpo (serve de molde para toda chapa do peito)
    Q = np.column_stack((np.abs(P[:, 0]), P[:, 1], P[:, 2])); return _uniao(.022, d_elip(P, (0, .006, 1.385), (.160, .108, .170)), d_elip(Q, (.074, -.046, 1.430), (.086, .054, .070), rot(0, 0, -14)), d_elip(P, (0, .006, 1.20), (.124, .090, .13)), d_elip(P, (0, .004, 1.02), (.138, .098, .11))) - f
def lamina_ombro(g, R0, phi, a, b, L='braco.L', cor=None, deco=None, tipo='ret', c0=(.188, .012, 1.505), **k):
    p = math.radians(phi); n = (C(p), 0, S(p)); c = np.array(c0) + R0 * np.array(n); placa(g, c, n, a, b, curva=(a * 1.12, .11), cima=(-S(p), 0, C(p)), osso=L, cor=cor, deco=deco, tipo=tipo, **k)
def peito():
    r = np.random.default_rng(2)
    b = G('pano', GIBAO, k=.018, res=.0085, dec=.12, dir=(.2, .1, 1)); b._add(lambda P: tronco(P, -.004), ((-.17, -.13, .9), (.17, .13, 1.57)), None, lambda P: {'peito': sst(1.24, 1.32, P[:, 2]), 'coluna': sst(1.24, 1.32, 2.56 - P[:, 2]) * sst(1.05, 1.12, P[:, 2]), 'quadril': sst(1.05, 1.12, 2.17 - P[:, 2])}, False)
    b.cap((0, .018, 1.50), (0, .012, 1.62), .062, .054, osso='peito'); b.esp('cap', V3(COT, PUL, .0), V3(COT, PUL, .5), .040, .036, osso='antebraco.L')
    m = G('malha', '#777572', k=.016, res=.0070, dec=.10); m.esp('elip', (.168, .012, 1.500), (.070, .066, .062), osso='braco.L'); m.esp('cap', V3(OMB, COT, .0), V3(OMB, COT, .55), .058, .050, osso='braco.L'); m.esp('cap', V3(OMB, COT, .55), V3(OMB, COT, .95), .049, .043, osso='braco.L')
    def saia(sem):   # barra de malha em gomos, abrindo para baixo
        def d(P): th = np.arctan2(P[:, 0], -P[:, 1]); h = np.clip((1.05 - P[:, 2]) / .27, 0, 1.2); R = 1 + .20 * h + .035 * h * np.sin(th * 13 + 1); q = np.hypot(P[:, 0] / (.146 * R), P[:, 1] / (.108 * R)) - 1; return q * .105
        return casca(m, d, lambda P: np.maximum(P[:, 2] - 1.055, .80 + .030 * np.sin(np.arctan2(P[:, 0], P[:, 1]) * 9) + .03 * ruido(np.column_stack((np.arctan2(P[:, 0], P[:, 1]) * 5, 0 * P[:, 0], 0 * P[:, 0])), 3) - P[:, 2]), ((-.21, -.17, .74), (.21, .17, 1.07)), t=.0052, borda=0, osso=PERNAS)
    saia(1)
    p = G('aco', ACO, k=0, res=.0050, dec=.10, gasto=.9, folheado=OURO)   # couraça: chapa de verdade moldada no corpo
    def rp(P):
        Q = np.column_stack((np.abs(P[:, 0]), P[:, 1], P[:, 2])); bico = 1.155 - .055 * np.exp(-(P[:, 0] / .055) ** 2) * (P[:, 1] < 0)
        return np.maximum.reduce([-d_elip(Q, (.212, .010, 1.455), (.066, .13, .125)), -d_cap(P, (0, -.028, 1.555), (0, .03, 1.80), .083), (bico - P[:, 2]), P[:, 2] - 1.60])
    casca(p, lambda P: tronco(P, .012) - .010 * np.exp(-(P[:, 0] / .022) ** 2) * (P[:, 1] < 0) * sst(1.10, 1.20, P[:, 2]), rp, ((-.21, -.17, 1.08), (.21, .16, 1.60)), t=.0042, borda=.0065, alto=.0035, osso=lambda P: {'peito': sst(1.18, 1.28, P[:, 2]), 'coluna': 1 - sst(1.18, 1.28, P[:, 2])},
        deco=lambda P: filigrana('centro', .0036, False)(P[:, 0] / .125, (P[:, 2] - 1.395) / .115, .125, .115) * (P[:, 1] < -.03) * sst(.128, .118, np.abs(P[:, 0])) * sst(.118, .108, np.abs(P[:, 2] - 1.395)))
    f = G('aco', ACO2, k=0, res=.0050, dec=.10, gasto=1., folheado=OURO)   # lâminas da barriga e escarcelas
    for i in range(3):
        z = 1.150 - .036 * i; casca(f, lambda P, i=i: tronco(P, .013 - .003 * i) , lambda P, z=z: np.abs(P[:, 2] - z + .02 * np.exp(-(P[:, 0] / .05) ** 2) * (P[:, 1] < 0)) - .024, ((-.19, -.16, z - .06), (.19, .16, z + .04)), t=.0036, borda=.0045, alto=.0028, osso='coluna' if i < 2 else 'quadril', cor=ACO if i % 2 else None)
    for j in range(4):   # laterais em lâminas sobrepostas, a última em bico
        z = 1.000 - .058 * j; q = .172 + .014 * j; placa(f, (q, .004, z), (1, -.10, .20), .088 - .004 * j, .040 if j < 3 else .062, curva=(.115, .3), quina=.10, tipo='ret' if j < 3 else 'gota', osso='coxa.L', espelho=True, cor=ACO if j % 2 else None, deco=filigrana('trama', .0019), borda=.005, alto=.003)
    for j in range(3): placa(f, (.104 + .010 * j, -.118 - .013 * j, .985 - .060 * j), (.42, -1, .22), .052, .042 if j < 2 else .070, curva=(.10, .3), quina=.16, tipo='ret' if j < 2 else 'gota', osso='coxa.L', espelho=True, cor=ACO if j % 2 else None, deco=filigrana('trama', .0019), borda=.0045, alto=.003)
    e = G('aco', ACO2, k=0, res=.0050, dec=.10, gasto=1., folheado=OURO)   # ombreira esquerda grande
    for i, (R0, phi, a, h) in enumerate(((.118, 66, .112, .054), (.124, 36, .118, .047), (.119, 10, .112, .042), (.112, -13, .102, .040), (.104, -35, .090, .040))): lamina_ombro(e, R0, phi, a, h, cor=ACO if i % 2 == 0 else None, deco=filigrana('trama', .0023), quina=.06, borda=.006, alto=.0038)
    placa(e, (.128, .010, 1.640), (.80, -.05, .55), .088, .042, curva=(.13, .16), tipo='leque', cima=(-.3, 0, 1), osso='peito', cor=ACO, deco=filigrana('trama', .0021), borda=.006, alto=.004)   # guarda do pescoço
    for i, (R0, phi, a, h) in enumerate(((.092, 52, .080, .046), (.094, 20, .078, .040), (.088, -8, .070, .038))):   # ombreira direita leve
        p_ = math.radians(phi); placa(e, np.array((-.188, .012, 1.505)) + R0 * np.array((-C(p_), 0, S(p_))), (-C(p_), 0, S(p_)), a, h, curva=(a * 1.12, .11), cima=(S(p_), 0, C(p_)), osso='braco.R', cor=ACO if i == 1 else None, deco=filigrana('trama', .0019), borda=.005, alto=.003)
    w = G('aco', ACO, k=0, res=.0048, dec=.12, gasto=1., folheado=OURO)   # braçais, cotoveleiras, dorso da mão
    membro(w, V3(COT, PUL, .12), V3(COT, PUL, .98), .047, .038, (.8, -.55, .3), 112, ponta=.10, quina=.005, osso='antebraco.L', espelho=True, deco=filigrana('trama', .0019), borda=.0055, alto=.003)
    placa(w, (.318, .060, 1.248), (.55, .85, .12), .046, .050, curva=(.052, .060), quina=.12, tipo='oval', osso='antebraco.L', espelho=True, cor=ACO3, borda=.005, alto=.003); placa(w, (.340, .008, 1.252), (1, -.1, .1), .040, .034, curva=(.08, .1), tipo='leque', osso='antebraco.L', espelho=True, borda=.005, alto=.003, cor=ACO2)
    placa(w, (.4185, -.046, .936), (1, 0, .30), .036, .034, curva=(.055, .1), tipo='leque', osso='mao.L', espelho=True, borda=.004, alto=.0025, cor=ACO2)
    for i in range(4): placa(w, (.4215, -.080 + i * .0205, .884 - (.0, .004, .003, -.003)[i]), (1, 0, .05), .0095, .017, curva=(.012, .05), osso='mao.L', espelho=True, borda=0, t=.0030, cor=ACO2)
    h = maos('couro', COURO2, .0015, gasto=.8); h.esp('cap', V3(COT, PUL, .84), V3(COT, PUL, 1.02), .0385, .040, osso='antebraco.L')
    c = G('couro', COURO, k=.003, res=.0056, dec=.12, gasto=1.)   # cinturões, bandoleira, bolsas, tiras
    for z, inc, fo, al, co in ((1.052, 0, .020, .021, None), (1.004, 9, .031, .015, COURO3)): casca(c, lambda P, fo=fo: tronco(P * (1, 1, 0) + (0, 0, 1.035), fo), lambda P, z=z, inc=inc, al=al: np.abs(P[:, 2] - z - P[:, 0] * math.tan(math.radians(inc))) - al, ((-.21, -.18, z - .07), (.21, .18, z + .07)), t=.0042, borda=.003, alto=.0016, osso='quadril', cor=co)
    casca(c, lambda P: tronco(P, .0225), lambda P: np.maximum(np.abs((P[:, 2] - 1.36) * .62 + P[:, 0] * .78) - .019, 1.10 - P[:, 2]), ((-.2, -.18, 1.08), (.2, .18, 1.60)), t=.0040, borda=.003, alto=.0016, osso='peito', cor=COURO3)
    c.caixa((-.172, -.066, .962), (.034, .022, .040), .012, R=rot(0, 6, 48), osso='coxa.R'); placa(c, (-.190, -.084, .985), (-.74, -.66, .15), .036, .026, curva=(.2, .10), tipo='gota', osso='coxa.R', cor=COURO3, borda=.003, alto=.0015); c.caixa((.125, .118, .985), (.040, .024, .036), .012, R=rot(0, 0, 28), osso='quadril'); c.cap((-.150, .098, 1.01), (-.160, .110, .93), .020, .018, osso='quadril', cor=COURO3)
    for i in range(18):   # tiras de couro com ponta
        a = (i + .5) * T2 / 18; x, y = S(a), -C(a)
        if y < -.90: continue
        placa(c, (x * .184, y * .140, .900), (x, y * 1.2, .24), .025, .092, curva=(.3, .8), tipo='ponta', osso=lado(x, y), cor=H(COURO2, r.uniform(.9, 1.7)), borda=.0032, alto=.0018, t=.0038)
    v = G('ouro', '#8a6c3c', k=.002, res=.0042, dec=.28, gasto=1., sujo=.9); fivela(v, (0, -.142, 1.052), t=1.2); fivela(v, (.040, -.152, 1.010), rot(0, -9, 0), t=.85); fivela(v, (-.040, -.146, 1.408), rot(8, 52, 0), 'peito', .85)
    for i in range(18):
        a = (i + .5) * T2 / 18; x, y = S(a), -C(a)
        if y >= -.90: [v.elip((x * (.184 + q), y * (.140 + q), z), .0062, osso=lado(x, y)) for z, q in ((.850, .013), (.915, .004))]
    t = G('pano', RUBRO, k=0, res=.0060, dec=.10, dir=(0, 0, 1), sujo=.9, lama=.66); pano(t, (0, -.128, 1.035), (0, -1, .06), .078, .56, dobras=.017, nd=4, abre=1.35, raio=.17, osso='saia.F', rasgo=.32, sem=2, furos=.10); pano(t, (0, .122, 1.035), (0, 1, .06), .098, .60, dobras=.020, nd=5, abre=1.3, raio=.20, osso='saia.T', rasgo=.28, sem=5, cor=H(RUBRO, .8), furos=.08)
    return [b, m, p, f, e, w, h, c, v, t]
def PERNAS(P):
    x = P[:, 0]; y = P[:, 1]; h = sst(1.03, .88, P[:, 2]); l = sst(-.03, .03, x); fr = sst(.05, .02, np.abs(x)); return {'quadril': 1 - h, 'coxa.L': h * l * (1 - fr), 'coxa.R': h * (1 - l) * (1 - fr), 'saia.F': h * fr * (y < 0), 'saia.T': h * fr * (y >= 0)}
# ---------------------------------------------------------------- pernas
def pes():
    c = G('pano', '#37312a', k=.020, res=.0085, dec=.18, dir=(0, .2, 1), lama=.35); c.esp('cap', (.086, .006, .965), V3(QDL, JOE, .95), .080, .050, osso='coxa.L'); c.esp('cap', JOE, V3(JOE, TOR, .4), .050, .050, osso='canela.L'); c.esp('elip', (.098, -.014, .80), (.066, .072, .16), osso='coxa.L'); c.elip((0, .006, .99), (.130, .094, .07), osso='quadril'); c.esp('elip', (.124, .036, .40), (.048, .052, .11), osso='canela.L')
    a = G('aco', ACO, k=0, res=.0050, dec=.20, gasto=1., lama=.30, folheado=OURO)
    membro(a, (.112, -.012, .86), (.118, -.020, .60), .082, .064, (.35, -1, 0), 88, ponta=.08, quina=.006, osso='coxa.L', espelho=True, deco=filigrana('trama', .0022), borda=.006, alto=.0035)
    placa(a, (.120, -.078, .545), (.10, -1, .12), .048, .056, curva=(.054, .070), quina=.16, tipo='oval', osso='canela.L', espelho=True, cor=ACO3, borda=.006, alto=.0035); placa(a, (.176, -.020, .545), (1, -.25, 0), .044, .044, curva=(.12, .12), tipo='leque', cima=(0, .3, 1), osso='canela.L', espelho=True, borda=.005, alto=.003, deco=filigrana('centro', .0014), cor=ACO2)
    for z, R0, o in ((.612, .070, 'coxa.L'), (.478, .068, 'canela.L')): placa(a, (.119, -.016 - R0, z), (.08, -1, 0), .056, .022, curva=(.066, .2), quina=.1, osso=o, espelho=True, cor=ACO2, borda=.004, alto=.0025)
    membro(a, (.119, -.004, .480), (.129, .026, .120), .062, .046, (.10, -1, 0), 112, ponta=.10, quina=.011, osso='canela.L', espelho=True, deco=filigrana('trama', .0021), borda=.006, alto=.0035)
    b = G('couro', COURO2, k=.010, res=.0060, dec=.22, gasto=.9, lama=.16); b.esp('cap', (.128, .030, .20), (.130, .032, .085), .044, .042, osso='canela.L'); b.esp('elip', (.132, .040, .050), (.036, .046, .044), osso='pe.L'); b.esp('cap', (.133, .0, .050), (.144, -.140, .032), .037, .030, osso='pe.L'); b.esp('caixa', (.140, -.055, .010), (.041, .128, .010), .008, R=rot(0, 0, 4), osso='pe.L', cor='#1a120c')
    for q in (.30, .66): b.esp('toro', V3((.119, -.004, .48), (.129, .026, .12), q), .0640 - .016 * q, .0055, osso='canela.L', cor=COURO2)
    s = G('aco', ACO2, k=0, res=.0048, dec=.22, gasto=1., lama=.13)
    for i in range(6): y = -.012 - .031 * i; placa(s, (.134 + .0024 * i, y, .094 - .0088 * i), (0, -.42 - .03 * i, 1), .043 - .0018 * i, .023 if i < 5 else .040, curva=(.044, .1), quina=.10, tipo='ret' if i < 5 else 'gota', cima=(0, 1, .3), osso='pe.L', espelho=True, borda=.0035, alto=.002, cor=ACO if i % 2 else None)
    v = G('ouro', '#8a6c3c', k=0, res=.0042, dec=.3, sujo=.9, lama=.2); [v.esp('elip', (.178, .002, z), .0065, osso='canela.L') for z in (.372, .242)]; return [c, a, b, s, v]
# ---------------------------------------------------------------- cabeça: elmo de chapa com viseira em T, crista e asas; cachecol
def cabeca():
    r = np.random.default_rng(6); Z = 1.752
    def cab(P, f=0.): Q = np.column_stack((np.abs(P[:, 0]), P[:, 1], P[:, 2])); return _uniao(.014, d_elip(P, (0, .010, Z + .010), (.082, .102, .110)), d_cap(P, (0, -.022, Z - .020), (0, -.034, Z - .098), .072, .046), d_elip(P, (0, -.060, Z - .02), (.052, .052, .080))) - f - .014 * np.exp(-(P[:, 0] / .012) ** 2) * sst(-.01, -.05, P[:, 1])
    def olhos(P):   # viseira: olhos rasgados + fenda da boca
        x = np.abs(P[:, 0]); z = P[:, 2] - Z; o = np.maximum(np.abs(z - .012 - .20 * (x - .035)) - .0115 * sst(.075, .03, x) - .002, np.maximum(.011 - x, x - .070)); n = np.maximum(x - .0065 - .05 * np.clip(-z - .03, 0, 1), np.abs(z + .075) - .046); return np.maximum(np.minimum(o, n), P[:, 1] + .02)
    p = G('aco', ACO, k=0, res=.0040, dec=.24, gasto=1., folheado=OURO)
    casca(p, lambda P: cab(P, .010), lambda P: np.maximum.reduce([-olhos(P), (Z - .125 + .030 * sst(-.03, .06, P[:, 1]) - .0) - P[:, 2]]), ((-.12, -.17, Z - .16), (.12, .15, Z + .15)), t=.0038, borda=.0048, alto=.0030, osso='cabeca', deco=lambda P: np.maximum(filigrana('trama', .0019, False)((P[:, 1] - .035) / .075, (P[:, 2] - Z - .028) / .062, .075, .062) * (np.abs(P[:, 0]) > .03) * (np.abs(P[:, 1] - .035) < .074), 0))
    casca(p, lambda P: cab(P, .020), lambda P: np.maximum(np.maximum(np.abs(P[:, 2] - Z - .046 - .30 * np.clip(np.abs(P[:, 0]) - .02, 0, 1) + .020 * np.exp(-(P[:, 0] / .012) ** 2)) - .0135, P[:, 1] - .055), -9), ((-.13, -.18, Z), (.13, .08, Z + .12)), t=.0030, borda=.0035, alto=.0022, osso='cabeca', cor=ACO3, deco=lambda P: 0 * P[:, 0] + (np.abs(ruido(P * 1., 1)) > 9))   # testeira
    p._add(lambda P: np.maximum(np.maximum(np.abs(P[:, 0]) - .0052 + .02 * np.clip(cab(P, .012), 0, 1), cab(P, .012) - .030 * sst(-.10, .02, P[:, 1]) * sst(.16, .06, P[:, 1])), np.maximum(-(P[:, 2] - Z - .05), -cab(P, .004))), ((-.02, -.15, Z + .02), (.02, .17, Z + .18)), hexa(ACO3), 'cabeca', False)   # crista
    for i, (dz, L, inc) in enumerate(((.050, .115, 34), (.022, .095, 20), (-.004, .075, 6))): placa(p, (.104 + .004 * i, .050 + L * .30, Z + dz + .018 + .5 * L * S(math.radians(inc))), (1, -.18, .06), .0125 - .001 * i, L * .62, curva=(.05, .22), quina=.22, tipo='gota', cima=(0, -C(math.radians(inc)), -S(math.radians(inc))), osso='cabeca', espelho=True, cor=ACO2 if i % 2 else ACO3, borda=.0030, alto=.0018, t=.0030)   # asas de vento
    e = G('couro', '#0c0a08', k=.004, res=.0070, dec=.2, sujo=.0); e._add(lambda P: cab(P, -.004), ((-.10, -.14, Z - .16), (.10, .13, Z + .14)), None, 'cabeca', False)
    k = G('malha', '#6b6966', k=.01, res=.0065, dec=.2); k.cap((0, .010, Z - .05), (0, .014, 1.565), .078, .096, osso='cabeca')   # gorjal de malha
    s = G('pano', '#40301f', k=.008, res=.0062, dec=.22, dir=(1, .2, .1), sujo=.8)
    for i in range(4): s.toro((0, .010 - .004 * (i % 2), 1.556 + .021 * i), .097 - .008 * i, .0165 + .002 * (i % 2), R=rot(-14 + 9 * (i % 2), 7 * (-1) ** i, 0), osso='peito', achata=(1, .95), cor=H('#40301f', r.uniform(.8, 1.3)))
    return [p, e, k, s]
def capa():
    def peso(P): z = P[:, 2]; a = sst(1.50, 1.38, z); b = sst(1.18, .98, z); return {'peito': 1 - a, 'capa1': a * (1 - b), 'capa2': a * b}
    g = G('pano', CAPUZ, k=.0, res=.0074, dec=.16, dir=(0, .1, 1), sujo=.9, lama=.6); pano(g, (0, .128, 1.565), (0, 1, .10), .165, 1.22, dobras=.036, nd=5, abre=1.7, raio=.30, osso=peso, rasgo=.24, sem=3, furos=.07, t=.0066, solto=.30)
    m = G('pano', H(CAPUZ, 1.15), k=.010, res=.0068, dec=.2, dir=(1, .1, .2), sujo=.8)   # gola enrolada
    for i in range(3): m.toro((0, .030 + .008 * i, 1.580 - .018 * i), .118 + .012 * i, .020 - .002 * i, R=rot(-16 + 5 * i, 4 * (-1) ** i, 0), osso='peito', achata=(1.10, .92))
    o = G('ouro', LATAO, k=.002, res=.0045, dec=.3, sujo=.8); placa(o, (.118, -.088, 1.560), (.45, -1, .45), .026, .026, curva=(.05, .05), tipo='oval', osso='peito', deco=filigrana('centro', .0012), borda=.004, alto=.0025); return [g, m, o]
def espada():
    """Punho na origem, lâmina para +Z... (na mão: osso arma, eixo Y do osso)."""
    a = G('aco', '#8a8784', k=0, res=.0036, dec=.30, gasto=1., sujo=.5, sangue=.16, folheado=OURO)
    def lam(P): z = P[:, 2]; w = .030 * (1 - .30 * np.clip((z - .15) / .9, 0, 1)) * np.sqrt(np.clip((1.10 - z) / .10, 0, 1)); x = np.abs(P[:, 0]); e = .0062 * np.clip(1 - x / np.maximum(w, 1e-4), 0, 1) ** .75 + .0004; sul = .0030 * sst(.0075, .0045, x) * sst(.78, .70, z); return np.maximum(np.maximum(np.abs(P[:, 1]) - e + sul, x - w) * .8, .13 - z)
    a._add(lam, ((-.04, -.012, .12), (.04, .012, 1.11)), None, 'arma', False); a.decos = [(lam, lambda P: filigrana('faixa', .0011, False)(P[:, 0] / .018, (P[:, 2] - .33) / .17, .018, .17) * (np.abs(P[:, 2] - .33) < .168) * (np.abs(P[:, 0]) < .017))]
    o = G('ouro', '#6d5a3c', k=.004, res=.0040, dec=.30, orn=(.03, .0008), sujo=.9); o.esp('cap', (0, 0, .128), (.085, 0, .150), .013, .010, osso='arma'); o.esp('cap', (.085, 0, .150), (.108, 0, .185), .010, .0125, osso='arma'); o.elip((0, 0, .140), (.032, .017, .028), osso='arma'); o.elip((0, 0, -.115), (.024, .018, .026), osso='arma')
    c = G('couro', COURO2, k=.002, res=.0036, dec=.3); c.cap((0, 0, -.10), (0, 0, .12), .0125, .0135, osso='arma'); [c.toro((0, 0, -.09 + .0165 * i), .0125, .0032, R=rot(14), osso='arma') for i in range(13)]; return [a, o, c]
PECAS = dict(peito=peito, pes=pes, cabeca=cabeca, capa=capa, espada=espada)
if __name__ == '__main__':
    q, n = sys.argv[1:3]; t = int(sys.argv[3]) if len(sys.argv) > 3 else 2048; limpar(); t = t // 2 if n in ('capa', 'espada', 'pes', 'cabeca') and t > 1024 else t; d = esculpe('h_' + n, PECAS[n](), t); salva_tex(d, q); [d.pop(k) for k in ('cor', 'rel', 'orm')]; pickle.dump(d, open(f'{q}/h_{n}.pk', 'wb')); print('ok', n, flush=True); os._exit(0)
