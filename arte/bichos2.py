"""Bichos da 2.0: feras novas dos biomas e montarias com sela. uso: bichos2.py <modelos> <fotos> nome"""
import bichos as B; from bichos import *
def H(c, f): return hexa(c) * f
def tatu(sel=False):
    c = '#8a7257'; m = dict(alt=.62, comp=.95, larg=.20, corpo=(.34, .42, .34), perna=(.10, .075, .06), cabeca=(-.88, .58), cauda=.55, cor=c, barriga='#c9ab84', costas='#6e5a44', k=.05, res=.022); g = quad_corpo(m); G = pata(g, m, .085, H(c, .8), '#e0d6c2')
    K = Grupo('#7d6c58', k=.008, res=.017, dec=.33)
    for i in range(9): t = (i - 4) / 4.6; y = t * .58 + .02; r = .40 * math.sqrt(1 - .55 * t * t); K.elip((0, y, .66 + .05 * (1 - t * t)), (r, .055, r * .93), osso='peito' if y < .22 else 'quadril', cor=H('#7d6c58', 1.15 if i % 2 else .85))
    K.caixa((0, 0, .30), (.6, 1., .16), 0, osso='peito', corta=True)
    g.cap((0, -.50, .62), (0, -.80, .60), .17, .13, osso='pescoco'); g.elip((0, -.86, .60), (.12, .15, .11), osso='cabeca'); g.cap((0, -.92, .57), (0, -1.16, .48), .08, .045, osso='cabeca'); K.elip((0, -.84, .68), (.115, .15, .06), osso='cabeca'); g.esp('cap', (.08, -.76, .70), (.12, -.72, .86), .05, .02, osso='cabeca')
    for i in range(6): t = i / 5; K.elip((0, .56 + .5 * t, .60 - .26 * t), (.11 - .08 * t, .06, .11 - .08 * t), osso='cauda1' if t < .5 else 'cauda2')
    r = [g, K, olhos((.095, -.95, .62), (.018, .022, .018), '#1a1210', 0)] + G; return m, r + (sela(.86, .02, .95, '#3b4a34', .22) if sel else [])
def jacare(sel=False):
    c = '#5c6b3c'; m = dict(alt=.40, comp=1.25, larg=.27, corpo=(.27, .42, .21), perna=(.085, .065, .05), cabeca=(-1.05, .44), cauda=1.15, cor=c, barriga='#c9c48a', costas='#3f4b2a', k=.05, res=.021); g = quad_corpo(m); G = pata(g, m, .07, H(c, .8), '#e0d6c2')
    g.cap((0, -.60, .42), (0, -.95, .44), .22, .17, osso='pescoco'); g.elip((0, -1.02, .46), (.18, .17, .12), osso='cabeca'); g.cap((0, -1.12, .45), (0, -1.62, .40), .125, .085, osso='cabeca'); g.cap((0, -1.10, .36), (0, -1.58, .33), .10, .07, osso='cabeca', cor='#c9c48a'); g.esp('elip', (.10, -1.06, .57), (.05, .06, .045), osso='cabeca'); g.elip((0, -1.66, .45), (.05, .04, .03), osso='cabeca', cor=H(c, .7))
    g.cap((0, .60, .40), (0, 1.15, .32), .21, .13, osso='cauda1'); g.cap((0, 1.15, .32), (0, 1.85, .22), .13, .025, osso='cauda2')
    K = Grupo('#333d22', k=.004, res=.015, dec=.35)
    for i in range(17): t = i / 16; y = -.62 + 2.35 * t; z = .60 - max(0, y - .55) * .27; w = .13 * (1 - .8 * max(0, y - .5) / 1.3); o = 'peito' if y < .3 else 'quadril' if y < .62 else 'cauda1' if y < 1.15 else 'cauda2'; [K.cap((x, y, z - .03), (x, y + .05, z + .075 - .03 * t), .035, .005, osso=o) for x in (-w, w)]
    d = Grupo('#efe8d6', k=0, res=.009, dec=.45); [d.esp('cap', (.10 - .003 * i, -1.16 - .055 * i, .385), (.105 - .003 * i, -1.17 - .055 * i, .325), .013, .003, osso='cabeca') for i in range(8)]
    return m, [g, K, d, olhos((.135, -1.095, .59), (.02, .026, .022), '#ffd23a', .7)] + G + (sela(.50, .02, 1.05, '#8e2f2a', .20) if sel else [])
