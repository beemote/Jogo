"""Ícones dos itens: renderiza os próprios modelos com fundo transparente."""
from oficina import *; import natureza, construcoes, armas
S, C, T2 = math.sin, math.cos, math.tau
CM = {1: '#8a7356', 2: '#a57a4c', 3: '#b98a5a', 4: '#8a4f38', 5: '#6a3f8a', 6: '#e8b23a', 7: '#c03a30', 8: '#d8d0ff'}; CP = {t: v[0] for t, v in natureza.PED.items()}; CMe = {1: '#8a8078', 2: '#e2824a', 3: '#a9a4a0', 4: '#cfe0dc', 5: '#4f7dff', 6: '#ffd04a', 7: '#ff4a3a', 8: '#f0ecff'}; CF = {1: '#c9c07a', 2: '#e8d9a0', 3: '#f4f0e0', 4: '#f08ab0', 5: '#b06aff', 6: '#cfeeff', 7: '#ff7a4a', 8: '#f4eaff'}; CC = {1: '#b59a78', 2: '#c08a55', 3: '#9a6238', 4: '#6b4a3a', 5: '#8e3f3a', 6: '#e8dcc8', 7: '#b0302a', 8: '#c8c4f4'}
def tora(d, t): [(d.cil((-.6, y, z), (.6, y, z), .2, .2, hexa(CM[t]) * .75, n=12), d.cil((.59, y, z), (.62, y, z), .16, .16, hexa(CM[t]) * 1.35, n=12), d.cil((.61, y, z), (.63, y, z), .08, .08, CM[t], n=10)) for y, z in ((-.21, .2), (.21, .2), (0, .56))]
def tabua(d, t): [d.caixa((0, -.3 + .3 * i + .1 * (k % 2), .06 + .13 * k), (.72, .135, .05), CM[t], var=.07, R=rot(0, 0, 4 * (k % 2) - 2), brilho=.15 if t in (6, 8) else 0) for k in range(4) for i in range(3)]
def pedra(d, t): [d.pedra(c, r, CP[t], achata=1, irr=.1, det=3, brilho=.25 if t in (6, 8) else 0) for c, r in (((0, 0, .32), .42), ((.42, -.2, .2), .26), ((-.4, -.15, .22), .27), ((.05, -.42, .15), .2))]
def bloco(d, t): [d.caixa(c, (.36, .26, .2), CP[t], ch=.05, var=.04, brilho=.25 if t in (6, 8) else 0) for c in ((-.38, 0, .2), (.38, 0, .2), (0, 0, .62))]
def minerio(d, t):
    pedra(d, 3 if t < 5 else 5)
    for i in range(9): a = i * 2.4; u = np.array([C(a), S(a), .7]); u /= np.linalg.norm(u); p = np.array([0, 0, .3]) + u * .36; (d.cristal(p, p + u * .32, .1, CMe[t], brilho=.6 if t > 4 else .2) if t >= 4 else d.pedra(p, .14, CMe[t], achata=1, metal=.6))
def barra(d, t): [d.caixa(c, (.40, .17, .11), CMe[t], afina=.25, ch=.03, metal=.7, brilho=.18 if t > 4 else 0, R=rot(0, 0, r)) for c, r in (((-.2, -.2, .11), 0), ((-.2, .2, .11), 0), ((.45, 0, .11), 90), ((0, 0, .34), 12))]
def fibra(d, t): natureza.FIB[1] = natureza.FIB[1]; natureza.fibra(d, t); d.cil((0, 0, .12), (0, 0, .24), .2, .22, '#8a5c38', n=12)
def tecido(d, t):
    for i, (y, z) in enumerate(((-.26, .22), (.26, .22), (0, .60))): d.cil((-.55, y, z), (.55, y, z), .22, .22, CF[t], n=14, var=.03); d.cil((.54, y, z), (.57, y, z), .15, .15, hexa(CF[t]) * .75, n=14); d.cil((.56, y, z), (.60, y, z), .05, .05, '#6b4429'); d.caixa((-.2, y, z), (.05, .235, .235), '#cfa044', metal=.7, nivel=1.)
