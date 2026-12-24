class_name Supremas
## As seis habilidades supremas, quadro a quadro. Números de quadro = os mesmos do treino (30 por segundo).
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func monta(S: Supremo, n: int) -> void: Supremo._lote = str(n); Supremo._vez = 0; [roda_rubra, foice, astro, serpente, lua, jaula][n - 1].call(S); Supremo._lote = ""
## Como cada uma entra no jogo. ritmo: vezes a velocidade do treino; esc: tamanho; perto: alcance de quem vê a tela escurecer
## golpes: [quadro, x, z, raio, dano, estado, puxa (negativo empurra)] nas medidas do treino; sons: [quadro, som, volume]
static func jogo(n: int) -> Dictionary: return [
	{"ritmo": 1.25, "esc": 0.52, "vista": 14.5, "golpes": [[572, 0, 0, 4.6, 0.7, null, -2.0], [606, -1.5, 13, 8.5, 0.8, ["queima", 3, 0.25], 0], [628, -1.5, 14, 9, 0.8, null, 0], [648, -1.5, 15, 10, 0.8, null, 0], [665, -0.4, 18.4, 10.5, 4.4, ["queima", 5, 0.4], -3.0]],
		"sons": [[541, "fogo", 0.9], [570, "explosao", 0.7], [592, "vento", 0.9], [598, "fogo", 1.0], [628, "bate_fogo", 0.9], [648, "vento", 0.8], [664, "explosao", 1.0], [668, "terra", 0.8], [690, "fogo", 0.6]]},
	{"ritmo": 1.20, "esc": 1.1, "vista": 11.5, "golpes": [[558, 0, 1.9, 2.4, 0.4, null, 0], [569, 0, 1.9, 2.6, 0.5, null, 0], [580, 0, 1.9, 2.4, 0.4, null, 0], [590, 0, 1.9, 2.6, 0.5, null, 0], [599, 0, 1.9, 2.8, 0.5, ["sangra", 4, 0.2], 0], [616, 0, 3.0, 2.8, 0.8, null, 0], [661, 0, 0, 5.0, 0.8, ["lento", 2, 0.4], 3.0], [690, 0, 0.5, 6.5, 1.5, null, 2.0], [768, 0, 0.8, 7.0, 2.6, ["atordoado", 1.0, 0], -2.0]],
		"sons": [[552, "golpe_0", 0.8], [566, "golpe_1", 0.8], [578, "golpe_0", 0.8], [588, "golpe_2", 0.8], [597, "golpe_1", 0.8], [614, "vento", 0.9], [634, "carga", 0.8], [661, "raio", 0.9], [676, "golpe_2", 1.0], [688, "golpe_0", 1.0], [692, "vento", 1.0], [738, "golpe_1", 0.8], [750, "golpe_2", 0.9], [767, "explosao", 1.0], [772, "luz", 0.7]]},
	{"ritmo": 1.20, "esc": 0.9, "vista": 12.5, "golpes": [[574, 0, 6.6, 2.6, 0.8, ["atordoado", 0.8, 0], 1.5], [592, 0, 6.6, 4.4, 0.4, ["preso", 1.6, 0], 2.0], [610, 0, 6.6, 4.4, 0.4, null, 1.0], [628, 0, 6.6, 4.4, 0.4, null, 1.0], [650, 0, 6.6, 5.5, 0.4, ["lento", 3, 0.5], 2.5], [680, 0, 6.6, 5.5, 0.4, null, 2.5], [710, 0, 6.6, 5.5, 0.4, null, 2.5], [740, 0, 6.6, 5.5, 0.4, null, 2.5], [786, 0, 6.6, 7.0, 4.0, ["veneno", 4, 0.3], -3.0]],
		"sons": [[550, "arcano", 0.8], [573, "bate_luz", 1.0], [583, "raio", 0.8], [600, "raio", 0.7], [636, "bate_gelo", 0.9], [646, "sombra", 1.0], [690, "feixe", 0.7], [735, "sombra", 0.8], [784, "explosao", 1.0], [790, "arcano", 0.9]]},
	{"ritmo": 1.40, "esc": 0.64, "vista": 15.0, "golpes": [[590, 0, 12.3, 3.5, 0.8, ["preso", 1.6, 0], 0], [615, 0, 12.3, 6.0, 0.3, ["preso", 1.6, 0], 1.0], [645, 0, 12.3, 6.0, 0.3, ["preso", 1.6, 0], 1.0], [712, -3.5, 7.4, 3.6, 0.7, null, 0], [740, 0, 11.0, 7.0, 0.7, ["lento", 2, 0.4], 0], [771, 0, 12.3, 6.0, 2.9, ["atordoado", 1.2, 0], 0], [796, 0, 9.0, 15.0, 1.8, ["lento", 3, 0.5], -3.0]],
		"sons": [[543, "agua", 0.7], [574, "salto", 0.8], [588, "agua", 1.0], [612, "agua", 0.7], [630, "escudo", 0.6], [679, "agua", 0.9], [695, "agua", 0.8], [707, "urro", 0.9], [712, "agua", 1.0], [752, "urro", 1.0], [768, "explosao", 1.0], [774, "agua", 1.0], [790, "agua", 1.0], [806, "agua", 0.8]]},
	{"ritmo": 1.50, "esc": 0.9, "vista": 13.0, "golpes": [[572, 0, 0, 5.0, 0.6, null, 0], [588, 0, 0, 8.0, 0.5, ["preso", 1.8, 0], 0], [612, 0, 0, 8.0, 0.4, null, 0, 0.6], [636, 0, 0, 8.0, 0.4, null, 0, 0.6], [660, 0, 0, 8.0, 0.4, null, 0, 0.6], [790, 0, 0, 7.0, 0.5, ["lento", 2, 0.5], 3.0], [849, 0, 0, 6.5, 3.6, ["atordoado", 0.9, 0], 0], [872, 0, 0, 9.0, 1.0, ["sangra", 5, 0.35], 0]],
		"sons": [[543, "sombra", 0.7], [570, "sangue", 1.0], [576, "fogo", 0.6], [588, "bate_sombra", 0.8], [612, "sangue", 0.6], [636, "sangue", 0.6], [660, "sangue", 0.6], [728, "vento", 0.6], [745, "sombra", 1.0], [785, "vento", 0.7], [813, "raio", 0.7], [824, "sangue", 0.9], [847, "explosao", 1.0], [851, "fogo", 1.0], [870, "terra", 0.7], [900, "luz", 0.6]]},
	{"ritmo": 1.70, "esc": 0.80, "vista": 13.5, "golpes": [[546, 0, 7.4, 2.5, 0.35, null, 0], [554, 0, 7.4, 2.5, 0.35, null, 0], [562, 0, 7.4, 2.5, 0.35, null, 0], [596, 0, 7.4, 2.5, 0.35, null, 0], [620, 0, 7.4, 4.0, 0.5, null, 2.0], [638, 0, 7.4, 5.0, 0.3, ["preso", 2.4, 0], 2.5], [741, 0, 7.4, 4.5, 0.35, ["lento", 2, 0.5], 0], [754, 0, 7.4, 4.5, 0.35, null, 0], [767, 0, 7.4, 4.5, 0.35, null, 0], [780, 0, 7.4, 4.5, 0.35, null, 0], [825, 0, 7.4, 6.0, 2.4, ["atordoado", 1.2, 0], 0], [968, 0, 0, 9.0, 1.8, ["preso", 1.6, 0], 0], [1000, 0, 0, 9.0, 0.5, null, 0]],
		"sons": [[543, "bate_raio", 0.7], [550, "bate_raio", 0.7], [558, "bate_raio", 0.7], [592, "bate_raio", 0.8], [604, "vento", 0.8], [634, "escudo", 1.0], [680, "arcano", 0.7], [735, "bate_luz", 0.7], [748, "bate_luz", 0.7], [761, "bate_luz", 0.7], [774, "bate_luz", 0.7], [787, "bate_luz", 0.7], [798, "escudo", 0.8], [823, "explosao", 1.0], [828, "raio", 0.8], [868, "arcano", 0.6], [904, "luz", 0.6], [932, "raio", 0.7], [963, "explosao", 0.9], [966, "luz", 1.0], [1040, "sombra", 0.7]]}][n - 1]

# ------------------------------------------------------------------ 1. RODAS RUBRAS
static func roda_rubra(S: Supremo) -> void:
	S.F0 = 541; S.F1 = 762
	var R := [V(5.28, 2.7, 14.13), V(0.33, 2.7, 19.6), V(-6.94, 2.7, 21.3)]; var A := V(-0.12, 0.05, 6.17); var B := V(-9.8, 0.05, 23.3); var E := V(6.8, 0.05, 15.4)
	S.luz("ff1408", 541, 592, V(0, 1.6, 0), 8.5, {"luz": [[541, 9.0], [560, 9.0], [578, 8.0], [585, 2.0], [586, 12.0], [592, 3.0]]})
	# anel de fogo trançado que se fecha sobre o herói
	S.c("anel", "chao", "brasa", 541, 574, {"pos": V(0, 0.06, 0), "esc": 4.4, "fa": 1.0, "fr": 1.1, "gira": 0.25, "turb": 0.045, "forca": 1.1, "fibra": 0.8, "larg": 0.055, "fio": 0.4, "opaco": 0.7}, {"raio": [[541, 0.84], [552, 0.80], [562, 0.60], [570, 0.32], [574, 0.2]], "larg": [[541, 0.05], [551, 0.07], [559, 0.17], [570, 0.2]], "turb": [[541, 0.03], [552, 0.05], [564, 0.14]], "alfa": [[541, 1.0], [571, 1.0], [574, 0.0]]})
	S.c("anel", "chao", "rubro", 541, 566, {"pos": V(0, 0.09, 0), "esc": 4.4, "fa": 3.0, "gira": -0.35, "forca": 1.0, "larg": 0.05, "fio": 0.7}, {"raio": [[541, 0.86], [552, 0.88], [559, 0.87], [566, 0.75]], "turb": [[541, 0.05], [566, 0.09]], "alfa": [[541, 1.0], [558, 0.9], [566, 0.0]]})
	S.c("anel", "chao", "rubro", 541, 586, {"pos": V(0, 0.04, 0), "esc": 5.6, "raio": 0.75, "larg": 0.01, "forca": 0.0, "turb": 0.1, "dentro": 0.42}, {"alfa": [[541, 1], [570, 1], [584, 0.0]]})
	S.c("anel", "chao", "brasa", 562, 584, {"pos": V(0, 0.5, 0), "esc": 2.2, "raio": 0.45, "fa": 1.0, "fr": 1.2, "espiral": 1.4, "gira": 0.9, "larg": 0.3, "turb": 0.25, "forca": 1.15}, {"alfa": [[562, 0], [566, 1], [575, 1], [583, 0]], "come": [[562, 0.0], [570, 0.25], [583, 0.95]], "esc": [[562, 2.6], [583, 1.5]]})
	S.p(60, 1, "rubro", 541, 586, {"forma": 2, "area": V(3.6, 0.4, 3.6), "vel": 1.6, "vida": 18, "atraso": 28, "tam": 0.05, "estica": 0.05, "forca": 1.2})
	S.p(16, 2, "sangue", 541, 575, {"forma": 1, "area": V(2.5, 0.3, 2.5), "pos": V(-0.5, 0.6, 2.4), "vel": 1.8, "vida": 24, "atraso": 14, "tam": 1.1, "tam2": 2.0, "forca": 0.55})
	# estouro
	var cen := V(0, 1.6, 0.2)
	S.p(130, 5, "rubro", 585, 591, {"pos": cen, "area": Vector3.ONE * 3.4, "radial": 1.0, "vel": 11.0, "vida": 12, "tam": 0.30, "tam2": 0.08, "estica": 0.06, "forca": 1.15, "opaco": 1.0, "some": 0.55, "abre": 0.12})
	S.p(230, 1, "rubro", 585, 604, {"pos": cen, "area": Vector3.ONE * 2.2, "radial": 1.0, "vel": 17.0, "vida": 20, "tam": 0.07, "tam2": 0.03, "estica": 0.055, "forca": 1.5, "grav": -8.0, "freio": 1.5})
	S.c("halo", "pe", "rubro", 585, 598, {"pos": cen, "duro": 1.5, "forca": 0.42}, {"esc": [[585, 4.5], [590, 6.8], [598, 7.0]], "alfa": [[585, 1.0], [590, 0.8], [598, 0]]})
	S.c("esfera", "bola", "rubro", 587, 600, {"pos": cen, "borda": 2.2, "fb": 0.9, "filete": 0.9, "teia": 0.5, "rep": Vector2(3, 2), "corre": Vector2(0.2, 0.4), "turb": 0.5, "forca": 0.6, "opaco": 0.5}, {"esc": [[587, 3.0], [592, 4.0], [600, 4.6]], "come": [[587, 0.1], [600, 1.0]]})
	S.p(200, 0, "rubro", 588, 604, {"pos": cen, "forma": 0, "area": Vector3.ONE * 3.9, "radial": 1.0, "vel": 1.6, "vida": 17, "tam": 0.13, "tam2": 0.05, "forca": 1.1, "opaco": 0.8})
	S.c("anel", "chao", "brasa", 587, 620, {"pos": V(0, 0.08, 0), "fa": 1.0, "fr": 0.9, "filete": 0.7, "gira": 0.5, "turb": 0.07, "raio": 0.80, "forca": 1.0, "fio": 0.15, "opaco": 0.6}, {"esc": [[587, 3.4], [592, 4.6], [600, 4.9]], "larg": [[587, 0.12], [600, 0.13], [612, 0.07]], "come": [[587, 0.0], [601, 0.1], [610, 0.55], [620, 1.0]]})
	S.c("anel", "chao", "rubro", 587, 612, {"pos": V(0, 0.1, 0), "fa": 3.0, "gira": -0.5, "turb": 0.05, "raio": 0.88, "larg": 0.05, "forca": 1.0, "fio": 0.8}, {"esc": [[587, 3.2], [592, 4.7], [600, 4.9]], "alfa": [[587, 1], [600, 0.8], [612, 0]]})
	S.c("anel", "chao", "rubro", 603, 645, {"pos": V(0, 0.05, 0), "esc": 5.3, "fa": 3.0, "gira": 0.12, "turb": 0.12, "raio": 0.76, "larg": 0.11, "forca": 0.42, "filete": 0.35, "liso": 1.0, "fr": 0.8, "cheio": 0.2, "assim": 1.0}, {"alfa": [[603, 0], [610, 1], [622, 0.7], [645, 0]], "come": [[603, 0.0], [622, 0.45], [645, 0.8]]})
	S.c("anel", "chao", "sangue", 592, 762, {"pos": V(1.5, 0.03, 3.0), "esc": 14.0, "raio": 0.25, "larg": 0.42, "assim": 1.0, "liso": 1.0, "cheio": 0.2, "turb": 0.2, "gira": 0.02}, {"forca": [[592, 0.0], [598, 0.10], [640, 0.07], [762, 0.03]]})
	# portal inclinado
	var pt := V(0, 3.1, 3.9); var rp := V(PI / 2, 0, 0.0)
	S.p(90, 0, "brasa", 583, 596, {"pos": pt, "forma": 4, "area": V(2.9, 2.9, 1.0), "radial": 1.0, "vel": 1.2, "vida": 12, "tam": 0.22, "tam2": 0.1, "forca": 1.6})
	for k in 2: S.c("anel", "chao", ["brasa", "rubro"][k], 588, 616, {"pos": pt, "rot": rp, "raio": 0.82, "larg": 0.16 - 0.05 * k, "fa": 1.0 + k, "fr": 1.6, "filete": 0.25, "gira": 0.9 - 1.6 * k, "turb": 0.05 + 0.03 * k, "forca": 1.0, "fio": 0.2, "opaco": 0.5}, {"esc": [[588, 2.4], [592, 3.6], [616, 3.9]], "come": [[588, 0], [600, 0.12], [608, 0.6], [616, 1.0]]})
	# três rodas
	for k in 3:
		var w: Vector3 = R[k]; var ang := atan2(w.x, w.z); var rr := V(0, ang + PI / 2, 0); var F := [[587, V(0, 3.1, 3.4)], [590, V(w.x * 0.12, 3.3, 6.0 + k)], [596, w * V(0.55, 1.15, 0.7)], [602, w * V(0.93, 1.05, 0.96)], [608, w]]
		var g := Node3D.new(); S._poe(g, 587, 672, {"rot": rr}, {"pos": F})
		var deita := V(PI / 2, 0, 0)
		# bola dourada em que nascem
		S.c("esfera", "bola", "brasa", 587, 601, {"pai": g, "borda": 2.6, "fb": 0.8, "filete": 0.55, "teia": 0.12, "rep": Vector2(2, 1), "turb": 0.3, "forca": 0.85, "veu": 0.42, "opaco": 0.55}, {"esc": [[587, V(1, 1, 0.6)], [592, V(2.8, 2.8, 1.5)], [601, V(2.9, 2.9, 0.4)]], "alfa": [[587, 1], [594, 1], [601, 0]]})
		var gi := [[587, 0.0], [608, 2.2], [640, 6.0], [672, 11.0]]
		S.c("anel", "chao", "rubro", 592, 672, {"pai": g, "rot": deita, "esc": 2.8, "raio": 0.78, "fa": 1.0, "fr": 0.8, "filete": 0.35, "gira": 0.8, "arco": 0.80, "turb": 0.07, "cheio": 0.42, "assim": 1.4, "opaco": 0.55, "ord": 1.0}, {"larg": [[592, 0.30], [603, 0.26], [613, 0.22], [640, 0.22], [664, 0.28]], "inicio": gi, "forca": [[592, 1.6], [606, 1.5], [616, 1.0], [640, 1.7], [666, 2.2]], "alfa": [[592, 0], [596, 1]]})
		S.c("anel", "chao", "brasa", 596, 672, {"pai": g, "rot": deita, "pos": V(0, 0, 0.12), "esc": 2.8, "raio": 0.70, "fa": 1.0, "fr": 0.9, "gira": 0.7, "turb": 0.20, "larg": 0.20, "ord": 1.1}, {"forca": [[596, 0.8], [616, 0.95], [650, 0.9]], "come": [[596, 0.2], [616, 0.25], [660, 0.45]]})
		S.c("anel", "chao", "carmim" if k != 2 else "violeta", 622, 670, {"pai": g, "rot": deita, "pos": V(0, 0, -0.10), "esc": 2.75, "raio": 0.80, "fa": 1.0, "gira": 1.4, "arco": 0.5, "turb": 0.02, "larg": 0.30, "cheio": 0.5, "assim": 1.6, "ord": 1.2}, {"inicio": [[622, 0.3], [640, 3.0], [670, 9.0]], "forca": [[622, 0.0], [634, 1.2], [650, 1.7], [668, 2.2]]})
		S.c("halo", "pe", "rubro", 592, 672, {"pai": g, "duro": 1.7, "nuvem": 0.9}, {"esc": [[592, 4.0], [610, 5.0], [668, 6.5]], "forca": [[592, 0.32], [612, 0.17], [640, 0.26], [664, 0.42], [672, 0.6]]})
		S.p(80, 1, "rubro2", 600, 700, {"pos": w, "forma": 4, "rot": rr, "area": V(2.2, 2.2, 1), "radial": 0.6, "abre": 0.8, "vel": 7.0, "vida": 26, "atraso": 64, "tam": 0.06, "tam2": 0.03, "estica": 0.04, "forca": 1.7, "grav": -3.0})
		# explosão das rodas
		var a: float = 664.5 + [0.0, 0.5, 1.0][k]
		S.p(105, 5, "rubro", a, a + 9, {"pos": w, "area": Vector3.ONE * 2.6, "radial": 1.0, "vel": 9.0, "vida": 9, "tam": 0.36, "tam2": 0.10, "estica": 0.06, "forca": 1.15, "abre": 0.08, "some": 0.6, "opaco": 1.0})
		S.c("halo", "pe", "rubro", a, a + 20, {"pos": w, "duro": 1.0}, {"esc": [[a, 5.0], [a + 4, 6.6], [a + 20, 7.5]], "forca": [[a, 0.42], [a + 5, 0.34], [a + 20, 0.0]]})
		S.c("esfera", "bola", "rubro", a + 2, a + 18, {"pos": w, "borda": 1.6, "fb": 0.5, "filete": 1.0, "teia": 0.55, "rep": Vector2(5, 3), "turb": 0.7, "forca": 0.5}, {"esc": [[a + 2, 4.0], [a + 18, 5.4]], "come": [[a + 2, 0.15], [a + 18, 1.0]]})
		S.p(420, 5, "rubro", a + 2, a + 18, {"pos": w, "area": Vector3.ONE * 4.6, "radial": 1.0, "vel": 2.2, "vida": 16, "tam": 0.13, "tam2": 0.05, "estica": 0.05, "forca": 0.95, "opaco": 0.8, "turbi": 0.4})
		S.p(520, 1, "rubro2", a, a + 80, {"pos": w, "area": Vector3.ONE * 3.6, "radial": 1.0, "vel": 7.0, "vida": 80, "tam": 0.05, "tam2": 0.03, "estica": 0.03, "forca": 1.9, "freio": 1.6, "grav": -0.5, "turbi": 0.9})
		S.luz("ff2010", 592, 700, w, 10.0, {"luz": [[592, 3.0], [612, 1.2], [650, 2.4], [664, 4.0], [667, 7.0], [682, 2.0], [700, 0.4]]})
	# faixa de chão em chamas: triângulo que abre do herói para as rodas
	var tri := {"forma": 7, "pa": A, "pb": B, "pc": E}
	for k in 7:   # fileiras de chama paralelas à beira da frente
		var f := k / 6.5; var de := A.lerp(E, f); var fim := de + (B - A) * (1.0 - f * 0.55); var al: float = [1.7, 2.2, 2.5, 2.7, 2.6, 2.4, 2.2][k]
		S.parede("coluna", "brasa" if k < 3 else "rubro", 597, 762, de, fim, al, {"chama": 1.0, "base": 1.0 if k == 0 else 0.0, "reps": de.distance_to(fim) * 0.26, "sobe": 0.9 + 0.08 * k, "pontas": 1.0, "opaco": 0.35, "ord": 1.5 - k * 0.4}, {"topo": [[597, 0.0], [606, 0.9], [668, 1.05], [700, 1.2], [762, 1.2]], "alfa": [[597, 0], [603, 1], [752, 1], [762, 0.5]], "forca": [[597, 1.6], [650, 1.75 - k * 0.07], [762, 1.75 - k * 0.07]]})
	S.p(16, 3, "brasa", 598, 762, {"forma": 7, "pa": A, "pb": B, "pc": A.lerp(B, 0.5) + V(0.35, 0, 0.15), "vel": 1.0, "abre": 0.15, "vida": 20, "laco": true, "tam": 0.34, "tam2": 0.2, "forca": 1.1, "opaco": 0.8, "ord": 2.0}, {"alfa": [[598, 0], [606, 1], [715, 1], [762, 0.4]]})
	S.p(60, 2, "sangue", 598, 762, tri.merged({"area": V(0, 1.6, 0), "vel": 1.4, "vida": 48, "laco": true, "tam": 1.9, "tam2": 3.0, "forca": 0.42, "opaco": 0.25, "ord": -2.0}), {"alfa": [[598, 0], [612, 1], [710, 0.9], [762, 0.2]]})
	S.p(230, 1, "rubro2", 598, 762, tri.merged({"area": V(0, 3.0, 0), "vel": 2.6, "abre": 0.6, "vida": 60, "laco": true, "tam": 0.055, "tam2": 0.03, "estica": 0.03, "forca": 1.7, "turbi": 1.0}), {"alfa": [[598, 0], [612, 1], [762, 0.8]]})
	S.p(160, 1, "rubro2", 590, 740, {"pos": V(0, 3, 11), "area": V(12, 5, 13), "vel": 1.0, "abre": 2.0, "vida": 80, "atraso": 50, "tam": 0.05, "tam2": 0.03, "estica": 0.05, "forca": 1.6, "turbi": 1.2})
	S.luz("ff3a10", 598, 762, V(-1.5, 2.0, 15.0), 12.0, {"luz": [[598, 0], [612, 1.3], [700, 1.2], [762, 0.3]]})
	S.luz("ff4a18", 604, 762, V(1.2, 1.6, -0.9), 3.0, {"luz": [[604, 0], [616, 3.0], [762, 2.2]]})

