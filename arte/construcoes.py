"""Cidade de Porto Ipê, acampamentos e oficinas."""
from oficina import *
from natureza import copa, tronco, coluna
S, C, T2 = math.sin, math.cos, math.tau
PED, PED2, REB, MAD, MAD2, TEL, TELA, OURO, FER = '#a39a8c', '#857d72', '#e4d3ae', '#6b4429', '#8a5c38', '#a9604a', '#3f6a86', '#cfa044', '#7c8693'
def alvenaria(d, x0, x1, y0, y1, z0, z1, cor=PED, bl=(.5, .28), esp=.16, faces='FTED'):
    """Parede de blocos soltos em volta de um retângulo."""
    n = max(int((z1 - z0) / bl[1]), 1); h = (z1 - z0) / n
    for f in faces:
        a0, a1 = (x0, x1) if f in 'FT' else (y0, y1); m = max(int((a1 - a0) / bl[0]), 1); w = (a1 - a0) / m
        for i in range(n):
            for j in range(m + i % 2):
                u = a0 + (j + .5 - .5 * (i % 2)) * w; hw = w * .485
                if i % 2 and j in (0, m): u += w * .25 * (1 if j == 0 else -1); hw *= .5
                r = d.rng.normal(0, .012); q = esp / 2 + r; z = z0 + (i + .5) * h
                c = {'F': (u, y0 + esp / 2 - r, z), 'T': (u, y1 - esp / 2 + r, z), 'E': (x0 + esp / 2 - r, u, z), 'D': (x1 - esp / 2 + r, u, z)}[f]; s = (hw, q, h * .485) if f in 'FT' else (q, hw, h * .485); d.caixa(c, s, cor, ch=.03, var=.07)
def porta(d, x, y, z, l=.55, h=1.15, dir=-1, cor=MAD2, eixo='x'):
    def p(u, v): return (x + u, y + dir * v) if eixo == 'x' else (x + dir * v, y + u)
    def b(u, v, zz, su, sv, sz, c, **k): q = p(u, v); d.caixa((*q, zz), (su, sv, sz) if eixo == 'x' else (sv, su, sz), c, **k)
    for i in range(4): b(-l * .75 + i * l * .5, .04, z + h, l * .235, .04, h, cor, var=.09)
    for zz in (.45, 1.65): b(0, .09, z + zz * h / 1.05, l * .95, .015, .05, '#3a3a42', metal=.7)
    b(l * .6, .12, z + h, .04, .04, .06, OURO, metal=.8)
    for s in (-1, 1): b(s * (l + .1), .06, z + h + .05, .10, .10, h + .08, MAD)
    b(0, .07, z + 2 * h + .16, l + .28, .13, .11, MAD); b(0, .28, z - .02, l + .2, .28, .08, PED2)
def janela(d, x, y, z, dir=-1, eixo='x', l=.36, h=.42, flor=True):
    def b(u, v, zz, su, sv, sz, c, **k): q = (x + u, y + dir * v) if eixo == 'x' else (x + dir * v, y + u); d.caixa((*q, zz), (su, sv, sz) if eixo == 'x' else (sv, su, sz), c, **k)
    b(0, .02, z, l, .03, h, '#ffcf7a', brilho=.75, var=0); b(0, .06, z, .025, .03, h, MAD); b(0, .06, z, l, .03, .025, MAD)
    for s in (-1, 1): b(s * (l + .05), .06, z, .06, .07, h + .08, MAD); b(s * (l + .30), .07, z, .19, .03, h, TELA, var=.05); b(s * (l + .30), .105, z + .2, .17, .012, .03, '#2f5068'); b(s * (l + .30), .105, z - .2, .17, .012, .03, '#2f5068')
    b(0, .07, z + h + .07, l + .13, .09, .06, MAD); b(0, .09, z - h - .06, l + .13, .12, .05, MAD)
    if flor:
        b(0, .20, z - h - .02, l, .10, .09, MAD2)
        for i in range(7): u = -l + i * l / 3; q = (x + u, y + dir * .2) if eixo == 'x' else (x + dir * .2, y + u); d.pedra((*q, z - h + .12), (.09, .09, .08), ['#e8a91e', '#e85a7a', '#5a8a35'][i % 3], det=1)
def enxaimel(d, x0, x1, y0, y1, z0, z1, vaos=3, reb=REB):
    d.caixa(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2 - .04, (y1 - y0) / 2 - .04, (z1 - z0) / 2), reb, var=.02)
    for y, o in ((y0, -1), (y1, 1)):
        for z in (z0 + .07, z1 - .07): d.viga((x0 - .06, y, z), (x1 + .06, y, z), .16, MAD)
        for i in range(vaos + 1): x = x0 + (x1 - x0) * i / vaos; d.viga((x, y, z0), (x, y, z1), .15, MAD)
        for i in (0, vaos - 1): a, b = x0 + (x1 - x0) * i / vaos, x0 + (x1 - x0) * (i + 1) / vaos; d.viga((a, y, z0 + .1) if i else (b, y, z0 + .1), (b, y, z1 - .1) if i else (a, y, z1 - .1), .11, MAD)
    for x in (x0, x1):
        for z in (z0 + .07, z1 - .07): d.viga((x, y0 - .06, z), (x, y1 + .06, z), .16, MAD)
        d.viga((x, (y0 + y1) / 2, z0), (x, (y0 + y1) / 2, z1), .13, MAD)
def empena(d, x0, x1, y0, y1, z0, z1, eixo='x', cor=REB):
    """Triângulo da parede sob o telhado."""
    for s in (0, 1):
        if eixo == 'x':
            x = (x0, x1)[s]; b = [(x, y0, z0), (x, y1, z0), (x, (y0 + y1) / 2, z1)]; t = [(x0 + .1 if s == 0 else x1 - .1, p[1], p[2]) for p in b]
        else:
            y = (y0, y1)[s]; b = [(x0, y, z0), (x1, y, z0), ((x0 + x1) / 2, y, z1)]; t = [(p[0], y0 + .1 if s == 0 else y1 - .1, p[2]) for p in b]
        d._por(b, [(0, 1, 2), (2, 1, 0)], cor, var=.02); d.viga(b[0], b[2], .13, MAD); d.viga(b[1], b[2], .13, MAD); m = (np.array(b[0]) + b[1]) / 2; d.viga(tuple(m), b[2], .12, MAD)
