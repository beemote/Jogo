"""Armas da 2.0: 20 linhas x 8 formas. a comum, b nobre, c relíquia, d de guerra, e de osso, f de brasa, g coroada, h de cristal; e as peças de mão esquerda.
uso: armas2.py <modelos> <foto|-> [nomes separados por vírgula]"""
import armas as A; from armas import *
m_, S, C, T2 = math, math.sin, math.cos, math.tau
EST = dict(a=dict(L=FE, L2=FE2, M=LAT, P=MAD, G=None, br=0), b=dict(L='#c2ccd8', L2=FE2, M='#e0b04a', P='#4a2f3f', G='#6fe0ff', br=0), c=dict(L='#59616f', L2='#39404c', M='#59616f', P='#2a2430', G='#7af0ff', br=0), d=dict(L='#8f98a4', L2='#4c535e', M='#9a7a3a', P='#33291f', G='#d8443a', br=0),
           e=dict(L='#e0d6bd', L2='#b8a888', M='#8a6a4a', P='#5a4632', G='#d83a4a', br=0), f=dict(L='#463436', L2='#2a2022', M='#8a3a22', P='#241a1c', G='#ff7a1e', br=0), g=dict(L='#f0ead8', L2='#d8b44a', M='#ffd04a', P='#7a4a2a', G='#5ab0ff', br=0), h=dict(L='#a8e6ff', L2='#6a5aa8', M='#c8c0e8', P='#3f3866', G='#e07aff', br=.45))
def gem(d, a, b, r, s, br=.9): s['G'] and d.cristal(a, b, r, s['G'], brilho=br)
def pomo(d, z, s, e=1.): d.torno([(.012 * e, z - .05 * e), (.032 * e, z - .035 * e), (.032 * e, z - .012 * e), (.016 * e, z)], s['M'], metal=.8, nivel=1.)
def haste(d, a, b, r, s): d.cil((0, 0, a), (0, 0, b), r, r, s['P'], n=8); [d.cil((0, 0, -.10 + .05 * i), (0, 0, -.065 + .05 * i), r * 1.2, r * 1.2, COU, n=8) for i in range(5)]
def lam(d, z, L, w, e, s, **k): lamina(d, z, L, w, e, s['L'], brilho=s['br'], metal=.9 if s['br'] == 0 else .3, **k)
def esp_(d, a, b, r, s, q='L', **k): d.cristal(a, b, r, s[q], metal=.8 if s['br'] == 0 else .2, brilho=s['br'], **k)
def asa(d, z, s, e=1.): [d.cristal((q * (.03 + .03 * i) * e, 0, z), (q * (.16 + .05 * i) * e, 0, z + (.16 - .055 * i) * e), .022 * e, s['M'], metal=.8, nivel=1.) for q in (-1, 1) for i in range(3)]
def orna(d, v, z0, z1, s, w=.05):
    """marca de cada forma ao longo da lâmina ou da haste"""
    if v == 'c': [d.cristal((0, q * .018, z0 + (z1 - z0) * i / 5), (0, q * .032, z0 + (z1 - z0) * i / 5 + .03), .014, s['G'], brilho=1.) for i in range(5) for q in (-1, 1)]
    if v == 'e': [d.cristal((q * w * .8, 0, z0 + (z1 - z0) * i / 4), (q * w * 2.1, 0, z0 + (z1 - z0) * i / 4 + .06), .017, s['L2']) for i in range(4) for q in (-1, 1)]
    if v == 'f': [d.cristal((0, q * .012, z0 + (z1 - z0) * i / 6), (.01, q * .02, z0 + (z1 - z0) * (i + .8) / 6), .012, '#ff8a2a', brilho=1.) for i in range(6) for q in (-1, 1)]
    if v == 'h': [d.cristal((q * w * 1.5, 0, z0 + (z1 - z0) * i / 3), (q * w * 2.0, 0, z0 + (z1 - z0) * i / 3 + .10), .018, s['G'], brilho=.8) for i in range(3) for q in (-1, 1)]
def espada(d, v, s):
    cabo(d, -.16, .10, .018, s['P']); pomo(d, -.16, s, 1.1); W, L, cu, po = dict(d=(.085, 1.10, 0, .2), e=(.055, .85, .05, .3), f=(.070, .92, .24, .45), g=(.060, 1.0, 0, .3), h=(.062, 1.0, 0, .35))[v]
    d.caixa((0, 0, .115), (.17, .03, .026), s['M'], metal=.8, nivel=1., ch=.01); v == 'g' and asa(d, .12, s, 1.1); v == 'd' and [esp_(d, (q * .15, 0, .12), (q * .20, 0, .26), .024, s) for q in (-1, 1)]
    lam(d, .14, L, W, .015, s, curva=cu, ponta=po); d.caixa((0, 0, .34), (.012, .018, .18), s['L2'], metal=.8, ch=.004); orna(d, v, .3, .95, s, W); gem(d, (0, -.02, .115), (0, -.055, .115), .022, s)
