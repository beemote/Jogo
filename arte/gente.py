"""Pessoas: corpo, roupas e armaduras modulares num esqueleto só + animações."""
from oficina import *
OMB, COT, PUL, MAO = (.215, .005, 1.425), (.345, .02, 1.18), (.445, -.035, .965), (.485, -.055, .875)
QDL, JOE, TOR, PON = (.105, 0, .94), (.13, -.015, .52), (.14, .025, .12), (.15, -.17, .045)
OSSOS = {
 'raiz': (None, (0, 0, 0), (0, 0, .2)), 'quadril': ('raiz', (0, 0, .93), (0, 0, 1.06)), 'coluna': ('quadril', (0, 0, 1.06), (0, 0, 1.24)),
 'peito': ('coluna', (0, 0, 1.24), (0, 0, 1.47)), 'cabeca': ('peito', (0, .005, 1.52), (0, 0, 1.85))}
for s, x in (('L', 1), ('R', -1)):
    m = lambda v: (v[0] * x, v[1], v[2])
    OSSOS |= {f'braco.{s}': ('peito', m(OMB), m(COT)), f'antebraco.{s}': (f'braco.{s}', m(COT), m(PUL)), f'mao.{s}': (f'antebraco.{s}', m(PUL), m(MAO)),
              f'arma.{s}': (f'mao.{s}', (MAO[0] * x, MAO[1] - .005, MAO[2] - .01), (MAO[0] * x, MAO[1] - .305, MAO[2] - .01)),
              f'coxa.{s}': ('quadril', m(QDL), m(JOE)), f'canela.{s}': (f'coxa.{s}', m(JOE), m(TOR)), f'pe.{s}': (f'canela.{s}', m(TOR), m(PON))}
OSSOS |= {'capa1': ('peito', (0, .13, 1.44), (0, .19, 1.05)), 'capa2': ('capa1', (0, .19, 1.05), (0, .26, .55)), 'saia.F': ('quadril', (0, -.12, .95), (0, -.16, .5)), 'saia.T': ('quadril', (0, .12, .95), (0, .17, .5))}

MATCOR.update({'#e0a07a': 'pele', '#f4efe6': 'luz', '#2b3a4a': 'luz', '#4a2c1a': 'cabelo', '#7a4a2a': 'couro', '#4e2e1c': 'couro', '#7d5236': 'couro', '#5a5f6b': 'malha', '#5e3c26': 'couro', '#54324a': 'couro', '#b9a78a': 'cabelo', '#3b2a20': 'couro', '#6b4a30': 'couro'})
PELE, PELE2 = '#e0a07a', '#c97f5e'
def rosto():
    p = Grupo(PELE, k=.008, res=.0105, dec=.3)
    p.elip((0, .005, 1.70), (.118, .132, .135), osso='cabeca').elip((0, -.03, 1.625), (.088, .098, .075), osso='cabeca')
    p.elip((0, -.075, 1.585), (.045, .04, .032), osso='cabeca')                                     # queixo
    p.cap((0, -.122, 1.70), (0, -.143, 1.664), .009, .0135, osso='cabeca', cor='#d98f6a')             # nariz
    p.esp('elip', (.118, .012, 1.68), (.018, .03, .04), osso='cabeca', cor=PELE2)
    p.esp('elip', (.066, -.088, 1.648), (.026, .02, .02), osso='cabeca', cor='#e0906c')
    p.cap((-.024, -.124, 1.618), (.024, -.124, 1.618), .0062, osso='cabeca', cor='#b9694f')             # boca
    p.cap((0, .01, 1.42), (0, .005, 1.60), .062, .058, osso='cabeca')
    p.esp('elip', (.047, -.122, 1.70), (.026, .016, .02), osso='cabeca', corta=True)
    ol = Grupo('#f4efe6', k=0, res=.006, dec=.35); ol.esp('elip', (.047, -.108, 1.70), (.026, .018, .021), osso='cabeca')
    ir = Grupo('#2b3a4a', k=0, res=.0045, dec=.4); ir.esp('elip', (.045, -.1235, 1.70), (.0125, .006, .016), osso='cabeca')
    so = Grupo('#4a2c1a', k=.004, res=.007, dec=.4); so.esp('cap', (.02, -.128, 1.732), (.078, -.108, 1.738), .0085, .006, osso='cabeca')
    return [p, ol, ir, so]
