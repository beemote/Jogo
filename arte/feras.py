"""Feras da 2.2: as criaturas de combate refeitas (as montarias e os animais mansos seguem em bichos.py / bichos2.py).
Regra: corpo escuro, veios de luz, armadura natural (osso, pedra, cristal, casca) e silhueta que se lê de longe.   uso: feras.py <modelos> <fotos> nome"""
import bichos as B, bichos2 as B2; from bichos import *
MATCOR.update({'#b8a888': 'osso', '#8f8168': 'osso', '#3a332e': 'osso', '#26211f': 'osso', '#4a5560': 'osso'})
OSSO, CHIFRE = '#b8a888', '#3a332e'
def H(c, f): return hexa(c) * f
def espinho(g, p, d, L, r, osso, cor=None, curva=(0, .35, 0), n=3, par=True):
    """Espinho curvo em n gomos: p base, d direção, L comprimento."""
    p = np.array(p, float); d = np.array(d, float); d /= np.linalg.norm(d); k = np.array(curva); f = (lambda *a, **q: g.esp('cap', *a, **q)) if par else g.cap; c0 = hexa(cor) if cor else g.cor
    for i in range(n):
        q = p + d * L / n; f(tuple(p), tuple(q), r * (1 - i / n), max(r * (1 - (i + 1) / n), .004), osso=osso, cor=c0 * (.75 + .4 * i / n)); p = q; d = d + k / n * 1.6; d /= np.linalg.norm(d)
def placas(g, L, r=.0, cor=None, rng=None, g_=10):
    for c, h, o, par in L:
        a = (rng.uniform(-g_, g_, 3) if rng is not None else (0, 0, 0)); (g.esp if par else (lambda n, *x, **y: getattr(g, n)(*x, **y)))('caixa', c, h, min(h) * .55, R=rot(*a), osso=o, cor=cor)
def crina(g, y0, y1, z0, z1, n, L, r, osso, cor, rng, abre=.06, cima=.9):
    for i in range(n):
        t = i / max(n - 1, 1); y = y0 + (y1 - y0) * t; z = z0 + (z1 - z0) * t
        for x in (-1, 0, 1): v = np.array([x * .35 + rng.normal(0, .12), .75, cima + rng.normal(0, .1)]); v /= np.linalg.norm(v); a = np.array([x * abre, y, z - abs(x) * .03]); l = L * rng.uniform(.75, 1.25) * (1 - .25 * abs(x)); b = a + v * l * .55; g.cap(tuple(a), tuple(b), r, r * .6, osso=osso(y) if callable(osso) else osso, cor=H(cor, rng.uniform(.7, 1.1))); g.cap(tuple(b), tuple(b + (v + (0, .45, -.25)) * l * .45), r * .6, .005, osso=osso(y) if callable(osso) else osso, cor=H(cor, rng.uniform(1.1, 1.7)))
def luzes(cor, res=.009): return Grupo(cor, k=0, brilho=1., res=res, dec=.5)
OP = lambda y: 'peito' if y < .2 else 'quadril'

def lobo(cor='#34333a', b='#57525a', luz='#ff7a1e', cr='#1d1b20', gelo=False):
    m = dict(alt=.80, comp=1.0, larg=.16, corpo=(.185, .27, .235), perna=(.088, .055, .042), cabeca=(-.84, 1.02), cauda=.62, cor=cor, barriga=b, costas=H(cor, .55), cern=.09); g = quad_corpo(m); g.veia = (luz, .20, .55); G = pata(g, m, .078, H(cor, .7), CHIFRE); r = np.random.default_rng(3)
    g.cap((0, -.44, .93), (0, -.74, 1.02), .19, .145, osso='pescoco'); g.elip((0, -.82, 1.04), (.135, .145, .115), osso='cabeca'); g.cap((0, -.90, 1.03), (0, -1.14, .985), .080, .050, osso='cabeca'); g.cap((0, -.88, .945), (0, -1.10, .885), .058, .036, osso='cabeca', cor=b); g.esp('cap', (.03, -.95, 1.095), (.10, -.86, 1.12), .024, .03, osso='cabeca', cor=H(cor, .6))
    f = Grupo(cor, k=.012, res=.0145, dec=.33); f.esp('cap', (.080, -.77, 1.12), (.15, -.66, 1.34), .055, .008, osso='cabeca', cor=H(cor, .8)); f.cap((0, .52, .84), (0, .82, .74), .06, .11, osso='cauda1', cor=cr); f.cap((0, .82, .74), (0, 1.18, .60), .11, .012, osso='cauda2', cor=H(cr, 1.5))
    for i in range(9): a = i * T2 / 9; f.cap((S(a) * .05, .80, .75 + C(a) * .05), (S(a) * .17, 1.05, .66 + C(a) * .14), .045, .006, osso='cauda2', cor=H(cr, r.uniform(.8, 1.8)))
    crina(f, -.76, .30, 1.13, 1.04, 11, .30, .055, lambda y: 'pescoco' if y < -.45 else OP(y), cr, r)
    for j in range(3): pelos(f, [(S(a) * .20, -.64 + .10 * j, 1.00 + C(a) * .20 - .04 * j) for a in np.linspace(-2.7, 2.7, 9)], .22, .05, (0, .9, -.05), 'pescoco', hexa_s(H(cr, 1.4)), r)
    d = Grupo('#efe8d6', k=0, res=.008, dec=.5); [d.esp('cap', (.044 + .008 * i, -1.10 + .06 * i, .965), (.043 + .008 * i, -1.11 + .06 * i, .885 + .018 * i), .014, .003, osso='cabeca') for i in range(4)]; [d.esp('cap', (.035 + .006 * i, -1.07 + .06 * i, .905), (.036 + .006 * i, -1.07 + .06 * i, .955), .010, .003, osso='cabeca') for i in range(3)]
    k = Grupo('#a9dcff' if gelo else OSSO, k=.004, res=.0125, dec=.38, mat='osso', brilho=.35 if gelo else 0)
    for i, y in enumerate(np.linspace(-.36, .44, 6)): espinho(k, (0, y, 1.05 - .03 * i), (0, .55, 1), .20 - .018 * i, .036, OP(y), par=False)
    espinho(k, (.17, -.44, 1.02), (.7, .35, .7), .22, .04, 'peito'); espinho(k, (.20, -.36, .93), (.9, .45, .35), .17, .034, 'peito'); k.cap((0, -.80, 1.150), (0, -1.10, 1.030), .034, .018, osso='cabeca')
    n = Grupo('#1c1a1c', k=0, res=.009, dec=.4); n.elip((0, -1.18, .995), (.032, .024, .024), osso='cabeca')
    return m, [g, n, f, k, d, olhos((.083, -.955, 1.062), (.026, .036, .018), luz if not gelo else '#6fe8ff', 1.)] + G