def couro(d, t, liso=False):
    P = [(-.55, .62), (-.2, .48), (.2, .48), (.55, .62), (.42, .15), (.6, -.5), (.2, -.36), (0, -.62), (-.2, -.36), (-.6, -.5), (-.42, .15)]; n = len(P)
    for k in range(1 if not liso else 3): z = .1 + .09 * k; d._por([(x * (1 - .06 * k), y * (1 - .06 * k), z + .08 * abs(x)) for x, y in P] + [(x * (1 - .06 * k), y * (1 - .06 * k), z - .06 + .08 * abs(x)) for x, y in P], [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], hexa(CC[t]) * (1 + .12 * k), brilho=.12 if t in (6, 8) else 0)
    if liso: d.cil((-.5, -.05, .42), (.5, -.05, .42), .16, .16, CC[t], n=12); d.caixa((0, -.05, .42), (.05, .18, .18), '#4e2e1c')
def frasco(d, cor): d.torno([(.18, 0), (.34, .12), (.36, .34), (.2, .56), (.11, .64), (.11, .80)], cor, n=14, brilho=.45); d.torno([(.13, .78), (.15, .82), (.13, .86)], '#cfa044', n=12, metal=.8); d.cil((0, 0, .84), (0, 0, 1.0), .1, .11, '#a57a4c'); d.torno([(.215, .5), (.23, .54), (.18, .58)], '#cfa044', n=14, metal=.8)
def comida(d, t):
    if t < 3: d.torno([(.5, .05), (.62, .16), (.6, .2)], '#8a5c38', n=16); [d.pedra((C(i * 1.05) * .3, S(i * 1.05) * .3, .3), .17, ('#d8443a', '#e8a91e')[i % 2]) for i in range(6)]; d.pedra((0, 0, .42), .18, '#6a9a45')
    else: d.torno([(.3, .05), (.6, .3), (.64, .4), (.58, .4)], '#7a4a2a', n=16); d.cil((0, 0, .34), (0, 0, .38), .55, .55, '#c9692e', n=16); [d.pedra((C(i * 1.3) * .28, S(i * 1.3) * .28, .42), .13, ('#e8a91e', '#8a4f38', '#6a9a45')[i % 3]) for i in range(5)]
def essencia(d, t): c = CMe[t] if t > 1 else '#d8f0ff'; d.cristal((0, 0, .5), (0, 0, 1.05), .22, c, brilho=.22); d.cristal((0, 0, .5), (0, 0, -.05), .22, c, brilho=.22); [d.cristal((C(a) * .34, S(a) * .34, .35), (C(a) * .40, S(a) * .40, .68), .07, c, brilho=.4) for a in (0, 2.1, 4.2)]
def bolsa(d, t): d.torno([(.3, 0), (.5, .15), (.48, .5), (.24, .7), (.3, .85)], CC[max(t, 2)], n=14); d.torno([(.25, .66), (.29, .70), (.25, .75)], '#cfa044', n=14, metal=.8); d.caixa((0, -.48, .4), (.12, .05, .12), '#cfa044', metal=.8, nivel=1.)
def moedas(d): [d.cil((x, y, .05 + .07 * k), (x, y, .11 + .07 * k), .2, .2, '#ffcf4a', n=16, metal=.8, brilho=.15) for x, y, n in ((-.28, 0, 6), (.2, .15, 4), (.12, -.32, 3), (-.35, -.42, 2)) for k in range(n)]
def kit(d, t): 
    M = np.eye(4)
    for n, a, x in (('picareta', 40, .1), ('machadinha', -40, -.1)): M[:3, :3] = rot(0, a, 0) * 1.0; M[:3, 3] = (x * 2, x, .5); d.T = M.copy(); armas.ferramenta(d, n)
    d.T = np.eye(4); d.caixa((0, -.12, .15), (.36, .12, .2), CC[max(t, 2)])
