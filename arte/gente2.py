"""Roupas e armaduras da 2.2: aço escuro em camadas, couro com manto e bandoleira, túnica de runas, capa rasgada com pele.
Entram no lugar das de gente.py (mesmos nomes e ossos).   uso: gente2.py <pasta de trabalho> peça[,peça]"""
import gente as A; from gente import *
MATCOR.update({'#2b2420': 'cabelo', '#2e2119': 'couro', '#412c1f': 'couro', '#1f1712': 'couro', '#5b3c26': 'couro', '#2c3038': 'malha', '#3b3028': 'cabelo'})
ACO, ACO2, ACO3, MALHA, OURO, PELEGO, RUBRO = '#525b69', '#3a414d', '#737e8e', '#2c3038', '#b9883a', '#2b2420', '#571a1c'
T2 = math.tau; S, C = math.sin, math.cos
def H(c, f): return hexa(c) * f
def lado(x, y): return 'saia.F' if y < -.35 else 'saia.T' if y > .35 else ('coxa.L' if x > 0 else 'coxa.R')
def farrapos(g, z0, r0, L, r1, n, w, cor, rng, ry=.8, dz=.12, frente=None):
    """Saia de tiras de pano com a barra rasgada."""
    for i in range(n):
        a = (i + .5) * T2 / n; x, y = S(a), -C(a)
        if frente is not None and not frente(x, y): continue
        l = L + rng.uniform(-dz, dz) * .5; o = lado(x, y); c = H(cor, rng.uniform(.72, 1.22)); m = (r0 + r1) / 2 * 1.02
        g.cap((x * r0, y * r0 * ry, z0), (x * m, y * m * ry, z0 - l * .5), w * .8, w, osso=o, cor=c); g.cap((x * m, y * m * ry, z0 - l * .5), (x * r1, y * r1 * ry, z0 - l), w, w * .22, osso=o, cor=c)
def gola_pele(rng, z=1.475, r=.17, n=22, L=.10, cor=PELEGO, osso='peito'):
    g = Grupo(cor, k=.008, res=.0145, dec=.32, mat='cabelo')
    for i in range(n): a = i * T2 / n; x, y = S(a), C(a); q = (x * r * 1.12, y * r * .78 + .015, z - .015 * abs(x)); g.cap((x * r * .62, y * r * .55 + .01, z + .022), q, .048, .038, osso=osso, cor=H(cor, rng.uniform(.7, 1.6))); g.cap(q, (x * (r + L) * 1.1, y * (r + L * .7) * .85 + .015, z - .055 - rng.uniform(0, .035)), .036, .006, osso=osso, cor=H(cor, rng.uniform(1.1, 2.1)))
    return g
