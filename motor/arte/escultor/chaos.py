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
def terra(n, sai):
    a, b, c = fbm(n, 6, 101), fbm(n, 30, 102), fbm(n, 140, 103, 3); r = np.random.default_rng(9); H = .020 * a + .010 * np.abs(fbm(n, 14, 104)) + .005 * b + .0022 * c; C = np.ones((n, n, 1)) * cor('#54412f'); C = C * (1 + .20 * a + .15 * b + .14 * c)[..., None]; C = tinge(C, .5 * sst(.1, .7, fbm(n, 5, 105)), '#3a2c1f'); y, x = np.mgrid[0:n, 0:n]
    for i in range(1500):   # pedrinhas
        R = r.pareto(2.2) * 6 + 4; R = min(R, 46) * n / 2048; cx, cy = r.uniform(0, n, 2); k = int(R * 1.5) + 2; Y, X = np.mgrid[-k:k + 1, -k:k + 1]; t = r.uniform(0, math.pi); u = (X * math.cos(t) + Y * math.sin(t)) / R; v = (-X * math.sin(t) + Y * math.cos(t)) / (R * r.uniform(.55, 1)); an = np.arctan2(v, u); d = np.hypot(u, v) * (1 + .12 * np.sin(an * 3 + t * 5) + .08 * np.sin(an * 5 + t)); m = sst(1.02, .78, d); IY, IX = (Y + int(cy)) % n, (X + int(cx)) % n
        H[IY, IX] += m * R * 2 / n * 4 * .30 * (1 - .25 * d + .25 * (u * math.sin(t) + v * .4)); c0 = cor(['#7d6d5c', '#6a5f54', '#8b7458', '#514a43'][r.integers(4)]) * r.uniform(.75, 1.15); C[IY, IX] += (m * .9)[..., None] * (c0 - C[IY, IX])
    fecha('terra', H, C, .92 + .05 * b, 4., sai, 1.2)
def grama(n, sai):
    r = np.random.default_rng(12); C = np.ones((n, n, 3)) * cor('#241d12'); H = .01 * fbm(n, 8, 201); a = fbm(n, 5, 202)
    from PIL import ImageDraw
    S_ = 3; L = Image.new('RGB', (n * 1, n * 1), tuple((cor('#241d12') * 255).astype(int))); hh = Image.new('F', (n, n), 0.); d1, d2 = ImageDraw.Draw(L), ImageDraw.Draw(hh)
    for i in range(26000):
        x, y = r.uniform(0, n, 2); t = r.uniform(0, T2) ; l = r.uniform(16, 52) * n / 2048; w = r.uniform(1.4, 3.6) * n / 2048; z = i / 26000; q = a[int(y), int(x)]; base = (cor('#5b5a2c') if r.uniform() < .55 + .5 * q else cor('#7a6536')) * r.uniform(.45, 1.1) * (.55 + .55 * z); cv = r.uniform(-.5, .5)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if not (-60 < x + ox < n + 60 and -60 < y + oy < n + 60): continue
                p = [(x + ox + math.cos(t + cv * s) * l * s, y + oy + math.sin(t + cv * s) * l * s) for s in (0, .5, 1)]; d1.line(p[:2], fill=tuple((base * 200).astype(int)), width=max(1, int(w + .5))); d1.line(p[1:], fill=tuple((base * 255).astype(int)), width=max(1, int(w * .6 + .5))); d2.line(p, fill=.004 + .020 * z, width=max(1, int(w + .5)))
    C = np.asarray(L) / 255.; H = H + gaussian_filter(np.asarray(hh), .7, mode='wrap'); fecha('grama', H, C * (1 + .15 * a)[..., None], .93 + 0 * a, 4., sai, .8)
def areia(n, sai):
    a, b, c = fbm(n, 4, 301), fbm(n, 20, 302), fbm(n, 200, 303, 2); y, x = np.mgrid[0:n, 0:n] / n; o = np.sin(T2 * (14 * y + 1.2 * a + .25 * b)); H = .010 * (1 - np.abs(o) ** .7) + .012 * a + .003 * b + .0010 * c; C = np.ones((n, n, 1)) * cor('#9a7f60') * (1 + .10 * a + .08 * b + .08 * c + .08 * o)[..., None]; fecha('areia', H, C, .95 + 0 * a, 4., sai, 1.)
T2 = math.tau; TIPOS = dict(lajes=lajes, terra=terra, grama=grama, areia=areia)
if __name__ == '__main__':
    sai, q = sys.argv[1:3]; n = int(sys.argv[3]) if len(sys.argv) > 3 else 1024; os.makedirs(sai, exist_ok=True); [TIPOS[t](n, sai) for t in (TIPOS if q == 'todos' else q.split(','))]
