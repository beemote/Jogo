"""Armas: empunhadura na origem, lâmina para +Z. Cada linha tem forma comum (a) e nobre (b)."""
from oficina import *
FE, FE2, LAT, MAD, COU = '#a8b2be', '#6f7986', '#cfa044', '#6e4526', '#4a2c1b'
def lamina(d, z0, L, w, e, cor=FE, ponta=.18, curva=0., metal=.9, **k):
    n = 7; V = []; 
    for i in range(n + 1):
        t = i / n; z = z0 + L * t; r = w * (1 - .15 * t) * (1 if t < 1 - ponta else max((1 - t) / ponta, .02) ** .8); cx = curva * t * t
        V += [(cx - r, 0, z), (cx - r * .25, -e, z), (cx + r * .25, -e, z), (cx + r, 0, z), (cx + r * .25, e, z), (cx - r * .25, e, z)]
    F = [(i * 6 + j, i * 6 + (j + 1) % 6, i * 6 + 6 + (j + 1) % 6, i * 6 + 6 + j) for i in range(n) for j in range(6)] + [tuple(range(6))[::-1], tuple(range(6 * n, 6 * n + 6))]
    V = np.array(V); C = np.tile(hexa(cor), (len(V), 1)); C[::3] *= 1.35
    d._por(V, F, cor, var=0, metal=metal, **k); d.C[-1] = np.clip(C, 0, 1)
def cabo(d, a, b, r, cor=MAD, n=8, faixa=True):
    d.cil((0, 0, a), (0, 0, b), r, r, cor, n=n)
    if faixa:
        for i in range(5): z = -.08 + i * .04; d.cil((0, 0, z), (0, 0, z + .03), r * 1.22, r * 1.22, COU, n=n)
def espada(d, b):
    cabo(d, -.12, .10, .017); d.torno([(.012, -.16), (.034, -.145), (.034, -.125), (.015, -.11)], LAT, metal=.8, nivel=1.); 
    d.caixa((0, 0, .115), (.13 if not b else .15, .026, .02), LAT, metal=.8, nivel=1., ch=.01); 
    for s in (-1, 1): d.caixa((s * (.13 if not b else .15), 0, .13), (.02, .028, .034), LAT, metal=.8, nivel=1., ch=.012)
    lamina(d, .13, .78 if not b else .92, .045 if not b else .062, .014)
    d.caixa((0, 0, .36), (.010, .017, .22), FE2, metal=.9, ch=.004)
    if b: d.cristal((0, -.02, .115), (0, -.055, .115), .02, '#6fe0ff', brilho=.8); d.caixa((0, 0, .17), (.05, .022, .045), LAT, metal=.8, nivel=1., ch=.012)
def machado(d, b):
    cabo(d, -.32, .62, .02)
    for s in ((1, -1) if b else (1,)):
        P = [(.02, .36), (.10, .33), (.25, .22), (.285, .36), (.29, .47), (.27, .60), (.24, .70), (.10, .55), (.02, .53)]; n = len(P)
        e = [.03, .026, .005, .004, .004, .004, .005, .026, .03]; V = [(s * x, -q, z) for (x, z), q in zip(P, e)] + [(s * x, q, z) for (x, z), q in zip(P, e)]
        F = [tuple(range(n))[::-1 if s < 0 else 1], tuple(range(n, 2 * n))[::1 if s < 0 else -1]] + [((j + 1) % n, j, n + j, n + (j + 1) % n) if s > 0 else (j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)]
        d._por(V, F, FE, metal=.9, var=0); C = d.C[-1]; C[[2, 3, 4, 5, 6, 11, 12, 13, 14, 15]] = np.clip(C[0] * 1.4, 0, 1)
    d.caixa((0, 0, .445), (.042, .042, .10), LAT, metal=.8, nivel=1., ch=.012); d.torno([(.02, .54), (.032, .57), (.012, .66)], FE2, metal=.9); d.torno([(.014, -.36), (.03, -.345), (.03, -.32), (.02, -.31)], LAT, metal=.8, nivel=1.)
    if b: d.cristal((0, -.03, .445), (0, -.07, .445), .024, '#ff7a4a', brilho=.8)
