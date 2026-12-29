"""Bichos no estilo talhado: mesmo esqueleto, mesmos movimentos e mesmo tamanho de sempre; corpo em facetas grandes e um objeto que dá a identidade de cada um.
uso: bichos_talhados.py <raiz> <nome,nome|todos> [px]"""
import os, sys; AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import subprocess, time
from faceta import *; from talhe import tom; S_, C_ = math.sin, math.cos
def cores(c, k=.95, **a): return tom(c, k, a.pop('faces', .42), a.pop('q', .16), **a)
def por_z(cor, z0, z1): return lambda P, f, N: (sst(max(z0, z1), min(z0, z1), P[:, 2]), cor_(cor))   # tinge de baixo (z0 cheio) para cima (z1 nada)
def barriga(cor, lim=-.25): return lambda P, f, N: (sst(lim + .10, lim - .10, N[:, 2]), cor_(cor))
def rosetas(cor, esc, R=.36, miolo=None, dentro=None):   # manchas fechadas, em grade torta de três eixos
    def f(P, fio, N):
        q = P / esc; i = np.floor(q); best = np.full(len(P), 9.)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    c = i + (dx, dy, dz); h = np.sin(c @ np.array([[12.9, 39.3, 7.1], [78.2, 11.1, 45.3], [37.7, 83.1, 21.9]])) * 43758.5; h = h - np.floor(h); best = np.minimum(best, np.abs((q - c - .5 - (h - .5) * .5)).max(1) * .55 + np.linalg.norm(q - c - .5 - (h - .5) * .5, axis=1) * .5)
        w = sst(R + .02, R - .02, best) * ((1 - sst(miolo + .02, miolo - .02, best)) if miolo else 1); return w * (dentro(P) if dentro else 1), cor_(cor)
    return f