def joia(p, cor='#59d6e8', r=(.024, .016, .032), osso='peito'): return Grupo(cor, k=0, brilho=.9, res=.009, dec=.4).elip(p, r, osso=osso)
# ---- placa
def peito_placa():
    r = np.random.default_rng(1); m = Grupo(MALHA, k=.03, res=.016, dec=.28); tronco(m, 1.0); bracos(m, .066, .058, .050)
    a = Grupo(ACO, k=.007, metal=.9, res=.0125, dec=.28)
    a.elip((0, -.012, 1.345), (.212, .158, .165), osso='peito').esp('elip', (.084, -.085, 1.365), (.100, .082, .088), osso='peito'); a.cap((0, -.165, 1.46), (0, -.19, 1.22), .026, .014, osso='peito', cor=ACO3)
    for i, (z, w) in enumerate(((1.20, .172), (1.135, .162), (1.07, .158))): a.toro((0, -.004, z), w - .034, .040, osso='coluna', achata=(1, .82), cor=ACO2 if i % 2 else None)
    a.caixa((0, 0, 1.60), (.135, .3, .11), 0, osso='peito', corta=True); a.cap((0, 0, 1.4), (0, 0, 1.6), .088, osso='peito', corta=True)
    a.toro((0, .012, 1.505), .112, .022, R=rot(-8), osso='peito', cor=ACO2, achata=(1, .95)); a.toro((0, .02, 1.545), .118, .016, R=rot(-12), osso='peito', achata=(1, .95))   # gorjal
    for i, (x, z, q, inc) in enumerate(((.262, 1.505, .118, 24), (.292, 1.445, .124, 34), (.314, 1.378, .108, 42), (.328, 1.318, .088, 48))):   # ombreira de quatro lâminas
        a.esp('elip', (x, .0, z), (q, q * 1.12, q * .50), R=rot(0, inc, 0), osso='braco.L', cor=[ACO3, None, ACO2, None][i])
    a.esp('cap', (.222, .0, 1.575), (.330, .0, 1.560), .020, .012, osso='braco.L', cor=ACO3); a.esp('cap', (.245, .0, 1.560), (.300, .015, 1.685), .034, .005, osso='braco.L', cor=ACO3)
    a.esp('cap', (.355, .012, 1.165), (.440, -.032, .985), .062, .060, osso='antebraco.L'); a.esp('elip', (.348, .045, 1.185), (.070, .066, .062), osso='antebraco.L', cor=ACO3); a.esp('cap', (.352, .085, 1.19), (.375, .165, 1.225), .026, .004, osso='antebraco.L', cor=ACO3); [a.esp('toro', (.400 + .018 * i, -.010 - .010 * i, 1.075 - .040 * i), .058, .010, R=rot(0, 28, 0), osso='antebraco.L', cor=ACO2) for i in range(3)]
    for sy, o in ((-1, 'saia.F'), (1, 'saia.T')): [a.cap((x * .5, sy * (.125 + .012 * j), .985 - .075 * j), (x, sy * (.120 + .012 * j - abs(x) * .22), .975 - .075 * j), .034, .030, osso=o, cor=ACO2 if j % 2 else None) for j in range(2) for x in (-.11, .11)]
    for j in range(4): a.esp('elip', (.168 + .013 * j, -.012, .955 - .070 * j), (.036, .105 - .006 * j, .052), R=rot(0, -9, 0), osso='coxa.L', cor=ACO3 if j % 2 == 0 else ACO2)   # escarcelas
    o = Grupo(OURO, k=.003, metal=.85, nivel=.85, res=.0105, dec=.33); o.toro((0, .02, 1.562), .118, .0085, R=rot(-12), osso='peito', achata=(1, .95)); o.esp('toro', (.268, 0, 1.478), .112, .0095, R=rot(0, 24, 0), osso='braco.L', achata=(1, 1.12)); o.esp('toro', (.325, 0, 1.350), .099, .009, R=rot(0, 42, 0), osso='braco.L', achata=(1, 1.12))
    o.esp('toro', (.440, -.030, .988), .060, .010, R=rot(0, 28, 0), osso='antebraco.L'); o.esp('cap', (.02, -.196, 1.30), (.150, -.135, 1.445), .0085, osso='peito'); o.esp('cap', (.02, -.196, 1.30), (.105, -.140, 1.215), .0085, osso='peito'); [o.esp('elip', (.205 + .013 * j, -.012, .915 - .070 * j), (.012, .07, .010), osso='coxa.L') for j in range(4)]; o.toro((0, -.188, 1.33), .036, .009, R=rot(82), osso='peito')
    c = Grupo(RUBRO, k=.014, res=.0155, dec=.3); farrapos(c, 1.0, .135, .52, .215, 16, .044, RUBRO, r, frente=lambda x, y: abs(y) > .30); f = Grupo(H(RUBRO, 1.35), k=.006, res=.0125, dec=.34, mat='pano'); f.caixa((0, -.205, .76), (.066, .012, .235), .006, R=rot(-9), osso='saia.F'); [f.cap((x, -.238, .55), (x * 1.1, -.250, .40 + abs(x) * .8), .022, .005, osso='saia.F') for x in (-.045, 0, .045)]; e = Grupo(OURO, k=.002, metal=.7, nivel=.85, res=.0105, dec=.34); e.esp('caixa', (.063, -.212, .755), (.006, .012, .235), .003, R=rot(-9), osso='saia.F'); e.toro((0, -.226, .70), .034, .008, R=rot(82), osso='saia.F'); e.cap((0, -.215, .775), (0, -.243, .625), .007, osso='saia.F')
    return [m, a, o, c, f, e, joia((0, -.200, 1.33), '#ffb03a', (.024, .014, .026)), gola_pele(r, 1.478, .150, 18, .07), maos(ACO2, .008, metal=.85)] + cinto('#2e2119', 1.12)
