"""Movimentos das pessoas: captura de ator (CMU) no nosso esqueleto, mais braços por cinemática inversa onde a cena pede (arco, montaria).
Grava modelos/gente.glb = esqueleto + rosto + 22 animações."""
from pessoa import *; from captura import _rot, X3
def ik(A, c, l, alvo, polo, membro='braco', q=1., solta=True):
    """Leva a mão (ou o pé) até alvo (n,3) no mundo; polo = lado para onde o cotovelo/joelho aponta."""
    a, b, m = {'braco': ('braco', 'antebraco', 'mao'), 'coxa': ('coxa', 'canela', 'pe')}[membro]; a, b, m = a + l, b + l, m + l; P = A.fk(c); al = np.broadcast_to(np.asarray(alvo, float), (c.n, 3)); q = np.broadcast_to(np.asarray(q, float), (c.n,))[:, None]; al = P[m] * (1 - q) + al * q
    L1, L2 = np.linalg.norm(A.dir[a]), np.linalg.norm(A.dir[b]); d = al - P[a]; D = np.linalg.norm(d, axis=1); D_ = np.clip(D, .05, (L1 + L2) * .995); u = d / D[:, None]; k = (L1 ** 2 + D_ ** 2 - L2 ** 2) / (2 * L1 * D_); ang = np.arccos(np.clip(k, -1, 1)); po = np.broadcast_to(np.asarray(polo, float), (c.n, 3)); po = po - (po * u).sum(1)[:, None] * u; po /= np.linalg.norm(po, axis=1)[:, None] + 1e-9
    cot = P[a] + u * (L1 * np.cos(ang))[:, None] + po * (L1 * np.sin(ang))[:, None]; fim = P[a] + u * D_[:, None]; v1 = np.einsum('nij,j->ni', c.D[a], A.dir[a]); R1 = arco(v1, cot - P[a]); Rm = c.D[m].copy(); D1 = R1 @ c.D[a]; v2 = np.einsum('nij,j->ni', R1 @ c.D[b], A.dir[b]); R2 = arco(v2, fim - cot); w = q[:, None]; nova = {a: D1, b: R2 @ R1 @ c.D[b]}
    for o, X in nova.items(): c.D[o] = orto(c.D[o] * (1 - w) + X * w)
    fi = [m] + (['arma' + l] if membro == 'braco' else ['ponta' + l])
    for o in fi: c.D[o] = (R2 @ R1 @ c.D[o]) if solta else c.D[o]
    return c
def _alisa(R, s=1.2, laco=False):
    from scipy.ndimage import gaussian_filter1d as g; return orto(g(R, s, axis=0, mode='wrap' if laco else 'nearest'))
def punho(A, c, l, d=None, q=1., desvio=32., giro=78., liso=1.2):
    """Mão com a anatomia de gente: o punho quase não dobra, quem aponta a arma é o giro do antebraço. d = para onde a arma aponta (None = a direção do ator)."""
    an, m, ar, br = 'antebraco' + l, 'mao' + l, 'arma' + l, 'braco' + l; un = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9); f0, h0, w0 = un(A.dir[an]), un(A.dir[m]), un(A.dir[ar]); w = un(np.einsum('nij,j->ni', c.D[ar], w0))
    if d is not None: k = np.broadcast_to(np.asarray(q, float), (c.n,))[:, None]; w = un(w * (1 - k) + un(np.broadcast_to(np.asarray(d, float), (c.n, 3))) * k)
    f = un(np.einsum('nij,j->ni', c.D[an], f0)); a0 = math.acos(np.clip(h0 @ w0, -1, 1)); per = w - (w * f).sum(1)[:, None] * f; fr = np.linalg.norm(per, axis=1)
    s = -un(np.einsum('nij,j->ni', c.D[br], A.dir[br])); u = s - (s * f).sum(1)[:, None] * f; fo = np.einsum('nij,j->ni', c.D['peito'], np.array((0, -1., .15))); fo = fo - (fo * f).sum(1)[:, None] * f; u = un(u + .22 * fo); per = un(np.where(fr[:, None] < .05, u, per))   # u = lado do polegar com o antebraço neutro
    x = np.cross(f, u); th = np.arctan2((per * x).sum(1), (per * u).sum(1)); lim = math.radians(giro); th = np.clip(th, -lim, lim); per = np.cos(th)[:, None] * u + np.sin(th)[:, None] * x
    a = np.arctan2(np.linalg.norm(w - (w * f).sum(1)[:, None] * f, axis=1), (w * f).sum(1)); b = np.clip(a0 - a, -math.radians(desvio), math.radians(desvio)); h = np.cos(b)[:, None] * f - np.sin(b)[:, None] * per * 1.; w = np.cos(a0 - b)[:, None] * f + np.sin(a0 - b)[:, None] * per
    B = lambda h, w: np.stack((un(h), un(w - (w * un(h)).sum(-1, keepdims=True) * un(h)), np.cross(un(h), un(w - (w * un(h)).sum(-1, keepdims=True) * un(h)))), -1); M = B(h, w) @ B(h0, w0).T; M = _alisa(M, liso, getattr(c, "laco", False)); c.D[m] = M; c.D[ar] = M.copy()
    # a pele do antebraço torce junto, aos poucos
    R = M @ np.swapaxes(c.D[an], 1, 2); y0 = u; y1 = np.einsum('nij,nj->ni', R, y0); y1 = y1 - (y1 * f).sum(1)[:, None] * f; t = np.arctan2((np.cross(y0, y1) * f).sum(1), (y0 * y1).sum(1)) * .55; K = np.zeros((c.n, 3, 3)); K[:, 0, 1], K[:, 0, 2], K[:, 1, 0], K[:, 1, 2], K[:, 2, 0], K[:, 2, 1] = -f[:, 2], f[:, 1], f[:, 2], -f[:, 0], -f[:, 1], f[:, 0]; c.D[an] = (X3 + np.sin(t)[:, None, None] * K + (1 - np.cos(t))[:, None, None] * K @ K) @ c.D[an]; return c
