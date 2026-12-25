"""Criaturas de qualquer número de patas: anatomia por medidas (músculo por cima de osso), pelagem/couro/placa esculpidos,
andar por cinemática inversa com o casco preso no chão. Olham para -Y, metros."""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from motor import *; from motor import _uniao; from captura import Ator, Clipe, arco, _rot; from monstros import _base2, curva, col, finaliza; import bpy
V3 = lambda *a: np.array(a, float); LADOS = ((1, '.L'), (-1, '.R'))
_casca = casca
def aperta(d, bb, h=.05):   # encolhe a caixa ao que existe de verdade (a malha sai muito mais rápido)
    lo, hi = np.array(bb, float); ax = [np.arange(lo[i], hi[i] + h, h) for i in range(3)]; P = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3); m = np.concatenate([d(P[i:i + 20000]) for i in range(0, len(P), 20000)]) < h * .9
    return (P[m].min(0) - h * .6, P[m].max(0) + h * .6) if m.any() else bb
def casca(g, f, r, bb, **k):
    bb = aperta(lambda P: np.maximum(np.abs(f(P)) - .02, r(P)), bb); return _casca(g, f, r, bb, **k)
class Andador(Ator):
    """membros = {nome: (osso de cima, osso de baixo, osso da ponta ou None)}; dedo[nome] = ponto que encosta no chão."""
    def __init__(s, O, membros, dedo):
        s.O = O; s.dir = {b: np.subtract(o[2], o[1]) for b, o in O.items()}; s.cab = {b: np.array(o[1], float) for b, o in O.items()}; s.postura = {}; s.tec = (); s.corpo = {}; s.M = membros; s.dedo = {k: np.array(v, float) for k, v in dedo.items()}; s.ordem = []
        def poe(b):
            if b in s.ordem: return
            if O[b][0]: poe(O[b][0])
            s.ordem.append(b)
        [poe(b) for b in O]; s.de = {}
        for m, (a, b, c) in membros.items(): s.de[a] = (m, 0); s.de[b] = (m, 1); c and s.de.__setitem__(c, (m, 2))
    def faz(s, n, corpo, pisa={}, gira={}, laco=False, livre={}):
        """corpo[osso] graus XYZ (n,3); corpo['raiz'] metros; pisa[membro] (n,3) deslocamento da pata; gira[membro] graus da pata em X; livre[osso] rotação somada depois."""
        D, P = {}, {}; z3 = np.zeros((n, 3)); R0 = np.broadcast_to(np.eye(3), (n, 3, 3)); rz = np.asarray(corpo.get('raiz', z3), float); eul = lambda e: _rot('Z', e[:, 2]) @ _rot('Y', e[:, 1]) @ _rot('X', e[:, 0])
        for b in s.ordem:
            p = s.O[b][0]
            if p is None: D[b] = R0.copy(); P[b] = np.broadcast_to(s.cab[b], (n, 3)); continue
            P[b] = (s.cab[b] + rz) if b == 'quadril' else P[p] + np.einsum('nij,j->ni', D[p], s.cab[b] - s.cab[p])
            if b in s.de:
                m, k = s.de[b]; a, f, c = s.M[m]
                if k == 0:
                    v1, v2 = s.dir[a], s.dir[f]; L1, L2 = np.linalg.norm(v1), np.linalg.norm(v2); fim = s.cab[a] + v1 + v2; Rg = _rot('X', np.broadcast_to(np.asarray(gira.get(m, 0.), float), (n,))); w = s.dedo[m] - fim; al = s.dedo[m] + pisa.get(m, z3) - np.einsum('nij,j->ni', Rg, w)
                    d = al - P[a]; q = np.linalg.norm(d, axis=1); q_ = np.clip(q, abs(L1 - L2) * 1.06, (L1 + L2) * .995); u = d / q[:, None]; no = np.cross(v1, v2); no = no / np.linalg.norm(no); nn = np.einsum('nij,j->ni', D[p] * .5 + R0 * .5, no); nn = nn - (nn * u).sum(1)[:, None] * u; nn /= np.linalg.norm(nn, axis=1)[:, None]
                    an = np.arccos(np.clip((L1 ** 2 + q_ ** 2 - L2 ** 2) / (2 * L1 * q_), -1, 1)); la = np.cross(u, nn); w1 = u * np.cos(an)[:, None] + la * np.sin(an)[:, None]
                    if (np.cross(w1[0], u[0] * q_[0] - w1[0] * L1) @ nn[0]) < 0: w1 = u * np.cos(an)[:, None] - la * np.sin(an)[:, None]
                    w2 = u * q_[:, None] - w1 * L1; D[a] = _base2(w1, nn) @ _base2(v1, no).T; D[f] = _base2(w2, nn) @ _base2(v2, no).T
                elif k == 2: D[b] = _rot('X', np.broadcast_to(np.asarray(gira.get(m, 0.), float), (n,)))
            else:
                D[b] = D[p].copy()
                if b in corpo: D[b] = eul(np.asarray(corpo[b], float)) @ D[b]
                if b in livre: D[b] = D[b] @ eul(np.asarray(livre[b], float))
        c = Clipe(D, rz.copy()); c.laco = laco; return c
    def passo(s, T, comp, alto, fases, contato, corpo, curl=55., incl=22., livre=None):
        n = int(round(T * 30)) + 1; t = np.arange(n) / (n - 1); pi_, gi = {}, {}
        for m, f in fases.items():
            u = (t + f) % 1; ch = u < contato; w = np.clip((u - contato) / (1 - contato), 0, 1); w2 = w * w * (3 - 2 * w); y = np.where(ch, -comp / 2 + comp * u / contato, comp / 2 - comp * w2); z = np.where(ch, 0, alto * np.sin(math.pi * w) ** .9); pi_[m] = np.column_stack((0 * y, y, z)); gi[m] = np.where(ch, -incl * .6 + 1.5 * incl * u / contato, incl * .9 + curl * np.sin(math.pi * np.clip(w * 1.25, 0, 1)) - 1.5 * incl * w2)
        return s.faz(n, corpo(t * T2), pi_, gi, True, livre(t * T2) if livre else {})