def javali(cor='#33261f', luz='#ff5a1e'):
    m = dict(alt=.72, comp=.92, larg=.17, corpo=(.29, .34, .33), perna=(.105, .066, .046), cabeca=(-.82, .66), cauda=.25, cor=cor, barriga='#4a372c', costas='#1e1613', cern=.13); g = quad_corpo(m); g.veia = (luz, .24, .5); r = np.random.default_rng(3)
    for y, o in ((-.46, 'fi.L'), (.48, 'ti.L')): g.esp('caixa', (.17, y - .015, .04), (.045, .058, .04), .012, osso=o, cor='#171210')
    g.cap((0, -.44, .80), (0, -.72, .72), .28, .20, osso='cabeca'); g.cap((0, -.72, .68), (0, -1.05, .53), .165, .095, osso='cabeca', cor='#4a372c'); g.esp('elip', (.10, -.84, .80), (.06, .11, .04), osso='cabeca', cor='#1e1613')
    n = Grupo('#8a4a42', k=.004, res=.01, dec=.4); n.cap((0, -1.07, .525), (0, -1.10, .515), .088, .082, osso='cabeca'); n.esp('elip', (.034, -1.18, .525), (.018, .024, .024), osso='cabeca', corta=True)
    d = Grupo('#d8c4a0', k=.006, res=.0105, dec=.42)
    for p, v, L, w in (((.09, -.98, .48), (.9, -.45, .25), .36, .040), ((.11, -.86, .50), (1., -.2, .2), .24, .030)): espinho(d, p, v, L, w, 'cabeca', curva=(-.45, -.25, 1.3), n=4)
    f = Grupo('#1e1613', k=.012, res=.0155, dec=.33); crina(f, -.66, .46, 1.10, 1.04, 13, .34, .060, lambda y: 'cabeca' if y < -.55 else OP(y), '#1e1613', r, .07, 1.1); f.esp('cap', (.14, -.60, .90), (.26, -.50, 1.04), .065, .012, osso='cabeca'); f.cap((0, .52, .74), (0, .72, .58), .03, .012, osso='cauda1')
    k = Grupo('#5a4c40', k=.006, res=.0155, dec=.34, mat='rocha'); k.brasa = hexa(luz); k.runas = []
    placas(k, [((.23, -.42, .88), (.09, .16, .15), 'peito', True), ((.27, -.24, .74), (.06, .13, .15), 'peito', True), ((.24, .36, .82), (.08, .16, .14), 'quadril', True), ((.0, -.80, .87), (.09, .10, .045), 'cabeca', False), ((.0, -.95, .72), (.065, .09, .04), 'cabeca', False)], rng=r, g_=14)
    espinho(k, (.27, -.46, 1.0), (.8, .3, .7), .18, .045, 'peito'); espinho(k, (.27, .36, .94), (.8, .4, .6), .15, .04, 'quadril')
    return m, [g, n, d, f, k, olhos((.150, -.86, .775), (.028, .038, .020), luz, 1.)]
def onca(luz='#ffb020'):
    c = '#7a4a1e'; m = dict(alt=.76, comp=1.08, larg=.17, corpo=(.205, .30, .235), perna=(.10, .068, .056), cabeca=(-.84, .93), cauda=.95, cor=c, barriga='#b08a5a', costas='#4a2c14', cern=.07); g = quad_corpo(m); g.veia = (luz, .24, .32); G = pata(g, m, .090, hexa(c), CHIFRE); r = np.random.default_rng(4)
    g.cap((0, -.50, .86), (0, -.76, .92), .185, .15, osso='pescoco'); g.elip((0, -.84, .95), (.15, .15, .13), osso='cabeca'); g.cap((0, -.93, .925), (0, -1.04, .905), .092, .074, osso='cabeca', cor='#b08a5a'); g.cap((0, -.91, .865), (0, -1.00, .835), .07, .05, osso='cabeca', cor='#b08a5a')
    g.cap((0, .56, .80), (0, 1.0, .58), .052, .044, osso='cauda1'); g.cap((0, 1.0, .58), (0, 1.40, .68), .044, .036, osso='cauda2', cor='#4a2c14')
    f = Grupo(c, k=.01, res=.014, dec=.35); f.esp('cap', (.10, -.79, 1.05), (.145, -.74, 1.15), .055, .018, osso='cabeca'); f.mat = 'curto'; crina(f, -.72, .1, 1.08, 1.06, 8, .18, .045, lambda y: 'pescoco' if y < -.45 else 'peito', '#2a190c', r, .05, .6)
    k = Grupo(OSSO, k=.004, res=.0125, dec=.38); k.elip((0, -.93, 1.045), (.075, .11, .035), osso='cabeca'); k.esp('elip', (.075, -.87, 1.05), (.05, .09, .03), osso='cabeca')
    for i, y in enumerate(np.linspace(-.40, .40, 5)): espinho(k, (0, y, 1.06 - .035 * i), (0, .7, 1), .13, .032, OP(y), par=False)
    espinho(k, (.20, -.48, 1.02), (.7, .5, .6), .19, .042, 'peito'); espinho(k, (.22, -.40, .92), (.9, .5, .3), .15, .036, 'peito'); espinho(k, (0, 1.38, .68), (0, .8, .7), .20, .040, 'cauda2', par=False); espinho(k, (.03, 1.34, .69), (.8, .6, .5), .13, .028, 'cauda2')
    d = Grupo('#efe8d6', k=0, res=.0085, dec=.45); d.esp('cap', (.045, -1.05, .90), (.047, -1.075, .74), .021, .004, osso='cabeca'); [d.esp('cap', (.02 + .02 * i, -1.06, .86), (.02 + .02 * i, -1.065, .895), .009, .003, osso='cabeca') for i in range(2)]
    n = Grupo('#2a1512', k=0, res=.009, dec=.4); n.elip((0, -1.105, .95), (.034, .022, .022), osso='cabeca'); g.mat = 'onca'
    return m, [g, f, k, d, n, olhos((.070, -.965, .982), (.028, .028, .016), '#d8ff3a', 1.)] + G
def urso_neve(luz='#4fd0ff'):
    cor = '#a9b4c0'; m = dict(alt=1.02, comp=1.22, larg=.26, corpo=(.42, .48, .44), perna=(.18, .14, .115), cabeca=(-1.10, 1.10), cauda=.15, cor=cor, barriga='#7f8b99', costas='#8794a4', cern=.16, k=.07, res=.028); g = quad_corpo(m); G = pata(g, m, .145, '#5a6674', CHIFRE); r = np.random.default_rng(5); g.veia = (luz, .30, .45)
    g.cap((0, -.60, 1.18), (0, -.95, 1.15), .36, .27, osso='pescoco'); g.elip((0, -1.08, 1.17), (.24, .23, .21), osso='cabeca'); g.cap((0, -1.20, 1.13), (0, -1.42, 1.08), .135, .092, osso='cabeca', cor='#5a6674'); g.cap((0, -1.16, 1.0), (0, -1.36, .95), .10, .066, osso='cabeca', cor='#5a6674')
    f = Grupo(cor, k=.02, res=.021, dec=.33); f.esp('elip', (.18, -.99, 1.37), (.075, .045, .075), osso='cabeca')
    for j in range(5): pelos(f, [(S(a) * (.37 + .035 * min(j, 2)), -.80 + .15 * j, 1.18 + C(a) * (.37 + .045 * min(j, 2))) for a in np.linspace(-2.2, 2.2, 15)], .46, .062, (0, 1., .12), 'pescoco' if j < 2 else 'peito', hexa_s(H('#8794a4', 1.0)), r)
    k = Grupo('#9fdcff', k=.004, res=.018, dec=.38, mat='osso', brilho=.4)
    for i in range(16): y = r.uniform(-.60, .10); a = r.uniform(-.9, .9); p = (S(a) * .36, y, 1.22 + C(a) * .40); espinho(k, p, (S(a) * .9, .35, C(a) + .3), r.uniform(.18, .42), r.uniform(.045, .075), 'peito', curva=(0, 0, 0), n=2, par=False)
    n = Grupo('#1c1715', k=0, res=.012, dec=.4); n.elip((0, -1.50, 1.115), (.055, .035, .038), osso='cabeca'); d = Grupo('#efe8d6', k=0, res=.0105, dec=.45); d.esp('cap', (.062, -1.43, 1.04), (.062, -1.45, .92), .022, .004, osso='cabeca'); d.esp('cap', (.045, -1.38, .97), (.05, -1.39, 1.05), .016, .004, osso='cabeca')
    return m, [g, f, k, n, d, olhos((.122, -1.275, 1.225), (.034, .036, .022), luz, 1.)] + G
