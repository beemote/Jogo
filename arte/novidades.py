"""Masmorra modular, sítio, pesca, arena e a coroa do chefe final."""
from oficina import *
from construcoes import (S, C, T2, PED, PED2, MAD, MAD2, OURO, barril, caixote, lampiao, fogo, telheiro, casa, alvenaria, fazer as _f)
import construcoes
N = .62   # quanto a cor do tema entra na pedra
def laje(d, x, y, h, z, b=.045):
    """Pedra de piso: tampo plano com borda chanfrada; normais próprias para não parecer pirâmide."""
    t = h - b; T = [(x - t, y - t, z), (x + t, y - t, z), (x + t, y + t, z), (x - t, y + t, z)]; B = [(x - h, y - h, z - b), (x + h, y - h, z - b), (x + h, y + h, z - b), (x - h, y + h, z - b)]; c = np.clip(hexa('#8d877d') * d.rng.uniform(.84, 1.10) + d.rng.normal(0, .012, 3), 0, 1)
    d._por(T, [(0, 1, 2, 3)], c, var=0, nivel=N, nor=[(0, 0, 1)] * 4)
    for k in range(4): n = np.array([(0, -1), (1, 0), (0, 1), (-1, 0)][k]) * .7; q = (k + 1) % 4; d._por([B[k], B[q], T[q], T[k]], [(0, 1, 2, 3)], c * .85, var=0, nivel=N, nor=[(n[0], n[1], .7)] * 4)
def m_piso(d):
    for i in range(4):
        for j in range(4):
            x, y = -1.5 + i, -1.5 + j
            if d.rng.random() < .12 and (i + j) % 2: [laje(d, x + a, y + b, .24, d.rng.uniform(-.02, 0), .03) for a in (-.25, .25) for b in (-.25, .25)]
            else: laje(d, x, y, .492, d.rng.uniform(-.025, 0))
    d._por([(-2.02, -2.02, -.05), (2.02, -2.02, -.05), (2.02, 2.02, -.05), (-2.02, 2.02, -.05)], [(0, 1, 2, 3)], '#3c3833', nivel=N, nor=[(0, 0, 1)] * 4)
def _blocos(d, x0, x1, y, e, z0, z1, h=.42, l=.8):
    n = max(1, round((z1 - z0) / h)); h = (z1 - z0) / n
    for i in range(n):
        x = x0 - (l * .5 if i % 2 else 0)
        while x < x1 - .02:
            a, b = max(x, x0), min(x + l, x1)
            if b - a > .08: r = d.rng.uniform(-.03, .04); d.caixa(((a + b) / 2, y, z0 + (i + .5) * h), ((b - a) / 2 - .012, e + r, h / 2 - .012), '#968f84', ch=.035, var=.08, nivel=N)
            x += l
def m_parede(d):
    d.caixa((0, .5, .18), (2.0, .56, .2), '#7f786e', ch=.05, nivel=N); _blocos(d, -2, 2, .5, .42, .36, 3.0); d.caixa((0, .5, 3.1), (2.0, .52, .13), '#a39c90', ch=.04, nivel=N); d.caixa((0, .5, 3.32), (2.0, .44, .10), '#6f695f', ch=.03, nivel=N)
def m_nicho(d):
    d.caixa((0, .5, .18), (2.0, .56, .2), '#7f786e', ch=.05, nivel=N); _blocos(d, -2, -.75, .5, .42, .36, 3.0); _blocos(d, .75, 2, .5, .42, .36, 3.0); _blocos(d, -.75, .75, .72, .16, .36, 2.4, .5, .75); _blocos(d, -.75, .75, .5, .42, 2.45, 3.0, .28, .5)
    d.caixa((0, .5, 3.1), (2.0, .52, .13), '#a39c90', ch=.04, nivel=N); d.caixa((0, .5, 3.32), (2.0, .44, .10), '#6f695f', ch=.03, nivel=N)
    d.caixa((0, .30, .62), (.34, .2, .26), '#a39c90', ch=.04, nivel=N); d.torno([(.10, .86), (.26, .92), (.30, 1.10), (.22, 1.12)], '#4a4a52', c=(0, .28, 0), n=12, metal=.8); fogo(d, 0, .28, 1.02, 1.25)