def martelo(d, b):
    cabo(d, -.32, .60, .021); L = .15 if not b else .19
    d.caixa((0, 0, .60), (L, .085, .085), FE2, metal=.9, ch=.025)
    for s in (-1, 1): d.caixa((s * L, 0, .60), (.035, .105, .105), FE, metal=.9, ch=.028); d.caixa((s * (L - .055), 0, .60), (.012, .094, .094), LAT, metal=.8, nivel=1., ch=.008)
    d.caixa((0, 0, .60), (.045, .096, .11), LAT, metal=.8, nivel=1., ch=.015); d.torno([(.014, -.36), (.032, -.345), (.032, -.32), (.02, -.31)], LAT, metal=.8, nivel=1.)
    if b: d.cristal((0, 0, .70), (0, 0, .84), .035, '#ffd35c', brilho=.8)
def adagas(d, b):
    cabo(d, -.075, .055, .015, faixa=False); d.cil((0, 0, -.05), (0, 0, .04), .019, .018, COU); d.caixa((0, 0, .065), (.062, .02, .014), LAT, metal=.8, nivel=1., ch=.008); d.torno([(.01, -.10), (.024, -.09), (.012, -.07)], LAT, metal=.8, nivel=1.)
    lamina(d, .075, .36 if not b else .44, .033 if not b else .042, .010, curva=.05 if not b else .10, ponta=.4)
    if b: d.cristal((0, -.012, .065), (0, -.035, .065), .014, '#9dff6a', brilho=.8)
def arco(d, b):
    P = [(-.0, .0), (-.035, .14), (-.03, .30), (.04, .46), (.15, .60), (.19, .70), (.16, .76)]; r = [.024, .022, .02, .018, .014, .011, .006]
    for s in (-1, 1):
        for (p, q, i) in zip(P, P[1:], range(9)): d.cil((0, p[0], s * p[1]), (0, q[0], s * q[1]), r[i] * 1.15, r[i + 1] * 1.15, '#7c4a26' if not b else '#4a2f4f', n=7, tampa=False)
        d.cil((0, .10, s * .53), (0, .155, s * .605), .02, .019, LAT, n=7, metal=.8, nivel=1.); d.cil((0, .185, s * .70), (0, .18, s * .70 - s * .7), .0035, .0035, '#efe6d0', n=4)
        if b: d.cristal((0, .02, s * .43), (0, -.07, s * .52), .022, '#9dff6a', brilho=.7)
    d.cil((0, 0, -.07), (0, 0, .07), .028, .028, COU)