# ------------------------------------------------------------------ 2. FOICE BRANCA
static func _corte(S: Supremo, a: float, d: float, pos: Vector3, rot: Vector3, esc: float, larg: float, o := {}) -> void:   ## um golpe em arco: corpo riscado, fio branco e poeira
	var g0: float = o.get("g0", 0.0); var volta: float = o.get("volta", 0.9); var ar: float = o.get("arco", 0.7); var pal: String = o.get("pal", "prata")
	S.c("anel", "chao", pal, a, a + d, {"pos": pos, "rot": rot, "esc": esc, "raio": 0.84, "larg": larg, "filete": 0.0, "fa": 0.7, "fr": 0.75, "gira": 0.12, "turb": 0.004, "cheio": 0.04, "assim": 5.0, "arco": ar, "forca": o.get("f", 1.25)}, {"inicio": [[a, g0], [a + d * 0.45, g0 + volta * 0.85], [a + d, g0 + volta]], "alfa": [[a, 1], [a + d * 0.55, 1], [a + d, 0]], "come": [[a, 0], [a + d * 0.4, 0.05], [a + d, 0.75]]})
	S.c("anel", "chao", "prata", a, a + d * 0.9, {"pos": pos, "rot": rot, "esc": esc, "raio": 0.88, "larg": o.get("tubo", 0.012), "turb": 0.002, "liso": 1.0, "cheio": 0.8, "fio": 0.8, "arco": minf(ar + 0.15, 0.97), "forca": o.get("fio", 1.1)}, {"inicio": [[a, g0], [a + d * 0.45, g0 + volta * 0.85], [a + d, g0 + volta]], "alfa": [[a, 1], [a + d * 0.6, 1], [a + d * 0.9, 0]]})
static func _baque(S: Supremo, a: float, pos: Vector3, tam: float, sangra := true) -> void:   ## estrela branca do acerto
	S.p(46, 1, "prata", a, a + 9, {"pos": pos, "area": Vector3.ONE * 0.05, "radial": 1.0, "abre": 0.2, "vel": 9.0 * tam, "vida": 8, "tam": 0.045 * tam, "tam2": 0.01, "estica": 0.05, "forca": 1.7})
	S.c("raios", "pe", "prata", a, a + 7, {"pos": pos, "esc": 0.9 * tam, "qtd": 7.0, "fino": 8.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.0}, {"alcance": [[a, 0.5], [a + 2, 1.0], [a + 7, 0.6]], "alfa": [[a, 1], [a + 3, 1], [a + 7, 0]]})
	S.p(34, 1, "prata", a, a + 22, {"pos": pos, "area": Vector3.ONE * 0.2, "radial": 1.0, "vel": 5.0 * tam, "vida": 22, "tam": 0.025, "tam2": 0.012, "estica": 0.03, "forca": 1.7, "grav": -9.0})
	if sangra: S.p(30, 6, "sangue", a, a + 20, {"pos": pos, "area": Vector3.ONE * 0.12, "radial": 0.8, "vel": 3.2, "vida": 20, "tam": 0.14, "tam2": 0.05, "forca": 0.6, "opaco": 0.8, "grav": -8.0})
	S.luz("c8c6e8", a, a + 12, pos + V(0, 0.4, 0), 5.0, {"luz": [[a, 1.6], [a + 12, 0]]})
static func _risco(S: Supremo, a: float, de: Vector3, ate: Vector3, g := 0.010) -> void: S.raio("prata", a, a + 5, de, ate, g, {"ritmo": 0.0, "forca": 1.1}, {"alfa": [[a, 1], [a + 2, 1], [a + 5, 0]]})
static func foice(S: Supremo) -> void:
	S.F0 = 541; S.F1 = 806
	var c := V(0, 1.15, 0); var al := V(0, 1.15, 1.9)
	# série de golpes rápidos
	_corte(S, 552, 10, c, V(0.35, 0.4, 0.35), 1.6, 0.03, {"arco": 0.9, "volta": 0.6}); _risco(S, 562, V(2.6, 2.6, 0.5), V(1.4, 1.7, 0.9)); _baque(S, 558, al, 0.5)
	_corte(S, 566, 12, c + V(0.4, 0.45, 0.3), V(0.9, 0.0, 0.55), 1.75, 0.30, {"arco": 0.72, "g0": 0.25}); _risco(S, 569, V(1.9, 3.4, 0.2), V(0.2, 0.9, 1.9)); _baque(S, 569, al, 0.9)
	_corte(S, 578, 11, c + V(0, 0.25, 0.2), V(-0.18, 0, 0.12), 1.5, 0.16, {"arco": 0.6, "g0": 0.5}); _baque(S, 580, al, 0.4)
	_corte(S, 588, 11, c + V(0, 0.1, 0), V(0.12, 0.6, -0.32), 1.75, 0.20, {"arco": 0.75, "g0": 0.1}); _risco(S, 590, V(-3.4, 2.0, 2.4), V(-0.4, 1.3, 1.5)); _baque(S, 590, al, 0.7)
	_corte(S, 597, 13, c, V(0.05, 0, 0.0), 1.75, 0.20, {"arco": 0.8, "g0": 0.6}); _risco(S, 599, V(2.7, 1.9, 0.6), V(-2.7, 1.2, 2.2)); _baque(S, 599, al, 0.7)
	# lâmina arremessada que gira no alvo
	var lo := V(0, 1.25, 3.6); _baque(S, 616, lo, 1.35); _baque(S, 621, lo, 1.0, false)
	for k in 4: _corte(S, 613 + k * 4, 11, lo + V(0, 0.1 - 0.05 * k, 0), V(0.05, 0, 0.04), 1.55 - 0.1 * k, 0.14, {"arco": 0.85, "g0": k * 0.4, "volta": 1.4})
	S.p(46, 2, "cinza", 616, 656, {"pos": V(0, 0.75, 3.6), "forma": 2, "area": V(0.9, 0.3, 0.9), "radial": 1.0, "abre": 0.15, "vel": 2.6, "freio": 2.2, "vida": 38, "tam": 0.5, "tam2": 1.0, "forca": 0.55, "opaco": 0.4, "macio": 0.8})
	# carga: raios de luz, estrela e fios elétricos
	var mao := V(0.25, 1.75, 0.15)
	S.c("raios", "pe", "prata", 632, 656, {"pos": mao, "esc": 1.9, "qtd": 5.0, "fino": 14.0, "baixo": 1.0, "mistura": 0.0, "corre": 0.3, "forca": 1.3}, {"alcance": [[632, 0.3], [639, 0.95], [650, 0.6], [656, 0.2]], "alfa": [[632, 0], [636, 1], [652, 1], [656, 0]]})
	S.c("halo", "pe", "prata", 632, 657, {"pos": mao, "esc": 2.2, "duro": 5.0, "risco": 0.5, "forca": 0.8}, {"alfa": [[632, 0], [638, 1], [653, 1], [657, 0]]})
	for k in 11: var an := k * TAU / 11.0 + 0.3; var d := V(cos(an), sin(an), sin(an * 2.0) * 0.5) * 1.35; S.raio("prata", 634 + k % 3 * 2, 654 - k % 4, mao + d.rotated(Vector3.UP, 0.9) * 0.55, mao + d.rotated(V(0, 0, 1), 0.7), 0.016, {"torto": 0.55, "ritmo": 14.0, "forca": 0.9})
	S.p(60, 1, "prata", 632, 656, {"pos": mao, "area": Vector3.ONE * 1.9, "radial": 1.0, "vel": -3.5, "vida": 14, "atraso": 10, "tam": 0.02, "tam2": 0.01, "estica": 0.05, "forca": 1.5})
	S.luz("b8b4dc", 632, 672, V(0, 2.2, 0), 7.0, {"luz": [[632, 0], [640, 2.2], [656, 1.6], [661, 4.5], [672, 0]]})
	# arcos gigantes cruzados
	_corte(S, 654, 13, c, V(0.55, 0.7, 0.45), 2.6, 0.16, {"arco": 0.72, "g0": 0.05, "volta": 0.7, "fio": 1.6, "tubo": 0.03})
	S.p(70, 7, "prata", 655, 664, {"pos": V(0, 0.75, 0.6), "rot": V(0.35, 0.15, 0), "forma": 3, "area": V(0.35, 0.1, 9.0), "vel": 0.2, "vida": 9, "tam": 0.13, "tam2": 0.08, "forca": 1.3})
	for k in 5: _corte(S, 658 + k * 1.2, 15 - k, c + V(0, 0.15, 0), [V(0.02, 0, 0.03), V(1.25, 0.9, 0), V(1.35, 2.2, 0.2), V(1.1, 3.7, 0.3), V(0.9, 5.0, 0)][k], [2.9, 2.6, 2.6, 2.5, 2.4][k], 0.06, {"arco": [0.95, 0.6, 0.55, 0.4, 0.35][k], "g0": [0.1, 0.62, 0.55, 0.7, 0.5][k], "volta": 0.35, "fio": 1.8, "tubo": 0.022})
	S.p(130, 1, "prata", 657, 690, {"pos": V(0, 0.3, 0), "forma": 1, "area": V(1.9, 1.6, 1.9), "radial": 0.7, "vel": 2.6, "vida": 28, "atraso": 6, "tam": 0.028, "tam2": 0.012, "estica": 0.03, "grav": -7.0, "forca": 1.8})
	for k in 14:   # as juntas do piso acendem
		var u := V((k * 7 % 11) * 0.42 - 2.1, 0.02, (k * 5 % 13) * 0.36 - 2.2).rotated(Vector3.UP, 0.32); var e := (V(1, 0, 0) if k % 2 else V(0, 0, 1)).rotated(Vector3.UP, 0.32) * (0.5 + (k % 4) * 0.35); S.raio("prata", 656 + k % 5, 682 + k % 7, u - e, u + e, 0.008, {"ritmo": 0.0, "forca": 0.8}, {"alfa": [[656, 0], [661, 1], [668, 0.7], [688, 0]]})
	S.c("marca", "chao", "prata", 660, 700, {"pos": V(0, 0.03, 0), "esc": 2.0, "mapa": "lua", "borra": 2.0, "forca": 0.0})
	_baque(S, 676, V(-0.3, 1.0, 1.0), 1.0, false); _baque(S, 688, V(-0.3, 1.1, 1.2), 1.2, false)
	# anel enorme rente ao chão
	var ce := V(-0.2, 0.75, 0.6)
	for k in 2: _corte(S, 684 + k * 6, 30 - k * 3, ce + V(0, 0.08 * k, 0), V(0.0, 0, 0.0), 4.9 - 0.35 * k, 0.07, {"arco": 0.94, "g0": 0.3 + 0.45 * k, "volta": 1.2, "fio": 1.5, "f": 0.95, "tubo": 0.014})
	_corte(S, 697, 13, V(-0.6, 0.6, -0.4), V(0, 0, 0), 1.9, 0.05, {"arco": 0.97, "volta": 0.8}); _corte(S, 707, 13, V(1.5, 0.75, 1.6), V(0, 0, 0), 1.9, 0.05, {"arco": 0.9, "volta": 0.8})
	S.p(170, 1, "prata", 682, 715, {"pos": ce, "forma": 2, "area": V(4.4, 0.15, 4.4), "orbita": 0.16, "vel": 0.3, "vida": 30, "atraso": 6, "tam": 0.03, "tam2": 0.02, "estica": 0.03, "forca": 1.8})
	S.p(320, 2, "cinza", 686, 752, {"pos": V(-0.2, 0.35, 0.6), "forma": 2, "area": V(4.2, 0.5, 4.2), "radial": 1.0, "abre": 0.1, "vel": 1.7, "freio": 1.2, "vida": 66, "atraso": 10, "tam": 1.9, "tam2": 2.8, "forca": 0.60, "opaco": 0.4, "some": 0.6, "macio": 1.0}, {"alfa": [[686, 0], [700, 0.8], [740, 0.8], [752, 0]]})
	S.luz("b8b4dc", 684, 722, V(0, 2.0, 0.6), 9.0, {"luz": [[684, 0], [692, 2.4], [712, 2.0], [722, 0]]})
	_corte(S, 722, 10, V(-0.9, 1.3, 1.2), V(0.1, 0.4, 0.2), 1.3, 0.35, {"arco": 0.35, "g0": 0.4, "volta": 0.4})
	# novelo de cortes
	var nv := V(-0.3, 1.25, 1.1)
	for k in 13: var a := 733 + k * 1.9; _corte(S, a, 9, nv, V(0.5 + k * 1.37, k * 2.1, k * 0.9), 1.3 + 0.18 * (k % 4), 0.26 if k % 3 == 0 else 0.06, {"arco": 0.5, "g0": k * 0.27, "volta": 0.7})
	S.c("esfera", "bola", "prata", 734, 760, {"pos": nv, "esc": 1.35, "borda": 2.5, "fb": 0.10, "teia": 0.04, "filete": 0.05, "rep": Vector2(3, 2), "corre": Vector2(0.5, 0.3), "forca": 0.8}, {"alfa": [[734, 0], [740, 1], [755, 1], [760, 0]]})
	S.p(150, 1, "rosa", 738, 764, {"pos": nv + V(0, -0.35, 0), "area": Vector3.ONE * 0.45, "radial": 1.0, "vel": 3.0, "vida": 9, "atraso": 16, "tam": 0.03, "tam2": 0.02, "estica": 0.03, "forca": 1.5})
	S.c("halo", "pe", "rosa", 740, 800, {"pos": V(-0.3, 0.35, 1.1), "duro": 2.0, "nuvem": 1.0}, {"esc": [[740, 0.9], [760, 1.5], [800, 1.2]], "forca": [[740, 0.0], [752, 0.55], [764, 0.8], [780, 0.35], [800, 0]]})
	S.p(70, 2, "cinza", 736, 790, {"pos": V(-0.3, 0.4, 1.1), "forma": 1, "area": V(1.6, 0.6, 1.6), "radial": 1.0, "vel": 1.5, "freio": 1.5, "vida": 50, "atraso": 8, "tam": 0.8, "tam2": 1.4, "forca": 0.55, "opaco": 0.3, "macio": 1.0}, {"alfa": [[736, 0], [744, 0.8], [770, 0.6], [790, 0]]})
	S.luz("c8bce0", 734, 800, nv + V(0, 0.8, 0), 6.0, {"luz": [[734, 0], [742, 2.4], [760, 2.6], [768, 5.0], [776, 2.0], [800, 0]]})
	# estouro e cinco ondas de lâmina
	var ch := V(-0.3, 0.05, 1.1)
	S.p(70, 0, "nanquim", 757, 806, {"pedra": true, "pos": ch, "forma": 1, "area": V(0.7, 0.1, 0.7), "radial": 0.55, "vel": 5.0, "abre": 0.5, "vida": 48, "tam": 0.13, "grav": -12.0, "chao": 0.02})
	S.p(170, 1, "prata", 757, 790, {"pos": ch, "forma": 1, "area": V(0.5, 0.2, 0.5), "radial": 0.6, "abre": 0.5, "vel": 6.5, "vida": 30, "atraso": 6, "tam": 0.035, "tam2": 0.015, "estica": 0.045, "grav": -7.0, "forca": 1.8})
	for k in 2: _corte(S, 763 + k * 2, 9, ch + V(0, 1.2, 0), V(PI / 2, 0.7 + k * 1.2, 0), 1.45, 0.30, {"arco": 0.85, "g0": 0.7, "volta": 0.7, "fio": 1.6})
	S.c("raios", "pe", "prata", 757, 790, {"pos": ch + V(0, 0.15, 0), "esc": 1.8, "qtd": 8.0, "fino": 6.0, "baixo": 0.6, "mistura": 0.0, "forca": 1.3, "corre": 0.3}, {"alcance": [[757, 0.6], [768, 1.0], [790, 0.4]], "alfa": [[757, 1], [772, 1], [790, 0]]})
	for k in 5:
		var an := deg_to_rad([-145.0, -52.0, 2.0, 78.0, 141.0][k]); var d := V(sin(an), 0, cos(an)); var g := Node3D.new(); S._poe(g, 766, 798, {"rot": V(0, an, 0)}, {"pos": [[766, ch - d * 1.2], [775, ch + d * 2.8], [783, ch + d * 3.6], [798, ch + d * 4.0]]})
		var L := [[766, 0.0], [769, 1.2], [782, 1.15], [790, 0.9], [798, 0]]
		var o := {"pai": g, "rot": V(0, 0, PI / 2), "esc": 2.0, "raio": 0.92, "larg": 0.02, "arco": 0.31, "inicio": 0.45, "fa": 3.0, "fr": 0.6, "turb": 0.0, "filete": 0.0, "pente": 0.42, "forca": 2.0}
		S.c("anel", "chao", "azulado", 766, 798, o.merged({"pente": 0.62, "forca": 0.8}, true), {"alfa": L}); S.c("anel", "chao", "prata", 766, 798, o, {"alfa": L})
		for j in 3: S.c("anel", "chao", ["carmim", "brasa", "azulado"][j], 776, 798, o.merged({"esc": 2.05 + 0.035 * j, "pente": 0.0, "cheio": 1.0, "larg": 0.014, "forca": 0.9}, true), {"alfa": [[776, 0], [782, 1], [791, 0.9], [798, 0]]})
		S.p(80, 1, "prata", 767, 806, {"pos": ch + d * 2.6, "rot": V(0, an, 0), "forma": 6, "area": V(0.10, 0.05, 2.5), "vel": 1.6, "abre": 0.9, "vida": 34, "atraso": 7, "tam": 0.026, "tam2": 0.012, "estica": 0.05, "grav": -3.0, "forca": 1.6})
		S.p(34, 0, "nanquim", 767, 806, {"pedra": true, "pos": ch + d * 2.7, "rot": V(0, an, 0), "forma": 6, "area": V(0.22, 0.02, 2.4), "vel": 2.0, "abre": 0.6, "vida": 38, "atraso": 6, "tam": 0.10, "grav": -9.0, "chao": 0.02})
		S.p(20, 2, "cinza", 767, 806, {"pos": ch + d * 2.7 + V(0, 0.2, 0), "rot": V(0, an, 0), "forma": 6, "area": V(0.2, 0.1, 2.3), "vel": 0.5, "vida": 38, "atraso": 6, "tam": 0.5, "tam2": 0.9, "forca": 0.22, "opaco": 0.3, "macio": 1.0})