def cabeca_mach(d, q, s, e=1., gancho=0.):
    P = [(.02, .36), (.10, .33), (.25 + gancho, .20 - gancho), (.285, .36), (.29, .47), (.27, .60), (.24 + gancho, .72 + gancho), (.10, .55), (.02, .53)]; n = len(P); P = [(x * e, .45 + (z - .45) * e) for x, z in P]; E = [.03, .026, .005, .004, .004, .004, .005, .026, .03]
    V = [(q * x, -w, z) for (x, z), w in zip(P, E)] + [(q * x, w, z) for (x, z), w in zip(P, E)]; F = [tuple(range(n))[::-1 if q < 0 else 1], tuple(range(n, 2 * n))[::1 if q < 0 else -1]] + [((j + 1) % n, j, n + j, n + (j + 1) % n) if q > 0 else (j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)]
    d._por(V, F, s['L'], metal=.8 if s['br'] == 0 else .2, brilho=s['br'], var=0); c = d.C[-1]; c[[2, 3, 4, 5, 6, 11, 12, 13, 14, 15]] = np.clip(c[0] * 1.3, 0, 1)
def machado(d, v, s):
    haste(d, -.36, .64, .022, s); pomo(d, -.36, s); e, g_, duplo = dict(d=(1.3, 0, 1), e=(1.05, .05, 0), f=(1.25, .09, 0), g=(1.1, .03, 1), h=(1.15, .05, 1))[v]; cabeca_mach(d, 1, s, e, g_); duplo and cabeca_mach(d, -1, s, e, g_)
    if not duplo: [esp_(d, (-.02, 0, .45 + .06 * k), (-.22, 0, .45 + .11 * k), .032, s, 'L2') for k in (-1, 0, 1)]
    d.caixa((0, 0, .445), (.046, .046, .11), s['M'], metal=.8, nivel=1., ch=.012); gem(d, (0, -.035, .445), (0, -.08, .445), .028, s); esp_(d, (0, 0, .62), (0, 0, .84), .03, s, 'L2'); orna(d, v, -.2, .3, s, .02); v == 'g' and asa(d, .62, s)
def martelo(d, v, s):
    haste(d, -.36, .58, .023, s); pomo(d, -.36, s); L = dict(d=.24, e=.17, f=.20, g=.17, h=.18)[v]
    if v == 'e': d.pedra((0, 0, .66), (.17, .15, .15), s['L'], det=3, achata=1); [d.pedra((x, -.13, .67), (.035, .03, .04), '#ff4a4a', brilho=1., det=1) for x in (-.06, .06)]; [esp_(d, (q * .13, 0, .72), (q * .34, 0, .86), .045, s, 'L2') for q in (-1, 1)]
    elif v == 'h': [d.cristal((q * .02, 0, .63), (q * .32, 0, .63), .13, s['L'], brilho=.5) for q in (-1, 1)]
    elif v == 'g': d.cil((-L, 0, .64), (L, 0, .64), .125, .125, s['L'], n=12, metal=.6); [d.cil((q * L, 0, .64), (q * (L + .05), 0, .64), .15, .14, s['M'], n=12, metal=.8, nivel=1.) for q in (-1, 1)]; asa(d, .76, s)
    else:
        d.caixa((0, 0, .64), (L, .12, .13), s['L2'], metal=.8, ch=.03); [d.caixa((q * L, 0, .64), (.045, .145, .155), s['L'], metal=.8, nivel=.6, ch=.03) for q in (-1, 1)]; v == 'f' and [d.caixa((q * .10, 0, .64), (.02, .126, .136), '#ff7a1e', brilho=1., var=0) for q in (-1, 0, 1)]
        v == 'd' and [esp_(d, (q * .27, a * .09, .64 + b * .09), (q * .36, a * .10, .64 + b * .10), .03, s) for q in (-1, 1) for a in (-1, 1) for b in (-1, 1)]
    d.caixa((0, 0, .64), (.05, .10, .10), s['M'], metal=.8, nivel=1., ch=.015); gem(d, (0, 0, .76), (0, 0, .92), .042, s); orna(d, v, -.2, .4, s, .02)