F = {}
for t in range(1, 9):
    for n, f in (('madeira', tora), ('pedra', pedra), ('minerio', minerio), ('fibra', fibra), ('tabua', tabua), ('bloco', bloco), ('barra', barra), ('tecido', tecido), ('comida', comida), ('essencia', essencia), ('bolsa', bolsa), ('kit', kit)): F[f'{n}_{t}'] = lambda d, f=f, t=t: f(d, t)
    F[f'couro_{t}'] = lambda d, t=t: couro(d, t); F[f'curtido_{t}'] = lambda d, t=t: couro(d, t, True)
F |= {'pocao_vida': lambda d: frasco(d, '#ff3a4a'), 'pocao_energia': lambda d: frasco(d, '#3a9aff'), 'reis': moedas}
PX = {1: '#b9c4c8', 2: '#7a8a5a', 3: '#e0b040', 4: '#f08a2a', 5: '#b04a4a', 6: '#a8c8ff', 7: '#e04a3a', 8: '#d8c8ff'}
def peixe(d, t):
    c = PX[t]; L = .55 + .05 * t; A = .17 + .02 * t; d.pedra((0, 0, .4), (L, .11, A), c, achata=1, irr=.015, det=4, brilho=.3 if t == 6 else 0); d.pedra((0, -.02, .4 - A * .45), (L * .8, .10, A * .5), '#efe6d0', achata=1, irr=.01, det=3)
    [d._por([(L * .85, y, .4), (L * 1.45, y, .4 + A * 1.3), (L * 1.25, y, .4), (L * 1.45, y, .4 - A * 1.3)], [(0, 1, 2), (0, 2, 3)] if y > 0 else [(2, 1, 0), (3, 2, 0)], hexa(c) * .7) for y in (-.03, .03)]; [d._por([(-L * .3, y, .4 + A * .9), (L * .1, y, .4 + A * 1.75), (L * .5, y, .4 + A * .75)], [(0, 1, 2) if y > 0 else (2, 1, 0)], hexa(c) * .7) for y in (-.03, .03)]
    d.pedra((-L * .66, -.09, .4 + A * .22), .05, '#fff8e0', det=2); d.pedra((-L * .68, -.13, .4 + A * .22), .027, '#141014', det=1); [d.caixa((-L * .1 + .14 * i, -.105, .4 + A * .1), (.02, .012, A * .5), hexa(c) * .6) for i in range(4)]