def malhas(cor, esc, lim=.1, sem=3): return lambda P, f, N: (sst(lim - .03, lim + .03, ruido(P / esc, sem) - .5 if ruido(P[:4], 1).min() >= 0 and ruido(P / esc, sem).mean() > .3 else ruido(P / esc, sem)), cor_(cor))
class Bicho(Oficina):
    def __init__(s, nome, base=None):
        import mestre; s.nome = nome; f, cl, s.vento = mestre.F_[nome](nome); s.cl = cl; s.pec = []; s.O = f.O; s.J = lambda b, i=1: V3(*s.O[b][i]); s.r = np.random.default_rng(4); s.n = 0; s.altura = None
        s.esp = [b for b in ('quadril', 'coluna', 'peito', 'pescoco', 'pescoco2') if b in s.O]
    def WE(s, P):   # peso pela espinha, no comprimento (y)
        y = -P[:, 1]; W = {}; at = np.ones(len(P)); esp = s.esp; L = abs(s.J('pescoco')[1] - s.J('quadril')[1]) * .16
        for a, b in zip(esp, esp[1:]): c = -s.J(b)[1]; t = sst(c - L * .5, c + L * .5, y); W[a] = at * (1 - t); at = at * t
        W[esp[-1]] = at; return W
    def WQ4(s, P):   # tronco: sem pescoço
        W = s.WE(P); x = sum(W.pop(b) for b in ('pescoco', 'pescoco2') if b in W); W['peito'] = W['peito'] + x; return W
    # ---------------------------------------------- tronco: aneis = [(y, topo, baixo, meia largura)]
    def tronco(s, R, tin, lados=10, crista=0.):
        s.R = np.array(sorted(R, key=lambda q: q[0]), float); R = s.R[::-1]; Q = [(0, y, (a + b) / 2) for y, a, b, w in R]; s.membro(Q, [(w, (a - b) / 2) for y, a, b, w in R], tin, s.WQ4, lados, Z, fase=T2 / lados / 2 if lados % 4 else T2 / lados / 2, irr=.015, pontas=(.04 * (R[0][1] - R[0][2]), .10 * (R[-1][1] - R[-1][2])))
    def sec(s, y): return tuple(np.interp(y, s.R[:, 0], s.R[:, i]) for i in (1, 2, 3))
    def gd(s, y0, lado=0., f=.012):   # superfície em volta do tronco: x = arco a partir do dorso, y = para a frente
        def g(x, y, h=0.): a_, b_, w = s.sec(y0 - y); rz = (a_ - b_) / 2; r = (w + rz) / 2; a = (lado + x) / r; return V3((w + f + h) * S_(a), y0 - y, (a_ + b_) / 2 + (rz + f + h) * C_(a))
        return g
    def cap(s, g, borda, tin, osso, vinco=(), alto=.012, esp=.014, friso=None, larg=.018, sobe=.009): return s.placa(borda, None, tin, osso, vinco, (0, 0), alto, esp, friso, larg, sobe, g=g)
    def cinta(s, y, tin, larg=.05, f=.012, esp=.014, fivela=None):   # cilha
        a_, b_, w = s.sec(y); c = (a_ + b_) / 2; rz = (a_ - b_) / 2; n = 12; V = [V3((w + f) * S_(a), y, c + (rz + f) * C_(a)) for a in np.arange(n + 1) * T2 / n]; s.membro(V, [(larg / 2, esp)] * (n + 1), tin, s.WQ4, 4, (0, 1, 0), fase=0, irr=0)
        if fivela is not None:
            for sd in (1, -1): p = V3(sd * (w + f + .006) * .96, y, c + rz * .25); s.argola(p, (sd, 0, .25), larg * .45, .022, larg * .22, fivela, s.WQ4, 4, (0, 1, 0))
    def pescoco(s, r0, r1, tin, k=1., sobe=.0, baixo=0., lados=8):   # r = (largura, altura)
        a, b, c = s.J('pescoco'), s.J('pescoco2'), s.J('pescoco2', 2); d = N0_(b - a); W = [{'peito': .8, 'pescoco': .2}, {'peito': .3, 'pescoco': .7}, {'pescoco': .5, 'pescoco2': .5}, 'pescoco2', {'pescoco2': .4, 'cabeca': .6}]; Q = [a - d * r0[1] * .55 + Z * baixo, lerp(a, b, .25) + Z * baixo * .6, b, lerp(b, c, .6), c + (c - b) * .15]; s.rn = lambda t: r0[1] + (r1[1] - r0[1]) * t; T_ = (0, .3, .55, .8, 1.); s.membro(Q, [(lerp(r0[0], r1[0], t).item() if hasattr(lerp(r0[0], r1[0], t), 'item') else lerp(r0[0], r1[0], t), r0[1] + (r1[1] - r0[1]) * t) for t in T_], tin, W, lados, V3(0, .3, 1), fase=T2 / lados / 2, irr=.015); s.pq = Q
    def pernas(s, tin, k, pe, tpe=None, fr=(1., .62, .46, .34, .28), tr=(1.25, .78, .42, .30, .26), massa=(1.25, 1.35), so=None):
        """k = raio de cima; pe = 'casco', 'pata' ou 'garra'."""
        for sd, l in LADOS:
            for A, B, C, f, W0 in (('braco', 'antebraco', 'mao', fr, 'peito'), ('coxa', 'canela', 'pe', tr, 'quadril')):
                if so and A != so: continue
                a, b, c, e = s.J(A + l), s.J(B + l), s.J(C + l), s.J(C + l, 2); hf = max(e[2], 0); e = V3(e[0], e[1], hf); al = a[2] - hf; ah = .10 * al if pe == 'pata' else .13 * al; t = V3(e[0], e[1] + .012 * al, ah * .9); rr = [k * q for q in f]; m = 1.55 if A == 'coxa' else 1.45
                s.membro([a + Z * al * .20, a - Z * al * .02, lerp(a, b, .55), b, lerp(b, c, .45), c, lerp(c, t, .55), t], [(rr[0] * .60, rr[0] * m * .8), (rr[0] * .82, rr[0] * m), (rr[0] * .78, rr[0] * 1.22), (rr[1], rr[1] * 1.2), (rr[2], rr[2] * 1.15), (rr[2] * .98, rr[2] * 1.15), rr[3], (rr[4] * 1.08, rr[4] * 1.15)], tin, [{W0: .7, A + l: .3}, {W0: .35, A + l: .65}, A + l, {A + l: .5, B + l: .5}, B + l, {B + l: .5, C + l: .5}, C + l, C + l], 7, (0, -1, 0), irr=.02)
                r = rr[4]; o = C + l; T = tpe or tin
                if pe == 'casco':
                    P = [(x * w, y, z) for z, w, q in ((ah, r * 1.05, r * 1.10), (0, r * 1.45, r * 1.65)) for x, y in ((-1, q * .75), (1, q * .75), (-1.05, -q * .2), (1.05, -q * .2), (-.55, -q), (.55, -q))]; s.casco([t * (1, 1, 0) + V3(*p) for p in P], T, o); s.argola(t * (1, 1, 0) + Z * ah * 1.02, Z, r * 1.05, ah * .30, r * .16, T, o, 7)
                else:
                    w = r * 1.75; L = r * 3.0; n = 3 if pe == 'garra' else 4; b0 = t * (1, 1, 0); s.casco([b0 + V3(x * w, y, z) for x, y, z in ((-.62, r * 1.3, 0), (.62, r * 1.3, 0), (-.85, -r * .9, 0), (.85, -r * .9, 0), (-.55, r * .8, ah * 1.25), (.55, r * .8, ah * 1.25), (-.62, -r * .8, ah * .95), (.62, -r * .8, ah * .95))], T, o)
                    for i in range(n): x = (i / (n - 1) * 2 - 1); q = b0 + V3(x * w * .72, -r * .7 - r * .35 * (1 - abs(x)), 0); u = w * .72 / n * 1.35; s.casco([q + V3(p * u, y, z) for p, y, z in ((-1, 0, 0), (1, 0, 0), (-1.02, -L * .42, 0), (1.02, -L * .42, 0), (-.8, 0, ah * .95), (.8, 0, ah * .95), (-.75, -L * .36, ah * .72), (.75, -L * .36, ah * .72), (0, -L * .55, ah * .12))], T, o); s.casco([q + V3(p * u, -L * y, z) for p, y, z in ((-.35, .44, ah * .42), (.35, .44, ah * .42), (0, .44, ah * .16), (0, .78, 0), (0, .60, ah * .36))], s.unha if hasattr(s, 'unha') else tom('#2a2226'), o)
    def cauda(s, R, tin, lados=6, ponta=None):
        n = sum(f'cauda{i}' in s.O for i in range(6)); Q = [s.J(f'cauda{i}') for i in range(n)] + [s.J(f'cauda{n - 1}', 2)]; Q[0] = Q[0] - (Q[1] - Q[0]) * .25; W = [{'quadril': .6, 'cauda0': .4}] + [{f'cauda{i - 1}': .5, f'cauda{i}': .5} for i in range(1, n)] + [f'cauda{n - 1}']; s.membro(Q, list(np.interp(np.linspace(0, 1, n + 1), np.linspace(0, 1, len(R)), R)), tin, W, lados, V3(1, 0, 0), irr=.02, pontas=(0, R[-1] * .6)); return Q, W
    # ---------------------------------------------- cabeça em seções: t de 0 (nuca) a 1 (focinho)
    def cabeca(s, L, secs, tin, queixo=None, tq=None, d=None, lados=8, dy=0.):
        """secs = [(t, meia largura, topo, baixo)] em frações de L; queixo = [(t, meia largura, topo, baixo)] preso à mandíbula."""
        a, b = s.J('cabeca'), s.J('cabeca', 2); s.d = N0_(b - a) if d is None else N0_(V3(*d)); s.u = N0_(np.cross(V3(1, 0, 0), s.d)); s.u = s.u * np.sign(s.u[2]); s.L = L; s.h0 = a + V3(0, 0, dy)
        for S, t_, o in ((secs, tin, 'cabeca'), (queixo, tq or tin, 'mandibula')):
            if not S: continue
            n = lados; V, T = [], []
            pf = [(.62, 1), (1, .42), (1, -.35), (.55, -1), (-.55, -1), (-1, -.35), (-1, .42), (-.62, 1)] if n == 8 else [(.5, 1), (1, 0), (.5, -1), (-.5, -1), (-1, 0), (-.5, 1)]
            for t, w, tp, bx in S: V += [s.h(t, x * w, (tp + bx) / 2 + z * (tp - bx) / 2) for x, z in pf]; T += [(t, 0)] * len(pf)
            m, k = len(pf), len(S); f = lambda i, j: i * m + j % m; c0, c1 = len(V), len(V) + 1; V += [s.h(S[0][0] - .06, 0, (S[0][2] + S[0][3]) / 2), s.h(S[-1][0] + .03, 0, (S[-1][2] + S[-1][3]) / 2)]; T += [(0, 0), (1, 0)]
            F = [q for i in range(k - 1) for j in range(m) for q in ((f(i, j), f(i, j + 1), f(i + 1, j + 1)), (f(i, j), f(i + 1, j + 1), f(i + 1, j)))] + [q for j in range(m) for q in ((f(0, j + 1), f(0, j), c0), (f(k - 1, j), f(k - 1, j + 1), c1))]; V, F = np.array(V), np.array(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F = F if ((V[F].mean(1) - V.mean(0)) * fn).sum() > 0 else F[:, ::-1]; s.peca(V, F, t_, o, T)
    def h(s, t, x, z): return s.h0 + (s.d * t + V3(1, 0, 0) * x + s.u * z) * s.L
    def olho(s, t, x, z, r, cor='#e8a03a', testa=None, luz=False, pal=True):
        for sd in (1, -1):
            c = s.h(t, sd * x, z); nn = N0_(V3(sd * 1., 0, 0) + s.d * .35 + s.u * .2); R = r * s.L; q = base_(nn, s.u); f = lambda a, b, n: c + q[:, 0] * a * R + q[:, 1] * b * R + nn * n * R
            s.casco([f(a, b, n) for a, b, n in ((-1.25, 0, 0), (1.25, 0, 0), (0, .85, 0), (0, -.85, 0), (-.7, .7, 0), (.7, .7, 0), (.7, -.7, 0), (-.7, -.7, 0), (0, 0, .35), (-.8, 0, .22), (.8, 0, .22))], tom('#1c1518'), 'cabeca')
            if luz: s.casco([f(a, b, n) for a, b, n in ((-.8, 0, .2), (.8, 0, .2), (0, .55, .2), (0, -.55, .2), (0, 0, .62), (0, 0, 0))], cor, 'cabeca', mat='luz')
            else: s.casco([f(a, b, n) for a, b, n in ((-.8, 0, .2), (.8, 0, .2), (0, .62, .2), (0, -.62, .2), (.5, .45, .2), (-.5, .45, .2), (.5, -.45, .2), (-.5, -.45, .2), (0, 0, .56), (0, 0, 0))], Tinta(cor, quina=0, faces=.1), 'cabeca'); s.casco([f(a, b, n) for a, b, n in ((-.26, 0, .5), (.26, 0, .5), (0, .45, .42), (0, -.45, .42), (0, 0, .70), (0, 0, .2))], Tinta('#120d10', quina=0, faces=0), 'cabeca')
            if testa is not None: s.casco([s.h(t + a, sd * (x + b), z + e) for a, b, e in ((-.13, -.02, r * 1.0), (.15, -.045, r * .55), (-.11, .035, r * 1.35), (.12, .010, r * .95), (-.12, -.04, r * 2.1), (.13, -.05, r * 1.5), (0, .035, r * 1.25))], testa, 'cabeca')
    def orelha(s, t, x, z, comp, larg, tin, abre=.5, tras=.35, dentro=None, gira=.4, alto=1.):
        for sd in (1, -1):
            b = s.h(t, sd * x, z); d = N0_(V3(sd * abre, 0, 0) + s.u * alto - s.d * tras) * comp * s.L; w = N0_(np.cross(d, V3(sd * gira, 0, 0) + s.d)) * larg * s.L; nn = N0_(np.cross(w, d)); nn = nn * np.sign(nn @ s.d + 1e-6)
            P = lambda f: [b - w * .7 * f, b + w * .7 * f, b + d * .45 - w * f, b + d * .45 + w * f, b + d * .80 - w * .55 * f, b + d * .80 + w * .55 * f, b + d]; e = nn * larg * s.L * .38; s.casco([p - e * 2.1 for p in P(.62)[:-1]] + [p + e * .2 for p in P(1.)], tin, 'cabeca')   # costas cheias: de lado não vira vareta
            if dentro is not None: s.casco([b + d * .08 + (p - b) * .72 + e * q for p in P(1) for q in (.15, .36)], dentro, 'cabeca')
    def focinho(s, t, z, w, tin, alto=.6): s.casco([s.h(t + a, x * w, z + b * w) for a, x, b in ((-.05, -.8, alto * .7), (-.05, .8, alto * .7), (.03, -1, alto * .3), (.03, 1, alto * .3), (.05, -.6, alto * .7), (.05, .6, alto * .7), (.02, 0, -alto), (-.04, 0, -alto), (.06, 0, 0))], tin, 'cabeca')
    def presas(s, t, x, z, L, r, tin, sobe=1., osso='mandibula', abre=.3, frente=.25):
        for sd in (1, -1): b = s.h(t, sd * x, z); u = s.u * sobe; s.garra([b - u * L * s.L * .25, b + u * L * s.L * .25 + V3(sd * abre * .4, 0, 0) * L * s.L + s.d * frente * .5 * L * s.L, b + u * L * s.L * .65 + V3(sd * abre, 0, 0) * L * s.L + s.d * frente * L * s.L, b + u * L * s.L + V3(sd * abre * .9, 0, 0) * L * s.L + s.d * frente * .6 * L * s.L], r * s.L, tin, osso)
    # ---------------------------------------------- pelo em cunhas largas, deitadas
    def tufo(s, p, d, n, comp, larg, tin, osso, esp=.30):
        d, n = N0_(d), N0_(n); x = N0_(np.cross(d, n)) * larg; n = n * larg * esp; s.casco([p - d * comp * .15 - x * .55, p - d * comp * .15 + x * .55, p + d * comp * .35 - x, p + d * comp * .35 + x, p + d * comp * .30 + n * 1.5, p + d * comp * .72 - x * .62 - n * .3, p + d * comp * .75 + x * .55 - n * .3, p + d * comp - n * .8, p + d * comp * .35 - n], tin, osso)
    def juba(s, voltas, n, raio, comp, larg, tins, a0=-2.4, a1=2.4, t0=0., t1=1., cai=.35):
        """Coleiras de cunhas em volta do pescoço, da de trás para a da frente. raio = (largura, altura)."""
        a, b, c = s.J('pescoco'), s.J('pescoco2'), s.J('pescoco2', 2); L = lambda t: lerp(a, b, t * 2) if t < .5 else lerp(b, c, t * 2 - 1)
        for v in range(voltas):
            t = t0 + (t1 - t0) * v / max(1, voltas - 1); q = L(t); d = N0_(c - a); up = N0_(Z - d * d[2]); w = {'peito': max(0, .6 - t * 1.2), 'pescoco': 1 - abs(t - .4), 'pescoco2': max(0, t * 1.2 - .3)}; tt = sum(w.values()); w = {k: x / tt for k, x in w.items()}
            for i in range(n): x = a0 + (a1 - a0) * (i + .5 * (v % 2)) / (n - .5); nn = V3(1, 0, 0) * S_(x) + up * C_(x); k = 1 - .16 * v / max(1, voltas - 1); p = q + V3(1, 0, 0) * S_(x) * raio[0] * k + up * C_(x) * raio[1] * k; s.tufo(p, -d + nn * .30 - Z * cai, nn, comp * (.85 + .3 * s.r.random()), larg, tins[(i + v) % len(tins)], w)
    def crina(s, n, comp, larg, tins, alto=.02, lado=.5, t0=.05, t1=1.):   # crina em cunhas, tombada para um lado
        a, b, c = s.J('pescoco'), s.J('pescoco2'), s.J('pescoco2', 2); a = a + (a - b) * .1
        for i in range(n): t = t0 + (t1 - t0) * i / (n - 1); q = lerp(a, b, t * 2) if t < .5 else lerp(b, c, t * 2 - 1); d = N0_(c - a); up = N0_(Z - d * d[2]); w = {'pescoco': 1 - t, 'pescoco2': t}; r = s.rn(t); s.tufo(q + up * r * .92 + V3(lado * .01, 0, 0), up * .75 - d * .75 + V3(lado * (.35 + .5 * (i % 2)), 0, 0), V3(lado, 0, 0) + up * .2, comp * (.85 + .3 * (i % 2)), larg, tins[i % len(tins)], w, .4)
    # ---------------------------------------------- arreio e sela
    def sela(s, y, pano_, couro, metal, w=.20, bolsas=True, marca=None, lombo=0.):
        a_, b_, wi = s.sec(y); L = w * 1.55; g = s.gd(y, 0, .010); h = (wi + (a_ - b_) / 2) / 2 * 1.55; T = pano_.com(marcas=marca) if marca else pano_
        s.cap(g, [(-h, -L * .50), (-h * .5, -L * .62), (h * .5, -L * .62), (h, -L * .50), (h * 1.06, 0), (h, L * .50), (h * .5, L * .62), (-h * .5, L * .62), (-h, L * .50), (-h * 1.06, 0)], T, s.WQ4, [(-h * .5, 0, .018), (0, 0, .010), (h * .5, 0, .018)], friso=metal, larg=.020, esp=.018)
        g2 = s.gd(y, 0, .032); k = h * .62; s.cap(g2, [(-k, -w * .20), (-k * .45, -w * .55), (k * .45, -w * .55), (k, -w * .20), (k * .95, w * .35), (k * .4, w * .72), (-k * .4, w * .72), (-k * .95, w * .35)], couro, s.WQ4, [(0, -w * .35, .012), (0, w * .1, .004), (0, w * .5, .016)], friso=couro.com(c=np.clip(couro.c * 1.45, 0, 1)), larg=.016, esp=.03)
        top = lambda yy: s.sec(yy)[0]; s.casco([(x, yy, top(y) + z) for x, yy, z in ((-.09, y - w * .62, .02), (.09, y - w * .62, .02), (-.05, y - w * .72, .11), (.05, y - w * .72, .11), (-.07, y - w * .50, .03), (.07, y - w * .50, .03), (0, y - w * .60, .135))], couro, s.WQ4); s.casco([(x, yy, top(y) + z) for x, yy, z in ((-.12, y + w * .72, .02), (.12, y + w * .72, .02), (-.11, y + w * .92, .12), (.11, y + w * .92, .12), (-.10, y + w * .55, .03), (.10, y + w * .55, .03), (0, y + w * .92, .15))], couro, s.WQ4)
        s.cinta(y - w * .1, couro, .055, .030, fivela=metal)
        for sd in (1, -1):
            p = V3(*s.gd(y, 0, .045)(sd * h * .92, 0)); s.membro([p, p - Z * .10 + V3(sd * .01, 0, 0)], [(.014, .008)] * 2, couro, s.WQ4, 4, (0, 1, 0), irr=0); s.argola(p - Z * .145 + V3(sd * .01, 0, 0), (0, 1, 0), .036, .034, .010, metal, s.WQ4, 6)
            if bolsas: q = V3(*s.gd(y + w * 1.15, 0, .0)(sd * h * .62, 0)); s.casco([q + V3(sd * x, yy, z) for x, yy, z in ((0, -.09, .07), (0, .09, .07), (-.02, -.10, -.10), (-.02, .10, -.10), (.085, -.08, .055), (.085, .08, .055), (.09, -.09, -.09), (.09, .09, -.09))], couro, s.WQ4); s.casco([q + V3(sd * x, yy, z) for x, yy, z in ((-.01, -.095, .09), (-.01, .095, .09), (.098, -.085, .065), (.098, .085, .065), (.104, 0, -.035), (.102, -.06, .0), (.102, .06, .0))], couro.com(c=np.clip(couro.c * 1.35, 0, 1)), s.WQ4)
        if bolsas: a_, _, _ = s.sec(y + w * 1.3); s.membro([(-.17, y + w * 1.32, a_ + .055), (.17, y + w * 1.32, a_ + .055)], [.050, .050], pano_, s.WQ4, 7, irr=.02); [s.argola((x, y + w * 1.32, a_ + .055), (1, 0, 0), .050, .022, .010, couro, s.WQ4, 7) for x in (-.09, .09)]
    def cabresto(s, tin, metal, ts=(.42, .80), k=1.06, secs=None):   # cabresto e rédea
        S = np.array(secs, float); A = []
        for t in ts: w, tp, bx = (np.interp(t, S[:, 0], S[:, i]) for i in (1, 2, 3)); s.membro([s.h(t, x * w * k, (tp + bx) / 2 + z * (tp - bx) / 2 * k) for x, z in ((.62, 1), (1, .42), (1, -.35), (.55, -1), (-.55, -1), (-1, -.35), (-1, .42), (-.62, 1), (.62, 1))], [(.026 * s.L, .012 * s.L)] * 9, tin, 'cabeca', 4, s.d, irr=0); A.append((w, tp, bx))
        for sd in (1, -1): s.membro([s.h(ts[0], sd * A[0][0] * k * 1.01, (A[0][1] + A[0][2]) / 2), s.h(ts[1], sd * A[1][0] * k * 1.02, (A[1][1] + A[1][2]) / 2)], [(.020 * s.L, .010 * s.L)] * 2, tin, 'cabeca', 4, s.u, irr=0); s.argola(s.h(ts[1], sd * A[1][0] * k * 1.06, (A[1][1] + A[1][2]) / 2 - .02), (sd, 0, 0), .034 * s.L, .02, .012, metal, 'cabeca', 6)
    def coleira(s, t, r, tin, metal=None, larg=.05, esp=.016, pingente=None):
        a, b, c = s.J('pescoco'), s.J('pescoco2'), s.J('pescoco2', 2); q = lerp(a, b, t * 2) if t < .5 else lerp(b, c, t * 2 - 1); d = N0_(c - a); w = {'pescoco': 1 - t, 'pescoco2': t}; s.argola(q, d, r[0], larg, esp, tin, w, 10, N0_(Z - d * d[2]), r[1] / r[0]); up = N0_(Z - d * d[2]); s.pg = q - up * (r[1] + esp); s.pw = w
        if metal is not None: [s.pedra(q + V3(1, 0, 0) * S_(x) * (r[0] + esp) + up * C_(x) * (r[1] + esp), larg * .26, metal, w, n=11) for x in np.linspace(-2.4, 2.4, 7)]
    def sino(s, p, r, tin, osso): s.membro([p, p - Z * r * .35, p - Z * r * 1.2, p - Z * r * 1.7], [r * .30, r * .62, r * .78, r * 1.05], tin, osso, 8, (0, 1, 0), irr=0); s.pedra(p - Z * r * 1.8, r * .30, tom('#3a2a22'), osso, n=11)
    def lampiao(s, p, r, metal, osso, cor='#ffb04a'):
        s.argola(p, (0, 1, 0), r * .35, r * .16, r * .12, metal, osso, 6); s.membro([p - Z * r * .4, p - Z * r * .55, p - Z * r * 1.0], [r * .25, r * .5, r * .95], metal, osso, 6, (0, 1, 0), irr=0); s.membro([p - Z * r * 1.05, p - Z * r * 2.2], [r * .62, r * .62], cor, osso, 6, (0, 1, 0), irr=0, mat='luz'); s.membro([p - Z * r * 2.2, p - Z * r * 2.5], [r * .95, r * .8], metal, osso, 6, (0, 1, 0), irr=0); [s.membro([p + V3(S_(a) * r * .74, C_(a) * r * .74, -r * 1.0), p + V3(S_(a) * r * .74, C_(a) * r * .74, -r * 2.25)], [r * .09] * 2, metal, osso, 4, (0, 1, 0), irr=0) for a in np.arange(4) * T2 / 4 + .5]
    def sai(s, raiz, px, solto=False):
        s.tampa()
        for p in s.pec: p.mat = p.mat if p.mat == 'luz' else 'mestre_'
        print('peças', len(s.pec), 'tri', sum(len(p.F) for p in s.pec), flush=True); d = assa(s.nome, s.pec, px, None, 48); o = leve(d, s.pec, f'{raiz}/texturas/c', 92); o.name = o.data.name = s.nome; q = np.array([v.co[:] for v in o.data.vertices])
        if solto or not s.cl: exportar(f'{raiz}/modelos/{s.nome}.glb', [o])
        else: from monta import vestir_; A, cl = s.cl; arm = esqueleto('Esqueleto', s.O); vestir_(o, arm); finaliza(A, arm, cl, s.vento); exportar(f'{raiz}/modelos/{s.nome}.glb', [arm, o])
        print('PRONTO', s.nome, 'tri', len(d['F']), 'de', np.round(q.min(0), 2), 'a', np.round(q.max(0), 2), flush=True)
BICHO = {}
def bicho(*ns): return lambda f: [BICHO.setdefault(n, f) for n in ns]
from bichos_corpos import *
if __name__ == '__main__':
    raiz, L = sys.argv[1], sys.argv[2]; px = int(sys.argv[3]) if len(sys.argv) > 3 else 1024; TMP = os.environ.get('TMPDIR', '/tmp'); L = list(BICHO) if L == 'todos' else L.split(',')
    if len(L) == 1: limpar(); n = L[0]; s = Bicho(n); BICHO[n](s, n); s.sai(raiz, px); os._exit(0)
    fila, vivos = L[:], []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, raiz, n] + sys.argv[3:], stdout=open(f'{TMP}/bi_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.2)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{TMP}/bi_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + '\n' + '\n'.join(q[:300] for q in t.splitlines()[-7:]), round(time.time() - v[1]), 's', flush=True)
