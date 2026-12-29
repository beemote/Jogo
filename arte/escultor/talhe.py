"""Gente no estilo talhado: mesmo esqueleto e mesmos arquivos de sempre (peito, pés, cabeça, rosto, cabelo...), forma e pintura novas.
uso: talhe.py <raiz> <peça,peça|todos> [px]"""
import os, sys; AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import pickle, subprocess, time
from faceta import *; from pessoa import TEMA
def _seco(c, f=.80, s=.14): c = np.array(cor_(c), float); return np.clip((c + (c.mean() - c) * s) * f, 0, 1)
def tom(c, k=1., faces=.42, q=.24, tg=0., claro=1.55, escuro=.42, **a):
    c = _seco(c, .80 * k); t = Tinta(c, np.clip(c * claro + .02, 0, 1), c * escuro + np.array((.0, .0, .008)), quina=q, faces=faces, **a); t.tg = tg; return t
def tons(linha, f):
    T = dict(TEMA[linha][f]); T.update({k: np.clip(_seco(T[k], .86, .20), 0, 1) for k in ('p', 'p2', 'c')} if linha != 'placa' else {}); o = dict(M=tom(T['m'], .80, .5, .32, .13), M2=tom(T['m2'], .72, .5, .30, .13), O=tom(T['o'], .82, .4, .22, .05), P=tom(T['p'], .95, .4, .16), D=tom(T['p2'], .92, .4, .16), C=tom(T['c'], .88, .45, .26, .04), l=T['l'], c=T); o['N'] = tom('#2a2630', .8, .5, .3); o['B'] = tom('#cdbf9f', .9, .35, .16); return type('Tons', (), o)
