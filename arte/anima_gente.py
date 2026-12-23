"""Animações das pessoas + exportação do conjunto (todas as peças num arquivo só)."""
from gente import *; import pickle
S, C = math.sin, math.cos; T2 = math.tau
def completa(fn, capa_extra=0):
    def f(t):
        p = fn(t); l = [p.get('coxa.' + s, (0, 0, 0)) for s in 'LR']; l = [v[0][0] if len(v) == 2 else v[0] for v in l]
        p.setdefault('saia.F', (min(l + [0]) * .75, 0, 0)); p.setdefault('saia.T', (max(l + [0]) * .75, 0, 0)); p.setdefault('capa1', (8 + capa_extra + 3 * S(T2 * t), 0, 0)); p.setdefault('capa2', (4 + capa_extra * .5 + 4 * S(T2 * t - 1), 0, 0)); return p
    return f
def parado(t):
    r = S(T2 * t); return {'quadril': ((0, 0, 6), (0, 0, -.012 + .006 * r)), 'coluna': (2 + r, 0, -3), 'peito': (1.5 * r, 0, -3), 'cabeca': (-r, 0, 3), 'braco.L': (4 + r, 8, 0), 'antebraco.L': (-22, 0, 0), 'braco.R': (6 + r, -8, 0), 'antebraco.R': (-48 - 2 * r, 0, 0),
        'coxa.L': (-6, -5, 6), 'canela.L': (8, 0, 0), 'coxa.R': (4, 5, -6), 'canela.R': (6, 0, 0), 'pe.R': (-8, 0, 0)}
def correr(t):
    s = S(T2 * t); c = C(T2 * t)
    def perna(f): x = S(T2 * (t + f)); y = C(T2 * (t + f)); return -44 * x + -8, 28 + 48 * max(0, -y) ** .8 * 1 + 26 * max(0, -x), 14 * y - 6
    a, b = perna(0), perna(.5)
    return {'quadril': ((10, 0, 9 * s), (0, 0, -.045 + .05 * abs(c))), 'coluna': (7, 0, -7 * s), 'peito': (4, 3 * s, -11 * s), 'cabeca': (-14, 0, 9 * s),
        'coxa.L': (a[0], 0, 0), 'canela.L': (a[1], 0, 0), 'pe.L': (a[2], 0, 0), 'coxa.R': (b[0], 0, 0), 'canela.R': (b[1], 0, 0), 'pe.R': (b[2], 0, 0),
        'braco.L': (40 * s, 10, 0), 'antebraco.L': (-62 + 14 * s, 0, 0), 'braco.R': (-30 * s, -10, 0), 'antebraco.R': (-68 - 10 * s, 0, 0), 'capa1': (34 + 6 * S(2 * T2 * t), 0, 5 * s), 'capa2': (16 + 10 * S(2 * T2 * t - 1.2), 0, 0)}
B = parado(0); BL = {'coxa.L': (-28, -6, 6), 'canela.L': (30, 0, 0), 'coxa.R': (20, 6, -8), 'canela.R': (16, 0, 0), 'pe.R': (-10, 0, 0)}
def P(**k): r = dict(B); r.update({a.replace('_', '.'): v for a, v in k.items()}); return r
def PB(**k): return P(**BL, **k) if False else {**P(**k), **BL, **{a.replace('_', '.'): v for a, v in k.items() if a.startswith(('coxa', 'canela', 'pe_'))}}
A = {}
A['parado'] = (2.4, parado); A['correr'] = (.62, correr)
A['golpe1'] = (.6, chaves([(0, B), (.30, PB(quadril=((0, 0, -22), (0, .04, -.04)), coluna=(0, 0, -22), peito=(-4, 0, -26), cabeca=(0, 0, 40), braco_R=(-50, -62, -30), antebraco_R=(-85, 0, 0), braco_L=(-28, 14, 0), antebraco_L=(-60, 0, 0))),
    (.52, PB(quadril=((4, 0, 24), (0, -.10, -.07)), coluna=(8, 0, 24), peito=(6, 0, 30), cabeca=(-6, 0, -44), braco_R=(-78, 10, 58), antebraco_R=(-14, 0, 0), braco_L=(28, 20, 0), antebraco_L=(-50, 0, 0))), (.66, PB(quadril=((4, 0, 28), (0, -.10, -.07)), coluna=(9, 0, 26), peito=(6, 0, 32), cabeca=(-6, 0, -46), braco_R=(-60, 14, 74), antebraco_R=(-22, 0, 0), braco_L=(30, 20, 0), antebraco_L=(-50, 0, 0))), (1, B)]))