def pes_placa():
    c = Grupo('#2a2a30', k=.03, res=.016, dec=.28); pernas(c, .088, .066, .055)
    a = Grupo(ACO, k=.007, metal=.9, res=.0125, dec=.28); a.esp('cap', (.114, -.016, .85), (.129, -.026, .61), .098, .082, osso='coxa.L'); a.esp('cap', (.133, -.016, .45), (.141, .018, .15), .083, .064, osso='canela.L'); a.esp('cap', (.133, -.092, .44), (.142, -.052, .16), .022, .012, osso='canela.L', cor=ACO3)
    botas(a, .068, .2, cor=ACO2); [a.esp('toro', (.146, -.02 - .038 * i, .070 - .006 * i), .052, .016, R=rot(78), osso='pe.L', cor=ACO3 if i % 2 else None) for i in range(4)]; a.esp('cap', (.152, -.16, .05), (.155, -.235, .035), .046, .010, osso='pe.L', cor=ACO3)
    a.esp('elip', (.131, -.055, .528), (.074, .062, .074), osso='canela.L', cor=ACO3); a.esp('cap', (.131, -.10, .53), (.132, -.175, .575), .034, .004, osso='canela.L', cor=ACO3); a.esp('elip', (.185, -.01, .53), (.028, .062, .062), osso='canela.L', cor=ACO2)
    o = Grupo(OURO, k=.002, metal=.85, nivel=.85, res=.0105, dec=.33); o.esp('toro', (.1335, -.010, .452), .083, .010, osso='canela.L'); o.esp('toro', (.129, -.024, .625), .084, .009, osso='coxa.L'); o.esp('toro', (.141, .016, .165), .067, .009, osso='canela.L')
    return [c, a, o]
def cabeca_placa():
    a = Grupo(ACO, k=.007, metal=.9, res=.0115, dec=.28); a.elip((0, .005, 1.735), (.152, .170, .165), osso='cabeca').cap((0, .01, 1.70), (0, .012, 1.575), .150, .128, osso='cabeca'); a.cap((0, -.115, 1.66), (0, -.150, 1.560), .070, .030, osso='cabeca')   # bico da viseira
    a.elip((0, .015, 1.70), (.126, .138, .145), osso='cabeca', corta=True); a.cap((0, .02, 1.66), (0, .0, 1.45), .112, osso='cabeca', corta=True); a.caixa((0, 0, 1.480), (.3, .3, .055), 0, osso='cabeca', corta=True)
    a.esp('caixa', (.052, -.15, 1.712), (.044, .1, .014), .004, R=rot(0, -12, 0), osso='cabeca', corta=True); [a.esp('caixa', (.026 + .020 * i, -.15, 1.625 + .006 * i), (.0045, .1, .030), 0, osso='cabeca', corta=True) for i in range(3)]
    a.cap((0, -.155, 1.80), (0, -.02, 1.925), .028, .036, osso='cabeca', cor=ACO3); a.cap((0, -.02, 1.925), (0, .165, 1.80), .036, .020, osso='cabeca', cor=ACO3); a.esp('elip', (.148, .01, 1.70), (.022, .052, .052), osso='cabeca', cor=ACO3)
    [a.esp('cap', (.148, .02 + .02 * i, 1.725 + .015 * i), (.190, .145 + .03 * i, 1.80 + .055 * i), .022, .004, osso='cabeca', cor=ACO3 if i % 2 else None) for i in range(3)]   # asas de aço
    o = Grupo(OURO, k=.003, metal=.85, nivel=.85, res=.0105, dec=.33); o.toro((0, .008, 1.758), .152, .0115, R=rot(6), osso='cabeca', achata=(1, 1.10)); o.cap((0, -.172, 1.765), (0, -.185, 1.625), .013, .007, osso='cabeca'); o.esp('cap', (.005, -.180, 1.752), (.105, -.125, 1.742), .010, .007, osso='cabeca'); o.elip((0, -.178, 1.80), (.020, .014, .034), osso='cabeca')
    e = Grupo('#0b0a0d', k=0, res=.014, dec=.3, mat='couro'); e.elip((0, .015, 1.695), (.124, .132, .140), osso='cabeca')
    l = Grupo('#ffb45a', k=0, brilho=.9, res=.0075, dec=.45); l.esp('elip', (.050, -.128, 1.711), (.019, .010, .008), osso='cabeca')
    c = Grupo(RUBRO, k=.012, res=.0145, dec=.3, mat='cabelo'); r = np.random.default_rng(2)
    for i in range(9): t = i / 8; p = np.array((0, .02 + .13 * t, 1.93 - .10 * t)); q = p + (r.normal(0, .02), .13, .035 - .05 * t); c.cap(tuple(p), tuple(q), .026, .030, osso='cabeca', cor=H(RUBRO, r.uniform(.8, 1.7))); c.cap(tuple(q), tuple(q + (r.normal(0, .03), .12, -.13)), .030, .005, osso='cabeca', cor=H(RUBRO, r.uniform(1., 1.9)))
    return [a, e, l, o, c]
