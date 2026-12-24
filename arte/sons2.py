"""Sons da 2.2, por elemento (três variações cada), golpes de aço e vozes das criaturas.   uso: sons2.py <0..3>
Cada magia tem estalo na frente, corpo e cauda na sala; cada voz é uma garganta: fonte áspera + formantes + sopro."""
from sons import *
sat = lambda x, k: np.tanh(x / (np.abs(x).max() + 1e-9) * k)
lento = lambda d, f: fil(ru(d), None, f) / (np.abs(fil(ru(d), None, f)).max() + 1e-9)
def sopro(d, f, pico=.5, q=1.8): t = t_(d) / d; return fil(ru(d), f / q, min(f * q, 15000)) * np.where(t < pico, (t / pico) ** 1.6, ((1 - t) / (1 - pico)) ** 1.4)
def estalos(d, n, a=1500, b=9000, dur=.02):
    o = np.zeros(int(d * SR))
    for s in np.sort(g.uniform(0, 1, n) ** 1.6) * d * .9: x = chiado(dur, a, b, 7, .0005) * g.uniform(.15, 1); i = int(s * SR); o[i:i + len(x)] += x[:len(o) - i]
    return o
def zumbe(f0, f1, d, h=8, trem=0, prof=0): t = t_(d); f = f0 * (f1 / f0) ** (t / d) * (1 + prof * np.sin(2 * np.pi * trem * t)); p = 2 * np.pi * np.cumsum(f) / SR; return sum(np.sin(k * p) / k for k in range(1, h))
def cristal(f, d): return sino(f, d, ((1, 1), (1.51, .6), (2.33, .5), (3.81, .3), (5.9, .2)))
def tres(n, f, v):
    for i, s in enumerate(('', '_b', '_c')): salva(n + s, f(i), v)