def adagas(d, v, s):
    cabo(d, -.08, .055, .016, s['P'], faixa=False); pomo(d, -.075, s, .8); L, w, c_ = dict(d=(.50, .040, 0), e=(.40, .036, .12), f=(.46, .046, .20), g=(.46, .034, .04), h=(.48, .040, .06))[v]; d.caixa((0, 0, .065), (.075, .022, .015), s['M'], metal=.8, nivel=1., ch=.008)
    lam(d, .075, L, w, .011, s, curva=c_, ponta=.45); orna(d, v, .15, .4, s, w * .7); gem(d, (0, -.014, .065), (0, -.04, .065), .016, s); v == 'e' and [lam(d, .075, L * .8, w * .6, .009, s, curva=q, ponta=.5) for q in (-.12, .28)]; v == 'g' and asa(d, .07, s, .5)
def arco(d, v, s):
    ab, al_, gr = dict(d=(1.15, 1., 1.3), e=(1.0, 1.05, 1.1), f=(1.25, .95, 1.1), g=(1.05, 1.1, 1.), h=(1.2, 1.05, 1.))[v]; P = [(0, 0), (-.045 * ab, .14), (-.03 * ab, .31), (.05, .47), (.17 * ab, .61), (.21 * ab, .73), (.13, .84)]; P = [(a, b * al_) for a, b in P]
    for q in (-1, 1):
        for i, (a, b) in enumerate(zip(P, P[1:])): r = (.028 - .0028 * i) * gr; d.cil((0, a[0], q * a[1]), (0, b[0], q * b[1]), r, r - .003, s['L'] if v in 'eh' or i > 3 else s['P'], n=7, tampa=False, brilho=s['br'], metal=.3); i % 2 and d.cil((0, b[0], q * (b[1] - .02)), (0, b[0], q * (b[1] + .02)), r * 1.25, r * 1.25, s['M'], n=7, metal=.8, nivel=1.); v in 'defh' and esp_(d, (0, b[0] - .01, q * b[1]), (0, b[0] - .11, q * (b[1] + .05)), .019, s, 'L2' if v != 'f' else 'G')
        d.cil((0, .13, q * .82 * al_), (0, .13, 0), .0035, .0035, s['G'] if v in 'fgh' else '#efe6d0', n=4, brilho=.8 if v in 'fgh' else 0); v == 'g' and [d.cristal((0, -.03, q * (.12 + .07 * i)), (0, -.18 + .03 * i, q * (.20 + .09 * i)), .02, s['L']) for i in range(3)]
    d.cil((0, 0, -.08), (0, 0, .08), .031, .031, COU); gem(d, (0, -.03, 0), (0, -.075, 0), .024, s)