class Fera:
    def __init__(s, nome): s.nome = nome; s.O = {'raiz': (None, (0, 0, 0), (0, 0, .2))}; s.gs = {}; s.r = np.random.default_rng(sum(map(ord, nome))); s.M = {}; s.dedo = {}
    def osso(s, n, pai, a, b): s.O[n] = (pai, tuple(map(float, a)), tuple(map(float, b)))
    def g(s, ch, mat=None, cor=None, k=.004, res=.009, alvo=0, **a):
        if ch not in s.gs: s.gs[ch] = G(mat, cor, k, res, 1., **a); s.gs[ch].alvo = 0
        if ch == 'nariz' and not hasattr(s.gs[ch], 'presa'):   # nariz e pálpebra sempre encostam no focinho
            g_ = s.gs[ch]; g_.presa = True; el = g_.elip; g_.elip = lambda c, r, **k: el(s.gruda(c, np.min(r)), r, **k)
        s.gs[ch].alvo += alvo; return s.gs[ch]
    def gruda(s, c, r, fundo=.35):
        c = V3(*c); fs = [s.pele(x) for x in ('corpo', 'pescoco') if x in s.gs and s.gs[x].p]; f = lambda P: np.min([h(P) for h in fs], 0)
        for _ in range(4):
            d = f(c[None])[0] + r * fundo
            if d <= 0: break
            e = .004; n = np.array([f((c + v)[None])[0] - f((c - v)[None])[0] for v in np.eye(3) * e]) / (2 * e); c = c - n / max(.3, np.linalg.norm(n)) * d
        return c
    def fio(s, g, pts, r0, r1, osso, cor=None, am=None): pts = [V3(*p) for p in pts]; n = len(pts) - 1; [g.cap(a, b, r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n, osso=osso if not isinstance(osso, (list, tuple)) else osso[min(i, len(osso) - 1)], cor=cor, amassa=am) for i, (a, b) in enumerate(zip(pts, pts[1:]))]; return g
    def folha(s, g, a, b, larg, n, osso, esp=.006, cor=None, concha=.3):   # orelha, folha, escama: chapa oval que nasce em a e termina em b
        a, b, n = V3(*a), V3(*b), V3(*n); e = b - a; L = np.linalg.norm(e); e /= L; n = n - e * (n @ e); n /= np.linalg.norm(n); l = np.cross(e, n)
        def d(P): q = P - a; t = np.clip(q @ e / L, 0, 1); u = q @ l; w = q @ n - concha * u * u / larg + concha * .3 * larg; return np.maximum(np.maximum(np.abs(w) - esp, np.abs(u) - larg * np.sin(np.clip(t * .92 + .08, 0, 1) ** .75 * math.pi) ** .8), np.maximum(-(q @ e), q @ e - L)) * .8
        m = max(larg, L * .3); g._add(d, (np.minimum(a, b) - m, np.maximum(a, b) + m), cor, osso, False); return g
    def ponto(s, H, B, x, y, z): return tuple(H + B @ V3(x, y, z))
    def peso(s, *nomes, g='corpo'):   # pesos do corpo, para o que veste por cima
        G_ = s.gs[g]; ps = [p for p in G_.p if not nomes or p[3] in nomes or not isinstance(p[3], str)]
        def f(P): D = np.array([p[0](P) for p in ps]); w = np.exp(-(D - D.min(0)) / .035); w /= w.sum(0); r = {}; [r.__setitem__(p[3], r.get(p[3], 0) + w[i]) for i, p in enumerate(ps)]; return r
        return f
    def pele(s, g='corpo'):
        G_ = s.gs[g]; i = list(range(len(G_.p))); return lambda P: aval(G_, P, i, range(len(G_.menos)))[0]
    # ------------------------------------------------------------ quadrúpede por medidas
    def quad(s, hs, hq, L, peito, ventre, garupa, pesc, cab, fr, tr, cauda, pe='pata', lx=(.14, .13), mat='cabelo', cor='#555', k=.045, res=.0125, tufo=0., desce=.0, casco='#1c1815', alvo=1900, cernelha=0., joelho=.0, abre=0., kb=.42):
        """hs/hq altura do ombro/quadril; L distância entre eles; peito/ventre/garupa = (rx, rz); pesc = (comprimento, ângulo°, r0, r1); fr/tr = raios (cima, baixo, canela); cauda = [(y, z, r), ...] relativo ao fim da garupa."""
        s.hs, s.hq, s.L = hs, hq, L; yf, yt = -L / 2, L / 2; g = s.g('corpo', mat, cor, k, res, alvo, dir=(0, 1, -.35), sujo=.45); g.kf = lambda P: k * (.16 + (kb - .16) * sst(.0, .30 * hs, np.linalg.norm(P - s.H - (0, -.10 * hs, 0), axis=1) - .20 * hs)); g.tinge = 1.; tufo and setattr(g, 'tufo', (tufo, None)); zs, zq = hs + .02, hq + .02
        s.osso('quadril', 'raiz', (0, yt * .9, zq), (0, yt * .1, (zs + zq) / 2)); s.osso('coluna', 'quadril', (0, yt * .1, (zs + zq) / 2 - desce * .5), (0, yf * .45, zs)); s.osso('peito', 'coluna', (0, yf * .45, zs), (0, yf * 1.05, zs))
        a = math.radians(pesc[1]); p0 = V3(0, yf * 1.10, zs - peito[1] * .25); p1 = p0 + V3(0, -C(a), S(a)) * pesc[0]; pm = (p0 + p1) / 2 + V3(0, S(a), C(a)) * pesc[0] * -.05; s.osso('pescoco', 'peito', p0, pm); s.osso('pescoco2', 'pescoco', pm, p1); s.H = p1
        # tronco
        g.elip((0, yf * .62, zs - peito[1] * .72), (peito[0], L * .34, peito[1]), osso='peito'); g.elip((0, yt * .10, (zs + zq) / 2 - ventre[1] * .80 - desce), (ventre[0], L * .40, ventre[1]), osso='coluna'); g.elip((0, yt * .86, zq - garupa[1] * .70), (garupa[0], L * .27, garupa[1]), osso='quadril')
        g.cap((0, yt * .95, zq - .05), (0, yt * .1, (zs + zq) / 2 - .05 - desce), garupa[0] * .42, osso='quadril'); g.cap((0, yt * .1, (zs + zq) / 2 - .05 - desce), (0, yf * .8, zs - .05), garupa[0] * .40, osso='coluna')
        cernelha and g.elip((0, yf * .72, zs + cernelha * .25), (peito[0] * .62, L * .26, cernelha), osso='peito')
        g.cap(p0 + (0, .03, 0), pm, pesc[2], (pesc[2] + pesc[3]) / 2, osso='pescoco', amassa=(.82, 1, 1)); g.cap(pm, p1, (pesc[2] + pesc[3]) / 2, pesc[3], osso='pescoco2', amassa=(.86, 1, 1)); g.cap(p0 + (0, .02, -peito[1] * .55), pm + (0, 0, -pesc[3] * .4), pesc[2] * .72, pesc[3] * .6, osso='pescoco')
        # patas
        for x, l in LADOS:
            X = x * lx[0]; om = V3(X * .85, yf * .98, hs * .80); co = V3(X * 1.05, yf * .98 + hs * .13, hs * .56); pu = V3(X * (1 + abre), yf * .98 + hs * .035, hs * .27); ch = V3(X * (1 + abre), yf * .98 + hs * .01, .0)
            s.osso('braco' + l, 'peito', om, co); s.osso('antebraco' + l, 'braco' + l, co, pu); s.osso('mao' + l, 'antebraco' + l, pu, ch); s.M['f' + l] = ('braco' + l, 'antebraco' + l, 'mao' + l); s.dedo['f' + l] = ch
            g.elip((X * .80, yf * .80, hs * .84), (lx[0] * .50, L * .13, hs * .21), osso='peito', R=rot(-18)); g.cap(om, co, fr[0], fr[0] * .86, osso='braco' + l); g.cap(co, pu + (co - pu) * .45, fr[0] * .88, fr[1], osso='antebraco' + l); g.cap(pu + (co - pu) * .45, pu, fr[1], fr[2] * 1.10, osso='antebraco' + l); g.elip(pu, (fr[2] * 1.18,) * 3, osso='mao' + l); g.cap(pu, ch + (0, 0, hs * .06), fr[2], fr[2] * .92, osso='mao' + l)
            X = x * lx[1]; qd = V3(X * .75, yt * .92, hq * .82); jo = V3(X * 1.15, yt * .92 - hq * (.13 + joelho), hq * .53); ja = V3(X, yt * .92 + hq * .15, hq * .28); ct = V3(X, yt * .92 + hq * .07, 0)
            s.osso('coxa' + l, 'quadril', qd, jo); s.osso('canela' + l, 'coxa' + l, jo, ja); s.osso('pe' + l, 'canela' + l, ja, ct); s.M['t' + l] = ('coxa' + l, 'canela' + l, 'pe' + l); s.dedo['t' + l] = ct
            g.cap(qd + (0, .02, .02), jo, tr[0], tr[0] * .62, osso='coxa' + l, amassa=(.80, 1.12, 1)); g.cap(qd + (0, hq * .10, -.02), ja + (jo - ja) * .55, tr[0] * .72, tr[1] * .95, osso='coxa' + l, amassa=(.75, 1, 1)); g.cap(jo, ja + (jo - ja) * .35, tr[1] * 1.12, tr[1] * .78, osso='canela' + l); g.cap(ja + (jo - ja) * .35, ja, tr[1] * .78, tr[2], osso='canela' + l); g.elip(ja + (0, .012, .005), (tr[2] * 1.05, tr[2] * 1.3, tr[2] * 1.25), osso='pe' + l); g.cap(ja, ct + (0, 0, hq * .06), tr[2], tr[2] * .90, osso='pe' + l)
            for b, p, r in (('mao', ch, fr[2]), ('pe', ct, tr[2])):
                if pe == 'pata':
                    u = g.elip(p + (0, -r * .5, r * .85), (r * 1.35, r * 1.9, r * .85), osso=b + l); gr = s.g('garra', 'osso', casco, 0, .0055, 60, dir=(0, 1, 0))
                    for i in range(4): xx = p[0] + (i - 1.5) * r * .72; yy = p[1] - r * (2.0 - .35 * abs(i - 1.5)); g.cap((xx, p[1] - r * .9, r * .75), (xx, yy, r * .5), r * .46, r * .40, osso=b + l); s.fio(gr, [(xx, yy - r * .2, r * .60), (xx, yy - r * .75, r * .45), (xx, yy - r * 1.05, r * .08)], r * .20, .002, b + l)
                elif pe in ('casco', 'fenda'):
                    c = s.g('garra', 'osso', casco, 0, .0065, 90, dir=(0, 0, 1)); g.cap(p + (0, .01, hq * .10), p + (0, -r * .5, r * 1.5), r * .95, r * 1.12, osso=b + l)
                    for e in ((-.42, .42) if pe == 'fenda' else (0,)):
                        w = r * (.62 if pe == 'fenda' else 1.22); c._add(lambda P, p=p, e=e, w=w, r=r: (lambda q: np.maximum(np.hypot(q[:, 0] / w, (q[:, 1] + r * .35 + .5 * q[:, 2]) / (r * 1.5)) - 1 + .28 * np.clip(q[:, 2] / (r * 1.9), 0, 1), 0 * q[:, 0] - 9) * w * .7)(P - p - V3(e * r * 1.3, 0, 0)) if False else np.maximum((lambda q: (np.hypot(q[:, 0] / w, (q[:, 1] + r * .55 - .45 * q[:, 2] + .0) / (r * 1.45)) - 1 + .25 * q[:, 2] / (r * 1.8)) * w * .75)(P - p - V3(e * r * 1.3, 0, 0)), np.maximum(-P[:, 2] + .002, P[:, 2] - r * 1.8)), (p + (-r * 2.2, -r * 3.2, 0), p + (r * 2.2, r * 2.4, r * 1.8)), None, b + l, False)
        # cauda
        c0 = V3(0, yt * 1.12 + garupa[0] * .55, zq - garupa[1] * .18); pts = [V3(0, yt * .92, zq - garupa[1] * .30)] + [c0 + (0, y, z) for y, z, _ in cauda]; rs = [cauda[0][2] * 1.25] + [q[2] for q in cauda] if cauda else []; s.caudas = []
        for i in range(len(pts) - 1): n = f'cauda{i}'; s.osso(n, s.caudas[-1] if i else 'quadril', pts[i], pts[i + 1]); s.caudas.append(n); g.cap(pts[i], pts[i + 1], rs[i], rs[i + 1], osso=n)
        s.rabo = pts; return g
    def cabeca(s, incl, e=1.):   # referencial da cabeça: x lado, y focinho, z cima
        a = math.radians(incl); f = V3(0, -C(a), -S(a)); u = V3(0, -S(a), C(a)); s.B = np.column_stack(((1, 0, 0), f, u)) * e; s.e = e; H = s.H; s.q = lambda x, y, z: H + s.B @ V3(x, y, z); s.osso('cabeca', 'pescoco2' if 'pescoco2' in s.O else 'pescoco', H, s.q(0, .12, 0)); return s.q
    def queixo(s, y0, z0, y1, z1): s.osso('mandibula', 'cabeca', s.q(0, y0, z0), s.q(0, y1, z1))
    def olho(s, x, y, z, r, cor='#ffb03a', orb=True, pál='#17120e'):
        lz = s.g('luz', 'luz', cor, 0, .0042, 36); c = s.gs['corpo']
        P_ = V3(*s.q(x, y, z)); P1 = s.gruda(P_, r * s.e, .40); dl = (P1 - P_) * (1, 1, 1)
        for sd in (1, -1):
            if orb: s.g('nariz', 'couro', pál, .004, .006, 40, sujo=.1).elip(s.q(sd * x, y, z), np.array((r * 1.25, r * 1.7, r * 1.35)) * s.e, osso='cabeca')
            lz.elip(V3(*s.q(sd * (x + r * .55), y + r * .35, z + r * .05)) + dl * (sd, 1, 1), np.array((r * .85, r * .95, r * .80)) * s.e, osso='cabeca')
    def dentes(s, pts, L, r, osso, cor='#d2c6a4', dz=(0, 0, -1)):
        o = s.g('dente', 'osso', cor, 0, .0048, 0, dir=(0, 0, 1), sujo=.3)
        for i, p in enumerate(pts):
            l = L[i % len(L)] if hasattr(L, '__len__') else L
            for sd in (1, -1): a = s.q(p[0] * sd, p[1], p[2]); o.cap(a - s.B @ V3(*dz) * l * .25, a + s.B @ (V3(*dz) * l), r * s.e, .0012, osso=osso); o.alvo += 16
        return o
    def sela(s, y=.02, larg=.17, cor='#7a2a22', cor2='#b98d3c', couro='#5a3a24', alto=0., rolo=True):
        """Manta bordada, sela de couro com arção, barrigueira, peitoral, estribos e alforje."""
        f = s.pele(); W = s.peso('coluna', 'quadril', 'peito'); bb = ((-.75, y - .62, .15), (.75, y + .62, 2.2)); tz = max(s.O[v][1][2] for v in ('quadril', 'peito') if v in s.O)
        X = np.array([[0, y, z] for z in np.linspace(tz + .5, tz - .4, 400)]); d = f(X); zt = X[np.argmax(d < 0)][2]; s.assento = zt
        m = s.g('manta', 'pano', cor, 0, .010, 330, dir=(0, 0, 1), sujo=.4); m.tinge = .0; casca(m, lambda P: f(P) - .022 - alto - .006 * fluxo(P, (0, 0, 1), .06, .5, 3), lambda P: np.maximum(np.abs(P[:, 1] - y - .03) - .30 - .04 * np.sin(P[:, 2] * 6), zt - .44 - P[:, 2]), bb, t=.007, borda=.018, alto=.006, osso=W, cheia=True); c1, c2 = np.array(hexa(cor)), np.array(hexa(cor2)); m.pinta = lambda P: c1 + (sst(.262, .268, np.abs(P[:, 1] - y - .03) + .0) * sst(.292, .286, np.abs(P[:, 1] - y - .03)))[:, None] * (c2 - c1) + (sst(.004, .0, np.abs(np.abs((P[:, 2] / .11) % 1 - .5) * .11 - np.abs(((P[:, 1] - y) / .11) % 1 - .5) * .11)) * .35)[:, None] * (c2 - c1)
        c = s.g('couro', 'couro', couro, .012, .0085, 520, sujo=.4, gasto=.8); casca(c, lambda P: f(P) - .046 - alto, lambda P: np.maximum(np.hypot((P[:, 1] - y) / 1.15, (P[:, 2] - zt - .02) * .62) - larg, -9.), bb, t=.012, borda=.010, alto=.004, osso='coluna', cheia=True)
        z = zt + .055 + alto; [c.elip((0, y + yy, z + zz), r, osso='coluna') for yy, zz, r in ((.02, .0, (.115, .17, .035)), (-.165, .045, (.085, .035, .065)), (.19, .055, (.135, .035, .075)))]; c.cap((0, y - .17, z + .08), (0, y - .20, z + .145), .022, .026, osso='coluna')
        casca(c, lambda P: f(P) - .012 - alto, lambda P: np.maximum(np.abs(P[:, 1] - y + .06) - .028, P[:, 2] - zt + .12), bb, t=.006, borda=0, osso=W, cheia=True)
        me = s.g('metal', 'ferro', '#8d7440', 0, .0065, 150); me.tinge = .4; al = s.g('couro')
        for sd in (1, -1):
            xx = max(.14, np.max(np.abs(np.array([[t, y - .06, zt - .30] for t in np.linspace(0, .9, 300)])[f(np.array([[t, y - .06, zt - .30] for t in np.linspace(0, .9, 300)])) < 0][:, 0]), initial=.14)) + .045; al.cap((sd * xx * .8, y - .05, zt - .06), (sd * xx, y - .06, zt - .34), .010, osso='coluna', amassa=(.5, 1.6, 1)); me.toro((sd * xx, y - .06, zt - .40), .050, .009, R=rot(90), osso='coluna', achata=(1., 1.15)); al.elip((sd * (xx + .01), y + .29, zt - .20), (.055, .10, .085), osso='quadril'); me.elip((sd * (xx + .062), y + .29, zt - .19), (.010, .018, .018), osso='quadril')
        if rolo: r = s.g('manta'); r._add(lambda P: np.maximum(np.hypot(P[:, 1] - y - .27, P[:, 2] - z - .03) - .062 + .006 * np.sin(np.arctan2(P[:, 2] - z, P[:, 1] - y - .27) * 2 + np.hypot(P[:, 1] - y - .27, P[:, 2] - z) * 190), np.abs(P[:, 0]) - .20), ((-.2, y + .2, z - .05), (.2, y + .34, z + .1)), '#8a7a5a', 'quadril', False); r.alvo += 120
        # peitoral e cabresto
        yf = -s.L / 2; casca(c, lambda P: f(P) - .010, lambda P: np.maximum(np.abs(P[:, 2] - s.hs * .80 - .25 * (P[:, 1] - yf)) - .022, np.maximum(P[:, 1] - y + .10, yf - .60 - P[:, 1])), ((-.6, yf - .5, .3), (.6, y, 2.)), t=.006, borda=0, osso=s.peso('peito', 'pescoco', 'coluna'), cheia=True); return zt
    def cabresto(s, y0, y1, cor='#5a3a24'):
        f = s.pele(); c = s.g('couro', 'couro', cor, .012, .0085, 160, sujo=.4); H = s.H; iB = np.linalg.inv(s.B); loc = lambda P: (P - H) @ iB.T; bb = (H - .5, H + .5)
        rec = lambda P: (lambda q: np.maximum(np.minimum(np.abs(q[:, 1] - y1) - .014 / s.e, np.minimum(np.abs(q[:, 1] - y0 + .25 * q[:, 2]) - .014 / s.e, np.maximum(np.abs(q[:, 2] - .015) - .012 / s.e, np.maximum(y0 - q[:, 1], q[:, 1] - y1)))), y0 - .06 - q[:, 1]))(loc(P)); casca(c, lambda P: f(P) - .005, rec, bb, t=.005, borda=0, osso='cabeca', cheia=True); m = s.g('metal', 'ferro', '#8d7440', 0, .0065, 40)
        for sd in (1, -1): x = [t for t in np.linspace(.3, 0, 200) if f(np.array([s.q(sd * t, y1, .015)]))[0] < 0]; p = s.q(sd * ((x[0] if x else .06) + .012), y1, .010); m.toro(p, .022, .006, R=rot(0, 90), osso='cabeca'); s.fio(c, [p, (p + s.H) / 2 + (sd * .06, .0, -.05), V3(sd * .10, -s.L * .30, s.hs + .10)], .008, .008, ['cabeca', 'pescoco'])
    # ------------------------------------------------------------ movimentos
    def ator(s): return Andador(s.O, s.M, s.dedo)
    def clipes_quad(s, golpe='mordida', peso=1., tcor=.55, tand=1.05, cor_=1., rab=1., rit=None, desc=0.):
        """peso>1 = bicho pesado (menos ondulação). golpe = mordida | chifre | pata | coice."""
        A = s.ator(); h = s.hs; sn = np.sin; k = 1 / peso; Z = lambda n: np.zeros((n, 3)); cd = s.caudas; nc = max(1, len(cd))
        def rabo(t, a, f=0., bx=0.): return {b: col(bx * (1 if i == 0 else .3), 0, a * rab * sn(t - .55 * i + f)) for i, b in enumerate(cd)}
        def junta(*ds):
            r = {}
            for d in ds:
                for b, v in d.items(): r[b] = r.get(b, 0) + np.asarray(v, float)
            return r
        man = lambda a: {'mandibula': col(a, 0, 0)} if 'mandibula' in s.O else {}; n = 74; t = np.arange(n) / (n - 1) * T2; ap = lambda n: {m: Z(n) for m in s.M}
        P = A.faz(n, junta({'raiz': col(.012 * h * sn(t), 0, .010 * h * sn(2 * t) - .01 * h), 'quadril': col(.6 * sn(2 * t), 0, 1.0 * sn(t)), 'coluna': col(-1.4 * sn(2 * t), 0, 0), 'peito': col(1.6 * sn(2 * t + .4), .8 * sn(t), -1.5 * sn(t)), 'pescoco': col(3 + 3.5 * sn(t + .5), 0, 5 * sn(t - .4)), 'pescoco2': col(-2 * sn(t + .1), 0, 3 * sn(t - .7)), 'cabeca': col(3 * sn(2 * t - .8), 4 * sn(t - .9), 6 * sn(t - .9))}, rabo(t, 11), man(3 + 3 * sn(2 * t))), ap(n), {}, True)
        W = A.passo(tand, .60 * h * cor_, .15 * h, {'f.L': 0., 'f.R': .5, 't.L': .75, 't.R': .25}, .62, lambda t: junta({'raiz': col(.022 * h * k * sn(t), 0, -.022 * h + .016 * h * sn(2 * t + 1)), 'quadril': col(1.6 * sn(2 * t), 2.6 * k * sn(t), 5 * k * sn(t)), 'coluna': col(0, 0, -4 * k * sn(t)), 'peito': col(2 * sn(2 * t + 1), -3.5 * k * sn(t + .5), -6 * k * sn(t)), 'pescoco': col(3 + 3 * sn(2 * t), 0, 3 * sn(t)), 'pescoco2': col(-2 * sn(2 * t - .6), 0, 0), 'cabeca': col(-2 + 3 * sn(2 * t - 1), 3 * sn(t), 4 * sn(t - .7))}, rabo(t, 9), man(4.)))
        R = A.passo(tcor, 1.18 * h * cor_, .24 * h, {'f.L': .02, 'f.R': .14, 't.L': .58, 't.R': .46}, .36, lambda t: junta({'raiz': col(0, .04 * h * sn(t), .03 * h + .070 * h * k * sn(t + 2.6)), 'quadril': col(-12 * k * sn(t + .5), 0, 0), 'coluna': col(13 * k * sn(t + .1), 0, 0), 'peito': col(9 * k * sn(t - .4), 0, 2 * sn(t)), 'pescoco': col(8 - 8 * k * sn(t - .7), 0, 0), 'pescoco2': col(2 - 4 * k * sn(t - .9), 0, 0), 'cabeca': col(-6 * k * sn(t - 1.0) - 6, 0, 0)}, rabo(t, 5, bx=-16), man(9.)))
        cl = dict(parado=P, andar=W, correr=R); D = dict(dict(golpe1=.70, golpe2=.97, invocar=1.23, dano=.40, morrer=1.10), **(rit or {})); H = h
        def acao(nome, corpo, pis={}, gi={}, mb=None, rb=None):
            T = D[nome]; n = int(round(T * 30)) + 1; cv = lambda ks: curva(n, *[(q * T, v) for q, v in ks]); z = (0, 0, 0); f0 = lambda ks: [(0, z), *ks] + ([(1, z)] if nome != 'morrer' else []); f1 = lambda ks: [(0, 0), *ks] + ([(1, 0)] if nome != 'morrer' else [])
            c = {b: cv(f0(ks)) * (H if b == 'raiz' else 1) for b, ks in corpo.items()}
            if mb and 'mandibula' in s.O: c['mandibula'] = col(cv(f1(mb)), 0, 0)
            if rb: c |= {b: cv(f0([(q, np.array(v) * (.8 ** i)) for q, v in rb])) for i, b in enumerate(cd)}
            r = A.faz(n, c, {m: cv(f0(ks)) * H for m, ks in pis.items()}, {m: cv(f1(ks)) for m, ks in gi.items()}, False)
            for b in r.D: r.D[b] = P.D[b][:1] * 0 + r.D[b]
            cl[nome] = r; return r
        rb = [(.3, (14, 0, 16)), (.55, (-22, 0, -14)), (.8, (6, 0, 6))]
        if golpe == 'mordida': acao('golpe1', {'raiz': [(.28, (0, .14, -.10)), (.46, (0, -.30, .04)), (.62, (0, -.26, -.03))], 'quadril': [(.28, (5, 0, -6)), (.46, (-4, 0, 6))], 'peito': [(.28, (8, 0, -8)), (.46, (-6, 6, 8)), (.62, (4, 0, 6))], 'pescoco': [(.28, (-20, 0, -6)), (.46, (22, 0, 4)), (.60, (16, 8, 14)), (.74, (12, -6, -10))], 'cabeca': [(.28, (-20, 0, 0)), (.44, (-6, 0, 0)), (.52, (16, 0, 0)), (.62, (8, 14, 12)), (.74, (4, -10, -10))]}, {'f.L': [(.30, (0, 0, 0)), (.40, (0, -.20, .12)), (.48, (0, -.34, 0)), (.72, (0, -.34, 0)), (.86, (0, -.1, .06))]}, {}, [(.28, 12), (.43, 40), (.52, 2), (.7, 4)], rb)
        elif golpe == 'chifre': acao('golpe1', {'raiz': [(.32, (0, .12, -.06)), (.50, (0, -.28, -.02)), (.66, (0, -.24, .05))], 'quadril': [(.32, (6, 0, 0)), (.52, (-5, 0, 0))], 'peito': [(.32, (10, 0, 0)), (.50, (6, 0, 0)), (.66, (-10, 0, 0))], 'pescoco': [(.32, (26, 0, 0)), (.48, (30, 0, 8)), (.64, (-26, 0, -10))], 'pescoco2': [(.32, (12, 0, 0)), (.64, (-12, 0, 0))], 'cabeca': [(.32, (30, 0, 0)), (.48, (26, 0, 0)), (.64, (-22, 14, 0))]}, {'f.R': [(.34, (0, 0, 0)), (.44, (0, -.18, .12)), (.52, (0, -.30, 0)), (.74, (0, -.30, 0)), (.88, (0, -.1, .05))]}, {}, [(.5, 10)], rb)
        else: acao('golpe1', {'raiz': [(.32, (.05, .10, .02)), (.52, (-.05, -.24, .02)), (.68, (-.05, -.2, -.05))], 'quadril': [(.32, (-9, 0, -8)), (.52, (4, 0, 9))], 'coluna': [(.32, (-9, 0, -10)), (.52, (5, 0, 10))], 'peito': [(.32, (-14, 12, -14)), (.54, (9, -12, 18)), (.7, (9, -8, 14))], 'pescoco': [(.32, (4, 0, 12)), (.54, (-2, 0, -10))], 'cabeca': [(.32, (-8, 0, 10)), (.54, (4, 0, -10))]}, {'f.R': [(.18, (-.08, .02, .30)), (.34, (-.36, .05, .95)), (.44, (-.18, -.58, .75)), (.54, (.36, -.56, .22)), (.72, (.34, -.2, .04)), (.86, (.1, 0, .10))]}, {'f.R': [(.34, -70), (.50, -25), (.70, 8)]}, [(.3, 30), (.6, 16)], rb)
        if golpe == 'coice': acao('golpe2', {'raiz': [(.24, (0, .08, -.08)), (.46, (0, .02, .22)), (.62, (0, -.10, .12)), (.80, (0, -.04, -.05))], 'quadril': [(.24, (4, 0, 0)), (.46, (-34, 0, 0)), (.62, (-14, 0, 0)), (.80, (3, 0, 0))], 'coluna': [(.46, (-8, 0, 0)), (.80, (6, 0, 0))], 'pescoco': [(.24, (12, 0, 0)), (.46, (6, 0, 0)), (.76, (10, 0, 0))], 'cabeca': [(.46, (18, 0, 0)), (.76, (0, 0, 0))]}, {'f.L': [(.30, (0, -.10, .45)), (.44, (0, -.42, 1.12)), (.54, (0, -.62, .75)), (.68, (0, -.36, .0)), (.84, (0, -.3, .0))], 'f.R': [(.30, (0, -.10, .45)), (.40, (0, -.30, 1.0)), (.50, (0, -.56, .92)), (.66, (0, -.40, .0)), (.84, (0, -.3, .0))]}, {m: [(.40, 70), (.52, -10), (.66, 0)] for m in ('f.L', 'f.R')}, [(.45, 24)], rb)
        else: acao('golpe2', {'raiz': [(.22, (0, .14, -.12)), (.44, (0, -.06, .26)), (.62, (0, -.40, .02)), (.78, (0, -.36, -.09))], 'quadril': [(.22, (6, 0, 0)), (.44, (-34, 0, 0)), (.64, (9, 0, 0)), (.80, (6, 0, 0))], 'coluna': [(.44, (-12, 0, 0)), (.66, (12, 0, 0))], 'peito': [(.44, (-12, 0, 0)), (.66, (12, 0, 0))], 'pescoco': [(.44, (14, 0, 0)), (.66, (10, 0, 0))], 'cabeca': [(.44, (12, 0, 0)), (.60, (-6, 0, 0)), (.70, (14, 0, 0))]}, {'f' + l: [(.18, (0, .02, 0)), (.32, (x * .06, -.12, .60)), (.46, (x * .14, -.16, 1.10)), (.54, (x * .06, -.62, .80)), (.63, (0, -.60, 0)), (.80, (0, -.60, 0)), (.90, (0, -.25, .10))] for x, l in LADOS}, {'f' + l: [(.44, 45), (.56, -20), (.64, 0)] for x, l in LADOS}, [(.4, 34), (.62, 26), (.70, 3)], rb)
        nI = int(round(D['invocar'] * 30)) + 1; acao('invocar', {'raiz': [(.22, (0, .08, -.10)), (.42, (0, -.08, .06)), (.80, (0, -.06, .05))], 'quadril': [(.22, (4, 0, 0)), (.42, (-9, 0, 0)), (.80, (-8, 0, 0))], 'peito': [(.22, (9, 0, 0)), (.42, (-11, 0, 0)), (.80, (-9, 0, 0))], 'pescoco': [(.22, (18, 0, 0)), (.44, (-20, 0, 0)), (.60, (-22, 0, 4)), (.80, (-18, 0, -4))], 'pescoco2': [(.44, (-8, 0, 0)), (.80, (-8, 0, 0))], 'cabeca': [(.22, (16, 0, 0)), (.44, (-22, 0, 0)), (.55, (-20, 6, 0)), (.66, (-24, -6, 0)), (.80, (-20, 0, 0))]}, {}, {}, [(.2, 0), (.44, 42), (.78, 38)], [(.42, (-26, 0, 0)), (.8, (-22, 0, 8))])
        acao('dano', {'raiz': [(.22, (.04, .12, -.04)), (.55, (0, .04, 0))], 'peito': [(.18, (-8, 7, 14)), (.5, (4, -2, -4))], 'pescoco': [(.22, (-12, 0, 20)), (.55, (5, 0, -7))], 'cabeca': [(.26, (-14, 16, 20)), (.6, (5, -4, -7))]}, {}, {}, [(.25, 26)], [(.3, (-20, 0, 20))])
        q = -s.hs * .60 / H; acao('morrer', {'raiz': [(.18, (.04, .06, .05)), (.45, (.16, .0, -.22)), (.68, (.26, 0, q + desc / H)), (.76, (.27, 0, q + .03 + desc / H)), (.86, (.27, 0, q + desc / H)), (1, (.27, 0, q + desc / H))], 'quadril': [(.18, (-8, -5, 0)), (.45, (-4, 34, 0)), (.70, (0, 82, 0)), (.86, (0, 86, 0)), (1, (0, 86, 0))], 'peito': [(.18, (-10, 0, 8)), (.70, (0, 4, 0)), (1, (0, 4, 0))], 'pescoco': [(.2, (-18, 0, 8)), (.6, (-4, 4, 0)), (.80, (0, 14, 0)), (1, (0, 14, 0))], 'cabeca': [(.2, (-20, 0, 10)), (.62, (6, 0, 0)), (.82, (0, 10, 0)), (1, (0, 10, 0))]},
            {'f.R': [(.4, (.16, -.10, .20)), (.70, (.70, -.22, .62)), (.86, (.74, -.24, .50)), (1, (.74, -.24, .50))], 't.R': [(.4, (.16, .06, .2)), (.70, (.72, .10, .62)), (.86, (.76, .10, .50)), (1, (.76, .10, .50))], 'f.L': [(.45, (.25, -.20, .02)), (.72, (.78, -.30, .10)), (1, (.78, -.30, .10))], 't.L': [(.45, (.25, .16, .02)), (.72, (.78, .24, .10)), (1, (.78, .24, .10))]}, {'f.R': [(.7, 30), (1, 20)], 't.R': [(.7, 30), (1, 20)]}, [(.2, 34), (.8, 18), (1, 16)], [(.3, (-14, 0, 0)), (.9, (0, 0, 0)), (1, (0, 0, 0))])
        return A, cl
    # ------------------------------------------------------------ sai
    def pronto(s, raiz, clipes=None, px=1024, tri=4200, vento={}, solto=False, escala=1.5):
        gs = [g for g in s.gs.values() if g.p]; T = sum(max(g.alvo, 40) for g in gs); [setattr(g, 'alvo', int(np.clip(g.alvo * min(1, tri / T) * float(os.environ.get('ALVO', 1)), 40, 4000))) for g in gs]
        d = esculpe(s.nome, gs, px, escala=escala, sombra=16, foco=(s.H, .30, 1.5) if hasattr(s, 'H') else None); o = leve(d, gs, f'{raiz}/texturas/c'); o.name = o.data.name = s.nome; q = np.array([v.co[:] for v in o.data.vertices])
        if solto: exportar(f'{raiz}/modelos/{s.nome}.glb', [o])
        else: from monta import vestir_; A, cl = clipes; arm = esqueleto('Esqueleto', s.O); vestir_(o, arm); finaliza(A, arm, cl, vento); exportar(f'{raiz}/modelos/{s.nome}.glb', [arm, o])
        print('PRONTO', s.nome, 'tri', len(o.data.polygons), 'tam', np.round(np.ptp(q, 0), 2)[[0, 2, 1]], 'ossos', len(s.O), 'sela', round(getattr(s, 'assento', 0), 2), flush=True)
