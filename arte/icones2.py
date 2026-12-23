"""Ícones da 2.0: armas novas, conjuntos com enfeites, cargas, comidas, poções e montarias. uso: icones2.py <icones> <gente.pk> <modelos> parte de"""
import pickle, icones as I; from icones import *; import armas2, enfeites
from PIL import Image
OMB = (.215, .005, 1.425)
CONJ = {'placa': [(1.15, 1.02, .72), (.82, .66, .52), (.72, .42, .38), (.78, .92, 1.22), (1.22, 1.14, 1.05)], 'couro': [(.70, .95, .62), (1.18, .82, .55), (.55, .50, .52), (.68, .72, 1.02), (1.10, .62, .66)], 'pano': [(.62, .78, 1.18), (.80, 1.02, .58), (1.22, .52, .42), (.62, .54, 1.12), (1.28, 1.22, 1.08)]}
R_ = lambda d, c, **k: d.torno([(.3, 0), (.52, .12), (.58, .34), (.50, .36)], c, n=16, **k)
def saco(d, c, topo, faixa): d.torno([(.30, 0), (.46, .10), (.50, .38), (.40, .66), (.20, .76)], c, n=14); d.torno([(.21, .74), (.25, .78), (.21, .82)], faixa, n=12); d.torno([(.20, .80), (.30, .92), (.26, .96)], c, n=12); d.torno([(.004, .90), (.24, .90)], topo, n=12)
def caixote(d, c, c2): d.caixa((0, 0, .30), (.50, .38, .28), c, ch=.02); [d.caixa((s * .44, 0, .30), (.07, .40, .30), c2, ch=.01) for s in (-1, 1)]
def carga(d, t):
    if t == 1: saco(d, '#e8d6a8', '#fff6dc', '#b8602e')
    if t == 2: d.torno([(.20, 0), (.42, .20), (.46, .46), (.28, .72), (.22, .80), (.32, .92)], '#c2532e', n=16); d.torno([(.462, .42), (.47, .46), (.45, .52)], '#f0dcb0', n=16); d.torno([(.40, .16), (.43, .20), (.44, .25)], '#3a2a2a', n=16)
    if t == 3: caixote(d, '#8a6a4a', '#5f4630'); [d.pedra((x, -.02, .66), (.34, .09, .10), '#a8703a', achata=1, irr=.02, det=3) for x in (0,)]; [d.pedra((.05, y, .62), (.36, .08, .09), '#8a5a30', achata=1, irr=.02, det=3) for y in (-.2, .2)]
    if t == 4: d.cil((0, 0, .0), (0, 0, .32), .52, .52, '#f2c84a', n=20); d.cil((0, 0, .32), (0, 0, .60), .44, .44, '#ffe08a', n=20); [d.pedra((C(i * 1.7) * .3, S(i * 1.7) * .3, .60), .05, '#d8a030', det=2) for i in range(5)]
    if t == 5: d.torno([(.18, 0), (.34, .14), (.36, .34), (.22, .52), (.26, .58)], '#6a4a2a', n=14); d.torno([(.004, .60), (.22, .56)], '#6fae3a', n=14); d.cil((.02, 0, .5), (.26, -.05, .98), .022, .022, '#d8dce4', n=6, metal=.9); [d.cristal((C(i * 1.1) * .15, S(i * 1.1) * .15, .56), (C(i * 1.1) * .24, S(i * 1.1) * .24, .68), .05, '#7cc04a') for i in range(6)]
    if t == 6: d.torno([(.28, 0), (.36, .12), (.36, .45), (.26, .58), (.26, .66)], '#ffb81e', n=14, brilho=.35); d.cil((0, 0, .64), (0, 0, .76), .30, .30, '#c9a25a', n=14); [d.cristal((C(i * T2 / 5) * .06 + .30, S(i * T2 / 5) * .06 - .2, .70), (C(i * T2 / 5) * .17 + .30, S(i * T2 / 5) * .17 - .2, .74), .05, '#ff9ad0') for i in range(5)]
    if t == 7: d.cil((0, 0, 0), (0, 0, .80), .42, .42, '#5a3a28', n=16); [d.cil((0, 0, z), (0, 0, z + .07), .435, .435, '#3a3a42', n=16, metal=.9) for z in (.10, .62)]; d.pedra((0, 0, .80), (.34, .34, .10), '#1c1a20', det=2, achata=1); d.cil((0, 0, .8), (.12, -.05, 1.05), .02, .02, '#e0d0a0', n=5); d.cristal((.12, -.05, 1.03), (.14, -.05, 1.16), .05, '#ff8a2a', brilho=1.)
    if t == 8: d.torno([(.18, 0), (.10, .10), (.08, .30), (.30, .50), (.34, .78), (.30, .80)], '#b8c4ff', n=18, brilho=.35, metal=.2); d.torno([(.004, .60), (.28, .62)], '#8a5aff', n=14, brilho=.8); d.cristal((0, 0, .7), (0, 0, 1.1), .06, '#ffffff', brilho=1.)
