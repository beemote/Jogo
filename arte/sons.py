"""Todos os sons e músicas do jogo, feitos por conta (síntese)."""
import numpy as np, os, subprocess, sys; from scipy.signal import butter, sosfilt, fftconvolve; from scipy.io import wavfile
SR = 32000; SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sons'); g = np.random.default_rng(11); os.makedirs(SAI, exist_ok=True)
t_ = lambda d: np.arange(int(d * SR)) / SR; ru = lambda d: g.normal(0, 1, int(d * SR))
def fil(x, a, b=None, n=2): return sosfilt(butter(n, [a, b] if a and b else (a or b), 'bandpass' if a and b else ('highpass' if a else 'lowpass'), fs=SR, output='sos'), x)
def env(d, a=.005, k=6.): t = t_(d); return np.minimum(t / a, 1) * np.exp(-k * t / d)
def varre(f0, f1, d, k=1.): t = t_(d) / d; f = f0 * (f1 / f0) ** (t ** k); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def som(*p):
    n = max(int(a * SR) + len(x) for a, x in p); o = np.zeros(n)
    for a, x in p: i = int(a * SR); o[i:i + len(x)] += x
    return o
def eco(x, d=1.2, m=.25, br=3500): h = fil(ru(d), None, br) * np.exp(-5 * t_(d) / d); h /= np.sqrt((h ** 2).sum()); return np.concatenate((x, np.zeros(len(h) - 1))) + m * fftconvolve(x, h)
def salva(n, x, v=.8, mus=False):
    x = x / (np.abs(x).max(0).max() + 1e-9) * v
    if not mus: k = int(.01 * SR); x[-k:] *= np.linspace(1, 0, k)
    w = f'/tmp/_{os.getpid()}_{n}.wav'; wavfile.write(w, SR, (x * 32767).astype(np.int16)); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-c:a', 'libvorbis', '-q:a', '3', f'{SAI}/{n}.ogg'], check=True); os.remove(w)
