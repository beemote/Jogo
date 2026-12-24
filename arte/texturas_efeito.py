"""Texturas das magias: rachadura redonda (racha.png) e comprida (racha_linha.png). R fenda, G distância com ruído, B fuligem."""
import numpy as np; from PIL import Image; from scipy.spatial import cKDTree; from scipy.ndimage import gaussian_filter as gf, zoom
R = np.random.default_rng(7)
def ruido(h, w, e, o=4):
    s = np.zeros((h, w)); a = 1.
    for k in range(o):
        n = max(2, int(h / e * 2 ** k)); m = max(2, int(w / e * 2 ** k)); s += a * zoom(R.random((n + 1, m + 1)), (h / (n + 1), w / (m + 1)), order=3)[:h, :w]; a *= .5
    return (s - s.min()) / np.ptp(s)
def fendas(x, y, P):   # distância até a borda entre células, com largura igual em todo lado
    d, i = cKDTree(P).query(np.stack([x.ravel(), y.ravel()], 1), k=2); e = (d[:, 1] - d[:, 0]).reshape(x.shape); a, b = P[i[:, 0]], P[i[:, 1]]; g = np.linalg.norm(a - b, axis=1).reshape(x.shape); return e * (d[:, 1] + d[:, 0]).reshape(x.shape) / (2 * g + 1e-6)
def redonda(n=768):
    y, x = np.mgrid[-1:1:n * 1j, -1:1:n * 1j]; wx, wy = (ruido(n, n, 150) - .5) * .28, (ruido(n, n, 150) - .5) * .28; X, Y = x + wx, y + wy; r = np.hypot(x, y); a = np.arctan2(Y, X)
    q = R.random(150) ** .75 * 1.15; g = R.random(150) * 2 * np.pi; e1 = fendas(X, Y, np.stack([np.cos(g) * q, np.sin(g) * q], 1))
    q = R.random(620) ** .6 * 1.15; g = R.random(620) * 2 * np.pi; e2 = fendas(X, Y, np.stack([np.cos(g) * q, np.sin(g) * q], 1))
    f = np.exp(-(e1 / (.021 * (1.35 - np.clip(r, 0, 1)))) ** 1.3) + .8 * np.exp(-e2 / .009) * (1 - np.clip(r * 1.1, 0, 1))
    raios = np.zeros_like(r)
    for k in range(13):
        a0 = k * 2 * np.pi / 13 + R.uniform(-.2, .2); L = R.uniform(.55, 1.); d = np.abs((a - a0 + np.pi) % (2 * np.pi) - np.pi) * np.hypot(X, Y); raios = np.maximum(raios, np.exp(-d / (.020 * np.clip(1 - r / L, .02, 1))) * (r < L))
    f = np.clip(np.maximum(f, raios), 0, 1); m = ruido(n, n, 110); f *= np.clip((1.02 + (m - .5) * .55 - r) * 5, 0, 1)
    G = np.clip(r + (ruido(n, n, 90) - .5) * .3, 0, 1); B = np.clip((.80 + (ruido(n, n, 120, 5) - .5) * 1.1 - r) * 2.4, 0, 1) * np.clip((.98 - r) * 6, 0, 1) * (.65 + .35 * ruido(n, n, 30))
    return f, G, B
def comprida(h=1024, w=256):
    y, x = np.mgrid[0:4:h * 1j, -1:1:w * 1j]; X = x + .22 * np.sin(y * np.pi * 1.0 + 1) * .5 + (ruido(h, w, 60) - .5) * .35
    n = 46; px = R.uniform(-1.1, 1.1, n); py = R.uniform(0, 4, n); P = np.concatenate([np.stack([px, py * .38 + k * 1.52], 1) for k in (-1, 0, 1)]); e = fendas(X, y * .38, P)
    f = np.clip(np.exp(-(e / .020) ** 1.2), 0, 1); return f, np.abs(x), np.clip((.8 + (ruido(h, w, 60, 5) - .5) * .9 - np.abs(x)) * 2.5, 0, 1)
for n, c in (('racha', redonda()), ('racha_linha', comprida())): Image.fromarray((np.stack(c, -1) * 255).astype(np.uint8)).save(f'texturas/{n}.png')
def liso(n=256):   # ruído macio que se repete, para as chamas
    f = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None] ** 2; c = []
    for k, (a, s) in enumerate(((.030, 1.6), (.018, 1.2), (.05, 1.8))):
        z = np.fft.ifft2(np.fft.fft2(R.normal(size=(n, n))) * np.exp(-f / (2 * a * a)) / (f + (a * .22) ** 2) ** (s / 4)).real; z = z.argsort(None).argsort().reshape(n, n) / n / n; c.append(z)
    return np.stack(c, -1)
Image.fromarray((liso() * 255).astype(np.uint8)).save('texturas/ruido_liso.png')
