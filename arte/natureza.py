"""Árvores, pedras, minérios, plantas e enfeites do mundo."""
from oficina import *
S, C, T2 = math.sin, math.cos, math.tau
def copa(d, c, r, cor, n=60, tam=.34, cor2=None, ach=.8, dentro=True, br=0.):
    """Volume de folhas: miolo escuro + folhas em losango com normal de esfera (luz macia)."""
    c = np.array(c, float); r = np.array(r if hasattr(r, '__len__') else (r, r, r * ach), float); rg = d.rng
    if dentro: P0 = len(d.V); d.pedra(c, r * .80, hexa(cor) * .55, achata=1, irr=.06, det=2)
    for i in range(n):
        z = 1 - 1.75 * (i + .5) / n; a = i * 2.39996 + rg.uniform(-.3, .3); q = math.sqrt(max(0, 1 - z * z)); s = np.array([C(a) * q, S(a) * q, z]); p = c + s * r * rg.uniform(.80, 1.02)
        t = np.cross(s, (0, 0, 1)) + 1e-3; t /= np.linalg.norm(t); b = np.cross(s, t); an = rg.uniform(0, T2); u = t * C(an) + b * S(an); v = np.cross(s, u); L = tam * rg.uniform(.75, 1.25); inc = s * L * .28
        cc = hexa(cor) if cor2 is None or rg.random() < .6 else hexa(cor2); cc = cc * (.72 + .5 * (z + 1) / 2) * rg.uniform(.86, 1.14)
        V = [p - u * L * .55 - inc, p + v * L * .34, p + u * L * .55 - inc, p - v * L * .34, p + s * L * .05]; no = s * .75 + np.array([0, 0, .35]); no /= np.linalg.norm(no)
        d._por(V, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)] if np.dot(np.cross(V[1] - V[0], V[4] - V[0]), s) > 0 else [(1, 0, 4), (2, 1, 4), (3, 2, 4), (0, 3, 4)], cc, var=0, nor=np.tile(no, (5, 1)), brilho=br)
def tronco(d, P, r0, r1, cor, n=8, raiz=True, ruido=.06):
    P = [np.array(p, float) for p in P]; m = len(P) - 1
    for i in range(m): a, b = r0 + (r1 - r0) * i / m, r0 + (r1 - r0) * (i + 1) / m; d.cil(P[i] - (P[i + 1] - P[i]) * .04, P[i + 1], a, b, cor, n=n, tampa=False, ruido=ruido, var=.04)
    if raiz:
        for i in range(5): a = i * T2 / 5 + .4; d.cil((C(a) * r0 * .5, S(a) * r0 * .5, r0 * 1.3), (C(a) * r0 * 2.1, S(a) * r0 * 2.1, -.05), r0 * .5, r0 * .16, cor, n=5, tampa=False)
def frondosa(d, h, cor, cor2, casca, r=1.25, n=52, br=0.):
    tronco(d, [(0, 0, -.1), (.06, .03, h * .28), (-.04, .05, h * .55)], .21, .13, casca)
    B = [((.0, 0, h * .82), r), ((r * .75, .15, h * .66), r * .72), ((-r * .72, -.2, h * .69), r * .70), ((.1, -r * .72, h * .64), r * .68), ((-.1, r * .74, h * .67), r * .70)]
    for p, q in B[1:]: d.cil((0, 0, h * .42), tuple(np.array(p) * (.75, .75, .95)), .09, .04, casca, n=6, tampa=False)
    for i, (p, q) in enumerate(B): copa(d, p, q, cor, n if i == 0 else int(n * .62), .46 * r / 1.25, cor2, br=br)