def feijoada(d): R_(d, '#2e2a2e'); d.cil((0, 0, .30), (0, 0, .34), .5, .5, '#3a1c18', n=16); [d.pedra((C(i * 1.4) * .30, S(i * 1.4) * .30, .36), (.10, .07, .06), ['#6a2a22', '#c8604a', '#1e1216'][i % 3], det=2) for i in range(12)]; [d.cristal((C(i * 2) * .1, S(i * 2) * .1, .36), (C(i * 2) * .24, S(i * 2) * .24, .48), .06, '#5aa83a') for i in range(4)]
def churrasco(d): [(d.cil((-.6, .22 * k, .30 + .1 * k), (.72, .22 * k, .30 + .1 * k), .018, .018, '#c8ccd4', n=6, metal=.9), [d.pedra((-.34 + .22 * i, .22 * k, .30 + .1 * k), (.11, .13, .13), ['#8a3a22', '#a84a2a', '#6fae3a', '#e0b040'][(i * 3 + k) % 4], det=2, irr=.08) for i in range(4)]) for k in (-1, 0, 1)]
def pamonha(d): [(d.pedra((x, y, .22), (.44, .17, .17), '#f0c84a', achata=1, irr=.02, det=3), [d.cristal((x - .1 + .05 * q, y + .13 * q, .20), (x + .52, y + .17 * q, .34), .10, '#8fbf4a') for q in (-1, 0, 1)], d.caixa((x - .06, y, .22), (.03, .185, .185), '#5a8a2e')) for x, y in ((0, -.22), (.05, .22))]
def canjica(d): R_(d, '#c86a3a'); d.cil((0, 0, .30), (0, 0, .34), .5, .5, '#fff4dc', n=16); [d.pedra((C(i * 2.4) * .06 * i ** .8, S(i * 2.4) * .06 * i ** .8, .36), .055, '#fffbe8', det=2) for i in range(16)]; [d.cil((-.05, -.1, .38), (.30, -.32, .62), .035, .03, '#8a4a22', n=7)]
def acaraje(d): d.torno([(.5, .02), (.62, .08), (.6, .12)], '#5a8a3a', n=16); [(d.pedra((x, y, .30), (.24, .22, .20), '#c86a22', det=3, irr=.05), d.pedra((x, y - .10, .40), (.17, .12, .10), '#f0b04a', det=2), d.pedra((x + .06, y - .16, .46), (.07, .05, .05), '#ff7a5a', det=2)) for x, y in ((-.24, .05), (.24, .08), (0, -.26))]
I.F.update({f'carga_{t}': (lambda d, t=t: carga(d, t)) for t in range(1, 9)}); I.F.update(feijoada=feijoada, churrasco=churrasco, pamonha=pamonha, canjica=canjica, acaraje=acaraje)
I.F.update({'pocao_' + n: (lambda d, c=c: frasco(d, c)) for n, c in dict(furia='#ff7a1e', ferro='#c8d0dc', vento='#5affc8', sombra='#8a3ad8', antidoto='#9ae03a').items()})
MM = [m + '_sela' for m in 'tatu jacare touro ema lobo javali urso cervo sapo'.split()]
CJ = [f'{p}_{m}_{v}' for p in ('cabeca', 'peito', 'pes') for m in CONJ for v in 'bcdef']
def junta(L):
    V, Fc, C_ = [], [], []
    return L
_pl = pickle.load; _v = I.vira_objeto
def conjunto(n, sai, q):
    limpar(); p, m, v = n.split('_'); o = [_v(pickle.load(open(f'{q}/{p}_{m}.pk', 'rb')))]
    if p != 'pes':
        for s in ((0,) if p == 'cabeca' else (-1, 1)):
            e = _v(enfeites.feito_e(f'enf_{p}_{v}'), ao=.5, chao=False)
            if p == 'cabeca': e.location = (0, .005, 1.52 + {'placa': .02, 'couro': 0, 'pano': .05}[m])
            else: e.location = (s * OMB[0], OMB[1], OMB[2]); e.rotation_euler = (math.pi, s * .45, 0)
            o.append(e)
    bpy.context.view_layer.update(); az, el = 26, 10; P = np.array([(x.matrix_world @ w.co)[:] for x in o for w in x.data.vertices]); c = (P.max(0) + P.min(0)) / 2; a, e = math.radians(az), math.radians(el); r = np.array([C(a), S(a), 0]); f = np.array([-S(a) * C(e), C(a) * C(e), -S(e)]); u = np.cross(r, f); L = max(np.ptp(P @ r), np.ptp(P @ u))
    foto(f'{sai}/{n}.png', tuple(c), 10, az, el, 160, 160, 28, True, orto=L * 1.08); tinge(f'{sai}/{n}.png', f'{sai}/{n}.png', CONJ[m]['bcdef'.index(v)]); print(n, flush=True)
def tinge(a, b, c, f=.8):
    x = np.array(Image.open(a).convert('RGBA')).astype(float); g = x[..., :3]; k = np.array(c); sat = (g.max(-1) - g.min(-1)) / np.maximum(g.max(-1), 1); q = f * np.clip(1.25 - sat * .55, .3, 1)[..., None]; x[..., :3] = np.clip(g * (1 - q) + g * k * q, 0, 255); Image.fromarray(x.astype(np.uint8), 'RGBA').save(b)
if __name__ == '__main__':
    sai, q, mod, i, n = sys.argv[1:4] + [int(sys.argv[4]), int(sys.argv[5])]; so = sys.argv[6].split(',') if len(sys.argv) > 6 else None
    I.armas.FAZ.update(armas2.A.FAZ); I.MONT += MM; T = ['arma_' + a for a in armas2.NOVAS] + [f'carga_{t}' for t in range(1, 9)] + 'feijoada churrasco pamonha canjica acaraje pocao_furia pocao_ferro pocao_vento pocao_sombra pocao_antidoto'.split() + MM + CJ
    for k in (so or T[i::n]):
        try: conjunto(k, sai, q) if k in CJ else um(k, sai, q, mod)
        except Exception as e: print('ERRO', k, repr(e)[:200], flush=True)
    os._exit(0)