def sapo(luz='#b6ff2a'):
    c = '#3a4a26'; m = dict(alt=.48, comp=.62, larg=.38, corpo=(.48, .44, .40), perna=(.14, .10, .075), cabeca=(-.62, .70), cauda=.05, cor=c, barriga='#8f8a4a', costas='#26331b', k=.06, res=.026); g = quad_corpo(m); g.veia = (luz, .26, .45); r = np.random.default_rng(8)
    g.elip((0, -.40, .66), (.44, .31, .25), osso='cabeca'); g.elip((0, -.50, .47), (.40, .28, .13), osso='cabeca', cor='#8f8a4a'); g.esp('elip', (.24, -.52, .88), (.11, .11, .10), osso='cabeca')
    for y, o in ((-.34, 'fi.L'), (.34, 'ti.L')):
        for dx in (-.12, 0, .12): g.esp('cap', (.38, y, .07), (.40 + dx * 1.4, y - .26, .035), .055, .034, osso=o, cor='#4f6330')
    v = Grupo(luz, k=.004, res=.018, dec=.4, brilho=.75)   # bolsas de veneno
    for i in range(11): a = r.uniform(-1.1, 1.1); y = r.uniform(-.12, .42); q = .47 * math.sqrt(max(.15, 1 - (y / .64) ** 2)); v.elip((S(a) * q, y, .52 + C(a) * q * .84), r.uniform(.045, .085), osso='peito', cor=H(luz, r.uniform(.55, 1.)))
    k = Grupo(CHIFRE, k=.005, res=.0155, dec=.36, mat='osso')
    for i in range(20): a = r.uniform(-1.3, 1.3); y = r.uniform(-.20, .46); q = .47 * math.sqrt(max(.15, 1 - (y / .64) ** 2)); espinho(k, (S(a) * q, y, .52 + C(a) * q * .84), (S(a), .5, C(a)), r.uniform(.10, .20), .036, 'peito', n=2, par=False)
    espinho(k, (.26, -.46, .95), (.6, .6, .8), .26, .05, 'cabeca'); espinho(k, (.36, -.34, .82), (.9, .5, .4), .22, .045, 'cabeca'); espinho(k, (0, -.62, .86), (0, -.2, 1), .15, .04, 'cabeca', par=False)
    b = Grupo('#1c1510', k=0, res=.015, dec=.4); [b.esp('cap', (.065 * i, -.698 + .0095 * i * i, .575 + .007 * i), (.065 * (i + 1), -.698 + .0095 * (i + 1) ** 2, .582 + .007 * i), .016, osso='cabeca') for i in range(5)]
    d = Grupo('#d8c4a0', k=0, res=.0105, dec=.42); [d.esp('cap', (.05 + .07 * i, -.70 + .0095 * (i + .7) ** 2, .57 + .007 * i), (.05 + .07 * i, -.715 + .0095 * (i + .7) ** 2, .50 if i % 2 else .47), .017, .004, osso='cabeca') for i in range(4)]
    p = Grupo('#0c0a08', k=0, res=.01, dec=.4); p.esp('elip', (.275, -.625, .895), (.055, .02, .018), osso='cabeca')
    return m, [g, v, k, b, d, p, olhos((.255, -.565, .89), (.09, .068, .07), '#ffb020', .9, .012)]
def tatu(luz='#ffcf4a'):
    c = '#4a3f36'; m = dict(alt=.70, comp=1.02, larg=.24, corpo=(.37, .36, .35), perna=(.13, .095, .078), cabeca=(-.98, .62), cauda=.65, cor=c, barriga='#6b5a48', costas='#3a3029', k=.05, res=.025); g = quad_corpo(m); G = pata(g, m, .105, H(c, .8), CHIFRE); r = np.random.default_rng(2)
    K = Grupo('#5c5148', k=.006, res=.0185, dec=.33, mat='rocha'); K.brasa = hexa(luz); K.runas = [((.45, -.15, .85), (.9, -.1, .45), .13)]
    for i in range(11): t = (i - 5) / 5.6; y = t * .88 - .02; q = .49 * math.sqrt(1 - .55 * t * t); K.elip((0, y, .75 + .06 * (1 - t * t)), (q, .080, q * .95), osso=OP(y), cor=H('#5c5148', 1.18 if i % 2 else .8))
    K.caixa((0, 0, .36), (.7, 1.4, .18), 0, osso='peito', corta=True)
    for i in range(9): t = (i - 4) / 5.; y = t * .82; q = .49 * math.sqrt(1 - .5 * t * t); espinho(K, (0, y, .78 + q * .92), (0, .5, 1), .20, .05, OP(y), par=False); espinho(K, (q * .72, y, .78 + q * .62), (.8, .5, .7), .17, .044, OP(y))
    g.cap((0, -.56, .70), (0, -.88, .66), .20, .15, osso='pescoco'); g.elip((0, -.96, .66), (.145, .17, .13), osso='cabeca'); g.cap((0, -1.03, .62), (0, -1.28, .52), .10, .06, osso='cabeca'); K.elip((0, -.95, .75), (.145, .19, .075), osso='cabeca'); K.elip((0, -1.15, .64), (.075, .12, .05), osso='cabeca'); g.esp('cap', (.10, -.84, .78), (.16, -.78, .95), .055, .02, osso='cabeca')
    for i in range(6): t = i / 5; K.elip((0, .62 + .55 * t, .68 - .30 * t), (.14 - .09 * t, .075, .14 - .09 * t), osso='cauda1' if t < .5 else 'cauda2')
    for v in ((.8, .3, .4), (0, .5, 1)): espinho(K, (0, 1.17, .38), v, .20, .05, 'cauda2')
    return m, [g, K, olhos((.115, -1.07, .69), (.026, .03, .018), luz, 1.)] + G