def chamine(d, x, y, z0, z1): 
    n = int((z1 - z0) / .24)
    for i in range(n): d.caixa((x, y, z0 + .12 + i * .24), (.27 - .01 * (i % 2), .27 - .01 * ((i + 1) % 2), .115), PED2, ch=.03, var=.07)
    d.caixa((x, y, z1), (.34, .34, .07), PED); d.caixa((x, y, z1 + .1), (.15, .15, .05), '#2a2522')
def lampiao(d, x, y, z, br=1.): d.caixa((x, y, z), (.08, .08, .11), '#ffc65a', brilho=br, var=0); d.caixa((x, y, z + .15), (.12, .12, .035), '#33333b', metal=.6); d.caixa((x, y, z - .13), (.10, .10, .025), '#33333b', metal=.6); [d.viga((x + a * .09, y + b * .09, z - .12), (x + a * .09, y + b * .09, z + .14), .022, '#33333b') for a in (-1, 1) for b in (-1, 1)]
def barril(d, x, y, z=0, e=1.): d.torno([(.24 * e, 0), (.30 * e, .2 * e), (.30 * e, .5 * e), (.24 * e, .7 * e)], MAD2, c=(x, y, z), n=11); [d.cil((x, y, z + q * e), (x, y, z + (q + .06) * e), .318 * e, .318 * e, '#4a4a52', n=11, metal=.7) for q in (.13, .5)]; d.cil((x, y, z + .69 * e), (x, y, z + .71 * e), .21 * e, .21 * e, '#a57a4c', n=11)
def caixote(d, x, y, z=0, e=.32, r=0):
    R = rot(0, 0, r); c = np.array([x, y, z + e]); d.caixa(c, (e * .92,) * 3, MAD2, R=R)
    for a in (-1, 1):
        for b in (-1, 1): d.caixa(c + R @ np.array([a * e * .88, b * e * .88, 0]), (e * .13, e * .13, e), MAD, R=R); d.caixa(c + R @ np.array([0, a * e * .88, b * e * .88]), (e, e * .13, e * .13), MAD, R=R); d.caixa(c + R @ np.array([a * e * .88, 0, b * e * .88]), (e * .13, e, e * .13), MAD, R=R)
def placa(d, x, y, z, cor, sim, dir=-1):
    """Placa pendurada com símbolo (feito em relevo)."""
    d.viga((x, y, z + .62), (x, y + dir * 1.0, z + .62), .08, MAD); [d.viga((x, y + dir * k, z + .6), (x, y + dir * k, z + .45), .02, '#33333b') for k in (.35, .85)]; d.caixa((x, y + dir * .6, z + .1), (.04, .36, .35), cor); d.caixa((x, y + dir * .6, z + .1), (.03, .40, .39), OURO, metal=.8)
    for s in (-1, 1):
        for (a, b, w) in sim: d.viga((x + s * .06, y + dir * (.6 + a[0]), z + .1 + a[1]), (x + s * .06, y + dir * (.6 + b[0]), z + .1 + b[1]), w, '#f4e6c0', .03)
def casa(d, larg=4.4, prof=3.6, and_=2, tel=TEL, reb=REB):
    w, p = larg / 2, prof / 2; alvenaria(d, -w, w, -p, p, -.4, .55); alvenaria(d, -w + .02, w - .02, -p + .02, p - .02, .55, 2.35, '#c9bca4', (.7, .36)); porta(d, -w * .42, -p, .1); janela(d, w * .45, -p, 1.45); janela(d, w, 0, 1.45, 1, 'y'); janela(d, -w, 0, 1.45, -1, 'y'); z = 2.35
    if and_ > 1:
        b = .28; enxaimel(d, -w - b, w + b, -p - b, p + b, 2.4, 4.4, 4, reb); [d.viga((x, -p - b - .05, 2.35), (x, -p + .1, 2.35), .13, MAD) for x in np.linspace(-w, w, 6)]; [janela(d, x, -p - b - .02, 3.4) for x in (-w * .5, w * .5)]; janela(d, w + b + .02, .75, 3.4, 1, 'y', flor=False); janela(d, -w - b - .02, -.75, 3.4, -1, 'y', flor=False); z = 4.4; w += b; p += b
    empena(d, -w, w, -p, p, z, z + p * 1.02, 'x', reb); d.telhado(-w, w, -p, p, z, z + p * 1.05, tel, linhas=8, sobra=.32, passo=.42); chamine(d, w * .55, p * .45, z + .2, z + p * 1.05 + .75); lampiao(d, -w * .42 + .95, -prof / 2 - .22, 1.9); barril(d, larg / 2 - .3, -prof / 2 - .45)
def casa_torre(d): 
    casa(d, 4.6, 4.0, 2, '#4f7a96'); n = 8
    for i in range(12): a0 = i * .39; [d.caixa((2.3 + C(j * T2 / n + a0) * .98, -1.9 + S(j * T2 / n + a0) * .98, .2 + i * .45), (.36, .16, .215), '#c9bca4', R=rot(0, 0, math.degrees(j * T2 / n + a0) + 90), ch=.03, var=.06) for j in range(n)]
    for i in range(7): t = i / 7; [d.caixa((2.3 + C(j * T2 / 12 + i * .26) * (1.42 - t * 1.32), -1.9 + S(j * T2 / 12 + i * .26) * (1.42 - t * 1.32), 5.5 + t * 2.1), (.36 * (1 - t * .75), .24, .035), '#4f7a96', R=rot(0, 0, math.degrees(j * T2 / 12 + i * .26) + 90) @ rot(60), ch=0, var=.08) for j in range(12)]
    d.torno([(1.3, 5.35), (.02, 7.7)], '#33485a', c=(2.3, -1.9, 0), n=12); d.torno([(.52, 7.05), (.03, 7.95)], '#4f7a96', c=(2.3, -1.9, 0), n=12); d.cil((2.3, -1.9, 7.6), (2.3, -1.9, 8.2), .04, .02, OURO, metal=.8); janela(d, 2.3, -2.92, 3.6, flor=False); d._por([(2.3, -1.9, 8.15), (2.3, -1.9, 7.85), (3.0, -1.8, 8.0)], [(0, 1, 2), (2, 1, 0)], '#d8443a')