COREL = dict(fogo='#ff7a2c', gelo='#5fd8ff', raio='#b58aff', vida='#7dff6a', luz='#ffe07a', arcano='#ff6ad8', sombra='#a04ae0', fera='#ffb04a')
def cajado(d, v, s, el):
    c = COREL[el]; haste(d, -.66, .66, .021, s); d.cristal((0, 0, -.65), (0, 0, -.78), .024, s['M'], metal=.8, nivel=1.); d.torno([(.02, .56), (.044, .60), (.03, .65), (.05, .70), (.02, .73)], s['M'], metal=.8, nivel=1.); orna(d, v, -.4, .4, s, .018)
    orbe = lambda z, r: d.torno([(.004, z - r), (r * .72, z - r * .7), (r, z), (r * .72, z + r * .7), (.004, z + r)], c, brilho=1., n=12)
    def garra(n, R, z0, z1, q='L'): [d.cil((x * a[0], y * a[0], a[1]), (x * b[0], y * b[0], b[1]), .019 - .004 * j, .015 - .004 * j, s[q], n=6, metal=.6) for i in range(n) for x, y in [(C(i * T2 / n), S(i * T2 / n))] for j, (a, b) in enumerate(zip(*(lambda p: (p, p[1:]))([(.03, .70), (R, z0), (R * 1.1, (z0 + z1) / 2), (R * .45, z1)])))]
    if v == 'a': garra(4, .10, .77, .98); orbe(.86, .062)
    if v == 'b': d.toro((0, 0, .90), .14, .017, s['M']) if hasattr(d, 'toro') else [d.cil((C(i * T2 / 16) * .14, 0, .90 + S(i * T2 / 16) * .14), (C((i + 1) * T2 / 16) * .14, 0, .90 + S((i + 1) * T2 / 16) * .14), .016, .016, s['M'], n=6, metal=.8, nivel=1.) for i in range(16)]; d.cristal((0, 0, .80), (0, 0, 1.04), .055, c, brilho=1.)
    if v == 'c': garra(6, .17, .82, 1.18, 'L'); orbe(.97, .09); [d.cristal((C(i * T2 / 6) * .19, S(i * T2 / 6) * .19, .96), (C(i * T2 / 6) * .28, S(i * T2 / 6) * .28, 1.06), .022, c, brilho=.8) for i in range(0, 6, 2)]
    if v == 'd':
        for q in (-1, 1): p = [(.02, .72), (.15, .78), (.20, .94), (.13, 1.12), (.05, 1.18)]; [d.cil((q * a[0], 0, a[1]), (q * b[0], 0, b[1]), .032 - .006 * j, .026 - .006 * j, s['L'], n=6, metal=.8, nivel=.7) for j, (a, b) in enumerate(zip(p, p[1:]))]
        orbe(.94, .085); [esp_(d, (q * .2, 0, .94), (q * .30, 0, .98), .026, s) for q in (-1, 1)]
    if v == 'e': d.pedra((0, 0, .86), (.10, .11, .12), s['L'], det=3, achata=1); d.pedra((0, -.03, .76), (.065, .07, .05), s['L2'], det=2); [d.pedra((x, -.10, .87), (.028, .025, .03), c, brilho=1., det=1) for x in (-.042, .042)]; [d.cil((q * a[0], .02, a[1]), (q * b[0], .02, b[1]), w, w * .6, s['L2'], n=6) for q in (-1, 1) for a, b, w in (((.08, .92), (.20, 1.0), .03), ((.20, 1.0), (.22, 1.16), .02))]
    if v == 'f': d.torno([(.03, .72), (.13, .80), (.16, .90), (.14, .91), (.11, .82)], s['L'], metal=.7, n=10); [d.cristal((C(i * 1.3) * .06, S(i * 1.3) * .06, .84), (C(i * 1.3) * .09, S(i * 1.3) * .09, 1.02 + .07 * (i % 3)), .045, c, brilho=1.) for i in range(7)]; [esp_(d, (C(i * T2 / 5) * .15, S(i * T2 / 5) * .15, .88), (C(i * T2 / 5) * .24, S(i * T2 / 5) * .24, 1.0), .024, s, 'M') for i in range(5)]
    if v == 'g': orbe(.92, .08); [d.cristal((q * .05, 0, .78 + .05 * i), (q * (.30 - .04 * i), 0, .92 + .12 * i), .032, s['L']) for q in (-1, 1) for i in range(4)]; [d.cil((C(i * T2 / 12) * .10, S(i * T2 / 12) * .10, 1.06), (C((i + 1) * T2 / 12) * .10, S((i + 1) * T2 / 12) * .10, 1.06), .012, .012, s['M'], n=5, metal=.9, nivel=1.) for i in range(12)]
    if v == 'h': d.cristal((0, 0, .74), (0, 0, 1.22), .075, c, brilho=.9); [d.cristal((C(i * T2 / 5) * .13, S(i * T2 / 5) * .13, .80 + .05 * (i % 2)), (C(i * T2 / 5) * .15, S(i * T2 / 5) * .15, 1.0 + .06 * (i % 2)), .03, s['L'], brilho=.6) for i in range(5)]
def lanca(d, v, s):
    haste(d, -.75, .80, .019, s); pomo(d, -.75, s); d.torno([(.02, .72), (.036, .75), (.03, .80), (.02, .83)], s['M'], metal=.8, nivel=1.); L, w = dict(a=(.30, .042), b=(.38, .05), c=(.48, .06), d=(.34, .035), e=(.42, .045), f=(.40, .055), g=(.44, .055), h=(.50, .055))[v]; lam(d, .81, L, w, .013, s, ponta=.6)
    if v in 'bg': asa(d, .84, s, .9)
    if v in 'cd': [[d.cil((q * a[0], 0, a[1]), (q * b[0], 0, b[1]), .017, .014, s['L2'], n=6, metal=.8) for a, b in (((.02, .82), (.12, .86)), ((.12, .86), (.13, .98)))] + [esp_(d, (q * .13, 0, .97), (q * .125, 0, 1.18), .024, s)] for q in (-1, 1)]
    if v == 'f': cabeca_mach_alto(d, s)
    if v in 'eh': [esp_(d, (q * .03, 0, .84 + .08 * i), (q * .13, 0, .80 + .08 * i), .02, s, 'L2') for q in (-1, 1) for i in range(2)]
    orna(d, v, .2, .7, s, .018); gem(d, (0, -.02, .77), (0, -.055, .77), .02, s)