def m_mureta(d): _blocos(d, -2, 2, .35, .30, -.1, .34, .42, 1.0); d.caixa((0, .35, .41), (2.0, .36, .07), '#a39c90', ch=.035, nivel=N)
def m_pilar(d, h=3.6):
    d.caixa((0, 0, .15), (.62, .62, .2), '#7f786e', ch=.05, nivel=N); d.caixa((0, 0, .45), (.5, .5, .14), '#a39c90', ch=.05, nivel=N); [d.cil((0, 0, .55 + i * (h - 1.1) / 4), (0, 0, .55 + (i + 1) * (h - 1.1) / 4 - .03), .37 - .015 * (i % 2), .37 - .015 * (i % 2), '#968f84', n=12, nivel=N) for i in range(4)]; d.caixa((0, 0, h - .42), (.46, .46, .12), '#a39c90', ch=.04, nivel=N); d.caixa((0, 0, h - .2), (.6, .6, .14), '#7f786e', ch=.05, nivel=N)
def m_braseiro(d):
    [d.viga((C(a) * .42, S(a) * .42, 0), (C(a) * .20, S(a) * .20, .85), .07, '#3a3a42', metal=.8) for a in (0, T2 / 3, 2 * T2 / 3)]; d.torno([(.08, .72), (.36, .84), (.44, 1.06), (.36, 1.08)], '#4a4a52', n=14, metal=.8); [d.pedra((C(i * 1.3) * .2, S(i * 1.3) * .2, 1.04), .11, '#3a2620', brilho=.25) for i in range(5)]; fogo(d, 0, 0, 1.0, 1.5)
def entrada(d):
    """Boca de masmorra: escada que desce para o escuro, com arco de pedra."""
    for i in range(5): d.caixa((0, -1.5 + i * .42, .32 - i * .10), (1.5, .24, .14), '#a39c90', ch=.04, nivel=N)
    d.caixa((0, .75, 1.3), (1.32, .10, 1.45), '#0b0910', var=0); d.caixa((0, .62, 1.2), (.95, .03, 1.1), '#6a4aff', brilho=.55, var=0)
    for s in (-1, 1):
        for k in range(4): d.caixa((s * 1.72, .45, .40 + k * .66), (.42 - .02 * (k % 2), .62, .32), '#968f84', ch=.06, var=.08, nivel=N)
        d.caixa((s * 2.35, .8, .5), (.5, .5, .7), '#7f786e', ch=.12, nivel=N); d.pedra((s * 2.7, -.2, .2), (.5, .4, .4), '#8d877d', nivel=N); d.torno([(.06, 1.0), (.2, 1.08), (.24, 1.24)], '#4a4a52', c=(s * 1.75, -.25, .0), n=10, metal=.8); d.caixa((s * 1.75, -.05, 1.0), (.05, .2, .05), '#3a3a42', metal=.8); fogo(d, s * 1.75, -.25, 1.18, .8)
    for i in range(9): a = math.pi * i / 8; d.caixa((C(a) * 1.72, .45, 2.75 + S(a) * .95), (.30, .64, .36), '#a39c90', R=rot(0, 90 - math.degrees(a), 0), ch=.06, var=.07, nivel=N)
    d.pedra((0, -.15, 3.95), (.42, .3, .42), '#d8d0c0', det=3, achata=1); [d.pedra((s * .16, -.42, 4.0), (.10, .06, .12), '#1a1016') for s in (-1, 1)]; d.caixa((0, -.36, 3.72), (.18, .08, .06), '#1a1016')
def portal_saida(d): construcoes.portal(d)
def arquibancada(d):
    for i in range(3): d.caixa((0, .5 + i * .7, .45 + i * .42), (2.0, .36, .45 + i * .42), '#a39c90', ch=.04, var=.03, nivel=.3); d.caixa((0, .45 + i * .7, .93 + i * .84), (1.96, .30, .05), MAD2)
    for s in (-1, 1): d.viga((s * 1.95, 2.6, 0), (s * 1.95, 2.6, 4.6), .14, MAD)
    d.viga((-1.95, 2.6, 4.5), (1.95, 2.6, 4.5), .10, MAD); d.caixa((0, 2.6, 3.5), (1.0, .03, .95), '#b0402f', nivel=0); d.caixa((0, 2.56, 3.5), (.25, .02, .55), OURO); d._por([(-1.0, 2.6, 2.56), (1.0, 2.6, 2.56), (0, 2.6, 2.0)], [(0, 1, 2), (2, 1, 0)], '#b0402f')
    R = d.rng
    for i in range(3):
        for k in range(4):
            if R.random() < .85: x, y, z = -1.4 + k * .93 + R.uniform(-.12, .12), .5 + i * .7, .98 + i * .84; c = ['#7a4a3a', '#4a6a8a', '#8a8a4a', '#6a4a7a', '#a87a4a'][R.integers(5)]; d.torno([(.17, 0), (.20, .22), (.15, .5), (.06, .56)], c, c=(x, y, z), n=9); d.pedra((x, y, z + .70), .125, ['#c98f68', '#8a5a3e', '#e0b08c'][R.integers(3)], irr=.02, achata=1, det=2); d.pedra((x, y + .03, z + .77), (.135, .135, .09), ['#2a1c14', '#5a3a20', '#a88a5a'][R.integers(3)], det=1)