# ------------------------------------------------------------------ 3. ASTRO MORTO
static func _petala(S: Supremo, a: float, b: float, c: Vector3, an: float, r0: float, r1: float, esc: float, pal := "violeta") -> void:   ## lâmina curva grossa, em pé, que corre para fora
	var d := V(sin(an), 0, cos(an)); var g := Node3D.new(); S._poe(g, a, b, {"rot": V(0, an, 0)}, {"pos": [[a, c + d * r0], [a + 5, c + d * lerpf(r0, r1, 0.75)], [b, c + d * r1]]}); var L := [[a, 0.0], [a + 1.5, 1.0], [b - 4, 0.9], [b, 0.0]]
	var o := {"pai": g, "rot": V(0, 0, PI / 2), "esc": esc, "raio": 0.86, "larg": 0.15, "arco": 0.34, "inicio": 0.44, "fa": 2.0, "fr": 0.5, "turb": 0.01, "filete": 0.2, "liso": 0.6, "cheio": 0.9, "assim": 2.5, "forca": 1.7, "opaco": 0.5}
	S.c("anel", "chao", pal, a, b, o, {"alfa": L}); S.c("anel", "chao", "azulado", a, b, o.merged({"raio": 0.76, "larg": 0.14, "forca": 0.5, "opaco": 0.0}, true), {"alfa": L}); S.c("anel", "chao", "rosa", a, b, o.merged({"raio": 0.955, "larg": 0.018, "forca": 1.0, "opaco": 0.0, "fio": 0.5}, true), {"alfa": L})
static func astro(S: Supremo) -> void:
	S.F0 = 550; S.F1 = 850
	var C := V(0, 0, 6.6); var no := C + V(0, 0.45, 0); var P := S.perto
	# orbe arremessado, com rastro de fita
	var cam := [V(0.2, 1.7, 0.4), V(0, 2.6, 2.2), V(0, 2.3, 4.6), no]
	S.c("halo", "pe", "violeta", 550, 575, {"duro": 4.0, "forca": 1.4}, {"esc": [[550, 0.35], [560, 0.7], [572, 1.2]], "pos": [[550, cam[0]], [558, cam[1]], [565, cam[2]], [572, cam[3]]]})
	S.c("esfera", "bola", "carmim", 550, 575, {"borda": 1.5, "fb": 1.4, "veu": 0.5, "esc": 0.13}, {"pos": [[550, cam[0]], [558, cam[1]], [565, cam[2]], [572, cam[3]]]})
	for k in 3: S.c("tubo", Supremo.tubo([cam[0], cam[1], cam[2], no], func(x): return 0.035, 1, 0.0, 0.0, 60, 6), "violeta", 552, 580, {"modo": 2, "compr": 7.0, "forca": 0.9, "pos": V(0.06 * k, 0.08 * k, 0)}, {"fim": [[552, 0.02], [558, 0.33], [565, 0.68], [572, 1.0]], "ini": [[552, 0], [560, 0.05], [572, 0.55], [580, 1.0]]})
	S.p(40, 1, "violeta", 553, 580, {"pos": C + V(0, 1.6, -2.5), "forma": 6, "area": V(0.15, 0.7, 2.6), "vel": 0.8, "vida": 14, "atraso": 14, "tam": 0.02, "tam2": 0.01, "estica": 0.04, "forca": 1.4})
	S.luz("7a50ff", 550, 640, V(0, 1.5, 1.5), 6.0, {"luz": [[550, 2.0], [572, 2.2], [574, 5.0], [590, 2.5], [600, 1.2], [634, 1.6], [640, 0]], "pos": [[550, V(0, 1.8, 1.0)], [572, C + V(0, 2.4, 0)]]})
	# clarão com feixes vermelhos e azuis
	S.c("raios", "pe", "rubro2", 573, 590, {"pos": no, "qtd": 4.0, "fino": 3.6, "baixo": 0.06, "outra": "2050b0", "forca": 1.0, "corre": 0.12}, {"esc": [[573, 5.0], [575, 10.0], [590, 10.0]], "alcance": [[573, 0.5], [576, 1.0], [590, 0.7]], "alfa": [[573, 1], [579, 0.95], [585, 0.25], [590, 0]]})
	S.c("halo", "pe", "carmim", 573, 588, {"pos": no, "duro": 2.4, "estica_y": 0.5}, {"esc": [[573, 1.0], [575, 2.0], [588, 1.4]], "forca": [[573, 1.4], [580, 0.8], [588, 0]]})
	for k in 3: S.c("esfera", "meia", "cinza", 573 + k * 2, 594 + k, {"pos": C, "borda": 2.6, "fb": 0.8, "filete": 0.9, "so_borda": 1.0, "teia": 0.0, "rep": Vector2(2, 0.6), "corre": Vector2(0.05, 0.12), "turb": 0.05, "forca": 0.5}, {"esc": [[573 + k * 2, 0.6], [576 + k * 2, 1.7 + k * 1.3], [594 + k, 3.0 + k * 2.0]], "come": [[573, 0.25], [582, 0.45], [594, 1.0]]})
	S.p(90, 2, "cinza", 573, 600, {"pos": C + V(0, 0.35, 0), "forma": 2, "area": V(1.2, 0.3, 1.2), "radial": 1.0, "abre": 0.12, "vel": 9.0, "freio": 2.2, "vida": 26, "tam": 0.6, "tam2": 1.6, "forca": 0.55, "opaco": 0.25})
	# cúpula
	var R := [[581, 1.6], [585, 3.4], [589, 5.0], [593, 5.7], [604, 6.1], [632, 6.0], [638, 6.2]]
	S.c("esfera", "meia", "violeta", 581, 639, {"pos": C, "borda": 10.0, "fb": 1.25, "teia": 0.0, "filete": 0.10, "rep": Vector2(6, 3), "corre": Vector2(0.03, 0.08), "turb": 0.035, "forca": 1.15}, {"esc": R, "come": [[581, 0], [631, 0.0], [639, 1.0]]})
	S.c("esfera", "meia", "violeta", 581, 636, {"pos": C, "borda": 2.6, "fb": 0.10, "teia": 0.22, "filete": 0.75, "so_borda": 0.6, "rep": Vector2(2, 0.8), "corre": Vector2(0.02, 0.06), "turb": 0.03, "forca": 0.42, "outra": "b00a20", "ord": -1.0}, {"esc": R.map(func(x): return [x[0], x[1] * 0.985]), "alfa": [[581, 0.4], [590, 1], [630, 1], [636, 0]]})
	S.c("esfera", "meia", "nanquim", 583, 636, {"pos": C, "borda": 1.0, "fb": 0.0, "teia": 0.0, "preto": 0.62, "ord": -3.0}, {"esc": R.map(func(x): return [x[0], x[1] * 0.97]), "alfa": [[583, 0], [592, 1], [630, 1], [636, 0]]})
	for k in 2: S.c("anel", "chao", "violeta", 581, 606 + k * 32, {"pos": C + V(0, 0.05 + 0.02 * k, 0), "raio": 0.82, "larg": 0.05, "fa": 3.0, "fr": 1.2, "gira": 0.08, "turb": 0.10, "cheio": 0.3, "fio": 0.7, "assim": 1.5}, {"esc": [[581, 1.6], [585, 3.6 - k * 1.2], [592, 7.8 - k * 1.9], [606, 8.2 - k * 1.2], [638, 7.5]], "dentro": [[581, 1.1], [587, 0.7], [594, 0.12], [606, 0.03]], "alfa": [[581, 1], [594, 1], [605, 0.35 + 0.5 * k], [638, 0.6]], "come": [[581, 0], [594, 0.1], [606, 0.5]]})
	# núcleo e relâmpagos
	S.c("esfera", "bola", "rosa", 575, 640, {"pos": no, "borda": 1.2, "fb": 1.2, "filete": 1.0, "teia": 0.3, "rep": Vector2(1.5, 1), "corre": Vector2(0.4, 0.5), "turb": 0.3, "esc": 0.20, "forca": 1.5})
	S.c("halo", "pe", "rosa", 575, 640, {"pos": no, "esc": 0.75, "duro": 3.0, "forca": 0.8})
	for k in 9:
		var an := k * 2.4; var al := 0.25 + 0.75 * fmod(k * 0.37, 1.0); var d := V(cos(an) * sqrt(1.0 - al * al * 0.8), al * 0.9, sin(an) * sqrt(1.0 - al * al * 0.8)) * (3.0 + (k % 3) * 1.2)
		var A := [[583, 0.0]]; for f in range(583, 636, 4): A.append([f, 1.0 if (f / 4 + k * 5) % 7 < 4 else 0.0]); A.append([f + 3.9, A[-1][1]])
		S.raio(["azulado", "azulado", "rubro2"][k % 3], 583, 636, no, no + d, 0.030, {"torto": 0.16, "ritmo": 5.0, "forca": 1.15}, {"alfa": A})
	for k in 5: S.raio(["azulado", "rubro2"][k % 2], 584, 636, no, C + V(cos(k * 1.3 + 0.4), 0.02, sin(k * 1.3 + 0.4)) * (1.4 + 0.5 * (k % 3)), 0.022, {"torto": 0.18, "ritmo": 6.0, "forca": 1.0})
	# a cúpula se quebra
	S.p(300, 1, "prata", 631, 647, {"pos": C, "forma": 5, "area": Vector3.ONE * 1.6, "radial": 1.0, "vel": 15.0, "freio": 1.5, "vida": 13, "atraso": 4, "tam": 0.022, "tam2": 0.012, "estica": 0.06, "forca": 0.9})
	S.c("esfera", "meia", "prata", 635, 645, {"pos": C, "borda": 4.0, "fb": 1.2, "filete": 0.7, "so_borda": 1.0, "teia": 0.1, "rep": Vector2(5, 2), "turb": 0.12, "forca": 0.6}, {"esc": [[635, 3.6], [639, 2.5], [645, 1.0]], "come": [[635, 0.1], [645, 0.9]]})
	for k in 3: S.c("esfera", "meia", "cinza", 632 + k * 2, 650, {"pos": C, "borda": 2.2, "fb": 0.7, "filete": 0.9, "so_borda": 1.0, "teia": 0.0, "rep": Vector2(2, 0.6), "turb": 0.05, "forca": 0.5}, {"esc": [[632, 6.6 - k * 1.7], [650, 7.2 - k * 1.8]], "come": [[632, 0.35], [650, 1.0]]})
	S.p(80, 2, "nevoa_v", 632, 676, {"pos": C + V(0, 0.3, 0), "forma": 1, "area": V(4.2, 0.5, 4.2), "radial": 1.0, "vel": 0.8, "vida": 40, "atraso": 6, "tam": 0.9, "tam2": 1.5, "forca": 0.8, "opaco": 0.3, "macio": 0.6}, {"alfa": [[632, 0], [636, 1], [650, 0.7], [676, 0]]})
	S.p(170, 0, "prata", 636, 690, {"pos": C, "forma": 5, "area": Vector3.ONE * 5.6, "vel": -0.4, "vida": 50, "tam": 0.045, "tam2": 0.02, "forca": 1.4, "grav": -1.6})
	# estrela de feixes e buraco negro
	var h := [[676, 0.10], [688, 0.32], [700, 0.62], [720, 1.02], [748, 1.62], [772, 1.85], [778, 1.75], [783, 0.10]]
	S.c("raios", "pe", "rubro2", 641, 784, {"qtd": 5.0, "fino": 4.2, "baixo": 0.25, "outra": "2050a8", "forca": 0.95, "corre": 0.05, "ord": -2.0}, {"pos": [[641, no], [690, no], [748, C + V(0, 1.25, 0)]], "esc": [[641, 1.2], [650, 2.4], [676, 2.4], [700, 3.2], [748, 4.6], [772, 5.2], [783, 1.0]], "alfa": [[641, 0], [645, 1], [778, 0.95], [784, 0]]})
	S.c("halo", "pe", "rosa", 641, 690, {"pos": no, "esc": 0.9, "duro": 3.0, "forca": 1.1}, {"alfa": [[641, 0], [645, 1], [676, 1], [690, 0]]})
	S.luz("7a40ff", 641, 784, C + V(0, 2.2, 0), 7.0, {"luz": [[641, 0], [648, 1.6], [690, 1.2], [772, 1.6], [784, 0]]})
	S.c("esfera", "bola", "orla", 676, 784, {"borda": 2.6, "fb": 1.9, "filete": 0.12, "teia": 0.10, "rep": Vector2(8, 4), "corre": Vector2(0.10, 0.15), "turb": 0.10, "preto": 1.0, "forca": 1.15, "opaco": 0.6, "ord": 1.5}, {"esc": h, "pos": h.map(func(x): return [x[0], C + V(0, 0.15 + x[1] * 0.72, 0)])})
	S.c("halo", "pe", "orla", 684, 782, {"duro": 2.2, "forca": 0.36, "ord": -1.5}, {"esc": h.map(func(x): return [x[0], x[1] * 1.9]), "pos": h.map(func(x): return [x[0], C + V(0, 0.15 + x[1] * 0.72, 0)])})
	var dr := [[676, 0.8], [700, 3.0], [720, 4.0], [748, 5.3], [772, 6.4], [779, 6.4], [785, 1.0]]
	S.c("anel", "chao", "nevoa_v", 676, 786, {"pos": C + V(0, 0.10, 0), "raio": 0.45, "larg": 0.42, "assim": 1.2, "liso": 1.0, "cheio": 0.25, "turb": 0.10, "gira": 0.3, "forca": 0.35, "opaco": 1.6, "ord": -1.0}, {"esc": dr, "alfa": [[676, 0], [690, 1], [779, 1], [786, 0]]})
	for k in 3: S.c("anel", "chao", ["estrelas", "violeta", "estrelas"][k], 678, 786, {"pos": C + V(0, 0.16 + 0.09 * k, 0), "rot": V(0.02 * k, k * 1.7, 0.02), "raio": [0.62, 0.50, 0.80][k], "larg": [0.24, 0.22, 0.14][k], "assim": 1.2, "fa": 2.0, "fr": 1.5, "espiral": -1.3, "gira": 0.30 + 0.12 * k, "turb": 0.05, "fibra": 1.0, "ord": -0.5 + 0.1 * k}, {"esc": dr, "forca": [[678, 0.0], [700, 0.45], [748, 0.6], [772, 0.8]], "alfa": [[678, 0], [690, 1], [779, 1], [786, 0]]})
	S.p(260, 1, "estrelas", 684, 784, {"pos": C + V(0, 0.35, 0), "forma": 2, "area": V(3.9, 0.5, 3.9), "orbita": 0.32, "vel": 0.2, "suga": 0.12, "vida": 44, "laco": true, "tam": 0.03, "tam2": 0.02, "estica": 0.07, "forca": 0.8}, {"esc": [[684, 0.5], [720, 0.85], [748, 1.1], [772, 1.4], [784, 0.4]], "alfa": [[684, 0], [700, 1]]})
	S.c("anel", "chao", "carmim", 694, 780, {"raio": 0.80, "larg": 0.03, "fio": 0.7, "turb": 0.04, "forca": 0.9, "ord": 0.6}, {"esc": h.map(func(x): return [x[0], x[1] * 0.85]), "pos": h.map(func(x): return [x[0], C + P * (x[1] * 1.55 + 0.4) + V(0, 0.45, 0)]), "alfa": [[694, 0], [702, 0.9], [774, 0.7], [780, 0]]})
	for k in 2: S.p(120, 1, "nevoa_v", 708, 742, {"pos": C + V([-2.3, 2.3][k], 1.2, 0.8), "forma": 6, "area": V(1.1, 0.7, 0.7), "dir": V([1, -1][k], -0.55, -0.3), "abre": 0.12, "vel": 2.6, "vida": 16, "atraso": 18, "tam": 0.045, "tam2": 0.02, "estica": 0.16, "forca": 1.6})
	# implosão
	S.p(230, 1, "cinza", 777, 788, {"pos": C + V(0, 0.2, 0), "forma": 2, "area": V(4.6, 0.6, 4.6), "radial": 1.0, "vel": -11.0, "sorte": 0.8, "abre": 0.05, "vida": 10, "atraso": 3, "tam": 0.05, "tam2": 0.02, "estica": 0.10, "forca": 1.0})
	# clarão e pétalas
	S.c("halo", "pe", "rosa", 783, 792, {"pos": C + V(0, 2.3, 0) + P * 3.2, "duro": 0.9, "estica_y": 0.40, "opaco": 0.6}, {"esc": [[783, 1.0], [785, 6.0], [792, 6.6]], "forca": [[783, 1.0], [785, 1.3], [787, 0.6], [792, 0.0]]})
	S.c("halo", "pe", "violeta", 784, 797, {"pos": C + V(0, 2.6, 0) + P * 3.0, "duro": 1.6, "estica_y": 0.60}, {"esc": [[784, 1.5], [786, 6.0], [797, 6.5]], "forca": [[784, 0.9], [786, 1.0], [789, 0.35], [797, 0.0]]})
	S.c("raios", "pe", "rubro2", 784, 798, {"pos": C + V(0, 0.8, 0), "esc": 11.0, "qtd": 4.0, "fino": 3.6, "baixo": 0.12, "outra": "2050a8", "forca": 1.0, "corre": 0.1}, {"alcance": [[784, 0.5], [787, 1.0], [798, 0.8]], "alfa": [[784, 1], [788, 0.55], [791, 0.4], [795, 0]]})
	S.luz("a040ff", 784, 850, C + V(0, 2.2, 0), 14.0, {"luz": [[784, 5.0], [791, 4.0], [799, 1.0], [850, 0.4]]})
	S.c("anel", "chao", "violeta", 786, 806, {"pos": C + V(0, 0.06, 0), "raio": 0.6, "larg": 0.3, "turb": 0.12, "fa": 2.0, "fr": 1.0, "gira": 0.05, "forca": 0.9}, {"esc": [[786, 2.0], [791, 4.5], [806, 5.0]], "come": [[786, 0.1], [806, 1.0]]})
	var bz := atan2(-P.x, -P.z)
	for k in 3:
		var an: float = bz + [1.95, -2.55, -1.1][k]; var d := V(sin(an), 0, cos(an))
		for j in 3: _petala(S, 787 + j * 1.5, 803 + j, C, an + (j - 1) * 0.10, -1.4 - j * 0.5, 2.3 - j * 0.8, 3.3 - 0.3 * j, "violeta" if j < 2 else "carmim")
		S.p(110, 0, "caco", 789, 850, {"pedra": true, "pos": C + d * 2.4, "rot": V(0, an, 0), "forma": 6, "area": V(0.55, 0.3, 2.6), "vel": 5.6, "abre": 0.35, "vida": 62, "atraso": 7, "tam": 0.17, "grav": -5.0, "freio": 0.7, "brasa": 0.35, "chao": 0.03})
		S.p(34, 2, "nevoa_v", 789, 850, {"pos": C + d * 2.6 + V(0, 0.5, 0), "rot": V(0, an, 0), "forma": 6, "area": V(0.5, 0.4, 2.7), "vel": 0.8, "vida": 58, "atraso": 6, "tam": 0.9, "tam2": 1.4, "forca": 0.45, "opaco": 0.25, "macio": 0.6})
		S.p(70, 0, "violeta", 789, 850, {"pos": C + d * 2.6 + V(0, 0.8, 0), "rot": V(0, an, 0), "forma": 6, "area": V(0.9, 0.9, 2.9), "vel": 0.7, "vida": 56, "atraso": 8, "tam": 0.03, "tam2": 0.015, "forca": 1.5, "turbi": 0.3})
		S.c("coluna", "placa", "violeta", 789, 850, {"pos": C + d * 2.7 + V(0, 0.02, 0), "rot": V(0, an - PI / 2, 0), "esc": V(5.4, 0.5, 1), "chama": 1.0, "reps": 1.6, "sobe": 0.3, "pontas": 1.0, "base": 1.0}, {"alfa": [[789, 1], [810, 0.8], [850, 0.35]]})
		for j in 2: S.raio("violeta", 791 + j * 3, 803 + j * 2, C + d * 4.4, C + d * (6.5 + j) + V(cos(an + j), 0.05, -sin(an + j)) * 1.6, 0.03, {"torto": 0.35, "ritmo": 8.0, "forca": 1.0})
	S.p(110, 0, "caco", 789, 850, {"pedra": true, "pos": C, "forma": 1, "area": V(1.6, 0.3, 1.6), "radial": 0.25, "vel": 8.5, "abre": 0.4, "vida": 62, "atraso": 6, "tam": 0.18, "grav": -6.0, "freio": 0.9, "brasa": 0.35, "chao": 0.03})