def cabelo(tipo, cor):
    g = Grupo(cor, k=.02, res=.013, dec=.32, mat='cabelo'); c2 = hexa(cor) * 1.25; c3 = hexa(cor) * .75
    def mecha(a, b, r1, r2, c=None): g.cap(a, b, r1, r2, osso='cabeca', cor=c)
    g.k = .009; g.elip((0, .03, 1.735), (.128, .133, .120), osso='cabeca').elip((0, -.115, 1.655), (.088, .07, .085), osso='cabeca', corta=True)
    if tipo == 'curto':
        for i, x in enumerate((-.10, -.065, -.025, .02, .06, .10)): mecha((x * .6, .0, 1.845), (x * 1.25 + .02, -.142 + abs(x) * .45, 1.775 + .02 * (i % 2)), .036, .008, c2 if i % 2 else None)
        for i in range(7): a = i * .9 + .4; mecha((math.sin(a) * .05, .02 + math.cos(a) * .05, 1.83), (math.sin(a) * .13, .03 + math.cos(a) * .13, 1.875 - .02 * (i % 3)), .038, .006, c2 if i % 2 else c3)
        for x in (-1, 1): mecha((x * .105, -.02, 1.77), (x * .125, -.05, 1.66), .032, .012, c3)
        for i in range(5): a = (i - 2) * .5; mecha((math.sin(a) * .1, .09, 1.78), (math.sin(a) * .125, .115 + .03 * math.cos(a), 1.60), .045, .018, c3 if i % 2 else None)
        mecha((0, .02, 1.85), (.05, .10, 1.90), .04, .012, c2)
    if tipo == 'longo':
        for i, x in enumerate((-.085, -.035, .03, .08)): mecha((x * .5, -.02, 1.85), (x * 1.35, -.118 + abs(x) * .45, 1.765), .042, .02, c2 if i % 2 else None)
        for x in (-1, 1): mecha((x * .115, -.01, 1.77), (x * .135, -.055, 1.50), .036, .018, c2)
        for i in range(5): a = (i - 2) * .48; mecha((math.sin(a) * .11, .08, 1.75), (math.sin(a) * .14, .13, 1.40 - .04 * math.cos(a)), .055, .022, c3 if i % 2 else None)
    if tipo == 'coque':
        for x in (-1, 1): mecha((0, -.08, 1.85), (x * .12, -.05, 1.73), .035, .02, c2)
        g.elip((0, .10, 1.875), (.062, .062, .056), osso='cabeca', cor=c2); g.toro((0, .075, 1.84), .035, .016, R=rot(-40), osso='cabeca', cor='#c89b3c')
    return [g]
def barba(cor):
    g = Grupo(cor, k=.016, res=.011, dec=.32, mat='cabelo')
    for x in (-.075, -.04, 0, .04, .075): g.cap((x, -.085 + abs(x) * .5, 1.625), (x * .6, -.115 + abs(x) * .3, 1.515 + abs(x) * .6), .034, .014, osso='cabeca', cor=hexa(cor) * (1.2 if abs(x) == .04 else 1))
    g.esp('cap', (.004, -.142, 1.635), (.06, -.118, 1.615), .015, .008, osso='cabeca'); g.esp('cap', (.11, -.01, 1.69), (.085, -.05, 1.61), .018, .026, osso='cabeca')
    g.elip((0, -.14, 1.609), (.028, .03, .009), osso='cabeca', corta=True)
    return [g]