def jacare(luz='#7dff4a'):
    c = '#2f3a24'; m = dict(alt=.46, comp=1.4, larg=.33, corpo=(.34, .50, .26), perna=(.115, .085, .068), cabeca=(-1.18, .52), cauda=1.3, cor=c, barriga='#7a7a4a', costas='#1f2818', k=.05, res=.025); g = quad_corpo(m); g.veia = (luz, .26, .38); G = pata(g, m, .095, H(c, .8), CHIFRE); r = np.random.default_rng(7)
    g.cap((0, -.68, .49), (0, -1.06, .52), .27, .22, osso='pescoco'); g.elip((0, -1.14, .55), (.23, .21, .145), osso='cabeca'); g.cap((0, -1.26, .55), (0, -1.86, .50), .155, .105, osso='cabeca'); g.cap((0, -1.22, .39), (0, -1.78, .33), .125, .085, osso='cabeca', cor='#7a7a4a'); g.esp('elip', (.12, -1.20, .69), (.06, .08, .05), osso='cabeca'); g.elip((0, -1.90, .57), (.065, .05, .035), osso='cabeca', cor=H(c, .6))
    g.cap((0, .68, .47), (0, 1.32, .38), .27, .17, osso='cauda1'); g.cap((0, 1.32, .38), (0, 2.12, .26), .17, .03, osso='cauda2')
    K = Grupo('#2a2a22', k=.004, res=.0165, dec=.36, mat='osso')
    for i in range(15): t = i / 14; y = -.72 + 2.7 * t; z = .73 - max(0, y - .6) * .30; w = .16 * (1 - .8 * max(0, y - .55) / 1.5); o = 'peito' if y < .3 else 'quadril' if y < .7 else 'cauda1' if y < 1.32 else 'cauda2'; espinho(K, (max(w, .012), y, z - .05), (.35, .6, 1), .21 - .09 * t, .058 - .02 * t, o, n=2)
    for i in range(6): y = -.55 + .22 * i; espinho(K, (.31, y, .55), (1, .5, .35), .15, .044, OP(y), n=2)
    espinho(K, (.20, -1.02, .62), (.8, .7, .5), .24, .05, 'cabeca'); placas(K, [((0, -1.42, .685), (.07, .14, .03), 'cabeca', False), ((.0, -1.66, .635), (.06, .10, .025), 'cabeca', False)])
    d = Grupo('#efe8d6', k=0, res=.0095, dec=.45); [d.esp('cap', (.128 - .005 * i, -1.32 - .075 * i, .475), (.140 - .005 * i, -1.33 - .075 * i, .355 if i % 2 else .39), .019, .003, osso='cabeca') for i in range(8)]; [d.esp('cap', (.110 - .004 * i, -1.36 - .075 * i, .39), (.120 - .004 * i, -1.36 - .075 * i, .47), .015, .003, osso='cabeca') for i in range(6)]
    return m, [g, K, d, olhos((.155, -1.245, .715), (.026, .034, .020), '#ffd23a', 1.)] + G
def cobra(c='#2c3320', c2='#7a7a4a', cr='#1b2014', luz='#b6ff3a', fogo=False):
    m = dict(alt=.55, comp=1.5, larg=.2, corpo=(.2, .3, .2), perna=(.1, .1, .1), cabeca=(-1.25, 1.55), cauda=1.4, cor=c); g = Grupo(c, k=.03, res=.026, dec=.32, mat='rocha' if fogo else 'couro'); g.brasa = hexa(luz); g.runas = []; g.veia = (luz, .17, .55); r = np.random.default_rng(3)
    P = [(0, 2.45, .06), (.30, 2.05, .13), (.10, 1.6, .20), (-.40, 1.25, .25), (-.34, .8, .28), (.30, .45, .30), (.40, 0, .32), (-.18, -.35, .36), (-.30, -.75, .52), (-.06, -.98, .94), (0, -1.05, 1.34), (0, -1.25, 1.60)]; R = [.02, .09, .14, .19, .23, .26, .27, .265, .25, .23, .20, .16]; O = ['cauda2', 'cauda2', 'cauda2', 'cauda1', 'quadril', 'quadril', 'peito', 'peito', 'peito', 'pescoco', 'pescoco', 'cabeca']
    K = Grupo('#241e1c' if fogo else CHIFRE, k=.004, res=.017, dec=.37, mat='osso')
    for i in range(11):
        a, b = np.array(P[i]), np.array(P[i + 1]); g.cap(tuple(a), tuple(b), R[i], R[i + 1], osso=O[i + 1]); t = b - a; t /= np.linalg.norm(t); cima = np.array([0, .75, .65]) if i > 7 else np.array([0, 0, 1.]); cima = cima - t * (cima @ t); cima /= np.linalg.norm(cima)
        for u in (.25, .75): q = a + (b - a) * u; w = R[i] + (R[i + 1] - R[i]) * u; g.elip(tuple(q + cima * w * .55), (w * .7, w * .7, w * .55), osso=O[i + 1], cor=cr); espinho(K, tuple(q + cima * w * .85), tuple(cima - t * .5), .10 + w * .55, .02 + w * .17, O[i + 1], par=False, n=2, curva=(0, 0, 0))
        if i > 7: g.cap(tuple(a + (0, -R[i] * .5, 0)), tuple(b + (0, -R[i + 1] * .5, 0)), R[i] * .7, R[i + 1] * .7, osso=O[i + 1], cor=c2)
    g.esp('elip', (.20, -.98, 1.16), (.20, .07, .30), R=rot(0, 14, 0), osso='pescoco'); g.elip((0, -1.33, 1.64), (.20, .23, .14), osso='cabeca'); g.cap((0, -1.42, 1.64), (0, -1.72, 1.57), .155, .098, osso='cabeca'); g.cap((0, -1.38, 1.49), (0, -1.62, 1.36), .115, .070, osso='cabeca', cor=c2)
    espinho(K, (.14, -1.28, 1.74), (.6, .9, .7), .38, .058, 'cabeca'); espinho(K, (.19, -1.26, 1.62), (.9, .9, .1), .30, .050, 'cabeca'); espinho(K, (.10, -1.42, 1.76), (.25, .7, .8), .20, .038, 'cabeca'); K.esp('cap', (.05, -1.56, 1.69), (.14, -1.40, 1.72), .030, .04, osso='cabeca')
    d = Grupo('#efe8d6', k=0, res=.0095, dec=.45); d.esp('cap', (.065, -1.70, 1.52), (.068, -1.74, 1.32), .022, .003, osso='cabeca'); [d.esp('cap', (.10, -1.60 + .07 * i, 1.53), (.10, -1.60 + .07 * i, 1.45), .014, .003, osso='cabeca') for i in range(3)]; X = [g, K, d, olhos((.135, -1.52, 1.655), (.030, .044, .022), '#ff3a1a' if not fogo else '#fff2b0', 1.)]
    if fogo:
        f = Grupo('#ff8a1e', k=.01, res=.023, dec=.35, brilho=.32)
        for i in range(2, 12):
            for k in range(3): a = np.array(P[i]) + r.normal(0, .07, 3); L = r.uniform(.22, .46); y = a + (r.normal(0, .08), .16, R[i] * .7 + L); z = y + (r.normal(0, .06), .14, L * .5); a = a + (0, .04 if i < 9 else R[i] * .6, R[i] * .7); f.cap(tuple(a), tuple(y), .07, .04, osso=O[i], cor=['#a82408', '#d8480c', '#e86a14'][k]); f.cap(tuple(y), tuple(z), .04, .004, osso=O[i], cor='#f09a30')
        X.append(f)
    return m, X