def canteiro(d):
    for s in (-1, 1): d.caixa((s * 1.05, 0, .10), (.07, 1.12, .12), MAD2, ch=.02); d.caixa((0, s * 1.05, .10), (1.12, .07, .12), MAD2, ch=.02)
    d.caixa((0, 0, .05), (1.0, 1.0, .05), '#46301f', ch=0)
    for i in range(4): d.cil((-.75 + i * .5, -.98, .03), (-.75 + i * .5, .98, .03), .20, .20, '#5f4029', n=10, ruido=.04)
def broto(d):
    for i in range(4):
        for j in range(4): x, y = -.75 + i * .5, -.75 + j * .5; [d.folha([(x, y, .12), (x + C(a) * .07, y + S(a) * .07, .24), (x + C(a) * .15, y + S(a) * .15, .27), (x + C(a + .5) * .08, y + S(a + .5) * .08, .20)], [(0, 1, 2, 3), (3, 2, 1, 0)], '#7ab84a') for a in (0.3, 2.4, 4.5)]
def _folha(d, p, a, L, w, cor, sobe=.5, cai=.4):
    q = np.array(p); u = np.array([C(a), S(a), 0]); v = np.array([-S(a), C(a), 0]) * w; m = q + u * L * .5 + [0, 0, L * sobe]; t = q + u * L + [0, 0, L * (sobe - cai)]; d.folha([q, m + v, t, m - v], [(0, 1, 2, 3), (3, 2, 1, 0)], cor)
def planta(d, t):
    G = [(-.75 + i * .5 + d.rng.uniform(-.05, .05), -.75 + j * .5 + d.rng.uniform(-.05, .05)) for i in range(4) for j in range(4)]
    if t == 2:
        for x, y in G: h = d.rng.uniform(1.25, 1.6); d.cil((x, y, .1), (x, y, h), .03, .02, '#7a9a3e', n=5); [_folha(d, (x, y, .3 + k * .2), k * 2.4 + x, .42, .045, '#6fa23a') for k in range(5)]; d.torno([(.02, 0), (.07, .07), (.06, .22), (.01, .30)], '#f2c53a', c=(x + .06, y - .04, h * .55), n=7); d.cristal((x, y, h), (x, y, h + .2), .03, '#d8c07a')
    if t == 3:
        for x, y in G[::2]: d.cil((x, y, .1), (x, y, .85), .035, .025, '#8a5a3a', n=5); [[_folha(d, (x, y, .75 + .06 * k), k * 1.25 + e * .28, .42, .035, '#4f8a3e', .35, .5) for e in (-1.5, -.5, .5, 1.5)] for k in range(5)]; d.cil((x, y, .12), (x + .14, y - .1, .10), .07, .03, '#b08a5a', n=6)
    if t == 4:
        for x, y in G[::3]: [d.pedra((x + C(k * T2 / 6) * .10, y + S(k * T2 / 6) * .10, .27), (.13, .13, .15), '#ea7a22', achata=1, irr=.02, det=2) for k in range(6)]; d.cil((x, y, .38), (x + .04, y, .50), .03, .02, '#5a7a2e', n=5); [_folha(d, (x + C(a) * .15, y + S(a) * .15, .15), a, .34, .13, '#4f8a35', .5, .3) for a in (.4, 1.9, 3.3, 5.)]
    if t == 5:
        for x, y in G[::2]:
            for k in range(20): a, r, z = d.rng.uniform(0, T2), d.rng.uniform(.05, .24), d.rng.uniform(.3, .95); _folha(d, (x + C(a) * r, y + S(a) * r, z), a, .22, .06, '#2f6a35', .3, .5); (k % 2) and d.pedra((x + C(a) * (r + .06), y + S(a) * (r + .06), z), .038, '#d02a2a', det=1)
            d.cil((x, y, .1), (x, y, .9), .035, .02, MAD, n=5)
    if t == 7:
        for x, y in G[::2]:
            d.cil((x, y, .1), (x, y, .8), .03, .02, '#4a6a30', n=5); [_folha(d, (x, y, .3 + .1 * k), k * 2.4 + x, .30, .07, '#3f7a35', .5, .4) for k in range(6)]; [d.torno([(.01, -.16), (.035, -.08), (.03, .02), (.01, .04)], '#ff3a1e', c=(x + C(k * 1.6) * .15, y + S(k * 1.6) * .15, .5 + .1 * k), n=6, brilho=.35) for k in range(4)]
    if t == 8:
        for x, y in G[::3]: d.cil((x, y, .1), (x, y, .95), .07, .05, '#6a8a6a', n=6); [d.cil((x, y, .85), (x + C(a) * .3, y + S(a) * .3, .75 + .2 * (k % 2)), .05, .03, '#7aa07a', n=5) for k, a in enumerate((0, 1.2, 2.5, 3.8, 5.1))]; [d.pedra((x + C(a) * .3, y + S(a) * .3, .85), (.10, .10, .13), '#d07aff', achata=1, det=2, brilho=.5) for a in (0, 2.5, 5.1)]
    if t == 6:
        for x, y in ((-.45, -.45), (.5, -.3), (-.3, .55), (.5, .6)):
            d.cil((x, y, .1), (x, y, 1.35), .06, .045, '#7a5a40', n=7); [_folha(d, (x + C(a) * .1, y + S(a) * .1, 1.25 + .1 * (k % 3)), a, .5, .12, ['#5a8a3a', '#8a6a3a'][k % 4 == 0], .4, .6) for k in range(11) for a in [k * 2.4]]
            for k in range(4): a = k * 1.7; d.torno([(.01, -.16), (.07, -.06), (.075, .04), (.02, .14)], '#ffb52e', c=(x + C(a) * .11, y + S(a) * .11, .55 + .18 * k), n=8, brilho=.35)