def cabeca_mach_alto(d, s): n0 = len(d.V); cabeca_mach(d, 1, s, .9, .05); d.V[-1] = np.array(d.V[-1]) + (0, 0, .28)
def besta(d, v, s):
    e = dict(a=1., b=1.05, c=1.2, d=1.3, e=1.05, f=1.1, g=1.1, h=1.15)[v]; d.caixa((0, 0, .16), (.030, .042, .34), s['P'], ch=.012); d.caixa((0, .05, -.10), (.026, .06, .09), s['P'], ch=.015); d.caixa((0, -.045, .22), (.012, .012, .26), s['M'], metal=.8, nivel=1.)
    for q in (-1, 1):
        for k in range(2 if v in 'cd' else 1):
            z = .44 - .12 * k; P = [(.02, z), (.16 * e, z + .02), (.30 * e, z - .04), (.38 * e, z - .13)]; [d.cil((q * a[0], -.02, a[1]), (q * b[0], -.02, b[1]), .024 - .004 * i, .020 - .004 * i, s['L'], n=6, metal=.8, brilho=s['br']) for i, (a, b) in enumerate(zip(P, P[1:]))]; d.cil((q * .38 * e, -.03, z - .13), (0, -.05, .10), .003, .003, '#efe6d0' if v not in 'cfh' else s['G'], n=4, brilho=.8 if v in 'cfh' else 0)
        v in 'efh' and [esp_(d, (q * .16 * e * i, -.02, .46), (q * .18 * e * i, -.02, .58), .018, s, 'L2') for i in (1, 2)]
    d.cil((0, -.06, .10), (0, -.06, .58), .008, .008, '#c9a46a', n=5); d.cristal((0, -.06, .56), (0, -.06, .68), .02, s['L'], metal=.8); v == 'g' and asa(d, .44, s, .9); gem(d, (0, -.05, .36), (0, -.10, .36), .024, s); d.caixa((0, 0, .44), (.05, .05, .03), s['M'], metal=.8, nivel=1., ch=.01)
def maca(d, v, s):
    haste(d, -.28, .46, .020, s); pomo(d, -.28, s); R = dict(a=.085, b=.09, c=.11, d=.125, e=.10, f=.105, g=.10, h=.10)[v]; z = .56
    if v in 'ade': d.pedra((0, 0, z), (R, R, R), s['L'], det=3, achata=1, metal=.8 if v != 'e' else 0); [esp_(d, tuple(np.array(p) * R * .8 + (0, 0, z)), tuple(np.array(p) * R * 1.75 + (0, 0, z)), .028, s, 'L2') for p in [(C(i * 2.4) * math.sqrt(1 - (1 - 2 * (i + .5) / 12) ** 2), S(i * 2.4) * math.sqrt(1 - (1 - 2 * (i + .5) / 12) ** 2), 1 - 2 * (i + .5) / 12) for i in range(12)]]
    elif v == 'h': [d.cristal((0, 0, z - .06), (C(i * T2 / 6) * .13, S(i * T2 / 6) * .13, z + .12), .045, s['L'], brilho=.5) for i in range(6)]; d.cristal((0, 0, z - .1), (0, 0, z + .24), .06, s['G'], brilho=.8)
    else: [d.caixa((C(i * T2 / 6) * R * .75, S(i * T2 / 6) * R * .75, z), (R * .55, .012, R * 1.05), s['L'], metal=.8, ch=.01, R=rot(0, 0, math.degrees(i * T2 / 6))) for i in range(6)]; d.torno([(.03, z - .13), (.05, z - .08), (.05, z + .08), (.02, z + .15)], s['M'], metal=.8, nivel=1.); gem(d, (0, 0, z + .12), (0, 0, z + .26), .04, s)
    d.torno([(.02, .40), (.038, .43), (.02, .46)], s['M'], metal=.8, nivel=1.); v == 'g' and asa(d, z + .02, s, 1.); orna(d, v, -.1, .35, s, .018)