def touro(luz='#ff5a1e'):
    cor = '#2b211f'; m = dict(alt=1.15, comp=1.28, larg=.27, corpo=(.43, .48, .46), perna=(.165, .092, .070), cabeca=(-1.16, 1.18), cauda=.6, cor=cor, barriga='#3f302b', costas='#1a1413', cern=.24, k=.065, res=.030); g = quad_corpo(m); g.veia = (luz, .30, .45); r = np.random.default_rng(1)
    for y, o in ((-.64, 'fi.L'), (.67, 'ti.L')): g.esp('caixa', (.27, y - .012, .06), (.072, .084, .06), .018, osso=o, cor='#120e0d')
    g.cap((0, -.56, 1.44), (0, -1.0, 1.28), .40, .26, osso='pescoco'); g.elip((0, -.42, 1.66), (.28, .34, .22), osso='peito', cor=H(cor, .7)); g.elip((0, -1.12, 1.24), (.205, .21, .19), osso='cabeca'); g.cap((0, -1.18, 1.16), (0, -1.44, 1.0), .155, .125, osso='cabeca'); g.elip((0, -1.50, .98), (.13, .06, .095), osso='cabeca', cor='#5a423a')
    f = Grupo('#1a1413', k=.012, res=.019, dec=.34); f.esp('elip', (.29, -1.0, 1.26), (.11, .04, .055), osso='cabeca'); crina(f, -.98, .35, 1.62, 1.80, 12, .36, .075, lambda y: 'pescoco' if y < -.55 else 'peito', '#1a1413', r, .11, .7); pelos(f, [(x, -.80 + .08 * k, 1.05) for x in (-.12, 0, .12) for k in range(3)], .30, .06, (0, -.1, -1), 'pescoco', '#1a1413', r); f.cap((0, .70, 1.15), (0, 1.15, .75), .05, .04, osso='cauda1'); [f.cap((0, 1.18, .72), (S(i) * .10, 1.22 + C(i) * .08, .42), .05, .008, osso='cauda2') for i in range(5)]
    h = Grupo('#cdb894', k=.008, res=.0165, dec=.4); P = [(.15, -1.04, 1.40), (.42, -1.02, 1.46), (.66, -1.16, 1.58), (.74, -1.42, 1.72), (.66, -1.66, 1.88)]; [h.esp('cap', a, b, q, q * .78, osso='cabeca', cor=H('#cdb894', 1 - .16 * i)) for i, (a, b, q) in enumerate(zip(P, P[1:], (.088, .070, .052, .034)))]
    K = Grupo('#544a46', k=.005, res=.019, dec=.34, mat='rocha'); K.brasa = hexa(luz); K.runas = [((.42, -.50, 1.55), (.85, -.35, .4), .13)]
    placas(K, [((.32, -.52, 1.52), (.13, .20, .19), 'peito', True), ((.38, -.36, 1.28), (.08, .18, .19), 'peito', True), ((.36, .46, 1.36), (.10, .22, .19), 'quadril', True), ((0, -1.20, 1.38), (.13, .13, .06), 'cabeca', False), ((0, -1.36, 1.22), (.09, .12, .05), 'cabeca', False)], rng=r, g_=14); espinho(K, (.38, -.50, 1.70), (.8, .3, .8), .28, .07, 'peito'); espinho(K, (.40, .44, 1.52), (.8, .5, .6), .22, .06, 'quadril')
    a = Grupo('#8a6a34', k=.004, res=.015, dec=.4, metal=.85); a.toro((0, -1.55, .93), .075, .016, R=rot(90), osso='cabeca')
    return m, [g, f, h, K, a, olhos((.172, -1.24, 1.27), (.030, .040, .024), luz, 1.)]
def ema(luz='#ff9a2a'):
    cor = '#2f2b2c'; m = dict(alt=1.15, comp=.55, larg=.155, corpo=(.24, .3, .24), perna=(.1, .05, .035), cabeca=(-.66, 2.12), cauda=.3, cor=cor, res=.024); g = Grupo('#6a4a40', k=.04, res=.024, dec=.32, mat='couro'); g.veia = (luz, .16, .5); r = np.random.default_rng(5)
    g.elip((0, .06, 1.22), (.31, .50, .31), osso='peito', cor=cor); g.cap((0, -.30, 1.32), (0, -.50, 1.74), .13, .068, osso='pescoco'); g.cap((0, -.50, 1.74), (0, -.54, 2.06), .068, .060, osso='pescoco'); g.elip((0, -.60, 2.12), (.088, .115, .085), osso='cabeca'); k = Grupo('#3a2f24', k=.005, res=.0115, dec=.4, mat='osso'); k.cap((0, -.66, 2.13), (0, -.86, 2.08), .058, .036, osso='cabeca'); k.cap((0, -.86, 2.08), (0, -.93, 1.98), .036, .005, osso='cabeca'); k.elip((0, -.58, 2.24), (.026, .11, .11), osso='cabeca')
    p = Grupo('#1c1a1d', k=.008, res=.019, dec=.35)
    for i in range(50): a = r.uniform(-1.7, 1.7); y = r.uniform(-.24, .46); q = np.array([S(a) * .29, y, 1.24 + C(a) * .28]); L = r.uniform(.24, .40); p.cap(tuple(q), tuple(q + (S(a) * .11, L, .02 + .08 * C(a))), .058, .008, osso='peito' if y < .2 else 'quadril', cor=H('#2a2529', r.uniform(.6, 1.7)))
    for i in range(9): x = (i - 4) * .06; p.cap((x, .46, 1.28), (x * 2.2, .92, 1.42 - .12 * abs(x) * 9 * .3), .055, .010, osso='cauda1', cor=H('#5a2418' if i % 2 else '#2a2529', 1.2))
    for i in range(9): t = i / 8; y0 = -.36 - .20 * t; z0 = 1.50 + .66 * t; p.cap((0, y0 + .05, z0), (r.normal(0, .05), y0 + .30, z0 + .14), .030, .005, osso='pescoco' if t < .85 else 'cabeca', cor=H('#5a2418', r.uniform(.9, 1.6)))
    p.esp('cap', (.28, -.14, 1.30), (.44, .42, 1.16), .11, .02, osso='fe.L', cor='#2a2529')
    Lt = m['comp'] / 2; e = Grupo('#5c4a3c', k=.012, res=.0155, dec=.35, mat='couro'); e.esp('cap', (.155, Lt - .04, 1.10), (.155, Lt - .10, .60), .125, .062, osso='te.L', cor=cor); e.esp('cap', (.155, Lt - .10, .60), (.155, Lt + .02, .07), .050, .040, osso='ti.L'); [e.esp('cap', (.155, Lt + .02, .06), (.155 + dx, Lt - .24 + abs(dx), .025), .042, .02, osso='ti.L') for dx in (-.10, 0, .10)]; [k.esp('cap', (.155 + dx, Lt - .24 + abs(dx), .035), (.155 + dx * 1.3, Lt - .37 + abs(dx), .010), .024, .003, osso='ti.L') for dx in (-.10, 0, .10)]
    return m, [g, p, e, k, olhos((.072, -.665, 2.15), (.018, .024, .018), luz, 1.)]
