"""Enfeites dos conjuntos de armadura: b batedor (penas), c fera (chifres), d brasa, e luar, f rei. Cabeça e ombros.
uso: enfeites.py <modelos> <foto|->"""
from armas import *
S, C, T2 = math.sin, math.cos, math.tau
O, OE = '#d8a83a', '#8a6424'
def aro(d, r, z, w, c, n=16, **k): d.torno([(r, z - w), (r + .016, z - w * .6), (r + .016, z + w * .6), (r, z + w)], c, n=n, **k)
def curva(d, P, r0, r1, c, **k):
    n = len(P) - 1
    for i in range(n): a, b = [r0 + (r1 - r0) * (i + q) / n for q in (0, 1)]; d.cil(P[i], P[i + 1], a, b, c, n=7, **k)
def cabeca_b(d):   # crista de penas
    d.caixa((0, .0, .245), (.022, .10, .02), O, metal=.8, nivel=1., ch=.006)
    for i in range(7): y = -.08 + .035 * i; d.cristal((0, y, .25), (0, y + .05 + .03 * i, .42 - .012 * i * i + .02 * i), .034, ['#c8402e', '#e0632e'][i % 2])
    for q in (-1, 1): d.cristal((q * .13, .03, .19), (q * .17, .16, .34), .022, '#f0e4c8')
def cabeca_c(d):   # galhada
    for q in (-1, 1):
        curva(d, [(q * .09, .0, .20), (q * .18, .02, .27), (q * .24, .03, .37), (q * .23, .02, .49)], .030, .010, '#d8c49a'); curva(d, [(q * .18, .02, .27), (q * .27, -.02, .31), (q * .32, -.03, .38)], .018, .006, '#d8c49a'); curva(d, [(q * .24, .03, .37), (q * .31, .03, .44)], .014, .005, '#d8c49a')
        d.torno([(.036, .19), (.042, .205), (.034, .22)], '#5a3a22', c=(q * .09, 0, 0), n=9)
def cabeca_d(d):   # crista de brasa
    aro(d, .150, .20, .014, '#3a2a2a', metal=.8)
    for i in range(6): y = -.09 + .04 * i; h = [.30, .38, .43, .42, .37, .31][i]; d.cristal((0, y, .20), (0, y + .06, h), .034, ['#ff6a1e', '#ffb03a'][i % 2], brilho=1.)
    for q in (-1, 1): [d.cristal((q * .13, .02 * k, .20), (q * .20, .05 * k, .30), .02, '#ff7a1e', brilho=1.) for k in (-1, 1)]
def cabeca_e(d):   # lua crescente
    n = 18; A = [math.radians(200 + 320 * i / n) for i in range(n + 1)]
    for i in range(n): a, b = A[i], A[i + 1]; w = lambda k: .006 + .024 * S(math.pi * k / n); d.cil((C(a) * .115, -.02, .37 + S(a) * .115), (C(b) * .115, -.02, .37 + S(b) * .115), w(i), w(i + 1), '#dfe8ff', n=7, brilho=.55, metal=.3)
    d.cristal((0, -.02, .33), (0, -.02, .43), .024, '#8fb0ff', brilho=1.); aro(d, .150, .20, .012, '#c8d4e8', metal=.9); [d.cristal((C(i * T2 / 3 + .5) * .17, S(i * T2 / 3 + .5) * .17, .22), (C(i * T2 / 3 + .5) * .19, S(i * T2 / 3 + .5) * .19, .29), .016, '#9fc0ff', brilho=1.) for i in range(3)]
def cabeca_f(d):   # coroa
    aro(d, .152, .215, .026, O, metal=.9, nivel=.0)
    for i in range(8): a = i * T2 / 8 - math.pi / 2; h = .13 if i % 2 == 0 else .08; d.cristal((C(a) * .160, S(a) * .160, .225), (C(a) * .178, S(a) * .178, .235 + h), .026, O, metal=.9); (i % 2 == 0) and d.cristal((C(a) * .168, S(a) * .168, .20), (C(a) * .188, S(a) * .188, .20), .018, ['#e83a4a', '#3a8aff'][(i // 2) % 2], brilho=.8)
def ombro(d, c, c2, **k): d.torno([(.004, -.105), (.060, -.092), (.100, -.055), (.118, .0), (.122, .030), (.112, .036)], c, n=14, **k); d.torno([(.121, .018), (.130, .030), (.121, .042)], c2, n=14, metal=.8)
def peito_b(d): ombro(d, '#5f7a4a', O, metal=.2); [d.cristal((C(i * T2 / 6) * .07, S(i * T2 / 6) * .07, -.07), (C(i * T2 / 6) * .17, S(i * T2 / 6) * .17, .05), .026, ['#c8402e', '#f0e4c8'][i % 2]) for i in range(6)]
def peito_c(d): ombro(d, '#7a5636', '#4a3222'); [d.cristal((C(i * T2 / 5) * .07, S(i * T2 / 5) * .07, -.06), (C(i * T2 / 5) * .15, S(i * T2 / 5) * .15, -.15), .022, '#e8d8b0') for i in range(5)]; d.cristal((0, 0, -.09), (0, 0, -.22), .028, '#e8d8b0')
def peito_d(d): ombro(d, '#3a2c2e', '#8a3a22', metal=.7); [d.cristal((C(i * T2 / 6) * .075, S(i * T2 / 6) * .075, -.06), (C(i * T2 / 6) * .12, S(i * T2 / 6) * .12, -.15), .022, ['#ff6a1e', '#ffb03a'][i % 2], brilho=1.) for i in range(6)]
def peito_e(d): ombro(d, '#6f7fae', '#e4ecff', metal=.7); d.cristal((0, 0, -.09), (0, 0, -.20), .036, '#a8c4ff', brilho=.9); [d.cristal((C(i * T2 / 4) * .09, S(i * T2 / 4) * .09, -.045), (C(i * T2 / 4) * .115, S(i * T2 / 4) * .115, -.075), .02, '#a8c4ff', brilho=.9) for i in range(4)]
def peito_f(d): ombro(d, '#f0e6d0', O, metal=.5); d.torno([(.03, -.125), (.045, -.11), (.03, -.095)], O, n=12, metal=.9); d.cristal((0, 0, -.11), (0, 0, -.17), .028, '#e83a4a', brilho=.8); [d.cil((C(i * T2 / 8) * .124, S(i * T2 / 8) * .124, .03), (C(i * T2 / 8) * .130, S(i * T2 / 8) * .130, .075), .009, .013, O, n=5, metal=.8) for i in range(8)]
F = {f'enf_{p}_{v}': globals()[f'{p}_{v}'] for p in ('cabeca', 'peito') for v in 'bcdef'}
def feito_e(n): d = Duro(7); F[n](d); return d.pronto(n)
if __name__ == '__main__':
    limpar()
    for i, n in enumerate(F):
        o = vira_objeto(feito_e(n), chao=False, ao=.5); exportar(f'{sys.argv[1]}/{n}.glb', [o]); o.location = ((i % 5) * .75, 0, -(i // 5) * .6)
    if sys.argv[2] != '-': foto(sys.argv[2], (1.5, 0, -.15), 20, 12, 10, 1200, 520, 16, orto=4.0)
    print('ok', flush=True); os._exit(0)