def telheiro(d, w, p, h, cor, linhas=6, post=MAD):
    for x in (-w, w):
        for y in (-p, p): d.viga((x, y, -.1), (x, y, h), .24, post); d.caixa((x, y, .1), (.2, .2, .16), PED2); d.viga((x, y * .98, h - .75), (x - .6 * np.sign(x), y * .98, h - .05), .12, post)
    for y in (-p, p): d.viga((-w - .15, y, h), (w + .15, y, h), .2, post)
    empena(d, -w, w, -p, p, h, h + p * .8, 'x', '#8a6a4c'); d.telhado(-w, w, -p, p, h + .05, h + p * .82, cor, linhas=linhas, sobra=.4, passo=.45)
def fogo(d, x, y, z, e=1.): [d.cristal((x + C(i * 1.3) * .12 * e, y + S(i * 1.3) * .12 * e, z), (x + C(i * 1.3) * .16 * e, y + S(i * 1.3) * .16 * e, z + (.55 - .06 * i) * e), .13 * e, c, brilho=1.) for i, c in enumerate(('#ff8a2a', '#ffb52a', '#ff6a1e', '#ffd34a', '#ff7a24'))]
def forja(d):
    d.caixa((0, 0, .0), (3.0, 2.3, .12), PED2); telheiro(d, 2.7, 2.0, 2.9, '#55463f'); alvenaria(d, .6, 2.5, .4, 2.0, .1, 1.2); d.caixa((1.55, 1.2, 1.2), (.85, .7, .08), '#2a2522'); d.pedra((1.55, 1.2, 1.28), (.65, .5, .12), '#ff7a24', brilho=1.); fogo(d, 1.55, 1.2, 1.3, .9); chamine(d, 1.55, 1.75, 1.2, 5.4)
    d.caixa((-.7, -.4, .35), (.26, .26, .3), MAD); d.caixa((-.7, -.4, .74), (.30, .17, .09), FER, metal=.8); d.caixa((-.7, -.4, .90), (.44, .20, .09), FER, metal=.8); d.cil((-1.12, -.4, .90), (-1.5, -.4, .93), .11, .02, FER, metal=.8, n=8); d.caixa((-.65, -.4, 1.0), (.3, .035, .015), '#ff9a3c', brilho=.8)
    barril(d, -2.1, 1.3); caixote(d, -1.3, 1.5, .1, .34, 14); [d.viga((-2.4 + .22 * i, 1.92, .4), (-2.4 + .22 * i, 1.92, 1.8), .05, FER, metal=.8) for i in range(5)]; d.caixa((-2.0, 1.95, 1.1), (.65, .05, .08), MAD); placa(d, 2.75, -2.0, 1.9, '#8e2f2a', [((-.16, -.18), (.12, .12), .07), ((.0, .20), (.22, .02), .13)])