def conifera(d, h, cor, casca, neve=False, r=1.25, camadas=6):
    tronco(d, [(0, 0, -.1), (.02, 0, h * .5), (0, 0, h * .92)], .19, .05, casca)
    for i in range(camadas):
        t = i / (camadas - 1); z = h * (.24 + .66 * t); R = r * (1 - t) ** .85 + .2; n = int(11 - 5 * t); des = d.rng.uniform(0, 1)
        for j in range(n):
            a = (j + des) * T2 / n; L = R * d.rng.uniform(.88, 1.1); u = np.array([C(a), S(a), 0]); v = np.array([-S(a), C(a), 0]); w = L * .40; H = h * .17; q = d.rng.uniform(.82, 1.16)
            V = [u * .04 + (0, 0, z + H), u * L * .55 + v * w * .75 + (0, 0, z + H * .22), u * L + (0, 0, z - H * .42), u * L * .55 - v * w * .75 + (0, 0, z + H * .22), u * L * .52 + (0, 0, z + H * .52)]; no = u * .7 + np.array([0, 0, .7])
            c = hexa('#eef4fa') if neve and j % 5 != 0 else hexa(cor) * q * (.75 + .4 * t); d._por(V, [(1, 0, 4)[::-1], (2, 1, 4)[::-1], (3, 2, 4)[::-1], (0, 3, 4)[::-1]] if False else [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)][::1], c, var=0, nor=np.tile(no, (5, 1)))
            d._por([p - np.array([0, 0, .05]) for p in V], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], hexa(cor) * .45, var=0)
def araucaria(d, h=5.6, cor='#3f6b45'):
    tronco(d, [(0, 0, -.1), (.03, 0, h * .5), (0, 0, h * .9)], .22, .11, '#6b5242')
    for k, (z, R, n) in enumerate(((.74, 1.5, 9), (.83, 1.75, 10), (.92, 1.25, 8))):
        for j in range(n): a = (j + .5 * k) * T2 / n; L = R * d.rng.uniform(.9, 1.1); e = np.array([C(a) * L, S(a) * L, h * z + L * .28]); d.cil((0, 0, h * z - .1), tuple(e), .05, .025, '#6b5242', n=5, tampa=False); copa(d, e, (.42, .42, .26), cor, 14, .32, '#5a8a4e')
def buriti(d, h=5.2):
    tronco(d, [(0, 0, -.1), (.15, 0, h * .45), (.05, .05, h * .86)], .17, .12, '#8a7458')
    for i in range(15):
        a = i * 2.4; el = .75 - .085 * i; L = d.rng.uniform(1.35, 1.75); u = np.array([C(a), S(a), 0]); v = np.array([-S(a), C(a), 0]); b = np.array([.05, .05, h * .86]); P = [b + u * L * t + np.array([0, 0, el * L * t - .75 * L * t * t]) for t in np.linspace(0, 1, 7)]
        for k in range(6):
            w0, w1 = [.05, .20, .30, .32, .26, .15, .02][k:k + 2]; c = hexa('#5f9a48') * d.rng.uniform(.75, 1.2) * (.8 + .06 * k)
            for s in (1, -1): d._por([P[k], P[k + 1], P[k + 1] + v * s * w1 - (0, 0, w1 * .55), P[k] + v * s * w0 - (0, 0, w0 * .55)], [(0, 1, 2, 3), (3, 2, 1, 0)], c, var=0)
    copa(d, (.05, .05, h * .84), (.24, .24, .2), '#8a5a2a', 10, .2, '#a8703a')
def morta(d, h=3.6, cor='#5c5148', musgo=True):
    tronco(d, [(0, 0, -.1), (.12, .05, h * .3), (-.05, .12, h * .6), (.18, .0, h * .85)], .24, .08, cor, ruido=.1)
    for i in range(6):
        a = i * 1.9; z = h * (.42 + .08 * i); p = np.array([0, .05, z]); q = p + np.array([C(a), S(a), .55]) * (1.05 - .08 * i); t = q + np.array([C(a + .6), S(a + .6), .5]) * .5; d.cil(tuple(p), tuple(q), .07, .04, cor, n=6, tampa=False); d.cil(tuple(q), tuple(t), .04, .012, cor, n=5, tampa=False); d.cil(tuple(q), tuple(q + np.array([C(a - .8), S(a - .8), .2]) * .4), .03, .01, cor, n=5, tampa=False)
        if musgo and i % 2 == 0:
            for k in range(5): x = p + (q - p) * (.35 + .15 * k); L = d.rng.uniform(.3, .7); d._por([x + (-.05, 0, 0), x + (.05, 0, 0), x + (0, .02, -L)], [(0, 1, 2), (2, 1, 0)], '#6f8a4a')