sino = lambda f, d, h=((1, 1), (2.76, .5), (5.4, .25), (8.9, .12)): sum(a * np.sin(2 * np.pi * f * m * t_(d)) * np.exp(-(3 + 2.2 * i) * t_(d) / d * 1.6) for i, (m, a) in enumerate(h))
baque = lambda f=90, d=.25: varre(f * 2.2, f * .6, d, .5) * env(d, .002, 6)
chiado = lambda d, a, b, k=6, at=.004: fil(ru(d), a, b) * env(d, at, k)
def efeitos():
    whoosh = lambda d, f: fil(ru(d), f * .5, f * 1.8) * np.sin(np.pi * np.minimum(t_(d) / d, 1)) ** 2
    for i in range(3): salva(f'passo_{i}', som((0, chiado(.11, 300, 1500, 7)), (0, .8 * baque(70 + 12 * i, .08))), .35); salva(f'golpe_{i}', whoosh(.26, 900 + 260 * i) + .3 * whoosh(.26, 2600), .5); salva(f'acerto_{i}', som((0, baque(95 + 15 * i, .2)), (0, .8 * chiado(.12, 700, 4200, 8)), (.004, .25 * sino(820 + 190 * i, .16))), .75); salva(f'madeira_{i}', som((0, 1.1 * baque(150 + 20 * i, .12)), (0, chiado(.07, 900, 3500, 8)), (.01, .4 * varre(420 + 40 * i, 300, .09) * env(.09))), .7); salva(f'pedra_{i}', som((0, .7 * sino(1500 + 210 * i, .22)), (0, chiado(.09, 1800, 7000, 8)), (0, .7 * baque(170, .09))), .6); salva(f'fibra_{i}', som((0, chiado(.2, 2500, 9000, 4, .04)), (.07, .7 * chiado(.12, 1800, 6000, 5, .02))), .4)
    salva('fogo', eco(som((0, whoosh(.5, 600) * 1.3), (0, baque(70, .4)), (.05, chiado(.6, 400, 5000, 4, .05) * (1 + .5 * fil(ru(.6), None, 30) * 4)))), .75); salva('explosao', eco(som((0, 1.5 * baque(55, .8)), (0, fil(ru(1.1), None, 900) * env(1.1, .003, 5) * 1.6), (0, chiado(.35, 800, 6000, 7))), 1.6, .3), .95)
    salva('gelo', eco(som(*[(i * .028 + g.uniform(0, .02), sino(1700 + 380 * i, .5) * .5) for i in range(6)], (0, chiado(.4, 4000, 12000, 5))), 1.4, .3, 8000), .6); salva('raio', eco(som((0, fil(ru(.5), 900, 9000) * env(.5, .001, 7) * (np.sin(2 * np.pi * 61 * t_(.5)) > -.2)), (0, 1.1 * baque(60, .5)), (.09, .6 * chiado(.3, 1500, 8000, 6))), 1.8, .35), .85)
    salva('vida', eco(som(*[(i * .07, sino(f, .9, ((1, 1), (2, .3), (3, .1))) * .5) for i, f in enumerate((523, 659, 784, 1047))]), 1.8, .35, 6000), .55); salva('escudo', eco(som((0, sino(392, .8, ((1, 1), (1.5, .6), (2.02, .4)))), (0, whoosh(.4, 1400) * .6)), 1.2, .3), .5); salva('flecha', som((0, varre(900, 240, .10) * env(.1)), (.01, whoosh(.24, 2600))), .55); salva('salto', som((0, whoosh(.35, 500)), (.03, whoosh(.3, 1200) * .5)), .5); salva('terra', eco(som((0, 1.4 * baque(48, .7)), (0, fil(ru(.8), None, 500) * env(.8, .003, 5) * 1.4), *[(.05 + .05 * i, chiado(.08, 500, 2500, 7) * .4) for i in range(6)]), 1.2, .25), .9)
    salva('sombra', eco(som((0, varre(220, 90, .6) * env(.6, .08, 4)), (0, whoosh(.5, 400))), 1.4, .4), .6); salva('morte', eco(som((0, varre(200, 60, .7) * env(.7, .01, 4)), (.2, baque(60, .4)), (0, chiado(.5, 200, 1200, 5)))), .7)
    for n, a, b, d in (('uivo', 330, 520, 1.3), ('rosnado', 95, 70, .7), ('urro', 120, 62, 1.1), ('coaxo', 150, 95, .4), ('pio', 2300, 3100, .16)): t = t_(d); f = a + (b - a) * np.sin(np.pi * t / d) if n == 'uivo' else a + (b - a) * t / d; ph = 2 * np.pi * np.cumsum(f * (1 + .02 * np.sin(2 * np.pi * 6 * t))) / SR; x = sum(np.sin(k * ph) / k for k in range(1, 8)) * (1 + (.7 * fil(ru(d), None, 60) * 3 if n in ('rosnado', 'urro') else 0)); x = x * np.sin(np.pi * np.minimum(t / d, 1)) ** .6; salva(n, eco(fil(x, None, 2600 if n != 'pio' else 9000), .9, .25), .6)
    salva('clique', som((0, sino(1250, .07)), (0, chiado(.02, 2000, 8000))), .3); salva('abrir', som((0, whoosh(.18, 1600)), (.05, .5 * sino(700, .16))), .32); salva('fechar', som((0, whoosh(.15, 1000)), (.03, .4 * sino(480, .12))), .28); salva('moeda', som((0, sino(2350, .35)), (.07, sino(3140, .45)), (.13, .6 * sino(2790, .3))), .4); salva('item', som((0, sino(880, .22)), (.06, sino(1320, .3))), .35); salva('erro', som((0, varre(220, 180, .1)), (.12, varre(190, 150, .14))) , .3); salva('equipar', som((0, chiado(.09, 1500, 7000)), (.03, sino(1050, .3) * .6), (0, baque(130, .1))), .5)
    salva('forjar', eco(som(*[(i * .32, som((0, sino(1350 + 60 * i, .5)), (0, baque(140, .1)), (0, chiado(.05, 3000, 9000)))) for i in range(3)]), 1., .25), .7); salva('nivel', eco(som(*[(i * .11, sum(np.sin(2 * np.pi * f * m * t_(1.1)) / m for m in (1, 2, 3)) * env(1.1, .02, 4) * .4) for i, f in enumerate((392, 494, 587, 784, 988))]), 2., .35, 6000), .7); salva('missao', eco(som(*[(i * .15, sum(np.sin(2 * np.pi * f * m * t_(.9)) / m for m in (1, 2, 3, 4)) * env(.9, .02, 4) * .4) for i, f in enumerate((440, 554, 659))]), 1.8, .35), .6); salva('galope', som(*[(a, som((0, baque(95, .09)), (0, chiado(.05, 500, 2500)))) for a in (0, .11, .2)], (.39, np.zeros(100))), .4); salva('bau', eco(som((0, varre(140, 320, .35) * env(.35, .1, 3) * .5), (.25, chiado(.1, 400, 2500)), (.3, sino(1050, .6)), (.42, sino(1570, .7)))), .6)