def cobra(c='#6b6a34', c2='#d8c878', cr='#3a3520', fogo=False):
    m = dict(alt=.55, comp=1.5, larg=.2, corpo=(.2, .3, .2), perna=(.1, .1, .1), cabeca=(-1.25, 1.35), cauda=1.4, cor=c); g = Grupo(c, k=.03, res=.024, dec=.32, brilho=.18 if fogo else 0)
    P = [(0, 2.35, .06), (.26, 2.0, .12), (.10, 1.6, .17), (-.36, 1.25, .21), (-.30, .8, .24), (.28, .45, .26), (.36, 0, .27), (-.18, -.35, .30), (-.28, -.75, .42), (-.05, -.95, .78), (0, -1.05, 1.14), (0, -1.22, 1.36)]; R = [.02, .08, .12, .16, .19, .215, .22, .215, .20, .18, .155, .13]; O = ['cauda2', 'cauda2', 'cauda2', 'cauda1', 'quadril', 'quadril', 'peito', 'peito', 'peito', 'pescoco', 'pescoco', 'cabeca']
    for i in range(11):
        a, b = np.array(P[i]), np.array(P[i + 1]); g.cap(tuple(a), tuple(b), R[i], R[i + 1], osso=O[i + 1]); q = (a + b) / 2; g.elip(tuple(q + (0, 0, R[i] * .62)), (R[i] * .62, R[i] * .95, R[i] * .5), osso=O[i + 1], cor=cr)
        if i > 7: g.cap(tuple(a + (0, -R[i] * .5, 0)), tuple(b + (0, -R[i + 1] * .5, 0)), R[i] * .7, R[i + 1] * .7, osso=O[i + 1], cor=c2)
    g.elip((0, -1.30, 1.40), (.17, .20, .12), osso='cabeca'); g.cap((0, -1.38, 1.38), (0, -1.60, 1.32), .13, .085, osso='cabeca'); g.cap((0, -1.36, 1.29), (0, -1.56, 1.23), .10, .065, osso='cabeca', cor=c2)
    d = Grupo('#efe8d6', k=0, res=.009, dec=.45); d.esp('cap', (.05, -1.58, 1.27), (.052, -1.59, 1.15), .015, .003, osso='cabeca'); X = [g, d, olhos((.115, -1.44, 1.43), (.026, .035, .026), '#ff3a1a' if not fogo else '#ffffff', .9 if not fogo else 1.)]
    if fogo:
        f = Grupo('#ff9a2a', k=.01, res=.022, dec=.35, brilho=1.); r = np.random.default_rng(3)
        for i in range(1, 11):
            for k in range(3): a = np.array(P[i]) + r.normal(0, .06, 3); f.cap(tuple(a + (0, 0, R[i] * .7)), tuple(a + (r.normal(0, .05), .10, R[i] * .7 + r.uniform(.18, .38))), .06, .006, osso=O[i], cor=['#ff6a1a', '#ffb02a', '#ffe07a'][k])
        X.append(f)
    return m, X
def touro(cor='#4a2f24', sel=False, metal=False):
    m = dict(alt=1.05, comp=1.15, larg=.22, corpo=(.37, .44, .42), perna=(.13, .072, .055), cabeca=(-1.02, 1.16), cauda=.5, cor=cor, barriga=H(cor, 1.2), costas=H(cor, .7), cern=.16, k=.065, res=.026); g = quad_corpo(m)
    for y, o in ((-.575, 'fi.L'), (.61, 'ti.L')): g.esp('caixa', (.22, y - .012, .05), (.055, .065, .05), .015, osso=o, cor='#1d1512')
    g.cap((0, -.50, 1.30), (0, -.90, 1.22), .32, .20, osso='pescoco'); g.elip((0, -.42, 1.50), (.22, .26, .17), osso='peito', cor=H(cor, .75)); g.elip((0, -1.0, 1.20), (.165, .18, .16), osso='cabeca'); g.cap((0, -1.06, 1.14), (0, -1.28, 1.02), .125, .10, osso='cabeca'); g.elip((0, -1.34, 1.0), (.105, .05, .08), osso='cabeca', cor='#8a6a5a')
    f = Grupo(cor, k=.01, res=.015, dec=.35); f.esp('elip', (.22, -.92, 1.22), (.10, .035, .05), osso='cabeca'); f.cap((0, 1.05, .62), (0, 1.07, .42), .06, .02, osso='cauda2', cor='#1d1512'); r = np.random.default_rng(1); pelos(f, [(x, -1.0 + .05 * k, 1.36) for x in (-.08, 0, .08) for k in range(3)], .12, .04, (0, -.6, -.2), 'cabeca', hexa_s(H(cor, .6)), r)
    h = Grupo('#e0d0b0', k=.008, res=.014, dec=.4); P = [(.12, -.94, 1.32), (.34, -.92, 1.36), (.50, -1.0, 1.50), (.52, -1.10, 1.68)]; [h.esp('cap', a, b, q, q * .72, osso='cabeca') for a, b, q in zip(P, P[1:], (.055, .042, .028))]
    a = Grupo('#cfa044', k=.004, res=.0125, dec=.4, metal=.85, nivel=0. if metal else 1.); a.toro((0, -1.38, .955), .055, .012, R=rot(90), osso='cabeca')
    if metal: [a.elip(p, s, osso=o) for p, s, o in (((0, -.52, 1.34), (.36, .24, .34), 'peito'), ((0, -1.02, 1.30), (.15, .15, .09), 'cabeca'), ((0, .50, 1.18), (.35, .30, .30), 'quadril'))]; a.caixa((0, 0, .92), (.6, 1.2, .16), 0, osso='peito', corta=True)
    return m, [g, f, h, a, olhos((.135, -1.10, 1.225), (.02, .028, .024), '#ff5a2a' if metal or not sel else '#1a1210', .8 if not sel else 0)] + (sela(1.20, .12, 1.12, '#8e2f2a', .27) if sel else [])