def acacia(d, h=3.8, cor='#a3a344'):
    tronco(d, [(0, 0, -.1), (.2, 0, h * .3), (.05, .1, h * .55)], .18, .12, '#7a5a40')
    for a, L, z in ((.2, 1.3, .92), (2.2, 1.25, .98), (4.2, 1.35, .90), (5.4, .5, 1.05)): e = np.array([C(a) * L, S(a) * L, h * z]); d.cil((.05, .1, h * .5), tuple(e), .09, .04, '#7a5a40', n=6, tampa=False); copa(d, e + (0, 0, .1), (1.05, 1.05, .32), cor, 40, .42, '#c7b651')
def mandacaru(d):
    c = '#4f8052'
    def br(a, b, r):
        d.cil(a, b, r, r * .92, c, n=10); a, b = np.array(a), np.array(b); u = b - a
        for i in range(5): an = i * T2 / 5; o = np.array([C(an), S(an), 0]) * r * .98; d.viga(a + o, b + o * .92, .045, '#6d9d63')
        d.torno([(r * .9, 0), (r * .6, .10), (.01, .14)], c, c=tuple(b), n=10)
    br((0, 0, -.05), (0, 0, 2.3), .22); br((.18, 0, .95), (.60, 0, 1.05), .15); br((.60, 0, .98), (.62, 0, 1.75), .15); br((-.18, .02, 1.25), (-.52, .05, 1.32), .13); br((-.52, .05, 1.28), (-.54, .05, 2.05), .13); d.pedra((0, 0, 2.5), .09, '#e85a7a'); d.pedra((.62, 0, 1.93), .07, '#e85a7a')
def toco(d, casca='#7a5a40'):
    d.cil((0, 0, -.1), (0, 0, .42), .30, .25, casca, n=9, ruido=.06); d.cil((0, 0, .40), (0, 0, .45), .225, .215, '#d9b27c', n=9); d.cil((0, 0, .44), (0, 0, .456), .12, .11, '#b98d58', n=9)
    for i in range(5): a = i * T2 / 5; d.cil((C(a) * .15, S(a) * .15, .22), (C(a) * .55, S(a) * .55, -.05), .11, .03, casca, n=5, tampa=False)
def pedreira(d, cor, cor2, br=0., alto=1.):
    """Afloramento de pedra: blocos facetados."""
    for c, r in (((0, .1, .42), (.62, .55, .72)), ((.55, -.1, .25), (.42, .40, .46)), ((-.52, -.12, .24), (.44, .40, .42)), ((.12, -.52, .16), (.38, .30, .28)), ((-.2, .5, .3), (.4, .35, .5)), ((.75, .4, .1), (.24, .2, .2)), ((-.85, .3, .1), (.2, .22, .18))): d.pedra((c[0], c[1], c[2] * alto), (r[0], r[1], r[2] * alto), cor, achata=1, irr=.09, det=3, var=.06)
    for i in range(6): a = i * 1.05 + .3; p = np.array([C(a) * .55, S(a) * .5, .55 + .25 * (i % 3)]); d.pedra(p, (.16, .14, .16), cor2, achata=1, irr=.1, var=.05, brilho=br)