def pesados():   # camadas: estalo na frente, corpo grave, entulho e cauda
    est = lambda d, n: sum((np.concatenate((np.zeros(int(a * SR)), chiado(.02, 1500, 9000, 7, .0005) * g.uniform(.2, 1), np.zeros(int(d * SR)))))[:int(d * SR)] for a in np.sort(g.uniform(0, d * .8, n)))
    sat = lambda x, k: np.tanh(x / np.abs(x).max() * k); fogo_ = lambda d, k=3: fil(ru(d), 90, 1400) * env(d, .03, k) * (1 + .6 * fil(ru(d), None, 14) * 9)
    salva('impacto', eco(sat(som((0, chiado(.03, 1800, 12000, 5, .0005) * 1.2), (0, 2.6 * varre(150, 28, .95, .4) * env(.95, .001, 4)), (.004, 1.1 * fil(ru(.5), 90, 900) * env(.5, .002, 6)), (.05, .55 * est(1.0, 46)), (.10, .5 * baque(44, .8))), 2.2), 2.0, .34, 2200), .95)
    salva('carga', eco(som((0, varre(70, 420, 1.0, 1.8) * np.linspace(0, 1, SR) ** 2 * .5), (0, fil(ru(1.0), 300, 3200) * np.linspace(0, 1, SR) ** 3 * .9), (.0, varre(140, 845, 1.0, 1.8) * np.linspace(0, 1, SR) ** 3 * .22)), .5, .2), .6)
    salva('feixe', eco(sat(som((0, chiado(.05, 900, 9000, 5, .0005) * 1.4), (0, 2. * varre(120, 34, .6, .5) * env(.6, .001, 3)), (.02, 1.5 * fogo_(1.0, 2.6)), (0, .5 * np.sign(varre(88, 62, .9)) * env(.9, .02, 3)), (.1, .4 * est(1.0, 40))), 1.8), 1.8, .3, 3000), .9)
    salva('fogo', eco(sat(som((0, chiado(.06, 700, 6000, 4, .002)), (0, 1.3 * varre(130, 45, .4) * env(.4, .003, 5)), (.01, 1.2 * fogo_(.8, 3.4)), (.08, .4 * est(.7, 22))), 1.5), 1.2, .25), .78)
    salva('explosao', eco(sat(som((0, chiado(.03, 1500, 12000, 5, .0005) * 1.5), (0, 2.8 * varre(170, 26, 1.1, .35) * env(1.1, .001, 4)), (.01, 1.6 * fogo_(1.3, 3)), (.08, .7 * est(1.4, 70)), (.16, .6 * baque(40, .9))), 2.4), 2.2, .36, 2600), .98)
    salva('terra', eco(sat(som((0, chiado(.03, 600, 5000, 5, .0005)), (0, 2.2 * varre(130, 32, .7, .45) * env(.7, .001, 4.5)), (.02, 1.0 * fil(ru(.7), 120, 1100) * env(.7, .01, 4) * (1 + 6 * fil(ru(.7), None, 25))), (.06, .6 * est(.9, 34))), 1.9), 1.5, .28, 1800), .9)