def cajado(d, b, el):
    cor, cr = dict(fogo=('#5a3020', '#ff7a2c'), gelo=('#6d7f92', '#7fe6ff'), raio=('#3f3a5e', '#c79bff'), vida=('#6e5030', '#8dff7a'))[el]
    cabo(d, -.62, .66, .02, cor); d.torno([(.012, -.66), (.026, -.62), (.022, -.56)], LAT, metal=.8, nivel=1.); d.torno([(.02, .58), (.036, .61), (.03, .66), (.045, .70), (.02, .72)], LAT, metal=.8, nivel=1.)
    if el == 'fogo':
        for i in range(4 if not b else 6): a = i * math.tau / (4 if not b else 6); p = [(.03, .68), (.10, .76), (.10, .88), (.045, .98)]; [d.cil((math.cos(a) * q[0], math.sin(a) * q[0], q[1]), (math.cos(a) * w[0], math.sin(a) * w[0], w[1]), .016 - k * .003, .013 - k * .004, '#3a2a28', n=6, metal=.5) for k, (q, w) in enumerate(zip(p, p[1:]))]
        d.cristal((0, 0, .72), (0, 0, .96 if not b else 1.02), .055, cr, brilho=1.)
    if el == 'gelo':
        d.cristal((0, 0, .70), (0, 0, 1.06 if not b else 1.16), .05, cr, brilho=.75)
        for i in range(5 if not b else 8): a = i * 1.2566 if not b else i * .785; d.cristal((math.cos(a) * .02, math.sin(a) * .02, .70), (math.cos(a) * .13, math.sin(a) * .13, .84 + .05 * (i % 2)), .026, '#b9f3ff', brilho=.6)
    if el == 'raio':
        for s in (-1, 1): p = [(.02, .70), (.11, .76), (.13, .88), (.07, 1.0 if not b else 1.08)]; [d.cil((s * q[0], 0, q[1]), (s * w[0], 0, w[1]), .021 - k * .004, .017 - k * .005, LAT, n=6, metal=.8, nivel=1.) for k, (q, w) in enumerate(zip(p, p[1:]))]
        d.torno([(.004, .80), (.045, .84), (.058, .885), (.045, .93), (.004, .97)], cr, brilho=1., n=10)
        if b: d.torno([(.004, 1.10), (.02, 1.12), (.004, 1.15)], cr, brilho=1., n=8)
    if el == 'vida':
        p = [(0, .70), (.06, .78), (.12, .88), (.10, 1.0), (.0, 1.05), (-.07, .98), (-.05, .90)]; [d.cil((q[0], 0, q[1]), (w[0], 0, w[1]), .026 - k * .003, .023 - k * .003, cor, n=7) for k, (q, w) in enumerate(zip(p, p[1:]))]
        d.cristal((.02, 0, .86), (.02, 0, .99), .034, cr, brilho=1.)
        for i in range(5 if not b else 9): x, z = p[1 + i % 5]; s = d.rng.normal(0, 1, 3); s /= np.linalg.norm(s); q = np.array([x, 0, z]) + s * .03; t = q + s * .08; v = np.cross(s, (0, 0, 1)) * .028; m = (q + t) / 2 + np.array([0, 0, .012]); d.folha([q, m + v, t, m - v], [(0, 1, 2, 3), (3, 2, 1, 0)], '#69b84a')
def escudo(d, b):
    n = 16; 
    d._por([(math.cos(i * math.tau / n) * r, y, math.sin(i * math.tau / n) * r * 1.1) for r, y in ((.30, .0), (.29, -.03), (.12, -.055)) for i in range(n)] + [(0, -.06, 0), (0, .01, 0)], [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(2) for i in range(n)] + [(2 * n + i, 2 * n + (i + 1) % n, 3 * n) for i in range(n)] + [((i + 1) % n, i, 3 * n + 1) for i in range(n)], '#7b2f2b' if b else '#6e4526')
    for i in range(n): a, c = i * math.tau / n, (i + 1) * math.tau / n; d.cil((math.cos(a) * .30, -.012, math.sin(a) * .33), (math.cos(c) * .30, -.012, math.sin(c) * .33), .02, .02, FE, n=6, metal=.9, tampa=False)
    d.pedra((0, -.06, 0), (.085, .05, .085), LAT, metal=.8, nivel=1., irr=.02, det=5, achata=1)
    for i in range(4): a = i * math.pi / 2; d.viga((math.cos(a) * .08, -.045, math.sin(a) * .08), (math.cos(a) * .29, -.032, math.sin(a) * .31), .03, FE2, .02, metal=.9)
def ferramenta(d, q):
    cabo(d, -.30 if q != 'faca' else -.08, .50 if q != 'faca' else .06, .018, faixa=q != 'faca')
    if q == 'picareta':
        for s in (-1, 1): p = [(0, .50), (.12, .49), (.23, .44), (.31, .36)]; [d.cil((s * a[0], 0, a[1]), (s * c[0], 0, c[1]), .03 - k * .008, .022 - k * .009, FE, n=6, metal=.9) for k, (a, c) in enumerate(zip(p, p[1:]))]
        d.caixa((0, 0, .50), (.035, .035, .05), LAT, metal=.8, nivel=1.)
    if q == 'foice':
        p = [(0, .50), (.10, .60), (.22, .62), (.33, .55), (.38, .44)]; [d.cil((a[0], 0, a[1]), (c[0], 0, c[1]), .022 - k * .004, .018 - k * .004, FE, n=5, metal=.9) for k, (a, c) in enumerate(zip(p, p[1:]))]; d.caixa((0, 0, .48), (.028, .028, .05), LAT, metal=.8, nivel=1.)
    if q == 'faca': lamina(d, .06, .3, .035, .008, curva=.04, ponta=.35)
    if q == 'machadinha': d.caixa((.09, 0, .44), (.085, .012, .075), FE, metal=.9, ch=.01); d.caixa((0, 0, .44), (.034, .034, .06), LAT, metal=.8, nivel=1.)