# ------------------------------------------------------------------ 4. SERPENTE DAS ÁGUAS
static func _bolha(S: Supremo, a: float, b: float, r: float, pos: Array, al: Array) -> void:   ## orbe de água com aros finos rodando
	S.c("esfera", "bola", "agua", a, b, {"esc": r, "borda": 2.4, "fb": 1.1, "teia": 0.35, "filete": 0.35, "rep": Vector2(1.5, 0.8), "corre": Vector2(0.3, 0.2), "turb": 0.10, "iris": 0.6, "forca": 0.7}, {"pos": pos, "alfa": al})
	for k in 5: S.c("anel", "chao", "espuma", a, b, {"esc": r * (1.15 + 0.22 * k), "rot": V(0.5 + k * 1.1, k * 0.9, k * 0.7), "raio": 0.86, "larg": 0.02, "fio": 0.55, "arco": 0.55, "filete": 0.0, "fa": 1.0, "fr": 0.6, "forca": 0.8}, {"pos": pos, "alfa": al, "inicio": [[a, k * 0.2], [b, k * 0.2 + (b - a) / 16.0]]})
	S.p(26, 0, "espuma", a, b, {"area": Vector3.ONE * r * 1.7, "orbita": 0.8, "vel": 0.1, "vida": 24, "laco": true, "tam": 0.035, "tam2": 0.02, "forca": 1.2}, {"pos": pos, "alfa": al})
static func _agua_cai(S: Supremo, a: float, pos: Vector3, f: float, n := 60) -> void:   ## respingo que sobe e cai
	S.p(n, 6, "espuma", a, a + 26, {"pos": pos, "forma": 1, "area": V(0.35, 0.1, 0.35) * f, "vel": 4.2 * sqrt(f), "abre": 0.42, "vida": 24, "atraso": 5, "tam": 0.26 * f, "tam2": 0.5 * f, "estica": 0.012, "grav": -11.0, "forca": 0.54, "opaco": 0.9})
	S.p(n, 0, "espuma", a, a + 28, {"pos": pos, "forma": 1, "area": V(0.35, 0.1, 0.35) * f, "vel": 5.4 * sqrt(f), "abre": 0.5, "vida": 26, "atraso": 5, "tam": 0.045, "tam2": 0.03, "estica": 0.01, "grav": -11.0, "forca": 1.1})
static func serpente(S: Supremo) -> void:
	S.F0 = 541; S.F1 = 900
	var B := V(0, 0, 12.3); var mao := V(-0.15, 1.45, 0.95)
	# orbe na mão e luz de água no chão
	var L1 := [[541, 0.4], [547, 1.0], [574, 1.0], [578, 0.0]]
	_bolha(S, 541, 578, 0.36, [[541, mao], [571, mao + V(0, 0.25, 0.1)], [578, mao + V(0, 0.1, 0.6)]], L1)
	for t in [[541, 582, 1.0], [676, 694, 1.2]]:
		S.c("anel", "chao", "gelo", t[0], t[1], {"pos": V(0, 0.03, 0.3), "esc": 2.1 * t[2], "raio": 0.42, "larg": 0.34, "assim": 1.0, "fa": 2.0, "fr": 1.2, "gira": 0.06, "turb": 0.18, "fibra": 0.9, "forca": 0.28}, {"alfa": [[t[0], 0.3], [t[0] + 5, 1], [t[1] - 9, 0.9], [t[1], 0]]})
		S.luz("30e0c8", t[0], t[1], V(0, 1.2, 0.5), 4.5, {"luz": [[t[0], 0.5], [t[0] + 5, 2.4], [t[1] - 8, 2.0], [t[1], 0]]})
	# jato trançado que voa até o alvo
	var jt := [mao, V(-0.5, 1.7, 2.6), V(-0.9, 1.9, 4.6), V(-0.7, 3.0, 7.0), V(-0.2, 3.6, 9.4), B + V(0, 2.4, -0.4)]
	for k in 3: S.c("tubo", Supremo.tubo(jt, func(x): return 0.028 + 0.03 * sin(PI * x), 6, 0.8 + 0.5 * k, 0.16 + 0.13 * k, 90, 5), "espuma", 573, 599, {"modo": 2, "compr": 13.0, "forca": 0.42 - 0.08 * k}, {"fim": [[573, 0.03], [577, 0.22], [583, 0.72], [588, 1.0]], "ini": [[573, 0], [578, 0.03], [584, 0.30], [591, 0.70], [599, 1.0]]})
	S.p(110, 1, "espuma", 573, 600, {"pos": V(-0.6, 2.1, 4.6), "rot": V(-0.12, -0.04, 0), "forma": 6, "area": V(0.3, 0.3, 4.4), "dir": V(0, 0.1, 1), "abre": 0.15, "vel": 5.0, "vida": 14, "atraso": 13, "tam": 0.03, "tam2": 0.015, "estica": 0.06, "forca": 0.9})
	S.p(220, 1, "espuma", 587, 604, {"pos": B + V(0, 2.3, 0), "area": Vector3.ONE * 0.6, "radial": 1.0, "vel": 17.0, "freio": 3.5, "vida": 15, "tam": 0.045, "tam2": 0.03, "estica": 0.05, "forca": 0.62}); S.p(208, 6, "espuma", 587, 612, {"pos": B + V(0, 2.2, 0), "area": Vector3.ONE * 1.0, "radial": 1.0, "vel": 5.0, "freio": 3.0, "vida": 24, "tam": 0.25, "tam2": 0.50, "forca": 0.55, "opaco": 0.9, "grav": -2.0})
	# prisão: bacia de espuma, duas colunas com esfera e correntes
	var fimp := [[767, 1], [782, 0]]
	for t in [[B, 596, 3.0], [B + V(-5.0, 0, 0.4), 612, 1.9], [B + V(5.0, 0, 0.4), 628, 1.9]]:
		var p: Vector3 = t[0]; var a: float = t[1]; var e: float = t[2]; var al := [[a, 0], [a + 10, 1]] + fimp
		for k in 4: S.c("anel", "chao", "espuma" if k % 2 else "serpente", a, 800, {"pos": p + V(0, 0.08 + 0.17 * k * e * 0.6, 0), "raio": 0.66, "larg": 0.26, "assim": 1.3, "fa": 2.0, "fr": 0.9, "gira": 0.45 + 0.1 * k, "turb": 0.10, "fibra": 0.7, "forca": 0.62, "opaco": 0.35, "ord": 0.1 * k}, {"esc": [[a, 0.3], [a + 14, e * (1.25 - 0.22 * k)]], "alfa": al})
		S.p(130, 6, "espuma", a, a + 34, {"pos": p, "forma": 2, "area": V(e * 0.5, 0.2, e * 0.5), "vel": 3.6, "abre": 0.4, "vida": 26, "atraso": 10, "tam": 0.20, "tam2": 0.35, "forca": 0.65, "opaco": 0.9, "grav": -8.0})
		if e < 2.5:
			S.c("coluna", "funil", "espuma", a + 4, 800, {"pos": p, "reps": 1.0, "sobe": -0.5, "risca": 0.35, "topo": 1.6, "forca": 0.42, "opaco": 0.5}, {"esc": [[a + 4, V(0.6, 0.2, 0.6)], [a + 18, V(1.5, 2.6, 1.5)]], "alfa": al}); S.c("coluna", "tubo", "serpente", a + 4, 800, {"pos": p, "reps": 1.0, "sobe": -0.4, "risca": 1.0, "topo": 3.0, "forca": 0.8, "opaco": 0.5}, {"esc": [[a + 4, V(0.2, 0.2, 0.2)], [a + 18, V(0.34, 3.6, 0.34)]], "alfa": al})
			S.c("esfera", "bola", "espuma", a + 8, 800, {"pos": p + V(0, 3.7, 0), "borda": 1.4, "fb": 0.55, "teia": 0.35, "filete": 0.5, "rep": Vector2(2, 1), "corre": Vector2(0.3, 0.1), "turb": 0.18, "forca": 0.62, "opaco": 0.6}, {"esc": [[a + 8, 0.05], [a + 20, 0.9]], "alfa": al})
			S.corrente(a + 14, 800, p + V(0, 3.7, 0), B + V(signf(p.x) * 1.5, 3.4, 0), 0.25)
	for k in 2: S.c("anel", "chao", ["espuma", "serpente"][k], 604, 800, {"pos": B + V(0, 3.4 + 0.12 * k, 0), "esc": 2.4 - 0.2 * k, "raio": 0.66, "larg": 0.20, "fa": 2.0, "fr": 0.9, "gira": 0.5, "turb": 0.14, "fibra": 0.9, "forca": 0.42, "opaco": 0.2}, {"alfa": [[604, 0], [616, 1]] + fimp})
	# segundo orbe, erguido e atirado ao chão
	var alto := V(0, 2.65, 0.15); _bolha(S, 632, 681, 0.42, [[632, alto], [672, alto + V(0, 0.15, 0)], [679, V(-0.5, 0.4, 1.2)], [681, V(-0.5, 0.2, 1.2)]], [[632, 0.0], [652, 1.0], [679, 1.0], [681, 0.0]]); _agua_cai(S, 678, V(-0.5, 0, 1.2), 0.7)
	S.c("anel", "chao", "rosa", 648, 676, {"pos": V(0, 0.03, 0), "esc": 1.7, "raio": 0.8, "larg": 0.08, "fa": 1.0, "fr": 0.7, "turb": 0.18, "gira": 0.1, "forca": 0.35}, {"alfa": [[648, 0], [656, 1], [668, 1], [676, 0]]})
	# lombadas da serpente saindo do chão
	for k in 3:
		var a: float = [687, 695, 703][k]; var o: Vector3 = [V(-1.0, 0, 2.2), V(-1.9, 0, 4.4), V(-3.2, 0, 7.0)][k]; var f: Vector3 = V(-0.35, 0, 1).normalized(); var r: float = [0.42, 0.72, 0.95][k]; var pts := []
		for j in 9: var an := PI * (j / 8.0) * 1.15 - 0.23; pts.append(o + f * -cos(an) * r + V(0, sin(an) * r, 0))
		var gr: float = [0.22, 0.34, 0.44][k]; var fim: float = [728, 738, 752][k]
		S.c("tubo", Supremo.tubo(pts, func(_x): return gr, 1, 0, 0, 40, 18), "serpente", a, fim, {"modo": 1, "compr": r * 3.6, "opaco": 0.75, "forca": 1.0, "ondula": 0.10}, {"fim": [[a, 0.02], [a + 7, 1.0]], "ini": [[a, -0.1], [fim - 9, -0.1], [fim, 1.0]]})
		_agua_cai(S, a, o - f * r, 0.4 + 0.12 * k, 34); _agua_cai(S, a + 6, o + f * r, 0.45 + 0.15 * k, 44); S.c("anel", "chao", "espuma", a, fim, {"pos": o + V(0, 0.05, 0), "esc": r * 2.0, "raio": 0.6, "larg": 0.25, "assim": 1.0, "fa": 2.0, "gira": 0.2, "turb": 0.15, "forca": 0.42}, {"alfa": [[a, 0], [a + 5, 1], [fim, 0]]})
	# a serpente: corpo que corre pelo caminho e a cabeça na ponta
	var cp := [V(-3.9, -1.2, 7.6), V(-5.6, 1.6, 9.2), V(-7.6, 3.7, 11.0), V(-8.0, 4.4, 13.0), V(-5.6, 3.6, 13.6), V(-3.2, 2.6, 11.4), V(-0.4, 1.9, 9.5), V(2.8, 1.9, 9.6), V(5.0, 3.4, 11.4), V(5.4, 6.2, 13.0), V(4.0, 8.4, 13.4), V(1.6, 8.9, 12.8), V(0.1, 7.2, 12.4), V(0, 4.0, 12.3), V(0, 1.0, 12.3), V(0, -2.5, 12.3)]
	var ma := Supremo.tubo(cp, func(x): return 0.62 * clampf(0.55 + x * 1.2, 0.55, 1.0), 1, 0, 0, 220, 22); var cu: Curve3D = ma.get_meta("c"); var ct: float = ma.get_meta("l"); var kf := []
	for q in [[707, 0], [713, 1.2], [720, 2.6], [730, 5.0], [740, 7.0], [750, 9.6], [760, 11.6], [768, 14.0], [772, 15.0]]: var i := int(q[1]); kf.append([q[0], cu.get_closest_offset(cp[i].lerp(cp[mini(i + 1, 15)], q[1] - i)) / ct])
	var rabo := [[707, 0.0], [735, 0.0], [752, 0.08], [766, 0.16], [774, 0.24], [781, 0.52], [788, 1.0]]
	S.c("tubo", ma, "serpente", 707, 788, {"modo": 1, "compr": ct, "opaco": 0.8, "forca": 1.5, "ondula": 0.22}, {"fim": kf, "ini": rabo})
	var tmp := Pecas.cena("cabeca_serpente").instantiate(); var mc: Mesh = Pecas._acha(tmp).mesh; tmp.free(); S.c("tubo", mc, "serpente", 709, 772, {"modo": 1, "compr": 7.0, "opaco": 0.85, "forca": 1.45, "ini": -1.0, "fim": 2.0, "esc": 0.92}, {"fn": func(n: Node3D, f: float) -> void:
		var x: float = Supremo.val(kf, f) * ct; var o := cu.sample_baked(x, true); var d := (cu.sample_baked(minf(x + 0.3, ct), true) - cu.sample_baked(maxf(x - 0.5, 0), true)).normalized(); var up := Vector3.UP if absf(d.y) < 0.97 else Vector3.FORWARD; n.transform = Transform3D(Basis.looking_at(-d, up).scaled(Vector3.ONE * 1.1), o + d * 0.25)})
	_agua_cai(S, 706, V(-4.2, 0, 7.8), 1.0, 80); _agua_cai(S, 714, V(-4.2, 0, 7.8), 0.8, 50)
	S.p(170, 0, "espuma", 712, 775, {"pos": V(-1, 4.0, 11.5), "forma": 6, "area": V(6.5, 4.0, 2.0), "vel": 0.6, "abre": 1.0, "grav": -4.0, "vida": 24, "atraso": 44, "tam": 0.05, "tam2": 0.03, "forca": 1.0})
	# mergulho: coluna de espuma
	for k in 3: S.p(520, 6, "espuma", 765 + k * 5, 814, {"pos": B, "forma": 1, "area": V(1.8 + 1.7 * k, 0.4, 1.8 + 0.8 * k), "vel": 10.5 - 1.6 * k, "abre": 0.45, "vida": 36, "atraso": 9, "tam": 0.62, "tam2": 1.20, "estica": 0.03, "grav": -10.0, "forca": 0.58, "opaco": 0.9})
	S.p(900, 0, "espuma", 766, 815, {"pos": B, "forma": 1, "area": V(1.8, 0.3, 1.8), "vel": 12.0, "abre": 0.6, "vida": 38, "atraso": 14, "tam": 0.06, "tam2": 0.04, "estica": 0.02, "grav": -12.0, "forca": 0.9}); S.p(90, 2, "espuma", 767, 806, {"pos": B + V(0, 0.4, 0), "forma": 1, "area": V(2.2, 0.8, 2.2), "radial": 0.8, "vel": 3.5, "freio": 1.0, "vida": 34, "atraso": 10, "tam": 1.4, "tam2": 2.6, "forca": 0.91, "opaco": 0.9})
	S.p(360, 6, "espuma", 768, 806, {"pos": B + V(0, 0.5, 0), "forma": 2, "area": V(3.0, 0.8, 3.0), "radial": 1.0, "vel": 6.0, "freio": 1.4, "abre": 0.3, "vida": 32, "atraso": 10, "tam": 0.75, "tam2": 1.3, "grav": -1.0, "forca": 0.58, "opaco": 0.9})   # anel de espuma que corre rente ao chão
	# o mar toma o chão
	S.c("mar", "mar", "agua", 776, 884, {"pos": B + V(0, 0.25, 0), "esc": 24.0, "furo": Vector2(0.0, -12.3 / 24.0), "ord": -4.0}, {"raio": [[776, 0.03], [786, 0.26], [796, 0.58], [806, 0.88], [884, 0.95]], "onda": [[776, 0.05], [788, 0.055], [806, 0.022], [835, 0.010], [884, 0.003]], "espuma": [[776, 1.6], [798, 1.4], [815, 0.6], [835, 0.12], [884, 0]], "furo_r": [[776, 0.0], [798, 0.02], [806, 0.115], [845, 0.10], [866, 0.0]], "alfa": [[776, 0.6], [784, 1], [850, 0.9], [872, 0.35], [884, 0]], "fundo": [[776, 0.9], [850, 0.8], [884, 0.3]]})
	S.p(800, 0, "espuma", 780, 830, {"pos": B + V(0, 0.6, -5), "forma": 1, "area": V(13, 1.0, 11), "vel": 5.5, "abre": 0.4, "vida": 34, "atraso": 16, "tam": 0.06, "tam2": 0.04, "grav": -9.0, "forca": 1.0}); S.p(208, 6, "espuma", 782, 822, {"pos": V(0, 0.4, 5.0), "forma": 3, "area": V(9, 0.6, 5.0), "dir": V(0, 0.8, -0.8), "abre": 0.3, "vel": 4.5, "vida": 30, "atraso": 10, "tam": 0.50, "tam2": 0.95, "grav": -7.0, "forca": 0.65, "opaco": 0.9})
	S.luz("60c0ff", 780, 880, V(0, 5.0, 8.0), 16.0, {"luz": [[780, 0], [792, 2.0], [850, 1.2], [880, 0]]})
	# bolha que protege quem lançou
	S.c("esfera", "meia", "espuma", 798, 868, {"borda": 2.6, "fb": 0.75, "teia": 0.10, "filete": 0.55, "opaco": 0.35, "rep": Vector2(2, 0.7), "corre": Vector2(0.06, 0.25), "turb": 0.05, "iris": 0.8, "forca": 0.55, "ord": 2.0}, {"esc": [[798, 1.0], [806, 2.6], [868, 2.35]], "alfa": [[798, 0], [804, 1], [848, 0.9], [868, 0]], "come": [[798, 0], [846, 0.0], [868, 0.9]]})
	S.p(234, 6, "espuma", 800, 848, {"forma": 2, "area": V(2.5, 0.2, 2.5), "vel": 1.6, "abre": 0.3, "vida": 20, "laco": true, "tam": 0.20, "tam2": 0.35, "grav": -4.0, "forca": 0.59, "opaco": 0.9}, {"alfa": [[800, 0], [806, 1], [834, 0.6], [848, 0]]})