A['golpe2'] = (.7, chaves([(0, B), (.38, PB(quadril=((-6, 0, -8), (0, .05, -.02)), coluna=(-12, 0, -8), peito=(-14, 0, -8), cabeca=(18, 0, 10), braco_R=(-165, -8, 0), antebraco_R=(-60, 0, 0), braco_L=(-150, 6, 0), antebraco_L=(-62, 0, 0))),
    (.56, PB(quadril=((14, 0, 6), (0, -.12, -.12)), coluna=(22, 0, 4), peito=(20, 0, 4), cabeca=(-26, 0, -4), braco_R=(-52, 0, 16), antebraco_R=(-10, 0, 0), braco_L=(-50, 0, -16), antebraco_L=(-14, 0, 0))), (.74, PB(quadril=((15, 0, 6), (0, -.12, -.13)), coluna=(23, 0, 4), peito=(20, 0, 4), cabeca=(-26, 0, -4), braco_R=(-46, 0, 16), antebraco_R=(-10, 0, 0), braco_L=(-46, 0, -16), antebraco_L=(-14, 0, 0))), (1, B)]))
A['estocada'] = (.42, chaves([(0, B), (.3, PB(quadril=((6, 0, -26), (0, .05, -.10)), peito=(6, 0, -26), cabeca=(-6, 0, 46), braco_R=(42, -16, 0), antebraco_R=(-110, 0, 0), braco_L=(-50, 0, -10), antebraco_L=(-60, 0, 0))),
    (.55, PB(quadril=((14, 0, 26), (0, -.22, -.12)), peito=(10, 0, 30), cabeca=(-18, 0, -50), braco_R=(-84, 0, 14), antebraco_R=(-4, 0, 0), mao_R=(80, 0, 0), braco_L=(34, 14, 0), antebraco_L=(-80, 0, 0))), (1, B)]))
MA = dict(quadril=((0, 0, -58), (0, 0, -.05)), coluna=(0, 0, -8), peito=(0, 0, -8), cabeca=(0, 0, 66), braco_L=(-14, 74, 0) , antebraco_L=(-6, 0, 0))
A['disparar'] = (.62, chaves([(0, B), (.24, P(quadril=((0, 0, -40), (0, 0, -.03)), peito=(0, 0, -12), cabeca=(0, 0, 50), braco_L=(-84, 0, 34), antebraco_L=(-4, 0, 0), braco_R=(-80, 0, 30), antebraco_R=(-40, 0, 0), mao_R=(60, 0, 0), coxa_L=(-14, -8, 30), coxa_R=(12, 8, 0))),
    (.52, P(quadril=((0, 0, -44), (0, .02, -.04)), peito=(0, 0, -20), cabeca=(0, 0, 62), braco_L=(-88, 0, 42), antebraco_L=(0, 0, 0), braco_R=(-78, -20, -48), antebraco_R=(-128, 0, 0), mao_R=(60, 0, 0), coxa_L=(-16, -8, 34), coxa_R=(14, 8, 0))),
    (.60, P(quadril=((0, 0, -44), (0, .02, -.04)), peito=(0, 0, -24), cabeca=(0, 0, 64), braco_L=(-88, 0, 42), antebraco_L=(0, 0, 0), braco_R=(-70, -40, -66), antebraco_R=(-90, 0, 0), coxa_L=(-16, -8, 34), coxa_R=(14, 8, 0))), (1, B)]))
A['conjurar'] = (.55, chaves([(0, B), (.32, PB(quadril=((-4, 0, -14), (0, .05, -.03)), peito=(-8, 0, -20), cabeca=(6, 0, 30), braco_R=(-30, -34, -10), antebraco_R=(-90, 0, 0), braco_L=(-64, 10, 0), antebraco_L=(-70, 0, 0))),
    (.55, PB(quadril=((10, 0, 14), (0, -.12, -.08)), peito=(12, 0, 20), cabeca=(-14, 0, -30), braco_R=(-82, 0, 10), antebraco_R=(-10, 0, 0), mao_R=(26, 0, 0), braco_L=(-88, 6, 16), antebraco_L=(-8, 0, 0), mao_L=(-50, 0, 0))), (.72, PB(quadril=((10, 0, 14), (0, -.12, -.08)), peito=(12, 0, 20), cabeca=(-14, 0, -30), braco_R=(-80, 0, 10), antebraco_R=(-12, 0, 0), mao_R=(24, 0, 0), braco_L=(-86, 6, 16), antebraco_L=(-10, 0, 0), mao_L=(-50, 0, 0))), (1, B)]))