def nota(f, d, tipo):
    t = t_(d)
    if tipo == 'corda':                                   # violão/harpa: corda pinçada
        n = int(SR / f); b = g.uniform(-1, 1, n); b = np.convolve(np.tile(b, 3), np.ones(3) / 3, 'same')[n:2 * n]; m = len(t); L = int(np.ceil(m / n)); y = np.empty((L, n)); 
        for i in range(L): y[i] = b; b = .996 * (.52 * b + .48 * np.roll(b, 1))
        return y.ravel()[:m] * np.minimum(t / .002, 1) * np.minimum((d - t) / .05, 1)
    if tipo == 'flauta': v = 1 + .006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(t / .3, 1); p = 2 * np.pi * np.cumsum(f * v) / SR; return (np.sin(p) + .28 * np.sin(2 * p) + .1 * np.sin(3 * p) + .05 * fil(ru(d), f * .9, min(f * 3, 15000))) * np.minimum(t / .07, 1) * np.minimum((d - t) / .12, 1)
    if tipo == 'cama': return sum(np.sin(2 * np.pi * f * k * (1 + dt) * t + dt * 900) / k ** 1.5 for k in (1, 2, 3, 4) for dt in (-.003, .0, .0034)) * np.minimum(t / (d * .35), 1) * np.minimum((d - t) / (d * .35), 1)
    if tipo == 'baixo': return (np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t)) * np.minimum(t / .01, 1) * np.exp(-2.2 * t / d) * np.minimum((d - t) / .05, 1)