def magias():
    tres('gelo', lambda i: eco(sat(som((0, chiado(.03, 2500, 13000, 5, .0005) * 1.6), (0, 1.3 * varre(190, 60, .35, .5) * env(.35, .001, 5)), (0, sopro(.7, 6500, .1) * .5), (.01, .8 * estalos(.55, 40, 3500, 14000, .012)), *[(.03 + j * .035 + g.uniform(0, .02), cristal(g.uniform(1500, 4200), .55) * .28) for j in range(7)]), 1.4), 1.6, .30, 9000), .72)
    def raio(i):
        d = .55; b = fil(ru(d), 700, 11000) * env(d, .0005, 6); porta = (lento(d, 90) > -.05) * .85 + .15
        return eco(sat(som((0, chiado(.02, 3000, 15000, 4, .0003) * 2.2), (0, b * porta * 1.6), (.0, .9 * np.sign(zumbe(118 + 14 * i, 60, .45, 3)) * env(.45, .001, 4) * (lento(.45, 60) > 0)), (.01, 2.2 * varre(150, 30, .9, .4) * env(.9, .002, 4.5)), (.16 + .04 * i, .9 * fil(ru(1.3), 40, 420) * env(1.3, .05, 3.5))), 2.4), 2.4, .34, 2600)
    tres('raio', raio, .88)
    def sombra(i):
        d = 1.0; t = t_(d); r = zumbe(74 - 6 * i, 41, d, 12, 23, .05) * np.sin(np.pi * np.minimum(t / d * 1.02, 1)) ** .7
        return eco(sat(som((0, fil(r, 40, 900) * 1.1), (0, sopro(.8, 520, .72)[::1] * 1.8), (.05, .5 * fil(ru(.9), 1800, 4200) * (.5 + .5 * np.sin(2 * np.pi * (9 + i) * t_(.9))) * np.sin(np.pi * t_(.9) / .9)), (.62, 1.5 * varre(95, 28, .6, .5) * env(.6, .003, 4))), 1.7), 2.4, .42, 1700)
    tres('sombra', sombra, .82)
    ac = ((392, 523, 659, 988), (440, 587, 740, 1109), (349, 523, 698, 880))
    tres('vida', lambda i: eco(som((0, sopro(1.0, 2600, .35) * .35), (0, .35 * zumbe(131, 196, .9, 5, 5, .01) * np.sin(np.pi * t_(.9) / .9)), *[(j * .075, sino(f, 1.1, ((1, 1), (2, .35), (3.01, .12), (4.2, .05))) * .42) for j, f in enumerate(ac[i])]), 2.4, .42, 6500), .58)
    tres('luz', lambda i: eco(som((0, chiado(.03, 4000, 14000, 5, .001) * .6), (0, 1.2 * varre(210, 70, .4, .5) * env(.4, .002, 5)), *[(.0, sino(f, 1.6, ((1, 1), (2, .7), (2.99, .5), (4.17, .3), (5.43, .2))) * .3) for f in (294 + 20 * i, 441 + 30 * i, 588 + 40 * i)], (.05, sopro(.9, 5200, .2) * .35)), 2.8, .42, 7500), .7)
    tres('arcano', lambda i: eco(sat(som((0, varre(1700 + 200 * i, 240, .26, .6) * env(.26, .002, 3)), (0, .9 * zumbe(110, 330 + 40 * i, .7, 6, 31, .12) * np.sin(np.pi * t_(.7) / .7)), (.22, 1.4 * varre(260, 48, .5, .5) * env(.5, .001, 5)), (.22, chiado(.3, 900, 7000, 5)), *[(.26 + .05 * j, cristal(740 * 1.26 ** j, .4) * .16) for j in range(4)]), 1.6), 1.8, .36, 5000), .76)
    tres('vento', lambda i: eco(som((0, sopro(.75, 900 + 180 * i, .32, 2.4) * 1.6), (.04, sopro(.6, 2600, .38, 1.5) * .6), (0, .8 * varre(130, 55, .5) * np.sin(np.pi * t_(.5) / .5)), (.0, fil(ru(.75), 480, 560) * np.sin(np.pi * t_(.75) / .75) * 1.2)), 1.3, .3, 3000), .72)
    def bolhas(d, n): o = np.zeros(int(d * SR)); [o.__setitem__(slice(s, s + len(x)), o[s:s + len(x)] + x * g.uniform(.2, .8)) for _ in range(n) for f in [g.uniform(240, 900)] for x in [varre(f, f * g.uniform(1.4, 2.4), .07) * env(.07, .008, 4)] for s in [int(g.uniform(0, d - .08) * SR)]]; return o
    tres('veneno', lambda i: eco(sat(som((0, fil(ru(.35), 200, 1500) * env(.35, .004, 5) * 1.4), (0, varre(160, 70, .35) * env(.35, .004, 5)), (.04, bolhas(.9, 26) * .9), (.05, .55 * chiado(1.0, 4500, 11000, 3, .05))), 1.5), 1.0, .24, 3500), .7)
    tres('sangue', lambda i: eco(sat(som((0, sopro(.22, 2200, .5) * 1.1), (.10, 1.7 * varre(150, 42, .4, .5) * env(.4, .001, 5)), (.10, fil(ru(.4), 180, 1300) * env(.4, .002, 6) * (1 + 3 * lento(.4, 40)) * 1.5), (.13, .7 * estalos(.35, 16, 500, 2600, .03))), 1.9), .9, .22, 2200), .78)
    tres('escudo', lambda i: eco(som((0, baque(120, .25) * 1.2), (0, sino(233 + 22 * i, 1.3, ((1, 1), (1.5, .7), (2.02, .5), (3.03, .25))) * .8), (0, sopro(.6, 1500, .25) * .6), (.03, .3 * zumbe(116, 175, .7, 5) * np.sin(np.pi * t_(.7) / .7))), 1.7, .34, 4500), .58)
    tres('salto', lambda i: som((0, sopro(.34, 620 + 90 * i, .4, 2.) * 1.3), (.0, .7 * varre(95, 60, .16) * env(.16)), (.03, .4 * sopro(.25, 2400, .4))), .5)
    tres('flecha', lambda i: som((0, 1.1 * varre(420, 130, .09) * env(.09, .001, 4)), (0, chiado(.03, 1200, 6000, 5, .0005) * .9), (.0, .5 * nota(96 + 6 * i, .3, 'corda')), (.015, sopro(.30, 3000 + 300 * i, .22, 1.6) * .9)), .62)