def galinha(d, cor='#f2ede2', rabo='#d8cfc0', crista='#d0302a', e=1.):
    d.pedra((0, .02 * e, .30 * e), (.15 * e, .21 * e, .15 * e), cor, achata=1, irr=.02, det=4); d.cil((0, -.12 * e, .36 * e), (0, -.19 * e, .50 * e), .08 * e, .055 * e, cor, n=9); d.pedra((0, -.20 * e, .54 * e), .065 * e, cor, achata=1, irr=.01, det=3); d.cristal((0, -.25 * e, .535 * e), (0, -.34 * e, .52 * e), .022 * e, '#e8a030')
    [d.pedra((0, (-.17 - .035 * k) * e, .615 * e), (.012 * e, .025 * e, .035 * e), crista, det=1) for k in range(3)]; d.pedra((0, -.25 * e, .48 * e), (.012 * e, .02 * e, .03 * e), crista, det=1); [d.pedra((s * .055 * e, -.225 * e, .55 * e), .011 * e, '#141014', det=1) for s in (-1, 1)]
    [_folha(d, (s * .015 * e, .15 * e, .34 * e), 1.57 + s * .16 * k, (.24 + .02 * k) * e, .06 * e, rabo if k % 2 else cor, .42 + .08 * k, .25) for s in (-1, 1) for k in range(4)]; [d.pedra((s * .135 * e, .04 * e, .31 * e), (.035 * e, .14 * e, .09 * e), rabo, achata=1, det=3, irr=.02) for s in (-1, 1)]
    for s in (-1, 1): d.cil((s * .06 * e, .02 * e, .18 * e), (s * .06 * e, .01 * e, .015 * e), .014 * e, .011 * e, '#e8a030', n=5); [d.cil((s * .06 * e, 0, .015 * e), ((s * .06 + dx) * e, -.075 * e, .01 * e), .010 * e, .005 * e, '#e8a030', n=4) for dx in (-.04, 0, .04)]
def colmeia(d):
    [d.viga((x, y, 0), (x, y, .45), .08, MAD) for x in (-.3, .3) for y in (-.25, .25)]
    for i in range(3): d.caixa((0, 0, .60 + i * .27), (.42, .36, .125), ['#e8d39a', '#d8b95a', '#e8d39a'][i], ch=.02); d.caixa((0, -.37, .52 + i * .27), (.16, .02, .025), '#3a2a18')
    d.caixa((0, 0, 1.36), (.50, .44, .05), MAD2); [d.pedra((d.rng.uniform(-.6, .6), d.rng.uniform(-.6, .1), d.rng.uniform(.6, 1.5)), (.03, .02, .02), '#ffc83a', det=1) for _ in range(9)]