# ------------------------------------------------------------------ 5. LUA DE SANGUE
static func _trepa(r: RandomNumberGenerator, o: Vector3, an: float, compr: float, alt: float, n := 9, torto := 0.55) -> Array:   ## caminho tortuoso rente ao chão
	var p := [o]; var a := an; var c := o; for k in n: a += r.randf_range(-torto, torto); c += V(sin(a), 0, cos(a)) * compr / n; p.append(V(c.x, alt * absf(sin(k * 1.9 + an)) * (1.0 - k / float(n)) + 0.03, c.z))
	return p
static func lua(S: Supremo) -> void:
	S.F0 = 541; S.F1 = 940
	var P := S.perto; var fim := P * 6.0 + Vector3.UP.cross(P) * 0.9; var r := RandomNumberGenerator.new(); r.seed = 12
	# círculo de sangue no chão
	for k in 2: S.c("marca", "chao", "sangue", [541, 712][k], [596, 800][k], {"mapa": "sangue", "pos": V(0, 0.03, 0), "esc": 5.4, "borra": 1.0, "gira": 0.03, "forca": 0.46, "opaco": 0.9, "pulsa": 0.5}, {"alfa": [[[541, 1], [570, 1], [596, 0.5]], [[690, 0], [704, 1], [770, 1], [800, 0]]][k]})
	S.c("marca", "chao", "sangue", 596, 712, {"mapa": "sangue", "pos": V(0, 0.03, 0), "esc": 5.4, "borra": 1.0, "gira": 0.03, "forca": 0.40, "opaco": 0.9}, {"alfa": [[596, 0.5], [690, 0.6], [712, 1.0]]})
	S.c("anel", "chao", "sangue", 541, 720, {"pos": V(0, 0.05, 0), "esc": 5.0, "raio": 0.74, "larg": 0.10, "filete": 0.35, "fa": 1.0, "fr": 0.7, "turb": 0.16, "gira": 0.05, "forca": 0.42, "opaco": 0.4}, {"come": [[541, 0.55], [570, 0.45], [580, 0.1], [690, 0.2], [720, 0.7]]})
	S.c("anel", "chao", "sangue", 541, 800, {"pos": V(0, 0.04, 0), "esc": 5.6, "raio": 0.45, "larg": 0.42, "assim": 1.5, "fibra": 0.0, "liso": 0.8, "come": 0.38, "turb": 0.2, "gira": 0.02, "forca": 0.34, "opaco": 0.55}, {"alfa": [[541, 0.8], [575, 1], [690, 0.7], [740, 0.7], [775, 1], [800, 0]]})
	S.luz("ff1020", 541, 730, V(0, 1.6, -0.3), 4.0, {"luz": [[541, 0.9], [570, 1.0], [572, 4.0], [580, 2.0], [690, 1.4], [730, 0.6]]})
	# estouro
	S.p(140, 1, "cipo", 570, 582, {"pos": V(0, 0.6, 0), "forma": 1, "area": V(0.5, 0.4, 0.5), "radial": 1.0, "abre": 0.5, "vel": 15.0, "vida": 11, "tam": 0.045, "tam2": 0.02, "estica": 0.09, "forca": 0.75, "opaco": 0.7})
	S.p(70, 1, "cipo", 574, 606, {"pos": V(0, 1.0, 0), "forma": 1, "area": V(2.5, 1.5, 2.5), "radial": 1.0, "vel": 9.0, "vida": 24, "atraso": 6, "tam": 0.035, "tam2": 0.02, "estica": 0.07, "forca": 1.0, "grav": -3.0})
	S.c("anel", "chao", "cipo", 570, 584, {"pos": V(0, 0.08, 0), "raio": 0.7, "larg": 0.3, "turb": 0.1, "fa": 2.0, "forca": 0.7}, {"esc": [[570, 0.8], [584, 4.5]], "alfa": [[570, 1], [584, 0]]})
	# névoa rubra que roda
	for k in 3: S.c("anel", "chao", "sangue", 572, 715, {"pos": V(0, 0.10 + 0.07 * k, 0), "esc": [8.4, 7.2, 5.6][k], "raio": [0.80, 0.68, 0.55][k], "larg": 0.17, "assim": 1.0, "filete": 1.0, "fibra": 0.0, "liso": 0.7, "fa": 1.0, "fr": 0.45, "espiral": 0.5, "turb": 0.30, "gira": 0.04 + 0.02 * k, "forca": 0.33, "opaco": 0.6}, {"come": [[572, 0.8], [586, 0.42], [680, 0.45], [715, 1.0]], "alfa": [[572, 0], [584, 1], [690, 1], [715, 0]]})
	S.p(46, 2, "sangue", 574, 712, {"pos": V(0, 0.35, 0), "forma": 2, "area": V(6.0, 0.4, 6.0), "orbita": 0.06, "vel": 0.2, "vida": 60, "laco": true, "tam": 1.2, "tam2": 2.0, "forca": 0.24, "opaco": 0.25}, {"alfa": [[574, 0], [586, 1], [692, 0.8], [712, 0]]})
	# cinco cipós trançados com espinhos
	var AN := [3.29, 4.52, 5.70, 6.85, 8.05]
	for k in 5:
		var an: float = AN[k]; var d := V(sin(an), 0, cos(an)); var lad := V(cos(an), 0, -sin(an)); var L := 6.0; var pts := [d * 0.6 + V(0, 0.15, 0), d * 1.6 + V(0, 0.55, 0) + lad * 0.15, d * 3.2 + V(0, 0.75, 0) - lad * 0.2, d * 4.8 + V(0, 0.9, 0) + lad * 0.15, d * L + V(0, 1.15, 0)]
		var br := 1.0; var m := Supremo.tubo(pts, func(x): return 0.045 + 0.012 * sin(x * 60.0), 3, 1.35, 0.24, 120, 7)
		var pul := [[573, 0.5], [585, 1.0]]; for j in 4: pul.append([586 + j * 24, 0.0]); pul.append([608 + j * 24, 1.1])
		S.c("tubo", m, "cipo", 573, 700, {"modo": 0, "compr": L, "opaco": 1.0, "forca": 0.72, "pl": 0.22, "afina": 0.8}, {"fim": [[573, 0.10], [577, 0.6], [583, 1.0]], "ini": [[573, -0.1], [684, -0.1], [699, 1.0]], "pulso": pul, "acesa": [[573, 0.62], [583, 0.5], [592, 0.32], [604, 0.0]]})
		var es := MultiMesh.new(); es.transform_format = MultiMesh.TRANSFORM_3D; var cone := CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = 0.02; cone.height = 0.14; cone.radial_segments = 5; cone.rings = 0; es.mesh = cone; es.instance_count = 60; var cc: Curve3D = m.get_meta("c")
		for j in 60: var x := (j + 0.5) / 60.0; var q := cc.sample_baked(cc.get_baked_length() * x); var aa := TAU * ((j % 3) / 3.0 + x * 1.35); var ff := V(0, cos(aa), 0) + lad * sin(aa); es.set_instance_transform(j, Transform3D(Basis(Quaternion(Vector3.UP, ff.rotated(d, 0.4).normalized())), q + ff * (0.24 * (0.35 + 0.65 * sin(PI * minf(x * 1.1, 1.0))) + 0.08)))
		var em := MultiMeshInstance3D.new(); em.multimesh = es; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("5a0c0c"); sm.emission_enabled = true; sm.emission = Color("b02010"); sm.emission_energy_multiplier = 0.7; em.material_override = sm; S._poe(em, 583, 690, {}, {})
		# laço em volta do inimigo
		var vo := []; for j in 17: var y := j / 16.0; var g := y * TAU * 2.4; vo.append(d * (L + 0.1) + V(cos(g) * 0.42, 0.25 + y * 1.35, sin(g) * 0.42))
		S.c("tubo", Supremo.tubo(vo, func(_x): return 0.028, 1, 0, 0, 90, 7), "cipo", 582, 690, {"modo": 0, "compr": 7.0, "opaco": 1.0, "forca": 0.7, "pl": 0.35}, {"fim": [[582, 0.02], [592, 1.0]], "ini": [[582, -0.1], [672, -0.1], [689, 1.0]], "pulso": [[582, 0.0], [600, 1.0], [612, 0.0], [636, 1.0], [642, 0.0], [664, 1.0]], "acesa": [[582, 0.6], [600, 0.2], [690, 0.1]]})
		S.p(26, 3, "cipo", 588, 690, {"pos": d * (L + 0.1) + V(0, 0.9, 0), "forma": 0, "area": V(0.4, 0.8, 0.4), "vel": 0.8, "vida": 14, "laco": true, "tam": 0.13, "tam2": 0.06, "forca": 0.8, "opaco": 0.7}, {"alfa": [[588, 0], [598, 1], [640, 1], [672, 0.3], [690, 0]]})
		S.p(20, 2, "sangue", 585, 640, {"pos": d * (L + 0.4) + V(0, 1.0, 0), "area": Vector3.ONE * 0.5, "dir": d, "vel": 1.4, "vida": 30, "atraso": 18, "tam": 0.6, "tam2": 1.2, "forca": 0.22, "opaco": 0.3})
	for k in 12: var an := k * TAU / 12.0 + 0.2; S.p(5, 3, "cipo", 592, 684, {"pos": V(sin(an), 0.05, cos(an)) * 1.15, "forma": 1, "area": V(0.14, 0.05, 0.14), "dir": V(sin(an), 0.6, cos(an)), "vel": 0.3, "vida": 16, "laco": true, "tam": 0.13, "tam2": 0.08, "forca": 1.4, "opaco": 0.6}, {"alfa": [[592, 0], [600, 1], [660, 1], [684, 0]]})
	# sobe com véus de seda
	var sob := [[728, 1.0], [745, 2.3], [765, 3.0], [812, 3.3], [818, 2.0]]
	for k in 7:
		var an := k * TAU / 7.0; var pts := []; for j in 7: var y := j / 6.0; pts.append(V(sin(an + y * 3.2) * (0.35 + 1.1 * sin(PI * y)), y * 2.6, cos(an + y * 3.2) * (0.35 + 1.1 * sin(PI * y))))
		S.c("tubo", Supremo.tubo(pts, func(x): return 0.01 + 0.055 * sin(PI * x), 1, 0, 0, 40, 7), "sangue", 730 + k, 768 + k, {"modo": 0, "compr": 3.0, "opaco": 0.75, "forca": 0.62, "ondula": 0.8, "afina": 1.0, "pl": 0.6}, {"fim": [[730 + k, 0.05], [745 + k, 1.0]], "ini": [[730, -0.1], [752 + k, -0.1], [768 + k, 1.0]], "rot": [[730, V(0, 0, 0)], [800, V(0, 4.0, 0)]], "pos": sob.map(func(x): return [x[0], V(0, maxf(x[1] - 0.9, 0.0), 0)]), "acesa": [[730, 0.30], [750, 0.16]]})
	# a lua: halo macio atrás
	var mo := -P * 3.2 + V(0, 3.6, 0)
	S.c("halo", "pe", "lua", 728, 845, {"duro": 1.5, "nuvem": 0.8, "ord": -6.0, "opaco": 0.3}, {"pos": [[728, mo + V(0, 0.8, 0)], [812, mo], [845, mo - V(0, 0.6, 0)]], "esc": [[728, 2.0], [745, 4.4], [770, 6.6], [812, 8.4], [845, 5.5]], "forca": [[728, 0.0], [742, 0.45], [770, 0.62], [812, 0.66], [832, 0.6], [845, 0.0]]})
	S.c("halo", "pe", "lua", 740, 842, {"duro": 1.2, "nuvem": 1.0, "ord": -5.5, "forca": 0.22, "pos": mo}, {"esc": [[740, 1.5], [770, 4.2], [812, 5.0], [842, 3.4]], "alfa": [[740, 0], [765, 1], [830, 1], [842, 0]]})
	S.luz("ff0c20", 730, 846, V(0, 3.6, 0), 12.0, {"luz": [[730, 0], [760, 4.0], [812, 7.0], [832, 5.0], [846, 0.3]]})
	S.c("halo", "pe", "rosa", 742, 818, {"esc": 0.7, "duro": 3.0, "forca": 0.9}, {"pos": sob.map(func(x): return [x[0], V(0.45, x[1] + 0.9, 0)]), "alfa": [[742, 0], [750, 1], [812, 1], [818, 0]]})
	# tinta negra que gira e sobe
	for k in 11:
		var an := k * 0.75; var alt := 1.5 + 1.7 * fmod(k * 0.43, 1.0); var pts := []; for j in 8: var y := j / 7.0; pts.append(V(sin(an + y * 2.0) * (1.3 - 0.9 * y + 0.35 * sin(y * 7.0 + k)), y * alt, cos(an + y * 2.0) * (1.3 - 0.9 * y)))
		S.c("tubo", Supremo.tubo(pts, func(x): return 0.36 * pow(1.0 - x, 0.6) * (0.6 + 0.4 * sin(x * 13.0 + k)) + 0.02, 1, 0, 0, 44, 9), "tinta", 756 + k, 830, {"modo": 0, "compr": 4.0, "opaco": 1.0, "forca": 0.55, "ondula": 1.3, "afina": 1.0, "pl": 0.5}, {"fim": [[756 + k, 0.05], [776 + k, 1.0]], "ini": -0.1 if false else [[756, -0.1], [814, -0.1], [830, 1.0]], "rot": [[756, V(0, 0, 0)], [830, V(0, 3.0, 0)]]})
	S.p(80, 2, "tinta", 760, 832, {"pos": V(0, 0.8, 0), "forma": 1, "area": V(1.6, 1.4, 1.6), "orbita": 0.3, "vel": 1.6, "vida": 34, "laco": true, "tam": 0.6, "tam2": 1.1, "forca": 1.0, "opaco": 0.9}, {"alfa": [[760, 0], [775, 1], [815, 1], [832, 0]]})
	# redemoinho de sangue no piso
	for k in 3: S.c("anel", "chao", "sangue" if k else "tinta", 758, 852, {"pos": V(0, 0.07 + 0.06 * k, 0), "raio": [0.45, 0.62, 0.42][k], "larg": [0.5, 0.26, 0.2][k], "assim": 1.0, "filete": 1.0, "fibra": 0.1, "liso": 0.45, "come": 0.30, "fa": 1.0, "fr": 0.45, "espiral": -0.8, "turb": 0.24, "gira": 0.25 + 0.1 * k, "forca": [0.8, 0.46, 0.42][k], "opaco": 0.8 if k == 0 else 0.7}, {"esc": [[758, 2.0], [785, 6.5], [830, 7.4], [852, 6.0]], "alfa": [[758, 0], [775, 1], [840, 0.85], [852, 0]]})
	for k in 9: var h := 0.6 + (k * 37 % 10) * 0.16; _corte(S, 764 + k * 7, 15, V(0, h, 0), V(0.10 * sin(k * 2.0), 0, 0.08 * cos(k * 3.0)), 2.6 + (k % 4) * 0.8, 0.10, {"arco": 0.38, "g0": k * 0.31, "volta": 0.6, "pal": "braseiro", "fio": 0.0, "f": 1.2})
	# mergulho
	S.raio("braseiro", 813, 823, V(0, 4.6, 0), fim + V(0, 0.3, 0), 0.26, {"torto": 0.02, "ritmo": 20.0, "forca": 0.75, "opaco": 0.6}, {"alfa": [[813, 0], [816, 1], [819, 0.8], [823, 0]]}); S.raio("braseiro", 814, 821, V(0, 4.2, 0), fim + V(0, 0.3, 0), 0.05, {"torto": 0.03, "ritmo": 20.0, "forca": 0.9})
	S.p(60, 1, "cipo", 815, 842, {"pos": fim + V(0, 0.4, 0), "area": Vector3.ONE * 0.3, "radial": 0.7, "vel": 3.5, "vida": 24, "tam": 0.035, "tam2": 0.015, "estica": 0.04, "grav": -6.0, "forca": 0.75}); S.luz("ff2018", 814, 940, fim + V(0, 0.9, 0), 3.0, {"luz": [[814, 3.0], [845, 1.2], [860, 0.5], [940, 0.7]]})
	# tentáculos lustrosos que se contorcem e afundam
	for k in 17:
		var an := k * TAU / 17.0 + r.randf_range(-0.2, 0.2); var rr := r.randf_range(0.2, 2.0); var alt := r.randf_range(0.9, 2.7); var c := V(sin(an) * rr, -0.4, cos(an) * rr); var pts := [c]; var cur := r.randf_range(-0.75, 0.75)
		for y in 9: an += cur + r.randf_range(-0.35, 0.35); var x := (y + 1) / 9.0; var pa := r.randf_range(0.45, 0.8); c += V(sin(an) * pa, 0, cos(an) * pa); pts.append(V(c.x, alt * sin(PI * minf(x * 1.25, 1.0)) + 0.25 + 0.3 * sin(x * 9.0 + k), c.z))
		var gr := r.randf_range(0.07, 0.17)
		S.c("tubo", Supremo.tubo(pts, func(x): return gr * (1.0 - x * 0.85) + 0.01, 1, 0, 0, 70, 8), "carmim", 823 + k % 4, 850, {"modo": 1, "compr": 5.0, "opaco": 1.0, "forca": 0.62, "ondula": 1.0}, {"fim": [[823 + k % 4, 0.02], [832 + k % 3, 1.0]], "pos": [[823, Vector3.ZERO], [834, Vector3.ZERO], [850, V(0, -2.4, 0)]], "rot": [[823, Vector3.ZERO], [850, V(0, 0.9, 0)]], "alfa": [[823, 1], [842, 0.9], [850, 0]]})
	# erupção
	S.luz("ff2a14", 846, 940, V(0, 2.4, 0), 13.0, {"luz": [[846, 0], [848, 16.0], [854, 13.0], [864, 3.0], [900, 1.8], [940, 2.6]]})
	S.p(130, 5, "braseiro", 845, 872, {"pos": V(0, 0.2, 0), "forma": 1, "area": V(0.6, 0.2, 0.6), "vel": 19.0, "abre": 0.45, "vida": 24, "atraso": 4, "tam": 0.17, "tam2": 0.05, "estica": 0.05, "grav": -9.0, "forca": 0.95, "opaco": 0.85})
	for k in 4: S.c("coluna", "boca", "braseiro", 849 + k, 880, {"rot": V(0, k * 1.3, 0), "chama": 1.0, "base": 0.0, "reps": 3.0 + k, "sobe": 1.6, "opaco": 0.7, "forca": 1.0}, {"esc": [[849 + k, V(0.4, 1.0, 0.4)], [855 + k, V(1.7 + 0.5 * k, 8.5 - k * 0.8, 1.7 + 0.5 * k)], [880, V(2.6 + 0.5 * k, 6.5, 2.6 + 0.5 * k)]], "topo": [[849, 0.7], [855, 1.0], [880, 0.6]], "alfa": [[849 + k, 1], [860, 1], [880, 0]]})
	S.c("halo", "pe", "braseiro", 850, 876, {"pos": V(0, 2.6, 0), "duro": 1.3, "nuvem": 1.0, "estica_y": 1.25, "opaco": 0.35}, {"esc": [[850, 0.8], [855, 4.2], [876, 5.0]], "forca": [[850, 0.7], [856, 0.62], [866, 0.3], [876, 0]]})
	S.c("halo", "pe", "sangue", 847, 868, {"pos": V(0, 0.2, 0), "duro": 1.6, "estica_y": 0.28, "forca": 0.9}, {"esc": [[847, 1.0], [852, 4.8], [868, 6.0]], "alfa": [[847, 1], [856, 1], [868, 0]]})
	S.p(420, 1, "braseiro", 850, 878, {"pos": V(0, 0.3, 0), "forma": 1, "area": V(2.7, 0.4, 2.7), "vel": 17.0, "abre": 0.14, "vida": 20, "atraso": 10, "tam": 0.16, "tam2": 0.03, "estica": 0.12, "forca": 0.85, "opaco": 0.75})
	S.p(110, 3, "braseiro", 856, 896, {"forma": 2, "area": V(3.4, 0.2, 3.4), "vel": 2.6, "abre": 0.1, "vida": 26, "atraso": 14, "tam": 0.42, "tam2": 0.16, "forca": 0.55, "opaco": 0.6}); S.p(380, 1, "braseiro", 858, 905, {"pos": V(0, 1.2, 0), "forma": 1, "area": V(3.4, 3.0, 3.4), "vel": 1.0, "vida": 32, "atraso": 16, "tam": 0.05, "tam2": 0.02, "estica": 0.34, "forca": 0.75, "opaco": 0.7})
	# raízes acesas e o tapete de espinhos
	for k in 18:
		var an := k * TAU / 18.0 + r.randf_range(-0.15, 0.15); var L := r.randf_range(6.5, 11.0); var pts := _trepa(r, V(0, 0.05, 0), an, L, 0.22, 11, 0.85); var g := 0.12 + 0.045 * (k % 3)
		S.c("tubo", Supremo.tubo(pts, func(x): return g * (1.0 - x * 0.8), 1, 0, 0, 84, 8), "braseiro" if k % 3 == 0 else "sangue", 852 + k % 4, 940, {"modo": 0, "compr": L, "opaco": 1.0, "forca": 0.80, "pl": 0.14, "afina": 1.0}, {"fim": [[852, 0.05], [862, 0.55], [886, 1.05]], "acesa": [[852, 0.45], [866, 0.26], [890, 0.12], [940, 0.12]], "pulso": [[852, -0.6], [892, 1.5]]})
		for j in 2: var kk: int = 3 + j * 3; var ram := _trepa(r, pts[kk], an + (0.8 if (j + k) % 2 else -0.8), L * 0.42, 0.12, 7, 0.9); S.c("tubo", Supremo.tubo(ram, func(x): return g * 0.55 * (1.0 - x * 0.85), 1, 0, 0, 40, 6), "sangue", 860 + j * 6, 940, {"modo": 0, "compr": 3.0, "opaco": 1.0, "forca": 0.9, "afina": 1.0}, {"fim": [[860 + j * 6, 0.05], [890 + j * 8, 1.05]], "acesa": [[860, 0.32], [890, 0.12], [940, 0.12]], "pulso": [[870, -0.6], [905, 1.5]]})
	# rosa de cristal
	var pet := Supremo._petala_malha(); var i0 := 0
	for an in [[3, 0.06, 0.70, 0.0], [5, 0.24, 0.92, 0.5], [7, 0.50, 1.10, 0.2], [8, 0.80, 1.22, 0.6], [9, 1.12, 1.28, 0.3]]:
		for k in an[0]: var g: float = k * TAU / an[0] + an[3]; i0 += 1; S.c("esfera", pet, "carmim", 868, 940, {"pos": V(sin(g), 0, cos(g)) * 0.12 * an[1] + V(0, 0.35, 0), "borda": 2.4, "fb": 1.15, "filete": 0.16, "teia": 0.05, "veu": 0.16, "rep": Vector2(0.7, 0.7), "corre": Vector2(0.01, 0.02), "turb": 0.0, "preto": 0.97, "forca": 0.72, "ord": 1.0}, {"rot": [[868, V(0.05, g, 0)], [900 + i0 % 5, V(an[1], g, 0)]], "esc": [[868, 0.25], [884, 0.9], [902, an[2] * 1.75]], "alfa": [[868, 0], [874, 1]]})
	S.c("halo", "pe", "lua", 862, 940, {"pos": V(0, 1.0, 0) - P * 0.6, "duro": 1.2, "nuvem": 0.7, "ord": -5.0}, {"esc": [[862, 2.0], [900, 4.8], [940, 5.2]], "forca": [[862, 0.0], [885, 0.35], [905, 0.5], [940, 0.45]]})
	S.p(260, 0, "carmim", 868, 940, {"pos": V(0, 1.0, 0), "forma": 1, "area": V(2.4, 1.6, 2.4), "vel": 2.2, "abre": 0.35, "vida": 48, "laco": true, "tam": 0.045, "tam2": 0.02, "turbi": 0.3, "forca": 1.2}, {"alfa": [[868, 0], [885, 1]]})
