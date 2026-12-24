class_name Estudo
## Vinte desenhos tirados do segundo estudo de vídeos: um por vídeo, em tamanho de combate.
## Servem ao botão X (sup_7 a sup_26, em Golpes) e às habilidades comuns, pelo nome com "n_" na frente em Desenho.DES.
## S: habilidade; t: cores do elemento; r: raio (nos que vão à frente, alcance); a: quadro do impacto. Com a = 0 não há preparo.
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func D(an: float) -> Vector3: return Vector3(sin(an), 0, cos(an))
static func _ate(S: Supremo, f: float) -> void: S.F1 = maxf(S.F1, f)
## desenho em pé, sempre virado para a câmera
static func _emblema(S: Supremo, mapa: String, pal: String, a: float, b: float, cur: Dictionary, o := {}) -> void:
	S.c("marca", "pe", pal, a, b, {"mapa": mapa, "forca": 1.3, "opaco": 0.25}.merged(o, true), {"fn": _vira}.merged(cur))
static func _vira(n: Node3D, _f: float) -> void:
	var c := n.get_viewport().get_camera_3d(); if c: n.global_basis = c.global_basis
static func _lanca(S: Supremo, pal: String, a: float, b: float, de: Vector3, ate: Vector3, gros: float, comp: float) -> void:   ## lança escura de fio aceso que desce, crava e fica
	var g := Node3D.new(); var d := (ate - de).normalized(); S._poe(g, a - 5, b, {}, {"pos": [[a - 5, de], [a, ate]]}); var rb := Basis(Quaternion(Vector3.UP, -d)).get_euler()
	S.c("esfera", Pecas.efeito("espinho"), pal, a - 5, b, {"pai": g, "rot": rb + V(0, 0, 0), "esc": V(gros * 1.7, comp, gros * 1.7), "pos": -d * 0.1, "preto": 1.0, "borda": 2.4, "fb": 1.4, "teia": 0.12, "filete": 0.08, "turb": 0.0, "forca": 1.3}, {"come": [[a, 0.0], [b - 9, 0.0], [b, 1.0]]})
	S.raio(pal, a - 5, a + 9, de, ate, gros * 0.42, {"ritmo": 0.0, "forca": 0.8}, {"alfa": [[a - 5, 0], [a, 1], [a + 9, 0]]}); S.c("halo", "pe", pal, a, b, {"pos": ate + V(0, 0.4, 0), "duro": 2.2, "forca": 0.5}, {"esc": [[a, gros * 6], [b, gros * 4]], "alfa": [[a, 1], [b, 0]]})