def golpes():
    # impacto por elemento: curto, entra em cima do golpe
    tres('bate_fogo', lambda i: eco(sat(som((0, 1.4 * varre(170, 48, .22, .5) * env(.22, .001, 5)), (0, fil(ru(.35), 200, 2600) * env(.35, .003, 5) * 1.4), (.03, .7 * chiado(.4, 5000, 12000, 4, .01))), 1.8), .7, .2, 3000), .62)
    tres('bate_gelo', lambda i: eco(som((0, chiado(.02, 3000, 14000, 4, .0004) * 1.5), (0, baque(120, .14)), (.0, .9 * estalos(.22, 18, 4000, 14000, .010)), *[(g.uniform(0, .05), cristal(g.uniform(2200, 5200), .25) * .3) for _ in range(4)]), .8, .22, 9000), .6)
    tres('bate_raio', lambda i: eco(sat(som((0, chiado(.015, 3000, 15000, 4, .0003) * 2), (0, fil(ru(.22), 1200, 12000) * env(.22, .0005, 5) * (lento(.22, 120) > 0) * 1.6), (0, baque(110, .16))), 2.), .7, .2, 5000), .62)
    tres('bate_sombra', lambda i: eco(sat(som((0, 1.6 * varre(120, 34, .4, .5) * env(.4, .002, 5)), (0, fil(zumbe(66, 44, .4, 10, 29, .08), 60, 1100) * env(.4, .01, 4))), 1.8), 1.2, .34, 1500), .66)
    tres('bate_luz', lambda i: eco(som((0, baque(140, .16)), *[(0, sino(f * (1 + .06 * i), .5) * .35) for f in (880, 1320, 1980)], (0, chiado(.08, 4000, 12000))), 1., .3, 7000), .52)
    tres('bate_terra', lambda i: eco(sat(som((0, 1.8 * varre(140, 38, .3, .5) * env(.3, .001, 5)), (0, chiado(.10, 300, 2600, 5, .001) * 1.4), (.03, .8 * estalos(.35, 16, 400, 3200, .03))), 1.9), .6, .2, 1600), .7)
    tres('bate_veneno', lambda i: som((0, baque(130, .14)), (0, fil(ru(.22), 300, 1800) * env(.22, .003, 5) * (1 + 3 * lento(.22, 50)) * 1.3), (.03, .45 * chiado(.35, 4500, 11000, 4, .02))), .58)
    # aço
    for i in range(3):
        salva(f'golpe_{i}', som((0, sopro(.26, 1100 + 220 * i, .45, 2.2) * 1.3), (.02, sopro(.22, 4200, .5, 1.5) * .5), (0, .4 * varre(110, 70, .2) * np.sin(np.pi * t_(.2) / .2))), .55)
        fm = 1120 + 260 * i; aco = sum(a * np.sin(2 * np.pi * fm * m * t_(.42)) * np.exp(-t_(.42) * (9 + 6 * k)) for k, (m, a) in enumerate(((1, .5), (1.483, .45), (2.09, .35), (2.76, .3), (3.91, .22), (5.13, .15))))
        salva(f'acerto_{i}', eco(sat(som((0, chiado(.012, 2500, 14000, 4, .0003) * 1.8), (0, 2. * varre(165 + 12 * i, 48, .24, .5) * env(.24, .001, 5)), (.002, fil(ru(.13), 250, 2400) * env(.13, .001, 5) * 1.6), (.004, aco * .42)), 2.), .6, .16, 4000), .8)
        salva(f'passo_{i}', som((0, .9 * baque(68 + 9 * i, .09)), (.004, chiado(.09, 260, 1400, 6, .004)), (.05, .35 * chiado(.07, 900, 3800, 6, .01)), (.0, .10 * sino(2100 + 300 * i, .08))), .34)
        salva(f'pedra_{i}', eco(sat(som((0, chiado(.012, 2500, 12000, 4, .0004) * 1.4), (0, 1.3 * baque(150 + 25 * i, .12)), (0, .5 * sino(1750 + 240 * i, .25)), (.03, .7 * estalos(.3, 10, 900, 5000, .02))), 1.6), .5, .16, 3500), .72)
        salva(f'madeira_{i}', eco(sat(som((0, chiado(.015, 1200, 7000, 4, .0004) * 1.2), (0, 1.6 * baque(125 + 18 * i, .14)), (0, .6 * sino(330 + 45 * i, .16, ((1, 1), (2.4, .5), (4.1, .2)))), (.03, .45 * estalos(.2, 6, 900, 4200, .02))), 1.5), .4, .14, 3000), .7)
    salva('morte', eco(sat(som((0, 1.6 * varre(130, 30, 1.1, .5) * env(1.1, .003, 3.5)), (0, fil(ru(.9), 150, 900) * env(.9, .01, 4)), (.35, 1.2 * baque(48, .6)), (.0, .6 * zumbe(98, 49, 1.4, 6) * env(1.4, .02, 3))), 1.6), 2.4, .4, 1800), .85)
    salva('forjar', eco(som(*[(j * .34, som((0, chiado(.012, 3000, 14000, 4, .0003) * 1.5), (0, baque(120, .16) * 1.2), (0, sum(np.sin(2 * np.pi * (1240 + 70 * j) * m * t_(.8)) * np.exp(-t_(.8) * (5 + 4 * k)) * .4 for k, m in enumerate((1, 1.51, 2.17, 2.9, 4.3)))), (.02, .3 * estalos(.4, 12, 4000, 12000, .01)))) for j in range(3)]), 1.4, .28), .75)