# ---- couro
def peito_couro():
    r = np.random.default_rng(3); m = Grupo('#33392b', k=.03, res=.016, dec=.28); tronco(m, 1.0); bracos(m, .066, .058, .050)
    a = Grupo('#412c1f', k=.010, res=.0125, dec=.28); a.elip((0, -.010, 1.335), (.198, .142, .16), osso='peito').esp('elip', (.080, -.072, 1.355), (.090, .076, .078), osso='peito').elip((0, 0, 1.13), (.160, .120, .13), osso='coluna', cor='#2e2119'); a.cap((0, 0, 1.41), (0, 0, 1.6), .088, osso='peito', corta=True)
    b = Grupo('#5b3c26', k=.002, res=.0125, dec=.3)
    for j in range(5):   # lamelas de couro no peito
        for i in range(5 - j % 2): x = (i - (2 if j % 2 == 0 else 1.5)) * .060; z = 1.40 - .058 * j; y = -.148 - (.032 * S(max(0, z - 1.24) / .2 * 3.1)) * C(x * 11) + max(0, 1.27 - z) * .10; b.caixa((x, y + x * x * 2.6, z), (.029, .010, .036), .007, R=rot(-10, 0, x * 260), osso='peito' if z > 1.24 else 'coluna', cor='#5b3c26' if (i + j) % 2 else '#412c1f')
    for i, (x, z, q) in enumerate(((.250, 1.480, .100), (.274, 1.415, .100), (.294, 1.352, .086))): a.esp('elip', (x, 0, z), (q, q * 1.08, q * .45), R=rot(0, 32 + i * 7, 0), osso='braco.L', cor=['#5b3c26', '#412c1f', '#2e2119'][i])
    a.esp('cap', (.360, .008, 1.15), (.440, -.032, .985), .058, .056, osso='antebraco.L', cor='#2e2119'); a.esp('elip', (.398, -.045, 1.07), (.030, .022, .075), R=rot(0, 28, 0), osso='antebraco.L', cor='#5b3c26')
    farrapos(a, 1.0, .150, .30, .215, 18, .034, '#412c1f', r, dz=.05)
    t = Grupo('#1f1712', k=.003, res=.011, dec=.32); t.cap((-.175, -.105, 1.47), (.14, -.155, 1.05), .021, osso='peito'); t.cap((-.175, .10, 1.47), (.14, .125, 1.05), .021, osso='peito'); [t.esp('toro', (.378 + .020 * i, -.0 - .010 * i, 1.115 - .046 * i), .058, .010, R=rot(0, 28, 0), osso='antebraco.L') for i in range(3)]; t.esp('toro', (.294, .003, 1.33), .068, .011, R=rot(0, 30, 0), osso='braco.L')
    [t.caixa((x, y, .975), (.036, .030, .044), .012, osso='quadril', cor='#5b3c26') for x, y in ((.150, -.075), (-.150, -.070), (-.09, .115))]
    v = Grupo('#6fe04a', k=0, brilho=.55, res=.0095, dec=.4)   # frascos na bandoleira
    for i in range(3): u = .25 + .22 * i; v.cap((-.175 + .315 * u, -.140 - .035 * S(u * 3) , 1.47 - .42 * u - .02), (-.175 + .315 * u - .006, -.140 - .035 * S(u * 3), 1.47 - .42 * u + .022), .0125, osso='peito', cor=['#6fe04a', '#4ac8ff', '#ff7a3a'][i])
    o = Grupo(OURO, k=.003, metal=.8, nivel=.85, res=.0098, dec=.36); o.toro((-.03, -.182, 1.272), .024, .007, R=rot(80), osso='peito'); [o.esp('elip', (x, y, z), (.013, .013, .013), osso='braco.L') for x, y, z in ((.300, -.075, 1.478), (.318, .0, 1.495), (.300, .075, 1.478))]; o.elip((.145, -.085, 1.505), (.028, .022, .028), osso='peito')
    n = Grupo('#26301f', k=.014, res=.0155, dec=.3)   # manto de um ombro só
    for i in range(8): u = -2.5 + i * .50; x, y = S(u), C(u); q = (-.04 + x * .235, .005 + y * .165, 1.43); w = H('#26301f', r.uniform(.75, 1.4)); n.cap((x * .10 - .02, y * .09, 1.505), q, .046, .048, osso='peito', cor=w); (n.cap(q, (-.05 + x * .295, .02 + y * .215, 1.22 + r.uniform(-.06, .06)), .046, .010, osso='braco.R' if x < -.45 else 'peito', cor=w) if x < .35 else None)
    return [m, a, b, t, v, o, n, maos('#2e2119', .004)] + cinto('#1f1712', 1.06)