def maos(cor, r=.0, metal=0., nivel=0.):
    g = Grupo(cor, k=.012, res=.0105, dec=.32, metal=metal, nivel=nivel)
    g.esp('caixa', (.478, -.052, .885), (.029 + r, .042 + r, .05 + r), .022, R=rot(0, -18, 0), osso='mao.L')
    for i in range(4):
        y = -.088 + i * .024; g.esp('cap', (.497, y, .845), (.470, y, .822), .0155 + r * .6, osso='mao.L'); g.esp('cap', (.470, y, .822), (.448, y, .842), .0145 + r * .6, osso='mao.L')
    g.esp('cap', (.470, -.095, .90), (.446, -.10, .852), .0165 + r * .6, osso='mao.L')
    g.esp('cap', (.43, -.027, .995), (.468, -.045, .92), .033 + r, .032 + r, osso='mao.L')
    return g
def bracos(g, r1, r2, r3, cor=None, ate=1.):
    p = tuple(np.array(COT) + (np.array(PUL) - np.array(COT)) * ate)
    g.esp('cap', OMB, COT, r1, r2, osso='braco.L', cor=cor); g.esp('cap', COT, p, r2, r3, osso='antebraco.L', cor=cor)
def tronco(g, f=1., cor=None):
    g.elip((0, 0, 1.335), (.178 * f, .118 * f, .155 * f), osso='peito', cor=cor).elip((0, .005, 1.14), (.14 * f, .10 * f, .13 * f), osso='coluna', cor=cor).elip((0, 0, .97), (.148 * f, .108 * f, .105 * f), osso='quadril', cor=cor)
    g.esp('elip', (.075, -.055, 1.355), (.085 * f, .068 * f, .07 * f), osso='peito', cor=cor); g.esp('elip', (.2, .005, 1.42), (.068 * f, .068 * f, .066 * f), osso='braco.L', cor=cor)
def pernas(g, r1, r2, r3, cor=None):
    g.esp('cap', QDL, JOE, r1, r2, osso='coxa.L', cor=cor); g.esp('cap', JOE, TOR, r2, r3, osso='canela.L', cor=cor); g.elip((0, .005, .94), (.15, .108, .09), osso='quadril', cor=cor)
def botas(g, r, alto=.36, cor=None):
    z = np.array(TOR) + (np.array(JOE) - np.array(TOR)) * ((alto - .12) / .4)
    g.esp('cap', tuple(z), (.14, .025, .10), r * 1.12, r * .92, osso='canela.L', cor=cor)
    g.esp('cap', (.14, .035, .058), (.152, -.115, .05), r * .92, r * .86, osso='pe.L', cor=cor)
def saia(g, z0, z1, r0, r1, n=14, esp_=.014, abre=.0, cor=None, frente=1., ry=.8):
    """Saia de tiras que se fundem: acompanha as pernas."""
    for i in range(n):
        a = (i + .5) * 2 * math.pi / n; x, y = math.sin(a), -math.cos(a)
        if abre and y < 0 and abs(x) < abre: continue
        o = 'saia.F' if y < -.35 else 'saia.T' if y > .35 else ('coxa.L' if x > 0 else 'coxa.R')
        w = math.pi * r0 / n * 1.15; on = 1 + .07 * (i % 2)
        g.cap((x * r0, y * r0 * ry, z0), (x * r1 * on, y * r1 * ry * on, z1 - .0), w * .62, math.pi * r1 / n * .95, osso=o, cor=cor, amassa=None)
        g.cap((x * r0, y * r0 * ry, z0 + .02), (x * (r0 * .8 + r1 * .2), y * ry * (r0 * .8 + r1 * .2), z0 - .1), w * .7, osso='quadril', cor=cor)

COURO, COUROE, FERRO, LATAO, LINHO = '#7a4a2a', '#4e2e1c', '#8f99a6', '#c9983e', '#d9c8a4'
def cinto(cor=COUROE, f=1., fiv=LATAO):
    g = Grupo(cor, k=.004, res=.012, dec=.35); g.toro((0, 0, 1.035), .148 * f, .024, osso='quadril', achata=(1, .76)); 
    g.caixa((.13 * f, -.055, .985), (.035, .03, .045), .012, osso='quadril', cor=COURO)
    m = Grupo(fiv, k=0, metal=.8, res=.0095, dec=.4); m.caixa((0, -.128 * f, 1.035), (.036, .014, .032), .008, osso='quadril'); m.caixa((0, -.146 * f, 1.035), (.02, .02, .017), .002, osso='quadril', corta=True)
    return [g, m]