# ------------------------------------------------------------------ 6. JAULA DE LUZ E SOL MORTO
static func _cubo(S: Supremo, a: float, b: float, de: Vector3, ate: Vector3, l: float, o := {}, cur := {}) -> void:
	S.c("moldura", "caixa", "anil", a, b, {"linha": 0.10, "vidro": 0.12, "canto": 0.9, "forca": 1.3, "opaco": 0.2}.merged(o, true), {"pos": [[a, de], [a + (b - a) * 0.35, de.lerp(ate, 0.8)], [b, ate]], "esc": [[a, l * 0.3], [a + 3, l], [b - 4, l], [b, 0.0]], "rot": [[a, V(0, 0, 0)], [b, V(1.6, 2.4, 0.8)]]}.merged(cur, true))
static func _pixels(S: Supremo, n: int, a: float, d: float, pos: Vector3, vel: float, o := {}) -> void:
	S.p(n, 7, o.get("pal", "anil"), a, a + d, {"pos": pos, "area": Vector3.ONE * 0.3, "radial": 1.0, "vel": vel, "freio": 2.0, "vida": d - 2, "tam": 0.055, "tam2": 0.03, "forca": 1.4, "opaco": 0.4}.merged(o, true))
static func _pilar(S: Supremo, a: float, b: float, pos: Vector3, larg: float, alt: float, pal := "anil", sobe := 0.0, forte := 1.0, inc := 0.0) -> void:   ## prisma de luz de quinas retas
	var g := Node3D.new(); S._poe(g, a, b, {"rot": V(inc, 0.4, inc * 0.6)}, {"pos": [[a, pos - V(0, alt * 0.25 * signf(sobe), 0)], [a + 4, pos], [b, pos + V(0, sobe, 0)]]}); var ee := [[a, V(larg, 0.05, larg)], [a + 3, V(larg, alt, larg)], [b, V(larg * 0.8, alt * 1.05, larg * 0.8)]]; var al := [[a, 1.0], [lerpf(a, b, 0.55), 0.9], [b, 0.0]]
	S.c("moldura", "caixa", pal, a, b, {"pai": g, "pos": V(0, alt * 0.5, 0), "linha": 0.10, "vidro": 0.75 * forte, "canto": 0.3, "forca": 1.15 * forte, "opaco": 0.35}, {"esc": ee, "alfa": al}); S.c("halo", "pe", pal, a, b, {"pai": g, "pos": V(0, alt * 0.45, 0), "duro": 2.4, "estica_y": 2.0, "forca": 0.38 * forte}, {"esc": [[a, alt * 0.3], [a + 4, alt * 0.5], [b, alt * 0.45]], "alfa": al})