def pes_couro():
    c = Grupo('#2f2b26', k=.03, res=.016, dec=.28); pernas(c, .087, .064, .055)
    b = Grupo('#412c1f', k=.010, res=.0125, dec=.28); botas(b, .064, .42); b.esp('cap', (.133, -.008, .430), (.132, -.012, .485), .090, .096, osso='canela.L', cor='#5b3c26'); b.esp('elip', (.131, -.055, .545), (.062, .046, .066), osso='canela.L', cor='#2e2119'); b.esp('elip', (.175, -.02, .75), (.040, .085, .10), osso='coxa.L', cor='#5b3c26'); b.esp('elip', (.182, -.02, .645), (.036, .078, .075), osso='coxa.L'); b.esp('cap', (.150, -.12, .048), (.153, -.165, .058), .052, .034, osso='pe.L', cor='#2e2119')
    t = Grupo('#1f1712', k=.003, res=.011, dec=.33); [t.esp('toro', (.1365, .003, z), .068, .0095, osso='canela.L') for z in (.37, .29, .21, .14)]; t.esp('toro', (.122, -.01, .70), .088, .011, osso='coxa.L')
    o = Grupo(OURO, k=0, metal=.8, nivel=.85, res=.0095, dec=.4); [o.esp('elip', (.137, -.070, z), (.016, .012, .016), osso='canela.L') for z in (.37, .29, .21)]; o.esp('elip', (.122, -.100, .70), (.016, .012, .018), osso='coxa.L')
    k = Grupo('#737e8e', k=.002, metal=.9, res=.0095, dec=.36); k.cap((.215, -.05, .78), (.222, -.075, .62), .013, .005, osso='coxa.L'); k.cap((.213, -.045, .80), (.211, -.038, .86), .011, osso='coxa.L', cor='#1f1712')   # faca na coxa
    return [c, b, t, o, k]
def cabeca_couro():
    c = Grupo('#26301f', k=.018, res=.0125, dec=.28); c.elip((0, .02, 1.735), (.160, .176, .170), osso='cabeca').cap((0, .06, 1.85), (0, .24, 1.79), .10, .028, osso='cabeca').cap((0, -.09, 1.835), (0, -.185, 1.775), .070, .018, osso='cabeca'); c.cap((0, .02, 1.66), (0, .015, 1.52), .154, .172, osso='cabeca'); c.elip((0, .02, 1.475), (.225, .178, .065), osso='peito')
    c.elip((0, -.10, 1.680), (.104, .17, .140), osso='cabeca', corta=True); c.elip((0, .01, 1.69), (.134, .144, .145), osso='cabeca', corta=True); c.cap((0, 0, 1.65), (0, 0, 1.3), .118, osso='cabeca', corta=True)
    b = Grupo('#5b3c26', k=.004, res=.0105, dec=.32, mat='couro')
    for i in range(13): a, e = [(-1.30 + (i + j) * .2167 * .98) for j in (0, 1)]; f = lambda u: (S(u) * .112, -.128 - .050 * max(0, C(u)) ** 3, 1.686 + C(u) * .150); b.cap(f(a), f(e), .013, osso='cabeca')
    m = Grupo('#1f1712', k=.010, res=.0115, dec=.3); m.elip((0, -.050, 1.615), (.108, .106, .068), osso='cabeca'); m.cap((0, -.10, 1.64), (0, -.155, 1.615), .030, .016, osso='cabeca'); m.elip((0, .02, 1.66), (.100, .105, .10), osso='cabeca', corta=True)   # meia máscara
    o = Grupo(OURO, k=0, metal=.8, nivel=.85, res=.0095, dec=.4); o.elip((0, -.186, 1.815), (.014, .012, .026), osso='cabeca'); o.elip((0, -.165, 1.492), (.030, .016, .030), osso='peito')
    return [c, b, m, o]
# ---- pano
AZ, AZE, AZC = '#26355a', '#151d36', '#3b5288'
def runa(o, x, z, y, t, osso):
    """Letra de luz feita de três traços."""
    for a, b in {0: (((0, 1), (0, -1)), ((0, .4), (.7, 1)), ((0, -.1), (.7, .5))), 1: (((-.6, 1), (.6, 0)), ((.6, 0), (-.6, -1))), 2: (((0, 1), (0, -1)), ((-.6, .3), (0, -.3)), ((.6, .3), (0, -.3))), 3: (((-.5, -1), (0, 1)), ((0, 1), (.5, -1)), ((-.3, -.2), (.3, -.2)))}[t % 4]: o.cap((x + a[0] * .034, y(z + a[1] * .040), z + a[1] * .040), (x + b[0] * .034, y(z + b[1] * .040), z + b[1] * .040), .0085, osso=osso)