# ---- roupa simples
def peito_nu():
    t = Grupo(LINHO, k=.035, res=.015, dec=.3); tronco(t, 1.04); bracos(t, .066, .058, .06, ate=.35); saia(t, 1.0, .80, .15, .185, 12)
    s = Grupo(PELE, k=.02, res=.013, dec=.3); s.esp('cap', COT, PUL, .046, .036, osso='antebraco.L')
    v = Grupo('#7d5236', k=.012, res=.0125, dec=.3); v.elip((0, 0, 1.33), (.222, .172, .195), osso='peito').elip((0, .004, 1.12), (.188, .152, .15), osso='coluna').esp('elip', (.076, -.07, 1.35), (.11, .10, .10), osso='peito')
    v.caixa((0, -.2, 1.25), (.05, .19, .4), 0, osso='peito', corta=True); v.cap((0, -.02, 1.42), (0, -.02, 1.7), .10, osso='peito', corta=True); v.esp('elip', (.275, .0, 1.37), (.075, .15, .12), osso='peito', corta=True)
    for z in (1.33, 1.24, 1.15): v.cap((-.062, -.182, z), (.062, -.182, z - .0), .010, osso='peito', cor='#d3b27a')
    t.esp('toro', (.378, .006, 1.115), .052, .013, R=rot(0, 28, 0), osso='antebraco.L', cor='#b59a6a')
    return [t, s, v, maos(PELE)] + cinto()
def pes_nu():
    c = Grupo('#5d5346', k=.03, res=.015, dec=.3); pernas(c, .086, .062, .055)
    b = Grupo('#5e3c26', k=.025, res=.0125, dec=.32); botas(b, .058, .27); b.esp('cap', (.139, .02, .275), (.139, .02, .30), .073, .07, osso='canela.L', cor='#8a6040')
    return [c, b]
# ---- placa
def peito_placa():
    m = Grupo('#5a5f6b', k=.03, res=.015, dec=.3); tronco(m, 1.0); bracos(m, .062, .054, .046)                 # malha de aço por baixo
    a = Grupo(FERRO, k=.012, metal=.9, res=.0125, dec=.3)
    a.elip((0, -.012, 1.34), (.205, .15, .165), osso='peito').esp('elip', (.082, -.075, 1.36), (.095, .082, .085), osso='peito')
    a.elip((0, 0, 1.15), (.163, .125, .10), osso='coluna', cor='#7c8693')
    a.caixa((0, 0, 1.58), (.3, .3, .11), 0, osso='peito', corta=True); a.cap((0, .0, 1.4), (0, 0, 1.6), .082, osso='peito', corta=True)
    for i, z in enumerate((.985, .915, .845)):
        a.toro((0, 0, z), .160 + i * .017, .030, osso='quadril', achata=(1, .80), cor='#7c8693' if i % 2 else None)
    for i, (z, r) in enumerate(((1.475, .098), (1.425, .108), (1.37, .094))):                                          # ombreiras em camadas
        a.esp('elip', (.248 + i * .018, .0, z), (r, r * 1.05, r * .62), R=rot(0, 32 + i * 6, 0), osso='braco.L', cor='#a9b3bf' if i == 0 else None)
    a.esp('cap', (.362, .012, 1.145), (.438, -.03, .985), .062, .056, osso='antebraco.L'); a.esp('elip', (.35, .035, 1.18), (.062, .062, .058), osso='antebraco.L', cor='#a9b3bf')
    o = Grupo(LATAO, k=.004, metal=.85, nivel=1., res=.0105, dec=.35)
    o.toro((0, .0, 1.468), .098, .013, osso='peito', achata=(1, .92)); o.cap((0, -.168, 1.44), (0, -.165, 1.24), .012, osso='peito'); o.elip((0, -.17, 1.365), (.036, .018, .046), osso='peito')
    o.esp('toro', (.262, 0, 1.452), .098, .0115, R=rot(0, 34, 0), osso='braco.L'); o.esp('toro', (.437, -.028, .992), .056, .011, R=rot(0, 28, 0), osso='antebraco.L')
    o.toro((0, 0, .805), .197, .012, osso='quadril', achata=(1, .80))
    c = Grupo('#8e2f2a', k=.02, res=.015, dec=.3); saia(c, .86, .60, .165, .215, 14, abre=.55)
    return [m, a, o, c, maos('#7c8693', .007, metal=.85)] + cinto('#3b2a20', 1.1)