def empunha(A, c, l, ponto, d, polo, q=1., **k):
    """Leva a PALMA até o ponto e aponta a arma para d: o pulso se ajeita sozinho."""
    of = A.cab['arma' + l] - A.cab['mao' + l]; po = np.broadcast_to(np.asarray(ponto, float), (c.n, 3)); D0 = {b: c.D[b].copy() for b in ('braco' + l, 'antebraco' + l, 'mao' + l, 'arma' + l)}; al = po - np.einsum('nij,j->ni', c.D['mao' + l], of)
    for i in range(4):
        for b in D0: c.D[b] = D0[b].copy()
        ik(A, c, l, al, polo, q=q); punho(A, c, l, d, q=q, liso=.8, **k); al = po - np.einsum('nij,j->ni', c.D['mao' + l], of)
    return c
def no_cabo(A, c, dist, polo=(.7, .3, -1), sentido=1, **k):
    """A esquerda agarra o cabo da arma que está na direita, a dist metros da palma."""
    w = np.einsum('nij,j->ni', c.D['arma.R'], A.dir['arma.R']); w /= np.linalg.norm(w, axis=1)[:, None]; return empunha(A, c, '.L', A.fk(c)['arma.R'] + w * dist, w * sentido, polo, **k)
def copia(c): r = Clipe({b: R.copy() for b, R in c.D.items()}, c.raiz.copy()); r.laco = getattr(c, "laco", False); return r
def pose(A, base, T): n = int(round(T * 30)) + 1; c = Clipe({b: np.repeat(base.D[b][:1], n, 0) for b in base.D}, np.repeat(base.raiz[:1], n, 0)); c.laco = False; return c, np.arange(n) / 30
# ---------------------------------------------------------------- ofícios: cada gesto é uma lista de poses (segundo, valores), braços e pernas por cinemática inversa
def eixo_arma(A):
    """Matriz de repouso do osso da arma (x = fio da lâmina, y = cabo) igual à que o Blender dá ao osso."""
    import bpy; from mathutils import Vector
    d = bpy.data.armatures.new('t'); o = bpy.data.objects.new('t', d); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT'); b = d.edit_bones.new('b'); b.head = Vector(A.cab['arma.R']); b.tail = Vector(A.cab['arma.R'] + A.dir['arma.R']); bpy.ops.object.mode_set(mode='OBJECT'); M = np.array(d.bones['b'].matrix_local.to_3x3()); bpy.data.objects.remove(o); bpy.data.armatures.remove(d); return M