MIN = {2: ('#8a7a6c', '#e2824a', 0.), 3: ('#7c7672', '#b9563c', 0.), 4: ('#7f858c', '#cfe0dc', .1), 5: ('#5f6478', '#4f7dff', .5), 6: ('#6b5a4c', '#ffd04a', .85), 7: ('#4a3438', '#ff3a3a', .8), 8: ('#8088b0', '#f4f0ff', 1.)}
PED = {1: ('#9a9488', '#b3ac9e', 0), 2: ('#8b958e', '#aebbb0', 0), 3: ('#a08a7c', '#cdb7a5', 0), 4: ('#c9bfae', '#f0e8d8', 0), 5: ('#3c3a48', '#6d6890', .1), 6: ('#a9b8d6', '#e6f2ff', .55), 7: ('#8a3a3a', '#e0705a', .15), 8: ('#d8d4f0', '#9fd8ff', .8)}
def minerio(d, t):
    r, m, b = MIN[t]; pedreira(d, r, r)
    for i in range(9): a = i * 2.4; z = .30 + .11 * i; q = .60 - .04 * i; p = np.array([C(a) * q, S(a) * q + .05, z]); u = np.array([C(a), S(a), .75]); u /= np.linalg.norm(u); (d.cristal(p - u * .08, p + u * (.34 + .05 * (i % 3)), .10, m, brilho=b, metal=.6 if b < .3 else 0) if t >= 4 else d.pedra(p, .14, m, achata=1, irr=.15, metal=.7))
FIB = {1: ('#8a9a4a', '#c9c07a', 0), 2: ('#7a9a3e', '#e8d9a0', 0), 3: ('#5f8a5a', '#f4f0e0', 0), 4: ('#4f8a6a', '#f08ab0', 0), 5: ('#4a7a4a', '#b06aff', .3), 6: ('#5a7a9a', '#dff6ff', .9), 7: ('#7a4a32', '#ff5a2a', .8), 8: ('#8a86c8', '#fff0ff', 1.)}
def fibra(d, t):
    f, fl, b = FIB[t]; r = d.rng
    for i in range(16):
        a = i * 2.4; q = .08 + .025 * i; h = r.uniform(.65, 1.15) * (.8 + t * .06); x, y = C(a) * q, S(a) * q; e = np.array([x * 1.9, y * 1.9, h]); d.cil((x, y, -.05), tuple(e), .018, .010, f, n=4, tampa=False)
        for k in range(2): p = np.array([x, y, 0]) + (e - np.array([x, y, 0])) * (.35 + .3 * k); u = np.array([C(a + k * 2.5), S(a + k * 2.5), .4]) * .24; v = np.array([-S(a + k * 2.5), C(a + k * 2.5), 0]) * .055; d._por([p, p + u * .5 + v, p + u, p + u * .5 - v], [(0, 1, 2, 3), (3, 2, 1, 0)], hexa(f) * r.uniform(.8, 1.25))
        if t in (2, 3): d.pedra(e, .072 if t == 3 else .05, fl, achata=1.1, irr=.08, det=1)
        else:
            for k in range(5): w = a + k * T2 / 5; u = np.array([C(w), S(w), .45]) * .12; v = np.array([-S(w), C(w), 0]) * .045; d._por([e, e + u * .6 + v, e + u, e + u * .6 - v], [(0, 1, 2, 3), (3, 2, 1, 0)], fl, brilho=b)
            d.pedra(e, .028, '#ffe28a', det=1, brilho=b)
def tufo(d, cor='#6f9a3c', n=9, h=.42, larg=.05):
    r = d.rng
    for i in range(n): a = r.uniform(0, T2); q = r.uniform(0, .17); p = np.array([C(a) * q, S(a) * q, -.03]); L = h * r.uniform(.6, 1.15); b = r.uniform(0, T2); v = np.array([C(b), S(b), 0]) * larg * .5; u = np.array([C(a), S(a), 0]) * L * .35; c = hexa(cor) * r.uniform(.85, 1.15); d._por([p - v, p + v, p + u * .4 + v * .7 + (0, 0, L * .6), p + u * .4 - v * .7 + (0, 0, L * .6), p + u + (0, 0, L)], [(0, 1, 2, 3), (3, 2, 4)], c, var=0, nor=np.tile([0, 0, 1.], (5, 1))); d.C[-1] *= np.array([[.62], [.62], [1.], [1.], [1.25]])