def pes_placa():
    c = Grupo('#4b4650', k=.03, res=.015, dec=.3); pernas(c, .086, .064, .055)
    a = Grupo(FERRO, k=.01, metal=.9, res=.0125, dec=.3); a.esp('cap', (.112, -.012, .85), (.127, -.022, .60), .094, .078, osso='coxa.L'); a.esp('cap', (.132, -.012, .45), (.14, .02, .14), .077, .062, osso='canela.L')
    botas(a, .068, .2, cor='#7c8693')
    a.esp('elip', (.131, -.05, .525), (.068, .056, .07), osso='canela.L', cor='#a9b3bf')
    o = Grupo(LATAO, k=.003, metal=.85, nivel=1., res=.0105, dec=.35); o.esp('toro', (.1335, -.006, .445), .076, .011, osso='canela.L'); o.esp('cap', (.133, -.085, .43), (.142, -.045, .16), .009, osso='canela.L'); o.esp('elip', (.131, -.103, .53), (.022, .012, .028), osso='canela.L')
    return [c, a, o]
def cabeca_placa():
    a = Grupo(FERRO, k=.01, metal=.9, res=.0115, dec=.3); a.elip((0, .005, 1.725), (.152, .168, .165), osso='cabeca').cap((0, .01, 1.68), (0, .02, 1.585), .150, .135, osso='cabeca')
    a.elip((0, .01, 1.70), (.128, .142, .145), osso='cabeca', corta=True); a.cap((0, 0, 1.66), (0, .0, 1.45), .118, osso='cabeca', corta=True)
    a.caixa((0, -.15, 1.715), (.098, .1, .019), .006, osso='cabeca', corta=True); a.caixa((0, -.15, 1.62), (.02, .1, .10), .006, osso='cabeca', corta=True)
    a.caixa((0, 0, 1.49), (.3, .3, .055), .0, osso='cabeca', corta=True)
    o = Grupo(LATAO, k=.004, metal=.85, nivel=1., res=.0105, dec=.35); o.toro((0, .006, 1.77), .150, .013, R=rot(4), osso='cabeca', achata=(1, 1.09)); o.cap((0, -.165, 1.77), (0, -.17, 1.70), .012, .008, osso='cabeca'); o.cap((0, -.13, 1.85), (0, .13, 1.87), .016, osso='cabeca'); o.elip((0, -.02, 1.89), (.018, .13, .03), osso='cabeca')
    c = Grupo('#8e2f2a', k=.02, res=.014, dec=.3)
    for i in range(7): t = i / 6; c.cap((0, -.09 + .19 * t, 1.90 + .03 * math.sin(t * 3)), (0, -.02 + .32 * t, 2.02 - .26 * t * t), .026, .03 * (1 - .4 * t), osso='cabeca', cor=hexa('#8e2f2a') * (1.25 if i % 2 else 1))
    return [a, o, c]