PELE_ = Tinta('#a87a5e', '#c89a7c', '#6e4a3a', quina=.07, faces=.09, traco=.010); PELE_.tg = 1.
def leque(w, h, ponta=0., cai=.0, cava=0.): return [(-w, h / 2), (0, h / 2 + cava), (w, h / 2), (w * .97, -h * .30 - cai), (w * .5, -h / 2 - ponta * .35), (0, -h / 2 - ponta), (-w * .5, -h / 2 - ponta * .35), (-w * .97, -h * .30 - cai)]
class Gente(Oficina):
    zc = 1.075
    def __init__(s, nome):
        d = pickle.load(open(AQUI + '/gente_ossos.pk', 'rb')); s.nome = nome; s.pec = []; s.O = d['O']; s.D = d['J']; s.J = lambda b, i=1: V3(*s.O[b][i]); s.r = np.random.default_rng(3); s.n = 0; s.H = V3(0, -.130, 1.742); s.nk = V3(0, -.100, 1.555)
        s.pz = np.array([(.90, .168, .128, -.005), (.98, .172, .130, -.012), (1.08, .148, .114, -.028), (1.18, .152, .118, -.042), (1.30, .186, .136, -.060), (1.42, .208, .144, -.075), (1.50, .200, .132, -.085), (1.56, .118, .098, -.095), (1.62, .066, .072, -.105)])
    def perfil(s, z): return tuple(np.interp(z, s.pz[:, 0], s.pz[:, i]) for i in (1, 2, 3))
    # ------------------------------------------------ pesos
    def WT(s, P): z = P[:, 2]; a = sst(1.02, 1.12, z); b = sst(1.18, 1.32, z); return {'quadril': 1 - a, 'coluna': a * (1 - b), 'peito': a * b}
    def WS(s, P):   # saia: oito fios de três ossos, com um pouco da coxa
        x, y, z = P[:, 0], P[:, 1] + .02, P[:, 2]; an = (np.arctan2(x, -y) / T2 * 8) % 8; i0 = np.floor(an).astype(int) % 8; f = an - np.floor(an); up = sst(.98, 1.07, z); W = {'quadril': up.copy()}; v = [sst(.66, .82, z), None, None]; v[2] = 1 - sst(.38, .52, z); v[1] = 1 - v[0] - v[2]; per = .34 * sst(.36, .60, z) * (1 - up) * np.clip(np.abs(x) / .06, 0, 1)
        for i in range(8):
            w = (np.where(i0 == i, 1 - f, 0) + np.where((i0 + 1) % 8 == i, f, 0)) * (1 - up - per)
            for k in range(3): W[f'saia{i}_{k}'] = w * v[k]
        W['coxa.L'], W['coxa.R'] = per * (x > 0), per * (x <= 0); return W
    def WC(s, P):
        x, z = P[:, 0], P[:, 2]; u = np.clip(x / (.14 + .10 * np.clip(1.58 - z, 0, 1.2)), -1, 1) + 1; k = np.clip((1.58 - z) / .31, 0, 3.999); up = sst(1.44, 1.56, z); W = {'peito': up}
        for i in range(3):
            a = np.clip(1 - np.abs(u - i), 0, 1)
            for j in range(4): W[f'capa{i}_{j}'] = a * np.clip(1 - np.abs(np.clip(k - .5, 0, 3) - j), 0, 1) * (1 - up)
        return W
    def WO(s, l, a=.5): return {'clavicula' + l: a, 'braco' + l: 1 - a}
    # ------------------------------------------------ superfícies: (x em arco, y, altura) em metros
    def gt(s, az=0., f=.012, R=.17):   # em volta do tronco; y = z do mundo
        def g(x, z, h=0.): rx, ry, cy = s.perfil(z); a = math.radians(az) + x / R; return V3((rx + f + h) * math.sin(a), cy - (ry + f + h) * math.cos(a), z)
        return g
    def gq(s, az=0., f=.02, abre=.24, R=.18, z0=None):   # em volta do quadril, abrindo para baixo; y = distância para baixo (negativa)
        z0 = z0 or s.zc
        def g(x, y, h=0.): rx, ry, cy = s.perfil(max(z0 + y, .96)); a = math.radians(az) + x / (R - y * abre * .8); return V3((rx + f - y * abre + h) * math.sin(a), -.015 - (ry + f - y * abre * .92 + h) * math.cos(a), z0 + y + h * .2)
        return g
    def gm(s, b, up, f=0., R=.06, raio=((0, .06), (1, .06))):   # em volta de um membro; y = distância pelo osso a partir da ponta de cima (negativa)
        a, c = s.J(b), s.J(b, 2); d = c - a; L = np.linalg.norm(d); d = d / L; up = N0_(up - d * (up @ d)); la = np.cross(d, up); T_, R_ = np.array(raio, float).T
        def g(x, y, h=0.): r = np.interp(-y / L, T_, R_) + f + h; t = x / R; return a - d * y + (up * math.cos(t) + la * math.sin(t)) * r
        g.L = L; return g
    def gh(s, az=0., f=.012, R=.10):   # em volta da cabeça; y = z a partir do centro
        def g(x, y, h=0.): e = np.clip(y / .150, -1, .98); k = math.sqrt(max(0., 1 - max(e, 0) ** 2.2)) * (1 if e > 0 else 1 - .16 * e * e); a = math.radians(az) + x / R; return s.H + V3((.094 + f + h) * k * math.sin(a), -(.122 + f + h) * k * math.cos(a), y + (f + h) * max(e, 0))
        return g
    def cap(s, g, borda, tin, osso, vinco=(), alto=.012, esp=.010, friso=None, larg=.013, sobe=.007): return s.placa(borda, None, tin, osso, vinco, (0, 0), alto, esp, friso, larg, sobe, g=g)
    # ------------------------------------------------ corpo
    def tronco(s, tin, z0=.92, z1=1.60, f=0., lados=10): Z_ = [z for z in (.92, .98, 1.08, 1.18, 1.30, 1.42, 1.50, 1.555, 1.60) if z0 - .001 <= z <= z1 + .001]; q = [s.perfil(z) for z in Z_]; W = lambda P: s.WT(P); s.membro([(0, c, z) for (_, _, c), z in zip(q, Z_)], [(a + f, b + f) for a, b, _ in q], tin, W, lados, FR, fase=T2 / lados / 2, irr=.012)
    def braco(s, tin, tin2=None, r=(.076, .078, .066, .054), r2=(.056, .066, .058, .043), ate=.96, k=1.):
        for sd, l in LADOS:
            A, B = 'braco' + l, 'antebraco' + l; a, b, c = s.J(A), s.J(B), s.J('mao' + l); s.membro([(sd * .075, -.085, 1.475), (sd * .155, -.088, 1.492), lerp(a, b, -.02), lerp(a, b, .30), lerp(a, b, .70), lerp(a, b, .98)], [.062 * k, .074 * k] + [q * k for q in r], tin, ['peito', {'peito': .5, 'clavicula' + l: .5}, {'clavicula' + l: .5, A: .5}, A, A, {A: .6, B: .4}], 7, FR, irr=.03)
            if tin2: s.membro([lerp(b, c, -.03), lerp(b, c, .22), lerp(b, c, .60), lerp(b, c, ate)], [q * k for q in r2], tin2, [{A: .4, B: .6}, B, B, {B: .8, 'mao' + l: .2}], 7, FR, irr=.03)
    def maos(s, tin, k=1.22):
        """Punho fechado de verdade: palma, quatro dedos em três falanges e polegar por cima, pelos ossos dos dedos."""
        for sd, l in LADOS:
            o = 'mao' + l; w, u = s.J('antebraco' + l), s.J(o); D = {i: [V3(*s.D[f'finger{i}-1{l}'][0]), V3(*s.D[f'finger{i}-2{l}'][0]), V3(*s.D[f'finger{i}-3{l}'][0]), V3(*s.D[f'finger{i}-3{l}'][1])] for i in range(1, 6)}; m = np.mean([D[i][0] for i in (2, 3, 4, 5)], 0); f = N0_(m - u); lado = N0_(D[2][0] - D[5][0]); nn = N0_(np.cross(f, lado)); nn = nn * np.sign(nn @ (m - np.mean([D[i][1] for i in (2, 3, 4)], 0))); fw = N0_(u - w)
            s.membro([u - fw * .030, u + fw * .004, lerp(u, m, .55), m + f * .010], [(.030 * k, .024 * k), (.034 * k, .026 * k), (.046 * k, .024 * k), (.045 * k, .019 * k)], tin, [{'antebraco' + l: .5, o: .5}, o, o, o], 8, nn, irr=.01)
            for i in (2, 3, 4, 5): r = (.0125, .0130, .0125, .0105)[i - 2] * k; q = [m + (p - m) * 1.10 for p in D[i]]; s.membro([q[0] - f * .012, q[0] + nn * .003, q[1] + nn * .002, q[2], q[3]], [r, r * 1.1, r * 1.05, r * .95, r * .75], tin, o, 5, nn, irr=.0)
            q = [m + (p - m) * 1.10 for p in D[1]]; s.membro([lerp(u, q[0], .4), q[0], q[1], q[2], q[3]], [.018 * k, .017 * k, .0145 * k, .013 * k, .009 * k], tin, o, 5, nn, irr=.0)
    def pernas(s, tin, tin2=None, k=1.):
        for sd, l in LADOS:
            A, B = 'coxa' + l, 'canela' + l; a, b, c = s.J(A), s.J(B), s.J('pe' + l); s.membro([a + V3(-sd * .02, .01, .06), lerp(a, b, .12), lerp(a, b, .55), lerp(a, b, 1.03)], [(.092 * k, .105 * k), (.100 * k, .108 * k), (.082 * k, .088 * k), (.064 * k, .068 * k)], tin, [{'quadril': .7, A: .3}, {A: .8, 'quadril': .2}, A, {A: .55, B: .45}], 8, FR, irr=.02)
            s.membro([lerp(b, c, -.09) + V3(0, -.004, 0), lerp(b, c, .22) + V3(0, .014, 0), lerp(b, c, .60) + V3(0, .006, 0), lerp(b, c, .98)], [.062 * k, (.068 * k, .072 * k), .054 * k, .042 * k], tin2 or tin, [{A: .45, B: .55}, B, B, {B: .7, 'pe' + l: .3}], 8, FR, irr=.02)
    def bota(s, tin, sola, alto=.34, k=1., bico=0., punho=None, fr=None, placa=None):
        """Bota de blocos: calcanhar, peito do pé e bico; cano com punho dobrado. alto = altura do cano."""
        for sd, l in LADOS:
            f = V3(*s.D['foot.L'][0]) if 0 else s.J('pe' + l); o, p = 'pe' + l, 'ponta' + l; x = f[0]; d = N0_(V3(sd * .09, -1, 0)); la = V3(-d[1], d[0], 0); la = la * np.sign(la[0]); W = lambda P, f=f, d=d, o=o, p=p: (lambda t: {o: 1 - t, p: t})(sst(.12, .18, (P - f) @ d)); at = lambda t, w, z: V3(x, f[1], 0) + d * t + la * w * sd + Z * z
            s.membro([at(-.075 * k, 0, .050), at(-.045 * k, 0, .062), at(.03 * k, 0, .066), at(.10 * k, .002, .050), at(.165 * k, .004, .040), at(.215 * k + bico, .002, .034)], [(.030, .032), (.048, .062), (.053, .070), (.058, .050), (.056, .038), (.036, .026)], tin, W, 8, Z, fase=T2 / 16, irr=.01)
            s.casco([at(t * k, w * k, z) for t, w in ((-.088, -.034), (-.088, .034), (.02, -.056), (.02, .054), (.13, -.064), (.13, .064), (.205 + bico, -.048), (.205 + bico, .044), (.238 + bico, 0)) for z in (0, .024)], sola, W)
            b, c = s.J('canela' + l), s.J('pe' + l); L = np.linalg.norm(c - b); t0 = 1 - alto / L; B = 'canela' + l; T_ = np.linspace(t0, 1.0, 4); s.membro([lerp(b, c, t) + V3(0, .010 * (1 - t), 0) for t in T_], [np.interp(t, (0, .25, .6, 1), (.074, .080, .068, .058)) * k for t in T_], tin, [B, B, B, {B: .5, o: .5}], 8, FR, irr=.015)
            if punho: r = np.interp(t0, (0, .25, .6, 1), (.074, .080, .068, .058)) * k; q = lerp(b, c, t0) + V3(0, .010 * (1 - t0), 0); dd = N0_(b - c); s.membro([q - dd * .075, q - dd * .06, q + dd * .012, q + dd * .02], [r * .98, r + .012, r + .024, r + .010], punho, B, 8, FR, irr=.02)
            q = lerp(b, c, .90); s.argola(q, c - b, .056 * k, .028, .014, fr or sola, B, 8, FR)
            if placa: g = lambda u, y, h=0., at=at: at(.115 * k + y, u, .088 - .30 * (y + .02) ** 2 * 4 - 7 * u * u + h); [s.placa([(-.052, -.045), (.052, -.045), (.046, .035), (0, .055), (-.046, .035)], (at(.05 * k + .065 * i, 0, .125 - .032 * i), la, N0_(d - Z * (.42 + .1 * i)), N0_(Z + d * (.42 + .1 * i))), placa, W, [(0, -.045, .016), (0, .05, .008)], (9, 0), .01, .010, fr, .011, .006) for i in range(2)]
    def cinto(s, tin, metal, z=None, alt=.052, f=.016, fivela=True, bolsas=(), osso=None):
        z = z or s.zc; rx, ry, cy = s.perfil(z); n = 12; V, m = [], 0; Q = [V3((rx + f) * math.sin(a), cy - (ry + f) * math.cos(a), z) for a in np.arange(n) * T2 / n]; s.membro(Q + Q[:1], [(alt / 2, .013)] * (n + 1), tin, osso or s.WT, 6, Z, irr=.0)
        c = V3(0, cy - ry - f - .012, z)
        if fivela: s.casco([c + V3(x, y, w) for x, w in ((-.040, -.020), (-.040, .020), (-.022, .038), (.022, .038), (.040, .020), (.040, -.020), (.022, -.038), (-.022, -.038)) for y in (.012,)] + [c + V3(x, -.012, w) for x, w in ((-.028, -.013), (-.028, .013), (-.014, .026), (.014, .026), (.028, .013), (.028, -.013), (.014, -.026), (-.014, -.026))], metal, 'quadril')
        for a in bolsas: a = math.radians(a); d = V3(math.sin(a), -math.cos(a), 0); X = V3(math.cos(a), math.sin(a), 0); q = V3((rx + f) * math.sin(a), cy - (ry + f) * math.cos(a), z - .035); s.casco([q + X * x + d * y + Z * w for x, y, w in ((-.034, 0, .02), (.034, 0, .02), (-.038, 0, -.045), (.038, 0, -.045), (-.030, .046, .008), (.030, .046, .008), (-.034, .050, -.036), (.034, .050, -.036))], tin, 'quadril'); s.casco([q + X * x + d * y + Z * w for x, y, w in ((-.039, 0, .030), (.039, 0, .030), (-.036, .056, .016), (.036, .056, .016), (0, .060, -.020), (-.030, .058, .0), (.030, .058, .0), (-.039, .0, .012), (.039, .0, .012))], metal if 0 else tin.com(c=np.clip(tin.c * 1.35, 0, 1)), 'quadril')
    def folha(s, az, L, w0, w1, tin, forma='bico', f=.022, abre=.24, friso=None, z0=None, larg=.013, esp=.012, dobra=.014, bico=.08, meio=.62):
        """Folha de saia grossa em volta do quadril, com vinco central e barra desenhada."""
        fim = dict(bico=[(w1, -L + bico), (0, -L), (-w1, -L + bico)], reta=[(w1, -L), (-w1, -L)], corte=[(w1, -L), (-w1, -L + bico * 1.4)], cauda=[(w1, -L), (w1 * .1, -L + bico * 1.3), (-w1, -L)], dente=[(w1, -L + bico * .5), (w1 * .62, -L), (w1 * .28, -L + bico * .7), (-w1 * .1, -L - bico * .2), (-w1 * .45, -L + bico * .6), (-w1 * .75, -L + .01), (-w1, -L + bico * .7)], onda=[(w1, -L + bico * .6), (w1 * .5, -L), (0, -L + bico * .35), (-w1 * .5, -L), (-w1, -L + bico * .6)])[forma]; g = s.gq(az, f, abre, z0=z0); s.cap(g, [(-w0, .0), (w0, .0), (lerp(w0, w1, .6).item() if 0 else w0 + (w1 - w0) * .7, -L * meio)] + fim + [(-(w0 + (w1 - w0) * .7), -L * meio)], tin, s.WS, [(0, -.02, dobra), (0, -L * meio, dobra * 1.5), (0, -L + bico * 1.5, dobra)], esp=esp, friso=friso, larg=larg)
    def ombreira(s, l, K, tin, friso, W=.13, alt=.085, R0=.110, ponta=.02, cai=.0, up=None, larg=.014, passo=.060, tins=None, cava=.0, quina=.016):
        """Ombreira em lâminas sobrepostas, da de baixo para a de cima."""
        sd = 1 if l == '.L' else -1; up = N0_(V3(sd * .62, -.10, .78)) if up is None else up; L = np.linalg.norm(s.J('braco' + l, 2) - s.J('braco' + l))
        for k in reversed(range(K)): g = s.gm('braco' + l, up, R=R0, raio=((-.35, .066), (-.12, R0 * .92), (.12, R0 + .010), (.4, R0 + .002), (1, R0 - .022))); y0 = .040 - passo * k; w = W * (1 - .09 * k); g2 = lambda x, y, h=0., g=g, y0=y0, k=k: g(x, y + y0, h - .009 * k); s.cap(g2, leque(w, alt, ponta, cai, cava), (tins or [tin])[k % len(tins or [tin])], s.WO(l, max(.0, .55 - .27 * k)), [(-w * .5, 0, quina * .4), (0, alt * .3, quina), (0, -alt * .45, quina * 1.2), (w * .5, 0, quina * .4)], friso=friso, larg=larg)
    def bracal(s, l, tin, friso, t0=.16, t1=.88, W=.125, abre=.020, quina=.014, r=.066, larg=.012):
        b = 'antebraco' + l; g = s.gm(b, N0_(V3(1 if l == '.L' else -1, .25, .35)), R=r, raio=((0, r + abre + .006), (.35, r + .006), (1, r - .010))); L = g.L; s.cap(g, [(-W, -L * t0), (0, -L * t0 + .025), (W, -L * t0), (W * .82, -L * t1), (0, -L * t1 - .012), (-W * .82, -L * t1)], tin, b, [(0, -L * t0, quina), (0, -L * (t0 + t1) / 2, quina * .5), (0, -L * t1, quina)], friso=friso, larg=larg)
    def corda_(s, az, tin, z, r=.012, f=.018, incl=0., voltas=1, osso=None):
        n = 12
        for v in range(voltas): s.corda([(lambda a: (lambda q: V3((q[0] + f) * math.sin(a), q[2] - (q[1] + f) * math.cos(a), z + v * r * 2 + incl * math.sin(a + az)))(s.perfil(z)))(a) for a in np.arange(n) * T2 / n], r, tin, osso or s.WT, 5, True)
    def bandoleira(s, tin, metal=None, sd=1, larg=.040, bolsas=0, f=.026):
        A = [(sd * .135, 1.53), (sd * .085, 1.42), (sd * .02, 1.30), (-sd * .06, 1.19), (-sd * .15, 1.10)]; fr = [s.gt(0, f)(x, z) for x, z in A]; tr = [s.gt(180, f)(sd * -x if 0 else -x, z) for x, z in A]; s.membro(fr, [(larg / 2, .009)] * 5, tin, s.WT, 4, N0_(V3(1, 0, .6 * sd)) if 0 else (0, -1, 0), fase=0, irr=0); s.membro(tr, [(larg / 2, .009)] * 5, tin, s.WT, 4, (0, 1, 0), irr=0); s.membro([fr[0], V3(sd * .145, -.085, 1.560), tr[0]], [(larg / 2, .009)] * 3, tin, 'peito', 4, (0, 0, 1), irr=0)
        if metal: c = fr[2] + V3(0, -.010, 0); s.laje([(c[0] - .030, c[2] - .012), (c[0] - .012, c[2] - .030), (c[0] + .030, c[2] + .012), (c[0] + .012, c[2] + .030)], -c[1] + .010, -c[1] - .01, metal, 'peito', .008)
        for i in range(bolsas): c = lerp(fr[1], fr[3], (i + .2) / max(1, bolsas - .6)) + V3(0, -.012, -.01); s.casco([c + V3(x, y, z) for x, y, z in ((-.020, 0, .026), (.020, 0, .026), (-.022, 0, -.030), (.022, 0, -.030), (-.016, -.028, .018), (.016, -.028, .018), (-.018, -.030, -.026), (.018, -.030, -.026))], tin, 'peito')
    def gola(s, tin, friso=None, alto=.085, abre=.050, a0=38, a1=322, R=(.080, .082), n=9, pontas=0.):
        A = np.radians(np.linspace(a0, a1, n)); V = []
        for h, w in ((0, 0), (.55, .45), (1, 1)): V.append([s.nk + V3((R[0] + abre * w) * math.sin(a), .008 - (R[1] + abre * w) * math.cos(a), -.012 + alto * h * (.72 + .28 * math.sin((a - A[0]) / (A[-1] - A[0]) * math.pi)) + (pontas if h == 1 and i % 2 else 0)) for i, a in enumerate(A)])
        s._lamina(np.array(V), tin, {'peito': 1.}, .010, friso)
    def _lamina(s, G, tin, osso, esp, friso=None, larg=.011):
        """Folha a partir de grade [linha][coluna] de pontos; friso na última linha."""
        a, b = G.shape[:2]; V = G.reshape(-1, 3); F = np.array([t for i in range(a - 1) for j in range(b - 1) for p in (i * b + j,) for t in ((p, p + 1, p + b + 1), (p, p + b + 1, p + b))]); c = V.mean(0); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F = F[:, ::-1] if ((V[F].mean(1) - (s.eixo_ if hasattr(s, 'eixo_') else V3(0, c[1] + .0, c[2]))) * fn).sum() < 0 else F; vn = normais(V, F); m = len(V); e = {(t[i], t[(i + 1) % 3]) for t in F.tolist() for i in range(3)}; F2 = np.concatenate((F, F[:, ::-1] + m, np.array([t for x, y in e if (y, x) not in e for t in ((x, x + m, y + m), (x, y + m, y))]))); fio = np.array([(i / (a - 1), 2 * j / (b - 1) - 1) for i in range(a) for j in range(b)]); s.peca(np.vstack((V, V - vn * esp)), F2, tin, osso, np.tile(fio, (2, 1)))
        if friso: s.membro(G[-1], [larg] * b, friso, osso, 4, (0, 0, 1), irr=0)
    def gema(s, c, r, cor, osso, metal=None, n=(0, -1, 0)): metal and s.argola(c, n, r * .85, r * .7, r * .55, metal, osso, 6, Z); s.luz(c + V3(*n) * r * .2, (r, r * .7, r * 1.15) if abs(n[1]) > .5 else r, cor, osso, nu=6)
    def pelo(s, tin, R=.17, n=13, comp=.11, z=1.545, r=.034):   # gola de pele em gomos grandes
        for f in (1, 0):
            for i in range(n):
                a = (i + .5 * f) * T2 / n; d = V3(math.sin(a) * 1.25, -math.cos(a), 0); p = V3(0, -.085, z + .030 * (1 - f)) + d * (R * .50 + .035 * f); q = p + d * comp * .55 - Z * (.018 + .02 * f); t = p + d * comp * .85 - Z * (.075 + .03 * f); s.membro([p, q, t], [(r * .9, r * .7), (r * 1.1, r * .8), (.004, .004)], tin, 'peito' if abs(d[0]) < .7 else {'peito': .5, 'clavicula' + ('.L' if d[0] > 0 else '.R'): .5}, 5, Z, irr=.08)
    def emblema(s, f, T, c, k=1., osso='peito'):   # um desenho por tema, em relevo, na frente
        P = lambda *q: [c + V3(x * k, y, z * k) for x, y, z in q]
        if f == 'a': s.argola(c, (0, -1, 0), .030 * k, .018, .012 * k, T.O, osso, 8, Z); [s.membro(P((0, -.004, 0), (.036 * math.sin(a), -.004, .036 * math.cos(a))), [.006 * k] * 2, T.O, osso, 4) for a in np.arange(6) * T2 / 6]; s.pedra(c, (.012 * k, .014, .012 * k), T.O, osso, n=12)
        if f == 'b': s.casco(P((0, .006, .055), (-.030, .006, .005), (.030, .006, .005), (0, .006, -.050), (0, -.014, .0), (0, -.010, .035)), T.O, osso)
        if f == 'c': s.casco(P((-.030, .006, .030), (.030, .006, .030), (-.034, .006, .005), (.034, .006, .005), (-.014, .006, -.034), (.014, .006, -.034), (0, -.022, .012), (-.016, -.016, .026), (.016, -.016, .026), (0, -.014, -.030)), T.B, osso); [s.pedra(c + V3(sd * .013 * k, -.018, .008 * k), (.007 * k, .006, .009 * k), T.N, osso, n=9) for sd in (1, -1)]
        if f == 'd': s.gema(c, .030 * k, T.l or '#ff7a2c', osso, T.M2)
        if f == 'e': s.membro([c + V3(math.sin(a) * .040 * k, -.004, math.cos(a) * .040 * k) for a in np.linspace(.7, T2 - .7, 8)], [.004, .010, .014, .016, .016, .014, .010, .004], T.O, osso, 4, FR, irr=0); s.gema(c, .016 * k, T.l or '#8fd8ff', osso)
        if f == 'f': s.pedra(c, (.022 * k, .018, .022 * k), T.O, osso, n=16); [s.casco(P((math.sin(a - .22) * .026, .004, math.cos(a - .22) * .026), (math.sin(a + .22) * .026, .004, math.cos(a + .22) * .026), (math.sin(a) * (.058 if i % 2 else .046), .002, math.cos(a) * (.058 if i % 2 else .046)), (math.sin(a) * .032, -.010, math.cos(a) * .032)), T.O, osso) for i, a in enumerate(np.arange(8) * T2 / 8)]
    # ------------------------------------------------ saída
    def sai(s, raiz, px, junto=True):
        if s.nome not in ('rosto', 'capa'): s.tampa()
        for p in s.pec:
            if p.mat != 'luz': p.mat = 'mestre_'
        print('peças', len(s.pec), 'tri', sum(len(p.F) for p in s.pec), flush=True); d = assa('gente_' + s.nome, s.pec, px, None, 48); o = leve(d, s.pec, f'{raiz}/texturas/c', 92); o.name = o.data.name = s.nome
        from monta import vestir_; arm = esqueleto('Esqueleto', s.O); vestir_(o, arm); exportar(f'{raiz}/modelos/gente/{s.nome}.glb', [arm, o]); print('PRONTO', s.nome, 'tri', len(d['F']), flush=True)