def flor(d, cor):
    tufo(d, '#6f9a3c', 5, .3)
    for i in range(4):
        a = i * 1.7; e = np.array([C(a) * .12, S(a) * .12, .30 + .05 * (i % 2)]); d.cil((e[0] * .6, e[1] * .6, 0), tuple(e), .008, .006, '#5a8a35', n=3, tampa=False)
        for k in range(5): w = k * T2 / 5; u = np.array([C(w), S(w), .3]) * .065; v = np.array([-S(w), C(w), 0]) * .028; d._por([e, e + u * .6 + v, e + u, e + u * .6 - v], [(0, 1, 2, 3)], cor)
        d.pedra(e + (0, 0, .01), .018, '#ffd95a', det=0)
def samambaia(d, cor='#4f8a3e'):
    for i in range(9):
        a = i * T2 / 9 + d.rng.uniform(-.2, .2); L = d.rng.uniform(.5, .75); u = np.array([C(a), S(a), 0]); v = np.array([-S(a), C(a), 0]); P = [u * L * t + np.array([0, 0, .42 * S(t * 2.4) * L * 1.4]) for t in (0, .3, .6, .85, 1.)]; w = [.03, .10, .085, .05, .0]; c = hexa(cor) * d.rng.uniform(.8, 1.2)
        for k in range(4): d._por([P[k] - v * w[k], P[k] + v * w[k], P[k + 1] + v * w[k + 1], P[k + 1] - v * w[k + 1]], [(0, 1, 2, 3), (3, 2, 1, 0)], c * (.7 + .15 * k), var=0, nor=np.tile([0, 0, 1.], (4, 1)))
def junco(d):
    for i in range(11): a = i * 2.4; q = .035 * i; h = d.rng.uniform(.9, 1.6); x, y = C(a) * q, S(a) * q; d.cil((x, y, -.1), (x * 1.3, y * 1.3, h), .014, .008, '#7a8a45', n=4, tampa=False); (d.cil((x * 1.3, y * 1.3, h - .26), (x * 1.32, y * 1.32, h - .02), .035, .035, '#6b4226', n=6) if i % 2 else None)
def cogumelos(d, cor='#c8463a', br=0.):
    for x, y, h, r in ((0, 0, .34, .17), (.20, .06, .22, .11), (-.15, .14, .17, .09), (.05, -.19, .13, .07)): d.cil((x, y, -.03), (x, y, h), r * .28, r * .22, '#e9dcc0', n=7); d.torno([(r * .5, -.01), (r, .0), (r * .85, r * .35), (r * .45, r * .62), (.01, r * .7)], cor, c=(x, y, h), n=10, brilho=br); [d.pedra((x + C(k * 2.1) * r * .55, y + S(k * 2.1) * r * .55, h + r * .5), r * .13, '#f6ecd6', det=0) for k in range(3)]
def arbusto(d, cor='#5a8a35', cor2='#7aa844', fruta=None):
    for c, r in (((0, 0, .38), .52), ((.42, .1, .28), .36), ((-.38, -.12, .30), .38), ((.02, -.38, .26), .32)): copa(d, c, r, cor, 26, .26, cor2, ach=.85)
    if fruta: [d.pedra((C(i * 2.4) * .48, S(i * 2.4) * .45, .35 + .05 * (i % 5)), .045, fruta, det=0) for i in range(12)]
def rocha(d, cor, k=0, musgo=None):
    L = [[((0, 0, .32), (.7, .55, .5)), ((.5, .3, .12), (.3, .3, .24)), ((-.55, .2, .1), (.24, .2, .18))], [((0, 0, .8), (.85, .7, 1.1)), ((.7, .2, .4), (.55, .5, .65)), ((-.6, -.25, .3), (.5, .5, .5)), ((.1, -.8, .15), (.35, .3, .28))], [((0, 0, .1), (.22, .18, .16)), ((.3, .1, .06), (.13, .12, .1)), ((-.15, .28, .05), (.1, .12, .08))]][k]
    for c, r in L:
        d.pedra(c, r, cor, achata=1, irr=.1, det=3)
        if musgo and r[0] > .3: d.pedra((c[0], c[1], c[2] + r[2] * .62), (r[0] * .72, r[1] * .72, r[2] * .36), musgo, achata=1, irr=.12, det=2)