def bastao(d, v, s):
    haste(d, -.85, .85, .021, s)
    for q in (-1, 1):
        z = lambda t: q * t
        d.cil((0, 0, z(.62)), (0, 0, z(.86)), .029, .029, s['L'] if v != 'a' else s['M'], n=8, metal=.8, brilho=s['br']); d.cil((0, 0, z(.60)), (0, 0, z(.64)), .036, .036, s['M'], n=8, metal=.8, nivel=1.)
        if v == 'b': d.pedra((0, 0, z(.90)), (.05, .05, .05), s['M'], det=2, metal=.8, nivel=1.)
        if v == 'c': [d.cristal((C(i * T2 / 4) * .03, S(i * T2 / 4) * .03, z(.70 + .06 * i)), (C(i * T2 / 4) * .09, S(i * T2 / 4) * .09, z(.76 + .06 * i)), .02, s['G'], brilho=.9) for i in range(4)]
        if v == 'd': lam2 = [esp_(d, (0, 0, z(.84)), (0, 0, z(1.10)), .035, s)]
        if v == 'e': d.pedra((0, 0, z(.92)), (.06, .06, .065), s['L'], det=2); [esp_(d, (k * .04, 0, z(.92)), (k * .13, 0, z(1.0)), .02, s, 'L2') for k in (-1, 1)]
        if v == 'f': [d.cristal((0, 0, z(.80)), (C(i * T2 / 5) * .07, S(i * T2 / 5) * .07, z(1.02)), .03, '#ff8a2a', brilho=1.) for i in range(5)]
        if v == 'g': [d.cristal((k * .02, 0, z(.80)), (k * .16, 0, z(.94)), .026, s['L']) for k in (-1, 1)]; gem(d, (0, 0, z(.86)), (0, 0, z(1.02)), .035, s)
        if v == 'h': d.cristal((0, 0, z(.82)), (0, 0, z(1.12)), .045, s['L'], brilho=.6)
def luvas(d, v, s):
    d.caixa((0, 0, .02), (.062, .075, .085), s['P'], ch=.03); d.caixa((0, -.02, .09), (.070, .085, .035), s['L'], metal=.8 if s['br'] == 0 else .2, brilho=s['br'], ch=.02); d.torno([(.07, -.14), (.085, -.12), (.075, -.05)], s['M'], metal=.8, nivel=1., n=10)
    n = dict(a=0, b=3, c=3, d=4, e=3, f=3, g=3, h=4)[v]; L = dict(a=0, b=.10, c=.30, d=.12, e=.34, f=.18, g=.13, h=.22)[v]; [esp_(d, (0, -.06 + .12 * i / max(1, n - 1), .11), (.02 if v in 'ce' else 0, -.075 + .15 * i / max(1, n - 1), .11 + L), .02 if v in 'ce' else .028, s, 'L' if v != 'f' else 'G') for i in range(n)]
    v == 'a' and [d.pedra((0, -.06 + .04 * i, .125), (.02, .02, .02), s['M'], det=1, metal=.8, nivel=1.) for i in range(4)]; gem(d, (.055, -.0, .05), (.10, 0, .05), .026, s); v == 'g' and [d.cristal((.05, 0, -.10), (.13, .05 * k, -.24), .025, s['L']) for k in (-1, 0, 1)]
def foice(d, v, s):
    haste(d, -.72, .84, .021, s); pomo(d, -.72, s); d.caixa((0, 0, .80), (.036, .036, .06), s['M'], metal=.8, nivel=1., ch=.01); e = dict(a=.85, b=1., c=1.2, d=1.15, e=1.05, f=1.15, g=1.05, h=1.15)[v]
    for q in ((1, -1) if v in 'dg' else (1,)):
        n = 9; V = []; k = e if q > 0 else e * .5
        for i in range(n + 1): t = i / n; a = 1.35 - 1.75 * t; cx, cz = .02 + (C(a) - C(1.35)) * .0 + .62 * k * t, .80 + .22 * k * S(min(1, t * 1.6) * 1.57) - .34 * k * t * t; w = .085 * k * (1 - t) ** .7 + .004; V += [(q * cx, -.010 * (1 - t), cz - w), (q * cx, .010 * (1 - t), cz - w), (q * cx, .013 * (1 - t), cz + w * .5), (q * cx, -.013 * (1 - t), cz + w * .5)]
        F = [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j)[::1 if q > 0 else -1] for i in range(n) for j in range(4)] + [(3, 2, 1, 0)[::q]]; d._por(V, F, s['L'], metal=.8 if s['br'] == 0 else .2, brilho=s['br'], var=0); d.C[-1][::4] = np.clip(d.C[-1][::4] * 1.35, 0, 1); d.C[-1][1::4] = np.clip(d.C[-1][1::4] * 1.35, 0, 1)
    v in 'ce' and [esp_(d, (.12 + .13 * i, 0, 1.0 - .03 * i * i), (.10 + .13 * i, 0, 1.14 - .04 * i * i), .022, s, 'L2') for i in range(3)]; v == 'f' and [d.cristal((.10 + .10 * i, 0, .93 - .02 * i * i), (.14 + .10 * i, 0, 1.06 - .03 * i * i), .022, '#ff8a2a', brilho=1.) for i in range(4)]; gem(d, (0, -.03, .80), (0, -.08, .80), .026, s); orna(d, v, .1, .6, s, .018)