def peito_pano():
    r = np.random.default_rng(5); m = Grupo(AZ, k=.022, res=.0155, dec=.28); tronco(m, 1.06); bracos(m, .072, .068, .072, ate=.35)
    m.esp('cap', (.375, .005, 1.12), (.462, -.03, .915), .068, .122, osso='antebraco.L'); m.esp('cap', (.44, -.034, .955), (.476, -.04, .86), .050, .098, osso='antebraco.L', corta=True); farrapos(m, 1.02, .145, .80, .300, 18, .058, AZ, r, ry=.84, dz=.06)
    f = Grupo('#3a2140', k=.006, res=.013, dec=.32); f.caixa((0, -.228, .70), (.072, .013, .33), .006, R=rot(-11), osso='saia.F'); [f.cap((x, -.288, .40), (x * 1.1, -.300, .22 + abs(x) * .9), .024, .005, osso='saia.F') for x in (-.05, 0, .05)]; f.caixa((0, .222, .70), (.085, .013, .33), .006, R=rot(12), osso='saia.T')
    s = Grupo(AZE, k=.012, res=.0135, dec=.28); s.elip((0, .005, 1.455), (.225, .160, .060), osso='peito').cap((0, 0, 1.44), (0, 0, 1.6), .082, osso='peito', corta=True)
    for i in range(12):   # manto de penas sobre os ombros
        a = (i + .5) * T2 / 12; x, y = S(a), C(a); q = (x * .285, .01 + y * .185, 1.425); os_ = 'braco.L' if x > .5 else 'braco.R' if x < -.5 else 'peito'; w = H(AZE, r.uniform(.9, 1.7)); s.cap((x * .13, y * .11, 1.495), q, .044, .054, osso='peito', cor=w); s.cap(q, (x * .375, .015 + y * .235, 1.315 if abs(x) > .4 else 1.27), .052, .008, osso=os_, cor=w)
    for i in range(7): a = -2.05 + i * .683; x, y = S(a), C(a); s.cap((x * .098, .012 + y * .088, 1.50), (x * .165, .035 + y * .135, 1.655 - .035 * abs(x)), .032, .008, osso='peito', cor=H(AZC, .8 + .2 * (i % 2)))   # gola alta
    s.esp('cap', (.245, .0, 1.485), (.345, .02, 1.565), .058, .006, osso='braco.L', cor=AZC)
    o = Grupo(OURO, k=.003, metal=.75, nivel=.85, res=.0105, dec=.33); o.toro((0, 0, 1.485), .100, .012, osso='peito', achata=(1, .92)); o.esp('toro', (.466, -.034, .908), .119, .0105, R=rot(0, 25, 0), osso='antebraco.L'); o.esp('caixa', (.070, -.232, .70), (.007, .014, .33), .003, R=rot(-11), osso='saia.F'); o.toro((0, -.160, 1.375), .043, .010, R=rot(84), osso='peito'); o.esp('cap', (.04, -.150, 1.39), (.150, -.105, 1.47), .008, osso='peito'); o.esp('elip', (.10, -.135, 1.045), (.016, .012, .016), osso='quadril')
    g = Grupo('#59d6e8', k=0, brilho=.9, res=.0078, dec=.8); g.elip((0, -.165, 1.375), (.028, .018, .028), osso='peito'); y = lambda z: -.223 - .20 * (1.02 - z) * .88 + (.0 if z > .55 else -.0); [runa(g, 0, .93 - .118 * i, lambda z: -.243 + (z - .70) * .194, i, 'saia.F') for i in range(5)]
    q = Grupo('#3a2140', k=.010, res=.0135, dec=.3); q.toro((0, 0, 1.055), .152, .036, osso='quadril', achata=(1, .82)); q.cap((.10, -.125, 1.05), (.150, -.225, .72), .018, .024, osso='saia.F'); l = Grupo('#412c1f', k=.004, res=.0125, dec=.34, mat='couro'); l.caixa((-.185, -.03, .955), (.030, .062, .078), .010, R=rot(0, 0, 8), osso='quadril'); l.caixa((-.188, -.03, .955), (.022, .066, .068), .002, R=rot(0, 0, 8), osso='quadril', cor='#b9a67e')
    return [m, f, s, o, g, q, l, maos(PELE)]
