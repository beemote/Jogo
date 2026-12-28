"""Confere a anatomia de todos os movimentos de gente, quadro a quadro, direto do arquivo do jogo (modelos/gente.glb).
uso: anatomia.py [gente.glb] [--tudo]   Reprova: punho dobrado demais, mão virada ao contrário, cotovelo para o lado errado, braço dentro do corpo, palma longe do cabo."""
import json, struct, sys, numpy as np
F = next((a for a in sys.argv[1:] if a.endswith('.glb')), 'modelos/gente.glb'); b = open(F, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; J = json.loads(b[20:20 + n]); B = b[20 + n + 8:]
def ac(i):
    a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]; k = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; t = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5122: np.int16}[a['componentType']]; q = np.frombuffer(B, t, a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k).astype(float); return q / 32767 if a.get('normalized') and t is np.int16 else q
N = J['nodes']; nome = [x.get('name', '') for x in N]; pai = {c: i for i, x in enumerate(N) for c in x.get('children', [])}; ix = {x: i for i, x in enumerate(nome)}
def mat(q): x, y, z, w = q.T; return np.stack((1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)), -1).reshape(-1, 3, 3)
def mundo(R, T, n):
    W = {}
    def f(i):
        if i in W: return W[i]
        r = R.get(i, np.repeat(mat(np.array([N[i].get('rotation', (0, 0, 0, 1))], float)), n, 0)); t = T.get(i, np.repeat(np.array([N[i].get('translation', (0, 0, 0))], float), n, 0))
        if i in pai: a, p = f(pai[i]); W[i] = (a @ r, p + np.einsum('nij,nj->ni', a, t))
        else: W[i] = (r, t)
        return W[i]
    return f
un = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9); f0 = mundo({}, {}, 1); P0 = lambda o: f0(ix[o])[1][0]; R0 = lambda o: f0(ix[o])[0][0]
ruim = {}; tot = 0
for a in J['animations']:
    nm = a['name']
    if nm in ('morrer',): continue
    ts = max((ac(s['input'])[:, 0] for s in a['samplers']), key=len); m = len(ts); R, T = {}, {}
    for c in a['channels']:
        s = a['samplers'][c['sampler']]; t = ac(s['input'])[:, 0]; v = ac(s['output']); v = v if len(v) == len(t) else v[1::3]; q = np.column_stack([np.interp(ts, t, v[:, k]) for k in range(v.shape[1])]) if len(t) != m else v; p = c['target']['path']; i = c['target']['node']
        if p == 'rotation': R[i] = mat(un(q))
        elif p == 'translation': T[i] = q
    W = mundo(R, T, m); pos = lambda o: W(ix[o])[1]; gira = lambda o, d: np.einsum('nij,j->ni', W(ix[o])[0] @ R0(o).T, d); D = lambda o, d: gira(o, un(np.asarray(d, float))); r = {}; tot += 1
    for l, s_ in (('.L', 1), ('.R', -1)):
        om, co, pu, pa = (pos(o + l) for o in ('braco', 'antebraco', 'mao', 'arma')); f = un(pu - co); h = D('mao' + l, P0('arma' + l) - P0('mao' + l)); h0 = un(P0('arma' + l) - P0('mao' + l)); fr = un(P0('mao' + l) - P0('antebraco' + l)); r['punho' + l] = np.degrees(np.abs(np.arccos(np.clip((f * h).sum(1), -1, 1)) - 0 * np.arccos(np.clip(h0 @ fr, -1, 1))))
        w = D('arma' + l, R0('arma' + l)[:, 1]); s = un(om - co); fo = D('peito', (0, .15, 1)); pj = lambda v: v - (v * f).sum(1)[:, None] * f; u = un(un(pj(s)) + 0 * fo) if 0 else un(pj(s) + .22 * pj(fo) / 1.); w_ = un(pj(w)); r['giro' + l] = np.degrees(np.arccos(np.clip((w_ * u).sum(1), -1, 1)))
        # cotovelo não dobra para trás: o ponto do cotovelo fica atrás/abaixo da linha ombro-mão
        flex = np.degrees(np.arccos(np.clip((un(co - om) * f).sum(1), -1, 1))); li = om + (pu - om) * (((co - om) * (pu - om)).sum(1) / ((pu - om) ** 2).sum(1))[:, None]; e = un(co - li); lado = D('peito', (s_, 0, 0)); tr = D('peito', (0, 0, -1)); ba = D('peito', (0, -1, 0)); r['cotovelo' + l] = np.where(flex > 25, -np.maximum.reduce([(e * lado).sum(1), (e * tr).sum(1), (e * ba).sum(1)]), -1) * 90
        # dentro do corpo: distância do punho e do meio do antebraço ao eixo do tronco (elipse 17 x 13 cm)
        X0, X1 = pos('quadril'), pos('pescoco'); ax = un(X1 - X0)
        for q in (pu, .5 * (co + pu)): v = q - X0; k = (v * ax).sum(1); ins = (k > 0) & (k < np.linalg.norm(X1 - X0, axis=1) - .06); p = v - k[:, None] * ax; d = np.hypot((p * lado).sum(1) / .165, (p * D('peito', (0, 0, 1))).sum(1) / .125); r['corpo' + l] = np.maximum(r.get('corpo' + l, 0), np.where(ins, (1 - d) * 100, 0))
        jl = {k: np.degrees(np.arccos(np.clip((un(pos('canela' + l) - pos('coxa' + l)) * un(pos('pe' + l) - pos('canela' + l))).sum(1), -1, 1))) for k in 'x'}['x']
    if nm.endswith(('_2', '_h')): w = D('arma.R', R0('arma.R')[:, 1]); v = pos('arma.L') - pos('arma.R'); r['cabo.L'] = np.linalg.norm(v - (v * w).sum(1)[:, None] * w, axis=1) * 100
    lim = {'punho': 50, 'giro': 100, 'cotovelo': 20, 'corpo': 12, 'cabo': 5}; q = {k: (round(float(v.max()), 0), round(float(ts[v.argmax()]), 2), int((v > lim[k[:-2]]).sum())) for k, v in r.items() if (v > lim[k[:-2]]).sum() > 1}
    if q: ruim[nm] = q
    if '--tudo' in sys.argv: print(nm, {k: round(float(v.max())) for k, v in r.items()})
for k, v in ruim.items(): print('TORTO', k, ' '.join(f'{a}={x[0]:.0f} em {x[1]}s ({x[2]} quadros)' for a, x in v.items()))
print(f'anatomia: {tot} movimentos, {len(ruim)} reprovados')
