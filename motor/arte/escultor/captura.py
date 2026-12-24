"""Captura de movimento (CMU, livre) -> animações nos nossos esqueletos, com pano simulado.
BASE_MOCAP = pasta do repositório cmu-mocap (ver baixa_base.sh)."""
import os, glob, math, numpy as np
MC = os.environ.get('BASE_MOCAP', '/home/user/una-dinosauria/cmu-mocap'); X3 = np.eye(3); _L = {}
QZ = np.array([[1., 0, 0], [0, 0, -1], [0, 1, 0]])   # Y para cima/olha +Z  ->  Z para cima/olha -Y
def _rot(e, a):
    a = np.radians(a); c, s = np.cos(a), np.sin(a); R = np.zeros((len(a), 3, 3)); i = 'XYZ'.index(e); j, k = (i + 1) % 3, (i + 2) % 3; R[:, i, i] = 1; R[:, j, j] = c; R[:, k, k] = c; R[:, j, k] = -s; R[:, k, j] = s; return R
class Bvh:
    """Juntas em Z-para-cima. R[junta] = rotação global em relação à pose T; P[junta] = posição (unidade do ator)."""
    def __init__(s, n):
        L = open(glob.glob(f'{MC}/**/{n}.bvh', recursive=True)[0]).read().split('\n'); s.nome, pilha, s.pai, s.of, s.ch = [], [], {}, {}, []; i = 0; fim = False
        while not L[i].startswith('MOTION'):
            p = L[i].split(); i += 1
            if not p: continue
            if p[0] in ('ROOT', 'JOINT'): j = p[1]; s.pai[j] = pilha[-1] if pilha else None; s.nome.append(j); pilha.append(j); fim = False
            elif p[0] == 'End': pilha.append(pilha[-1] + '_fim'); s.pai[pilha[-1]] = pilha[-2]; fim = True
            elif p[0] == 'OFFSET': s.of[pilha[-1]] = np.array([float(x) for x in p[1:4]])
            elif p[0] == 'CHANNELS': s.ch.append((pilha[-1], p[2:]))
            elif p[0] == '}': pilha.pop()
        D = np.array([[float(x) for x in l.split()] for l in L[i + 3:] if l.strip()]); s.n = len(D); s.fps = 120.; c = 0; G, s.P = {}, {}
        for j, cs in s.ch:
            R = np.broadcast_to(X3, (s.n, 3, 3)).copy(); t = np.broadcast_to(s.of[j], (s.n, 3)).copy()
            for e in cs:
                if e.endswith('position'): t[:, 'XYZ'.index(e[0])] = D[:, c]
                else: R = R @ _rot(e[0], D[:, c])
                c += 1
            p = s.pai[j]; G[j] = R if p is None else G[p] @ R; s.P[j] = t if p is None else s.P[p] + np.einsum('nij,nj->ni', G[p], t)
        for j in s.of:
            if j.endswith('_fim'): p = s.pai[j]; s.P[j] = s.P[p] + G[p] @ s.of[j]
        s.R = {j: QZ @ (g @ g[0].T) @ QZ.T for j, g in G.items()}; s.P = {j: p @ QZ.T for j, p in s.P.items()}
        s.perna = np.linalg.norm(s.P['LeftLeg'][0] - s.P['LeftUpLeg'][0]) + np.linalg.norm(s.P['LeftFoot'][0] - s.P['LeftLeg'][0]); s.chao = min(np.percentile(s.P[f][1:, 2], 2) for f in ('LeftToeBase', 'RightToeBase'))
def bvh(n):
    if n not in _L: _L[n] = Bvh(n)
    return _L[n]