def tronco_caido(d): d.cil((-1.1, 0, .26), (1.1, .15, .24), .27, .22, '#6b5240', n=10, ruido=.05); d.cil((-1.13, 0, .26), (-1.09, 0, .26), .2, .2, '#c99f6b', n=10); d.cil((.3, .1, .4), (.55, .35, .85), .08, .04, '#6b5240', n=6); [d.pedra((-.7 + .35 * i, .05, .47), (.24, .15, .06), '#6b8f3f') for i in range(4)]; cogus = [d.torno([(.03, 0), (.09, .02), (.01, .07)], '#d98a4a', c=(-.4 + .3 * i, -.24, .3), n=8) for i in range(3)]
def coluna(d, h=2.6, cor='#b9b0a0', quebrada=True):
    d.caixa((0, 0, .12), (.44, .44, .14), cor, ch=.04); d.cil((0, 0, .24), (0, 0, .36), .38, .33, cor, n=12); n = int(h / .55)
    for i in range(n): d.cil((d.rng.normal(0, .015), 0, .36 + i * .55), (0, 0, .36 + i * .55 + .54), .30, .295, cor, n=12, var=.05)
    if quebrada: d.pedra((.05, 0, .36 + n * .55), (.26, .26, .18), cor, det=3, achata=1); d.pedra((.8, .3, .14), (.25, .2, .18), cor); d.pedra((.7, -.3, .08), (.14, .12, .1), cor)
    else: d.cil((0, 0, .36 + n * .55), (0, 0, .5 + n * .55), .32, .42, cor, n=12); d.caixa((0, 0, .60 + n * .55), (.46, .46, .10), cor, ch=.03)
    d.pedra((-.22, .1, .5 + n * .3), (.16, .2, .1), '#6b8a45')
def arco_ruina(d, cor='#b9b0a0'):
    for x in (-1.5, 1.5):
        for i in range(6): d.caixa((x + d.rng.normal(0, .02), 0, .28 + i * .5), (.42 - .02 * (i % 2), .42, .25), cor, ch=.05, var=.06)
    for i in range(9):
        a = math.pi * (i + .5) / 9
        if i == 6: continue
        d.caixa((C(a) * 1.5, 0, 3.1 + S(a) * 1.25), (.26, .40, .32), cor, R=rot(0, -math.degrees(a) + 90, 0), ch=.05, var=.06)
    for p, r in (((.9, .9, .2), .32), ((-.6, -.9, .15), .24), ((2.2, .4, .15), .25)): d.pedra(p, r, cor)
    for i in range(6): d.pedra((-1.5 + .1 * i, -.38, .6 + .4 * i), (.22, .1, .2), '#6b8a45')
def muro_ruina(d, cor='#b9b0a0'):
    for i in range(4):
        for j in range(6 - (i > 1) * (i - 1) * 2): d.caixa((-1.6 + j * .62 + (i % 2) * .3, d.rng.normal(0, .02), .22 + i * .42), (.30, .28, .205), cor, ch=.04, var=.07)
    d.pedra((1.5, .5, .15), .25, cor); d.pedra((-.4, .45, .9), (.5, .1, .4), '#6b8a45')
def ossada(d):
    c = '#e2d8bd'
    for i in range(6):
        for s in (1, -1): P = [(0, -1.2 + i * .45, .1), (s * .75, -1.2 + i * .45, .5), (s * .72, -1.15 + i * .45, 1.15), (s * .25, -1.1 + i * .45, 1.55 - .05 * i)]; [d.cil(a, b, .085 - .015 * k, .07 - .018 * k, c, n=6, tampa=False) for k, (a, b) in enumerate(zip(P, P[1:]))]
        d.pedra((0, -1.2 + i * .45, .12), (.16, .2, .14), c)
    d.pedra((0, -2.0, .35), (.42, .55, .38), c, det=4, achata=1, irr=.05); d.pedra((0, -2.55, .25), (.26, .35, .22), c, det=3, achata=1); [d.pedra((s * .2, -2.28, .52), (.12, .1, .12), '#2a231c') for s in (1, -1)]; [d.cristal((s * .35, -1.8, .55), (s * .85, -1.7, 1.1), .1, c) for s in (1, -1)]