def cocho(d): d.caixa((0, 0, .32), (.75, .28, .05), MAD2); [d.caixa((0, s * .28, .42), (.78, .04, .15), MAD2) for s in (-1, 1)]; [d.caixa((s * .76, 0, .34), (.05, .34, .30), MAD) for s in (-1, 1)]; d.pedra((0, 0, .44), (.66, .24, .10), '#c9b05a', det=3)
def placa_venda(d): [d.viga((x, 0, -.1), (x, 0, 1.5), .13, MAD) for x in (-.8, .8)]; [d.caixa((0, -.05, .85 + i * .26), (.98, .05, .12), MAD2, var=.07) for i in range(3)]; d.caixa((0, -.11, 1.1), (.55, .012, .06), '#f0dcae'); d.caixa((-.2, -.11, .9), (.35, .012, .045), '#f0dcae'); d._por([(-.35, -.115, 1.28), (.35, -.115, 1.28), (0, -.115, 1.5)], [(0, 1, 2)], '#c0503a')
def cardume(d):
    """Peixes nadando em roda, vistos logo abaixo da água."""
    for k in range(5):
        a = k * T2 / 5 + .3; r = .55 + .12 * (k % 2); p = np.array([C(a) * r, S(a) * r, .02]); u = np.array([-S(a), C(a), 0]); v = np.array([C(a), S(a), 0]); L = .26
        d._por([p + u * L, p + v * .075 + u * .05, p + [0, 0, .06] + u * .05, p - v * .075 + u * .05, p - u * L * .8, p - u * L * 1.3 + v * .09, p - u * L * 1.3 - v * .09], [(0, 1, 2), (0, 2, 3), (1, 4, 2), (3, 2, 4), (4, 5, 6)], '#cfe6ea', brilho=.18, var=.06)
def boia(d): d.torno([(.004, -.07), (.075, -.03), (.08, .02), (.03, .07), (.014, .16)], '#f4f0e0', n=12); d.torno([(.081, -.012), (.078, .03), (.035, .07)], '#e0392a', n=12)
def vara(d):
    p = [(0, 0, -.35), (0, 0, .3), (.02, 0, 1.0), (.10, 0, 1.6), (.26, 0, 2.1)]; [d.cil(a, b, .024 - .0045 * i, .02 - .0045 * i, '#a87a3c' if i else '#4a2c1b', n=7) for i, (a, b) in enumerate(zip(p, p[1:]))]; [d.cil((0, 0, z), (0, 0, z + .02), .027, .027, OURO, n=7, metal=.8) for z in (.28, .6)]; d.torno([(.02, .0), (.05, .02), (.05, .06), (.02, .08)], '#4a4a52', c=(.05, 0, 0), n=10, metal=.8)
def coroa(d):
    n = 16; d.torno([(.150, 0), (.158, .012), (.158, .055), (.150, .065)], '#3c3c46', n=n, metal=.95)
    for i in range(8): a = i * T2 / 8; h = .17 if i % 2 else .11; d.cristal((C(a) * .152, S(a) * .152, .05), (C(a) * .19, S(a) * .19, .05 + h), .03, '#4a4a56', metal=.95); (i % 2) and d.cristal((C(a) * .16, S(a) * .16, .035), (C(a) * .185, S(a) * .185, .035), .018, '#ff4a2a', brilho=1.)
def trono(d):
    [d.caixa((0, 0, .15 + i * .3), (2.6 - i * .5, 2.0 - i * .4, .15), '#4a4650', ch=.05) for i in range(3)]; d.caixa((0, .3, 1.35), (.85, .7, .45), '#3a3842', ch=.06, metal=.6); d.caixa((0, .95, 2.6), (.95, .2, 1.7), '#3a3842', ch=.06, metal=.6)
    for i in range(9): x = -1.2 + i * .3; h = 1.5 - abs(x) * .7; d.cristal((x, 1.05, 3.4), (x * 1.5, 1.15, 4.4 + h), .16, '#5a5a68', metal=.9)
    [d.caixa((s * .95, .2, 1.9), (.16, .7, .14), '#4a4a56', ch=.03, metal=.8) for s in (-1, 1)]; d.cristal((0, .72, 3.2), (0, .60, 3.75), .2, '#ff4a2a', brilho=1.)
F = {k: globals()[k] for k in 'm_piso m_parede m_nicho m_mureta m_pilar m_braseiro entrada arquibancada canteiro broto galinha colmeia cocho placa_venda cardume boia coroa trono'.split()}
F |= {f'planta_{t}': (lambda d, t=t: planta(d, t)) for t in range(2, 9)}; F['arma_vara'] = vara; F['ema'] = lambda d: galinha(d, '#ffd76a', '#fff2c0', '#8a5aff', 1.9)
construcoes.FAZ = F
if __name__ == '__main__':
    for n in (sys.argv[3].split(',') if sys.argv[3] != 'tudo' else F): _f(n, sys.argv[1], sys.argv[2])
    os._exit(0)