from talhe_pecas import PECAS
if __name__ == '__main__':
    raiz, L = sys.argv[1], sys.argv[2]; px = int(sys.argv[3]) if len(sys.argv) > 3 else None; TMP = os.environ.get('TMPDIR', '/tmp'); L = list(PECAS) if L == 'todos' else L.split(',')
    if len(L) == 1: limpar(); n = L[0]; f, a = PECAS[n]; s = Gente(n); f(s, *a); s.sai(raiz, px or (1024 if n.startswith('peito') or n == 'rosto' else 512)); os._exit(0)
    fila, vivos = L[:], []
    while fila or vivos:
        while fila and len(vivos) < int(os.environ.get('NP', 4)): n = fila.pop(0); vivos.append((n, time.time(), subprocess.Popen([sys.executable, __file__, raiz, n] + sys.argv[3:], stdout=open(f'{TMP}/ta_{n}.log', 'w'), stderr=subprocess.STDOUT)))
        time.sleep(.2)
        for v in vivos[:]:
            if v[2].poll() is not None: vivos.remove(v); t = open(f'{TMP}/ta_{v[0]}.log').read(); p = [l for l in t.splitlines() if l.startswith('PRONTO')]; print(p[0] if p else 'FALHOU ' + v[0] + '\n' + '\n'.join(q[:300] for q in t.splitlines()[-7:]), round(time.time() - v[1]), 's', flush=True)