def vespa(luz='#ffb020'):
    c = '#8a5a14'; m = dict(alt=1.25, comp=.7, larg=.14, corpo=(.2, .3, .2), perna=(.03, .02, .015), cabeca=(-.6, 1.32), cauda=.8, cor=c, res=.02); g = Grupo('#1f1a1c', k=.022, res=.0205, dec=.32, mat='umido'); g.veia = (luz, .16, .5)
    g.elip((0, -.14, 1.30), (.24, .28, .22), osso='peito', cor='#2a211f'); g.elip((0, -.50, 1.28), (.17, .15, .16), osso='cabeca')
    for i in range(6): t = i / 5; y = .22 + .74 * t; q = [.11, .225, .285, .26, .185, .09][i]; g.elip((0, y, 1.24 - .28 * t), (q, .115, q), osso='quadril' if i < 2 else 'cauda1' if i < 4 else 'cauda2', cor=c if i % 2 else '#171315')
    d = Grupo('#120f10', k=.003, res=.0115, dec=.4, mat='osso'); espinho(d, (0, .96, .94), (0, .7, -.8), .34, .05, 'cauda2', curva=(0, -.6, -.3), par=False); espinho(d, (.06, -.60, 1.38), (.6, -.7, .7), .32, .018, 'cabeca', curva=(.2, .6, .1)); espinho(d, (.08, -.61, 1.18), (.5, -.8, -.2), .20, .034, 'cabeca', curva=(-1.2, -.2, -.3))
    for y in (-.28, -.10, .06): espinho(d, (.10, y, 1.48), (.4, .5, 1), .17, .032, 'peito')
    for y, o in ((-.26, 'fe.L'), (-.07, 'fe.L'), (.12, 'te.L')): d.esp('cap', (.14, y, 1.16), (.36, y + .05, 1.06), .030, .024, osso=o); d.esp('cap', (.36, y + .05, 1.06), (.28, y + .17, .70), .024, .005, osso=o.replace('e.', 'i.'))
    a = Grupo('#6a4a24', k=.004, res=.0165, dec=.4, brilho=.06, mat='osso'); a.esp('elip', (.56, .02, 1.58), (.50, .17, .026), R=rot(0, -18, 14), osso='peito'); a.esp('elip', (.40, .26, 1.52), (.36, .13, .024), R=rot(0, -14, 34), osso='peito')
    return m, [g, d, a, olhos((.115, -.57, 1.32), (.058, .068, .078), '#ff3a18', .9, .01)]
QUADS = dict(lobo=lobo, lobo_neve=lambda: lobo('#8b97a6', '#6a7686', '#3ab8ff', '#dfe8f2', True), javali=javali, onca=onca, urso_neve=urso_neve, sapo=sapo, tatu=tatu, jacare=jacare, sucuri=cobra, boitata=lambda: cobra('#4a2620', '#8a3a1a', '#2a1512', '#ff6a14', True), touro=touro, ema_brava=ema, vespa=vespa)
# ---- oito patas
def aranha(c='#231d2b', pe='#3a2f48', luz='#c04aff'):
    O, G, an = B.aranha(c, pe); r = np.random.default_rng(4); g = Grupo(c, k=.025, res=.021, dec=.32); g.veia = (luz, .17, .5)
    g.elip((0, -.06, .52), (.27, .31, .19), osso='corpo'); g.elip((0, -.34, .50), (.19, .16, .15), osso='cabeca'); g.elip((0, .52, .74), (.40, .50, .39), osso='abdome', cor='#1a1521')
    p = Grupo('#1a1521', k=.008, res=.017, dec=.35, mat='pelo')
    for i in range(46): a = r.uniform(-1.5, 1.5); t = r.uniform(-.8, .9); w = math.sqrt(1 - t * t); q = np.array([S(a) * w * .39, .52 + t * .49, .74 + C(a) * w * .38]); v = np.array([S(a) * .5, .8, C(a) * .6]); p.cap(tuple(q), tuple(q + v * r.uniform(.09, .16)), .03, .004, osso='abdome', cor=H('#3a2f48', r.uniform(.6, 1.6)))
    m = luzes(luz, .014); m.esp('cap', (.0, .28, 1.09), (.13, .42, 1.10), .022, .03, osso='abdome'); m.esp('cap', (.13, .42, 1.10), (.02, .60, 1.13), .03, .022, osso='abdome'); m.esp('cap', (.02, .60, 1.13), (.16, .80, 1.03), .022, .028, osso='abdome'); m.elip((0, .92, .98), (.045, .07, .05), osso='abdome')
    k = Grupo('#14101a', k=.004, res=.0165, dec=.37, mat='osso'); [espinho(k, (.10, y, z), (.4, .3, 1), .19, .042, o) for y, z, o in ((-.22, .66, 'corpo'), (.0, .69, 'corpo'))]; [espinho(k, (.20 - .03 * i, .30 + .20 * i, 1.03), (.5, .4, 1), .22, .042, 'abdome') for i in range(3)]
    L = G[3]
    for i, an0 in enumerate((-58, -22, 18, 52)):
        q = math.radians(an0); dx, dy = C(q), S(q); a0 = np.array((.17 * dx, -.06 + .2 * dy, .5)); b = np.array((a0[0] + .42 * dx, a0[1] + .42 * dy, .92)); d = np.array((a0[0] + .92 * dx, a0[1] + .92 * dy, .30))
        L.esp('elip', tuple(b), (.062, .062, .062), osso=f'p{i}b.L'); L.esp('cap', tuple(a0), tuple((a0 + b) / 2), .085, .062, osso=f'p{i}a.L'); L.esp('cap', tuple(b), tuple((b + d) / 2), .055, .055, osso=f'p{i}b.L', cor=pe)
        for u in (.12, .4, .68): z = b + (d - b) * u; espinho(k, tuple(z), (dx * .5, dy * .5, 1), .13 - .05 * u, .028, f'p{i}b.L', n=2)
        z = a0 + (b - a0) * .7; espinho(k, tuple(z), (-dx * .3, -dy * .3, 1), .13, .03, f'p{i}a.L', n=2)
    q = Grupo('#0f0c12', k=.005, res=.012, dec=.4, mat='umido'); q.esp('elip', (.085, -.47, .45), (.06, .075, .07), osso='cabeca'); espinho(q, (.09, -.52, .42), (.1, -.5, -.9), .26, .036, 'cabeca', curva=(-.4, .8, 0), n=4)
    ol = luzes('#ff4a6a', .008); [ol.esp('elip', a, w, osso='cabeca') for a, w in (((.042, -.485, .565), .032), ((.105, -.455, .575), .024), ((.055, -.44, .625), .019), ((.125, -.41, .62), .016))]
    return O, [g, p, m, L, k, q, ol], an