def gesto(A, P, T, K, pes=((.17, -.24), (-.20, .16)), laco=True, joelho=None, mao2=-.17, polo=((.7, .3, -1), (-.7, .3, -1)), lim={}):
    """K = [(t, col, tw, cab, raiz, mao direita, cabo, fio, mao esquerda ou None)]; col = curva para a frente, tw = giro (+ esquerda). mao2 = onde a esquerda pega no cabo."""
    from scipy.interpolate import PchipInterpolator as I
    c, y = pose(A, P, T); K = sorted(K, key=lambda k: k[0]); tt = np.array([k[0] for k in K]); X = [np.concatenate([np.atleast_1d(np.asarray(v, float)) for v in k[1:8]] + [np.asarray(k[8] if k[8] is not None else (0, 0, 0), float), [float(k[8] is not None)]]) for k in K]; X = np.array(X)
    if laco: tt = np.concatenate((tt[:-1] - T, tt, tt[1:] + T)); X = np.concatenate((X[:-1], X, X[1:]))
    v = I(tt, X)(y); col, tw, cab, rz, mr, cb, fi, ml, s2 = v[:, 0], v[:, 1], v[:, 2], v[:, 3:6], v[:, 6:9], v[:, 9:12], v[:, 12:15], v[:, 15:18], v[:, 18]
    for o in c.D: c.D[o] = np.repeat(np.eye(3)[None], c.n, 0)
    c.raiz = rz.copy(); A.soma(c, 'coluna', tw * .45, 'Z'); A.soma(c, 'peito', tw * .55, 'Z'); A.soma(c, 'cabeca', -tw * .8, 'Z'); q = .30 * tw; A.soma(c, 'quadril', q, 'Z')
    f = np.radians(tw + q); lado = np.stack((np.cos(f), np.sin(f), 0 * f), 1)   # dobra em torno do ombro, não do mundo
    def dobra(o, g):
        a = np.radians(g); k = lado; Kx = np.zeros((c.n, 3, 3)); Kx[:, 0, 1], Kx[:, 0, 2], Kx[:, 1, 0], Kx[:, 1, 2], Kx[:, 2, 0], Kx[:, 2, 1] = -k[:, 2], k[:, 1], k[:, 2], -k[:, 0], -k[:, 1], k[:, 0]; R = X3 + np.sin(a)[:, None, None] * Kx + (1 - np.cos(a))[:, None, None] * Kx @ Kx; alvo = {o}
        for b in A.ordem:
            if A.O[b][0] in alvo: alvo.add(b)
        for b in alvo: c.D[b] = R @ c.D[b]
    dobra('quadril', col * .30); dobra('coluna', col * .40); dobra('peito', col * .30); dobra('cabeca', cab - col * .55)
    for (l, s_), (x, yy) in zip((('.L', 1), ('.R', -1)), pes):
        h = A.cab['pe' + l][2] + (.09 if joelho == l else 0); ik(A, c, l, np.array((x, A.cab['pe' + l][1] + yy, h)), (s_ * .25, -1, -.2 if joelho == l else .1), 'coxa'); g = 48. if joelho == l else 0.; c.D['pe' + l] = _rot('X', np.full(c.n, g)); c.D['pe' + l] = _rot('Z', np.full(c.n, s_ * 14.)) @ c.D['pe' + l]; c.D['ponta' + l] = _rot('Z', np.full(c.n, s_ * 14.))
    cb = cb / np.linalg.norm(cb, axis=1)[:, None]; fi = fi - (fi * cb).sum(1)[:, None] * cb; fi /= np.linalg.norm(fi, axis=1)[:, None]; M = np.stack((fi, cb, np.cross(fi, cb)), 2) @ eixo_arma(A).T
    lim = {**dict(desvio=38., giro=88.), **lim}; ik(A, c, '.R', mr, polo[1]); c.laco = laco; empunha(A, c, '.R', mr, cb, polo[1], **lim); w = np.einsum('nij,j->ni', c.D['arma.R'], A.dir['arma.R']); w /= np.linalg.norm(w, axis=1)[:, None]; alvo = (A.fk(c)['arma.R'] + w * mao2) * (1 - s2)[:, None] + ml * s2[:, None]; empunha(A, c, '.L', alvo, w * (1 - s2)[:, None] + np.array((-.5, -.6, .5)) * s2[:, None], polo[0], **lim); return c
