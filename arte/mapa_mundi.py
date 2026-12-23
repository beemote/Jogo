"""Costura os mapas das zonas num mapa do continente: dados/continente.png (19 x 13 casas de 96 px)."""
import sys, os, io, json; sys.path.insert(0, 'testes'); from zn import le
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
C = 96; G = json.load(open('dados/continente.json')); K = Image.new('RGB', (19 * C, 13 * C), '#1d3a4a'); M = Image.new('L', K.size, 0)
for z in G:
    im = Image.open('dados/mapa.png') if z['id'] == 'porto_ipe' else Image.open(io.BytesIO(le(f"dados/z/{z['id']}.zn")[1][5]))
    K.paste(im.convert('RGB').resize((C, C), Image.LANCZOS), (z['gx'] * C, z['gy'] * C)); ImageDraw.Draw(M).rectangle((z['gx'] * C, z['gy'] * C, z['gx'] * C + C - 1, z['gy'] * C + C - 1), fill=255)
b = K.filter(ImageFilter.GaussianBlur(7)); costura = Image.new('L', K.size, 0); d = ImageDraw.Draw(costura)   # borra só as emendas
for i in range(20): d.rectangle((i * C - 5, 0, i * C + 5, K.size[1]), fill=255)
for j in range(14): d.rectangle((0, j * C - 5, K.size[0], j * C + 5), fill=255)
K = Image.composite(b, K, costura.filter(ImageFilter.GaussianBlur(5)))
mar = Image.new('RGB', K.size, '#1d3a4a'); raso = M.filter(ImageFilter.GaussianBlur(16)); mar = Image.composite(Image.new('RGB', K.size, '#4f8a92'), mar, raso.point(lambda v: min(255, int(v * 1.5))))
r = np.random.default_rng(7); H, W = K.size[1], K.size[0]
def ruido(q): return np.asarray(Image.fromarray(r.uniform(-1, 1, (H // q + 2, W // q + 2)).astype('f4')).resize((W, H), Image.BICUBIC))   # entorta as divisas dos biomas
dx, dy = [sum(a * ruido(q) for q, a in ((60, 26), (26, 12), (9, 4))) for _ in range(2)]; Y, X = np.mgrid[0:H, 0:W]; I = (np.clip(Y + dy, 0, H - 1).astype(int), np.clip(X + dx, 0, W - 1).astype(int))
liso = Image.fromarray(np.asarray(K)[I]); perto = np.minimum.reduce([X % C, C - X % C, Y % C, C - Y % C]); m = Image.fromarray((np.clip((30 - perto) / 16, 0, 1) * 255).astype('u1')); K = Image.composite(liso, K, m); M = Image.fromarray(np.asarray(M)[I])
Image.composite(K, mar, M.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(5)).point(lambda v: max(0, min(255, (v - 60) * 2)))).save('dados/continente.png')