def escorpiao(luz='#ff7a1e'):
    c = '#2c211e'; O, G, an0 = B.aranha(c, '#4a332a'); cor = {1: '#4a332a', 2: '#1f1715'}
    g = Grupo(c, k=.018, res=.0195, dec=.32, mat='umido'); g.veia = (luz, .17, .55); g.elip((0, -.05, .50), (.28, .38, .17), osso='corpo'); g.elip((0, -.34, .48), (.20, .16, .14), osso='cabeca'); g.elip((0, .34, .52), (.25, .28, .17), osso='abdome')
    K = Grupo('#1f1715', k=.004, res=.0165, dec=.36, mat='osso')
    for i in range(5): y = -.28 + .17 * i; K.elip((0, y, .58), (.27 - .02 * abs(i - 2), .11, .13), osso='corpo' if i < 3 else 'abdome', cor=H('#2c211e', 1.4 if i % 2 else .8)); espinho(K, (.16, y, .68), (.5, .4, 1), .15, .036, 'corpo' if i < 3 else 'abdome', n=2)
    P = [(0, .56, .56), (0, .88, .72), (0, 1.12, 1.04), (0, 1.17, 1.44), (0, 1.0, 1.78), (0, .68, 1.92)]
    for i, (a, b) in enumerate(zip(P, P[1:])): a, b = np.array(a), np.array(b); g.cap(tuple(a), tuple(b), .135 - .010 * i, .108 - .010 * i, osso='abdome', cor=cor[1 + i % 2]); t = (b - a) / np.linalg.norm(b - a); fora = np.array([0, t[2], -t[1]]); espinho(K, tuple((a + b) / 2 + fora * .09), tuple(fora), .16, .042, 'abdome', par=False, n=2, curva=(0, 0, 0))
    q = luzes(luz, .014); q.elip((0, .60, 1.90), (.115, .13, .115), osso='abdome'); espinho(K, (0, .50, 1.87), (0, -.7, -.5), .42, .058, 'abdome', curva=(0, .2, -.9), par=False, n=4)
    k = Grupo(c, k=.012, res=.0185, dec=.33, mat='umido'); k.esp('cap', (.18, -.36, .48), (.50, -.62, .46), .075, .068, osso='cabeca'); k.esp('elip', (.56, -.86, .46), (.17, .25, .12), osso='cabeca', cor='#4a332a'); k.esp('cap', (.65, -1.02, .46), (.60, -1.40, .46), .072, .010, osso='cabeca', cor='#1f1715'); k.esp('cap', (.48, -1.02, .46), (.54, -1.36, .46), .058, .010, osso='cabeca', cor='#1f1715'); [espinho(K, (.60, -.98 + .16 * i, .56), (.5, .2, 1), .14, .034, 'cabeca', n=2) for i in range(3)]
    return O, [g, K, q, k, G[3], G[5]], an0
# ---- duas pernas (esqueleto das pessoas)
from gente import OSSOS, OMB, COT, PUL, MAO, QDL, JOE, TOR
def afogado(luz='#3affc8'):
    B.esqueleto_vivo.__globals__['hexa']; G = B.esqueleto_vivo(); b, o, t, f = G; esc = H('#8f8a74', 1.); b.p = [(q[0], q[1], q[2] * np.array([.70, .74, .68]), q[3]) for q in b.p]; r = np.random.default_rng(4)
    a = Grupo('#3f4a4c', k=.008, metal=.7, res=.0135, dec=.32); a.elip((0, .01, 1.755), (.142, .160, .130), osso='cabeca'); a.elip((0, .0, 1.70), (.122, .138, .14), osso='cabeca', corta=True); a.caixa((0, -.14, 1.68), (.2, .1, .052), 0, osso='cabeca', corta=True); a.toro((0, .005, 1.752), .146, .015, osso='cabeca', achata=(1, 1.1), cor='#6a5a34'); a.cap((0, -.155, 1.80), (0, -.158, 1.665), .018, .012, osso='cabeca', cor='#6a5a34')
    for i, (z, w) in enumerate(((1.49, .125), (1.42, .112), (1.36, .096))): a.elip((.25 + i * .02, .0, z), (w, w * 1.05, w * .5), R=rot(0, 32 + i * 6, 0), osso='braco.L', cor='#55625f' if i == 0 else None)
    a.elip((-.24, 0, 1.46), (.085, .09, .045), R=rot(0, -30, 0), osso='braco.R', cor='#5a4a34'); a.esp('cap', COT, PUL, .042, .036, osso='antebraco.L'); a.toro((0, .0, 1.02), .165, .036, osso='quadril', achata=(1, .8), cor='#5a4a34'); a.esp('cap', JOE, (.139, .02, .20), .046, .04, osso='canela.L')
    K = Grupo('#8f8a74', k=.004, res=.013, dec=.38, mat='osso'); espinho(K, (.115, .02, 1.80), (.9, .1, .5), .30, .040, 'cabeca', curva=(-.5, -.2, 1.0), n=4); [espinho(K, (.27 + .03 * i, .02 - .06 * i, 1.55 - .02 * i), (.5, .1 * i, 1), .17, .034, 'braco.L', par=False, n=2) for i in range(3)]
    o = luzes(luz, .008); o.esp('elip', (.045, -.098, 1.705), .024, osso='cabeca'); o.elip((0, .0, 1.33), (.055, .05, .075), osso='peito'); [o.elip((r.normal(0, .05), r.normal(0, .03), 1.32 + r.normal(0, .06)), r.uniform(.012, .024), osso='peito') for i in range(6)]
    c = Grupo('#1f3a3a', k=.014, res=.0155, dec=.33, mat='pano')
    for i in range(18): q = i * T2 / 18; x, y = S(q), -C(q); L = r.uniform(.34, .72); c.cap((x * .145, .01 + y * .11, 1.0), (x * .23, .01 + y * .19, 1.0 - L), .042, .010, osso='saia.F' if y < -.35 else 'saia.T' if y > .35 else ('coxa.L' if x > 0 else 'coxa.R'), cor=H('#1f3a3a', r.uniform(.6, 1.5)))
    for i in range(9): x = (i - 4) * .055; m = 1.46 - abs(x) * .1; c.cap((x, .125, m), (x * 1.25, .19, 1.05), .042, .040, osso='capa1', cor=H('#1f3a3a', r.uniform(.7, 1.3))); c.cap((x * 1.25, .19, 1.05), (x * 1.6, .27, r.uniform(.30, .62)), .040, .008, osso='capa2', cor=H('#1f3a3a', r.uniform(.7, 1.3)))
    for i in range(12): q = i * T2 / 12; c.cap((S(q) * .09, C(q) * .08, 1.50), (S(q) * .19, C(q) * .15, 1.42 + r.normal(0, .02)), .04, .022, osso='peito', cor=H('#1f3a3a', r.uniform(.7, 1.3)))
    p = Grupo('#4a6a34', k=.006, res=.0125, dec=.36, mat='umido')   # algas
    for i in range(16): q = r.uniform(0, T2); z = r.choice([1.50, 1.02, 1.45]); w = .15 if z < 1.2 else .19; p.cap((S(q) * w, C(q) * w * .8, z), (S(q) * w * 1.15 + r.normal(0, .03), C(q) * w * .95, z - r.uniform(.12, .30)), .015, .005, osso='quadril' if z < 1.2 else 'peito', cor=H('#4a6a34', r.uniform(.5, 1.3)))
    b.mat = 'osso'; return [b, a, K, o, c, p]