def lida(A, P):
    N_ = None; r = {}
    r['minerar'] = gesto(A, P, 1.10, [   # picareta: sobe por cima da cabeça, desce com o corpo todo, fica presa um instante
        (0, 16, 4, 0, (0, .02, -.05), (-.10, -.46, 1.02), (.05, -.95, -.05), (0, -.2, -1), N_), (.20, 0, -8, 0, (0, .05, -.02), (-.20, -.34, 1.40), (-.05, -.35, .95), (0, -1, -.3), N_), (.42, -16, -14, 6, (0, .09, .0), (-.15, -.06, 1.80), (.05, .80, .62), (0, -.6, .8), N_),
        (.55, 40, 6, 4, (0, -.10, -.15), (-.06, -.62, .86), (.03, -.90, -.42), (0, .4, -.9), N_), (.68, 42, 7, 4, (0, -.11, -.16), (-.06, -.62, .84), (.03, -.90, -.42), (0, .4, -.9), N_), (1.10, 16, 4, 0, (0, .02, -.05), (-.10, -.46, 1.02), (.05, -.95, -.05), (0, -.2, -1), N_)])
    r['cortar'] = gesto(A, P, 1.10, [   # machado: gira o tronco, bate de lado na altura da cintura
        (0, 14, -6, 0, (0, .02, -.05), (-.22, -.44, 1.06), (.10, -.95, .15), (1, .1, -.2), N_), (.40, 2, -52, 4, (-.03, .07, -.03), (-.32, -.22, 1.40), (-.55, .50, .66), (.2, -.7, .5), N_), (.55, 20, 26, 0, (.02, -.07, -.11), (-.02, -.60, 1.02), (.32, -.94, -.06), (1, .3, -.25), N_),
        (.68, 21, 28, 0, (.02, -.07, -.11), (.0, -.60, 1.00), (.34, -.94, -.08), (1, .3, -.25), N_), (1.10, 14, -6, 0, (0, .02, -.05), (-.22, -.44, 1.06), (.10, -.95, .15), (1, .1, -.2), N_)], pes=((.24, -.20), (-.26, .12)))
    r['ceifar'] = gesto(A, P, 1.00, [   # foice: a esquerda junta o feixe, a direita corta rente ao chão puxando para dentro
        (0, 56, 4, 8, (0, .10, -.24), (-.40, -.52, .52), (-.35, -.90, -.20), (1, -.3, 0), (.14, -.66, .62)), (.30, 60, -16, 10, (0, .11, -.26), (-.58, -.42, .46), (-.70, -.68, -.18), (.7, -.7, 0), (.12, -.74, .54)), (.52, 64, 22, 8, (0, .06, -.30), (.02, -.58, .38), (.30, -.93, -.18), (1, .3, 0), (.18, -.66, .52)),
        (.72, 46, 26, 4, (0, .08, -.22), (.06, -.50, .56), (.45, -.85, .05), (1, .4, 0), (.30, -.50, .80)), (1.00, 56, 4, 8, (0, .10, -.24), (-.40, -.52, .52), (-.35, -.90, -.20), (1, -.3, 0), (.14, -.66, .62))], pes=((.22, -.26), (-.22, .20)))
    f = lambda t, a, b: (t, 50 + a * 8, 6 + a * 12, 10, (0, .04, -.47 + a * .02), (-.12 + a * .17, -.52 - b * .13, .38 + b * .09), (.25 + a * .15, -.86, -.42), (.2, -.3, -1), (.20, -.58, .30 - a * .02))
    r['esfolar'] = gesto(A, P, .90, [f(0, 0, 0), f(.16, -1, 1), f(.34, 1, -1), f(.50, -.6, .8), f(.68, 1, -.6), f(.90, 0, 0)], pes=((.20, -.30), (-.18, .34)), joelho='.R', lim=dict(desvio=36.))
    b = lambda t, a: (t, 4 + a, -10 + a, 0, (0, .02, -.03 - .004 * a), (-.10, -.36, 1.05 + .006 * a), (.06, -.84, .50 + .02 * a), (0, .5, .84), N_)
    r['pescar'] = gesto(A, P, 2.4, [b(0, 0), b(.6, 1), b(1.2, 0), b(1.8, -1), b(2.4, 0)])
    r['lancar_vara'] = gesto(A, P, .95, [b(0, 0), (.34, -10, -32, 0, (0, .08, -.02), (-.34, .02, 1.50), (-.12, .78, .62), (0, .6, -.8), N_), (.52, 20, 8, -4, (0, -.08, -.08), (-.08, -.56, 1.22), (.05, -.98, .10), (0, .1, 1), N_), (.64, 18, 6, -4, (0, -.07, -.07), (-.08, -.54, 1.16), (.05, -.97, .20), (0, .2, 1), N_), b(.95, 0)], laco=False)
    z = lambda t, a: (t, -14 - a * 3, -14 + a * 4, 6, (0, .13 + .01 * a, -.13), (-.10 + .012 * a, -.32, 1.16 + .02 * a), (.06 + .05 * a, -.52, .85), (0, .85, .52), N_)
    r['fisgar'] = gesto(A, P, .60, [z(0, 0), z(.15, 1), z(.30, 0), z(.45, -1), z(.60, 0)], pes=((.20, -.30), (-.22, .20)))
    return r