A['invocar'] = (.9, chaves([(0, B), (.35, PB(quadril=((-4, 0, 0), (0, .02, .02)), peito=(-14, 0, 0), cabeca=(-12, 0, 0), braco_R=(-160, -22, 0), antebraco_R=(-12, 0, 0), mao_R=(70, 0, 0), braco_L=(-156, 26, 0), antebraco_L=(-14, 0, 0))),
    (.55, PB(quadril=((-4, 0, 0), (0, .02, .03)), peito=(-16, 0, 0), cabeca=(-14, 0, 0), braco_R=(-166, -24, 0), antebraco_R=(-10, 0, 0), mao_R=(74, 0, 0), braco_L=(-160, 28, 0), antebraco_L=(-12, 0, 0))), (.72, PB(quadril=((16, 0, 0), (0, -.05, -.16)), peito=(18, 0, 0), cabeca=(-18, 0, 0), braco_R=(-50, -8, 0), antebraco_R=(-34, 0, 0), braco_L=(-46, 20, 0), antebraco_L=(-22, 0, 0))), (1, B)]))
def girar(t):
    u = max(0, min(1, (t - .12) / .7)); u = u * u * (3 - 2 * u); k = min(1, t / .12) * min(1, (1 - t) / .15)
    return {**{a: (tuple(x * (1 - k) for x in (v if len(v) == 3 else v[0]))) for a, v in B.items()}, 'raiz': (0, 0, 720 * u), 'quadril': ((6 * k, 0, 0), (0, 0, -.12 * k)), 'braco.R': (0, -84 * k, 0), 'antebraco.R': (-8 - 40 * (1 - k), 0, 0), 'mao.R': (0, 0, -70 * k), 'braco.L': (0, 62 * k, 0), 'coxa.L': (-22 * k, -12 * k, 0), 'canela.L': (30 * k, 0, 0), 'coxa.R': (8 * k, 12 * k, 0), 'canela.R': (18 * k, 0, 0), 'capa1': (46 * k, 0, 0), 'capa2': (22 * k, 0, 0)}
A['girar'] = (.75, girar)
A['saltar'] = (.8, chaves([(0, B), (.16, PB(quadril=((16, 0, 0), (0, 0, -.22)), coxa_L=(-62, 0, 0), canela_L=(84, 0, 0), coxa_R=(-50, 0, 0), canela_R=(84, 0, 0), braco_R=(40, -10, 0))), (.48, PB(raiz=((0, 0, 0), (0, 0, 1.15)), quadril=((-10, 0, 0), (0, 0, 0)), peito=(-18, 0, 0), braco_R=(-168, 0, 0), antebraco_R=(-50, 0, 0), braco_L=(-150, 0, 0), antebraco_L=(-50, 0, 0), coxa_L=(-40, 0, 0), canela_L=(84, 0, 0), coxa_R=(18, 0, 0), canela_R=(70, 0, 0), capa1=(60, 0, 0))),
    (.66, PB(quadril=((24, 0, 0), (0, -.08, -.30)), coluna=(18, 0, 0), peito=(16, 0, 0), cabeca=(-30, 0, 0), braco_R=(-50, 0, 10), antebraco_R=(-8, 0, 0), braco_L=(-46, 0, -10), antebraco_L=(-14, 0, 0), coxa_L=(-88, -8, 0), canela_L=(92, 0, 0), coxa_R=(-10, 8, 0), canela_R=(74, 0, 0))), (.8, PB(quadril=((24, 0, 0), (0, -.08, -.28)), coluna=(18, 0, 0), peito=(14, 0, 0), cabeca=(-28, 0, 0), braco_R=(-46, 0, 10), antebraco_R=(-8, 0, 0), braco_L=(-44, 0, -10), antebraco_L=(-14, 0, 0), coxa_L=(-86, -8, 0), canela_L=(90, 0, 0), coxa_R=(-10, 8, 0), canela_R=(72, 0, 0))), (1, B)]))