def pes_pano():
    c = Grupo('#221f33', k=.03, res=.016, dec=.28); pernas(c, .083, .061, .05); b = Grupo('#2e2119', k=.014, res=.0125, dec=.3); botas(b, .060, .30); b.esp('cap', (.152, -.13, .05), (.154, -.205, .095), .044, .012, osso='pe.L'); b.esp('cap', (.137, .012, .285), (.136, .010, .33), .072, .080, osso='canela.L', cor='#3a2140')
    o = Grupo(OURO, k=0, metal=.7, nivel=.85, res=.0105, dec=.33); o.esp('toro', (.138, .014, .285), .074, .010, osso='canela.L'); o.esp('toro', (.140, .024, .145), .061, .009, osso='canela.L'); return [c, b, o]
def cabeca_pano():
    c = Grupo(AZE, k=.016, res=.0125, dec=.28); c.toro((0, 0, 1.80), .165, .020, R=rot(-7), osso='cabeca'); r = np.random.default_rng(2)
    for i in range(20): a = i * T2 / 20; x, y = S(a), C(a); z = 1.80 - y * .032 + .018 * S(a * 3); c.cap((x * .13, y * .13, 1.808), (x * .275, y * .285, z - .028), .034, .018, osso='cabeca', cor=H(AZE, r.uniform(.85, 1.35)))
    c.cap((0, .01, 1.81), (0, .03, 1.95), .146, .096, osso='cabeca').cap((0, .03, 1.95), (.015, .095, 2.10), .094, .056, osso='cabeca').cap((.015, .095, 2.10), (.05, .25, 2.13), .056, .030, osso='cabeca').cap((.05, .25, 2.13), (.075, .34, 2.03), .030, .010, osso='cabeca'); [c.toro((0, .03 + .035 * i, 1.93 + .075 * i), .098 - .016 * i, .014, R=rot(-16 - 8 * i), osso='cabeca', cor=H(AZE, 1.5)) for i in range(3)]
    c.elip((0, .01, 1.70), (.13, .142, .15), osso='cabeca', corta=True); f = Grupo('#3a2140', k=.004, res=.0115, dec=.33); f.toro((0, .012, 1.838), .146, .026, R=rot(-6), osso='cabeca')
    o = Grupo(OURO, k=.002, metal=.75, nivel=.85, res=.0098, dec=.36); o.toro((0, -.162, 1.848), .030, .009, R=rot(80), osso='cabeca'); o.toro((0, .012, 1.812), .160, .008, R=rot(-6), osso='cabeca'); o.toro((0, .012, 1.866), .140, .008, R=rot(-6), osso='cabeca'); o.elip((.080, .350, 2.005), (.022, .022, .030), osso='cabeca')
    return [c, f, o, joia((0, -.168, 1.848), '#59d6e8', (.018, .012, .022), 'cabeca')]
def peito_nu():
    r = np.random.default_rng(6); t = Grupo('#a8926a', k=.03, res=.0155, dec=.28); tronco(t, 1.04); bracos(t, .068, .060, .062, ate=.35); farrapos(t, 1.01, .150, .27, .195, 14, .042, '#a8926a', r, dz=.05)
    s = Grupo(PELE, k=.02, res=.013, dec=.28); s.esp('cap', COT, PUL, .046, .036, osso='antebraco.L')
    v = Grupo('#412c1f', k=.010, res=.0125, dec=.28); v.elip((0, 0, 1.33), (.224, .174, .195), osso='peito').elip((0, .004, 1.12), (.190, .154, .15), osso='coluna').esp('elip', (.076, -.07, 1.35), (.112, .102, .10), osso='peito'); v.caixa((0, -.2, 1.25), (.045, .19, .4), 0, osso='peito', corta=True); v.cap((0, -.02, 1.42), (0, -.02, 1.7), .10, osso='peito', corta=True); v.esp('elip', (.275, 0, 1.37), (.075, .15, .12), osso='peito', corta=True); [v.cap((-.060, -.182, z), (.060, -.182, z - .03 * (1 if i % 2 else -1)), .009, osso='peito', cor='#b9a67e') for i, z in enumerate((1.35, 1.28, 1.21, 1.14))]
    f = Grupo('#1f1712', k=.004, res=.0115, dec=.33); [f.esp('toro', (.375 + .022 * i, .0 - .012 * i, 1.10 - .045 * i), .050, .013, R=rot(0, 28, 0), osso='antebraco.L') for i in range(3)]; f.cap((-.16, -.11, 1.46), (.15, -.150, 1.05), .017, osso='peito'); f.cap((-.16, .11, 1.46), (.15, .13, 1.05), .017, osso='peito')
    l = Grupo('#6b2420', k=.012, res=.0135, dec=.3)   # lenço
    for i in range(12): a = i * T2 / 12; l.cap((S(a) * .085, C(a) * .080, 1.505), (S(a) * .135, C(a) * .115 - .005, 1.465), .032, .024, osso='peito', cor=H('#6b2420', r.uniform(.8, 1.3)))
    l.cap((0, -.11, 1.47), (.01, -.175, 1.38), .034, .008, osso='peito'); return [t, s, v, f, l, maos(PELE)] + cinto('#1f1712')