def cristal_grande(d, cor='#7fd8ff'):
    for i in range(7): a = i * .9; q = .32 * (i > 0); d.cristal((C(a) * q, S(a) * q, -.1), (C(a) * q * 2.4, S(a) * q * 2.4, 2.0 - .2 * i), .26 - .02 * i, cor, brilho=.45)
    d.pedra((0, 0, .02), (.75, .7, .2), '#7f858c')
def ninho(d):
    for i in range(4): d.pedra((C(i * 1.6) * .35, S(i * 1.6) * .35, .25), (.2, .2, .3), '#e9e4ee', det=4, achata=1, irr=.03)
    for i in range(22): a = i * .286; q = .8; d.cil((C(a) * q, S(a) * q, .1), (C(a + .5) * q * .9, S(a + .5) * q * .9, .22 + .08 * (i % 3)), .03, .02, '#5a4a3a', n=4)
FAZ = dict(
 madeira_1=lambda d: (tronco(d, [(0, 0, -.1), (.1, 0, .7), (.0, .05, 1.3)], .12, .06, '#7a6248'), arbusto(d, '#7a9a45', '#9ab458'), [d.cil((0, 0, .8), (C(i * 2.1) * .5, S(i * 2.1) * .5, 1.5), .05, .015, '#7a6248', n=5) for i in range(5)]),
 madeira_2=lambda d: frondosa(d, 3.7, '#6f9f3a', '#9cc04c', '#8a6a4c', 1.1), madeira_3=lambda d: frondosa(d, 4.4, '#46853a', '#6aa644', '#6b4a32', 1.35),
 madeira_4=lambda d: araucaria(d), madeira_5=lambda d: frondosa(d, 4.8, '#7a55b8', '#a884e0', '#4a3228', 1.45), madeira_6=lambda d: frondosa(d, 5.2, '#e8a91e', '#ffd84a', '#5a3a2a', 1.55, br=.12),
 madeira_7=lambda d: frondosa(d, 5.0, '#c0302a', '#ff6a4a', '#4a2020', 1.5, br=.08), madeira_8=lambda d: frondosa(d, 5.6, '#b8b0f0', '#ffffff', '#6a6090', 1.6, br=.30),
 carvalho=lambda d: frondosa(d, 4.2, '#4f8a38', '#76a83e', '#6b4a32', 1.35), carvalho_b=lambda d: frondosa(d, 3.4, '#639a3a', '#8bb748', '#7a5a40', 1.15), pinheiro=lambda d: conifera(d, 4.8, '#4f8f58', '#5a4232'), pinheiro_neve=lambda d: conifera(d, 5.0, '#4f8574', '#5a4232', True),
 morta=lambda d: morta(d), morta_b=lambda d: morta(d, 2.7, '#4a463e'), salgueiro=lambda d: (tronco(d, [(0, 0, -.1), (.15, 0, 1.1), (0, .1, 2.2)], .3, .18, '#4f463a'), [copa(d, c, r, '#5a7a3c', 34, .42, '#7a9448') for c, r in (((0, 0, 2.9), 1.15), ((.9, .3, 2.5), .8), ((-.8, -.4, 2.55), .85))], [d._por([p + (-.07, 0, 0), p + (.07, 0, 0), p + (0, .03, -d.rng.uniform(.8, 1.6))], [(0, 1, 2), (2, 1, 0)], hexa('#6a8a42') * d.rng.uniform(.75, 1.2)) for p in [np.array([C(i * .4) * 1.35, S(i * .4) * 1.2, 2.5]) for i in range(16)]]),
 ipe_amarelo=lambda d: frondosa(d, 4.4, '#e6a81a', '#ffd84a', '#5a4232', 1.4, br=.05), ipe_rosa=lambda d: frondosa(d, 4.6, '#cf5a9c', '#f2a0cc', '#5a4238', 1.45, br=.05), ipe_branco=lambda d: frondosa(d, 4.0, '#d8d0dc', '#fff6fa', '#6a5a50', 1.25, br=.05), buriti=lambda d: buriti(d), morta_c=lambda d: morta(d, 3.3, '#2a2528', False), pinheiro_luz=lambda d: conifera(d, 5.0, '#5a4aa8', '#3f3654'),
 rocha_cinza=lambda d: rocha(d, '#4a4448', 0), rocha_cinza_grande=lambda d: (rocha(d, '#4a4448', 1), [d.cristal((C(i * 2.1) * .5, S(i * 2.1) * .5, .05), (C(i * 2.1) * .62, S(i * 2.1) * .62, .30), .10, '#ff6a2a', brilho=1.) for i in range(3)]), rocha_luz=lambda d: (rocha(d, '#6a6a94', 0), [d.cristal((C(i * 1.7) * .3, S(i * 1.7) * .3, .2), (C(i * 1.7) * .55, S(i * 1.7) * .55, .75), .09, '#9fd8ff', brilho=.8) for i in range(4)]), cristal_luz=lambda d: cristal_grande(d, '#c79bff'),
 acacia=lambda d: acacia(d), mandacaru=mandacaru, toco=toco, pedra_vazia=lambda d: [d.pedra((C(i * 1.3) * .4 * (i > 0), S(i * 1.3) * .4 * (i > 0), .06), (.32 - .03 * i, .28, .16), '#8b857a') for i in range(6)], fibra_vazia=lambda d: tufo(d, '#9a8f5a', 8, .16),
 **{f'pedra_{t}': (lambda d, t=t: pedreira(d, *PED[t])) for t in PED}, **{f'minerio_{t}': (lambda d, t=t: minerio(d, t)) for t in MIN}, **{f'fibra_{t}': (lambda d, t=t: fibra(d, t)) for t in FIB},
 tufo=lambda d: tufo(d, '#ffffff', 9, .42), tufo_alto=lambda d: tufo(d, '#ffffff', 11, .75, .055), flor_a=lambda d: flor(d, '#f2f2f2'), flor_b=lambda d: flor(d, '#e86a8a'), flor_c=lambda d: flor(d, '#f0b030'), samambaia=samambaia, junco=junco, cogumelos=cogumelos, cogumelos_azul=lambda d: cogumelos(d, '#4fd0e8', .7),
 arbusto=lambda d: arbusto(d, fruta='#d8443a'), arbusto_seco=lambda d: arbusto(d, '#a89048', '#c7a94f'), rocha=lambda d: rocha(d, '#96918a', 0, '#6f8f45'), rocha_grande=lambda d: rocha(d, '#8f8b86', 1, '#6f8f45'), seixos=lambda d: rocha(d, '#a09a90', 2), rocha_rubra=lambda d: rocha(d, '#b8694a', 0), rocha_rubra_grande=lambda d: rocha(d, '#b8694a', 1), rocha_neve=lambda d: rocha(d, '#8794a4', 0, '#eef4fa'), rocha_neve_grande=lambda d: rocha(d, '#8794a4', 1, '#eef4fa'),
 tronco_caido=tronco_caido, coluna=lambda d: coluna(d), coluna_inteira=lambda d: coluna(d, 3.2, quebrada=False), arco_ruina=arco_ruina, muro_ruina=muro_ruina, ossada=ossada, cristal=cristal_grande, ninho=ninho)
def fazer(n, sai, ft):
    limpar(); d = Duro(sum(map(ord, n))); FAZ[n](d); p = d.pronto(n); fino = n.startswith(('tufo', 'flor', 'junco', 'fibra', 'samam')); o = vira_objeto(p, ao=.35 if fino else .8, raios=10 if fino else 18, chao=not fino); exportar(f'{sai}/{n}.glb', [o])
    if ft: V = p['V']; z = V[:, 2].max(); L = max(np.ptp(V, 0)); foto(f'{ft}/n_{n}.png', (0, 0, z * .5), 14, 30, 24, 230, 230, 8, orto=L * 1.35)
    print(n, sum(len(f) - 2 for f in p['F']), flush=True)
if __name__ == '__main__':
    for n in sys.argv[3].split(','): fazer(n, sys.argv[1], sys.argv[2])
    os._exit(0)