# ---- couro
def peito_couro():
    m = Grupo('#4d5a3c', k=.03, res=.015, dec=.3); tronco(m, 1.0); bracos(m, .062, .054, .046)
    a = Grupo(COURO, k=.014, res=.0125, dec=.3); a.elip((0, -.008, 1.33), (.194, .136, .16), osso='peito').esp('elip', (.078, -.065, 1.35), (.088, .076, .078), osso='peito').elip((0, 0, 1.13), (.158, .118, .13), osso='coluna', cor='#6b3f24')
    a.cap((0, .0, 1.41), (0, 0, 1.6), .085, osso='peito', corta=True)
    for i, z in enumerate((1.45, 1.395)): a.esp('elip', (.244 + i * .022, 0, z), (.088 - i * .006, .09 - i * .004, .046), R=rot(0, 36, 0), osso='braco.L', cor='#8d5833' if i == 0 else None)
    a.esp('cap', (.365, .008, 1.13), (.437, -.03, .99), .056, .05, osso='antebraco.L')
    for i in range(9):
        an = (i - 4) * .33; x, y = math.sin(an), -math.cos(an)
        for s in (1, -1): a.cap((x * .155, y * .125 * s, .985), (x * .195, y * .165 * s, .80), .036, .032, osso='saia.F' if s > 0 else 'saia.T', cor='#8d5833' if i % 2 else None)
    t = Grupo(COUROE, k=.003, res=.011, dec=.35); t.cap((-.17, -.10, 1.44), (.13, -.125, 1.06), .018, osso='peito'); t.cap((-.17, .10, 1.44), (.13, .115, 1.06), .018, osso='peito')
    for z in (1.10, 1.03): t.esp('toro', (.385 + (1.1 - z) * .45, -.002 - (1.1 - z) * .2, z), .054, .009, R=rot(0, 28, 0), osso='antebraco.L')
    o = Grupo(LATAO, k=.003, metal=.8, nivel=1., res=.0095, dec=.4); o.elip((-.02, -.15, 1.25), (.024, .014, .024), osso='peito'); o.esp('elip', (.29, -.055, 1.455), (.017, .014, .017), osso='braco.L'); o.esp('elip', (.292, .055, 1.455), (.017, .014, .017), osso='braco.L')
    p = Grupo('#b9a78a', k=.02, res=.014, dec=.3)
    for i in range(10): an = i * .628; p.cap((math.sin(an) * .11, math.cos(an) * .10, 1.49), (math.sin(an) * .20, math.cos(an) * .165, 1.44), .045, .022, osso='peito', cor=hexa('#b9a78a') * (1.12 if i % 2 else .9))
    return [m, a, t, o, p, maos('#4e2e1c', .004)] + cinto()
def pes_couro():
    c = Grupo('#4a4034', k=.03, res=.015, dec=.3); pernas(c, .086, .063, .055)
    b = Grupo(COURO, k=.014, res=.012, dec=.3); botas(b, .063, .42); b.esp('cap', (.133, -.008, .435), (.132, -.01, .47), .088, .084, osso='canela.L', cor='#8d5833'); b.esp('elip', (.131, -.045, .54), (.058, .046, .06), osso='canela.L', cor='#6b3f24')
    t = Grupo(COUROE, k=.003, res=.011, dec=.35)
    for z in (.36, .27, .18): t.esp('toro', (.1365, .003, z), .066, .0085, osso='canela.L')
    o = Grupo(LATAO, k=.0, metal=.8, nivel=1., res=.0095, dec=.4); o.esp('elip', (.137, -.066, .36), (.015, .012, .015), osso='canela.L'); o.esp('elip', (.138, -.062, .27), (.015, .012, .015), osso='canela.L')
    return [c, b, t, o]
def cabeca_couro():
    c = Grupo('#4d5a3c', k=.02, res=.0125, dec=.3); c.elip((0, .02, 1.72), (.155, .168, .168), osso='cabeca').cap((0, .09, 1.84), (0, .24, 1.80), .08, .022, osso='cabeca')
    c.cap((0, .02, 1.66), (0, .015, 1.52), .150, .165, osso='cabeca'); c.elip((0, .02, 1.47), (.205, .165, .06), osso='peito')
    c.elip((0, -.09, 1.685), (.105, .16, .135), osso='cabeca', corta=True); c.elip((0, .01, 1.69), (.132, .142, .145), osso='cabeca', corta=True); c.cap((0, 0, 1.65), (0, 0, 1.3), .118, osso='cabeca', corta=True)
    b = Grupo('#6f7d52', k=.004, res=.0105, dec=.35)
    for i in range(13): 
        a, e = [(-1.25 + (i + j) * .2083 * .98) for j in (0, 1)]
        b.cap((math.sin(a) * .115, -.118 - .012 * math.cos(a), 1.688 + math.cos(a) * .145), (math.sin(e) * .115, -.118 - .012 * math.cos(e), 1.688 + math.cos(e) * .145), .012, osso='cabeca')
    o = Grupo(LATAO, k=0, metal=.8, nivel=1., res=.0095, dec=.4); o.elip((0, -.158, 1.492), (.03, .016, .03), osso='peito')
    return [c, b, o]