def ente(cor='#33271f', folha='#4a5a24', luz='#9aff3a', coroa=False):
    r = np.random.default_rng(9); g = Grupo(cor, k=.022, res=.018, dec=.32, mat='casca'); g.veia = (luz, .20, .45); c2, c3 = H(cor, 1.4), H(cor, .65)
    for i in range(11): a = i * T2 / 11; x, y = S(a), C(a); cc = c2 if i % 3 == 0 else c3 if i % 3 == 1 else None; aberto = y < -.55; g.cap((x * .11, y * .10, .92), (x * .20, y * .155, 1.25), .058, .060 if not aberto else .035, osso='coluna', cor=cc); g.cap((x * .20, y * .155, 1.25), (x * .20, y * .14, 1.52), .072 if not aberto else .032, .065, osso='peito', cor=cc)
    g.elip((0, .05, 1.50), (.24, .17, .15), osso='peito'); g.elip((0, -.04, 1.64), (.125, .13, .16), osso='cabeca'); g.cap((0, -.12, 1.60), (0, -.17, 1.44), .07, .02, osso='cabeca', cor=c3); g.elip((0, 0, .93), (.19, .155, .13), osso='quadril')
    for a, b, o, r1, r2 in ((OMB, COT, 'braco.L', .115, .080), (COT, PUL, 'antebraco.L', .090, .135), (QDL, JOE, 'coxa.L', .115, .095), (JOE, TOR, 'canela.L', .100, .125)):
        for j in range(4): v = r.normal(0, .035, 3); g.esp('cap', tuple(np.array(a) + v), tuple(np.array(b) - v), r1 * .72, r2 * .70, osso=o, cor=(None, c2, c3, None)[j])
    for i in range(4): y = -.15 + .06 * i; g.esp('cap', PUL, (.54, y, .80), .062, .042, osso='mao.L', cor=c3); g.esp('cap', (.54, y, .80), (.50, y * 1.25 - .05, .60), .040, .005, osso='mao.L')
    for i in range(6): a = -1.7 + i * .68; g.esp('cap', (.14, .02, .12), (.14 + S(a) * .23, -.02 - C(a) * .27, .015), .072, .012, osso='pe.L', cor=c3)
    K = Grupo('#1f1814', k=.006, res=.0155, dec=.36, mat='casca')
    for p, v, L, w in (((.07, .0, 1.76), (.7, .15, .8), .42, .046), ((.16, .03, 1.95), (.9, -.4, .5), .22, .030), ((.19, .04, 2.0), (.1, .3, 1), .24, .028), ((.25, .0, 2.03), (.8, .2, .5), .16, .022)): espinho(K, p, v, L, w, 'cabeca', curva=(-.2, 0, .5), n=4)
    for i in range(5): espinho(K, (.24 + .03 * i, .07 - .05 * i, 1.55 - .02 * i), (.6, .3 - .2 * i, 1), .26 - .03 * i, .046, 'braco.L', n=3)
    for i in range(3): espinho(K, (.43 + .02 * i, .04, 1.12 - .07 * i), (.9, .5, .3), .17, .034, 'antebraco.L', n=2)
    for i in range(5): espinho(K, (r.uniform(-.12, .12), .19, 1.25 + .08 * i), (r.normal(0, .3), 1, .7), .22, .042, 'peito', par=False, n=2)
    g.esp('elip', (.052, -.155, 1.675), (.040, .045, .022), R=rot(0, -18, 0), osso='cabeca', corta=True)
    o = luzes(luz, .010); o.esp('elip', (.052, -.128, 1.673), (.026, .018, .014), osso='cabeca'); o.elip((0, -.045, 1.33), (.085, .06, .12), osso='peito')
    f = Grupo(folha, k=.01, res=.020, dec=.4)
    for i in range(44): a = r.uniform(0, T2); z = r.uniform(1.44, 1.62); p = np.array([S(a) * .27, C(a) * .19 + .05, z]); f.elip(tuple(p), (.085, .06, .030), R=rot(*r.uniform(-50, 50, 3)), osso='peito', cor=H(folha, r.uniform(.45, 1.35))) if C(a) > -.6 else None
    for i in range(14): a = r.uniform(0, T2); q = np.array([S(a) * .24, C(a) * .17 + .04, 1.48]); f.cap(tuple(q), tuple(q + (0, .01, -r.uniform(.15, .42))), .022, .006, osso='peito', cor=H(folha, r.uniform(.4, .9)))
    G = [g, K, o, f]
    if coroa:
        k = Grupo('#8a6a2a', k=.005, metal=.85, res=.0125, dec=.4); k.toro((0, -.02, 1.785), .145, .022, osso='cabeca')
        for i in range(11): a = i * T2 / 11; k.cap((S(a) * .145, -.02 + C(a) * .145, 1.785), (S(a) * .20, -.02 + C(a) * .20, 2.0 + .09 * (i % 2)), .024, .004, osso='cabeca')
        h = luzes('#ff3a7a', .0105); [h.elip((S(i * T2 / 6) * .168, -.02 + C(i * T2 / 6) * .168, 1.79), .022, osso='cabeca') for i in range(6)]
        s = Grupo('#5a1f3a', k=.012, res=.0185, dec=.34, mat='pano')   # saia de pétalas
        for j, (z1, w, L) in enumerate(((.22, .36, .8), (.45, .32, .55), (.68, .27, .3))):
            for i in range(12): a = (i + .5 * j) * T2 / 12; x, y = S(a), -C(a); oss = 'saia.F' if y < -.35 else 'saia.T' if y > .35 else ('coxa.L' if x > 0 else 'coxa.R'); s.cap((x * .15, y * .12, 1.0), (x * w * .8, y * w * .72, (1.0 + z1) / 2), .055, .085, osso=oss, cor=H('#2c1424', r.uniform(.6, 1.3))); s.cap((x * w * .8, y * w * .72, (1. + z1) / 2), (x * w * 1.1, y * w, z1), .085, .016, osso=oss, cor=H('#4a1a32', r.uniform(.7, 1.3)))
        for i in range(9): a = -2.2 + i * .55; s.cap((S(a) * .14, C(a) * .10 + .05, 1.52), (S(a) * .32, C(a) * .24 + .08, 1.80 - .06 * abs(a)), .06, .012, osso='peito', cor=H('#4a1a32', r.uniform(.7, 1.3)))
        G += [k, h, s]
    return G
BIPEDES = dict(esqueleto=afogado, ente=ente, rainha_raiz=lambda: ente('#3a2622', '#5a1f3a', '#ff4a8a', True))
def fazer(n, sai, ft):
    limpar()
    if n in QUADS:
        PADRAO[0] = 'umido' if n == 'sapo' else 'couro' if n in ('jacare', 'tatu') else 'pelo'; m, G = QUADS[n](); arm = esqueleto('Esqueleto', quad_ossos(m)); an = lambda ar: anima_quad(ar, m, 1.35 if n in ('urso_neve', 'touro') else 1.); esc = 1.4 if m['alt'] > .9 else 1.
    elif n in ('aranha', 'escorpiao'): PADRAO[0] = 'couro'; O, G, an = (aranha if n == 'aranha' else escorpiao)(); arm = esqueleto('Esqueleto', O); esc = 1.
    else:
        from anima_gente import bonecos; PADRAO[0] = 'casca' if n != 'esqueleto' else 'osso'; arm = esqueleto('Esqueleto', OSSOS); G = BIPEDES[n](); an = bonecos; esc = 1.
    for g in G: g.dec *= .56
    d = pintar(esculpir('corpo', G), G, 1024, escala=esc); d['nome'] = 'corpo'; o = vira_objeto(d, raios=20, liso=None); vestir(o, arm)
    if ft: z = d['V'][:, 2].max(); foto(f'{ft}/f_{n}.png', (0, 0, z * .48), max(z, 1.3) * 3.4, 38, 18, 460, 460, 20, lente=70)
    an(arm); exportar(f'{sai}/{n}.glb', [arm, o]); print(n, len(d['F']), flush=True)
if __name__ == '__main__': fazer(sys.argv[3], sys.argv[1], sys.argv[2]); os._exit(0)