def flecha(d): d.cil((0, 0, -.4), (0, 0, .36), .011, .011, '#a57a4c', n=6); d.torno([(.03, .34), (.02, .40), (.001, .5)], FE, n=4, metal=.9); [d.caixa((math.cos(a) * .03, math.sin(a) * .03, -.33), (.035, .004, .07), '#e9e2d0', R=rot(0, 0, math.degrees(a)), ch=.002) for a in (0, 2.09, 4.19)]
FAZ = {}
for n, f in (('espada', espada), ('machado', machado), ('martelo', martelo), ('adagas', adagas), ('arco', arco), ('escudo', escudo)):
    for b in (0, 1): FAZ[f"{n}_{'ab'[b]}"] = lambda d, f=f, b=b: f(d, b)
for e in ('fogo', 'gelo', 'raio', 'vida'):
    for b in (0, 1): FAZ[f"{e}_{'ab'[b]}"] = lambda d, e=e, b=b: cajado(d, b, e)
for q in ('picareta', 'foice', 'faca', 'machadinha'): FAZ[q] = lambda d, q=q: ferramenta(d, q)
FAZ['flecha'] = flecha
RUN = '#7af0ff'
def _runas(d, z0, z1, n, cor=RUN, y=.02): [d.cristal((0, s * y, z0 + (z1 - z0) * i / n), (0, s * (y + .012), z0 + (z1 - z0) * i / n + .03), .014, cor, brilho=1.) for i in range(n) for s in (-1, 1)]
def reliquia(d, n):
    """Terceira forma de cada linha: arma antiga, escura, com runas acesas."""
    E1, E2 = '#39404c', '#59616f'
    if n == 'espada':
        cabo(d, -.16, .10, .02, '#2a2430'); d.cristal((0, 0, -.16), (0, 0, -.27), .035, RUN, brilho=1.); d.caixa((0, 0, .12), (.10, .035, .03), E2, metal=.9, nivel=1., ch=.012)
        for s in (-1, 1): [d.cristal((s * (.08 + .05 * k), 0, .12), (s * (.20 + .05 * k), 0, .22 + .07 * k), .024, E2, metal=.9, nivel=1.) for k in range(2)]
        lamina(d, .15, 1.05, .075, .017, E2, ponta=.25); [d.cristal((s * .06, 0, .32 + .2 * k), (s * .125, 0, .42 + .2 * k), .02, E1, metal=.9, nivel=1.) for s in (-1, 1) for k in range(3)]; _runas(d, .3, .95, 6)
    if n == 'machado':
        cabo(d, -.36, .66, .023, '#2a2430'); c = '#ff5a4a'
        for s in (1, -1):
            for k in range(4): d.cristal((s * .03, 0, .40 + .06 * k), (s * (.30 - .03 * abs(k - 1.5)), 0, .24 + .16 * k), .045, E2 if k % 2 else E1, metal=.9, nivel=1.)
        d.pedra((0, 0, .50), (.075, .07, .10), '#d8d0c0', det=3, achata=1); [d.pedra((x, -.062, .52), (.018, .012, .02), c, brilho=1., det=1) for x in (-.03, .03)]; d.cristal((0, 0, .62), (0, 0, .84), .04, c, brilho=.9)
    if n == 'martelo':
        cabo(d, -.36, .58, .024, '#2a2430'); c = '#ff8a2a'; d.caixa((0, 0, .64), (.20, .12, .13), E1, metal=.8, nivel=1., ch=.035)
        for s in (-1, 1): d.caixa((s * .20, 0, .64), (.05, .145, .155), E2, metal=.9, nivel=1., ch=.035); d.caixa((s * .105, 0, .64), (.022, .126, .136), c, brilho=1., var=0); [d.cristal((s * .23, a * .09, .64 + b * .09), (s * .31, a * .11, .64 + b * .12), .03, E1, metal=.9) for a in (-1, 1) for b in (-1, 1)]
        d.cristal((0, 0, .76), (0, 0, .93), .05, c, brilho=1.)
    if n == 'adagas':
        cabo(d, -.08, .055, .016, '#2a2430', faixa=False); c = '#b06aff'; d.cristal((0, 0, -.08), (0, 0, -.15), .022, c, brilho=1.); [d.cristal((s * .02, 0, .06), (s * .09, 0, .02 if s < 0 else .13), .018, E2, metal=.9, nivel=1.) for s in (-1, 1)]
        lamina(d, .08, .52, .045, .011, E1, curva=.17, ponta=.5, nivel=1.); [d.cristal((.02 + .012 * k * k, -.012, .16 + .09 * k), (.02 + .012 * k * k, -.026, .20 + .09 * k), .013, c, brilho=1.) for k in range(4)]
    if n == 'arco':
        P = [(0, 0), (-.05, .15), (-.03, .32), (.06, .48), (.19, .62), (.22, .76), (.13, .86)]; c = '#ffe27a'
        for s in (-1, 1):
            for i, (p, q) in enumerate(zip(P, P[1:])): d.cil((0, p[0], s * p[1]), (0, q[0], s * q[1]), .032 - .003 * i, .029 - .003 * i, E1, n=7, metal=.5, nivel=1.); d.cristal((0, q[0] - .01, s * q[1]), (0, q[0] - .12, s * (q[1] + .06)), .02, c if i % 2 else E2, brilho=.9 if i % 2 else 0)
            d.cil((0, .13, s * .85), (0, .13, 0), .004, .004, c, n=4, brilho=1.)
        d.cil((0, 0, -.08), (0, 0, .08), .032, .032, COU)
    if n in ('fogo', 'gelo', 'raio', 'vida'):
        c = dict(fogo='#ff5a1a', gelo='#2fb4ff', raio='#9a4dff', vida='#4fd838')[n]; cabo(d, -.66, .66, .023, '#2a2430'); d.cristal((0, 0, -.64), (0, 0, -.80), .03, c, brilho=.9); d.torno([(.024, .56), (.05, .60), (.03, .66), (.055, .71), (.02, .74)], E2, metal=.9, nivel=1.); k = dict(fogo=9, gelo=6, raio=4, vida=7)[n]
        d.torno([(.004, .86), (.07, .91), (.092, .98), (.07, 1.05), (.004, 1.10)], c, brilho=1., n=12)
        for i in range(k):
            a = i * math.tau / k; x, y = math.cos(a), math.sin(a); p = [(.03, .72), (.14, .80), (.18, .96), (.10, 1.14 + .10 * (i % 2))]; [d.cil((x * q[0], y * q[0], q[1]), (x * w[0], y * w[0], w[1]), .02 - .004 * j, .016 - .004 * j, E1 if n != 'vida' else '#6e5030', n=6, metal=.6, nivel=.8) for j, (q, w) in enumerate(zip(p, p[1:]))]
            (i % 2 == 0) and d.cristal((x * .18, y * .18, .96), (x * .27, y * .27, 1.06), .022, c, brilho=.8)
for n in ('espada', 'machado', 'martelo', 'adagas', 'arco', 'fogo', 'gelo', 'raio', 'vida'): FAZ[n + '_c'] = lambda d, n=n: reliquia(d, n)
def feito(n): d = Duro(7); FAZ[n](d); return d.pronto(n)
if __name__ == '__main__':
    limpar(); sai = sys.argv[1]
    for i, n in enumerate([q for q in FAZ if len(sys.argv) < 4 or q.endswith(sys.argv[3])]):
        o = vira_objeto(feito(n), chao=False, ao=.5); exportar(f'{sai}/arma_{n}.glb', [o]); o.location = ((i % 13) * .55, 0, -(i // 13) * 1.75)
    if len(sys.argv) > 2: foto(sys.argv[2], (3.3, 0, -.75), 12, 8, 4, 1500, 720, 16, orto=7.6)

    print('ok', flush=True); os._exit(0)