static func jaula(S: Supremo) -> void:
	S.F0 = 541; S.F1 = 1070
	var P := S.perto; var T := V(0, 0, 7.4); var mao := V(0.2, 1.35, 0.8); var lad := P.cross(Vector3.UP).normalized()
	# tiros de cubo com aro na boca
	for a in [543.0, 550.0, 558.0, 592.0]:
		var alvo := T + V(0.3 * sin(a), 1.2, 0)
		S.c("anel", "chao", "anil", a, a + 9, {"rot": V(PI / 2, 0, 0), "raio": 0.8, "larg": 0.06, "liso": 1.0, "fio": 0.9, "forca": 1.0}, {"pos": [[a, mao], [a + 9, mao + V(0, 0, 0.8)]], "esc": [[a, 0.08], [a + 3, 0.34], [a + 9, 0.40]], "alfa": [[a, 1], [a + 9, 0]]})
		S.raio("anil", a + 1, a + 7, mao, alvo, 0.03, {"ritmo": 0.0, "forca": 1.2}, {"alfa": [[a + 1, 0.4], [a + 3, 1], [a + 7, 0]]}); _cubo(S, a, a + 5, mao, alvo, 0.16); S.c("halo", "pe", "anil", a - 1, a + 8, {"pos": mao, "esc": 0.6, "duro": 4.0, "risco": 0.4, "forca": 1.2}, {"alfa": [[a - 1, 0], [a, 1], [a + 8, 0]]})
		S.c("raios", "pe", "anil", a + 4, a + 16, {"pos": alvo, "esc": 1.3, "qtd": 6.0, "fino": 7.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.5}, {"alcance": [[a + 4, 0.4], [a + 7, 1.0], [a + 16, 0.6]], "alfa": [[a + 4, 1], [a + 8, 0.9], [a + 16, 0]]}); _pixels(S, 70, a + 4, 20, alvo, 6.0)
		for k in 7: var d := V(sin(k * 2.4 + a), 0.5 * cos(k * 1.7) + 0.3, cos(k * 2.4 + a)); _cubo(S, a + 4 + k % 3, a + 22 + k * 3, alvo, alvo + d * (0.9 + 0.12 * k), 0.12 + 0.05 * (k % 3))
		S.luz("4048ff", a + 3, a + 18, alvo, 4.0, {"luz": [[a + 3, 3.0], [a + 18, 0]]})
	for k in 3: var c := T + V(0.9 * sin(k * 2.1), 2.4 + 0.3 * k, 0.9 * cos(k * 2.1)); _cubo(S, 574 + k * 2, 602, c, c + V(0, 0.25, 0), 0.20, {"tracejado": 0.4}); S.c("halo", "pe", "anil", 574 + k * 2, 602, {"pos": c, "esc": 0.4, "duro": 4.0, "risco": 0.5, "forca": 0.8}, {"alfa": [[574, 0], [580, 1], [596, 1], [602, 0]]})
	S.c("moldura", "pe", "anil", 580, 602, {"pos": T + V(0, 2.3, 0), "rot": V(0, atan2(P.x, P.z) + 0.25, 0), "linha": 0.05, "vidro": 0.03, "canto": 0.35, "forca": 1.1}, {"esc": [[580, V(0.2, 0.2, 1)], [585, V(0.95, 0.95, 1)], [602, V(1.05, 1.05, 1)]], "alfa": [[580, 0], [584, 1], [594, 0.9], [602, 0]]})
	# aros que rodam com lascas coloridas
	for k in 7: _corte(S, 603 + k * 3.6, 12, T + V(0, 1.0 + 0.16 * (k % 3), 0), V(0.12 * sin(k * 2.0), 0, 0.12 * cos(k * 1.7)), 2.6 + 0.2 * (k % 3), 0.17, {"arco": 0.7, "g0": k * 0.37, "volta": 1.0, "pal": "anil", "fio": 1.2})
	for k in 2: S.c("anel", "chao", "anil", 605 + k * 8, 636, {"pos": T + V(0, 1.15 + 0.15 * k, 0), "rot": V(0.10, 0, 0.08 - 0.16 * k), "raio": 0.80, "larg": 0.045, "liso": 0.85, "cheio": 0.5, "fa": 1.0, "gira": 1.6, "fio": 1.0, "forca": 1.3, "arco": 0.93}, {"esc": [[605 + k * 8, 1.0], [610 + k * 8, 3.0], [636, 3.3]], "inicio": [[605, 0.0], [636, 3.2]], "alfa": [[605 + k * 8, 0], [608 + k * 8, 1], [628, 1], [636, 0]]})
	for k in 5: S.p(36, 1, ["rosa", "brasa", "prata", "anil", "verde"][k], 608, 640, {"pos": T + V(0, 1.1, 0), "forma": 2, "area": V(1.2, 0.5, 1.2), "radial": 0.8, "orbita": 0.5, "vel": 2.0, "vida": 16, "atraso": 16, "tam": 0.03, "tam2": 0.015, "estica": 0.04, "forca": 1.4})
	S.luz("4850ff", 603, 660, T + V(0, 1.8, 0), 6.0, {"luz": [[603, 0], [610, 2.0], [630, 2.0], [640, 4.0], [660, 0]]})
	# a jaula: cantos, paredes de riscos, quadro no chão
	var M := 3.1; var Q := [V(-M, 0, -M), V(M, 0, -M), V(M, 0, M), V(-M, 0, M)]
	S.c("moldura", "caixa", "anil", 633, 653, {"linha": 0.022, "vidro": 0.05, "canto": 0.8, "cacos": 0.4, "forca": 1.35}, {"pos": [[633, T + V(0, 0.1, 0)], [639, T + V(0, 1.6, 0)]], "esc": [[633, V(2 * M, 0.1, 2 * M)], [639, V(2 * M, 3.2, 2 * M)]], "alfa": [[633, 0.4], [636, 1], [642, 1], [649, 0]], "progr": [[633, 0.0], [637, 1.0]]})
	S.c("moldura", "chao", "anil", 635, 652, {"pos": T + V(0, 1.6, 0), "esc": M, "linha": 0.03, "vidro": 0.04, "canto": 0.3, "forca": 1.2}, {"alfa": [[635, 0], [638, 1], [644, 1], [652, 0]]})
	S.c("moldura", "chao", "anil", 634, 850, {"pos": T + V(0, 0.04, 0), "esc": M, "linha": 0.022, "canto": 0.5}, {"vidro": [[634, 0.6], [645, 0.28], [690, 0.16], [720, 0.08], [850, 0.05]], "forca": [[634, 1.4], [700, 1.0], [712, 0.35], [797, 0.35], [804, 1.4], [826, 1.0], [840, 0.0]], "alfa": [[634, 0.5], [638, 1], [850, 1]]})
	S.c("moldura", "chao", "anil", 800, 836, {"pos": T + V(0, 0.05, 0), "esc": M * 0.82, "linha": 0.018, "vidro": 0.0, "canto": 0.0, "forca": 0.8}, {"alfa": [[800, 0], [806, 1], [824, 1], [836, 0]]})
	for k in 4:
		var a0: Vector3 = T + Q[k]; var a1: Vector3 = T + Q[(k + 1) % 4]
		S.parede("coluna", "anil", 634, 652, a0, a1, 3.2, {"reps": 4.0, "sobe": 0.9, "risca": 1.0, "forca": 0.62}, {"topo": [[634, 0.1], [639, 1.2]], "alfa": [[634, 1], [642, 1], [648, 0]]}); S.parede("moldura", "anil", 646, 684, a0, a1, 1.3, {"linha": 0.02, "vidro": 0.02, "canto": 0.2, "cacos": 0.6, "forca": 0.6}, {"alfa": [[646, 0], [650, 0.8], [670, 0.5], [684, 0]]})
		for h in [0.12, 3.2]: S.c("moldura", "caixa", "anil", 634, 653, {"pos": a0 + V(0, h, 0), "esc": 0.17, "linha": 0.12, "vidro": 0.5, "forca": 1.5, "rot": V(0, 0.5, 0)}, {"alfa": [[634, 0], [637, 1], [642, 1], [649, 0]]})
		S.parede("moldura", "anil", 696, 716, a0, a1, 0.9, {"linha": 0.02, "vidro": 0.05, "tracejado": 1.0, "cacos": 0.7, "forca": 0.6}, {"alfa": [[696, 0], [701, 1], [716, 0]]})
	# chuva de números com franja de cor
	for k in 3: S.p(420, 4, ["azulado", "rosa", "verde"][k], 678, [712, 694, 694][k], {"pos": P * 2.0 + V(0, 0.07 + 0.01 * k, 0) + lad * 0.07 * k, "semente": 41, "deita": 1.0, "forma": 6, "area": V(7.0, 0.02, 5.0), "dir": P, "vel": 3.2, "abre": 0.1, "vida": 28, "atraso": 6, "tam": 0.24, "tam2": 0.30, "forca": [0.95, 0.6, 0.6][k]}, {"alfa": [[678, 0], [684, 1], [698, 0.9], [712, 0]] if k == 0 else [[678, 0], [683, 0.9], [688, 0.6], [694, 0]]})
	S.c("raios", "pe", "azulado", 680, 704, {"pos": P * 4.5 + V(0, 0.2, 0), "esc": 6.0, "qtd": 6.0, "fino": 5.0, "baixo": 0.9, "outra": "a03060", "corte_az": 0.5, "forca": 0.08}, {"alfa": [[680, 0], [687, 1], [704, 0]]})
	# borda do domínio
	for k in 4: var d := V(sin(0.35 + k * PI / 2), 0, cos(0.35 + k * PI / 2)); var e := V(d.z, 0, -d.x); for j in 3: S.raio("anil", 688, 850, T + d * (9.0 + j * 0.35) - e * 9.0, T + d * (9.0 + j * 0.35) + e * 9.0, 0.03 + 0.02 * (j % 2), {"ritmo": 5.0, "forca": 0.55}, {"alfa": [[688, 0], [700, 1], [835, 0.8], [850, 0]]})
	S.p(120, 7, "anil", 690, 850, {"pos": T + V(0, 1.0, 0), "forma": 2, "area": V(9.5, 3.0, 9.5), "vel": 0.3, "vida": 50, "laco": true, "tam": 0.08, "tam2": 0.05, "forca": 0.6}, {"alfa": [[690, 0], [705, 1], [835, 0.8], [850, 0]]})
	# orbe na mão e pilares que martelam
	for h in [1.0, 0.0]: S.c("halo", "pe", "anil", 716, 822, {"pos": mao * V(1, h, 1) + V(0, 0.12 * (1.0 - h), 0), "duro": 3.5, "risco": 0.45 * h, "forca": 1.35 if h > 0 else 0.55, "estica_y": 1.0}, {"esc": [[716, 0.1], [730, 0.45], [738, 0.8], [815, 0.8], [822, 0.2]], "alfa": [[716, 0], [726, 1], [815, 1], [822, 0]]})
	S.c("raios", "pe", "anil", 730, 822, {"pos": mao, "esc": 0.9, "qtd": 7.0, "fino": 8.0, "baixo": 1.0, "mistura": 0.0, "corre": 0.3, "forca": 1.1})
	for k in 9:
		var a := 735.0 + k * 6.4; var o := T + V(sin(k * 2.7) * 0.7, 0, cos(k * 1.9) * 0.6); _pilar(S, a, a + 11, o, 0.72, 3.5, "anil", 0.0, 1.25, 0.05 * sin(k * 3.0)); _pixels(S, 110, a + 1, 20, o + V(0, 1.6, 0), 8.5, {"tam": 0.10, "tam2": 0.05, "area": V(0.4, 1.2, 0.4)}); S.c("moldura", "caixa", "azulado", a + 2, a + 13, {"pos": o + V(0.35, 1.3, -0.2), "esc": V(0.7, 2.5, 0.5), "rot": V(0, 0.5, 0.05), "linha": 0.05, "vidro": 0.03, "tracejado": 0.8, "forca": 0.8}, {"alfa": [[a + 2, 1], [a + 13, 0]]}); S.raio("anil", a, a + 5, mao, o + V(0, 1.3, 0), 0.022, {"ritmo": 0.0}, {"alfa": [[a, 1], [a + 5, 0]]})
		S.c("raios", "pe", "anil", a, a + 9, {"pos": o + V(0, 1.4, 0), "esc": 1.5, "qtd": 7.0, "fino": 7.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.1}, {"alfa": [[a, 1], [a + 9, 0]]}); S.luz("4048ff", a, a + 9, o + V(0, 1.5, 0), 6.0, {"luz": [[a, 3.0], [a + 9, 0]]})
	# quatro colunas nos cantos e a erupção
	for k in 4: _pilar(S, 796 + k * 1.5, 827, T + Q[k], 0.36, 2.9, "anil", 0.0, 1.4); _pixels(S, 200, 822, 28, T + Q[k] + V(0, 1.8, 0), 3.0, {"area": V(0.25, 2.8, 0.25), "radial": 0.1, "vel": 4.0, "tam": 0.07}); S.c("coluna", "tubo", "anil", 822, 836, {"pos": T + Q[k], "esc": V(0.28, 5.0, 0.28), "reps": 1.0, "sobe": 1.8, "forca": 1.1}, {"alfa": [[822, 0], [825, 1], [836, 0]]})
	for k in 3: S.c("coluna", "tubo", ["prata", "anil", "azulado"][k], 822, 842, {"pos": T, "reps": 1.0 + k, "sobe": 2.4, "forca": [0.6, 0.6, 0.45][k], "topo": 1.4}, {"esc": [[822, V(0.1, 1.0, 0.1)], [826, V(0.55 + 0.4 * k, 9.0, 0.55 + 0.4 * k)], [842, V(0.3 + 0.5 * k, 9.0, 0.3 + 0.5 * k)]], "alfa": [[822, 1], [829, 1], [837, 0]]})
	S.p(420, 7, "anil", 823, 856, {"pos": T + V(0, 0.2, 0), "forma": 1, "area": V(1.9, 1.2, 1.9), "vel": 13.0, "abre": 0.30, "freio": 1.2, "vida": 30, "atraso": 8, "tam": 0.12, "tam2": 0.05, "forca": 0.62, "grav": -3.0}); S.p(160, 1, "rosa", 824, 846, {"pos": T + V(0, 0.2, 0), "forma": 2, "area": V(2.5, 0.2, 2.5), "vel": 3.0, "abre": 0.5, "vida": 20, "tam": 0.05, "tam2": 0.02, "estica": 0.05, "forca": 1.3})
	for k in 4: S.c("anel", "chao", ["rubro2", "rosa", "azulado", "anil"][k], 823, 848, {"pos": T + V(0, 0.08 + 0.03 * k, 0), "raio": 0.80 + 0.02 * k, "larg": 0.07, "fa": 2.0, "gira": 0.4, "turb": 0.07, "fio": 0.6, "forca": 1.15}, {"esc": [[823, 1.6], [828, 4.0], [848, 4.7]], "come": [[823, 0], [831, 0.15], [840, 0.8 if k < 3 else 0.45], [848, 1.0]]})
	S.luz("5058ff", 822, 850, T + V(0, 2.5, 0), 9.0, {"luz": [[822, 0], [826, 7.0], [834, 3.0], [850, 0]]})
	# segunda parte, em volta de quem lança: arcos, círculo violeta e relógio de runas
	for k in 7: S.c("anel", "chao", "gelo", 856 + k * 2, 884 + k * 2, {"pos": V(0, 3.0, 0) + lad * 0.6 * (k % 3 - 1), "rot": V(PI / 2 + 0.25 * sin(k * 2.0), atan2(P.x, P.z) + 0.4 * cos(k * 3.0), 0), "esc": 1.9 + 0.32 * k, "raio": 0.88, "larg": 0.02, "filete": 0.0, "fio": 0.8, "arco": 0.22 + 0.03 * k, "forca": 0.95}, {"inicio": [[856, k * 0.3], [900, k * 0.3 + 1.3]], "alfa": [[856 + k * 2, 0], [861 + k * 2, 0.9], [872 + k * 2, 0.45], [884 + k * 2, 0]]})
	S.c("marca", "chao", "violeta", 868, 912, {"mapa": "arcano", "pos": V(0, 0.05, 0), "esc": 2.1, "gira": 0.5, "forca": 1.9, "opaco": 0.2}, {"aparece": [[868, 0.0], [876, 1.0]], "alfa": [[868, 0.4], [874, 1], [902, 0.9], [912, 0]]}); S.luz("c060ff", 868, 912, V(0, 0.9, 0) + P * 0.8, 3.6, {"luz": [[868, 0], [876, 2.6], [900, 2.0], [912, 0]]})
	var ro := V(PI / 2, atan2(P.x, P.z), 0); var al := V(0, 3.0, 0)
	S.c("marca", "chao", "prata", 870, 896, {"mapa": "arcano", "pos": al, "rot": ro, "gira": -0.8, "forca": 1.2}, {"esc": [[870, 0.2], [876, 0.95], [896, 1.05]], "alfa": [[870, 0], [874, 1], [886, 0.8], [896, 0]]}); S.c("anel", "chao", "gelo", 870, 898, {"pos": al, "rot": ro, "raio": 0.5, "larg": 0.10, "fa": 3.0, "gira": 0.4, "fio": 0.6, "forca": 0.9}, {"esc": [[870, 0.2], [877, 1.0], [898, 1.1]], "alfa": [[870, 0], [875, 1], [888, 0.7], [898, 0]]})
	for d in [["violeta", 868, 912, 2.1, 0.05, V(0, 0, 0)], ["teal", 902, 948, 2.5, 0.06, V(0, 0, 0)], ["violeta", 870, 898, 0.98, 3.0, ro]]: S.c("anel", "chao", d[0], d[1], d[2], {"pos": V(0, d[4], 0), "rot": d[5], "esc": d[3], "raio": 0.88, "larg": 0.035, "liso": 0.8, "cheio": 0.7, "turb": 0.0, "fio": 0.6, "forca": 1.1}, {"alfa": [[d[1], 0], [d[1] + 8, 1], [d[2] - 9, 0.9], [d[2], 0]]})
	S.c("halo", "pe", "gelo", 868, 936, {"pos": al, "esc": 0.4, "duro": 3.5, "forca": 1.3}, {"alfa": [[868, 0], [874, 1], [930, 0.8], [936, 0]]}); S.c("marca", "chao", "gelo", 876, 916, {"mapa": "arcano", "pos": V(0, 2.05, 0) - lad * 0.45, "rot": ro, "esc": 0.28, "gira": 1.5, "forca": 1.8}, {"alfa": [[876, 0], [882, 1], [908, 1], [916, 0]]})
	# círculo verde-água, halos empilhados e fio de raio
	S.c("marca", "chao", "teal", 902, 948, {"mapa": "arcano", "pos": V(0, 0.06, 0), "esc": 2.5, "gira": -0.4, "forca": 1.9, "opaco": 0.2}, {"aparece": [[902, 0.0], [910, 1.0]], "alfa": [[902, 0.5], [908, 1], [938, 1], [948, 0]]}); S.luz("40e8e0", 902, 948, V(0, 1.0, 0) + P * 0.6, 4.2, {"luz": [[902, 0], [910, 2.6], [934, 4.0], [948, 0]]}); S.c("anel", "chao", "teal", 902, 948, {"pos": V(0, 0.04, 0), "esc": 2.6, "raio": 0.5, "larg": 0.01, "forca": 0.0, "dentro": 0.5}, {"alfa": [[902, 0], [910, 0.7], [934, 1], [948, 0]]})
	for k in 5:
		var ci := []; for j in 25: ci.append(V(cos(TAU * j / 24.0), 0.05 * sin(TAU * j / 24.0), sin(TAU * j / 24.0)))
		S.c("tubo", Supremo.tubo(ci, func(_x): return 0.045, 1, 0, 0, 72, 7), "gelo", 928 + k, 947, {"modo": 2, "ini": -0.5, "compr": 5.0, "forca": 1.3, "pos": V(0, [0.12, 1.0, 1.95, 2.5, 3.0][k], 0)}, {"esc": [[928 + k, 0.2], [933 + k, [1.6, 1.0, 1.35, 0.6, 0.68][k]], [947, [1.7, 1.05, 1.4, 0.5, 0.56][k]]], "rot": [[928, V(0.10, 0, 0.05 * k)], [947, V(0.10, 3.0, 0.05 * k)]], "alfa": [[928 + k, 0], [932 + k, 1], [940, 1], [947, 0]]})
	for k in 2: S.c("coluna", "tubo", "gelo", 929, 946, {"reps": 2.0 + 2 * k, "sobe": 1.4, "forca": 0.55, "topo": 1.1}, {"esc": [[929, V(1.4 - 0.4 * k, 0.1, 1.4 - 0.4 * k)], [934, V(1.4 - 0.4 * k, 1.7, 1.4 - 0.4 * k)]], "alfa": [[929, 0], [933, 1], [939, 0.9], [946, 0]]})
	S.raio("teal", 930, 947, V(0, 1.6, 0), V(0, 9.0, 0), 0.035, {"torto": 0.05, "ritmo": 15.0, "forca": 1.0}); S.c("halo", "pe", "gelo", 930, 947, {"pos": V(0, 1.3, 0), "esc": 1.5, "duro": 3.0, "risco": 0.35, "forca": 0.9}, {"alfa": [[930, 0], [934, 1], [947, 0]]}); _pixels(S, 170, 938, 28, V(0, 1.3, 0), 1.2, {"pal": "gelo", "area": V(0.9, 1.3, 0.9), "tam": 0.035, "tam2": 0.015})
	# o sol e o mundo dele
	var sol := V(0, 5.0, 0); var G := 8.6; var fimt := [[1048, 1.0], [1070, 0.0]]
	S.c("esfera", "bola", "gelo", 962, 982, {"pos": sol, "borda": 4.0, "fb": 1.1, "teia": 0.10, "rep": Vector2(2, 1), "turb": 0.05, "iris": 0.8, "forca": 0.55}, {"esc": [[962, 0.2], [969, 1.8], [982, 2.4]], "alfa": [[962, 1], [971, 0.9], [982, 0]]})
	S.c("halo", "pe", "gelo", 960, 1070, {"pos": sol, "duro": 3.6, "ord": 1.0}, {"esc": [[960, 0.3], [966, 1.5], [1040, 1.2], [1064, 0.8]], "forca": [[960, 0.5], [966, 1.1], [1036, 0.9], [1056, 0.4], [1070, 0]]})
	S.c("esfera", "bola", "prata", 962, 1066, {"pos": sol, "borda": 0.6, "fb": 0.4, "veu": 1.6, "forca": 1.0, "ord": 1.2}, {"esc": [[962, 0.1], [967, 0.27], [1050, 0.27], [1066, 0.25]], "alfa": [[962, 1], [1052, 1], [1066, 0]]}); S.c("esfera", "bola", "nanquim", 1034, 1070, {"borda": 1.0, "fb": 0.0, "teia": 0.0, "preto": 1.0, "esc": 0.27, "ord": 1.5}, {"pos": [[1034, sol + P * 0.5 + lad * 1.0], [1054, sol + P * 0.5 + lad * 0.12], [1070, sol + P * 0.5]], "alfa": [[1034, 0], [1040, 1], [1070, 1]]})
	S.c("raios", "pe", "gelo", 964, 1062, {"pos": sol, "esc": 1.05, "qtd": 14.0, "fino": 6.0, "baixo": 1.0, "mistura": 0.0, "corre": 0.10, "forca": 1.5}, {"alcance": [[964, 0.3], [969, 1.0], [1030, 0.7], [1050, 0.3]], "alfa": [[964, 1], [1040, 0.8], [1062, 0]]})
	for k in 2: S.raio(["gelo", "prata"][k], 964, 1066, sol - V(0, 0.35, 0), V(0, 0.05, 0), [0.09, 0.03][k], {"torto": 0.0, "ritmo": 0.0, "forca": 1.0}, {"cresce": [[964, 0.1], [970, 1.0]], "alfa": [[964, 1], [1046, 1], [1066, 0]]})
	S.c("coluna", "tubo", "gelo", 966, 1068, {"esc": V(0.30, 2.4, 0.30), "reps": 1.0, "sobe": 0.8, "risca": 0.6, "forca": 0.9}, {"alfa": [[966, 0], [970, 1], [1000, 0.7], [1050, 0.5], [1068, 0]]}); S.c("halo", "pe", "gelo", 964, 1068, {"pos": V(0, 0.25, 0) + P * 0.2, "duro": 2.2, "estica_y": 0.35, "forca": 1.1}, {"esc": [[964, 0.5], [970, 3.0], [1068, 2.2]], "alfa": [[964, 0], [968, 1], [1000, 0.8], [1048, 0.7], [1068, 0]]})
	for k in 6: var an: float = [-1.25, -1.05, 1.15, 1.32, -2.0, 2.1][k]; var di := P * cos(an) + lad * sin(an); _pilar(S, 966 + k * 1.5, 986 + k, di * [7.0, 6.2, 6.4, 7.2, 5.6, 5.8][k], 0.42 + 0.05 * (k % 3), 2.2 + 0.3 * (k % 2), "gelo", 1.0, 0.95, 0.07)
	for k in 10: var an := 0.8 + (TAU - 1.6) * k / 9.0; var di := P * cos(an) + lad * sin(an); var a := 973 + (k * 5 % 9); var b := 1003 + (k * 3 % 8); S.c("moldura", "caixa", "vidro_c", a, b, {"pos": di * (5.0 + 2.6 * fmod(k * 0.618, 1.0)) + V(0, 6.5, 0), "rot": V(0.05 * sin(k * 2.0), 0.5, 0.05 * cos(k * 3.0)), "linha": 0.06, "vidro": 0.8, "canto": 0.0, "forca": 0.40, "opaco": 0.35}, {"esc": [[a, V(0.4, 1.0, 0.4)], [a + 6, V(0.42 + 0.05 * (k % 4), 13.0, 0.42)], [b, V(0.42, 14.0, 0.42)]], "alfa": [[a, 0], [a + 4, 1], [b - 12, 0.9], [b, 0]]})
	S.c("anel", "chao", "gelo", 964, 1070, {"pos": V(0, 0.05, 0), "raio": 0.945, "larg": 0.010, "liso": 1.0, "turb": 0.0, "fio": 0.45, "dentro": 0.10, "forca": 0.9}, {"esc": [[964, 0.8], [972, G], [1070, G * 1.03]], "alfa": [[964, 1]] + fimt})
	S.c("anel", "chao", "estrelas", 966, 1070, {"pos": V(0, 0.03, 0), "raio": 0.30, "larg": 0.60, "assim": 1.0, "fa": 3.0, "fr": 1.2, "espiral": 0.6, "gira": 0.05, "turb": 0.10, "fibra": 0.8, "forca": 0.17, "dentro": 0.62}, {"esc": [[966, 1.0], [974, G], [1070, G]], "alfa": [[966, 0], [974, 1]] + fimt})
	S.c("marca", "chao", "gelo", 966, 1070, {"mapa": "runas", "faixa": true, "voltas": 2.0, "aro": Vector2(0.77, 0.90), "pos": V(0, 0.07, 0), "gira": 0.10, "forca": 1.6, "opaco": 0.3}, {"esc": [[966, 2.0], [974, G], [1070, G]], "alfa": [[966, 0], [973, 1]] + fimt})
	for k in 2: S.c("anel", "chao", "gelo", 970, 1070, {"pos": V(0, 0.08, 0), "esc": [2.0, 3.1][k], "raio": 0.85, "larg": 0.05, "fa": 3.0, "gira": 0.2 - 0.3 * k, "fio": 0.4, "forca": 0.6}, {"alfa": [[970, 0], [978, 1]] + fimt})
	for k in 2: S.c("coluna", "tubo", "estrelas", 968, 1070, {"rot": V(0, k * 1.0, 0), "reps": 2.0 + k, "sobe": 0.10, "risca": 1.0, "forca": 0.20, "topo": 1.0}, {"esc": [[968, V(G * 0.96, 0.3, G * 0.96)], [984, V(G * (0.96 - 0.1 * k), 3.6 + k * 1.6, G * (0.96 - 0.1 * k))]], "alfa": [[968, 0], [980, 1]] + fimt})
	var fd := -P * 11.0
	S.c("halo", "pe", "estrelas", 962, 1070, {"pos": fd + V(0, 4.0, 0), "esc": 19.0, "duro": 0.9, "nuvem": 1.0, "estica_y": 0.55, "forca": 0.40, "ord": -9.0}, {"alfa": [[962, 0], [972, 1]] + fimt})
	for k in 4: S.parede("coluna", "verde" if k % 2 == 0 else "estrelas", 964, 1070, fd + lad * (-9.0 + k * 3.4) + V(0, 2.6 + (k % 2) * 1.2, 0), fd + lad * (-4.5 + k * 3.6) + V(0, 4.0 + (k % 3), 0) * V(1, 0, 1) + V(0, 0, 0), 3.6, {"reps": 1.2, "sobe": 0.06, "risca": 1.0, "pontas": 1.0, "forca": 0.24, "ord": -8.0}, {"alfa": [[964, 0], [976, 0.9]] + fimt})
	S.p(330, 0, "estrelas", 962, 1070, {"pos": fd + V(0, 5.0, 0), "forma": 6, "area": lad.abs() * 13.0 + V(0, 5.0, 0) + P.abs() * 1.5, "vel": 0.05, "vida": 60, "laco": true, "tam": 0.06, "tam2": 0.03, "forca": 1.1, "ord": -7.0}, {"alfa": [[962, 0], [974, 1]] + fimt}); S.p(110, 0, "gelo", 968, 1070, {"pos": V(0, 1.6, 0), "forma": 1, "area": V(6.5, 3.4, 6.5), "vel": 0.7, "vida": 50, "laco": true, "tam": 0.05, "tam2": 0.02, "forca": 1.3, "turbi": 0.3}, {"alfa": [[968, 0], [978, 1]] + fimt})
	for k in [1, 2, 3, 4]:   # bolhas que prendem os inimigos
		var an: float = [0.0, 1.35, 2.2, -2.2, -1.35][k]; var o := (P * cos(an) + lad * sin(an)) * 4.6 + V(0, 0.9, 0); S.c("esfera", "bola", "gelo", 974 + k, 1062, {"borda": 2.4, "fb": 0.9, "teia": 0.10, "filete": 0.35, "rep": Vector2(2, 1), "turb": 0.04, "iris": 0.6, "forca": 0.55}, {"pos": [[974 + k, o], [1062, o + V(0, 0.4, 0)]], "esc": [[974 + k, 0.1], [984 + k, 0.62], [1062, 0.55]], "alfa": [[974, 1], [1046, 0.9], [1062, 0]]})
	for k in 3: S.c("halo", "pe", ["teal", "estrelas", "verde"][k % 3], 966, 1070, {"pos": fd * 0.8 + lad * (-5.5 + 5.0 * k) + V(0, 5.0 + 1.3 * sin(k * 2.2), 0), "esc": 4.0 + 0.8 * (k % 3), "duro": 1.6, "nuvem": 1.0, "estica_y": 0.45, "forca": 0.42, "ord": -8.5}, {"alfa": [[966, 0], [980, 1]] + fimt})
	S.c("halo", "pe", "vidro_c", 964, 1070, {"pos": V(0, 0.5, 0), "esc": 13.0, "duro": 1.6, "nuvem": 0.6, "estica_y": 0.26, "forca": 0.55, "ord": -3.0}, {"alfa": [[964, 0], [972, 1]] + fimt})
	S.luz("a8e0f0", 962, 1070, V(0, 5.0, 0), 20.0, {"luz": [[962, 0], [968, 10.0], [990, 6.0], [1046, 4.5], [1070, 0]]})