def ema(cor='#6f675c', sel=False, ouro=False):
    m = dict(alt=1.05, comp=.5, larg=.13, corpo=(.24, .3, .24), perna=(.1, .05, .035), cabeca=(-.55, 1.98), cauda=.25, cor=cor, res=.022); g = Grupo(cor, k=.04, res=.022, dec=.32); r = np.random.default_rng(5); pl = '#d9a441' if ouro else '#4e4740'
    g.elip((0, .06, 1.10), (.27, .44, .27), osso='peito'); g.cap((0, -.28, 1.18), (0, -.42, 1.60), .11, .055, osso='pescoco', cor='#b8aa94'); g.cap((0, -.42, 1.60), (0, -.46, 1.92), .055, .05, osso='pescoco', cor='#b8aa94'); g.elip((0, -.50, 1.98), (.07, .09, .07), osso='cabeca', cor='#8a7c68'); g.cap((0, -.56, 1.97), (0, -.74, 1.93), .042, .012, osso='cabeca', cor='#c89a4a')
    p = Grupo(pl, k=.008, res=.017, dec=.35)
    for i in range(46): a = r.uniform(-1.7, 1.7); y = r.uniform(-.2, .42); q = np.array([S(a) * .25, y, 1.12 + C(a) * .24]); p.cap(tuple(q), tuple(q + (S(a) * .06, .24, -.05)), .05, .012, osso='peito' if y < .2 else 'quadril', cor=H(pl, r.uniform(.75, 1.35)))
    for i in range(7): x = (i - 3) * .05; p.cap((x, .42, 1.14), (x * 1.8, .74, 1.02 + .05 * (i % 2)), .05, .014, osso='cauda1', cor=H(pl, r.uniform(.8, 1.3)))
    p.esp('cap', (.25, -.10, 1.16), (.33, .28, 1.00), .09, .03, osso='fe.L')
    Lt = m['comp'] / 2; e = Grupo('#a08c6a', k=.012, res=.014, dec=.35); e.esp('cap', (.13, Lt - .04, 1.0), (.13, Lt - .08, .54), .095, .05, osso='te.L', cor=cor); e.esp('cap', (.13, Lt - .08, .54), (.13, Lt + .02, .06), .04, .03, osso='ti.L'); [e.esp('cap', (.13, Lt + .02, .05), (.13 + dx, Lt - .20 + abs(dx), .02), .032, .012, osso='ti.L') for dx in (-.08, 0, .08)]
    return m, [g, p, e, olhos((.055, -.55, 2.0), (.014, .018, .016), '#e8902a', .3)] + (sela(1.20, .08, .95, '#34507f', .19) if sel else [])
def vespa():
    c = '#d9a020'; m = dict(alt=1.15, comp=.6, larg=.12, corpo=(.2, .3, .2), perna=(.03, .02, .015), cabeca=(-.5, 1.2), cauda=.7, cor=c, res=.02); g = Grupo('#2b2320', k=.03, res=.019, dec=.32)
    g.elip((0, -.12, 1.18), (.20, .24, .19), osso='peito', cor='#4a3526'); g.elip((0, -.44, 1.18), (.15, .13, .14), osso='cabeca')
    for i in range(6): t = i / 5; y = .18 + .62 * t; rr = [.10, .19, .235, .215, .15, .07][i]; g.elip((0, y, 1.12 - .22 * t), (rr, .10, rr), osso='quadril' if i < 2 else 'cauda1' if i < 4 else 'cauda2', cor=c if i % 2 else '#1f1a18')
    d = Grupo('#1c1715', k=0, res=.01, dec=.4); d.cap((0, .82, .88), (0, 1.02, .74), .035, .004, osso='cauda2'); d.esp('cap', (.05, -.53, 1.27), (.16, -.72, 1.42), .014, .008, osso='cabeca'); d.esp('cap', (.05, -.54, 1.09), (.02, -.60, 1.0), .025, .008, osso='cabeca', cor='#a05a20')
    for y, o in ((-.22, 'fe.L'), (-.06, 'fe.L'), (.10, 'te.L')): d.esp('cap', (.12, y, 1.05), (.28, y + .04, .92), .022, .017, osso=o); d.esp('cap', (.28, y + .04, .92), (.22, y + .14, .66), .017, .006, osso=o.replace('e.', 'i.'))
    a = Grupo('#cfe6ee', k=.004, res=.015, dec=.4, brilho=.35); a.esp('elip', (.48, .02, 1.42), (.44, .15, .016), R=rot(0, -18, 14), osso='peito'); a.esp('elip', (.34, .22, 1.38), (.30, .11, .014), R=rot(0, -14, 34), osso='peito')
    return m, [g, d, a, olhos((.10, -.50, 1.22), (.05, .06, .07), '#c03018', .5, .01)]
