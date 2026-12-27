"""Chãos que se repetem sem emenda: cor, relevo e ORMA (r sombra, g aspereza, b altura). uso: chaos.py <saida> <nome|todos> [px]"""
import numpy as np, sys, math, os
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from PIL import Image
def sst(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def fbm(n, esc, sem, oit=5, g=.5, est=(1, 1)):
    """Ruído periódico -1..1; esc = quantos morros cabem no ladrilho."""
    r = np.random.default_rng(sem); s = np.zeros((n, n)); a = 1.
    for o in range(oit):
        kx, ky = max(1, int(esc * 2 ** o * est[0])), max(1, int(esc * 2 ** o * est[1]))
        if max(kx, ky) > n // 2: break
        v = r.uniform(-1, 1, (ky, kx)); y, x = np.mgrid[0:n, 0:n]; s += a * map_coordinates(v, [y * ky / n, x * kx / n], order=3, mode='grid-wrap'); a *= g
    return s / np.abs(s).max()
def torce(I, dx, dy): n = len(I); y, x = np.mgrid[0:n, 0:n]; return I[np.round(y + dy).astype(int) % n, np.round(x + dx).astype(int) % n]
def lajes_ids(n, sem, linhas=9, col=(5, 9)):
    """Pedras em fiadas, algumas juntando duas fiadas; devolve número da pedra por pixel."""
    r = np.random.default_rng(sem); ids = np.zeros((n, n), int); ys = np.sort(np.linspace(0, n, linhas + 1)[:-1] + r.uniform(-.22, .22, linhas) * n / linhas).astype(int); k = 1
    for i, y0 in enumerate(ys):
        y1 = ys[(i + 1) % linhas]; faixa = (np.arange(y0, y1 if y1 > y0 else y1 + n)) % n; c = r.integers(*col); xs = np.sort((np.arange(c) / c + r.uniform(-.28, .28, c) / c + r.uniform()) % 1 * n).astype(int); lin = np.zeros(n, int)
        for j, x0 in enumerate(xs): x1 = xs[(j + 1) % c]; lin[np.arange(x0, x1 if x1 > x0 else x1 + n) % n] = k + j
        k0 = k; k += c; ids[faixa] = lin
        for j in range(c):   # meia pedra partida
            if r.uniform() < .14: m = (ids == k0 + j); yy = np.nonzero(m.any(1))[0]; q = yy[len(yy) // 2:]; s = np.zeros_like(m); s[q] = m[q]; ids[s] = k; k += 1
    return ids, k
def borda(ids): d = np.zeros(ids.shape, bool); [d.__ior__(ids != np.roll(ids, s, a)) for s, a in ((1, 0), (1, 1), (-1, 0), (-1, 1))]; n = len(d); t = np.tile(d, (3, 3))[n - 200:2 * n + 200, n - 200:2 * n + 200]; return distance_transform_edt(~t)[200:-200, 200:-200]
def fecha(nome, H, C, R, m, sai, forca=1.):   # H em metros, m = metros do ladrilho
    n = len(H); px = m / n; gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / (2 * px) * forca; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / (2 * px) * forca; N = np.stack((-gx, gy, np.ones_like(H)), -1); N /= np.linalg.norm(N, axis=-1, keepdims=True)
    b = lambda s: gaussian_filter(H, s * n / 2048, mode='wrap'); ao = np.clip(1 - sst(.0, .020, b(14) - H) * .55 - sst(.0, .030, b(50) - H) * .45, .15, 1); al = (H - H.min()) / (H.max() - H.min())
    im = lambda a, q: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{sai}/ch_{nome}_{q}.png'); im(C * (.5 + .5 * ao)[..., None], 'cor'); im(N * .5 + .5, 'rel'); im(np.stack((ao, np.clip(R, .1, 1), al), -1), 'orm')
def cor(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255
def tinge(C, k, c): return C + k[..., None] * (cor(c) - C)
def lajes(n, sai):
    r = np.random.default_rng(3); a, b, c = fbm(n, 5, 1), fbm(n, 24, 2), fbm(n, 110, 3, 3); w = n / 2048
    ids, k = lajes_ids(n, 7); ids = torce(ids, 16 * w * fbm(n, 9, 4) + 4 * w * b, 16 * w * fbm(n, 9, 5)); D = borda(ids) / w; D = D - 9 * sst(.0, .8, fbm(n, 16, 71)) - 26 * sst(.45, .85, fbm(n, 11, 72))
    v = lambda s: np.random.default_rng(s).uniform(-1, 1, k + 999)[ids]; y, x = np.mgrid[0:n, 0:n] / n
    gasto = 13 + 11 * a + 6 * b; top = sst(0, 1, (D - 4) / gasto) ** .55; crk = np.minimum(np.abs(fbm(n, 4, 11, 6) + .25 * v(21)), np.abs(fbm(n, 6, 12, 6) + .5 * v(22)) + .012); tr = sst(.016, .0, crk) * (v(23) > .35) * sst(-.5, .1, fbm(n, 7, 81))
    H = .030 * top + .009 * v(1) + .010 * top * (v(2) * (np.sin(x * T2) ) * .5 + v(3) * np.cos(y * T2) * .5) + .0045 * a * top + .0035 * b + .0016 * c - .020 * tr * top; las = sst(.25, .55, fbm(n, 13, 31) + .3 * v(24)) * top; H -= .010 * las
    ter = sst(.42, .15, top) + .8 * sst(.35, .75, fbm(n, 3, 41) + .3 * b); ter = np.clip(ter, 0, 1); H = np.maximum(H, -.004 + .016 * sst(.3, .8, fbm(n, 3, 41)) + .004 * b + .002 * c)
    C = np.ones((n, n, 1)) * cor('#6d645a'); C = C * (1 + .16 * v(5) + .13 * a + .12 * b + .10 * c)[..., None]; C = tinge(C, .35 * sst(-.1, .9, v(6)), '#5c5a58'); C = tinge(C, .30 * sst(.1, .9, v(7)), '#7a634c'); C = tinge(C, .75 * las * sst(-.5, .5, b), '#8d7d6b'); C = tinge(C, .85 * tr, '#1c1611'); C = tinge(C, .30 * sst(.72, .98, top) * sst(20, 6, D), '#a39480'); C = tinge(C, ter * .9, '#3b2e22'); C = tinge(C, .5 * sst(.45, .85, fbm(n, 6, 61) + .3 * b), '#2f2820')
    fecha('lajes', H, C, .82 + .08 * b - .10 * sst(.8, 1, top) + .1 * ter, 4., sai, 1.15)
def terra(n, sai):   # terra batida: torrões, grão fino, pedrinha e palha
    from PIL import ImageDraw
    a, b, c, e = fbm(n, 5, 101), fbm(n, 24, 102), fbm(n, 90, 103, 4), fbm(n, 300, 107, 2); r = np.random.default_rng(9); tor = np.abs(fbm(n, 34, 104, 4)); H = .020 * a + .012 * tor + .006 * b + .004 * c + .0022 * e; C = np.ones((n, n, 1)) * cor('#6a5139'); C = C * (1 + .13 * a + .12 * b + .16 * c + .12 * e)[..., None]; C = tinge(C, .45 * sst(.0, .6, fbm(n, 6, 105)), '#4d3a28'); C = tinge(C, .35 * sst(.15, .7, fbm(n, 9, 106)), '#8c7050'); C = tinge(C, .22 * sst(.07, .0, tor), '#35271a')
    _pedrinhas(n, H, C, 2600, ['#85725c', '#6f6152', '#957f60', '#5a4c3e', '#a08d70'], 9, 30, .30); L = Image.fromarray((np.clip(C, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(L); q = n / 2048
    for i in range(700): x, y = r.uniform(0, n, 2); t = r.uniform(0, T2); l = r.uniform(12, 40) * q; d.line([(x, y), (x + math.cos(t) * l, y + math.sin(t) * l)], fill=tuple(int(v * 255) for v in cor(['#8f7748', '#5e4a2c', '#a8905c'][i % 3]) * r.uniform(.7, 1.05)), width=max(1, int(2 * q)))
    fecha('terra', H, np.asarray(L) / 255., .92 + .05 * b, 4., sai, 1.2)
def _laminas(n, sai, nome, fundo, cores, q, comp, larg, sem, seco=.12, trevo=0, deita=.8, asp=.9):
    """Gramado visto de cima: tufos que abrem para todo lado, cada folha com lado claro e escuro, as de baixo na sombra."""
    from PIL import ImageDraw
    r = np.random.default_rng(sem); k = n / 2048; a, b, c = fbm(n, 4, sem + 1), fbm(n, 11, sem + 2), fbm(n, 40, sem + 3); C0 = np.ones((n, n, 1)) * cor(fundo) * (1 + .25 * b + .2 * c)[..., None]
    L = Image.fromarray((np.clip(C0, 0, 1) * 255).astype(np.uint8)); hh = Image.new('F', (n, n), 0.); d1, d2 = ImageDraw.Draw(L), ImageDraw.Draw(hh); K = np.array([cor(x) for x in cores]); nt = q // 14; tu = r.uniform(0, n, (nt, 2)); to = r.uniform(0, 1, nt) ** 1.0
    for i in range(q):
        z = i / q; j = r.integers(nt); ang = r.uniform(0, T2); cx, cy = tu[j]; R = abs(r.normal(0, 16)) * k; x, y = (cx + math.cos(ang) * R) % n, (cy + math.sin(ang) * R) % n; m = a[int(y) % n, int(x) % n]; l = r.uniform(*comp) * k * (.8 + .5 * to[j]); w = r.uniform(*larg) * k
        g = K[min(int(np.clip(to[j] * .55 + .30 * (m + 1) / 1.3 + r.normal(0, .12), 0, .999) * len(K)), len(K) - 1)]
        if r.uniform() < seco: g = cor('#8d7a48')
        f = (.38 + .72 * z ** .8) * r.uniform(.85, 1.15); t = ang + r.normal(0, .35); cv = r.uniform(-.7, .7); pts = []
        for s in (0, .33, .66, 1.): an = t + cv * s; pts.append((x + math.cos(an) * l * s * deita, y + math.sin(an) * l * s * deita, w * (1 - s) ** .7 * (.6 + .8 * min(s * 3, 1)) + .3 * k, an))
        e = [(px + math.sin(an) * w_, py - math.cos(an) * w_) for px, py, w_, an in pts]; d = [(px - math.sin(an) * w_, py + math.cos(an) * w_) for px, py, w_, an in pts]; me = [(p[0], p[1]) for p in pts]; luz = .5 + .5 * math.sin(t + .8); c1 = tuple(int(v) for v in np.clip(g * 255 * f * (1.12 + .16 * luz), 0, 255)); c2 = tuple(int(v) for v in np.clip(g * 255 * f * (.92 - .20 * luz), 0, 255))
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if not (-160 * k < x + ox < n + 160 * k and -160 * k < y + oy < n + 160 * k): continue
                o = lambda P: [(px + ox, py + oy) for px, py in P]; d1.polygon(o(e + me[::-1]), fill=c1); d1.polygon(o(me + d[::-1]), fill=c2); d2.polygon(o(e + d[::-1]), fill=.004 + .040 * z)
        if trevo and r.uniform() < trevo:
            tx, ty = r.uniform(0, n, 2); rt = r.uniform(9, 15) * k; g2 = cor('#5f7f3a') * f
            for h_ in range(3): an = ang + h_ * T2 / 3; px, py = tx + math.cos(an) * rt, ty + math.sin(an) * rt; d1.ellipse([px - rt * .85, py - rt * .85, px + rt * .85, py + rt * .85], fill=tuple(int(v) for v in np.clip(g2 * 255 * (1 + .1 * h_), 0, 255))); d2.ellipse([px - rt, py - rt, px + rt, py + rt], fill=.02 + .03 * z)
    C = np.asarray(L) / 255.; H = .02 * a + gaussian_filter(np.asarray(hh), .8 * k * 2, mode='wrap'); fecha(nome, H, C * (1 + .10 * a + .08 * b)[..., None], asp + 0 * a, 4., sai, .85)
def grama(n, sai): _laminas(n, sai, 'grama', '#2a2412', ['#46592a', '#536b2e', '#647a35', '#75853f', '#8a8f4c'], 60000, (55, 125), (4.5, 8.5), 201, .10, .012)
def areia(n, sai):
    a, b, c = fbm(n, 4, 301), fbm(n, 20, 302), fbm(n, 200, 303, 2); y, x = np.mgrid[0:n, 0:n] / n; o = np.sin(T2 * (14 * y + 1.2 * a + .25 * b)); H = .010 * (1 - np.abs(o) ** .7) + .012 * a + .003 * b + .0010 * c; C = np.ones((n, n, 1)) * cor('#9a7f60') * (1 + .10 * a + .08 * b + .08 * c + .08 * o)[..., None]; fecha('areia', H, C, .95 + 0 * a, 4., sai, 1.)
def _pedrinhas(n, H, C, qtd, cores, sem, mx=46, alto=.30):
    r = np.random.default_rng(sem)
    for i in range(qtd):
        R = min(r.pareto(2.2) * 6 + 4, mx) * n / 2048; cx, cy = r.uniform(0, n, 2); k = int(R * 1.5) + 2; Y, X = np.mgrid[-k:k + 1, -k:k + 1]; t = r.uniform(0, math.pi); u = (X * math.cos(t) + Y * math.sin(t)) / R; v = (-X * math.sin(t) + Y * math.cos(t)) / (R * r.uniform(.55, 1)); an = np.arctan2(v, u); d = np.hypot(u, v) * (1 + .12 * np.sin(an * 3 + t * 5) + .08 * np.sin(an * 5 + t)); m = sst(1., .72, d); IY, IX = (Y + int(cy)) % n, (X + int(cx)) % n
        H[IY, IX] += m * R * 2 / n * 4 * alto * (1 - .25 * d + .25 * (u * math.sin(t) + v * .4)); c0 = cor(cores[r.integers(len(cores))]) * r.uniform(.75, 1.15); C[IY, IX] += (m * .9)[..., None] * (c0 - C[IY, IX])
def _celas(n, m, sem, wx, wy):   # quebra em lascas: borda (0 na emenda) e plano inclinado de cada uma
    from scipy.spatial import cKDTree
    r = np.random.default_rng(sem); P = np.array([((i + r.uniform(.05, .95)) / m, (j + r.uniform(.05, .95)) / m) for i in range(m) for j in range(m)]); T = np.concatenate([P + (u, v) for u in (-1, 0, 1) for v in (-1, 0, 1)]); y, x = np.mgrid[0:n, 0:n] / n; Q = np.column_stack(((x + wx).ravel(), (y + wy).ravel())); d, i = cKDTree(T).query(Q, k=2); k = i[:, 0] % len(P); D = Q - T[i[:, 0]]; t = r.normal(0, 1, (len(P), 2))[k]; f = lambda a: a.reshape(n, n); return f((d[:, 1] - d[:, 0]) * m), f((D * t).sum(1) * m), f(r.uniform(-1, 1, len(P))[k])
def pedra(n, sai):   # rocha viva partida em lascas, para encostas
    a, b, c = fbm(n, 4, 401), fbm(n, 22, 402), fbm(n, 120, 403, 3); g1, p1, v1 = _celas(n, 5, 41, .030 * a + .006 * b, .030 * fbm(n, 5, 409) + .006 * b); g2, p2, v2 = _celas(n, 15, 42, .012 * b, .012 * fbm(n, 20, 410)); f1, f2 = sst(0, .22, g1 + .05 * b), sst(0, .20, g2 + .06 * b)
    H = .050 * v1 + .045 * p1 + .030 * f1 + .012 * v2 + .014 * p2 + .007 * f2 + .012 * a + .005 * b + .0025 * c; C = np.ones((n, n, 1)) * cor('#686058') * (1 + .16 * v1 + .10 * v2 + .10 * a + .12 * b + .12 * c)[..., None]; C = tinge(C, .5 * sst(.1, .8, fbm(n, 6, 406)), '#7a6a57'); C = tinge(C, .35 * sst(.2, .8, fbm(n, 9, 407)), '#4a4c48'); C = tinge(C, .75 * (1 - f1) + .25 * (1 - f2), '#2b231c'); fecha('pedra', H, C, .84 + .08 * b, 4., sai, .9)
def rubra(n, sai):   # terra vermelha do sertão, rachada de seca
    from scipy.spatial import cKDTree
    r = np.random.default_rng(5); a, b, c = fbm(n, 5, 501), fbm(n, 26, 502), fbm(n, 150, 503, 3); m = 13; P = np.array([((i + r.uniform(.12, .88)) / m, (j + r.uniform(.12, .88)) / m) for i in range(m) for j in range(m)]); T = np.concatenate([P + (u, v) for u in (-1, 0, 1) for v in (-1, 0, 1)]); y, x = np.mgrid[0:n, 0:n] / n; d, i = cKDTree(T).query(np.column_stack(((x + .010 * a + .005 * b).ravel(), (y + .010 * fbm(n, 6, 504)).ravel())), k=2, workers=1); g = ((d[:, 1] - d[:, 0]) * m).reshape(n, n); v = r.uniform(-1, 1, len(P))[i[:, 0] % len(P)].reshape(n, n); so = sst(-.35, .25, fbm(n, 3, 505)); f = sst(.10, .02, g + .03 * b) * so
    H = .014 * a - .016 * f + .006 * sst(0, .5, g) * so + .004 * b + .0018 * c + .004 * v * so; C = np.ones((n, n, 1)) * cor('#8a4f33') * (1 + .14 * a + .10 * b + .10 * c + .10 * v * so)[..., None]; C = tinge(C, .45 * (1 - so), '#9c6842'); C = tinge(C, .8 * f, '#3a1d12'); e = fbm(n, 260, 508, 2); C *= (1 + .13 * e)[..., None]; H += .0022 * e; _pedrinhas(n, H, C, 2400, ['#8a5a40', '#a5744f', '#6e4632', '#b98c66'], 506, 30); fecha('rubra', H, C, .93 + .04 * b, 4., sai, 1.15)
def neve(n, sai):   # neve batida pelo vento, com pedra e gelo aparecendo
    a, b, c = fbm(n, 3, 601), fbm(n, 12, 602, est=(1, 2.4)), fbm(n, 160, 603, 2); H = .045 * a + .016 * b + .0012 * c; C = np.ones((n, n, 1)) * cor('#b9c3d0') * (1 + .06 * a + .05 * b + .04 * c)[..., None]; C = tinge(C, .45 * sst(.0, -.7, a), '#8595ab'); _pedrinhas(n, H, C, 130, ['#6b6d72', '#54565c', '#7d8590'], 606, 40, .22); fecha('neve', H, C, .72 + .12 * b, 4., sai, 1.)
def lama(n, sai):   # brejo: lama com poças e raízes
    a, b, c = fbm(n, 4, 701), fbm(n, 20, 702), fbm(n, 130, 703, 3); rz = sst(.035, .0, np.abs(fbm(n, 5, 704, 4))) * sst(-.2, .3, fbm(n, 3, 705)); H = .035 * a + .010 * b + .003 * c + .018 * rz; po = sst(-.10, -.26, fbm(n, 9, 708, 3) + .15 * b); H = H * (1 - po) - .020 * po; C = np.ones((n, n, 1)) * cor('#3c3322') * (1 + .20 * a + .16 * b + .14 * c)[..., None]; C = tinge(C, .5 * sst(.1, .7, fbm(n, 7, 706)), '#4b4a28'); C = tinge(C, .7 * rz, '#5a4630'); C = tinge(C, .8 * po, '#1c1d18'); _pedrinhas(n, H, C, 260, ['#4a4236', '#5a5140'], 707, 24); fecha('lama', H, C, .70 + .12 * b - .52 * po - .10 * sst(0, -.2, a), 4., sai, 1.1)
def folhas(n, sai):   # serrapilheira: folhas secas, gravetos, musgo
    from PIL import ImageDraw
    r = np.random.default_rng(801); a, b = fbm(n, 5, 802), fbm(n, 30, 803); q = n / 1024; C0 = np.ones((n, n, 1)) * cor('#2e2416') * (1 + .2 * a + .2 * b)[..., None]; L = Image.fromarray((np.clip(C0, 0, 1) * 255).astype(np.uint8)); h = Image.new('F', (n, n), 0.); d1, d2 = ImageDraw.Draw(L), ImageDraw.Draw(h); K = ['#6d4a26', '#59371d', '#7d6032', '#473a20', '#80502a', '#514a26']
    for i in range(9000):
        x, y = r.uniform(0, n, 2); t = r.uniform(0, T2); z = i / 9000; l = r.uniform(7, 17) * q; w = l * r.uniform(.28, .46); c0 = cor(K[r.integers(6)]) * r.uniform(.5, 1.1) * (.55 + .5 * z); gr = r.uniform() < .05; l = l * 3.2 if gr else l; w = 1.1 * q if gr else w; u = np.array((math.cos(t), math.sin(t))); v = np.array((-u[1], u[0])); pf = [(-1, 0), (-.45, .8), (.2, .95), (.7, .5), (1.05, 0), (.7, -.5), (.2, -.95), (-.45, -.8)]; cv = r.uniform(-.25, .25)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                p = np.array((x + ox, y + oy))
                if p.min() < -60 * q or p.max() > n + 60 * q: continue
                po = [tuple(p + u * l * e + v * (w * f + cv * l * e * e)) for e, f in pf]; d1.polygon(po, fill=tuple((np.clip(c0, 0, 1) * 255).astype(int))); d1.polygon([po[0]] + po[4:], fill=tuple((np.clip(c0 * .78, 0, 1) * 255).astype(int))); d1.line([po[0], po[4]], fill=tuple((np.clip(c0 * 1.3, 0, 1) * 255).astype(int)), width=1); d2.polygon(po, fill=.006 + .022 * z + .004 * r.uniform())
    C = np.asarray(L) / 255.; H = .012 * a + gaussian_filter(np.asarray(h), .8, mode='wrap') + .002 * b; mu = sst(.35, .7, fbm(n, 4, 804)); C = tinge(C, .55 * mu, '#3b4420'); fecha('folhas', H, C, .93 + 0 * a, 4., sai, .7)
JOGO = ['grama', 'terra', 'pedra', 'lajes', 'rubra', 'neve', 'lama', 'folhas']   # ordem das 8 camadas do mundo
def pacote(sai, dest, n):
    """Duas imagens de 8 fatias: cor + altura (alfa) e relevo xy + aspereza."""
    A, B = [], []
    for t in JOGO:
        L = lambda q: Image.open(f'{sai}/ch_{t}_{q}.png').convert('RGB'); c, r_, o = (np.asarray(L(q)) for q in ('cor', 'rel', 'orm')); A.append(np.dstack((c, o[..., 2]))); B.append(np.dstack((r_[..., :2], o[..., 1])))
    # 512 e SEM compressão de vídeo (compress/mode=0): o Godot 4.3 lê além da memória ao enviar Texture2DArray comprimida e o Android fecha o jogo na abertura
    def junta(L): return np.concatenate([np.stack([np.asarray(Image.fromarray(q[..., c]).resize((512, 512), Image.BOX)) for c in range(q.shape[2])], -1) for q in L], 0)
    Image.fromarray(junta(A)).save(f'{dest}/chao_cor.png'); Image.fromarray(junta(B)).save(f'{dest}/chao_rel.png')
T2 = math.tau; TIPOS = dict(lajes=lajes, terra=terra, grama=grama, areia=areia, pedra=pedra, rubra=rubra, neve=neve, lama=lama, folhas=folhas)
if __name__ == '__main__':
    if sys.argv[1] == 'pacote': pacote(sys.argv[2], sys.argv[3], 1024); sys.exit()
    sai, q = sys.argv[1:3]; n = int(sys.argv[3]) if len(sys.argv) > 3 else 1024; os.makedirs(sai, exist_ok=True); [TIPOS[t](n, sai) for t in (TIPOS if q == 'todos' else q.split(','))]