def boleadeira(d, v, s):
    cabo(d, -.06, .06, .018, s['P'], faixa=False); R = dict(a=.06, b=.065, c=.075, d=.08, e=.07, f=.075, g=.068, h=.07)[v]
    for i in range(3 if v != 'd' else 4):
        a = i * T2 / 3 + .4; p = np.array([C(a) * .10, S(a) * .10, .40 + .10 * i]); m = np.array([C(a) * .07, S(a) * .07, .22]); d.cil((0, 0, .05), tuple(m), .009, .009, '#8a6a42', n=5); d.cil(tuple(m), tuple(p), .009, .009, '#8a6a42', n=5)
        if v == 'h': d.cristal(tuple(p - (0, 0, .08)), tuple(p + (0, 0, .10)), R, s['L'], brilho=.6)
        else: d.pedra(tuple(p), (R, R, R), s['L'] if v != 'f' else '#ff7a1e', det=3, achata=1, metal=.6 if v not in 'e' else 0, brilho=.9 if v == 'f' else 0); d.cil(tuple(p - (0, 0, .012)), tuple(p + (0, 0, .012)), R * 1.08, R * 1.08, s['M'], n=10, metal=.8, nivel=1.)
        v in 'cde' and [esp_(d, tuple(p + (C(b) * R * .8, S(b) * R * .8, 0)), tuple(p + (C(b) * R * 1.7, S(b) * R * 1.7, 0)), .02, s, 'L2' if v != 'c' else 'G') for b in (0, 1.57, 3.14, 4.71)]