# 1. aros de fogo fecham e o chão vira uma coroa de rochas em brasa
static func n_coroa(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void:
	_ate(S, a + 40)
	if a > 2: for k in 3: Supremas._corte(S, k * 2.0, a - k, V(0, 0.5 + 0.25 * k, 0), V(0.08 - 0.08 * k, k * 2.1, 0.06), r * (1.05 - 0.2 * k), 0.16, {"pal": t[k % 2], "arco": 0.8, "g0": 0.33 * k, "volta": 1.6, "fio": 1.3, "f": 1.4, "tubo": 0.02})
	for k in 14:
		var an := k * TAU / 14.0 + 0.1 * sin(k * 5.0); var q := 0.92 if k % 2 == 0 else 0.68; var e := clampf(r * 0.34, 0.7, 1.7) * (0.75 + 0.45 * fmod(k * 0.618, 1.0)); var d := D(an)
		Desenho.solido(S, "espinho", h.get("el", "fogo"), a + (k % 3), a + 34 + k % 5, d * r * q, e, V(d.z * 0.75, k * 1.7, -d.x * 0.75), 0.34)
	S.p(70, 3, t[1], a, a + 24, {"pos": V(0, 0.1, 0), "forma": 2, "area": V(r * 0.85, 0.2, r * 0.85), "vel": 4.0, "abre": 0.15, "vida": 13, "atraso": 9, "tam": 0.55, "tam2": 0.15, "forca": 1.0, "opaco": 0.5})
	Desenho.raizes(S, t[1], a, a + 38, r * 0.9, 7); Desenho.aro(S, t[1], a, 17, r * 1.05); Desenho.halo(S, t[0], a, 10, V(0, 0.8, 0), r * 0.9, 0.5); Desenho.fag(S, t[0], 90, a, 20, V(0, 0.5, 0), r * 0.4, 7.0); Desenho.fumo(S, t[2], 20, a + 4, 28, r * 0.7, 1.2, {"grav": 1.0, "opaco": 0.4}); Desenho.luz(S, t, a, 34, r, 5.0)

# 2. mira no alvo, sete focos em arco disparam para o meio e abre uma esfera
static func n_mira(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 32); var c := V(0, 1.0, 0); Desenho.selo(S, t[0], 0, a + 26, r, "tecno", 1.2)
	if a > 2: S.c("marca", "chao", "rubi", 0, a + 2, {"mapa": "mira", "pos": V(0, 0.10, 0), "gira": -1.2, "forca": 1.4}, {"esc": [[0, r * 1.5], [5, r * 0.62], [a, r * 0.42]], "alfa": [[0, 0], [2, 1], [a + 2, 0]]})
	for k in 7:
		var an := (k - 3) * 0.42; var p := V(sin(an) * r * 0.95, 1.1 + cos(an) * 1.9, 0.0).rotated(Vector3.UP, 0.6); var i := minf(k * 0.7, maxf(a - 4, 0)); var fim := a + 5.0
		S.c("moldura", "caixa", t[k % 2], i, fim, {"pos": p, "linha": 0.12, "vidro": 0.35, "canto": 0.9, "forca": 1.3}, {"esc": [[i, 0.05], [i + 3, 0.40], [a, 0.34], [fim, 0.02]], "rot": [[i, V(0, 0, 0)], [fim, V(1.5, 3.0, 0.5)]]})
		S.c("halo", "pe", t[0], i, fim, {"pos": p, "duro": 2.4, "forca": 0.5}, {"esc": [[i, 0.2], [a, 0.9], [fim, 0.1]]}); S.raio(t[1], maxf(a - 4, 0), a + 7, p, c, 0.05, {"ritmo": 0.0, "forca": 1.4}, {"alfa": [[a - 4, 0.3], [a, 1], [a + 7, 0]]})
	S.c("esfera", "bola", t[0], a, a + 24, {"pos": c, "borda": 2.6, "fb": 1.4, "teia": 0.3, "filete": 0.3, "rep": Vector2(5, 3), "preto": 0.7, "turb": 0.1, "forca": 1.0, "opaco": 0.4}, {"esc": [[a, 0.2], [a + 5, r * 0.52], [a + 24, r * 0.6]], "come": [[a, 0], [a + 9, 0.1], [a + 24, 1]]})
	for k in 2: Desenho.aro(S, t[1], a + k * 3, 19, r * (1.0 - 0.25 * k), {"pos": V(0, 0.1 + 0.9 * k, 0), "larg": 0.1})
	Desenho.halo(S, t[0], a, 9, c, r * 0.8, 0.7); Desenho.raia(S, t[1], a, 10, c, r * 0.8); S.p(70, 7, t[0], a, a + 26, {"pos": c, "area": Vector3.ONE * 0.5, "radial": 1.0, "vel": r * 2.4, "freio": 2.0, "vida": 22, "tam": 0.11, "tam2": 0.04, "forca": 1.2, "grav": -3.0}); Desenho.luz(S, t, a, 22, r, 5.0)

# 3. lança de gelo com cabeça de fera cruza o ar e ergue cristais gigantes
static func n_dragao(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 42); Desenho.piso(S, t[1], 0, a + 36, r, 0.45, {"fibra": 0.4})
	if a > 2:
		var g := Node3D.new(); var de := V(0, 3.4, -7.5); S._poe(g, 0, a + 1, {"rot": V(0.40, 0, 0)}, {"pos": [[0, de], [4, de + V(0, 0.4, 0.2)], [a, V(0, 0.2, -0.4)]]})
		var tmp := Pecas.cena("cabeca_serpente").instantiate(); var mc: Mesh = Pecas._acha(tmp).mesh; tmp.free(); S.c("tubo", mc, t[0], 0, a + 1, {"pai": g, "modo": 1, "compr": 7.0, "opaco": 0.9, "forca": 1.3, "ini": -1.0, "fim": 2.0}, {"esc": [[0, 0.3], [4, 1.15], [a, 1.3]]})
		S.c("esfera", Pecas.efeito("espinho"), t[0], 0, a + 1, {"pai": g, "rot": V(-PI / 2, 0, 0), "borda": 1.3, "fb": 0.9, "teia": 0.4, "preto": 0.5, "turb": 0.0}, {"esc": [[0, V(0.2, 0.5, 0.2)], [4, V(0.42, 2.6, 0.42)]]})
		S.p(70, 2, t[2], 0, a + 8, {"pai": g, "area": V(0.4, 0.4, 0.8), "dir": V(0, 0, -1), "vel": 4.0, "abre": 0.3, "vida": 11, "laco": true, "tam": 0.5, "tam2": 1.2, "forca": 0.8, "opaco": 0.4}, {"alfa": [[0, 0], [4, 1], [a, 1], [a + 8, 0]]}); Desenho.halo(S, t[0], 1, 7, de + V(0, 0.4, 0.2), 1.6, 0.8)
	for k in 11:
		var an := k * 2.4; var q := 0.10 + 0.55 * sqrt(k / 11.0); var d := D(an); var e := r * (0.62 - 0.34 * q) * (0.85 + 0.3 * fmod(k * 0.618, 1.0)); Desenho.cristal(S, t[0] if t[0] != "gelo" else "agua", a + int(q * 5), a + 36 + k % 4, d * r * q, e, V(d.z * (0.15 + 0.8 * q), k * 1.1, -d.x * (0.15 + 0.8 * q)))
	Desenho.aro(S, t[1], a, 18, r); Desenho.halo(S, t[0], a, 10, V(0, 1.0, 0), r * 0.8, 0.35); Desenho.raia(S, t[1], a, 9, V(0, 1.0, 0), r * 0.7); Desenho.cacos(S, t[3], 60, a, 20, V(0, 0.6, 0), 0.6, r * 2.2); Desenho.fumo(S, t[2], 30, a, 34, r * 0.8, 1.6, {"opaco": 0.4}); Desenho.luz(S, t, a, 30, r, 4.5)

# 4. lanças negras de fio azul caem em volta e a maior parte o chão no meio
static func n_lancas(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void:
	_ate(S, a + 40); Desenho.selo(S, t[0], 0, a + 30, r, "arcano", 0.7)
	for k in 6: var d := D(k * TAU / 6.0 + 0.4); var i := maxf(a * (0.35 + 0.1 * k), 5.0) if a > 6 else 5.0 + k; _lanca(S, t[0], i, a + 30, d * r * 0.7 + V(-2.2, 9.5, -1.6), d * r * 0.7, 0.20, 1.9); Desenho.aro(S, t[1], i, 11, r * 0.24, {"pos": d * r * 0.7 + V(0, 0.1, 0)})
	var m := maxf(a, 5.0); _lanca(S, t[0], m, a + 36, V(0, 13, 0), V(0, 0, 0), 0.42, 3.6)
	for k in 9: var d := D(k * TAU / 9.0); Desenho.solido(S, "placa", h.get("el", "sombra"), m + 1, a + 34 + k % 4, d * r * (0.36 + 0.14 * (k % 2)) - V(0, 0.05, 0), r * 0.24, V(0.45, k * TAU / 9.0 + PI, 0.1), 0.3)
	Desenho.aro(S, t[1], m, 18, r); Desenho.halo(S, t[0], m, 11, V(0, 1.0, 0), r * 0.9, 0.7); S.p(26, 0, "nanquim", m, m + 30, {"pos": V(0, 0.2, 0), "pedra": true, "forma": 1, "area": V(r * 0.4, 0.2, r * 0.4), "vel": 7.5, "abre": 0.6, "grav": -15.0, "vida": 28, "tam": 0.28}); Desenho.fumo(S, "cinza", 36, m, 32, r * 0.7, 2.6, {"opaco": 0.5}); Desenho.fag(S, t[1], 70, m, 18, V(0, 0.8, 0), 0.4, 9.0); Desenho.luz(S, t, m, 28, r, 5.0)

# 5. a carta vira no alto, o astro se escreve no chão e colunas descem
static func n_carta(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 38)
	if a > 2:
		for k in 5: var an := (k - 2) * 0.5; S.c("marca", "pe", t[1], k * 1.0, a + 1, {"mapa": "carta", "forca": 1.1, "opaco": 0.7}, {"pos": [[k, V(0, 1.6, 0)], [a * 0.7, V(sin(an) * 1.9, 1.7 + cos(an) * 0.9, 0)], [a, V(0, 3.2, 0)]], "rot": [[k, V(0, PI / 4, 0)], [a, V(0, PI / 4 + 3.0, 0)]], "esc": [[k, 0.1], [k + 3, 0.62], [a, 0.3]]})
	_emblema(S, "carta", t[1], a, a + 32, {"pos": [[a, V(0, 3.0, 0)], [a + 32, V(0, 3.7, 0)]], "esc": [[a, V(0.1, 1.6, 1)], [a + 4, V(1.7, 1.7, 1)], [a + 32, V(1.6, 1.6, 1)]], "alfa": [[a, 1], [a + 20, 1], [a + 32, 0]], "come": [[a + 18, 0.0], [a + 32, 1.0]]}, {"forca": 1.7, "opaco": 0.7})
	Desenho.raia(S, t[0], a, 22, V(0, 3.2, 0), 1.9, {"qtd": 11.0, "fino": 7.0, "forca": 0.55}); Desenho.selo(S, t[1], 0, a + 36, r, "astro", 1.5)
	for k in 6: var d := D(k * TAU / 6.0) * r * 0.86; Desenho.facho(S, t[0], a + k * 0.6, 24, d, 0.26, 4.6, {"forca": 0.9}); S.c("halo", "pe", t[0], a, a + 26, {"pos": d + V(0, 0.3, 0), "duro": 2.0, "forca": 0.6}, {"esc": [[a, 0.6], [a + 5, 1.5], [a + 26, 1.0]], "alfa": [[a, 1], [a + 26, 0]]})
	Desenho.piso(S, t[1], a, a + 28, r, 0.8, {"espiral": -1.8, "gira": 0.7}); Desenho.aro(S, t[1], a, 18, r); S.p(70, 0, t[1], 0, a + 36, {"pos": V(0, 0.2, 0), "forma": 1, "area": V(r, 0.2, r), "vel": 2.4, "abre": 0.15, "vida": 26, "atraso": 12, "tam": 0.09, "tam2": 0.03, "forca": 1.5}); Desenho.fag(S, t[1], 50, a, 18, V(0, 0.8, 0), 0.4, 8.0); Desenho.luz(S, t, a, 28, r, 4.5)

# 6. aviso vermelho, veias de lava e chafarizes de fogo em sequência
static func n_vulcao(S: Supremo, t: Array, r: float, a: float, h: Dictionary) -> void:
	_ate(S, a + 42)
	if a > 2: S.c("anel", "chao", "rubi", 0, a + 1, {"pos": V(0, 0.05, 0), "raio": 0.5, "larg": 0.48, "assim": 1.0, "liso": 1.0, "cheio": 0.30, "fio": 1.0, "turb": 0.0, "gira": 0.0, "forca": 0.42, "opaco": 0.5}, {"esc": [[0, r * 0.2], [a * 0.7, r * 1.02], [a, r * 1.02]], "alfa": [[0, 0.4], [a, 0.8]]})
	Desenho.raizes(S, t[1], maxf(a - 6, 0), a + 40, r * 0.98, 9)
	for k in 6:
		var p := D(k * 2.4 + 0.5) * r * 0.66; var i := a + k * 2.0; S.c("coluna", "boca", t[k % 2], i, i + 15, {"pos": p, "chama": 1.0, "base": 0.7, "reps": 2.0, "sobe": 2.2, "opaco": 0.5, "forca": 1.4}, {"esc": [[i, V(0.2, 0.5, 0.2)], [i + 4, V(0.75, 4.2, 0.75)], [i + 15, V(1.0, 2.4, 1.0)]], "topo": [[i, 0.5], [i + 5, 1.0], [i + 15, 0.2]], "alfa": [[i, 1], [i + 9, 0.9], [i + 15, 0]]})
		S.p(22, 3, t[1], i, a + 36, {"pos": p, "forma": 1, "area": V(0.6, 0.1, 0.6), "vel": 1.6, "vida": 13, "atraso": 14, "tam": 0.55, "tam2": 0.15, "forca": 0.9, "opaco": 0.5})
	for k in 2: S.c("coluna", "boca", t[k], a, a + 22, {"chama": 1.0, "base": 0.7, "reps": 3.0, "sobe": 2.4, "opaco": 0.5, "forca": 1.4}, {"esc": [[a, V(0.3, 1, 0.3)], [a + 5, V(1.5 - 0.5 * k, 7.0 - k, 1.5 - 0.5 * k)], [a + 22, V(1.9, 3.2, 1.9)]], "topo": [[a, 0.6], [a + 5, 1.0], [a + 22, 0.2]], "alfa": [[a, 1], [a + 14, 0.9], [a + 22, 0]]})
	for k in 8: Desenho.solido(S, "placa", h.get("el", "fogo"), a + 1 + k % 3, a + 34 + k % 5, D(k * TAU / 8.0) * r * (0.45 if k % 2 else 0.88) - V(0, 0.05, 0), r * 0.22, V(0.32, k * TAU / 8.0 + PI, 0.1), 0.36)
	Desenho.aro(S, t[1], a, 18, r * 1.05); Desenho.halo(S, t[0], a, 11, V(0, 0.8, 0), r * 0.8, 0.5); Desenho.fag(S, t[0], 90, a, 24, V(0, 0.4, 0), 0.5, 9.0, {"radial": 0.4, "abre": 0.5}); Desenho.fumo(S, "poeira", 26, a + 5, 30, r * 0.7, 1.6, {"opaco": 0.4}); Desenho.luz(S, t, a, 36, r, 5.0)

# 7. fitas de luz se enrolam e um emblema de asas abre sobre quem lança
static func n_asas(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 40); Desenho.selo(S, t[1], 0, a + 36, r, "arcano", 1.1)
	for k in 4: Supremas._corte(S, k * 1.5, a + 10, V(0, 0.6 + 0.55 * k, 0), V(0.22 - 0.14 * k, k * 1.6, 0.12), r * (1.15 - 0.2 * k), 0.12, {"pal": t[k % 2], "arco": 0.7, "g0": 0.25 * k, "volta": 1.7, "fio": 1.0, "f": 1.1, "tubo": 0.015})
	_emblema(S, "asas", t[1], a, a + 36, {"pos": [[a, V(0, 2.8, 0)], [a + 36, V(0, 3.4, 0)]], "esc": [[a, 0.4], [a + 4, 2.6], [a + 36, 2.8]], "alfa": [[a, 1], [a + 22, 1], [a + 36, 0]], "come": [[a + 20, 0.0], [a + 36, 1.0]]}, {"forca": 1.9, "opaco": 0.35})
	Desenho.raia(S, t[1], a, 16, V(0, 3.0, 0), 2.0, {"qtd": 9.0}); Desenho.halo(S, t[0], a, 14, V(0, 2.8, 0), 2.2, 0.6)
	Desenho.facho(S, t[0], a, 22, V(0, 0, 0), 0.5, 5.5, {"forca": 0.7})
	for k in 5: Desenho.facho(S, t[1], a + k * 1.5, 22, D(k * TAU / 5.0 + 0.3) * r * 0.8, 0.30, 5.0, {"forca": 0.9}); Desenho.aro(S, t[1], a + k * 1.5, 14, r * 0.25, {"pos": D(k * TAU / 5.0 + 0.3) * r * 0.8 + V(0, 0.1, 0)})
	S.p(46, 5, t[1], a, a + 40, {"pos": V(0, 3.0, 0), "area": V(r * 0.8, 0.8, r * 0.8), "vel": 0.6, "abre": 1.0, "turbi": 0.5, "grav": -1.2, "vida": 36, "atraso": 4, "tam": 0.16, "tam2": 0.10, "forca": 1.0, "opaco": 0.6}); Desenho.aro(S, t[0], a, 19, r * 1.05); Desenho.fumo(S, "neve", 18, a, 28, r * 0.8, 1.6, {"opaco": 0.25}); Desenho.fag(S, t[1], 60, a, 20, V(0, 0.6, 0), 0.5, 7.0); Desenho.luz(S, t, a, 32, r, 5.0)

# 8. faixa no chão, um risco atravessa tudo e a sombra gira cortando (à frente)
static func n_vazio(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 32); var m := V(0, 0, e * 0.62); var k0 := maxf(a, 0)
	S.c("moldura", "chao", "prata", 0, k0 + 8, {"pos": V(0, 0.07, e * 0.5), "linha": 0.03, "canto": 1.0, "vidro": 0.03, "forca": 0.7}, {"esc": [[0, V(1.1, 1, e * 0.1)], [maxf(a * 0.6, 1), V(1.1, 1, e * 0.5)]], "vidro": [[0, 0.05], [k0, 0.16], [k0 + 8, 0.0]], "alfa": [[0, 0.7], [k0, 1], [k0 + 8, 0]]})
	for k in 3: S.raio(["prata", t[1], t[0]][k], k0, k0 + 9 + k * 3, V(0, 0.9, 0), V(0, 0.9, e), [0.16, 0.30, 0.46][k], {"ritmo": 0.0, "forca": [1.6, 1.2, 0.7][k]}, {"cresce": [[k0, 0.3], [k0 + 2, 1.0]], "alfa": [[k0, 1], [k0 + 4, 1], [k0 + 9 + k * 3, 0]]})
	S.p(60, 1, t[1], k0, k0 + 18, {"pos": V(0, 0.9, e * 0.5), "forma": 6, "area": V(0.3, 0.4, e * 0.5), "vel": 3.0, "abre": 1.0, "vida": 15, "atraso": 2, "tam": 0.06, "tam2": 0.02, "estica": 0.05, "forca": 1.6})
	S.c("anel", "chao", "nanquim", k0, k0 + 30, {"pos": m + V(0, 0.05, 0), "raio": 0.5, "larg": 0.46, "espiral": -1.8, "gira": 1.2, "turb": 0.08, "cheio": 0.5, "opaco": 0.9, "forca": 0.7}, {"esc": [[k0, 0.6], [k0 + 6, e * 0.42], [k0 + 30, e * 0.46]], "alfa": [[k0, 0], [k0 + 3, 1], [k0 + 20, 0.9], [k0 + 30, 0]]})
	Desenho.piso(S, t[1], k0, k0 + 28, e * 0.4, 0.7, {"pos": m + V(0, 0.08, 0), "gira": 1.4})
	for k in 5: var i := k0 + 1 + k * 2.4; Supremas._corte(S, i, 10, m + V(0, 1.0, 0), V(1.1 - 0.5 * k, k * 1.7, 0.9 * sin(k * 2.3)), e * 0.34, 0.15, {"pal": t[k % 2], "arco": 0.55, "g0": 0.2 * k, "volta": 0.9, "fio": 1.5, "f": 1.5, "tubo": 0.02})
	Desenho.halo(S, t[0], k0 + 2, 14, m + V(0, 1.0, 0), e * 0.3, 0.7); Desenho.raia(S, "prata", k0 + 2, 10, m + V(0, 1.0, 0), e * 0.3); S.p(26, 2, "nanquim", k0, k0 + 32, {"pos": m + V(0, 0.5, 0), "forma": 2, "area": V(e * 0.3, 0.3, e * 0.3), "orbita": 0.5, "vel": 1.0, "vida": 26, "atraso": 4, "tam": 0.9, "tam2": 1.4, "forca": 0.8, "opaco": 0.8}); S.luz(t[4], k0, k0 + 26, m + V(0, 1.6, 0), e, {"luz": [[k0, 5], [k0 + 10, 3], [k0 + 26, 0]]})

# 9. dois paredões de água se dobram e batem um no outro
static var _onda_m: Mesh
static func _onda() -> Mesh:   ## onda de largura 2 e altura 1 que quebra para +X
	if _onda_m: return _onda_m
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var A := 28; var B := 18
	for i in A + 1:
		var z := i / float(A) * 2.0 - 1.0; var h := pow(maxf(1.0 - z * z, 0.0), 0.6) * (1.0 + 0.10 * sin(z * 9.0))
		for j in B + 1:
			var k := j / float(B); var g := k * 4.1; var ra := 0.62 * (1.0 - 0.45 * k); v.append(V((-0.30 - cos(g) * ra * 0.8 + 0.25) * h + 0.15 * z * z, maxf((0.40 + sin(g - 0.7) * ra) * h, 0.0), z)); u.append(Vector2(z * 1.4 + 0.5, k * 1.2))
	for i in A + 1:
		for j in B + 1:
			var a1 := v[mini(i + 1, A) * (B + 1) + j] - v[maxi(i - 1, 0) * (B + 1) + j]; var b1 := v[i * (B + 1) + mini(j + 1, B)] - v[i * (B + 1) + maxi(j - 1, 0)]; n.append(a1.cross(b1).normalized())
	for i in A: for j in B: var q := i * (B + 1) + j; ix.append_array([q, q + 1, q + B + 1, q + B + 1, q + 1, q + B + 2])
	_onda_m = Supremo._arr(v, n, u, ix); return _onda_m
static func n_mares(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 34); var m := maxf(a, 6.0)
	for k in 2:
		var s := 1.0 - 2.0 * k; var g := Node3D.new(); S._poe(g, 0, m + 7, {"rot": V(0, PI * k, 0)}, {"pos": [[0, V(-r * 1.15 * s, -0.2, 0)], [m, V(-r * 0.32 * s, 0, 0)], [m + 7, V(0, 0, 0)]], "esc": [[0, V(r * 0.4, 0.3, r * 0.8)], [m * 0.6, V(r * 0.55, r * 0.48, r * 0.92)], [m, V(r * 0.6, r * 0.46, r * 0.95)], [m + 7, V(r * 0.5, 0.3, r)]]})
		S.c("esfera", _onda(), t[0] if t[0] != "gelo" else "agua", 0, m + 7, {"pai": g, "borda": 1.6, "fb": 0.42, "teia": 0.22, "filete": 0.42, "veu": 0.22, "rep": Vector2(2, 1.3), "corre": Vector2(0.05, -0.6), "turb": 0.04, "preto": 0.92, "forca": 0.72, "opaco": 0.2}, {"alfa": [[0, 0], [3, 1], [m, 1], [m + 7, 0]]})
		S.p(70, 6, t[1], 1, m + 12, {"pai": g, "pos": V(0.1, 0.85, 0), "forma": 6, "area": V(0.2, 0.1, 0.8), "dir": V(1, 0.4, 0), "vel": 2.0, "abre": 0.4, "vida": 11, "laco": true, "tam": 0.24, "tam2": 0.34, "grav": -4.0, "forca": 0.55, "opaco": 0.7}, {"alfa": [[1, 0], [4, 1], [m, 1], [m + 5, 0]]})
	S.p(110, 6, t[1], m, m + 28, {"pos": V(0, 0.2, 0), "forma": 6, "area": V(0.4, 0.2, r * 0.7), "vel": 9.0, "abre": 0.45, "vida": 24, "atraso": 4, "tam": 0.32, "tam2": 0.6, "estica": 0.03, "grav": -13.0, "forca": 0.6, "opaco": 0.9}); Desenho.fag(S, t[1], 110, m, 24, V(0, 0.4, 0), 1.0, 9.0, {"grav": -11.0})
	Desenho.piso(S, t[0], 0, m + 32, r, 0.6, {"gira": 0.6, "opaco": 0.8}); for k in 2: Desenho.aro(S, t[1], m + k * 4, 22, r * (1.05 - 0.2 * k), {"filete": 0.4, "opaco": 0.4, "forca": 0.8})
	Desenho.halo(S, t[1], m, 10, V(0, 1.2, 0), r * 0.7, 0.5); Desenho.fumo(S, "neve", 30, m, 30, r * 0.7, 2.6, {"opaco": 0.35}); Desenho.luz(S, t, m, 24, r, 4.0)

# 10. uma estrela dourada crava e pétalas de vidro abrem em duas ondas, com o piso estilhaçado
static func n_vidro(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 40); var pet := Supremo._petala_malha()
	if a > 2:
		for k in 3: Supremas._corte(S, k, a, V(0, 0.4, 0), V(0, k * 2.1, 0), r * 1.1, 0.08, {"pal": t[1], "arco": 0.22, "g0": 0.33 * k, "volta": 0.6, "fio": 1.2, "tubo": 0.02})
		S.raio(t[0], a - 4, a + 5, V(0, 11, 0), V(0, 0, 0), 0.16, {"ritmo": 0.0, "forca": 1.5}, {"alfa": [[a - 4, 0], [a, 1], [a + 5, 0]]})
	for q in 2:
		var i := a + q * 9.0
		for k in 9: var g := k * TAU / 9.0 + q * 0.35; S.c("esfera", pet, t[1] if q == 0 else "vidro_c", i, i + 26, {"pos": V(0, 0.15, 0), "borda": 2.2, "fb": 0.75, "filete": 0.16, "teia": 0.04, "veu": 0.035, "rep": Vector2(1.2, 1.2), "turb": 0.02, "forca": 0.8, "opaco": 0.10, "iris": 0.9}, {"rot": [[i, V(0.4, g, 0)], [i + 6, V(1.12 - 0.2 * q, g, 0)]], "esc": [[i, 0.2], [i + 6, r * (0.86 - 0.12 * q)], [i + 26, r * 0.95]], "come": [[i, 0], [i + 10, 0.1], [i + 26, 1.0]]})
		Desenho.aro(S, t[1], i, 17, r); Desenho.raia(S, t[0], i, 11, V(0, 0.9, 0), r * 0.7, {"qtd": 11.0}); Desenho.fag(S, t[0], 70, i, 20, V(0, 0.6, 0), 0.3, 6.0 + r * 1.6)
	S.p(40, 0, "nanquim", a, a + 34, {"pos": V(0, 0.2, 0), "pedra": true, "forma": 1, "area": V(r * 0.6, 0.2, r * 0.6), "vel": 6.5, "abre": 0.7, "grav": -11.0, "vida": 32, "tam": 0.24}); Desenho.cacos(S, "vidro_c", 50, a + 9, 24, V(0, 0.7, 0), 0.6, 7.0, {"grav": -7.0})
	Desenho.halo(S, t[0], a, 26, V(0, 0.8, 0), 1.6, 0.8); S.c("raios", "pe", t[0], a, a + 34, {"pos": V(0, 0.8, 0), "qtd": 4.0, "fino": 9.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.3}, {"esc": [[a, 0.4], [a + 3, 1.6], [a + 34, 1.0]], "alfa": [[a, 1], [a + 22, 1], [a + 34, 0]]}); Desenho.luz(S, t, a, 32, r, 4.5)

# 11. quadro de aviso no chão, feixes finos se juntam e o raio do céu desce numa cúpula
static func n_orbital(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 34); var M := r * 0.92
	S.c("moldura", "chao", t[0], 0, a + 22, {"pos": V(0, 0.07, 0), "linha": 0.035, "canto": 0.6, "tracejado": 1.0, "esc": M}, {"vidro": [[0, 0.22], [6, 0.05], [a, 0.16], [a + 22, 0]], "alfa": [[0, 0.3], [3, 1], [a + 10, 1], [a + 22, 0]]}); S.c("moldura", "chao", t[1], 2, a + 22, {"pos": V(0, 0.09, 0), "linha": 0.02, "canto": 0.3, "esc": M * 0.93, "vidro": 0.0}, {"alfa": [[2, 0], [5, 1], [a + 8, 1], [a + 22, 0]]})
	if a > 2:
		S.c("marca", "chao", "rubi", 0, a + 2, {"mapa": "mira", "pos": V(0, 0.11, 0), "gira": 1.0, "forca": 1.5}, {"esc": [[0, M * 0.2], [5, M * 0.8], [a, M * 0.35]], "alfa": [[0, 0], [3, 1], [a + 2, 0]]})
		for k in 4: var d := D(k * PI / 2 + PI / 4); S.raio(t[1], 2, a + 1, V(0, 12, 0), V(0, 0, 0), 0.05, {"ritmo": 0.0, "forca": 1.2, "torto": 0.0}, {"pos": [[2, d * M * 0.8 + V(0, 12, 0)], [a, V(0, 12, 0)]], "alfa": [[2, 0.4], [a, 1]]}); S.L[-1].m.set_shader_parameter("ate", V(0, -12, 0))
	for k in 3: S.raio(["prata", t[1], t[0]][k], a, a + 13 + k * 3, V(0, 14, 0), V(0, 0, 0), [0.14, 0.28, 0.46][k], {"ritmo": 0.0, "forca": [1.7, 1.2, 0.7][k]}, {"alfa": [[a, 1], [a + 7, 1], [a + 13 + k * 3, 0]]})
	S.c("esfera", "meia", t[0], a, a + 26, {"borda": 2.8, "fb": 0.9, "teia": 0.18, "filete": 0.30, "veu": 0.05, "rep": Vector2(6, 3), "turb": 0.05, "forca": 0.9}, {"esc": [[a, 0.3], [a + 5, r * 0.80], [a + 26, r * 0.9]], "come": [[a, 0], [a + 9, 0.05], [a + 26, 1]]})
	Desenho.aro(S, t[1], a, 18, r); Desenho.aro(S, "prata", a + 2, 15, r * 0.8, {"larg": 0.06}); Desenho.halo(S, t[0], a, 12, V(0, 0.8, 0), r * 0.7, 0.35); Supremas._pixels(S, 90, a, 28, V(0, 0.4, 0), 8.0, {"pal": t[0], "tam": 0.12, "tam2": 0.05, "grav": -4.0}); Desenho.fag(S, t[1], 70, a, 18, V(0, 0.4, 0), 0.4, 9.0, {"radial": 0.6}); Desenho.fumo(S, "cinza", 20, a, 28, r * 0.8, 2.4, {"opaco": 0.35}); Desenho.luz(S, t, a, 26, r, 6.0)

# 12. espinheiro se espalha, o botão cresce e a flor gigante abre de uma vez
static func n_lotus(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 44); Desenho.raizes(S, t[0], 0, a + 38, r, 11); Desenho.piso(S, t[1], 0, a + 36, r, 0.5)
	for k in 8: var an := k * 2.4; Desenho.cristal(S, t[0], minf(3.0 + k * 0.5, a + 2), a + 30, D(an) * r * (0.35 + 0.6 * fmod(k * 0.618, 1.0)), 0.30, V(0.6 * cos(an), an, -0.6 * sin(an)))
	var pet := Supremo._petala_malha(); var i := 0
	for q in [[5, 0.16, 0.46], [7, 0.62, 0.72], [9, 1.10, 1.0]]:
		for k in q[0]:
			var g: float = k * TAU / float(q[0]) + float(q[2]); i += 1; var e: float = float(q[2]) * r * 0.72; var i0 := 0.0 if a > 2 else a
			S.c("esfera", pet, {5: "flor", 7: t[1], 9: t[0]}[q[0]], i0, a + 42, {"pos": V(sin(g), 0.1, cos(g)) * 0.08, "borda": 1.3, "fb": 1.25, "filete": 0.08, "veu": 0.20, "teia": 0.02, "rep": Vector2(0.8, 0.8), "turb": 0.0, "preto": 0.88, "forca": 0.95, "ord": 1.0}, {"rot": [[a, V(-0.05, g, 0)], [a + 6 + i % 3, V(float(q[1]) + 0.05, g, 0.14 * sin(i * 2.0))]], "esc": [[i0, V(0.05, 0.05, 0.05)], [i0 + maxf(a * 0.7, 3), V(0.26, 0.36, 0.36) * r], [a, V(0.28, 0.40, 0.40) * r], [a + 6, V(0.58, 1, 1) * e], [a + 42, V(0.62, 1.06, 1.06) * e]], "alfa": [[i0, 0], [i0 + 3, 1], [a + 30, 1], [a + 42, 0]], "come": [[a, 0.0], [a + 28, 0.0], [a + 42, 1.0]]})
	Desenho.aro(S, t[1], a, 18, r * 1.05); Desenho.aro(S, "flor", a + 4, 20, r * 0.8); Desenho.halo(S, t[0], a, 16, V(0, 1.0, 0), r * 0.9, 0.55); Desenho.raia(S, "flor", a, 11, V(0, 1.2, 0), r * 0.9)
	S.p(80, 5, "flor", a, a + 42, {"pos": V(0, 0.8, 0), "forma": 1, "area": V(r * 0.6, 0.5, r * 0.6), "vel": 4.0, "abre": 0.8, "orbita": 0.12, "vida": 34, "atraso": 5, "tam": 0.17, "tam2": 0.08, "grav": -2.0, "forca": 1.0, "opaco": 0.8}); Desenho.luz(S, t, a, 36, r, 4.5)

# 13. anéis do céu empilhados, planetas em órbita e uma coluna que fecha tudo
static func n_astrolabio(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 36); var m := maxf(a, 4.0)
	for k in 3: S.c("marca", "chao", t[k % 2], k * 2.0, m + 18, {"mapa": "astro", "gira": [0.5, -0.8, 1.2][k], "forca": 1.4}, {"pos": [[k * 2, V(0, 0.08, 0)], [k * 2 + 6, V(0, 0.08 + 1.15 * k, 0)], [m, V(0, 0.08 + 1.15 * k, 0)], [m + 5, V(0, 0.1, 0)]], "esc": [[k * 2, r * 0.2], [k * 2 + 5, r * (1.05 - 0.27 * k)], [m, r * (1.0 - 0.27 * k)], [m + 6, r * 1.15]], "alfa": [[k * 2, 0], [k * 2 + 3, 1], [m + 4, 1], [m + 18, 0]]})
	for k in 5:
		var raio: float = r * (0.45 + 0.13 * k); var w: float = 0.17 - 0.02 * k; var g := Node3D.new(); S._poe(g, 2, m + 3, {}, {"fn": func(n: Node3D, f: float): n.position = V(sin(f * w + k * 1.9) * raio, 0.7 + 0.35 * k, cos(f * w + k * 1.9) * raio) * V(1, 1, 1).lerp(V(0.1, 1, 0.1), clampf((f - m + 4) / 6.0, 0, 1))})
		var pl: String = [t[0], "brasa", "azulado", t[1], "orla"][k]; S.c("esfera", "bola", pl, 2, m + 3, {"pai": g, "borda": 1.6, "fb": 1.0, "teia": 0.5, "preto": 0.7, "rep": Vector2(3, 2)}, {"esc": [[2, 0.02], [6, 0.16 + 0.03 * (k % 3)]]}); S.c("halo", "pe", pl, 2, m + 3, {"pai": g, "duro": 2.2, "forca": 0.7, "esc": 0.6})
	for k in 7: var p1 := D(k * TAU / 7.0) * r * (0.7 + 0.2 * (k % 2)) + V(0, 1.5 + 0.4 * sin(k * 2.0), 0); var p2 := D((k + 1) * TAU / 7.0) * r * (0.7 + 0.2 * ((k + 1) % 7 % 2)) + V(0, 1.5 + 0.4 * sin((k + 1) % 7 * 2.0), 0); S.raio(t[1], 3 + k * 0.6, m + 6, p1, p2, 0.022, {"ritmo": 0.0, "forca": 1.4}, {"cresce": [[3 + k * 0.6, 0.1], [6 + k * 0.6, 1.0]], "alfa": [[m, 1], [m + 6, 0]]}); S.c("raios", "pe", t[1], 3, m + 7, {"pos": p1, "esc": 0.45, "qtd": 4.0, "fino": 6.0, "baixo": 1.0, "mistura": 0.0}, {"alfa": [[3, 0], [6, 1], [m + 7, 0]]})
	Desenho.facho(S, t[1], m, 24, V(0, 0, 0), r * 0.36, 7.0); Desenho.facho(S, "prata", m, 18, V(0, 0, 0), r * 0.16, 8.5); Desenho.aro(S, t[1], m, 18, r); Desenho.halo(S, t[0], m, 13, V(0, 1.0, 0), r * 0.8, 0.6); S.p(110, 0, t[1], 0, m + 34, {"pos": V(0, 1.4, 0), "area": V(r, 1.4, r), "vel": 0.5, "abre": 1.0, "vida": 24, "laco": true, "tam": 0.07, "tam2": 0.03, "forca": 1.6}, {"alfa": [[0, 0], [5, 1], [m + 16, 1], [m + 34, 0]]}); Desenho.fag(S, t[1], 70, m, 20, V(0, 0.8, 0), 0.4, 8.0); Desenho.luz(S, t, m, 26, r, 5.0)

# 14. rasgos vermelhos e negros atravessam a área e estacas ficam cravadas
static func n_fendas(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 38); var r0 := RandomNumberGenerator.new(); r0.seed = 5
	for k in 8:
		var an := k * 2.4; var i := maxf(a * k / 8.0, 0.0); var p := D(an) * r * 0.35; var d := (D(an + 1.9) + V(0, r0.randf_range(0.5, 1.3), 0)).normalized() * r * 1.15
		S.raio(t[0], i, i + 11, p - d * 0.35, p + d, 0.26, {"ritmo": 0.0, "forca": 1.4}, {"alfa": [[i, 1], [i + 5, 1], [i + 11, 0]]}); S.c("esfera", Pecas.efeito("espinho"), t[0], i, i + 9, {"pos": p - d * 0.35, "rot": Basis(Quaternion(Vector3.UP, d.normalized())).get_euler(), "preto": 1.0, "borda": 1.2, "fb": 1.2, "teia": 0.0, "turb": 0.0}, {"esc": [[i, V(0.10, 0.2, 0.10)], [i + 2, V(0.13, d.length() * 0.9, 0.13)], [i + 9, V(0.02, d.length(), 0.02)]]})
	Supremas._corte(S, maxf(a - 3, 0), 15, V(0, 0.35, 0), V(0.05, 0.6, 0), r * 1.08, 0.22, {"pal": "brasa", "arco": 0.6, "g0": 0.1, "volta": 1.0, "fio": 1.2, "f": 1.4, "tubo": 0.03})
	for k in 11: var an := k * TAU / 11.0; var d := D(an); Desenho.cristal(S, t[0], a + k % 3, a + 30 + k % 6, d * r * (0.5 if k % 2 else 0.86), r * (0.30 + 0.16 * fmod(k * 0.618, 1.0)), V(-d.z * 0.5, k * 1.4, d.x * 0.5), "espinho")
	Desenho.aro(S, "brasa", a, 19, r, {"larg": 0.10}); Desenho.aro(S, t[0], a + 2, 18, r * 0.8); Desenho.halo(S, t[0], a, 11, V(0, 1.0, 0), r * 0.9, 0.6); Desenho.raia(S, t[0], a, 10, V(0, 1.0, 0), r); Desenho.cacos(S, t[0], 50, a, 22, V(0, 0.8, 0), 0.6, 8.0); Desenho.fumo(S, "nanquim", 20, a, 28, r * 0.6, 1.8, {"opaco": 0.6}); Desenho.fag(S, "brasa", 60, a, 20, V(0, 0.6, 0), 0.5, 8.0); Desenho.luz(S, t, a, 26, r, 5.0)

# 15. o espaço fica riscado por cortes parados e, um instante depois, tudo se abre
static func n_fim(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 32); var r0 := RandomNumberGenerator.new(); r0.seed = 21; Desenho.piso(S, t[0], 0, a + 28, r, 0.45, {"gira": 0.15})
	for k in 11:
		var an := r0.randf() * TAU; var d := (D(an) + V(0, r0.randf_range(-0.35, 0.35), 0)).normalized() * r * 1.25; var o := D(an + PI / 2) * r0.randf_range(-0.7, 0.7) * r + V(0, r0.randf_range(0.5, 1.8), 0); var i := maxf(a * 0.75 * k / 11.0, 0.0); var g := 0.05 if k % 3 else 0.10
		S.raio(t[1] if k % 2 else "prata", i, a + 9, o - d, o + d, g, {"ritmo": 0.0, "forca": 1.5}, {"grossura": [[i, g * 3], [i + 3, g], [a, g * 0.6], [a + 1, g * 1.8], [a + 9, 0.0]], "alfa": [[i, 1], [a + 2, 1], [a + 9, 0]]})
	S.p(150, 5, t[0], a, a + 28, {"pos": V(0, 1.0, 0), "area": V(r * 0.7, 0.9, r * 0.7), "radial": 0.6, "vel": 6.0, "abre": 0.6, "vida": 25, "atraso": 1, "tam": 0.22, "tam2": 0.05, "grav": -8.0, "forca": 1.1, "opaco": 0.8}); Desenho.gotas(S, t[0], 60, a, 24, V(0, 0.2, 0), r * 0.7, 6.0)
	for k in 2: Desenho.aro(S, t[k], a + k * 3, 18, r * (1.0 - 0.2 * k)); Desenho.halo(S, t[0], a, 11, V(0, 1.0, 0), r * 0.8, 0.4); Desenho.raia(S, "prata", a, 9, V(0, 1.0, 0), r * 0.9); Desenho.fumo(S, "nanquim", 18, a, 26, r * 0.6, 2.4, {"opaco": 0.5}); Desenho.luz(S, t, a, 24, r, 6.0)

# 16. selo de brasa e uma estrela de seis braços que continua queimando
static func n_estrela(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 44); Desenho.selo(S, t[1], 0, a + 34, r * 0.8, "estrela", 1.6)
	if a > 2: for k in 2: Supremas._corte(S, k * 3.0, a - 1, V(0, 0.4 + 0.4 * k, 0), V(0.05, k * 2.4, 0.05), r * (1.0 - 0.25 * k), 0.18, {"pal": t[k], "arco": 0.85, "g0": 0.4 * k, "volta": 1.5, "f": 1.3})
	for k in 6:
		var d := D(k * TAU / 6.0 + 0.25); var i := a + 1; S.parede("coluna", t[k % 2], i, a + 40, d * 0.3, d * r, 1.5, {"chama": 1.0, "base": 1.0, "reps": 1.6, "sobe": 1.5, "opaco": 0.5, "forca": 1.4, "pontas": 1.0}, {"topo": [[i, 0.2], [i + 5, 1.1], [a + 28, 0.8], [a + 40, 0.1]], "alfa": [[i, 1], [a + 30, 0.9], [a + 40, 0]]})
		S.raio(t[1], a, a + 38, V(0, 0.12, 0), d * r + V(0, 0.12, 0), 0.16, {"ritmo": 5.0, "torto": 0.05, "forca": 1.2, "semente": float(k)}, {"cresce": [[a, 0.1], [a + 5, 1.0]], "alfa": [[a, 1], [a + 28, 0.8], [a + 38, 0]]}); S.p(16, 3, t[1], a + 2, a + 38, {"pos": d * r * 0.55, "rot": V(0, k * TAU / 6.0 + 0.25, 0), "forma": 6, "area": V(0.2, 0.1, r * 0.4), "vel": 2.0, "vida": 13, "laco": true, "tam": 0.5, "tam2": 0.12, "forca": 0.9, "opaco": 0.4}, {"alfa": [[a, 1], [a + 26, 1], [a + 38, 0]]})
	Desenho.miolo(S, t, r * 0.7, a); Desenho.aro(S, t[1], a, 17, r * 1.05); Desenho.raia(S, t[1], a, 9, V(0, 0.8, 0), r); Desenho.fag(S, t[0], 90, a, 22, V(0, 0.4, 0), 0.4, 6.0 + r * 1.5); Desenho.luz(S, t, a, 38, r, 5.0)

# 17. o mostrador gira, o ponteiro bate e lâminas brancas explodem de dentro para fora
static func n_relogio(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 38); S.c("marca", "chao", t[1], 0, a + 30, {"mapa": "relogio", "pos": V(0, 0.07, 0), "forca": 1.6, "opaco": 0.4, "gira": 0.35}, {"esc": [[0, r * 0.2], [5, r * 1.08], [a, r * 1.02], [a + 30, r * 1.1]], "alfa": [[0, 0], [3, 1], [a + 16, 1], [a + 30, 0]], "come": [[a + 8, 0.0], [a + 30, 1.0]]})
	if a > 2:
		for k in 2: S.raio([t[1], t[0]][k], 2, a + 2, V(0, 0.3, 0), V(0, 0.3, r * [0.95, 0.62][k]), 0.09, {"ritmo": 0.0, "forca": 1.5}, {"rot": [[2, V(0, 0, 0)], [a, V(0, -TAU * [1.0, 0.25][k], 0)]], "alfa": [[2, 0], [4, 1], [a + 2, 0]]})
		for k in 3: Supremas._corte(S, k * 3.0, 10, V(0, 1.0 + 0.2 * k, 0), V(0.9 - 0.8 * k, k * 1.3, 0.5), 1.5, 0.10, {"pal": t[1], "arco": 0.7, "g0": 0.3 * k, "volta": 1.2, "tubo": 0.03})
	for k in 18:
		var an := k * TAU / 18.0 + 0.1 * sin(k * 3.0); var d := D(an); var q := [0.22, 0.48, 0.74][k % 3] as float; var e := r * (0.50 - 0.18 * q) * (0.8 + 0.4 * fmod(k * 0.618, 1.0)); var inc := 0.35 + 0.65 * q; S.c("esfera", Pecas.efeito("espinho"), t[k % 2], a + int(q * 4), a + 34 + k % 4, {"pos": d * r * q, "rot": V(d.z * inc, 0, -d.x * inc), "borda": 1.4, "fb": 1.0, "teia": 0.3, "filete": 0.1, "veu": 0.12, "turb": 0.0, "preto": 0.5, "forca": 1.0}, {"esc": [[a, V(0.02, 0.02, 0.02)], [a + 4, V(e * 0.42, e * 1.5, e * 0.42)]], "come": [[a, 0], [a + 24, 0], [a + 36, 1]]})
	Desenho.aro(S, t[1], a, 17, r * 1.05); Desenho.halo(S, t[1], a, 9, V(0, 1.0, 0), r * 0.85, 0.6); Desenho.raia(S, "prata", a, 10, V(0, 0.8, 0), r); Desenho.fag(S, "prata", 110, a, 20, V(0, 0.5, 0), 0.5, 7.0 + r * 1.5); Desenho.fumo(S, "neve", 24, a, 28, r * 0.7, 2.6, {"opaco": 0.3}); Desenho.luz(S, t, a, 28, r, 5.0)

# 18. o globo de raios cresce no alto, cai listrado e a descarga varre o chão
static func n_globo(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 32); var m := maxf(a, 3.0); var pos := [[0, V(0, 4.2, 0)], [m * 0.65, V(0, 4.0, 0)], [m, V(0, 0.9, 0)], [m + 14, V(0, 0.9, 0)]]; var esc := [[0, 0.1], [m * 0.6, r * 0.27], [m, r * 0.30], [m + 6, r * 0.52], [m + 14, r * 0.62]]; var al := [[0, 0], [2, 1], [m + 5, 1], [m + 14, 0]]
	S.c("esfera", "bola", t[0], 0, m + 14, {"borda": 2.4, "fb": 1.0, "teia": 0.30, "filete": 0.55, "veu": 0.10, "rep": Vector2(1, 4), "corre": Vector2(0.0, 1.6), "turb": 0.10, "preto": 0.92, "forca": 0.95, "opaco": 0.1}, {"pos": pos, "esc": esc, "alfa": al, "come": [[m, 0.0], [m + 14, 1.0]]}); S.c("halo", "pe", t[0], 0, m + 14, {"duro": 1.6, "forca": 0.22}, {"pos": pos, "esc": esc.map(func(x): return [x[0], x[1] * 2.0]), "alfa": al})
	for k in 4: var y := (k - 1.5) * 0.45; S.c("anel", "chao", "prata" if k % 2 else t[1], 0, m + 12, {"raio": 0.9, "larg": 0.06, "liso": 1.0, "cheio": 0.8, "fio": 1.0, "turb": 0.01, "forca": 0.9, "ord": 2.0}, {"pos": pos.map(func(x): return [x[0], x[1] + V(0, y * r * 0.30, 0)]), "esc": esc.map(func(x): return [x[0], x[1] * sqrt(1.0 - y * y) * 1.12]), "alfa": [[0, 0], [2, 1], [m - 1, 1], [m + 4, 0]]})
	for k in (6 if a > 2 else 0): var i := 1.0 + k * m / 7.0; var d := D(k * 2.4); S.raio(t[k % 2], i, i + 6, V(0, 4.0, 0), d * r * 0.8, 0.05, {"torto": 0.2, "forca": 1.5}, {"alfa": [[i, 1], [i + 6, 0]]})
	for k in 9: var an := k * TAU / 9.0; var i := m + k % 3; S.raio([t[0], "prata", t[1]][k % 3], i, i + 14, V(0, 0.4, 0), D(an) * r + V(0, 0.12, 0), 0.09 if k % 3 == 0 else 0.055, {"torto": 0.18, "forca": 1.5}, {"alfa": [[i, 1], [i + 8, 1], [i + 14, 0]]})
	for k in 3: Desenho.aro(S, t[k % 2], m + k * 2, 18, r * (1.05 - 0.2 * k), {"larg": 0.09 + 0.04 * k}); Desenho.halo(S, t[0], m, 10, V(0, 0.9, 0), r * 0.7, 0.3); Supremas._pixels(S, 60, m, 24, V(0, 0.6, 0), 8.0, {"pal": t[0], "tam": 0.12, "grav": -5.0}); Desenho.piso(S, t[0], m, m + 28, r, 0.8, {"gira": 0.2, "turb": 0.2}); Desenho.fumo(S, "cinza", 18, m, 28, r * 0.7, 3.0, {"opaco": 0.35}); Desenho.luz(S, t, m, 24, r, 6.5)

# 19. anel escuro, chão vermelho e um leque de feixes de várias cores
static func n_prisma(S: Supremo, t: Array, r: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 30); var c := V(0, 0.5, 0); Desenho.piso(S, "rubi", 0, a + 26, r, 0.9, {"espiral": -0.6, "cheio": 0.35}); Desenho.raizes(S, "brasa", 1, a + 24, r * 0.95, 8)
	S.c("anel", "chao", "nanquim", 0, a + 12, {"pos": V(0, 0.45, 0), "raio": 0.72, "larg": 0.24, "opaco": 1.0, "cheio": 0.6, "gira": 1.0, "forca": 0.8, "ord": 0.5}, {"esc": [[0, r * 0.9], [5, r * 0.62], [a, r * 0.5], [a + 12, r * 1.3]], "alfa": [[0, 0], [3, 0.9], [a + 3, 0.9], [a + 12, 0]]})
	for k in 3: S.c("anel", "chao", [t[0], t[1], "orla"][k], 0, a + 14, {"pos": V(0, 0.50 + 0.2 * k, 0), "rot": V(0.04 * k, k * 2.0, 0.04), "raio": 0.80 - 0.05 * k, "larg": 0.15, "gira": 1.2 + 0.4 * k, "turb": 0.05, "forca": 1.1, "ord": 1.0}, {"esc": [[0, r * 0.9], [5, r * 0.62], [a, r * 0.5], [a + 14, r * 1.35]], "alfa": [[0, 0], [3, 1], [a + 4, 1], [a + 14, 0]]})
	var cores := ["ouro", "vento", "orla", "rubro", "azulado", "folha"]
	for k in 12:
		var an := k * 2.4; var i := (1.0 + k * maxf(a, 6.0) / 13.0); var d := (D(an) * 1.0 + V(0, 0.25 + 0.7 * fmod(k * 0.618, 1.0), 0)).normalized() * r * 1.15; S.raio(cores[k % 6], i, i + 9, c, c + d, 0.20, {"ritmo": 0.0, "forca": 1.1}, {"cresce": [[i, 0.2], [i + 3, 1.0]], "alfa": [[i, 1], [i + 4, 1], [i + 9, 0]]})
		if k % 2 == 0: S.c("moldura", "caixa", cores[k % 6], i, i + 18, {"linha": 0.16, "vidro": 0.1, "canto": 1.0, "forca": 1.4}, {"pos": [[i, c], [i + 18, c + d * 0.95 + V(0, 0.6, 0)]], "esc": [[i, 0.05], [i + 4, 0.26], [i + 14, 0.22], [i + 18, 0.0]], "rot": [[i, V(0, 0, 0)], [i + 18, V(2, 3, 1)]]})
	Desenho.facho(S, "ouro", maxf(a - 6, 0), 20, V(0, 0, 0), r * 0.26, 4.6); Desenho.aro(S, "rubro", a, 18, r * 1.05); Desenho.aro(S, t[1], a + 3, 18, r * 0.85); Desenho.raia(S, "ouro", a, 13, c + V(0, 0.4, 0), r * 1.05, {"qtd": 11.0, "fino": 4.0}); Desenho.halo(S, "rubro", a, 11, c, r * 0.8, 0.5)
	for k in 3: S.p(26, 1, cores[k * 2], a, a + 22, {"pos": c, "area": Vector3.ONE * 0.4, "radial": 1.0, "vel": 9.0, "freio": 1.4, "vida": 20, "tam": 0.08, "tam2": 0.03, "estica": 0.05, "forca": 1.6, "grav": -5.0}); Desenho.luz(S, t, a, 24, r, 5.0)

# 20. soco dourado: feixe à frente enrolado em molas, e o rasgo de ouro fica no chão
static func n_punho(S: Supremo, t: Array, e: float, a: float, _h: Dictionary) -> void:
	_ate(S, a + 42); var p := V(0, 1.0, 0.8); var f := V(0, 0.8, e)
	if a > 2:
		Desenho.bola(S, t[0], 0, a + 2, p, 1.0, {"borda": 2.4, "forca": 0.8})
		for k in 3: Supremas._corte(S, k, a, p, V(PI / 2, 0, k * 2.0), 1.3 - 0.2 * k, 0.10, {"pal": t[k % 2], "arco": 0.5, "g0": 0.33 * k, "volta": 1.3, "tubo": 0.03})
	for k in 3: S.raio(["solar", t[0], t[0]][k], a, a + 11 + k * 2, p, f, [0.13, 0.40, 0.56][k], {"ritmo": 0.0 if k < 2 else 10.0, "torto": 0.0 if k < 2 else 0.05, "forca": [1.3, 1.1, 0.5][k]}, {"cresce": [[a, 0.3], [a + 2, 1.0]], "alfa": [[a, 1], [a + 6, 1], [a + 11 + k * 2, 0]]})
	for q in 2:
		var pts := []; for k in 41: var x := k / 40.0; var g := x * TAU * 4.0 + q * PI; pts.append(V(cos(g) * (0.8 + 0.7 * x), 1.0 + sin(g) * (0.7 + 0.4 * x), 0.8 + x * (e - 0.8)))
		var i := a + 1; S.c("tubo", Supremo.tubo(pts, func(x): return 0.075 * sin(PI * clampf(x, 0.05, 0.95)), 1, 0, 0, 130, 5), t[q], i, i + 20, {"modo": 2, "compr": e * 4.0, "forca": 1.4}, {"fim": [[i, 0.05], [i + 5, 1.0]], "ini": [[i, -0.1], [i + 5, 0.0], [i + 20, 1.0]], "alfa": [[i, 1], [i + 12, 1], [i + 20, 0]]})
	for k in 5: S.raio(t[k % 2] if k else t[0], a + 2, a + 38 - k * 2, V(0, 0.10, 0.8), V(0.5 * sin(k * 2.4), 0.10, e), 0.07 if k == 0 else 0.04, {"ritmo": 0.0, "torto": 0.10 + 0.05 * k, "semente": k * 3.0, "forca": 1.3}, {"cresce": [[a + 2, 0.1], [a + 6, 1.0]], "alfa": [[a, 1], [a + 22, 0.8], [a + 38 - k * 2, 0]]})
	for k in 6: Desenho.halo(S, t[0], a + k, 14, V(0, 0.4, 1.0 + (e - 1.0) * k / 5.0), 1.0, 0.35)
	S.p(40, 0, "nanquim", a, a + 26, {"pos": V(0, 0.2, e * 0.5), "pedra": true, "forma": 6, "area": V(0.5, 0.1, e * 0.45), "vel": 5.0, "abre": 0.7, "grav": -13.0, "vida": 24, "tam": 0.17}); S.p(30, 2, "poeira", a, a + 32, {"pos": V(0, 0.3, e * 0.5), "forma": 6, "area": V(0.6, 0.2, e * 0.5), "vel": 1.6, "abre": 1.0, "vida": 28, "tam": 0.8, "tam2": 1.7, "forca": 0.7, "opaco": 0.4, "macio": 0.6})
	Desenho.raia(S, t[1], a, 10, p, 1.8); Desenho.raia(S, t[0], a + 2, 12, f, 2.2); Desenho.aro(S, t[1], a + 2, 18, 2.4, {"pos": V(0, 0.1, e)}); Desenho.fag(S, t[0], 80, a + 2, 22, f, 0.5, 8.0); Desenho.fag(S, t[1], 60, a, 18, V(0, 0.9, e * 0.5), e * 0.35, 3.0); S.luz(t[4], a, a + 34, V(0, 1.6, e * 0.55), e, {"luz": [[a, 6], [a + 10, 3], [a + 34, 0]]})