def estilos(A, P, LV, cl):
    """Cada família de arma com o seu jeito: _l mãos livres, _2 cabo curto nas duas mãos, _h haste, _c cajado, _a arco, _b besta."""
    N_ = None
    def base(n, f): c = copia(LV[n]); t = np.arange(c.n) / (c.n - 1) * T2; f(c, t, n); return c
    def no_peito(c, p): X = A.fk(c)['peito']; return X + np.einsum('nij,j->ni', c.D['peito'], np.asarray(p, float) - A.cab['peito'])   # ponto preso ao tronco
    gira = lambda c, d: np.einsum('nij,j->ni', c.D['peito'], np.asarray(d, float))
    for n in ('parado', 'andar', 'correr'):
        corre = n != 'parado'
        def livre(c, t, n):
            if n == 'parado':
                for l, s_ in (('.L', 1), ('.R', -1)): empunha(A, c, l, np.column_stack((s_ * .30 + .006 * np.sin(t), np.full(c.n, -.13), .90 + .006 * np.sin(2 * t))), (-s_ * .55, -.80, -.05), (s_ * .35, 1, -.1))
            else: [punho(A, c, l, (-s_ * .15, -.85, .15), q=.8) for l, s_ in (('.L', 1), ('.R', -1))]
        cl[n + '_l'] = base(n, livre)
        def duas(c, t, n):
            if n == 'correr': p, d = (-.10, -.36, 1.12), (-.12, -.12, 1.)
            else: p, d = (-.14, -.33, 1.08), (-.42, -.38, .82)
            empunha(A, c, '.R', no_peito(c, p) + np.stack((0 * t, 0 * t, .010 * np.sin(2 * t)), 1), gira(c, d), (-.6, .5, -1)); no_cabo(A, c, -.13)
        cl[n + '_2'] = base(n, duas)
        def haste(c, t, n): empunha(A, c, '.R', no_peito(c, (-.26, -.12 if corre else -.16, 1.02)) + np.stack((0 * t, 0 * t, .008 * np.sin(2 * t)), 1), gira(c, (.55, -.62, .56) if not corre else (.62, -.60, .42)), (-.7, .8, -.5)); no_cabo(A, c, .38)
        cl[n + '_h'] = base(n, haste)
        def cajado(c, t, n):
            empunha(A, c, '.R', no_peito(c, (-.32, -.36, 1.06)) + np.stack((0 * t, 0 * t, .008 * np.sin(2 * t)), 1), gira(c, (-.04, -.16, 1.) if not corre else (.0, -.50, .86)), (-.55, 1, -.5))
            if not corre: empunha(A, c, '.L', np.column_stack((.27 + .006 * np.sin(t), np.full(c.n, -.24), .98 + .008 * np.sin(2 * t))), (-.35, -.80, .30), (.4, 1, -.3))
            else: punho(A, c, '.L', (-.15, -.85, .15), q=.8)
        cl[n + '_c'] = base(n, cajado)
        def arco(c, t, n):
            empunha(A, c, '.L', no_peito(c, (.27, -.36, 1.08)) + np.stack((0 * t, 0 * t, .008 * np.sin(2 * t)), 1), gira(c, (-.10, -.30, .95) if not corre else (-.10, -.62, .78)), (.55, 1, -.5))
            if not corre: empunha(A, c, '.R', np.column_stack((-.28 + .006 * np.sin(t), np.full(c.n, -.20), .96 + .008 * np.sin(2 * t))), (.30, -.85, .10), (-.4, 1, -.3))
            else: punho(A, c, '.R', (.15, -.85, .15), q=.8)
        cl[n + '_a'] = base(n, arco)
    G2 = lambda T, K, **k: gesto(A, P, T, K, laco=False, **k); f0 = (1, 0, 0)
    g2 = lambda t: (t, 3, 0, 0, (0, .01, -.03), (-.14, -.35, 1.07), (-.42, -.38, .82), f0, N_); gh = lambda t: (t, 3, -8, 0, (0, .02, -.04), (-.25, -.18, 1.00), (.55, -.62, .56), f0, N_)
    # duas mãos no cabo: talho em diagonal, malhada por cima
    cl['golpe1_2'] = G2(.70, [g2(0), (.17, -4, -46, 6, (-.02, .06, -.03), (-.17, -.20, 1.40), (-.30, .42, .85), f0, N_), (.30, 20, 14, 0, (.02, -.12, -.11), (-.04, -.58, 1.12), (.25, -.95, .10), f0, N_), (.42, 24, 46, -6, (.03, -.14, -.12), (.08, -.52, .98), (.55, -.76, -.28), f0, N_), (.56, 12, 12, -2, (.01, -.06, -.07), (-.03, -.50, 1.06), (.05, -.80, .45), f0, N_), g2(.70)], mao2=-.13, pes=((.20, -.30), (-.20, .20)))
    cl['golpe2_2'] = G2(.78, [g2(0), (.22, -14, -10, 8, (0, .08, .0), (-.06, -.10, 1.72), (.0, .72, .55), f0, N_), (.36, 34, 4, -4, (0, -.14, -.16), (-.03, -.60, .96), (.0, -.96, -.18), f0, N_), (.48, 38, 5, -6, (0, -.15, -.18), (-.03, -.58, .86), (.0, -.92, -.38), f0, N_), g2(.78)], mao2=-.13, pes=((.18, -.30), (-.20, .20)))
    cl['estocada_2'] = G2(.60, [g2(0), (.14, 0, -34, 4, (0, .07, -.04), (-.13, -.30, 1.14), (.14, -.98, .12), f0, N_), (.25, 16, 16, 0, (0, -.16, -.12), (-.03, -.66, 1.16), (.0, -1, .02), f0, N_), (.34, 16, 16, 0, (0, -.16, -.12), (-.03, -.64, 1.15), (.0, -1, .0), f0, N_), g2(.60)], mao2=-.13, pes=((.18, -.34), (-.20, .22)))
    # haste: varrida, pancada de cima, estocada comprida
    cl['golpe1_h'] = G2(.74, [gh(0), (.18, 2, -50, 4, (-.02, .06, -.05), (-.36, .04, 1.16), (-.62, -.60, .40), f0, N_), (.32, 16, 10, 0, (.02, -.11, -.11), (-.16, -.38, 1.08), (.30, -.95, .02), f0, N_), (.44, 18, 44, -4, (.03, -.12, -.11), (.0, -.42, 1.06), (.86, -.50, -.02), f0, N_), gh(.74)], mao2=.24, pes=((.22, -.30), (-.22, .20)))
    cl['golpe2_h'] = G2(.78, [gh(0), (.22, -12, -18, 6, (0, .08, .0), (-.18, -.16, 1.46), (.10, .02, .98), f0, N_), (.36, 30, 6, -4, (0, -.13, -.14), (-.14, -.34, 1.04), (.05, -.96, -.12), f0, N_), (.48, 32, 7, -4, (0, -.14, -.15), (-.14, -.34, .98), (.05, -.94, -.25), f0, N_), gh(.78)], mao2=.26, pes=((.20, -.32), (-.20, .20)))
    cl['estocada_h'] = G2(.62, [gh(0), (.15, -2, -44, 4, (0, .09, -.05), (-.34, .10, 1.10), (.16, -.98, .10), f0, N_), (.26, 18, 6, 0, (0, -.20, -.14), (-.18, -.40, 1.12), (.08, -1, .0), f0, N_), (.36, 18, 6, 0, (0, -.20, -.14), (-.18, -.39, 1.12), (.08, -1, .0), f0, N_), gh(.62)], mao2=.30, pes=((.18, -.40), (-.22, .24)))
    # cajado: recolhe, aponta o cristal para a frente com a outra mão aberta; levanta e crava no chão
    lc = (.27, -.24, .98); gc = lambda t: (t, 2, 0, 0, (0, .01, -.03), (-.32, -.37, 1.06), (-.04, -.16, 1.), f0, lc)
    cl['conjurar_c'] = G2(.70, [gc(0), (.16, -8, -30, 4, (0, .05, -.03), (-.38, -.12, 1.24), (-.12, .22, .96), f0, (.24, -.44, 1.20)), (.28, 14, 18, 0, (0, -.12, -.09), (-.20, -.62, 1.26), (.06, -.74, .66), f0, (.36, -.10, 1.04)), (.42, 13, 16, 0, (0, -.12, -.09), (-.20, -.60, 1.25), (.06, -.72, .68), f0, (.36, -.10, 1.04)), gc(.70)], pes=((.18, -.26), (-.20, .20)))
    cl['invocar_c'] = G2(1.00, [gc(0), (.30, -12, 0, -14, (0, .04, .01), (-.20, -.34, 1.70), (.0, -.10, 1.), f0, (.24, -.38, 1.60)), (.46, -12, 0, -14, (0, .04, .01), (-.20, -.34, 1.72), (.0, -.10, 1.), f0, (.26, -.38, 1.62)), (.60, 14, 0, 6, (0, -.06, -.12), (-.24, -.48, .96), (.0, -.06, 1.), f0, (.40, -.34, 1.02)), (.74, 14, 0, 4, (0, -.06, -.12), (-.24, -.48, .96), (.0, -.06, 1.), f0, (.40, -.34, 1.00)), gc(1.00)], pes=((.20, -.22), (-.20, .16)))
    for s, g, m in (('_2', g2, -.13), ('_h', gh, .24)):   # ergue a arma e crava no chão
        cl['invocar' + s] = G2(1.00, [g(0), (.30, -10, 0, -14, (0, .04, .01), (-.12, -.36, 1.60), (.10, -.10, 1.), f0, N_), (.46, -10, 0, -14, (0, .04, .01), (-.12, -.36, 1.62), (.10, -.10, 1.), f0, N_), (.60, 16, 0, 6, (0, -.06, -.12), (-.12, -.52, 1.04), (.10, -.62, .78), f0, N_), (.74, 16, 0, 4, (0, -.06, -.12), (-.12, -.52, 1.04), (.10, -.62, .78), f0, N_), g(1.00)], mao2=m, pes=((.20, -.22), (-.20, .16)))
    from scipy.interpolate import PchipInterpolator as I_
    def tronco(n, K, dist, polo=(-.6, .5, -1)):   # corpo do ator, braços presos ao tronco: K = [(segundo, palma, para onde a arma aponta)]
        c = copia(cl[n]); y = np.arange(c.n) / 30; v = I_([k[0] for k in K], [np.r_[k[1], k[2]] for k in K])(np.clip(y, K[0][0], K[-1][0])); X = A.fk(c)['peito'] + np.einsum('nij,nj->ni', c.D['peito'], v[:, :3] - A.cab['peito']); empunha(A, c, '.R', X, np.einsum('nij,nj->ni', c.D['peito'], v[:, 3:]), polo, desvio=42.); return no_cabo(A, c, dist, desvio=42.)
    r2, rh = ((-.14, -.33, 1.08), (-.42, -.38, .82)), ((-.24, -.20, 1.04), (.55, -.62, .56))
    for s, dist, r in (('_2', -.13, r2), ('_h', .32, rh)):
        a, d = r; lo = (.03, -.44, 1.16) if s == '_2' else (-.18, -.38, 1.12); cima = (-.03, -.34, 1.62) if s == '_2' else (-.16, -.32, 1.46); ch = (-.03, -.48, 1.00) if s == '_2' else (-.13, -.37, 1.10); (cs, ds) = (cima, (.05, .28, .96)) if s == '_2' else ((-.20, -.34, 1.26), (.42, -.50, .75)); dc = (.05, -.98, -.12) if s == '_2' else (.30, -.95, .02)
        cl['girar' + s] = tronco('girar', [(0, a, d), (.18, lo, (.55, -.84, .05)), (.52, lo, (.55, -.84, .0)), (.80, a, d)], dist); cl['saltar' + s] = tronco('saltar', [(0, a, d), (.25, cs, ds), (.42, cs, ds), (.58, ch, dc), (.70, ch, dc), (.90, a, d)], dist if s == '_2' else .15)
        cl['dano' + s] = tronco('dano', [(0, a, d), (.36, a, d)], dist)
    # besta: coronha no ombro, a esquerda apoia na frente
    def besta(c, alto, q=1.): X = A.fk(c)['peito']; o = X + np.einsum('nij,j->ni', c.D['peito'], np.array(alto) - A.cab['peito']); return o
    for n in ('parado', 'andar', 'correr'): c = copia(LV[n]); empunha(A, c, '.L', besta(c, (.06, -.44, 1.13)), gira(c, (.0, -.06, 1.)), (.6, .6, -1)); empunha(A, c, '.R', besta(c, (-.03, -.22, 1.08)), gira(c, (.15, -.40, .9)), (-.7, .8, -.6)); cl[n + '_b'] = c