def colheita(d, t):
    if t == 2:
        for x, r in ((-.2, 12), (.2, -14)): R = rot(0, r, 0); [d.pedra(tuple(np.array([x, 0, .5]) + R @ np.array([C(a) * .13, S(a) * .13, -.35 + k * .1])), .055, '#f6c838', det=1) for k in range(8) for a in np.linspace(0, T2, 9)[:-1]]; [d._por([tuple(np.array([x, 0, .5]) + R @ np.array(p)) for p in ((s * .05, -.1, -.45), (s * .30, -.05, 0), (s * .26, .02, .4), (s * .12, .1, -.1))], [(0, 1, 2, 3), (3, 2, 1, 0)], '#7aa23a') for s in (-1, 1)]
    if t == 3: [d.torno([(.02, 0), (.12, .15), (.13, .6), (.06, .95)], '#8a5a3a', c=(x, y, 0), n=9) for x, y in ((-.25, 0), (.02, -.12), (.28, .05))]; d.cil((.02, -.12, .95), (.02, -.12, .97), .06, .06, '#f0e8d8', n=9)
    if t == 4: [d.pedra((C(k * T2 / 8) * .26, S(k * T2 / 8) * .26, .36), (.24, .24, .34), '#ea7a22', achata=1, irr=.02, det=3) for k in range(8)]; d.cil((0, 0, .62), (.08, 0, .88), .06, .04, '#5a7a2e', n=6)
    if t == 5: [d.pedra((d.rng.uniform(-.42, .42), d.rng.uniform(-.3, .3), .12 + .16 * (i // 8)), (.13, .10, .09), ['#5a3018', '#6e3c20', '#c02a2a'][i % 3], det=2) for i in range(22)]
    if t == 7: [d.torno([(.01, 0), (.07, .2), (.12, .5), (.10, .72), (.02, .78)], '#e8301e', c=(x, y, 0), n=9, brilho=.2) for x, y in ((-.3, 0), (0, -.15), (.3, .05))]; [d.cil((x, y, .76), (x + .05, y, .95), .04, .03, '#4f8a35', n=5) for x, y in ((-.3, 0), (0, -.15), (.3, .05))]
    if t == 8: d.pedra((0, 0, .42), (.36, .34, .44), '#c86aff', achata=1, irr=.03, det=3, brilho=.3); [d.cristal((C(i * 2.4) * .3, S(i * 2.4) * .3, .15 + .06 * i), (C(i * 2.4) * .5, S(i * 2.4) * .5, .32 + .06 * i), .07, '#d8ffd0', brilho=.2) for i in range(10)]
    if t == 6: [d.torno([(.02, 0), (.2, .22), (.22, .5), (.06, .85)], '#ffb52e', c=(x, y, 0), n=10, brilho=.25) for x, y in ((-.24, .05), (.24, -.05))]
def criacao(d, t):
    if t == 7: d.cil((0, 0, .1), (0, 0, .42), .5, .5, '#f0b050', n=18); d.cil((0, 0, .08), (0, 0, .44), .515, .515, '#c0382a', n=18, tampa=False); [d.pedra((C(i * 1.3) * .3, S(i * 1.3) * .3, .42), .05, '#d89030', det=1) for i in range(5)]
    if t in (2, 6, 8): [d.torno([(.004, 0), (.15, .08), (.19, .22), (.13, .40), (.004, .50)], {2: '#f0dcc0', 6: '#ffd86a', 8: '#a8c8ff'}[t], c=(x, y, .1), n=14, brilho=.3 if t > 5 else 0) for x, y in ((-.24, .05), (.22, .1), (0, -.22))]; d.torno([(.3, 0), (.58, .10), (.62, .26), (.5, .20)], '#c9a25a', n=14)
    if t in (3, 4): d.torno([(.30, 0), (.34, .1), (.34, .55), (.20, .75), (.20, .88), (.26, .92)], '#c8d0d8' if t == 4 else '#b8794a', n=14, metal=.6 if t == 4 else 0); d.cil((0, 0, .86), (0, 0, .90), .2, .2, '#fffaf0', n=14)
    if t == 5: d.torno([(.28, 0), (.36, .12), (.36, .45), (.26, .58), (.26, .66)], '#f0a020', n=14, brilho=.3); d.cil((0, 0, .64), (0, 0, .76), .30, .30, '#c9a25a', n=14)
def relic(d, t): c = CMe[t]; d.torno([(.42, .30), (.48, .34), (.48, .42), (.42, .46), (.30, .42), (.30, .34), (.42, .30)], '#4a4a56', n=9, metal=.9); d.cristal((0, 0, .38), (0, 0, .95), .16, c, brilho=.5); d.cristal((0, 0, .38), (0, 0, -.05), .16, c, brilho=.5); [d.cristal((C(a) * .46, S(a) * .46, .38), (C(a) * .68, S(a) * .68, .44), .06, '#5a5a68', metal=.9) for a in np.linspace(0, T2, 6)[:-1]]
def moqueca(d): d.torno([(.3, 0), (.52, .12), (.58, .34), (.50, .36)], '#5a3020', n=16); d.cil((0, 0, .30), (0, 0, .34), .5, .5, '#e88a2a', n=16); [d.pedra((C(i * 1.4) * .26, S(i * 1.4) * .26, .37), (.12, .09, .05), ['#f4e8d8', '#d03a2a', '#5a9a3a'][i % 3], det=2) for i in range(7)]; [d.caixa((s * .62, 0, .28), (.08, .10, .04), '#5a3020') for s in (-1, 1)]
def bolo(d): d.torno([(.004, 0), (.46, 0), (.5, .1), (.48, .36), (.004, .42)], '#d89a4a', n=18); d.torno([(.004, .40), (.42, .40), (.50, .32), (.44, .46), (.004, .52)], '#fff0d8', n=18); [d.pedra((C(i * T2 / 7) * .3, S(i * T2 / 7) * .3, .54), .06, '#d03a4a', det=2) for i in range(7)]
for t in range(1, 9): F[f'peixe_{t}'] = lambda d, t=t: peixe(d, t)
for t in range(2, 9): F[f'colheita_{t}'] = lambda d, t=t: colheita(d, t); F[f'criacao_{t}'] = lambda d, t=t: criacao(d, t); F[f'reliquia_{t}'] = lambda d, t=t: relic(d, t)
F |= dict(moqueca=moqueca, bolo=bolo)
GENTE = {'cabeca_placa': 1.72, 'peito_placa': 1.12, 'pes_placa': .45, 'cabeca_couro': 1.7, 'peito_couro': 1.14, 'pes_couro': .4, 'cabeca_pano': 1.9, 'peito_pano': .85, 'pes_pano': .3, 'capa': .95}
MONT = ['cavalo', 'cavalo_negro', 'cavalo_guerra', 'onca_selada', 'capivara', 'lobo']
def um(n, sai, q, mod):
    limpar(); az, el = 32, 24
    if n in GENTE: import pickle; o = [vira_objeto(pickle.load(open(f'{q}/{n}.pk', 'rb')))]; az, el = 26 if n != 'capa' else 205, 10
    elif n in MONT: bpy.ops.import_scene.gltf(filepath=f'{mod}/{n}.glb'); o = [x for x in bpy.context.scene.objects if x.type == 'MESH' and len(x.data.vertices) > 100]; [bpy.data.objects.remove(x) for x in list(bpy.context.scene.objects) if x.type == 'MESH' and x not in o]; az, el = 48, 14
    else:
        d = Duro(3); (armas.FAZ[n[5:]] if n.startswith('arma_') else F[n])(d); o = [vira_objeto(d.pronto(n), ao=.55, chao=False)]; 
        if n.startswith('arma_'): o[0].rotation_euler = (0, math.radians(42), 0) if 'arco' not in n else (math.radians(-38), 0, 0); az, el = (14, 8) if 'arco' not in n else (84, 6)
    for x in o: x.animation_data_clear() if False else None
    bpy.context.view_layer.update(); P = np.array([(x.matrix_world @ v.co)[:] for x in o for v in x.data.vertices]); c = (P.max(0) + P.min(0)) / 2; a, e = math.radians(az), math.radians(el); r = np.array([C(a), S(a), 0]); f = np.array([-S(a) * C(e), C(a) * C(e), -S(e)]); u = np.cross(r, f); L = max(np.ptp(P @ r), np.ptp(P @ u)); c = c + r * ((P @ r).max() + (P @ r).min() - 2 * c @ r) / 2 + u * ((P @ u).max() + (P @ u).min() - 2 * c @ u) / 2
    foto(f'{sai}/{n}.png', tuple(c), 10, az, el, 160, 160, 28, True, orto=L * 1.08); print(n, flush=True)
TODOS = list(F) + ['arma_' + a for a in armas.FAZ] + list(GENTE) + MONT
if __name__ == '__main__':
    for n in sys.argv[4].split(','): um(n, sys.argv[1], sys.argv[2], sys.argv[3])
    os._exit(0)