def folha(n, arq, a=1, b=None, nq=32, col=8):
    """Folha de poses para escolher trechos: frente do ator virada para a esquerda-baixo, com o número do quadro."""
    from PIL import Image, ImageDraw; m = bvh(n); b = b or m.n - 1; W = Image.new('RGB', (col * 170, math.ceil(nq / col) * 190), (24, 24, 28)); d = ImageDraw.Draw(W); e = 78 / m.perna
    for q, f in enumerate(np.linspace(a, b, nq).astype(int)):
        ox, oy = (q % col) * 170 + 85, (q // col) * 190 + 176; h = m.P['Hips'][f]
        def pr(p): v = p - (h[0], h[1], m.chao); return ox + (v[0] * .75 - v[1] * .66) * e, oy - (v[2] + .18 * (v[0] * -.66 - v[1] * .75) * -1) * e
        for j, p in m.pai.items():
            if p is None: continue
            cor = (255, 120, 90) if 'Right' in j or j[0] == 'R' and j[1].isupper() else (110, 170, 255) if 'Left' in j or j[0] == 'L' and j[1].isupper() else (230, 230, 230); d.line([pr(m.P[p][f]), pr(m.P[j][f])], fill=cor, width=3)
        d.text((ox - 80, oy - 172), str(f), fill=(255, 230, 120))
    W.save(arq)
# ---------------------------------------------------------------- do ator para o nosso esqueleto
FONTE = {'quadril': 'Hips', 'coluna': 'Spine', 'peito': 'Spine1', 'pescoco': 'Neck1', 'cabeca': 'Head'}
for _s, _n in (('.L', 'Left'), ('.R', 'Right')): FONTE |= {'clavicula' + _s: _n + 'Shoulder', 'braco' + _s: _n + 'Arm', 'antebraco' + _s: _n + 'ForeArm', 'mao' + _s: _n + 'Hand', 'coxa' + _s: _n + 'UpLeg', 'canela' + _s: _n + 'Leg', 'pe' + _s: _n + 'Foot', 'ponta' + _s: _n + 'ToeBase'}
FILHO = {'braco': 'ForeArm', 'antebraco': 'Hand', 'coxa': 'Leg', 'canela': 'Foot'}
def orto(R): U, _, V = np.linalg.svd(R); d = np.sign(np.linalg.det(U @ V)); V = V.copy(); V[..., 2, :] *= d[..., None]; return U @ V
def arco(a, b):
    a = a / np.linalg.norm(a, axis=-1, keepdims=True); b = b / np.linalg.norm(b, axis=-1, keepdims=True); v = np.cross(a, b); c = (a * b).sum(-1)[..., None, None]; K = np.zeros(v.shape[:-1] + (3, 3)); K[..., 0, 1], K[..., 0, 2], K[..., 1, 0], K[..., 1, 2], K[..., 2, 0], K[..., 2, 1] = -v[..., 2], v[..., 1], v[..., 2], -v[..., 0], -v[..., 1], v[..., 0]; return X3 + K + K @ K / np.maximum(1 + c, 1e-3)
def eixo(g, e): return _rot(e, np.atleast_1d(np.asarray(g, float)))   # graus em torno de X, Y ou Z do modelo
def _troca(n): return n[:-2] + ('.R' if n.endswith('.L') else '.L') if n[-2:] in ('.L', '.R') else n
class Clipe:
    """D[osso] (T,3,3): rotação global em cima da pose de descanso; raiz (T,3): deslocamento do quadril (m)."""
    def __init__(s, D, raiz, fps=30.): s.D, s.raiz, s.fps, s.n = D, raiz, fps, len(raiz)
class Ator:
    """ossos = esqueleto do jogo; postura = {osso: graus de inclinação para a frente} somada a tudo; tecidos = correntes de pano."""
    def __init__(s, ossos, postura={}, tecidos=(), corpo=None):
        s.O = ossos; s.dir = {b: np.subtract(o[2], o[1]) for b, o in ossos.items()}; s.cab = {b: np.array(o[1], float) for b, o in ossos.items()}; s.postura = postura; s.tec = tecidos; s.corpo = corpo or {}
        s.perna = np.linalg.norm(s.dir['coxa.L']) + np.linalg.norm(s.dir['canela.L']); s.ordem = []
        def poe(b):
            if b in s.ordem: return
            if ossos[b][0]: poe(ossos[b][0])
            s.ordem.append(b)
        [poe(b) for b in ossos]
    def fk(s, c):
        P = {}
        for b in s.ordem:
            p = s.O[b][0]
            if b == 'quadril': P[b] = s.cab[b] + c.raiz
            elif p is None: P[b] = np.broadcast_to(s.cab[b], (c.n, 3))
            else: P[b] = P[p] + np.einsum('nij,j->ni', c.D[p], s.cab[b] - s.cab[p])
        return P
    def le(s, nome, quadros, espelho=False, frente=None, preso=True, reto=True, braco=1.):
        """quadros = lista de quadros do ator (fracionários), um por quadro de saída (30 fps). frente = quadro cuja direção vira a frente."""
        m = bvh(nome); q = np.clip(np.asarray(quadros, float), 1, m.n - 1); i = np.floor(q).astype(int); j = np.minimum(i + 1, m.n - 1); w = (q - i)[:, None, None]; M = np.diag([-1., 1, 1]); D = {}
        pg = lambda n: m.P[n][i] * (1 - w[:, :, 0]) + m.P[n][j] * w[:, :, 0]
        for b in s.O:
            f = FONTE.get(_troca(b) if espelho else b)
            if f is None: continue
            R = orto(m.R[f][i] * (1 - w) + m.R[f][j] * w); D[b] = M @ R @ M if espelho else R
        def yaw(k): h = m.R['Hips'][k]; e = m.R['Spine1'][k]; v = -(h[:, 1] + .6 * e[:, 1]); a = math.atan2(v[0], -v[1]); return -a if espelho else a
        ref = yaw(int(frente)) if frente is not None else yaw(int(q[len(q) // 2])); Rz = _rot('Z', np.full(1, -math.degrees(ref)))[0]
        h = pg('Hips') * ((-1, 1, 1) if espelho else (1, 1, 1)); e = s.perna / m.perna; r = (h - h[0]) @ Rz.T * e; r[:, 2] = 0
        if reto: r -= np.linspace(0, 1, len(r))[:, None] * r[-1]
        for b in list(D):
            D[b] = Rz @ D[b]; k = b[:-2]
            if k in FILHO: l = ('Left' if (b[-1] == 'L') != espelho else 'Right'); d = m.P[l + FILHO[k]][0] - m.P[FONTE[_troca(b) if espelho else b]][0]; d = d * ((-1, 1, 1) if espelho else (1, 1, 1)); A = arco(s.dir[b], d); D[b] = D[b] @ A; s._A = getattr(s, '_A', {}); s._A[b] = A
        for l in ('.L', '.R'):
            if 'mao' + l in D: D['mao' + l] = D['mao' + l] @ s._A['antebraco' + l]
        c = Clipe(D, r); s._resto(c); s._postura(c)
        lo = np.min([pg(f)[:, 2] for f in ('LeftToeBase', 'RightToeBase', 'LeftFoot', 'RightFoot')], 0) - m.chao; s.chao(c, np.maximum(lo * e - .03, 0) if preso else None); return c
    def _resto(s, c):
        for b in s.ordem:
            if b not in c.D: p = s.O[b][0]; c.D[b] = c.D[p].copy() if p else np.broadcast_to(X3, (c.n, 3, 3)).copy()
    def _postura(s, c):
        ac = {}
        for b in s.ordem:
            p = s.O[b][0]; a = ac.get(p, 0) + s.postura.get(b, 0) if b not in ('raiz', 'quadril') and not b.startswith(('coxa', 'canela', 'pe', 'ponta')) or b == 'peito' else 0; ac[b] = a
            if a and not b.startswith(('braco', 'antebraco', 'mao')): f = c.D['quadril'][:, :, 0]; f = f * (1, 1, 0); f /= np.linalg.norm(f, axis=1)[:, None]; t = math.radians(a); K = np.zeros((c.n, 3, 3)); K[:, 0, 2], K[:, 1, 2], K[:, 2, 0], K[:, 2, 1] = f[:, 1], -f[:, 0], -f[:, 1], f[:, 0]; c.D[b] = (X3 + math.sin(t) * K + (1 - math.cos(t)) * K @ K) @ c.D[b]
    def chao(s, c, pulo=None, ossos=('pe', 'ponta')):
        """Encosta a sola no chão em todo quadro (mais o pulo do ator)."""
        P = s.fk(c); z = []
        for b in s.O:
            if b[:-2] in ossos:
                for p in ((s.dir[b] * 0, s.dir[b]) if b[:-2] == 'ponta' else (s.dir[b] * 0,)): alt = (s.cab[b] + p)[2]; z.append(P[b][:, 2] + np.einsum('nij,j->ni', c.D[b], p)[:, 2] - alt)
        d = -np.min(z, 0) + (0 if pulo is None else pulo); k = np.array([1, 2, 3, 2, 1.]) / 9; d = np.convolve(np.pad(d, 2, 'edge'), k, 'valid'); c.raiz[:, 2] += d; return c
    def ciclo(s, nome, a, b, mn, mx, vel=1., **k):
        """Acha sozinho o melhor trecho que se repete entre os quadros a..b do ator (mn..mx quadros) e fecha o laço."""
        m = bvh(nome); J = ['LeftLeg', 'RightLeg', 'LeftFoot', 'RightFoot', 'LeftForeArm', 'RightForeArm', 'LeftHand', 'RightHand', 'Head', 'Spine1']; H = m.R['Hips']; X = np.concatenate([np.einsum('nji,nj->ni', H, m.P[j] - m.P['Hips']) for j in J], 1) / m.perna; V = np.gradient(X, axis=0) * 12; X = np.concatenate((X, V), 1); best = (9e9,)
        for i in range(a, b - mn, 2):
            js = np.arange(i + mn, min(b, i + mx), 2)
            if len(js): d = np.linalg.norm(X[js] - X[i], axis=1); g = d.argmin(); best = min(best, (d[g], i, js[g]))
        _, i, j = best; n = max(2, int(round((j - i) / 120 * 30 / vel))); x = max(2, n // 4); q = i + np.arange(-x, n + 1) * (j - i) / n; q0 = max(q[0], 1); q = np.maximum(q, q0); c = s.le(nome, q, frente=(i + j) // 2, **k)
        w = np.zeros(n + 1); w[n - x:] = np.linspace(0, 1, x + 1) ** 1.0; w = w * w * (3 - 2 * w); ini, fim = slice(x, None), slice(0, x + 1); D = {}   # os últimos quadros viram os que vêm antes do começo
        for o, R in c.D.items(): A = R[ini].copy(); B = R[fim]; A[n - x:] = orto(A[n - x:] * (1 - w[n - x:, None, None]) + B * w[n - x:, None, None]); D[o] = A
        r = c.raiz[ini].copy(); rb = c.raiz[fim]; r[:, :2] -= r[0, :2]; r[:, :2] -= np.linspace(0, 1, n + 1)[:, None] * r[-1, :2]; r[n - x:, 2] = r[n - x:, 2] * (1 - w[n - x:]) + rb[:, 2] * w[n - x:]; r[:, :2] -= r[:, :2].mean(0); print(f'  ciclo {nome} {i}-{j} erro {best[0]:.2f}'); k_ = Clipe(D, r); k_.laco = True; return k_
    def golpe(s, nome, ritmo, base=None, ent=.12, sai=.28, bate=None, **k):
        """ritmo = [(quadro do ator, segundo no jogo), ...]; base = clipe parado de onde sai e para onde volta."""
        T = ritmo[-1][1]; t = np.arange(int(round(T * 30)) + 1) / 30; from scipy.interpolate import PchipInterpolator as I; q = I([r[1] for r in ritmo], [r[0] for r in ritmo])(t); c = s.le(nome, q, frente=bate or ritmo[len(ritmo) // 2][0], **k)
        if base is not None: s.emenda(c, base, ent, sai)
        c.laco = False; return c
    def emenda(s, c, base, ent, sai):
        t = np.arange(c.n) / 30; T = t[-1]; w = np.clip(np.minimum(t / max(ent, 1e-3), (T - t) / max(sai, 1e-3) if sai else 9), 0, 1); w = w * w * (3 - 2 * w)
        for b in c.D: c.D[b] = orto(c.D[b] * w[:, None, None] + base.D[b][:1] * (1 - w)[:, None, None])
        c.raiz = c.raiz * w[:, None] + base.raiz[:1] * (1 - w)[:, None]; return c
    def soma(s, c, osso, ang, e='X', filhos=True):
        """Soma graus (vetor por quadro) num osso e em tudo que pende dele. Quadril também roda o corpo todo."""
        R = _rot(e, np.broadcast_to(np.asarray(ang, float), (c.n,))); alvo = {osso}
        if filhos:
            for b in s.ordem:
                if s.O[b][0] in alvo: alvo.add(b)
        for b in alvo: c.D[b] = R @ c.D[b]
        return c
    # ------------------------------------------------------------ pano
    def pano(s, c, vento=0., grav=9.8, rig=.10, atrito=.965):
        """Correntes de ossos: gravidade, vento de quem anda (m/s para trás), colisão com pernas e tronco. Laço roda três vezes."""
        if not s.tec: return c
        P = s.fk(c); n = c.n; cx = [(a, b, r) for a, b, r in s.corpo.get('capsulas', [])]; sub = 6; dt = 1 / 30 / sub; ciclo_ = getattr(c, 'laco', False); per = n - 1 if ciclo_ else n; volta = 4 if ciclo_ else 1; pre = 0 if ciclo_ else 40
        A = lambda b, v, f: P[b][f] + c.D[b][f] @ (np.asarray(v) - s.cab[b])
        for t in s.tec:
            for q in t['fios']:   # nomes dos ossos, do topo para a barra
                pai = s.O[q[0]][0]; pts = [s.cab[b] for b in q] + [s.cab[q[-1]] + s.dir[q[-1]]]; L = [np.linalg.norm(pts[i + 1] - pts[i]) for i in range(len(q))]; rest = np.array(pts); X = np.array([A(pai, p, 0) for p in pts]); V = np.zeros_like(X); sai = np.zeros((n, len(pts), 3)); ks = list(range(-pre, 0)) + list(range(per * volta)); fase = sum(map(ord, q[0])) * .7
                for ki, k in enumerate(ks):
                    f0 = 0 if k < 0 else k % per; f1 = 0 if k < 0 else min(f0 + 1, n - 1)
                    for u in range(sub):
                        w = (u + 1) / sub; topo = A(pai, pts[0], f0) * (1 - w) + A(pai, pts[0], f1) * w; T = (ki + w) / 30; alvo = [A(pai, p, f0) * (1 - w) + A(pai, p, f1) * w for p in pts]; Xa = X.copy(); X = X + V * dt; raj = 1 + .55 * math.sin(T * 5.1 + fase) + .3 * math.sin(T * 8.3 + fase * 2)
                        X[1:, 2] -= grav * dt * dt; X[1:, 1] += (vento * 3.2 * raj + .8 * math.sin(T * 2.1 + fase)) * dt * dt * np.arange(1, len(pts)) / 2; X[1:, 0] += .9 * math.sin(T * 3.3 + fase) * dt * dt; X[0] = topo; X[1:] += (np.array(alvo)[1:] - X[1:]) * (rig * dt * 12 / np.arange(1, len(pts))[:, None])
                        for _ in range(3):
                            for i in range(1, len(pts)): d = X[i] - X[i - 1]; l = np.linalg.norm(d); X[i] = X[i - 1] + d * L[i - 1] / l
                            for a, b, r in cx:
                                pa = P[a][f0] * (1 - w) + P[a][f1] * w; pb = (P[b][f0] * (1 - w) + P[b][f1] * w) if isinstance(b, str) else pa + c.D[a][f0] @ np.asarray(b); ab = pb - pa; h = np.clip(((X[1:] - pa) @ ab) / (ab @ ab), 0, 1); d = X[1:] - pa - h[:, None] * ab; l = np.linalg.norm(d, axis=1); m = l < r
                                if m.any(): X[1:][m] += d[m] / l[m, None] * (r - l[m])[:, None]
                            X[1:, 2] = np.maximum(X[1:, 2], .015)
                        V = (X - Xa) / dt * atrito; V = np.clip(V, -9, 9)
                    if k >= per * (volta - 1) and k >= 0: sai[(k % per) + (1 if ciclo_ else 0)] = X
                    if not ciclo_ and k == 0: pass
                if ciclo_: sai[0] = sai[n - 1]
                R = c.D[pai]
                for i, b in enumerate(q): d0 = np.einsum('nij,j->ni', R, rest[i + 1] - rest[i]); R = arco(d0, sai[:, i + 1] - sai[:, i]) @ R; c.D[b] = R
        return c
    def grava(s, arm, nome, c):
        """Escreve o clipe como ação do Blender (30 fps) numa faixa NLA."""
        import bpy; from mathutils import Matrix; arm.animation_data_create(); ac = bpy.data.actions.new(nome); fr = np.arange(c.n) + 1.
        for b in s.ordem:
            R = np.array(arm.data.bones[b].matrix_local.to_3x3()); p = s.O[b][0]; Dp = c.D[p] if p else np.broadcast_to(X3, (c.n, 3, 3)); B = R.T @ np.transpose(Dp, (0, 2, 1)) @ c.D[b] @ R; Q = np.array([Matrix(x).to_quaternion()[:] for x in B])
            for i in range(1, len(Q)):
                if Q[i] @ Q[i - 1] < 0: Q[i] *= -1
            if np.abs(Q - Q[0]).max() < 1e-4: Q = Q[:1]; ff = fr[:1]
            else: ff = fr
            for k in range(4): fc = ac.fcurves.new(f'pose.bones["{b}"].rotation_quaternion', index=k, action_group=b); fc.keyframe_points.add(len(ff)); fc.keyframe_points.foreach_set('co', np.column_stack((ff, Q[:, k])).ravel()); [setattr(x, 'interpolation', 'LINEAR') for x in fc.keyframe_points]
            if b == 'quadril':
                L = c.raiz @ R
                for k in range(3): fc = ac.fcurves.new(f'pose.bones["{b}"].location', index=k, action_group=b); fc.keyframe_points.add(c.n); fc.keyframe_points.foreach_set('co', np.column_stack((fr, L[:, k])).ravel()); [setattr(x, 'interpolation', 'LINEAR') for x in fc.keyframe_points]
        t = arm.animation_data.nla_tracks.new(); t.name = nome; t.strips.new(nome, 1, ac); t.mute = True; arm.animation_data.action = None; bpy.context.scene.render.fps = 30
# ---------------------------------------------------------------- correntes de pano
def fios(nome, pai, colunas):
    """colunas = [[p0, p1, p2...], ...] pontos do topo à barra. Devolve (ossos novos, tecido)."""
    O, F = {}, []
    for i, c in enumerate(colunas):
        l = []
        for k in range(len(c) - 1): b = f'{nome}{i}_{k}'; O[b] = (pai if k == 0 else l[-1], tuple(c[k]), tuple(c[k + 1])); l.append(b)
        F.append(l)
    return O, dict(fios=F)
def peso_fios(O, pai, z_prende=None, folga=.05):
    """Peso do pano: fios mais próximos (inverso da distância); perto do topo segue o osso pai."""
    bs = list(O); a = np.array([O[b][1] for b in bs], float); d = np.array([O[b][2] for b in bs], float) - a; L2 = (d * d).sum(1); topo = max(x[2] for x in a) if z_prende is None else z_prende
    def f(P):
        t = np.clip(np.einsum('nki,ki->nk', P[:, None] - a[None], d) / L2, 0, 1); q = np.linalg.norm(P[:, None] - a[None] - t[:, :, None] * d[None], axis=2); w = 1 / (q + .012) ** 4; w /= w.sum(1)[:, None]; k = np.clip((topo - P[:, 2]) / folga, 0, 1); r = {b: w[:, i] * k for i, b in enumerate(bs)}; r[pai] = 1 - k; return r
    return f
if __name__ == '__main__':
    import sys
    for x in sys.argv[2:]: p = x.split(':'); folha(p[0], f'{sys.argv[1]}/{p[0]}.png', *[int(y) for y in p[1:]])