def escorpiao(sel=False):
    c = '#7a3f24'; O, G, an0 = B.aranha(c, '#a05a30'); cor = {1: '#a05a30', 2: '#5a2c1a'}
    g = Grupo(c, k=.025, res=.02, dec=.32); g.elip((0, -.05, .48), (.24, .34, .15), osso='corpo'); g.elip((0, -.30, .46), (.17, .14, .12), osso='cabeca'); g.elip((0, .32, .50), (.21, .24, .15), osso='abdome', cor='#5a2c1a')
    P = [(0, .52, .52), (0, .78, .66), (0, .98, .92), (0, 1.02, 1.24), (0, .86, 1.50), (0, .60, 1.60)]
    for i, (a, b) in enumerate(zip(P, P[1:])): g.cap(a, b, .10 - .008 * i, .082 - .008 * i, osso='abdome', cor=cor[1 + i % 2])
    q = Grupo('#1d1620', k=.006, res=.012, dec=.4); q.elip((0, .54, 1.58), (.085, .10, .085), osso='abdome', cor='#c03a1a'); q.cap((0, .46, 1.56), (0, .30, 1.36), .045, .004, osso='abdome')
    k = Grupo(c, k=.012, res=.0175, dec=.33); k.esp('cap', (.16, -.32, .46), (.40, -.60, .42), .055, .05, osso='cabeca'); k.esp('elip', (.44, -.78, .42), (.12, .19, .09), osso='cabeca', cor='#a05a30'); k.esp('cap', (.50, -.90, .42), (.46, -1.14, .42), .05, .010, osso='cabeca', cor='#5a2c1a'); k.esp('cap', (.38, -.90, .42), (.42, -1.12, .42), .04, .010, osso='cabeca', cor='#5a2c1a')
    return O, [g, q, k, G[3], G[5]], an0
SE = dict(lobo_sela=lambda: (lambda r: (r[0], r[1] + sela(.76, .02, .92, '#34507f', .165)))(lobo('#50545e', '#a8a49a')), javali_sela=lambda: (lambda r: (r[0], r[1] + sela(.70, .02, .98, '#8e2f2a', .21)))(javali()), urso_sela=lambda: (lambda r: (r[0], r[1] + sela(1.10, .02, 1.15, '#34507f', .28)))(urso()),
          cervo_sela=lambda: (lambda r: (r[0], r[1] + sela(1.02, .02, .88, '#3b4a34', .165)))(cervo()), sapo_sela=lambda: (lambda r: (r[0], r[1] + sela(.60, .08, 1.05, '#8e2f2a', .24)))(sapo()))
B.QUADS.update(tatu=tatu, tatu_sela=lambda: tatu(True), jacare=jacare, jacare_sela=lambda: jacare(True), sucuri=lambda: cobra(), boitata=lambda: cobra('#d8481a', '#ffd06a', '#ff7a1a', True), touro=lambda: touro(), touro_bronze=lambda: touro('#6a4a30', metal=True), touro_sela=lambda: touro('#3a3634', True), ema_brava=lambda: ema(), ema_sela=lambda: ema(sel=True), vespa=vespa, **SE)
if __name__ == '__main__':
    n = sys.argv[3]
    if n == 'escorpiao':
        limpar(); PADRAO[0] = 'couro'; O, G, an = escorpiao(); arm = esqueleto('Esqueleto', O); d = pintar(esculpir('corpo', G), G, 1024); o = vira_objeto(d, raios=20, liso=None); vestir(o, arm)
        if sys.argv[2]: foto(f'{sys.argv[2]}/b_{n}.png', (0, 0, .8), 5., 38, 18, 460, 460, 20, lente=70)
        an(arm); exportar(f'{sys.argv[1]}/{n}.glb', [arm, o]); print(n, len(d['F']), flush=True)
    else: B.fazer((n, sys.argv[1], sys.argv[2]))
    os._exit(0)