def suave(t, a, b): return sst(a, b, t)
def clipes():
    c, O, tec = Pessoa.base(); K = caps(1.12); A = Ator(O, {'cabeca': 8}, tec, K); up = (-.30, -.72, -.62)
    P = A.ciclo('02_07', 2105, 2250, 80, 140, vel=.45, espelho=True); t = np.arange(P.n) / (P.n - 1) * T2; A.soma(P, 'peito', 2.6 * np.sin(2 * t)); A.soma(P, 'coluna', 2.5 * np.sin(t), 'Z'); A.soma(P, 'cabeca', 6 * np.sin(t + .7), 'Z'); P.raiz[:, 0] += .022 * np.sin(t); P.raiz[:, 2] -= .010 * (1 - np.cos(2 * t)); segura(A, P, (-.28, -.80, -.30), q=.7)
    W = A.ciclo('02_01', 20, 320, 110, 150, vel=1.1); R = Ator(O, {'cabeca': 5, 'coluna': 4, 'peito': 3}, tec, K).ciclo('09_01', 8, 146, 70, 96, vel=1.05); 
    for l in ('.L', '.R'): v = np.einsum('nij,j->ni', R.D['coxa' + l], A.dir['coxa' + l]); A.soma(R, 'coxa' + l, -.26 * np.degrees(np.arctan2(-v[:, 1], -v[:, 2])))   # passada mais larga: 5 m/s sem o pé patinar
    A.chao(R); segura(A, W, (-.30, -.62, -.70), q=.85); segura(A, R, (-.45, -.45, -.62), q=.8); cl = dict(parado=P, andar=W, correr=R)
    LV = {n: copia(x) for n, x in cl.items()}   # corpo limpo, braços do ator: base de cada jeito de segurar
    b1, b2 = np.sin(t), np.sin(2 * t); empunha(A, P, '.R', np.column_stack((-.27 + .006 * b1, np.full(P.n, -.34), 1.03 + .010 * b2)), np.column_stack((.10 + .03 * b1, np.full(P.n, -.74), .62 + .03 * b2)), (-.45, 1, -.35)); empunha(A, P, '.L', np.column_stack((.25 + .006 * b1, np.full(P.n, -.32), 1.04 + .010 * b2)), (-.42, -.62, .62), (.45, 1, -.35))
    for x in (W, R): [punho(A, x, l, d, q=.8) for l, d in (('.R', (-.10, -.88, -.10)), ('.L', (-.15, -.85, .15)))]
    cl['parado'] = P
    g = lambda nome, r, **k: A.golpe(nome, r, P, **k)
    cl['golpe1'] = g('02_07', [(1786, 0), (1835, .14), (1865, .24), (1895, .36), (1945, .66)], bate=1865, espelho=True, ent=.08, sai=.22); cl['golpe2'] = g('02_08', [(1045, 0), (1100, .18), (1145, .30), (1170, .44), (1205, .78)], bate=1145, ent=.08, sai=.24)
    y1 = np.arange(cl['golpe1'].n) / 30; er = suave(y1, .06, .20) * (1 - suave(y1, .42, .62)); [A.soma(cl['golpe1'], b, -12 * er) for b in ('coluna', 'peito')]
    cl['girar'] = g('124_07', [(300, 0), (322, .20), (341, .30), (380, .48), (440, .80)], bate=339, ent=.08, sai=.24); cl['conjurar'] = g('02_09', [(200, 0), (232, .13), (268, .24), (300, .40), (340, .66)], bate=268, ent=.08, sai=.22)
    cl['invocar'] = g('120_03', [(587, 0), (640, .18), (684, .36), (733, .52), (782, .66), (930, 1.05)], bate=782, ent=.10, sai=.28); cl['dano'] = tranco(A, P, .36, .8); cl['morrer'] = g('90_18', [(64, 0), (100, .26), (140, .55), (240, 1.2)], sai=0, bate=70, preso=False)
    e = g('02_05', [(130, 0), (152, .12), (180, .22), (205, .34), (240, .56)], bate=180, ent=.06, sai=.18); y = np.arange(e.n) / 30; av = suave(y, .10, .22) * (1 - suave(y, .32, .54)); e.raiz[:, 1] -= .16 * av; e.raiz[:, 2] -= .05 * av; ik(A, e, '.L', A.fk(e)['pe.L'] + np.array((0, -.12, 0)) * av[:, None], (0, -1, 0), 'coxa', av, False); mira(A, e, .14, .34, (-.02, -.99, .02), e=.06); A.chao(e); cl['estocada'] = e
    s = g('02_04', [(80, 0), (100, .14), (125, .32), (150, .52), (190, .70), (240, .90)], bate=125, ent=.08, sai=.16, preso=True); segura(A, s, (-.35, -.6, .35), q=.8); cl['saltar'] = s
    cl |= lida(A, P)
    # arco: corpo de lado, braço esquerdo firme à frente, a direita puxa a corda até o queixo e solta
    d, y = pose(A, P, .66); A.soma(d, 'coluna', -34 * suave(y, 0, .10) * (1 - suave(y, .48, .66)), 'Z'); A.soma(d, 'peito', -26 * suave(y, 0, .10) * (1 - suave(y, .48, .66)), 'Z'); [A.soma(d, o, 56 * suave(y, 0, .10) * (1 - suave(y, .48, .66)), 'Z') for o in ('cabeca',)]
    q = suave(y, .0, .10) * (1 - suave(y, .50, .66)); X = A.fk(d); om = X['braco.L']; alvo = om + np.array((-.02, -.60, .02)); ik(A, d, '.L', alvo, (.3, 0, -1), q=q); pu = suave(y, .08, .26); so = suave(y, .30, .36); cab = A.fk(d)['cabeca']; frente = alvo + (0, .16, 0); queixo = cab + np.array((-.105, -.075, .015)); mao = frente * (1 - pu)[:, None] + queixo * pu[:, None]; mao = mao + np.array((-.10, .14, .04)) * so[:, None]; empunha(A, d, '.R', mao, (-.15, -.1, 1), (-.8, 1, -.10), q=q, giro=88.); punho(A, d, '.L', (0, -.15, 1), q=q); cl['disparar'] = d
    m, y = pose(A, P, .66); m.laco = True; b = np.sin(y / .66 * T2); z = c.J['upperleg01.L'][0][2]   # montado: sela no quadril, joelhos abertos, rédea nas mãos
    for o in m.D: m.D[o] = np.repeat(np.eye(3)[None], m.n, 0)
    m.raiz[:] = 0; m.raiz[:, 2] = -.10 + .022 * b; A.soma(m, 'coluna', 6 + 3 * b); A.soma(m, 'peito', 4 - 3 * b); A.soma(m, 'cabeca', -8 + 2 * b)
    for l, s_ in (('.L', 1), ('.R', -1)): ik(A, m, l, A.cab['pe' + l] * (0, 0, 0) + (s_ * .36, -.10, .42), (s_ * .55, -1, .1), 'coxa'); m.D['pe' + l] = _rot('X', np.full(m.n, 8.)); m.D['ponta' + l] = m.D['pe' + l].copy(); X = A.fk(m); ik(A, m, l, np.column_stack((np.full(m.n, s_ * .10), np.full(m.n, -.42), 1.10 + .012 * b)), (s_ * .8, .5, -1), 'braco')
    [punho(A, m, l, (-.2 * s_, -.55, .8)) for l, s_ in (('.L', 1), ('.R', -1))]; cl['montado'] = m
    from scipy.interpolate import PchipInterpolator as I_
    c = cl['girar']; y = np.arange(c.n) / 30; v = I_((0, .18, .52, .80), ((-.24, -.36, 1.02, -.10, -.80, .55), (-.36, -.44, 1.22, -.55, -.82, .10), (-.34, -.46, 1.20, -.45, -.88, .10), (-.24, -.36, 1.02, -.10, -.80, .55)))(np.clip(y, 0, .8)); R_ = c.D['peito']; empunha(A, c, '.R', A.fk(c)['peito'] + np.einsum('nij,nj->ni', R_, v[:, :3] - A.cab['peito']), np.einsum('nij,nj->ni', R_, v[:, 3:]), (-.6, .5, -1), desvio=42.)   # braço da arma estendido, preso ao tronco, durante a volta
    for n in ('golpe1', 'golpe2', 'girar', 'conjurar', 'invocar', 'dano', 'morrer', 'saltar', 'estocada'): [punho(A, cl[n], l, desvio=40., giro=88.) for l in ('.R', '.L')]
    estilos(A, P, LV, cl); return A, cl
def fazer(raiz):
    limpar(); A, cl = clipes()
    if os.environ.get('RAPIDO'): k = Pessoa.base()[1]; arm = esqueleto('Esqueleto', k); [A.grava(arm, n, c) for n, c in cl.items()]; exportar(os.environ['RAPIDO'], [arm]); print('PRONTO rascunho'); return
    k = Kit(); gs = rosto(k); d = esculpe('gente_rosto', gs, 512, sombra=14, foco=(k.H, .16, 1.6)); o = leve(d, gs, os.environ.get('TMPDIR', '/tmp') + '/sobra'); o.name = 'rosto'; o.data.name = 'rosto'; arm = esqueleto('Esqueleto', k.O); vestir_(o, arm)
    finaliza(A, arm, cl, {n: dict(andar=1.4, correr=4.4, montado=3.).get(n.split('_')[0], 0.) for n in cl}); exportar(f'{raiz}/modelos/gente.glb', [arm, o]); print('PRONTO esqueleto', {n: round((c.n - 1) / 30, 2) for n, c in cl.items()}, flush=True)
if __name__ == '__main__': fazer(sys.argv[1]); os._exit(0)