# ---- pano (mago)
AZUL, AZULE = '#34507f', '#22365c'
def peito_pano():
    m = Grupo(AZUL, k=.03, res=.015, dec=.3); tronco(m, 1.07); bracos(m, .07, .066, .070, ate=.35)
    m.esp('cap', (.375, .005, 1.12), (.452, -.03, .955), .064, .098, osso='antebraco.L'); m.esp('cap', (.44, -.034, .975), (.462, -.04, .92), .04, .075, osso='antebraco.L', corta=True)
    saia(m, 1.0, .22, .155, .27, 16, abre=.0)
    f = Grupo(LINHO, k=.012, res=.0125, dec=.32); f.caixa((0, -.135, 1.2), (.058, .03, .24), .01, osso='peito', R=rot(-3)); f.caixa((0, -.185, .73), (.062, .028, .28), .01, osso='saia.F', R=rot(-10))
    s = Grupo(AZULE, k=.02, res=.0135, dec=.3); s.elip((0, .005, 1.455), (.218, .152, .062), osso='peito').esp('elip', (.215, 0, 1.44), (.095, .092, .06), R=rot(0, 30, 0), osso='braco.L'); s.cap((0, 0, 1.44), (0, 0, 1.6), .078, osso='peito', corta=True)
    for a in (-1, 1): s.cap((a * .075, -.13, 1.44), (a * .078, -.165, 1.05), .03, .026, osso='peito'); s.cap((a * .085, -.155, 1.02), (a * .11, -.225, .30), .028, .034, osso='saia.F')
    o = Grupo('#d3a648', k=.003, metal=.7, nivel=1., res=.0105, dec=.35); o.toro((0, 0, 1.468), .094, .0125, osso='peito', achata=(1, .92)); o.esp('toro', (.453, -.032, .952), .097, .011, R=rot(0, 25, 0), osso='antebraco.L')
    o.esp('toro', (.232, 0, 1.422), .092, .01, R=rot(0, 32, 0), osso='braco.L'); o.caixa((0, -.228, .50), (.062, .012, .013), .004, osso='saia.F')
    g = Grupo('#59d6e8', k=0, brilho=.8, nivel=.0, res=.009, dec=.4); g.elip((0, -.172, 1.40), (.022, .014, .03), osso='peito')
    q = Grupo('#8b2f55', k=.012, res=.013, dec=.32); q.toro((0, 0, 1.055), .152, .032, osso='quadril', achata=(1, .8)); q.cap((.09, -.125, 1.05), (.12, -.20, .72), .024, .034, osso='saia.F')
    return [m, f, s, o, g, q, maos(PELE)]
def pes_pano():
    c = Grupo('#3a3550', k=.03, res=.015, dec=.3); pernas(c, .082, .06, .05)
    b = Grupo('#54324a', k=.02, res=.012, dec=.32); botas(b, .058, .24); b.esp('cap', (.152, -.13, .05), (.154, -.20, .085), .04, .016, osso='pe.L')
    o = Grupo('#d3a648', k=0, metal=.7, nivel=1., res=.0105, dec=.35); o.esp('toro', (.139, .016, .245), .066, .0105, osso='canela.L')
    return [c, b, o]