def pes_nu():
    c = Grupo('#3d362e', k=.03, res=.016, dec=.28); pernas(c, .088, .065, .055); b = Grupo('#412c1f', k=.018, res=.0125, dec=.3); botas(b, .060, .30); b.esp('cap', (.138, .015, .30), (.137, .010, .335), .076, .082, osso='canela.L', cor='#5b3c26'); t = Grupo('#1f1712', k=.003, res=.011, dec=.33); [t.esp('toro', (.139, .012, z), .064, .009, osso='canela.L') for z in (.24, .17)]; return [c, b, t]
def capa(cor='#4a1719'):
    r = np.random.default_rng(8); g = Grupo(cor, k=.015, res=.0165, dec=.28)
    for i in range(13):
        a = (i - 6) / 6; on = .024 * (i % 2); w = H(cor, 1.15 if i % 2 else .8); ch = r.uniform(.16, .34) + .05 * abs(a)
        g.cap((a * .17, .108 - abs(a) * .035, 1.465), (a * .225, .175 + on, 1.05), .024, .027, osso='capa1', cor=w); g.cap((a * .225, .175 + on, 1.05), (a * .315, .245 + on * 1.8, .52), .027, .036, osso='capa2', cor=w); g.cap((a * .315, .245 + on * 1.8, .52), (a * .345, .275 + on * 2, ch), .036, .007, osso='capa2', cor=w)
    o = Grupo(OURO, k=0, metal=.8, nivel=.85, res=.0105, dec=.36); o.esp('elip', (.158, -.075, 1.475), (.032, .022, .032), osso='peito'); o.cap((-.158, -.085, 1.470), (0, -.165, 1.435), .0085, osso='peito'); o.cap((0, -.165, 1.435), (.158, -.085, 1.470), .0085, osso='peito')
    return [g, o, gola_pele(r, 1.485, .165, 22, .085, '#3b3028')]
def barba(cor):
    g = Grupo(cor, k=.010, res=.0110, dec=.3, mat='cabelo'); r = np.random.default_rng(4)
    for j in range(2):
        for x in (-.085, -.055, -.02, .015, .05, .085): x += .012 * j; g.cap((x, -.078 + abs(x) * .55 - .012 * j, 1.632 - .02 * j), (x * .6 + r.normal(0, .006), -.118 + abs(x) * .32 - .01 * j, 1.492 + abs(x) * .7 + r.uniform(-.015, .015)), .032, .006, osso='cabeca', cor=hexa(cor) * r.uniform(.75, 1.35))
    g.esp('cap', (.004, -.144, 1.637), (.066, -.116, 1.605), .015, .005, osso='cabeca'); g.esp('cap', (.112, -.01, 1.70), (.085, -.05, 1.61), .020, .028, osso='cabeca'); g.elip((0, -.14, 1.609), (.026, .03, .008), osso='cabeca', corta=True); return [g]
A.PECAS.update(peito_nu=peito_nu, pes_nu=pes_nu, peito_placa=peito_placa, pes_placa=pes_placa, cabeca_placa=cabeca_placa, peito_couro=peito_couro, pes_couro=pes_couro, cabeca_couro=cabeca_couro, peito_pano=peito_pano, pes_pano=pes_pano, cabeca_pano=cabeca_pano, capa=capa, barba=lambda: barba('#5a341c'))
if __name__ == '__main__':
    import pickle; TAM = dict(barba=256, capa=512, pes_nu=512, pes_pano=512)
    for n in sys.argv[2].split(','):
        limpar(); G = A.PECAS[n](); d = pintar(esculpir(n, G), G, TAM.get(n, 1024)); pickle.dump(d, open(f'{sys.argv[1]}/{n}.pk', 'wb')); print(n, len(d['F']), flush=True)
    os._exit(0)