# ------------------------------------------------------------------ cenários do estúdio (só para o treino)
static var CENA := {
	6: {"y0": 345, "y1": 700, "pitch": 22.0, "fov": 40.0, "alt": 5.4, "org": V(0, 0, -20.0), "giro": -2.52, "fundo": "010102", "amb": "a8a8b4", "ambe": 0.42, "glow": 0.6, "piso": {"ca": "68646a", "cb": "2a282d", "junta": "161618", "longe": 44.0, "lado": 1.9, "gira": 0.55, "fina": 0.004, "sujo": 0.35, "brilho": 0.35}, "arma": "raio_a", "roupa": "pano",
		"cam": [[541, 14.0, 24.0, 1.3, -1.1], [630, 14.0, 24.0, 1.3, -1.1], [646, 14.0, 24.0, 1.5, -1.6], [668, 13.0, 26.0, 1.2, -1.4], [690, 14.0, 24.0, 1.3, -1.0], [850, 14.0, 24.0, 1.4, -1.2], [852, 14.0, 6.0, 2.3, 0.0], [945, 14.0, 6.0, 2.3, 0.0], [962, 16.0, 6.0, 2.6, 0.0], [1070, 16.0, 6.0, 2.6, 0.0]],
		"luzes": [[V(0, 9, -20), "f0f0ff", 1.6, 20.0, 0.2]], "alvos": [["golem", V(-4.31, 0, -26.0), 0.8, 0, 852], ["golem", V(-5.8, 0, -20.5), 0.8, 852, 1070], ["golem", V(5.8, 0, -20.5), 0.8, 852, 1070]], "poses": [[541, "disparar", 1.0], [556, "disparar", 1.0], [590, "disparar", 1.0], [603, "girar", 1.0], [632, "conjurar", 1.0], [660, "parado", 1.0], [716, "conjurar", 0.4], [822, "golpe2", 1.0], [850, "parado", 1.0], [866, "invocar", 0.6]]},
	5: {"y0": 345, "y1": 700, "pitch": 30.0, "fov": 30.0, "alt": 5.4, "org": V(0, 0, -20.0), "giro": 2.6, "es": 1.25, "fundo": "000000", "amb": "b8b0a8", "ambe": 0.10, "cai": V(1.1, 0, -12.5) - V(0, 0, -20), "glow": 0.55, "piso": {"ca": "6a6864", "cb": "6a6864", "junta": "565450", "longe": 21.0, "lado": 400.0, "fina": 0.0, "sujo": 0.5, "brilho": 0.25}, "arma": "sombra_a", "roupa": "pano",
		"cam": [[541, 26.0, 30.0, 0.0, 0.0], [728, 26.0, 29.0, 0.3, 0.0], [755, 27.0, 22.0, 1.6, 0.0], [790, 28.0, 12.0, 2.4, 0.0], [830, 28.0, 14.0, 1.6, 0.0], [848, 28.0, 18.0, 1.4, 0.0], [870, 28.0, 24.0, 1.4, 0.0], [905, 27.0, 26.0, 0.7, 0.0], [940, 27.0, 26.0, 0.7, 0.0]],
		"voa": [[728, 0.0], [745, 2.3], [765, 3.0], [812, 3.3]], "some": [[541, true], [690, false]], "luzes": [[V(0, 9, -20), "fff4ec", 3.2, 20.0, 0.1]], "alvos": [["bandido", 3.29], ["bandido", 4.52], ["bandido", 5.70], ["bandido", 6.85], ["bandido", 8.05]].map(func(x): return [x[0], V(0, 0, -20) + V(sin(x[1] + 2.6), 0, cos(x[1] + 2.6)) * 7.6, 1.0]), "poses": [[541, "invocar", 0.5], [570, "conjurar", 1.0], [592, "parado", 1.0], [728, "invocar", 0.6], [812, "saltar", 1.0], [846, "parado", 1.0]]},
	4: {"y0": 345, "y1": 700, "pitch": 20.0, "fov": 40.0, "alt": 5.4, "org": V(-3.79, 0, -8.5), "foco": 12.3, "giro": 2.644, "fundo": "010101", "amb": "c0b8a4", "ambe": 0.10, "glow": 0.5, "piso": {"ca": "8a8478", "cb": "8a8478", "junta": "8a8478", "longe": 26.0, "lado": 400.0, "fina": 0.0, "sujo": 0.5, "brilho": 0.1}, "arma": "gelo_a", "roupa": "pano",
		"cam": [[541, 23.5, 20.0, 0.0, -2.1], [715, 23.5, 20.0, 0.0, -2.1], [730, 22.0, 16.0, 0.8, -1.0], [738, 17.4, 11.33, 2.27, 0.0], [752, 15.8, 4.88, 4.7, 0.0], [770, 12.6, 4.8, 4.12, -0.2], [784, 14.2, 7.71, 2.31, -1.07], [798, 17.4, 10.2, 1.26, -1.78], [812, 23.0, 12.0, 0.9, -2.2], [900, 23.0, 14.0, 0.6, -2.1]],
		"luzes": [[V(1.5, 9, -18.5), "fff4e0", 2.6, 15.0, 0.1], [V(-1.0, 6, -9.0), "fff4e0", 0.8, 9.0, 0.1]], "some": [[541, true], [786, false]], "alvos": [["golem", V(2.1, 0, -19.4), 1.75], ["bandido", V(-4.2, 0, -16.4), 1.0], ["bandido", V(2.9, 0, -14.4), 1.0], ["bandido", V(8.3, 0, -16.8), 1.0]], "poses": [[541, "conjurar", 0.3], [575, "conjurar", 1.0], [600, "parado", 1.0], [632, "invocar", 0.5], [676, "golpe2", 1.0], [700, "parado", 1.0]]},
	3: {"y0": 345, "y1": 700, "pitch": 15.0, "fov": 24.0, "alt": 4.0, "org": V(-3.4, 0, -20.0), "foco": 6.6, "giro": 0.54, "fundo": "010102", "amb": "c4c4c8", "ambe": 0.24, "glow": 0.6, "piso": {"ca": "4a4a4b", "cb": "39393a", "junta": "2c2c2d", "lado": 1.3, "gira": 0.0, "fina": 0.004, "brilho": 0.5}, "arma": "raio_a", "roupa": "pano",
		"cam": [[550, 21.0, 11.0, 1.9, 0.0], [580, 21.0, 8.0, 2.3, 0.0], [592, 21.0, 4.0, 2.75, 0.0], [634, 22.0, 4.0, 2.7, 0.0], [660, 22.0, 13.0, 1.4, 0.0], [700, 22.0, 21.0, 0.8, 0.0], [772, 22.0, 24.0, 0.7, 0.0], [784, 22.0, 26.0, 0.6, 0.0], [797, 23.0, 31.0, 0.8, 0.0], [850, 24.0, 32.0, 0.8, 0.0]], "sobe": [[583, 0.0], [594, 1.8], [634, 1.9], [644, 0.1], [670, 0.0]], "some": [[550, true], [700, false]],
		"luzes": [[V(0, 7, -13), "ffffff", 2.0, 17.0, 0.3]], "alvos": [["bandido", V(-2.6, 0, -11.6), 1.0], ["bandido", V(2.0, 0, -10.9), 1.0], ["bandido", V(2.6, 0, -16.5), 1.0], ["bandido", V(4.4, 0, -13.0), 1.0]], "poses": [[550, "conjurar", 1.0], [600, "parado", 1.0]]},
	2: {"y0": 345, "y1": 700, "pitch": 24.0, "fov": 40.0, "alt": 8.0, "org": V(1.13, 0, -14.4), "es": 1.33, "giro": 2.65, "fundo": "0b0b12", "amb": "b4b8c0", "ambe": 0.42, "glow": 0.6, "piso": {"ca": "3c3e46", "cb": "33353d", "junta": "4c4e58", "lado": 1.25, "gira": 0.62, "fina": 0.006, "brilho": 0.35}, "arma": "espada_b", "roupa": "pano",
		"luzes": [[V(0, 6, -14), "c8ccd8", 1.2, 14.0, 0.2]], "alvos": [["esqueleto", V(2.9, 0, -17.2), 1.0]], "poses": [[541, "parado", 1.0], [552, "golpe1", 1.6], [566, "golpe2", 1.6], [578, "golpe1", 1.6], [588, "golpe2", 1.6], [597, "girar", 1.2], [612, "golpe1", 1.0], [632, "conjurar", 0.5], [654, "girar", 1.0], [684, "girar", 0.8], [712, "parado", 1], [733, "golpe2", 1.0], [757, "invocar", 1.0]]},
	1: {"y0": 305, "y1": 645, "pitch": 40.0, "fov": 55.0, "alt": 12.0, "org": V(-7.24, 0, -9.63), "giro": 2.306, "fundo": "07060c", "amb": "a0a0a4", "ambe": 0.40, "glow": 0.55, "piso": {"ca": "3a3a3a", "cb": "262627", "junta": "131313", "lado": 2.1, "gira": 0.62, "brilho": 0.55}, "arma": "fogo_a", "roupa": "couro",
		"luzes": [[V(-2.0, 7, -15), "c8d0e8", 1.1, 16.0, 0.9], [V(5, 7, -20), "c8d0e8", 1.0, 16.0, 0.6], [V(0, 6, -25), "c8d0e8", 0.8, 18.0, 0.5]], "alvos": [["golem", V(-0.6, 0, -28.0), 2.0], ["golem", V(9.5, 0, -28.5), 2.0], ["golem", V(19, 0, -22.0), 2.0]], "poses": [[541, "parado", 1.0], [586, "conjurar", 1.0], [625, "parado", 1.0]]},
}