mi = lambda n: 440 * 2 ** ((n - 69) / 12)
def musica(nome, bpm, acordes, escala, sem, tambor=0, dens=.55, oit=12, cama=.32, comp=16):
    r = np.random.default_rng(sem); b = 60 / bpm; dur = comp * 4 * b; N = int(dur * SR); L = np.zeros(N + 4 * SR); Rr = L.copy()
    def poe(x, t0, v, pan=0.): i = max(int(t0 * SR), 0); x = x[:max(len(L) - i, 0)]; L[i:i + len(x)] += x * v * (1 - pan * .6); Rr[i:i + len(x)] += x * v * (1 + pan * .6)
    mel = escala[len(escala) // 2]; frase = [(r.random() < dens, r.choice([-2, -1, -1, 0, 1, 1, 2])) for _ in range(16)]
    for c in range(comp):
        ac = acordes[c % len(acordes)]; t0 = c * 4 * b; [poe(nota(mi(n), 4.4 * b, 'cama'), t0, cama * .11, (-.5, 0, .5)[k % 3]) for k, n in enumerate(ac)]; poe(nota(mi(ac[0] - 12), 2 * b, 'baixo'), t0, .34); poe(nota(mi(ac[0] - 12), 1.6 * b, 'baixo'), t0 + 2.5 * b, .24)
        pad = [0, 1, 2, 3, 2, 1, 2, 1]; ns = [ac[0], ac[1], ac[2], ac[0] + 12]
        for k in range(8): poe(nota(mi(ns[pad[k]]), 1.4 * b, 'corda'), t0 + k * .5 * b + r.normal(0, .006), .20 * (1.2 if k % 4 == 0 else .85), -.45)
        if c % 8 >= 2:
            t = 0
            for k in range(8):
                on, ps = frase[(k + 8 * (c % 2)) % 16]
                if on or k == 0: i = escala.index(mel); i = int(np.clip(i + ps, 0, len(escala) - 1)); mel = escala[i]; mel = min(escala, key=lambda e: abs(e - mel) + (0 if k % 4 else 2 * ((e - ac[0]) % 12 not in [(a - ac[0]) % 12 for a in ac]))); d = b * r.choice([.5, 1, 1.5], p=[.3, .5, .2]); poe(nota(mi(mel + oit), d + .1, 'flauta' if c % 16 < 10 else 'corda'), t0 + k * .5 * b, .15 if c % 16 < 10 else .26, .35)
        if tambor:
            for k in range(8):
                if k in (0, 3, 4) or (tambor > 1 and k in (6, 7)): poe(baque(62 if k in (0, 4) else 95, .28), t0 + k * .5 * b, .30 * tambor)
                poe(chiado(.06, 5000, 12000, 6), t0 + k * .5 * b, .05 * tambor, .4)
    X = np.stack((L, Rr), 1); h = fil(ru(2.2), 200, 4200) * np.exp(-4.5 * t_(2.2) / 2.2); h /= np.sqrt((h ** 2).sum()); rv = np.stack([fftconvolve(X[:, k], h)[:len(X)] for k in (0, 1)], 1); X = X + .22 * rv; X[:len(X) - N] += X[N:]; salva(nome, X[:N], .72, True)
def ambiente():
    N = 24; t = t_(N); vento = fil(ru(N), 120, 700) * (1 + .5 * np.sin(2 * np.pi * t / 12)) * .5
    def laco(x): k = SR; x = x.copy(); f = np.linspace(0, 1, k); x[:k] = x[:k] * f + x[-k:] * (1 - f); return x[:-k]
    pas = np.zeros(len(t))
    for _ in range(26): i = g.integers(0, len(t) - SR); f0 = g.uniform(2200, 4200); [pas.__setitem__(slice(j, j + len(q)), pas[j:j + len(q)] + q * g.uniform(.1, .5)) for k in range(g.integers(2, 6)) for q in [varre(f0, f0 * g.uniform(.8, 1.3), .09) * env(.09, .015, 3)] for j in [i + int(k * .13 * SR)] if j + len(q) < len(t)]
    salva('amb_mata', laco(vento * .5 + pas), .4, True); gri = fil(ru(N), 4200, 5200) * (np.sin(2 * np.pi * 17 * t) > .2) * (.5 + .5 * np.sin(2 * np.pi * t / 6)) ; sap = np.zeros(len(t)); [sap.__setitem__(slice(i, i + len(q)), sap[i:i + len(q)] + q) for _ in range(30) for i in [g.integers(0, len(t) - SR)] for q in [fil(np.sign(varre(g.uniform(110, 190), 90, .22)), 150, 900) * env(.22, .02, 3) * g.uniform(.3, 1)]]
    salva('amb_brejo', laco(vento * .3 + gri * .6 + sap * .8), .35, True); salva('amb_serra', laco(fil(ru(N), 250, 1100) * (1 + .7 * np.sin(2 * np.pi * t / 8)) + fil(ru(N), 1500, 2600) * .3 * (1 + np.sin(2 * np.pi * t / 6))), .4, True); salva('amb_chapada', laco(vento + fil(ru(N), 6000, 7500) * .10 * (np.sin(2 * np.pi * 23 * t) > 0)), .35, True)
    mu = fil(ru(N), 250, 1000) * .35 * (1 + .3 * np.sin(2 * np.pi * t * .7)); ma = np.zeros(len(t)); [ma.__setitem__(slice(i, i + len(q)), ma[i:i + len(q)] + q * .35) for a in (3, 3.7, 4.4, 12, 12.7, 13.4, 14.1) for i in [int(a * SR)] for q in [sino(1500, .5)]]; salva('amb_cidade', laco(mu + ma + pas * .4), .35, True)
A = lambda *n: list(n)
if __name__ == '__main__':
    q = sys.argv[1]
    if q == '0': efeitos()
    if q == '1': ambiente(); musica('mus_cidade', 92, [A(50, 57, 65), A(48, 55, 64), A(46, 53, 62), A(48, 55, 64), A(50, 57, 65), A(53, 60, 69), A(48, 55, 64), A(45, 57, 61)], [62, 64, 65, 67, 69, 72, 74, 76, 77], 5, 1)
    if q == '2': musica('mus_campo', 76, [A(48, 55, 64), A(45, 52, 60), A(53, 57, 60), A(43, 55, 59)], [60, 62, 64, 67, 69, 72, 74, 76], 8, 0, .45, 12, .42); musica('mus_noite', 62, [A(45, 52, 60), A(41, 53, 57), A(48, 55, 64), A(40, 52, 59)], [57, 60, 62, 64, 67, 69, 72], 14, 0, .32, 12, .55)
    if q == '3': musica('mus_perigo', 118, [A(45, 52, 60), A(46, 53, 62), A(45, 52, 60), A(43, 50, 59)], [57, 58, 60, 62, 64, 65, 69], 21, 2, .6, 0, .4); musica('mus_chefe', 138, [A(40, 47, 55), A(41, 48, 56), A(40, 47, 55), A(38, 45, 53), A(36, 48, 52), A(38, 50, 54), A(40, 47, 55), A(47, 51, 54)], [52, 53, 55, 57, 59, 60, 64], 33, 2, .7, 12, .45)
    if q == '4':
        musica('mus_masmorra', 66, [A(38, 45, 50), A(36, 43, 51), A(41, 48, 53), A(38, 45, 53)], [50, 51, 53, 55, 57, 58, 62], 41, 0, .28, 12, .62); whoosh = lambda d, f: fil(ru(d), f * .5, f * 1.8) * np.sin(np.pi * np.minimum(t_(d) / d, 1)) ** 2
        salva('agua', eco(som((0, varre(520, 180, .16) * env(.16)), (0, chiado(.35, 700, 5000, 5, .01)), (.09, .5 * varre(760, 300, .12) * env(.12))), .8, .2), .55); salva('fisgou', som((0, sino(1560, .18)), (.09, sino(2080, .26))), .5)
        t = t_(.5); salva('cacarejo', som(*[(i * .13, fil(np.sign(varre(620 + 60 * i, 420, .10)), 500, 3200) * env(.10, .01, 4) * .6) for i in range(3)], (.42, fil(np.sign(varre(560, 980, .22)), 500, 3600) * env(.22, .02, 3) * .7)), .35)
        d = 1.2; t = t_(d); ph = 2 * np.pi * np.cumsum(130 + 28 * np.sin(np.pi * t / d)) / SR; salva('mugido', eco(fil(sum(np.sin(k * ph) / k for k in range(1, 9)) * np.sin(np.pi * t / d) ** .5, 90, 1100), .8, .2), .5)
        N = 24; t = t_(N); got = np.zeros(len(t))
        for _ in range(22): i = int(g.integers(0, len(t) - SR)); k = sino(g.uniform(900, 1900), .5) * g.uniform(.1, .5); got[i:i + len(k)] += k
        x = fil(ru(N), 60, 260) * (1 + .5 * np.sin(2 * np.pi * t / 8)) * .8 + got; k = SR; f = np.linspace(0, 1, k); x[:k] = x[:k] * f + x[-k:] * (1 - f); salva('amb_masmorra', x[:-k], .4, True)
        x = fil(ru(N), 300, 1400) * (1 + .35 * np.sin(2 * np.pi * t / 5)) * .5 + fil(ru(N), 1200, 2600) * .15; k = SR; x[:k] = x[:k] * f + x[-k:] * (1 - f); salva('amb_arena', x[:-k], .4, True)