def fornalha(d):
    d.caixa((0, 0, .02), (2.2, 2.0, .12), PED2)
    for i in range(11): r = 1.35 - .065 * i; n = 12; [d.caixa((C((j + .5 * (i % 2)) * T2 / n) * r, .2 + S((j + .5 * (i % 2)) * T2 / n) * r, .28 + i * .30), (r * .255, .17, .145), '#9c6a52', R=rot(0, 0, math.degrees((j + .5 * (i % 2)) * T2 / n) + 90), ch=.035, var=.09) for j in range(n) if not (i < 3 and abs(((j + .5 * (i % 2)) / n - .75)) < .07)]
    d.torno([(1.15, .1), (.6, 3.4)], '#3a2a24', c=(0, .2, 0), n=12); d.caixa((0, -1.05, .62), (.36, .12, .44), '#ff8a2a', brilho=1.); d.caixa((0, -1.2, 1.15), (.55, .2, .12), PED2); [d.caixa((s * .5, -1.2, .6), (.11, .2, .5), PED2) for s in (1, -1)]; [d.cil((0, .2, z), (0, .2, z + .12), r, r, '#4a4a52', n=16, metal=.7) for z, r in ((1.2, 1.36), (2.5, 1.06))]; d.cil((0, .2, 3.45), (0, .2, 3.7), .8, .88, PED2, n=12); d.cil((0, .2, 3.66), (0, .2, 3.72), .6, .6, '#ff7a24', brilho=.9, n=12)
    for i in range(7): d.pedra((1.55 + .25 * (i % 3) - .2, -1.2 + .22 * (i // 3), .25 + .16 * (i // 5)), (.2, .18, .17), '#e2824a' if i % 2 else '#7c7672', metal=.3)
    [d.caixa((-1.65, -1.2 + .2 * i, .2 + .12 * k), (.32, .08, .05), '#d9925a', metal=.8) for i in range(3) for k in range(2)]; placa(d, -1.9, 1.2, 2.0, '#9c6a52', [((-.18, -.1), (.18, -.1), .13), ((-.10, .08), (.10, .08), .13)], 1)
    d.viga((-1.9, 1.2, 0), (-1.9, 1.2, 2.75), .14, MAD)
def serraria(d):
    d.caixa((0, 0, .0), (3.0, 1.9, .1), '#7a6248'); telheiro(d, 2.7, 1.6, 2.8, '#5a7a45'); [d.viga((x, -.3, 0), (x, -.3, .85), .14, MAD) for x in (-1.3, .9)]; d.cil((-1.9, -.3, 1.1), (1.5, -.3, 1.1), .27, .25, '#7a5a40', n=11); d.cil((-1.93, -.3, 1.1), (-1.88, -.3, 1.1), .22, .22, '#e0b880', n=11)
    n = 20; V = [(.1, -.3 + C(i * T2 / n) * (.78 if i % 2 else .66), 1.1 + S(i * T2 / n) * (.78 if i % 2 else .66)) for i in range(n)]; d._por(V + [(.1, -.3, 1.1)], [(i, (i + 1) % n, n) for i in range(n)] + [((i + 1) % n, i, n) for i in range(n)], '#cfd6de', metal=.8); d.cil((-.05, -.3, 1.1), (.25, -.3, 1.1), .12, .12, '#4a4a52', metal=.7)
    [d.caixa((1.9, .9 - .28 * (i % 3), .2 + .1 * (i // 3)), (.9, .125, .042), '#d6a86c', var=.08) for i in range(12)]; [d.cil((-2.4, .7 + .5 * (i % 2) - .25 * (i // 2), .3 + .42 * (i // 2)), (-.6, .7 + .5 * (i % 2) - .25 * (i // 2), .3 + .42 * (i // 2)), .24, .22, '#7a5a40', n=9) for i in range(3)]; placa(d, 2.75, -1.6, 1.8, '#5a7a45', [((-.2, -.16), (.2, .16), .10), ((-.2, .16), (.2, -.16), .10)])
def curtume(d):
    d.caixa((0, 0, .0), (2.8, 1.9, .1), '#7a6248'); telheiro(d, 2.4, 1.6, 2.7, '#a9793f')
    for x, c in ((-1.5, '#c08a55'), (0, '#8d5833'), (1.5, '#d6b083')): [d.viga((x + s * .55, -1.0, 0), (x + s * .55, -.8, 1.9), .10, MAD) for s in (-1, 1)]; d.viga((x - .65, -.8, 1.85), (x + .65, -.8, 1.85), .10, MAD); P = [(-.42, 1.72), (-.15, 1.62), (.15, 1.62), (.42, 1.72), (.30, 1.25), (.42, .55), (.12, .72), (-.12, .72), (-.42, .55), (-.30, 1.25)]; V = [(x + a, -.86 - .1 * (1.8 - z), z) for a, z in P]; V2 = [(v[0], v[1] - .04, v[2]) for v in V]; d._por(V2 + V, [tuple(range(10))[::-1], tuple(range(10, 20))] + [(i, (i + 1) % 10, 10 + (i + 1) % 10, 10 + i) for i in range(10)], c)
    for x in (-1.2, .3): d.torno([(.5, .05), (.58, .7), (.62, .75)], MAD2, c=(x, .7, 0), n=14); d.cil((x, .7, .66), (x, .7, .70), .52, .52, '#a35a2a', n=14)
    [d.cil((1.6, .5 + .3 * i, .25), (2.3, .5 + .3 * i, .25), .15, .15, ('#c08a55', '#8d5833', '#d6b083')[i], n=9) for i in range(3)]; placa(d, 2.45, -1.6, 1.8, '#a9793f', [((-.16, .16), (.16, .16), .10), ((0, .16), (0, -.2), .22)])
def tear(d):
    d.caixa((0, 0, .0), (2.6, 1.9, .1), '#7a6248'); telheiro(d, 2.3, 1.6, 2.7, '#7a4a8a'); [d.viga((x, y, 0), (x, y, 1.9), .13, MAD) for x in (-1.4, .4) for y in (-.6, .3)]; [d.viga((-1.5, y, z), (.5, y, z), .12, MAD) for y, z in ((-.6, .8), (-.6, 1.85), (.3, 1.85), (.3, .8))]; [d.viga((-1.25 + i * .1, -.6, .85), (-1.25 + i * .1, .3, 1.8), .02, '#f4f0e0') for i in range(16)]; d.caixa((-.5, -.5, .95), (.8, .03, .25), '#c0486a', R=rot(-40)); d.caixa((-.5, -.62, .45), (.8, .03, .35), '#c0486a')
    for i, c in enumerate(('#c0486a', '#e8a91e', '#4f8ab0', '#6a9a45', '#f4f0e0', '#7a4a8a')): d.cil((1.0 + .42 * (i % 3), .8, .2 + .3 * (i // 3)), (1.0 + .42 * (i % 3), 1.4, .2 + .3 * (i // 3)), .15, .15, c, n=10)
    d.torno([(.05, .5), (.25, .55), (.05, .6)], MAD2, c=(1.4, -.5, 0)); d.cil((1.4, -.5, 0), (1.4, -.5, 1.1), .03, .03, MAD); d.torno([(.03, .8), (.12, .9), (.03, 1.1)], '#f4f0e0', c=(1.4, -.5, 0)); placa(d, 2.35, -1.6, 1.8, '#7a4a8a', [((-.18, .12), (.18, .12), .07), ((-.18, 0), (.18, 0), .07), ((-.18, -.12), (.18, -.12), .07)])
def cantaria(d):
    d.caixa((0, 0, .0), (2.6, 2.0, .1), PED2); telheiro(d, 2.3, 1.7, 2.7, '#7c8693'); d.caixa((-.6, -.2, .55), (.6, .5, .5), '#d0c8ba', ch=.05); d.caixa((-.6, -.2, 1.25), (.4, .35, .25), '#c4bcae', ch=.12); [d.caixa((1.5 + .02 * i, .8 - .5 * (i % 3), .25 + .3 * (i // 3)), (.42, .22, .14), '#cfc7b8', var=.08) for i in range(9)]; coluna_ = np.eye(4); coluna_[:3, 3] = (-1.8, 1.1, 0); d.T = coluna_; coluna(d, 1.4, '#d0c8ba', False); d.T = np.eye(4)
    [d.pedra((.5 + .3 * i, -1.3, .2), (.24, .2, .2), PED) for i in range(3)]; placa(d, 2.35, -1.7, 1.8, '#5f6a78', [((-.18, -.12), (.18, -.12), .16), ((-.1, .08), (.1, .08), .16)])
def mercado(d):
    d.caixa((0, 0, .02), (5.0, 3.6, .14), '#c9bca4', ch=.05); w, p, h = 4.4, 3.0, 3.6
    for x in (-w, -w / 3, w / 3, w):
        for y in (-p, p): d.caixa((x, y, .35), (.32, .32, .25), PED); d.cil((x, y, .5), (x, y, h - .2), .21, .19, '#d9cdb6', n=10); d.caixa((x, y, h - .1), (.32, .32, .12), PED)
    for y in (-p, p): d.viga((-w - .3, y, h + .12), (w + .3, y, h + .12), .3, MAD)
    for x in (-w, w): d.viga((x, -p, h + .12), (x, p, h + .12), .3, MAD)
    empena(d, -w, w, -p, p, h + .25, h + 2.6, 'x'); d.telhado(-w, w, -p, p, h + .25, h + 2.7, '#3f7a86', linhas=10, sobra=.5, passo=.5)
    for i, x in enumerate((-2.9, 0, 2.9)):
        d.caixa((x, -.6, .75), (1.0, .45, .08), MAD2); [d.viga((x + a, -.6 + b, .1), (x + a, -.6 + b, .7), .1, MAD) for a in (-.85, .85) for b in (-.35, .35)]
        for k in range(12): d.pedra((x - .75 + .28 * (k % 6), -.78 + .32 * (k // 6), .93), .11, (('#d8443a', '#e8a91e'), ('#7fd8ff', '#c79bff'), ('#c08a55', '#8a9aa8'))[i][k % 2], det=1)
    barril(d, 3.9, 2.2, .1); caixote(d, -3.6, 2.1, .14, .4, 10); caixote(d, -3.55, 2.1, .94, .28, 30); caixote(d, -2.7, 2.2, .14, .33, -8)
    for x in (-w * .66, w * .66): d._por([(x - .5, -p - .22, h + .1), (x + .5, -p - .22, h + .1), (x + .5, -p - .24, h - 1.2), (x, -p - .24, h - 1.65), (x - .5, -p - .24, h - 1.2)], [(4, 3, 2, 1, 0), (0, 1, 2, 3, 4)], '#c0392f'); d.torno([(.02, -.03), (.24, 0), (.02, .03)], OURO, metal=.8, c=(0, 0, 0), n=12) if False else d.pedra((x, -p - .26, h - .65), (.24, .04, .24), OURO, metal=.8, irr=.02, det=5, achata=1)
def banco(d):
    alvenaria(d, -2.8, 2.8, -2.2, 2.2, -.4, .6, PED2, (.8, .34), .2); d.caixa((0, 0, 2.0), (2.6, 2.0, 1.5), '#d9cdb6'); [d.caixa((0, 0, z), (2.72, 2.12, .10), PED) for z in (.65, 3.45, 3.75)]
    for x in (-2.1, -1.0, 1.0, 2.1): d.caixa((x, -2.35, .72), (.27, .27, .12), PED); d.cil((x, -2.35, .8), (x, -2.35, 3.3), .2, .17, '#efe5d0', n=12); d.caixa((x, -2.35, 3.4), (.27, .27, .12), PED)
    d.caixa((0, -2.3, 3.65), (2.8, .5, .14), PED); empena(d, -2.75, 2.75, -2.7, 2.1, 3.8, 5.2, 'y', '#d9cdb6'); d.telhado(-2.75, 2.75, -2.6, 2.0, 3.8, 5.25, '#5a6b46', linhas=7, sobra=.25, passo=.45, eixo='y'); porta(d, 0, -2.0, .6, .62, 1.05, cor='#8a5c38'); [d.caixa((0, -2.6 - .3 * i, .42 - .2 * i), (1.3 + .1 * i, .3, .1), PED) for i in range(3)]; d.pedra((0, -2.86, 4.35), (.36, .06, .36), OURO, metal=.85, irr=.01, det=6, achata=1); [lampiao(d, x, -2.75, 2.2) for x in (-1.0, 1.0)]
def estabulo(d):
    d.caixa((0, 0, .0), (3.4, 2.2, .08), '#9a7a4c'); telheiro(d, 3.1, 1.9, 2.8, '#a5713a')
    for x in (-3.1, -1.03, 1.03, 3.1): [d.viga((x, -1.8, z), (x, 1.8, z), .10, MAD2) for z in (.5, .95, 1.4)]; d.viga((x, -1.8, 0), (x, -1.8, 1.6), .16, MAD)
    [d.viga((-3.1, 1.85, z), (3.1, 1.85, z), .10, MAD2) for z in (.5, .95, 1.4)]; [d.cil((-2.6, .9 - .75 * i, .4), (-1.7, .9 - .75 * i, .4), .36, .36, '#d9b45a', n=11) for i in range(2)]; d.caixa((2.05, 1.4, .4), (.8, .25, .2), MAD2); d.caixa((2.05, 1.4, .56), (.72, .18, .03), '#6fb0c8'); placa(d, 3.15, -1.9, 1.9, '#5a3420', [((-.14, .16), (-.16, -.12), .08), ((.14, .16), (.16, -.12), .08), ((-.16, -.14), (.16, -.14), .08)])
def prefeitura(d):
    """Salão da guilda: o prédio alto da praça."""
    casa(d, 6.6, 4.8, 2, '#a83f35'); d.caixa((0, -2.75, 3.4), (1.25, .55, 1.9), REB); enxaimel(d, -1.25, 1.25, -3.3, -2.3, 2.4, 5.4, 2); empena(d, -1.25, 1.25, -3.3, -1.4, 5.4, 6.9, 'y'); d.telhado(-1.25, 1.25, -3.3, -.4, 5.4, 6.9, '#a83f35', linhas=5, sobra=.28, passo=.4, eixo='y'); [d.viga((x, -3.2, -.1), (x, -3.2, 2.4), .22, MAD) for x in (-1.15, 1.15)]; janela(d, 0, -3.32, 4.2)
    for x in (-2.6, 2.6): d._por([(x - .4, -2.86, 4.3), (x + .4, -2.86, 4.3), (x + .4, -2.9, 2.9), (x, -2.9, 2.5), (x - .4, -2.9, 2.9)], [(4, 3, 2, 1, 0), (0, 1, 2, 3, 4)], '#e8a91e')
def muralha(d, L=8., h=3.4):
    alvenaria(d, -L / 2, L / 2, -.75, .75, -.5, h, '#a89e90', (.95, .42), .3, 'FT'); d.caixa((0, 0, h / 2 - .2), (L / 2, .55, h / 2 + .1), '#6d655b'); d.caixa((0, 0, h + .06), (L / 2, .9, .10), PED2, ch=.03); n = int(L / 1.1); [d.caixa((-L / 2 + (i + .5) * L / n, y, h + .48), (.32, .16, .36), '#a89e90', ch=.05, var=.07) for i in range(n) for y in (-.74, .74)]; [d.pedra((d.rng.uniform(-L / 2, L / 2), -.80, d.rng.uniform(.1, 1.4)), (.35, .08, .25), '#6b8a45') for _ in range(4)]
def torre(d, r=1.75, h=5.4):
    for i in range(int(h / .42)): n = 14; [d.caixa((C((j + .5 * (i % 2)) * T2 / n) * r, S((j + .5 * (i % 2)) * T2 / n) * r, -.2 + i * .42), (r * .218, .2, .205), '#a89e90', R=rot(0, 0, math.degrees((j + .5 * (i % 2)) * T2 / n) + 90), ch=.04, var=.07) for j in range(n)]
    d.cil((0, 0, -.4), (0, 0, h), r * .9, r * .9, '#5d564e', n=14); d.cil((0, 0, h - .2), (0, 0, h + .1), r * 1.05, r * 1.22, PED2, n=14); [d.caixa((C(j * T2 / 10) * r * 1.12, S(j * T2 / 10) * r * 1.12, h + .4), (.28, .15, .34), '#a89e90', R=rot(0, 0, j * 36 + 90), ch=.05) for j in range(10)]
    [d.viga((C(j * T2 / 6) * r * .8, S(j * T2 / 6) * r * .8, h), (C(j * T2 / 6) * r * .8, S(j * T2 / 6) * r * .8, h + 1.7), .14, MAD) for j in range(6)]; z0 = h + 1.6
    for i in range(6): t = i / 6; q = r * 1.45 * (1 - t) + .1; [d.caixa((C(j * T2 / 14 + i * .22) * q, S(j * T2 / 14 + i * .22) * q, z0 + t * 2.0), (.40 * (1 - t * .8), .30, .035), TEL, R=rot(0, 0, math.degrees(j * T2 / 14 + i * .22) + 90) @ rot(43), ch=0, var=.08) for j in range(14)]
    d.torno([(r * 1.3, z0 - .1), (.02, z0 + 2.15)], '#5a2f24', n=14); d.torno([(r * .46, z0 + 1.60), (.03, z0 + 2.45)], TEL, n=12); d.cil((0, 0, z0 + 2.), (0, 0, z0 + 3.), .05, .03, OURO, metal=.8); d._por([(0, 0, z0 + 2.95), (0, 0, z0 + 2.35), (1.1, .15, z0 + 2.65)], [(0, 1, 2), (2, 1, 0)], '#e8a91e')
def portao(d):
    for x in (-3.0, 3.0): M = np.eye(4); M[:3, 3] = (x, 0, 0); d.T = M; torre(d, 1.45, 5.0)
    d.T = np.eye(4); alvenaria(d, -1.8, 1.8, -.8, .8, 3.5, 4.9, '#a89e90', (.8, .42), .3, 'FT'); d.caixa((0, 0, 4.2), (1.8, .55, .7), '#6d655b')
    for i in range(9): a = math.pi * (i + .5) / 9; [d.caixa((C(a) * 1.85, y, 2.4 + S(a) * 1.3), (.24, .16, .30), PED, R=rot(0, -math.degrees(a) + 90, 0), ch=.04) for y in (-.82, .82)]
    [d.caixa((-1.4 + i * .7, y, 5.2), (.24, .16, .32), '#a89e90', ch=.05) for i in range(5) for y in (-.74, .74)]; d._por([(-.8, -.86, 4.75), (.8, -.86, 4.75), (.8, -.9, 3.6), (0, -.9, 3.15), (-.8, -.9, 3.6)], [(4, 3, 2, 1, 0), (0, 1, 2, 3, 4)], '#c0392f'); d.pedra((0, -.93, 4.1), (.36, .05, .36), OURO, metal=.85, irr=.02, det=5, achata=1); [lampiao(d, x, -1.0, 2.6) for x in (-1.75, 1.75)]
def fonte(d):
    d.torno([(2.3, -.1), (2.35, .45), (2.2, .55), (2.0, .55), (1.95, .15)], '#c9c0b0', n=20); d.cil((0, 0, .1), (0, 0, .42), 1.96, 1.96, '#4fb0d8', n=20, brilho=.2); d.torno([(.5, .1), (.35, .6), (.3, 1.3), (.9, 1.55), (1.0, 1.75), (.85, 1.75), (.4, 1.62)], '#c9c0b0', n=16); d.cil((0, 0, 1.6), (0, 0, 1.69), .84, .84, '#4fb0d8', n=16, brilho=.2)
    tronco(d, [(0, 0, 1.5), (.05, 0, 2.2), (-.03, .03, 2.8)], .15, .09, '#b98a3a', raiz=False); [copa(d, c, r, '#e8a91e', 36, .28, '#ffd84a') for c, r in (((0, 0, 3.3), .75), ((.5, .1, 3.0), .45), ((-.48, -.1, 3.05), .45))]
def poco(d):
    for i in range(3): [d.caixa((C((j + .5 * (i % 2)) * T2 / 9) * .75, S((j + .5 * (i % 2)) * T2 / 9) * .75, .1 + i * .28), (.24, .15, .135), PED, R=rot(0, 0, math.degrees((j + .5 * (i % 2)) * T2 / 9) + 90), ch=.04) for j in range(9)]
    d.cil((0, 0, 0), (0, 0, .5), .62, .62, '#2f5a70', n=9); [d.viga((x, 0, 0), (x, 0, 2.0), .15, MAD) for x in (-.8, .8)]; d.cil((-.8, 0, 1.6), (.8, 0, 1.6), .09, .09, MAD2, n=8); d.telhado(-.9, .9, -.6, .6, 1.95, 2.5, TEL, linhas=3, sobra=.15, passo=.35); d.viga((0, 0, 1.55), (0, 0, 1.1), .03, '#d9b45a'); d.torno([(.12, 0), (.16, .25)], MAD2, c=(0, 0, .85))
def tenda(d, cor='#b0402f', cor2='#e4d3ae'):
    n = 10; r = 1.7; P = [(C(j * T2 / n) * r, S(j * T2 / n) * r) for j in range(n)]
    for j in range(n):
        a, b = P[j], P[(j + 1) % n]; c = cor if j % 2 else cor2
        if j == 7: continue
        d._por([(a[0], a[1], 0), (b[0], b[1], 0), (b[0] * .95, b[1] * .95, 1.25), (a[0] * .95, a[1] * .95, 1.25)], [(0, 1, 2, 3), (3, 2, 1, 0)], c)
    for j in range(n): a, b = P[j], P[(j + 1) % n]; c = cor if j % 2 else cor2; d._por([(a[0] * 1.08, a[1] * 1.08, 1.18), (b[0] * 1.08, b[1] * 1.08, 1.18), (0, 0, 2.7)], [(0, 1, 2), (2, 1, 0)], c); d._por([(a[0] * 1.08, a[1] * 1.08, 1.2), (b[0] * 1.08, b[1] * 1.08, 1.2), ((a[0] + b[0]) * .55, (a[1] + b[1]) * .55, .95)], [(0, 1, 2), (2, 1, 0)], OURO)
    d.cil((0, 0, 0), (0, 0, 3.0), .07, .05, MAD); d._por([(0, 0, 3.0), (0, 0, 2.75), (.6, 0, 2.87)], [(0, 1, 2), (2, 1, 0)], cor)
def fogueira(d): [d.pedra((C(i * T2 / 9) * .62, S(i * T2 / 9) * .62, .1), (.17, .15, .14), PED2) for i in range(9)]; [d.cil((C(i * 1.26) * .42, S(i * 1.26) * .42, .06), (0, 0, .5), .07, .05, '#5a3c28', n=6) for i in range(5)]; fogo(d, 0, 0, .15, 1.25)
def totem(d): d.cil((0, 0, 0), (0, 0, 2.6), .22, .18, MAD, n=8); [d.pedra((0, 0, .7 + .8 * i), (.42 - .05 * i, .36, .34), ('#8a5c38', '#b0402f', '#e4d3ae')[i], achata=1, det=3) for i in range(3)]; [d.pedra((s * .15, -.32, .78 + .8 * i), (.07, .05, .06), '#ffb52a', brilho=1.) for s in (1, -1) for i in range(3)]; [d.cristal((s * .2, 0, 2.5), (s * .75, 0, 3.0), .09, '#e2d8bd') for s in (1, -1)]
def paliçada(d): [d.cil((-1.6 + i * .4, d.rng.normal(0, .03), -.1), (-1.6 + i * .4, 0, 1.7 + d.rng.uniform(-.15, .15)), .19, .17, MAD2, n=7) or d.cristal((-1.6 + i * .4, 0, 1.6), (-1.6 + i * .4, 0, 2.15), .17, '#a57a4c', n=7) for i in range(9)]; d.viga((-1.8, -.2, .9), (1.8, -.2, .9), .12, MAD)
def cerca(d): [d.viga((x, 0, -.1), (x, 0, .95), .14, MAD) for x in (-1.0, 1.0)]; [d.viga((-1.1, -.05, z), (1.1, -.05, z + d.rng.normal(0, .03)), .11, MAD2) for z in (.4, .75)]
def poste(d): d.caixa((0, 0, .1), (.18, .18, .14), PED2); d.viga((0, 0, 0), (0, 0, 2.7), .12, '#33333b'); d.viga((0, 0, 2.6), (.5, 0, 2.6), .07, '#33333b'); lampiao(d, .45, 0, 2.3)
def barraca(d, cor='#c0392f'):
    d.caixa((0, 0, .75), (1.2, .5, .07), MAD2); d.caixa((0, -.42, .4), (1.15, .05, .34), MAD); [d.viga((x, y, 0), (x, y, 2.3 if y > 0 else 2.0), .1, MAD) for x in (-1.15, 1.15) for y in (-.5, .55)]
    for i in range(8): x = -1.3 + i * .325; c = cor if i % 2 else '#f0e6cc'; d._por([(x, .65, 2.35), (x + .325, .65, 2.35), (x + .325, -.85, 1.9), (x, -.85, 1.9), (x + .16, -.87, 1.68)], [(3, 2, 1, 0), (0, 1, 2, 3), (4, 2, 3), (3, 2, 4)], c)
    for k in range(14): d.pedra((-1.0 + .3 * (k % 7), -.15 + .32 * (k // 7), .92), .12, ('#e8a91e', '#d8443a', '#6a9a45', '#c79bff')[k % 4], det=1)
def carroca(d): d.caixa((0, 0, .85), (.75, 1.2, .07), MAD2); [d.caixa((x, 0, 1.1), (.05, 1.2, .22), MAD2) for x in (-.72, .72)]; [d.caixa((0, y, 1.1), (.72, .05, .22), MAD2) for y in (-1.15, 1.15)]; [d.viga((x, -1.1, .8), (x, -2.4, .65), .1, MAD) for x in (-.5, .5)]; [([d.viga((s * .9, .2, .55), (s * .9, .2 + C(k * T2 / 8) * .5, .55 + S(k * T2 / 8) * .5), .06, MAD), d.viga((s * .9, .2 + C(k * T2 / 8) * .52, .55 + S(k * T2 / 8) * .52), (s * .9, .2 + C((k + 1) * T2 / 8) * .52, .55 + S((k + 1) * T2 / 8) * .52), .10, MAD2)]) for s in (-1, 1) for k in range(8)]; [d.cil((-.45 + .45 * i, -.4, 1.1), (-.45 + .45 * i, .7, 1.1), .2, .2, '#d9b45a', n=9) for i in range(3)]
def bau(d, aberto=False):
    d.caixa((0, 0, .26), (.48, .32, .26), MAD2); [d.caixa((x, 0, .26), (.06, .34, .28), OURO, metal=.8, nivel=1.) for x in (-.40, .40)]; M = np.eye(4)
    if aberto: M[:3, :3] = rot(-70); M[:3, 3] = (0, .32, .50); d.T = M; y = -.32; z = 0; d.T = M
    else: y = 0; z = .52
    for i in range(6): a = math.pi * (i + .5) / 6; d.caixa((0, y + C(a) * .28, z + S(a) * .20), (.47, .09, .03), MAD2, R=rot(math.degrees(a) - 90)); [d.caixa((x, y + C(a) * .29, z + S(a) * .22), (.06, .10, .03), OURO, R=rot(math.degrees(a) - 90), metal=.8, nivel=1.) for x in (-.40, .40)]
    d.T = np.eye(4); 
    if aberto: [d.pedra((-.3 + .1 * (i % 7), -.15 + .15 * (i // 7), .52), .08, '#ffd34a', metal=.8, brilho=.3) for i in range(18)]
    else: d.caixa((0, -.33, .48), (.09, .04, .11), OURO, metal=.8)
def portal(d): [d.caixa((C(a) * 1.7, 0, 1.75 + S(a) * 1.7), (.32, .34, .30), '#7c8693', R=rot(0, -math.degrees(a) + 90, 0), ch=.05) for a in np.linspace(-.9, math.pi + .9, 15)]; d.caixa((0, 0, .1), (2.1, .9, .2), PED2); V = [(C(i * T2 / 24) * 1.42, 0, 1.75 + S(i * T2 / 24) * 1.42) for i in range(24)]; d._por(V + [(0, .02, 1.75)], [(i, (i + 1) % 24, 24) for i in range(24)] + [((i + 1) % 24, i, 24) for i in range(24)], '#8a6aff', brilho=.9); [d.cristal((s * 1.9, -.4, .1), (s * 2.1, -.5, 1.1), .16, '#b79bff', brilho=.8) for s in (1, -1)]
def ponte(d): [d.caixa((0, -3.2 + i * .4, .35 + .35 * C((-3.2 + i * .4) * .45)), (1.3, .185, .06), MAD2, var=.08) for i in range(17)]; [(d.viga((s * 1.25, -3.3, .1), (s * 1.25, -3.3, 1.25), .18, MAD), d.viga((s * 1.25, 3.3, .1), (s * 1.25, 3.3, 1.25), .18, MAD), d.viga((s * 1.25, 0, -.8), (s * 1.25, 0, 1.6), .18, MAD), d.viga((s * 1.25, -3.3, 1.1), (s * 1.25, 0, 1.5), .10, MAD), d.viga((s * 1.25, 0, 1.5), (s * 1.25, 3.3, 1.1), .10, MAD)) for s in (1, -1)]
FAZ = dict(casa_a=lambda d: casa(d), casa_b=lambda d: casa(d, 5.2, 3.8, 2, '#4f7a96', '#d9b98c'), casa_c=lambda d: casa(d, 4.0, 3.4, 1, '#6a8a45', '#e8dcc0'), casa_torre=casa_torre, prefeitura=prefeitura, forja=forja, fornalha=fornalha, serraria=serraria, curtume=curtume, tear=tear, cantaria=cantaria, mercado=mercado, banco=banco, estabulo=estabulo,
 muralha=lambda d: muralha(d), torre=lambda d: torre(d), portao=portao, fonte=fonte, poco=poco, tenda=lambda d: tenda(d), tenda_b=lambda d: tenda(d, '#3f5a70', '#8a9aa4'), fogueira=fogueira, totem=totem, palicada=paliçada, cerca=cerca, poste=poste, barraca=lambda d: barraca(d), barraca_b=lambda d: barraca(d, '#3f7a86'), carroca=carroca, bau=lambda d: bau(d), bau_aberto=lambda d: bau(d, True), portal=portal, ponte=ponte,
 caixotes=lambda d: (caixote(d, 0, 0, 0, .38, 8), caixote(d, .85, .1, 0, .32, -12), caixote(d, .2, .05, .76, .28, 25)), barris=lambda d: (barril(d, 0, 0), barril(d, .65, .1), barril(d, .3, -.55, 0, .85)))
def fazer(n, sai, ft):
    limpar(); d = Duro(sum(map(ord, n))); FAZ[n](d); p = d.pronto(n); o = vira_objeto(p, raios=16, ao=.85, dist=1.4 if len(p['V']) > 2500 else .7); exportar(f'{sai}/{n}.glb', [o])
    if ft: V = p['V']; foto(f'{ft}/c_{n}.png', tuple((V.max(0) + V.min(0)) / 2), 40, 32, 34, 380, 340, 10, orto=max(np.ptp(V, 0)) * 1.35)
    print(n, sum(len(f) - 2 for f in p['F']), flush=True)
if __name__ == '__main__':
    for n in sys.argv[3].split(','): fazer(n, sys.argv[1], sys.argv[2])
    os._exit(0)