# ---- mão esquerda
def tocha(d): cabo(d, -.16, .20, .02); d.torno([(.03, .18), (.06, .22), (.07, .28), (.05, .28)], FE2, metal=.8, n=10); [d.cristal((C(i * 1.3) * .03, S(i * 1.3) * .03, .25), (C(i * 1.3) * .045, S(i * 1.3) * .045, .44 + .05 * (i % 3)), .035, ['#ff7a1e', '#ffc04a'][i % 2], brilho=1.) for i in range(6)]
def grimorio(d): d.caixa((0, -.05, .05), (.13, .035, .17), '#5a2a3a', ch=.01); d.caixa((.01, -.05, .05), (.125, .026, .155), '#efe6cc'); d.caixa((0, -.088, .05), (.05, .006, .06), LAT, metal=.8, nivel=1.); d.cristal((0, -.09, .05), (0, -.12, .05), .03, '#b06aff', brilho=1.); [d.caixa((s * .11, -.05, z), (.025, .04, .025), LAT, metal=.8, nivel=1.) for s in (-1, 1) for z in (-.09, .19)]
def orbe(d): d.torno([(.004, .06), (.07, .10), (.10, .17), (.07, .24), (.004, .28)], '#7fd8ff', brilho=.9, n=14); [d.cil((C(a) * .03, S(a) * .03, -.03), (C(a) * .10, S(a) * .10, .13), .014, .010, LAT, n=6, metal=.8, nivel=1.) for a in (0, 1.57, 3.14, 4.71)]; d.torno([(.02, -.08), (.045, -.04), (.02, -.01)], LAT, metal=.8, nivel=1.)
def totem_m(d): cabo(d, -.20, .16, .02); d.pedra((0, 0, .24), (.075, .07, .09), '#8a5c38', det=2, achata=1); [d.pedra((x, -.065, .26), (.018, .015, .02), '#9dff6a', brilho=1., det=1) for x in (-.03, .03)]; [d.cristal((s * .05, 0, .28), (s * (.10 + .03 * i), 0, .42 + .04 * i), .022, ['#d8443a', '#e4d3ae', '#3f7a86'][i]) for s in (-1, 1) for i in range(3)]
def chifre(d): P = [(-.12, .02), (-.02, -.02), (.09, .03), (.16, .14), (.17, .27)]; [d.cil((0, a[0], a[1]), (0, b[0], b[1]), .075 - .016 * i, .060 - .016 * i, '#e0d0b0', n=9) for i, (a, b) in enumerate(zip(P, P[1:]))]; d.torno([(.062, 0), (.085, .01), (.085, .035), (.065, .045)], LAT, metal=.8, nivel=1., n=12)
def lanterna(d): d.cil((0, 0, .02), (0, 0, -.06), .008, .008, FE2, n=5); d.caixa((0, 0, -.09), (.055, .055, .015), FE2, metal=.8); d.caixa((0, 0, -.18), (.042, .042, .07), '#ffe07a', brilho=1., var=0); [d.caixa((x, y, -.18), (.008, .008, .08), LAT, metal=.8, nivel=1.) for x in (-.05, .05) for y in (-.05, .05)]; d.caixa((0, 0, -.27), (.06, .06, .015), FE2, metal=.8)
def amuleto(d): [d.cil((0, C(i * T2 / 14) * .10, .05 + S(i * T2 / 14) * .10), (0, C((i + 1) * T2 / 14) * .10, .05 + S((i + 1) * T2 / 14) * .10), .012, .012, '#8a6a42', n=5) for i in range(14)]; [d.cristal((0, -.09 + .06 * i, -.03 - .03 * (1 - abs(i - 1.5) / 1.5)), (0, -.10 + .065 * i, -.14 - .04 * (1 - abs(i - 1.5) / 1.5)), .018, '#e0d6bd') for i in range(4)]; d.cristal((0, 0, -.05), (0, 0, -.16), .03, '#ff4a5a', brilho=.9)
def broquel(d): n = 14; d.torno([(.004, 0), (.18, 0)], FE2); [d.cil((C(i * T2 / n) * .20, -.02, S(i * T2 / n) * .20), (C((i + 1) * T2 / n) * .20, -.02, S((i + 1) * T2 / n) * .20), .02, .02, FE, n=6, metal=.9) for i in range(n)]; d.pedra((0, -.02, 0), (.19, .03, .19), '#7a4a2a', det=3, achata=1, irr=.01); d.cristal((0, -.04, 0), (0, -.20, 0), .05, LAT, metal=.8, nivel=1.)
def espelho(d): d.pedra((0, -.02, .02), (.16, .02, .22), '#cfeaff', det=3, achata=1, irr=.0, brilho=.5); n = 16; [d.cil((C(i * T2 / n) * .17, -.02, .02 + S(i * T2 / n) * .23), (C((i + 1) * T2 / n) * .17, -.02, .02 + S((i + 1) * T2 / n) * .23), .022, .022, LAT, n=6, metal=.8, nivel=1.) for i in range(n)]
MAO2 = dict(tocha=tocha, grimorio=grimorio, orbe=orbe, totem=totem_m, chifre=chifre, lanterna=lanterna, amuleto=amuleto, broquel=broquel, espelho=espelho)
LIN = dict(espada=espada, machado=machado, martelo=martelo, adagas=adagas, arco=arco, lanca=lanca, besta=besta, maca=maca, bastao=bastao, luvas=luvas, foice=foice, boleadeira=boleadeira)
for l, f in LIN.items():
    for v in ('defgh' if l in ('espada', 'machado', 'martelo', 'adagas', 'arco') else 'abcdefgh'): A.FAZ[f'{l}_{v}'] = lambda d, f=f, v=v: f(d, v, EST[v])
for el in COREL:
    for v in ('defgh' if el in ('fogo', 'gelo', 'raio', 'vida') else 'abcdefgh'): A.FAZ[f'{el}_{v}'] = lambda d, el=el, v=v: cajado(d, v, EST[v], el)
for n, f in MAO2.items(): A.FAZ['mao_' + n] = f
NOVAS = [f'{l}_{v}' for l in LIN for v in ('defgh' if l in ('espada', 'machado', 'martelo', 'adagas', 'arco') else 'abcdefgh')] + [f'{e}_{v}' for e in COREL for v in ('defgh' if e in ('fogo', 'gelo', 'raio', 'vida') else 'abcdefgh')] + ['mao_' + n for n in MAO2]
if __name__ == '__main__':
    limpar(); L = sys.argv[3].split(',') if len(sys.argv) > 3 else NOVAS; print(len(L)); X = 22
    for i, n in enumerate(L):
        try: o = vira_objeto(A.feito(n), chao=False, ao=.5)
        except Exception as e: print('ERRO', n, repr(e)[:200], flush=True); continue
        sys.argv[1] != '-' and exportar(f'{sys.argv[1]}/arma_{n}.glb', [o]); o.location = ((i % X) * .75, 0, -(i // X) * 2.05)
    if sys.argv[2] != '-': foto(sys.argv[2], (X * .375 - .4, 0, -(len(L) // X) * 1.0), 40, 8, 4, 1900, 1500, 12, orto=17.5)
    print('ok', flush=True); os._exit(0)