def voz(d, f, forma, aspero=.5, sopro_=.3, jit=.03, sub=0., treme=0, pulsa=0, grave=0.):
    """f: lista de (tempo 0..1, Hz); forma: lista de (Hz, largura, ganho)."""
    n = int(d * SR); t = np.arange(n) / n; f0 = np.interp(t, [a for a, _ in f], [b for _, b in f]); f0 = f0 * (1 + jit * 3 * lento(d, 22)[:n] + (.05 * np.sin(2 * np.pi * treme * t * d) if treme else 0)); p = np.cumsum(f0) / SR
    s = 2 * (p % 1) - 1; s = s + sub * (2 * ((p / 2) % 1) - 1); s = s * (1 + aspero * 2.5 * lento(d, 70)[:n]) + sopro_ * ru(d)[:n]
    if pulsa: s = s * (.25 + .75 * (np.sin(2 * np.pi * pulsa * t * d) > -.2))
    o = sum(a * fil(s, max(c - w / 2, 30), c + w / 2, 2) for c, w, a in forma) + grave * np.sin(2 * np.pi * p / 2)
    return o * np.minimum(t / .06, 1) * np.minimum((1 - t) / .30, 1) ** 1.3
FERA = [(280, 260, 1.), (760, 420, .8), (1900, 900, .35)]; GRANDE = [(140, 160, 1.3), (420, 300, 1.), (1100, 700, .4)]; MIUDO = [(900, 600, 1.), (2400, 1200, .7)]; SERPE = [(3400, 2600, 1.), (6500, 4000, .8)]
VOZES = dict(
    lobo=(lambda: som((0, voz(.9, [(0, 95), (.3, 150), (1, 80)], FERA, .9, .35)), (.55, voz(.35, [(0, 190), (.3, 260), (1, 120)], FERA, .9, .4) * 1.2)), lambda: voz(.8, [(0, 420), (.3, 330), (1, 120)], FERA, .5, .3)),
    javali=(lambda: som(*[(.17 * j, voz(.2, [(0, 110 + 12 * j), (1, 72)], FERA, 1.2, .7, sub=.6)) for j in range(4)]), lambda: voz(.9, [(0, 620), (.4, 520), (1, 180)], FERA, .8, .4, treme=11)),
    onca=(lambda: voz(1.3, [(0, 74), (.35, 128), (.6, 104), (1, 60)], GRANDE + [(1500, 900, .5)], 1.2, .45, pulsa=17), lambda: voz(1., [(0, 210), (.3, 160), (1, 62)], FERA, .9, .5)),
    urso_neve=(lambda: voz(1.5, [(0, 62), (.3, 108), (.7, 88), (1, 46)], GRANDE, 1.1, .4, sub=.7, grave=.4), lambda: voz(1.3, [(0, 120), (1, 40)], GRANDE, .8, .5, sub=.8)),
    sapo=(lambda: som(*[(.30 * j, voz(.26, [(0, 92 - 8 * j), (.4, 120 - 8 * j), (1, 78)], [(240, 200, 1.4), (900, 500, .7)], .4, .15, pulsa=38)) for j in range(2)]), lambda: voz(.8, [(0, 170), (1, 58)], GRANDE, .5, .5, pulsa=26)),
    aranha=(lambda: som((0, fil(ru(.9), 3000, 9500) * (lento(.9, 30) > .02) * np.sin(np.pi * t_(.9) / .9)), (0, .7 * estalos(.9, 34, 1600, 7000, .008)), (.2, voz(.5, [(0, 700), (1, 1200)], MIUDO, 1.2, 1.) * .5)), lambda: voz(.7, [(0, 1900), (1, 500)], MIUDO, 1.2, 1., treme=24)),
    ema_brava=(lambda: som(*[(.16 * j, voz(.15, [(0, 480 + 60 * j), (1, 330)], MIUDO + [(1500, 600, 1.)], .7, .3)) for j in range(4)]), lambda: voz(.7, [(0, 900), (1, 260)], MIUDO, .8, .4, treme=14)),
    vespa=(lambda: voz(1., [(0, 150), (.4, 232), (1, 180)], [(500, 500, 1.), (1700, 1000, .8), (4200, 2500, .4)], .5, .1, treme=9), lambda: voz(.7, [(0, 260), (1, 60)], [(500, 500, 1.), (1700, 1000, .8)], .6, .2, treme=22)),
    jacare=(lambda: som((0, voz(1.2, [(0, 44), (.4, 58), (1, 38)], GRANDE, 1., .3, sub=.5, pulsa=24, grave=.5)), (.0, fil(ru(1.2), 1500, 5000) * np.sin(np.pi * t_(1.2) / 1.2) * .22), (1.05, chiado(.05, 500, 5000, 5, .0005) * .9)), lambda: voz(1.1, [(0, 90), (1, 34)], GRANDE, .9, .7)),
    sucuri=(lambda: som((0, fil(ru(1.2), 3200, 10000) * np.sin(np.pi * t_(1.2) / 1.2) ** .6 * (1 + .5 * lento(1.2, 12))), (.05, voz(.9, [(0, 66), (1, 48)], GRANDE, .8, .2) * .6)), lambda: fil(ru(.9), 2200, 9000) * env(.9, .02, 4)),
    boitata=(lambda: som((0, voz(1.4, [(0, 70), (.35, 132), (1, 52)], GRANDE + [(2200, 1500, .5)], 1.1, .6, sub=.6, grave=.4)), (0, fil(ru(1.4), 200, 2600) * np.sin(np.pi * t_(1.4) / 1.4) * (1 + .8 * lento(1.4, 14)) * .8), (.1, .4 * estalos(1.2, 40))), lambda: som((0, voz(1.3, [(0, 180), (1, 36)], GRANDE, 1., .7)), (0, chiado(1.3, 1500, 9000, 3, .05) * .6))),
    touro=(lambda: som((0, fil(ru(.35), 400, 2600) * np.sin(np.pi * t_(.35) / .35) * .9), (.35, voz(1.2, [(0, 78), (.3, 120), (1, 60)], GRANDE + [(620, 300, .8)], .8, .3, sub=.7, grave=.4))), lambda: voz(1.4, [(0, 150), (.3, 120), (1, 45)], GRANDE + [(620, 300, .8)], .6, .4, sub=.6)),
    tatu=(lambda: som((0, voz(.8, [(0, 84), (.4, 110), (1, 60)], GRANDE, 1., .5, sub=.5)), (0, .7 * estalos(.8, 20, 300, 2400, .04))), lambda: voz(.9, [(0, 160), (1, 50)], GRANDE, .8, .5)),
    golem=(lambda: som((0, voz(1.5, [(0, 38), (.4, 52), (1, 30)], GRANDE, 1.3, .3, sub=.9, grave=.9)), (0, fil(ru(1.5), 60, 500) * np.sin(np.pi * t_(1.5) / 1.5) * (1 + 1.2 * lento(1.5, 18)) * 1.4), (.1, .8 * estalos(1.2, 34, 250, 2600, .05))), lambda: som((0, 1.6 * varre(110, 26, 1.3, .5) * env(1.3, .003, 3)), (0, fil(ru(1.5), 90, 1300) * env(1.5, .01, 3) * (1 + 1.5 * lento(1.5, 20))), (.05, estalos(1.5, 60, 250, 3500, .05)))),
    ente=(lambda: som((0, voz(1.5, [(0, 48), (.4, 66), (1, 40)], GRANDE + [(900, 300, .4)], 1.1, .35, sub=.6, grave=.5)), *[(.15 * j, voz(.3, [(0, 180 + 30 * j), (1, 260)], [(700, 500, 1.), (1700, 900, .6)], 1.6, .1) * .35) for j in range(6)]), lambda: som((0, estalos(1.4, 46, 500, 4200, .03) * 1.2), (.1, voz(1.3, [(0, 110), (1, 30)], GRANDE, .9, .4)), (.8, 1.6 * baque(50, .6)))),
    esqueleto=(lambda: som((0, voz(1.1, [(0, 96), (.5, 132), (1, 70)], [(520, 260, 1.), (1250, 400, .7), (2800, 1200, .4)], .8, 1.1, treme=6)), (0, .6 * estalos(.9, 22, 1400, 6000, .012))), lambda: som((0, voz(.9, [(0, 200), (1, 60)], [(520, 260, 1.), (1250, 400, .7)], .8, 1.2)), (.15, 1.2 * estalos(.9, 30, 1200, 6000, .014)))),
    escorpiao=(lambda: som((0, fil(ru(.8), 2200, 7500) * (lento(.8, 45) > 0) * np.sin(np.pi * t_(.8) / .8)), *[(.12 * j + .1, chiado(.03, 900, 7000, 4, .0005)) for j in range(4)]), lambda: voz(.7, [(0, 1300), (1, 300)], MIUDO, 1.3, 1.1, treme=20)),
    gente=(lambda: voz(.55, [(0, 128), (.3, 176), (1, 118)], [(620, 260, 1.), (1150, 300, .8), (2600, 700, .35)], .5, .2), lambda: voz(.75, [(0, 190), (.25, 165), (1, 82)], [(560, 260, 1.), (980, 300, .8), (2500, 700, .3)], .5, .35)),
    chefe=(lambda: som((0, voz(2.2, [(0, 44), (.25, 92), (.6, 78), (1, 32)], GRANDE + [(2000, 1200, .4)], 1.3, .5, sub=.9, grave=.8)), (0, 1.5 * varre(80, 26, 1.8, .5) * env(1.8, .05, 2.5))), lambda: som((0, voz(2.4, [(0, 130), (.3, 96), (1, 26)], GRANDE + [(2000, 1200, .4)], 1.2, .6, sub=.9, grave=.8)), (1.2, 2. * baque(38, 1.)))))
def vozes(parte, n):
    for k, (a, b) in list(VOZES.items())[parte::n]:
        gr = k in ('golem', 'ente', 'chefe', 'boitata', 'urso_neve', 'touro')
        salva('voz_' + k, eco(sat(a(), 1.7), 2.2 if gr else 1.2, .36 if gr else .24, 2400), .85 if gr else .7); salva('fim_' + k, eco(sat(b(), 1.6), 2.0 if gr else 1.0, .34 if gr else .24, 2400), .85 if gr else .7)
if __name__ == '__main__': [magias, golpes, lambda: vozes(0, 2), lambda: vozes(1, 2)][int(sys.argv[1])]()