def cabeca_pano():
    c = Grupo(AZUL, k=.018, res=.0125, dec=.3); c.toro((0, .0, 1.80), .165, .018, R=rot(-6), osso='cabeca'); c.elip((0, .0, 1.80), (.285, .285, .022), R=rot(-8, 5), osso='cabeca')
    c.cap((0, .01, 1.81), (0, .035, 1.96), .142, .09, osso='cabeca').cap((0, .035, 1.96), (.02, .10, 2.10), .088, .05, osso='cabeca').cap((.02, .10, 2.10), (.05, .23, 2.11), .05, .018, osso='cabeca')
    c.elip((0, .01, 1.70), (.13, .142, .15), osso='cabeca', corta=True)
    f = Grupo('#8b2f55', k=.004, res=.011, dec=.35); f.toro((0, .012, 1.835), .142, .022, R=rot(-6), osso='cabeca')
    o = Grupo('#d3a648', k=.002, metal=.7, nivel=1., res=.0095, dec=.4); o.toro((0, -.158, 1.845), .024, .009, R=rot(80), osso='cabeca'); o.toro((0, 0, 1.80), .283, .0105, R=rot(-8, 5), osso='cabeca')
    return [c, f, o]
def capa(cor='#7c2b2b'):
    g = Grupo(cor, k=.022, res=.016, dec=.3)
    for i in range(9):
        a = (i - 4) / 4; on = .018 * (i % 2)
        g.cap((a * .16, .105 - abs(a) * .03, 1.465), (a * .20, .165 + on, 1.05), .026, .030, osso='capa1', cor=hexa(cor) * (1.1 if i % 2 else .92)); g.cap((a * .20, .165 + on, 1.05), (a * .27, .23 + on * 2, .42 + .03 * abs(a)), .030, .040, osso='capa2', cor=hexa(cor) * (1.1 if i % 2 else .92))
    o = Grupo(LATAO, k=0, metal=.8, nivel=1., res=.0105, dec=.4); o.esp('elip', (.155, -.05, 1.475), (.028, .02, .028), osso='peito')
    return [g, o]
def mascara():
    g = Grupo('#6d2222', k=.012, res=.0115, dec=.32); g.elip((0, -.045, 1.625), (.112, .115, .075), osso='cabeca').cap((0, .02, 1.60), (0, .02, 1.50), .115, .135, osso='cabeca'); g.elip((0, .02, 1.735), (.142, .150, .135), osso='cabeca', cor='#3a2a28'); g.elip((0, -.12, 1.705), (.10, .09, .042), osso='cabeca', corta=True); g.elip((0, .01, 1.68), (.112, .124, .12), osso='cabeca', corta=True)
    return [g]
def avental():
    g = Grupo('#6b4a30', k=.01, res=.0135, dec=.3); g.caixa((0, -.135, 1.22), (.11, .022, .17), .012, osso='peito'); g.caixa((0, -.165, .84), (.16, .02, .22), .012, osso='saia.F', R=rot(-7)); g.toro((0, 0, 1.05), .155, .014, osso='quadril', achata=(1, .82))
    return [g]

PECAS = dict(rosto=rosto, cabelo_curto=lambda: cabelo('curto', '#5a341c'), cabelo_longo=lambda: cabelo('longo', '#8c3f1e'), cabelo_coque=lambda: cabelo('coque', '#c9a25a'), barba=lambda: barba('#5a341c'),
    peito_nu=peito_nu, pes_nu=pes_nu, peito_placa=peito_placa, pes_placa=pes_placa, cabeca_placa=cabeca_placa, peito_couro=peito_couro, pes_couro=pes_couro, cabeca_couro=cabeca_couro,
    peito_pano=peito_pano, pes_pano=pes_pano, cabeca_pano=cabeca_pano, capa=capa, mascara=mascara, avental=avental)

if __name__ == '__main__':
    import pickle
    q = sys.argv[1]                                                   # pasta de trabalho
    TAM = dict(rosto=512, barba=256, capa=512, mascara=512, avental=512, pes_nu=512, pes_pano=512, cabelo_curto=512, cabelo_longo=512, cabelo_coque=512)
    for n in sys.argv[2].split(','):
        limpar(); G = PECAS[n](); d = pintar(esculpir(n, G), G, TAM.get(n, 1024)); pickle.dump(d, open(f'{q}/{n}.pk', 'wb')); print(n, len(d['F']), flush=True)
    os._exit(0)