A['dano'] = (.32, chaves([(0, B), (.35, P(quadril=((-6, 0, 8), (0, .06, -.03)), coluna=(-10, 0, 8), peito=(-14, 0, 10), cabeca=(18, 0, -8), braco_L=(-26, 26, 0), braco_R=(-20, -26, 0))), (1, B)]))
A['morrer'] = (1.1, chaves([(0, B), (.3, P(quadril=((-14, 0, 12), (0, .1, -.25)), peito=(-18, 0, 0), cabeca=(-20, 0, 0), braco_L=(-40, 40, 0), braco_R=(-30, -40, 0), coxa_L=(-50, 0, 0), canela_L=(80, 0, 0), coxa_R=(-36, 0, 0), canela_R=(84, 0, 0))), (.72, P(raiz=((-86, 0, 0), (0, .30, .12)), quadril=((0, 0, 0), (0, 0, 0)), cabeca=(-8, 0, 24), braco_L=(-14, 62, 0), antebraco_L=(-20, 0, 0), braco_R=(-10, -52, 0), antebraco_R=(-30, 0, 0), coxa_L=(-14, -8, 0), canela_L=(24, 0, 0), coxa_R=(-4, 10, 0), capa1=(0, 0, 0), capa2=(0, 0, 0), saia_F=(0, 0, 0))), (1, P(raiz=((-90, 0, 0), (0, .30, .10)), quadril=((0, 0, 0), (0, 0, 0)), cabeca=(-4, 0, 26), braco_L=(-4, 66, 0), antebraco_L=(-14, 0, 0), braco_R=(-4, -56, 0), antebraco_R=(-20, 0, 0), coxa_L=(-8, -8, 0), canela_L=(14, 0, 0), coxa_R=(0, 10, 0), capa1=(0, 0, 0), capa2=(0, 0, 0), saia_F=(0, 0, 0)))]))
A['cortar'] = (.95, chaves([(0, PB(quadril=((4, 0, 18), (0, 0, -.06)), peito=(6, 0, 24), cabeca=(-8, 0, -36), braco_R=(-66, 0, 50), antebraco_R=(-16, 0, 0), braco_L=(-60, 0, 10), antebraco_L=(-40, 0, 0))), (.5, PB(quadril=((0, 0, -20), (0, .04, -.03)), peito=(-4, 0, -34), cabeca=(0, 0, 46), braco_R=(-70, -54, -26), antebraco_R=(-76, 0, 0), braco_L=(-88, 0, -50), antebraco_L=(-50, 0, 0))), (.72, PB(quadril=((6, 0, 20), (0, -.04, -.08)), peito=(8, 0, 28), cabeca=(-8, 0, -40), braco_R=(-66, 0, 54), antebraco_R=(-10, 0, 0), braco_L=(-58, 0, 10), antebraco_L=(-40, 0, 0))), (1, PB(quadril=((4, 0, 18), (0, 0, -.06)), peito=(6, 0, 24), cabeca=(-8, 0, -36), braco_R=(-66, 0, 50), antebraco_R=(-16, 0, 0), braco_L=(-60, 0, 10), antebraco_L=(-40, 0, 0)))]))
bx = PB(quadril=((14, 0, 0), (0, 0, -.10)), coluna=(16, 0, 0), peito=(12, 0, 0), cabeca=(-20, 0, 0), braco_R=(-54, 0, 12), antebraco_R=(-14, 0, 0), braco_L=(-52, 0, -12), antebraco_L=(-22, 0, 0)); al = PB(quadril=((-4, 0, 0), (0, .03, -.02)), coluna=(-8, 0, 0), peito=(-10, 0, 0), cabeca=(12, 0, 0), braco_R=(-150, 0, 6), antebraco_R=(-54, 0, 0), braco_L=(-136, 0, -8), antebraco_L=(-60, 0, 0))
A['minerar'] = (.95, chaves([(0, bx), (.52, al), (.7, bx), (1, bx)]))
AG = {'coxa.L': (-92, -6, 0), 'canela.L': (112, 0, 0), 'pe.L': (-20, 0, 0), 'coxa.R': (-20, 8, 0), 'canela.R': (104, 0, 0), 'pe.R': (10, 0, 0)}
g1 = {**B, **AG, 'quadril': ((16, 0, 0), (0, 0, -.44)), 'coluna': (20, 0, -6), 'peito': (14, 0, -10), 'cabeca': (-14, 0, 8), 'braco.R': (-62, 0, 8), 'antebraco.R': (-14, 0, 0), 'braco.L': (-66, 0, -6), 'antebraco.L': (-20, 0, 0)}
g2 = {**g1, 'peito': (10, 0, 12), 'braco.R': (-48, 0, 30), 'antebraco.R': (-46, 0, 0), 'braco.L': (-52, 0, -4), 'antebraco.L': (-54, 0, 0)}
A['colher'] = (1.0, chaves([(0, g1), (.5, g2), (1, g1)]))
def montado(t):
    s = S(T2 * t); return {**B, 'quadril': ((4, 0, 0), (0, 0, .02 * s)), 'coluna': (6 + 2 * s, 0, 0), 'peito': (4, 0, 0), 'cabeca': (-8, 0, 0), 'coxa.L': (-62, -34, 0), 'canela.L': (72, 0, 0), 'pe.L': (-12, 0, 0), 'coxa.R': (-62, 34, 0), 'canela.R': (72, 0, 0), 'pe.R': (-12, 0, 0), 'braco.L': (-28, 4, -8), 'antebraco.L': (-46, 0, 0), 'braco.R': (-28, -4, 8), 'antebraco.R': (-46, 0, 0), 'capa1': (26 + 5 * s, 0, 0), 'capa2': (10 + 6 * s, 0, 0), 'saia.F': (-55, 0, 0), 'saia.T': (30, 0, 0)}
