"""Ícones dos itens: renderiza os próprios modelos com fundo transparente."""
from oficina import *; import natureza, construcoes, armas
S, C, T2 = math.sin, math.cos, math.tau
CM = {1: '#8a7356', 2: '#a57a4c', 3: '#b98a5a', 4: '#8a4f38', 5: '#6a3f8a', 6: '#e8b23a'}; CP = {t: v[0] for t, v in natureza.PED.items()}; CMe = {1: '#8a8078', 2: '#e2824a', 3: '#a9a4a0', 4: '#cfe0dc', 5: '#4f7dff', 6: '#ffd04a'}; CF = {1: '#c9c07a', 2: '#e8d9a0', 3: '#f4f0e0', 4: '#f08ab0', 5: '#b06aff', 6: '#cfeeff'}; CC = {1: '#b59a78', 2: '#c08a55', 3: '#9a6238', 4: '#6b4a3a', 5: '#8e3f3a', 6: '#e8dcc8'}
def tora(d, t): [(d.cil((-.6, y, z), (.6, y, z), .2, .2, hexa(CM[t]) * .75, n=12), d.cil((.59, y, z), (.62, y, z), .16, .16, hexa(CM[t]) * 1.35, n=12), d.cil((.61, y, z), (.63, y, z), .08, .08, CM[t], n=10)) for y, z in ((-.21, .2), (.21, .2), (0, .56))]
def tabua(d, t): [d.caixa((0, -.3 + .3 * i + .1 * (k % 2), .06 + .13 * k), (.72, .135, .05), CM[t], var=.07, R=rot(0, 0, 4 * (k % 2) - 2), brilho=.15 if t == 6 else 0) for k in range(4) for i in range(3)]
def pedra(d, t): [d.pedra(c, r, CP[t], achata=1, irr=.1, det=3, brilho=.25 if t == 6 else 0) for c, r in (((0, 0, .32), .42), ((.42, -.2, .2), .26), ((-.4, -.15, .22), .27), ((.05, -.42, .15), .2))]
def bloco(d, t): [d.caixa(c, (.36, .26, .2), CP[t], ch=.05, var=.04, brilho=.25 if t == 6 else 0) for c in ((-.38, 0, .2), (.38, 0, .2), (0, 0, .62))]
def minerio(d, t):
    pedra(d, 3 if t < 5 else 5)
    for i in range(9): a = i * 2.4; u = np.array([C(a), S(a), .7]); u /= np.linalg.norm(u); p = np.array([0, 0, .3]) + u * .36; (d.cristal(p, p + u * .32, .1, CMe[t], brilho=.6 if t > 4 else .2) if t >= 4 else d.pedra(p, .14, CMe[t], achata=1, metal=.6))
def barra(d, t): [d.caixa(c, (.40, .17, .11), CMe[t], afina=.25, ch=.03, metal=.7, brilho=.18 if t > 4 else 0, R=rot(0, 0, r)) for c, r in (((-.2, -.2, .11), 0), ((-.2, .2, .11), 0), ((.45, 0, .11), 90), ((0, 0, .34), 12))]
def fibra(d, t): natureza.FIB[1] = natureza.FIB[1]; natureza.fibra(d, t); d.cil((0, 0, .12), (0, 0, .24), .2, .22, '#8a5c38', n=12)
def tecido(d, t):
    for i, (y, z) in enumerate(((-.26, .22), (.26, .22), (0, .60))): d.cil((-.55, y, z), (.55, y, z), .22, .22, CF[t], n=14, var=.03); d.cil((.54, y, z), (.57, y, z), .15, .15, hexa(CF[t]) * .75, n=14); d.cil((.56, y, z), (.60, y, z), .05, .05, '#6b4429'); d.caixa((-.2, y, z), (.05, .235, .235), '#cfa044', metal=.7, nivel=1.)
def couro(d, t, liso=False):
    P = [(-.55, .62), (-.2, .48), (.2, .48), (.55, .62), (.42, .15), (.6, -.5), (.2, -.36), (0, -.62), (-.2, -.36), (-.6, -.5), (-.42, .15)]; n = len(P)
    for k in range(1 if not liso else 3): z = .1 + .09 * k; d._por([(x * (1 - .06 * k), y * (1 - .06 * k), z + .08 * abs(x)) for x, y in P] + [(x * (1 - .06 * k), y * (1 - .06 * k), z - .06 + .08 * abs(x)) for x, y in P], [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], hexa(CC[t]) * (1 + .12 * k), brilho=.12 if t == 6 else 0)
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
for t in range(1, 7):
    for n, f in (('madeira', tora), ('pedra', pedra), ('minerio', minerio), ('fibra', fibra), ('tabua', tabua), ('bloco', bloco), ('barra', barra), ('tecido', tecido), ('comida', comida), ('essencia', essencia), ('bolsa', bolsa), ('kit', kit)): F[f'{n}_{t}'] = lambda d, f=f, t=t: f(d, t)
    F[f'couro_{t}'] = lambda d, t=t: couro(d, t); F[f'curtido_{t}'] = lambda d, t=t: couro(d, t, True)
F |= {'pocao_vida': lambda d: frasco(d, '#ff3a4a'), 'pocao_energia': lambda d: frasco(d, '#3a9aff'), 'reis': moedas}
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