A['montado'] = (.6, montado)
def andar(t):
    s = S(T2 * t); r = correr(t); f = .5
    return {**{a: (tuple(x * f for x in v) if len(v) == 3 else (tuple(x * f for x in v[0]), tuple(x * .4 for x in v[1]))) for a, v in r.items()}, 'braco.L': (18 * s, 6, 0), 'antebraco.L': (-20, 0, 0), 'braco.R': (-18 * s, -6, 0), 'antebraco.R': (-24, 0, 0), 'canela.L': (10 + 40 * max(0, -C(T2 * t)), 0, 0), 'canela.R': (10 + 40 * max(0, C(T2 * t)), 0, 0)}
A['andar'] = (1.0, andar)
def bonecos(arm):
    for n, (d, f) in A.items(): animar(arm, n, d, completa(f), qps=20 if d < 1.2 else 10)
if __name__ == '__main__':
    q, sai = sys.argv[1], sys.argv[2]; limpar(); arm = esqueleto('Esqueleto', OSSOS); O = [arm]
    ds = {n: pickle.load(open(f'{q}/{n}.pk', 'rb')) for n in PECAS}
    for n, d in ds.items():
        so = [ds[x] for x in ('rosto', 'peito_nu')] if n.startswith(('cab', 'barba', 'masc')) else [ds['rosto']] if n.startswith('peito') else []
        if n == 'rosto': so = [ds['cabelo_curto']]
        o = vira_objeto(d, extra=so, raios=20); vestir(o, arm); O.append(o)
    bonecos(arm); exportar(sai, O); print('ok', sum(len(d['F']) for d in ds.values()))
    if len(sys.argv) > 3:
        for o in O[1:]: o.hide_render = o.name not in sys.argv[4].split(',')
        bpy.ops.import_scene.gltf(filepath=sys.argv[5]); w = bpy.context.selected_objects[0]
        L = [('parado', 0), ('correr', .0), ('correr', .25), ('golpe1', .3), ('golpe1', .55), ('golpe2', .38), ('golpe2', .6), ('estocada', .55), ('disparar', .5), ('conjurar', .6), ('invocar', .5), ('girar', .4), ('saltar', .48), ('saltar', .7), ('cortar', .5), ('minerar', .52), ('colher', 0), ('montado', 0), ('andar', .25), ('morrer', 1)]
        fs = []
        for i, (n, t) in enumerate(L):
            p = completa(A[n][1])(t)
            for b in arm.pose.bones:
                v = p.get(b.name, (0, 0, 0)); v, dd = v if len(v) == 2 else (v, (0, 0, 0)); R = b.bone.matrix_local.to_3x3(); b.rotation_quaternion = (R.transposed() @ Euler([math.radians(x) for x in v]).to_matrix() @ R).to_quaternion(); b.location = R.transposed() @ Vector(dd)
            bpy.context.view_layer.update(); b = arm.pose.bones['arma.R']; w.rotation_mode = 'QUATERNION'; w.matrix_world = arm.matrix_world @ b.matrix @ Matrix.Rotation(-math.pi / 2, 4, 'X')
            foto(f'{sys.argv[3]}_{i}.png', (0, 0, .95), 9, 35, 25, 230, 260, 6, lente=95); fs.append(f'{sys.argv[3]}_{i}.png')
        from PIL import Image
        W = Image.new('RGB', (2300, 520)); [W.paste(Image.open(f), (230 * (i % 10), 260 * (i // 10))) for i, f in enumerate(fs)]; W.save(sys.argv[3] + '.png')

    print('fim', flush=True); os._exit(0)
