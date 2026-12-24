class_name Golpes
## As vinte e seis habilidades do botão X em tamanho de combate: saem na hora, duram de 1 a 1,9 segundo e não mexem na câmera nem prendem quem lança.
## Usam as mesmas peças do estudo dos vídeos (Supremo e shaders/sup). Quadros a 30 por segundo, começando em 0; medidas em metros.
static func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
## no alvo: nasce onde se mirou; senão, em quem lança. segue: acompanha quem lança
## golpes: [quadro, x, z, raio, dano, estado, puxa (negativo empurra), suga]; sons: [quadro, som, volume]
static func jogo(n: int) -> Dictionary: return [
	{"golpes": [[5, 0, 2.6, 2.2, 0.5, null, 0], [11, 0, 5.4, 3.0, 0.6, null, 0], [18, 0, 8.6, 4.2, 1.9, ["queima", 3, 0.25], -1.5]], "sons": [[0, "fogo", 0.9], [2, "vento", 0.7], [18, "explosao", 0.9]]},
	{"segue": true, "golpes": [[2, 0, 0, 4.4, 0.8, null, 0], [7, 0, 0, 4.4, 0.8, null, 0], [13, 0, 0, 6.2, 1.2, ["lento", 1.5, 0.35], -1.0]], "sons": [[0, "golpe_1", 1.0], [6, "golpe_2", 0.9], [12, "vento", 0.9]]},
	{"alvo": true, "golpes": [[4, 0, 0, 4.6, 0.3, ["lento", 1.5, 0.5], 1.6], [11, 0, 0, 4.6, 0.3, null, 1.6], [18, 0, 0, 4.6, 0.3, null, 1.6], [28, 0, 0, 4.8, 2.0, null, -2.0]], "sons": [[0, "arcano", 0.9], [6, "sombra", 0.8], [28, "explosao", 0.9]]},
	{"golpes": [[7, 0, 3.0, 2.2, 0.5, null, 0], [17, 0, 8.0, 4.2, 2.2, ["lento", 2.5, 0.4], -1.0]], "sons": [[0, "agua", 1.0], [3, "urro", 0.6], [17, "agua", 1.0], [18, "explosao", 0.6]]},
	{"alvo": true, "golpes": [[4, 0, 0, 4.4, 0.6, ["preso", 1.0, 0], 0], [14, 0, 0, 4.4, 1.5, ["sangra", 4, 0.2], 0, 0.3], [26, 0, 0, 4.4, 0.7, null, 0, 0.3]], "sons": [[0, "sangue", 1.0], [12, "sombra", 0.7], [36, "luz", 0.6]]},
	{"alvo": true, "golpes": [[3, 0, 0, 3.4, 0.4, ["preso", 0.9, 0], 0], [9, 0, 0, 3.4, 0.4, null, 0], [13, 0, 0, 3.4, 0.4, null, 0], [20, 0, 0, 3.8, 1.8, null, 0]], "sons": [[0, "escudo", 0.9], [7, "bate_luz", 0.7], [11, "bate_luz", 0.7], [20, "explosao", 0.8], [21, "raio", 0.7]]},
	{"segue": true, "golpes": [[2, 0, 0, 4.4, 0.6, null, 1.0], [9, 0, 0, 4.8, 2.2, ["queima", 4, 0.25], -1.5]], "sons": [[0, "fogo", 0.9], [9, "terra", 0.9], [9, "explosao", 0.8]]},
	{"alvo": true, "golpes": [[6, 0, 0, 3.8, 0.5, ["lento", 1.5, 0.4], 0], [12, 0, 0, 4.4, 2.3, null, -1.0]], "sons": [[0, "arcano", 0.9], [9, "raio", 0.7], [12, "explosao", 0.9]]},
	{"alvo": true, "golpes": [[12, 0, 0, 4.4, 2.3, ["lento", 3, 0.5], -0.8], [18, 0, 0, 4.2, 0.6, null, 0]], "sons": [[0, "vento", 0.8], [4, "urro", 0.5], [12, "gelo", 1.0], [13, "explosao", 0.6]]},
	{"alvo": true, "golpes": [[7, 0, 0, 4.4, 0.4, null, 0], [11, 0, 0, 4.4, 0.4, ["lento", 1.5, 0.4], 0], [15, 0, 0, 4.8, 2.2, null, -1.2]], "sons": [[2, "sombra", 0.9], [7, "golpe_1", 0.7], [11, "golpe_2", 0.7], [15, "explosao", 1.0]]},
	{"segue": true, "golpes": [[4, 0, 0, 4.6, 0.4, null, 0], [12, 0, 0, 5.0, 1.8, null, 0, 0.3], [20, 0, 0, 5.0, 0.6, null, 0, 0.3]], "sons": [[0, "arcano", 0.7], [12, "luz", 1.0], [14, "bate_luz", 0.8]]},
	{"alvo": true, "golpes": [[12, 0, 0, 4.6, 1.7, ["queima", 4, 0.25], 0], [18, 0, 0, 4.4, 0.6, null, 0], [24, 0, 0, 4.4, 0.6, null, 0]], "sons": [[0, "fogo", 0.7], [12, "explosao", 0.9], [16, "fogo", 0.8], [22, "fogo", 0.8]]},
	{"segue": true, "golpes": [[3, 0, 0, 4.6, 0.6, null, 0], [9, 0, 0, 5.2, 1.6, null, -1.8], [17, 0, 0, 5.2, 0.6, ["lento", 1.5, 0.35], 0]], "sons": [[0, "vento", 0.8], [9, "luz", 1.0], [11, "bate_luz", 0.8]]},
	{"golpes": [[7, 0, 2.6, 2.0, 0.8, null, 0], [8, 0, 6.2, 3.8, 0.8, null, 1.0], [13, 0, 5.6, 4.0, 0.6, null, 1.0], [19, 0, 5.6, 4.0, 0.8, null, 0]], "sons": [[0, "sombra", 0.8], [7, "raio", 0.7], [9, "golpe_1", 0.9], [14, "golpe_2", 0.9]]},
	{"alvo": true, "golpes": [[7, 0, 0, 5.0, 0.6, null, 2.0], [13, 0, 0, 4.8, 2.2, ["lento", 2.5, 0.45], 0]], "sons": [[0, "agua", 1.0], [6, "agua", 0.8], [13, "explosao", 0.7], [13, "agua", 1.0]]},
	{"alvo": true, "golpes": [[7, 0, 0, 4.2, 1.4, null, 0], [16, 0, 0, 4.4, 1.4, ["sangra", 4, 0.2], -0.8]], "sons": [[0, "luz", 0.7], [7, "gelo", 0.9], [16, "gelo", 0.9], [16, "bate_luz", 0.7]]},
	{"alvo": true, "golpes": [[15, 0, 0, 4.6, 2.9, ["preso", 0.8, 0], -1.0]], "sons": [[0, "escudo", 0.7], [8, "raio", 0.5], [15, "raio", 1.0], [15, "explosao", 1.0]]},
	{"alvo": true, "golpes": [[3, 0, 0, 4.4, 0.5, ["preso", 1.0, 0], 0], [12, 0, 0, 4.6, 1.8, ["sangra", 4, 0.2], 0, 0.25], [22, 0, 0, 4.6, 0.5, null, 0, 0.25]], "sons": [[0, "vida", 1.0], [12, "luz", 0.7], [12, "explosao", 0.7]]},
	{"segue": true, "golpes": [[4, 0, 0, 4.4, 0.4, ["lento", 1.5, 0.35], 0], [10, 0, 0, 4.4, 0.4, null, 1.0], [16, 0, 0, 5.0, 2.1, null, -1.2]], "sons": [[0, "arcano", 0.9], [8, "luz", 0.5], [16, "explosao", 0.8], [16, "luz", 0.8]]},
	{"alvo": true, "golpes": [[2, 0, 0, 4.2, 0.3, null, 0], [6, 0, 0, 4.2, 0.3, null, 0], [9, 0, 0, 4.2, 0.3, null, 0], [12, 0, 0, 4.6, 1.9, ["sangra", 5, 0.25], 0]], "sons": [[0, "golpe_1", 0.9], [4, "golpe_2", 0.8], [8, "golpe_1", 0.8], [12, "sangue", 1.0], [12, "explosao", 0.7]]},
	{"alvo": true, "golpes": [[2, 0, 0, 4.2, 0.2, ["lento", 1.0, 0.6], 0], [13, 0, 0, 4.6, 2.6, null, 0]], "sons": [[0, "golpe_1", 0.8], [3, "golpe_2", 0.7], [6, "golpe_1", 0.7], [13, "vento", 1.0], [13, "explosao", 0.8]]},
	{"alvo": true, "golpes": [[8, 0, 0, 4.8, 1.6, ["queima", 4, 0.25], 0], [18, 0, 0, 4.4, 0.5, null, 0], [28, 0, 0, 4.4, 0.5, null, 0]], "sons": [[0, "fogo", 0.9], [8, "explosao", 1.0], [16, "fogo", 0.7]]},
	{"segue": true, "golpes": [[4, 0, 0, 4.8, 0.4, ["lento", 2.0, 0.5], 0], [13, 0, 0, 5.2, 2.4, null, -1.4]], "sons": [[0, "escudo", 0.7], [6, "arcano", 0.6], [13, "gelo", 1.0], [13, "explosao", 0.8]]},
	{"alvo": true, "golpes": [[5, 0, 0, 4.2, 0.3, null, 0], [10, 0, 0, 4.2, 0.3, null, 0], [15, 0, 0, 5.0, 2.3, ["preso", 0.7, 0], -1.2]], "sons": [[0, "raio", 0.7], [6, "raio", 0.6], [15, "raio", 1.0], [15, "explosao", 1.0]]},
	{"segue": true, "golpes": [[3, 0, 0, 4.6, 0.3, null, 0], [7, 0, 0, 4.6, 0.3, null, 0], [11, 0, 0, 4.6, 0.3, null, 0], [16, 0, 0, 5.0, 2.0, ["queima", 3, 0.2], -1.2]], "sons": [[0, "arcano", 1.0], [5, "bate_luz", 0.6], [10, "bate_luz", 0.6], [16, "explosao", 1.0]]},
	{"golpes": [[5, 0, 2.2, 2.0, 0.9, null, 0], [6, 0, 5.4, 2.2, 0.9, null, 0], [7, 0, 9.0, 3.0, 1.9, ["preso", 0.6, 0], -1.0]], "sons": [[0, "arcano", 0.6], [5, "explosao", 0.9], [5, "raio", 0.9]]}][n - 1]
## as vinte do segundo estudo: desenho em Estudo, tons, raio (ou alcance) e quadro do impacto
const ESTUDO := [
	["coroa", ["rubro", "brasa", "braseiro", "rubro", "ff5a18"], 4.6, 9, "fogo"],
	["mira", ["anil", "orla", "nevoa_v", "orla", "7058ff"], 4.2, 12, "arcano"],
	["dragao", ["gelo", "espuma", "neve", "gelo", "70c8ff"], 4.2, 12, "gelo"],
	["lancas", ["lapis", "azulado", "fumo_b", "lapis", "3a60ff"], 4.6, 15, "sombra"],
	["carta", ["ouro", "solar", "poeira", "ouro", "ffd888"], 4.8, 12, "luz"],
	["vulcao", ["rubro", "brasa", "braseiro", "rubro", "ff5010"], 4.4, 12, "fogo"],
	["asas", ["ouro", "solar", "poeira", "ouro", "ffe0a0"], 5.0, 9, "luz"],
	["vazio", ["azulado", "prata", "fumo_b", "azulado", "8090ff"], 9.0, 7, "sombra"],
	["mares", ["agua", "espuma", "neve", "espuma", "60c8ff"], 4.8, 13, "gelo"],
	["vidro", ["ouro", "solar", "poeira", "ouro", "ffe8b0"], 4.2, 7, "luz"],
	["orbital", ["azulado", "anil", "nevoa_v", "azulado", "50a0ff"], 4.2, 15, "raio"],
	["lotus", ["lotus", "rosa", "nevoa_v", "flor", "ff60d0"], 4.4, 12, "vida"],
	["astrolabio", ["solar", "estrelas", "nevoa_v", "estrelas", "e8e0b0"], 4.8, 16, "arcano"],
	["fendas", ["rubi", "carmim", "tinta", "rubi", "ff2030"], 4.4, 12, "sangue"],
	["fim", ["espectro", "teal", "neve", "espectro", "40ffc8"], 4.4, 13, "vento"],
	["estrela", ["rubro", "brasa", "braseiro", "rubro", "ff6a18"], 4.6, 8, "fogo"],
	["relogio", ["prata", "espuma", "neve", "prata", "d8e4ff"], 5.0, 13, "gelo"],
	["globo", ["anil", "azulado", "nevoa_v", "azulado", "7078ff"], 4.6, 15, "raio"],
	["prisma", ["azulado", "violeta", "nevoa_v", "orla", "ff5090"], 4.8, 16, "arcano"],
	["punho", ["ouro", "azulado", "poeira", "ouro", "ffc850"], 10.0, 5, "luz"]]
static var longe := 1.0   ## 1 é o alcance todo; as rodas e a serpente encurtam para cair onde se mirou
static func monta(S: Supremo, n: int, quanto := 1.0) -> void:
	longe = snappedf(clampf(quanto, 0.4, 1.0), 0.1); Supremo._lote = "g%d_%d" % [n, int(longe * 10)]; Supremo._vez = 0
	if n <= 6: [rodas, foice, astro, serpente, rosa, jaula][n - 1].call(S)
	else:
		var e: Array = ESTUDO[n - 7]; S.F0 = 0; S.F1 = 30; Callable(Estudo, "n_" + e[0]).call(S, e[1], e[2], float(e[3]), {"el": e[4]}); longe = 1.0
	Supremo._lote = ""

# ---------------------------------------------------------------- 1. três rodas de fogo que saem rolando em leque e estouram no fim
static func rodas(S: Supremo) -> void:
	S.F0 = 0; S.F1 = 42; var fim := 18.0
	S.c("anel", "chao", "brasa", 0, 12, {"pos": V(0, 0.08, 0), "raio": 0.78, "larg": 0.16, "fa": 1.0, "fr": 0.9, "filete": 0.7, "turb": 0.10, "gira": 0.6, "forca": 1.1}, {"esc": [[0, 0.6], [5, 2.2], [12, 2.7]], "come": [[0, 0.0], [5, 0.2], [12, 1.0]]})
	for k in 3:
		var an := (k - 1) * 0.34; var d := V(sin(an), 0, cos(an)); var ate: Vector3 = d * [8.4, 9.4, 8.4][k] * longe
		var g := Node3D.new(); S._poe(g, 0, fim + 1, {"rot": V(0, an, 0)}, {"pos": [[0, d * 0.9 + V(0, 1.0, 0)], [3, d * 1.9 + V(0, 1.4, 0)], [fim, ate + V(0, 1.4, 0)]]}); var dt := V(0, 0, PI / 2); var al := [[0, 0.3], [2, 1], [fim + 1, 1]]
		S.c("anel", "chao", "rubro", 0, fim + 1, {"pai": g, "rot": dt, "raio": 0.78, "larg": 0.24, "fa": 1.0, "fr": 0.8, "filete": 0.4, "gira": 1.5, "arco": 0.82, "turb": 0.07, "cheio": 0.42, "assim": 1.4, "opaco": 0.6, "forca": 1.7, "ord": 1.0}, {"esc": [[0, 0.5], [4, 1.75]], "inicio": [[0, 0.0], [fim, 4.5]], "alfa": al})
		S.c("anel", "chao", "brasa", 0, fim + 1, {"pai": g, "rot": dt, "pos": V(0.1, 0, 0), "raio": 0.66, "larg": 0.22, "fa": 1.0, "fr": 0.9, "gira": 1.2, "turb": 0.2, "come": 0.2, "forca": 1.1, "ord": 1.1}, {"esc": [[0, 0.5], [4, 1.75]], "alfa": al})
		S.c("halo", "pe", "rubro", 0, fim + 1, {"pai": g, "duro": 2.2, "nuvem": 0.8, "forca": 0.26}, {"esc": [[0, 1.0], [4, 2.4]]})
		S.p(60, 1, "rubro2", 1, fim + 14, {"pos": d * 5.0 * longe + V(0, 0.9, 0), "rot": V(0, an, 0), "forma": 0, "area": V(0.6, 0.8, 4.0 * longe), "vel": 2.6, "abre": 0.8, "vida": 14, "atraso": 18, "tam": 0.055, "tam2": 0.02, "estica": 0.05, "forca": 1.6, "grav": -2.0})
		for j in 5:   # rastro que pega fogo conforme a roda passa
			var a := 2.0 + j * 3.0; S.parede("coluna", "brasa" if j % 2 else "rubro", a, 40, d * (1.4 + j * 1.6) * longe + V(0, 0.04, 0), d * (3.3 + j * 1.6) * longe + V(0, 0.04, 0), 1.25, {"chama": 1.0, "base": 0.6, "reps": 0.8, "sobe": 1.4, "pontas": 1.0, "opaco": 0.4, "forca": 1.6}, {"topo": [[a, 0.0], [a + 4, 1.0], [40, 0.4]], "alfa": [[a, 0], [a + 2, 1], [28 + j, 0.8], [40, 0]]})
		_estouro(S, fim + k % 2, ate + V(0, 0.9, 0), (1.0 if k == 1 else 0.8) * lerpf(0.45, 1.0, longe))
	S.c("anel", "chao", "sangue", 2, 42, {"pos": V(0, 0.03, 6.5 * longe), "esc": 7.0, "raio": 0.3, "larg": 0.6, "assim": 1.0, "liso": 1.0, "cheio": 0.3, "turb": 0.2, "gira": 0.02}, {"forca": [[2, 0.0], [16, 0.06], [20, 0.13], [42, 0.0]]})
	S.luz("ff3010", 0, 40, V(0, 1.6, 0), 8.0, {"pos": [[0, V(0, 1.6, 1)], [fim, V(0, 1.6, 9 * longe)]], "luz": [[0, 1.5], [fim, 2.2], [fim + 2, 6.0], [40, 0]]})
static func _estouro(S: Supremo, a: float, p: Vector3, f: float) -> void:   ## bola de fogo que abre em filetes, faíscas e aro no chão
	S.c("esfera", "bola", "rubro", a, a + 12, {"pos": p, "borda": 1.7, "fb": 0.7, "filete": 1.0, "teia": 0.55, "rep": Vector2(4, 2), "turb": 0.6, "forca": 0.5, "opaco": 0.6}, {"esc": [[a, 0.7 * f], [a + 4, 2.1 * f], [a + 12, 2.6 * f]], "come": [[a, 0.0], [a + 4, 0.25], [a + 12, 1.0]]})
	S.p(70, 5, "rubro", a, a + 12, {"pos": p, "area": Vector3.ONE * 1.1 * f, "radial": 1.0, "vel": 8.0 * f, "vida": 11, "tam": 0.26 * f, "tam2": 0.07, "estica": 0.06, "forca": 0.85, "opaco": 1.0, "some": 0.5, "abre": 0.15})
	S.p(110, 1, "rubro", a, a + 22, {"pos": p, "area": Vector3.ONE * 0.8, "radial": 1.0, "vel": 12.0 * f, "vida": 20, "tam": 0.055, "tam2": 0.02, "estica": 0.05, "forca": 1.6, "grav": -9.0, "freio": 1.6})
	S.c("halo", "pe", "rubro", a, a + 11, {"pos": p, "duro": 1.6}, {"esc": [[a, 2.2 * f], [a + 3, 4.0 * f], [a + 11, 4.2 * f]], "forca": [[a, 0.5], [a + 3, 0.28], [a + 11, 0]]})
	S.c("anel", "chao", "brasa", a, a + 16, {"pos": V(p.x, 0.09, p.z), "raio": 0.82, "larg": 0.14, "fa": 1.0, "fr": 0.9, "filete": 0.7, "turb": 0.08, "gira": 0.4, "forca": 1.0}, {"esc": [[a, 0.8 * f], [a + 5, 3.0 * f], [a + 16, 3.6 * f]], "come": [[a, 0.0], [a + 6, 0.25], [a + 16, 1.0]]})

# ---------------------------------------------------------------- 2. dois giros brancos em volta do corpo e cinco lâminas para fora
static func foice(S: Supremo) -> void:
	S.F0 = 0; S.F1 = 32
	for k in 2: Supremas._corte(S, k * 5.0, 13, V(0, 0.95 + 0.15 * k, 0), V(0.10 - 0.2 * k, 0, 0.08), 4.3, 0.17 - 0.03 * k, {"arco": 0.9, "g0": 0.1 + 0.5 * k, "volta": 1.4, "fio": 1.5, "f": 1.25, "tubo": 0.02})
	Supremas._corte(S, 2, 12, V(0, 1.5, 0), V(0.5, 0.6, 0.3), 2.5, 0.12, {"arco": 0.7, "g0": 0.2, "volta": 1.2, "fio": 1.2})
	S.p(130, 1, "prata", 0, 26, {"pos": V(0, 0.8, 0), "forma": 2, "area": V(3.6, 0.5, 3.6), "orbita": 0.7, "vel": 0.5, "radial": 0.5, "vida": 16, "atraso": 10, "tam": 0.045, "tam2": 0.02, "estica": 0.05, "forca": 1.8})
	S.p(54, 2, "cinza", 3, 32, {"pos": V(0, 0.3, 0), "forma": 2, "area": V(3.4, 0.3, 3.4), "radial": 1.0, "vel": 2.6, "freio": 1.5, "vida": 24, "atraso": 5, "tam": 0.9, "tam2": 1.7, "forca": 0.6, "opaco": 0.32, "some": 0.3, "macio": 1.0})
	for k in 5: var an := k * TAU / 5.0 + 0.3; Supremas._petala(S, 11, 27, V(0, 0.1, 0), an, 0.6, 4.3, 2.0, "prata"); S.p(24, 5, "cinza", 12, 32, {"pos": V(sin(an), 0, cos(an)) * 3.0 + V(0, 0.1, 0), "rot": V(0, an, 0), "forma": 0, "area": V(0.3, 0.1, 2.6), "vel": 3.0, "abre": 0.6, "vida": 18, "tam": 0.09, "tam2": 0.05, "grav": -9.0, "forca": 0.8, "opaco": 0.9})
	S.c("raios", "pe", "prata", 10, 18, {"pos": V(0, 1.1, 0), "esc": 2.4, "qtd": 7.0, "fino": 6.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.0}, {"alfa": [[10, 0], [12, 1], [18, 0]]})
	S.luz("c4c0ff", 0, 28, V(0, 1.8, 0), 7.5, {"luz": [[0, 1.5], [6, 2.4], [12, 4.0], [28, 0]]})

# ---------------------------------------------------------------- 3. buraco negro no ponto mirado: puxa e estoura em lâminas violeta
static func astro(S: Supremo) -> void:
	S.F0 = 0; S.F1 = 48; var e := 28.0; var h := [[0, 0.1], [5, 0.75], [20, 1.05], [25, 1.15], [e, 0.1]]; var alto := h.map(func(x): return [x[0], V(0, 0.35 + x[1] * 0.85, 0)])
	S.c("raios", "pe", "rubro2", 0, 12, {"pos": V(0, 0.9, 0), "qtd": 5.0, "fino": 4.0, "baixo": 0.3, "outra": "2050a8", "forca": 0.9}, {"esc": [[0, 1.5], [4, 3.6], [12, 3.0]], "alfa": [[0, 1], [5, 0.8], [12, 0]]})
	S.c("raios", "pe", "rubro2", 8, e, {"qtd": 5.0, "fino": 4.6, "baixo": 0.25, "outra": "2050a8", "forca": 0.8, "corre": 0.1, "ord": -2.0}, {"pos": alto, "esc": [[8, 2.0], [25, 3.0], [e, 0.8]], "alfa": [[8, 0], [13, 0.9], [e, 0.6]]})
	S.c("esfera", "bola", "orla", 0, e, {"borda": 2.6, "fb": 1.9, "filete": 0.12, "teia": 0.10, "rep": Vector2(8, 4), "corre": Vector2(0.1, 0.15), "turb": 0.10, "preto": 1.0, "forca": 1.15, "opaco": 0.6, "ord": 1.5}, {"esc": h, "pos": alto})
	S.c("halo", "pe", "orla", 0, e, {"duro": 2.2, "forca": 0.36, "ord": -1.5}, {"esc": h.map(func(x): return [x[0], x[1] * 1.9]), "pos": alto})
	var dr := [[0, 0.8], [6, 4.0], [25, 4.6], [e, 0.8]]; var al := [[0, 0], [4, 1], [25, 1], [e, 0]]
	S.c("anel", "chao", "nevoa_v", 0, e, {"pos": V(0, 0.08, 0), "raio": 0.45, "larg": 0.42, "assim": 1.2, "liso": 1.0, "cheio": 0.25, "turb": 0.10, "gira": 0.6, "forca": 0.35, "opaco": 1.6, "ord": -1.0}, {"esc": dr, "alfa": al})
	for k in 3: S.c("anel", "chao", ["estrelas", "violeta", "estrelas"][k], 0, e, {"pos": V(0, 0.14 + 0.09 * k, 0), "rot": V(0.02 * k, k * 1.7, 0.02), "raio": [0.62, 0.50, 0.80][k], "larg": [0.24, 0.22, 0.14][k], "assim": 1.2, "fa": 2.0, "fr": 1.5, "espiral": -1.3, "gira": 0.7 + 0.2 * k, "turb": 0.05, "fibra": 1.0, "forca": 0.8, "ord": -0.5 + 0.1 * k}, {"esc": dr, "alfa": al})
	S.p(110, 1, "estrelas", 1, e, {"pos": V(0, 0.4, 0), "forma": 2, "area": V(3.9, 0.6, 3.9), "orbita": 0.6, "vel": 0.3, "suga": 0.9, "vida": 16, "laco": true, "tam": 0.045, "tam2": 0.02, "estica": 0.05, "forca": 1.2}, {"alfa": al})
	S.c("halo", "pe", "violeta", e, e + 9, {"pos": V(0, 1.2, 0), "duro": 1.7}, {"esc": [[e, 1.5], [e + 2, 4.6], [e + 9, 5.0]], "forca": [[e, 1.1], [e + 3, 0.6], [e + 9, 0]]})
	S.c("raios", "pe", "rubro2", e, e + 10, {"pos": V(0, 0.9, 0), "esc": 6.0, "qtd": 4.0, "fino": 3.8, "baixo": 0.2, "outra": "2050a8", "forca": 0.8}, {"alcance": [[e, 0.4], [e + 3, 1.0], [e + 10, 0.8]], "alfa": [[e, 1], [e + 5, 0.6], [e + 10, 0]]})
	S.c("anel", "chao", "violeta", e, e + 18, {"pos": V(0, 0.08, 0), "raio": 0.78, "larg": 0.2, "turb": 0.12, "fa": 2.0, "fr": 1.0, "gira": 0.1, "forca": 1.0}, {"esc": [[e, 1.0], [e + 5, 4.6], [e + 18, 5.2]], "come": [[e, 0.0], [e + 6, 0.2], [e + 18, 1.0]]})
	for k in 6: Supremas._petala(S, e + 1, e + 16, V(0, 0.1, 0), k * TAU / 6.0 + 0.2, 0.3, 3.0, 2.1)
	S.p(90, 5, "violeta", e, e + 20, {"pos": V(0, 0.8, 0), "area": Vector3.ONE * 0.7, "radial": 1.0, "vel": 8.0, "freio": 1.5, "vida": 18, "tam": 0.12, "tam2": 0.05, "grav": -8.0, "forca": 1.2, "opaco": 0.7})
	S.luz("8a48ff", 0, 48, V(0, 2.0, 0), 8.0, {"luz": [[0, 3.0], [8, 1.8], [25, 2.2], [e + 1, 7.0], [e + 6, 3.0], [48, 0]]})

# ---------------------------------------------------------------- 4. serpente de água: salta do chão, faz o arco e mergulha a 8 metros
static func serpente(S: Supremo) -> void:
	S.F0 = 0; S.F1 = 44; var m := 17.0; var cp := [V(-1.3, -1.6, 0.4), V(-1.2, 1.0, 1.6), V(-0.6, 3.3, 3.4), V(0.3, 4.0, 5.4), V(0.3, 2.8, 7.2), V(0, 0.4, 8.0), V(0, -2.6, 8.2), V(0, -5.0, 8.2)].map(func(v): return v * V(1, 1, longe))
	var ma := Supremo.tubo(cp, func(x): return 0.46 * clampf(0.5 + x * 1.6, 0.5, 1.0), 1, 0, 0, 110, 16); var cu: Curve3D = ma.get_meta("c"); var ct: float = ma.get_meta("l"); var f8 := cu.get_closest_offset(cp[5]) / ct; var kf := [[0, 0.06], [4, 0.22], [9, 0.45], [m, f8], [m + 8, 1.0]]
	S.c("tubo", ma, "serpente", 0, m + 9, {"modo": 1, "compr": ct, "opaco": 0.85, "forca": 1.5, "ondula": 0.16}, {"fim": kf, "ini": [[0, -0.1], [8, 0.0], [m, 0.30], [m + 9, f8 + 0.05]]})
	var tmp := Pecas.cena("cabeca_serpente").instantiate(); var mc: Mesh = Pecas._acha(tmp).mesh; tmp.free(); S.c("tubo", mc, "serpente", 0, m + 2, {"modo": 1, "compr": 7.0, "opaco": 0.9, "forca": 1.45, "ini": -1.0, "fim": 2.0}, {"fn": func(n: Node3D, f: float) -> void:
		var x: float = Supremo.val(kf, f) * ct; var o := cu.sample_baked(x, true); var d := (cu.sample_baked(minf(x + 0.3, ct), true) - cu.sample_baked(maxf(x - 0.5, 0), true)).normalized(); var up := Vector3.UP if absf(d.y) < 0.97 else Vector3.FORWARD; n.transform = Transform3D(Basis.looking_at(-d, up).scaled(Vector3.ONE * 1.05), o + d * 0.2)})
	Supremas._agua_cai(S, 0, V(-1.25, 0, 1.0 * longe), 1.1, 60); S.c("anel", "chao", "espuma", 0, 20, {"pos": V(-1.25, 0.07, 1.0 * longe), "raio": 0.7, "larg": 0.25, "fa": 2.0, "gira": 0.4, "turb": 0.14, "forca": 0.6}, {"esc": [[0, 0.4], [8, 1.9], [20, 2.2]], "alfa": [[0, 1], [10, 0.8], [20, 0]]})
	S.p(80, 0, "espuma", 3, m + 14, {"pos": V(0, 2.4, 4.6 * longe), "forma": 6, "area": V(0.7, 1.2, 3.2 * longe), "vel": 0.6, "abre": 1.0, "grav": -7.0, "vida": 14, "atraso": 14, "tam": 0.055, "tam2": 0.03, "forca": 1.1})
	var B := V(0, 0, 8.0 * longe)
	S.p(120, 6, "espuma", m, m + 26, {"pos": B, "forma": 1, "area": V(1.3, 0.3, 1.3), "vel": 8.0, "abre": 0.45, "vida": 22, "atraso": 4, "tam": 0.42, "tam2": 0.85, "estica": 0.03, "grav": -13.0, "forca": 0.6, "opaco": 0.9})
	S.p(90, 6, "espuma", m, m + 24, {"pos": B + V(0, 0.3, 0), "forma": 2, "area": V(1.4, 0.4, 1.4), "radial": 1.0, "vel": 7.0, "freio": 1.8, "abre": 0.25, "vida": 20, "atraso": 4, "tam": 0.42, "tam2": 0.8, "grav": -2.0, "forca": 0.6, "opaco": 0.9})
	S.p(170, 0, "espuma", m, m + 27, {"pos": B, "forma": 1, "area": V(1.4, 0.3, 1.4), "vel": 10.0, "abre": 0.6, "vida": 25, "atraso": 4, "tam": 0.06, "tam2": 0.03, "estica": 0.02, "grav": -14.0, "forca": 1.0})
	S.c("anel", "chao", "agua", m, 44, {"pos": B + V(0, 0.07, 0), "raio": 0.45, "larg": 0.45, "assim": 1.3, "cheio": 0.35, "fa": 2.0, "fr": 1.2, "gira": 0.35, "turb": 0.12, "fibra": 0.8, "forca": 0.8, "opaco": 0.9}, {"esc": [[m, 0.8], [m + 7, 4.2], [44, 4.7]], "alfa": [[m, 1], [m + 14, 0.9], [44, 0]]})
	for k in 2: S.c("anel", "chao", "espuma", m + k * 4, 42, {"pos": B + V(0, 0.12 + 0.05 * k, 0), "raio": 0.84, "larg": 0.12, "fa": 2.0, "gira": 0.2, "turb": 0.10, "forca": 0.75, "opaco": 0.3}, {"esc": [[m + k * 4, 0.6], [m + 8 + k * 4, 4.3 - k], [42, 4.9 - k]], "come": [[m + k * 4, 0.0], [m + 12, 0.25], [42, 1.0]]})
	S.luz("60c8ff", 0, 42, V(0, 2, 4), 9.0, {"pos": [[0, V(-1, 2, 1.5)], [m, V(0, 2, 8 * longe)]], "luz": [[0, 1.5], [m, 2.0], [m + 2, 4.0], [42, 0]]})

# ---------------------------------------------------------------- 5. raízes saem do ponto mirado, prendem, e a rosa de cristal abre bebendo a vida
static func rosa(S: Supremo) -> void:
	S.F0 = 0; S.F1 = 52; var r := RandomNumberGenerator.new(); r.seed = 12
	S.c("marca", "chao", "sangue", 0, 52, {"mapa": "sangue", "pos": V(0, 0.04, 0), "borra": 1.0, "gira": 0.06, "forca": 0.6, "opaco": 0.9, "pulsa": 0.5}, {"esc": [[0, 1.5], [6, 4.6]], "alfa": [[0, 0], [4, 1], [38, 0.9], [52, 0]]})
	S.c("anel", "chao", "cipo", 0, 13, {"pos": V(0, 0.09, 0), "raio": 0.8, "larg": 0.2, "turb": 0.1, "fa": 2.0, "forca": 0.9}, {"esc": [[0, 0.6], [6, 4.2], [13, 4.8]], "alfa": [[0, 1], [6, 0.8], [13, 0]]})
	for k in 11:
		var an := k * TAU / 11.0 + r.randf_range(-0.2, 0.2); var L := r.randf_range(3.4, 4.8); var pts := Supremas._trepa(r, V(0, 0.05, 0), an, L, 0.55, 8, 0.5); var gr := r.randf_range(0.07, 0.13); var a := 1.0 + (k % 3)
		S.c("tubo", Supremo.tubo(pts, func(x): return gr * (1.05 - x), 1, 0, 0, 44, 8), "cipo" if k % 2 else "lua", a, 50, {"modo": 0, "compr": L, "opaco": 1.0, "forca": 0.8, "pl": 0.22, "afina": 0.8}, {"fim": [[a, 0.05], [a + 7, 1.0]], "ini": [[a, -0.1], [38, -0.1], [50, 1.0]], "pulso": [[a, -0.2], [12, -0.2], [13, 1.1], [22, 0.0], [24, 1.1], [34, 0.0], [50, -0.4]], "acesa": [[a, 0.7], [10, 0.25], [50, 0.1]]})
	var pet := Supremo._petala_malha(); var i0 := 0
	for q in [[3, 0.06, 0.70, 0.0], [5, 0.30, 0.92, 0.5], [7, 0.62, 1.10, 0.2], [8, 1.0, 1.22, 0.6]]:
		for k in q[0]: var g: float = k * TAU / q[0] + q[3]; i0 += 1; S.c("esfera", pet, "carmim", 7, 48, {"pos": V(sin(g), 0, cos(g)) * 0.12 * q[1] + V(0, 0.25, 0), "borda": 2.4, "fb": 1.15, "filete": 0.16, "teia": 0.05, "veu": 0.16, "rep": Vector2(0.7, 0.7), "turb": 0.0, "preto": 0.75, "forca": 0.95, "ord": 1.0}, {"rot": [[7, V(0.05, g, 0)], [18 + i0 % 4, V(q[1], g, 0)]], "esc": [[7, 0.2], [12, 0.8], [18, q[2] * 1.55], [38, q[2] * 1.6], [48, q[2] * 1.75]], "alfa": [[7, 0], [9, 1], [37, 1], [46, 0]], "come": [[7, 0], [36, 0], [48, 1]]})
	S.c("halo", "pe", "lua", 6, 46, {"pos": V(0, 1.0, 0), "duro": 1.4, "nuvem": 0.7, "ord": -5.0}, {"esc": [[6, 1.5], [18, 3.6], [46, 3.9]], "forca": [[6, 0.0], [14, 0.55], [36, 0.45], [46, 0]]})
	S.p(110, 0, "carmim", 6, 50, {"pos": V(0, 0.6, 0), "forma": 2, "area": V(4.0, 0.4, 4.0), "suga": 1.2, "vel": 1.4, "vida": 18, "laco": true, "tam": 0.06, "tam2": 0.03, "forca": 1.6}, {"alfa": [[6, 0], [12, 1], [34, 1], [48, 0]]})
	S.p(130, 5, "carmim", 36, 52, {"pos": V(0, 1.0, 0), "area": Vector3.ONE * 1.4, "radial": 1.0, "vel": 5.0, "vida": 15, "tam": 0.16, "tam2": 0.05, "grav": -6.0, "forca": 1.2, "opaco": 0.8})
	S.luz("ff2030", 0, 50, V(0, 1.6, 0), 7.5, {"luz": [[0, 2.5], [8, 1.6], [15, 4.0], [34, 2.4], [38, 4.0], [50, 0]]})

# ---------------------------------------------------------------- 6. jaula de luz fecha no ponto mirado, dois pilares batem e o centro irrompe
static func jaula(S: Supremo) -> void:
	S.F0 = 0; S.F1 = 40; var M := 2.6; var Q := [V(-M, 0, -M), V(M, 0, -M), V(M, 0, M), V(-M, 0, M)]; var e := 20.0
	S.c("moldura", "caixa", "anil", 0, e + 4, {"linha": 0.026, "vidro": 0.07, "canto": 0.8, "cacos": 0.4, "forca": 1.0}, {"pos": [[0, V(0, 0.1, 0)], [4, V(0, 1.2, 0)]], "esc": [[0, V(2 * M, 0.1, 2 * M)], [4, V(2 * M, 2.4, 2 * M)]], "alfa": [[0, 0.5], [3, 1], [8, 0.6], [e, 0.8], [e + 4, 0]], "progr": [[0, 0.0], [4, 1.0]]})
	S.c("moldura", "chao", "anil", 0, 38, {"pos": V(0, 0.06, 0), "esc": M, "linha": 0.026, "canto": 0.5}, {"vidro": [[0, 0.7], [8, 0.25], [e, 0.2], [e + 2, 0.4], [38, 0.0]], "forca": [[0, 1.5], [8, 1.0], [e + 1, 1.6], [38, 0.0]], "alfa": [[0, 0.5], [3, 1], [30, 0.8], [38, 0]]})
	for k in 4:
		S.parede("coluna", "anil", 0, 13, Q[k], Q[(k + 1) % 4], 2.4, {"reps": 3.0, "sobe": 1.2, "risca": 1.0, "forca": 0.42}, {"topo": [[0, 0.1], [4, 1.2]], "alfa": [[0, 1], [6, 1], [13, 0]]})
		Supremas._pilar(S, k * 1.0, e + 4, Q[k], 0.20, 2.6, "anil", 0.0, 0.7); Supremas._pixels(S, 36, e, 18, Q[k] + V(0, 1.2, 0), 3.0, {"area": V(0.2, 1.8, 0.2), "tam": 0.08})
	for k in 2: var o := V([-0.9, 0.9][k], 0, [0.5, -0.4][k]); var a := 7.0 + k * 4.0; Supremas._pilar(S, a, a + 9, o, 0.7, 3.4, "anil", 0.0, 0.8); Supremas._pixels(S, 55, a + 1, 16, o + V(0, 1.2, 0), 8.0, {"tam": 0.10, "tam2": 0.05}); S.c("raios", "pe", "anil", a, a + 7, {"pos": o + V(0, 1.2, 0), "esc": 1.6, "qtd": 7.0, "fino": 7.0, "baixo": 1.0, "mistura": 0.0, "forca": 1.1}, {"alfa": [[a, 1], [a + 7, 0]]})
	for k in 3: S.c("coluna", "tubo", ["prata", "anil", "azulado"][k], e, e + 16, {"reps": 1.0 + k, "sobe": 2.4, "forca": [0.5, 0.6, 0.5][k], "topo": 1.4}, {"esc": [[e, V(0.1, 0.8, 0.1)], [e + 3, V(0.6 + 0.45 * k, 6.5, 0.6 + 0.45 * k)], [e + 16, V(0.25 + 0.6 * k, 6.5, 0.25 + 0.6 * k)]], "alfa": [[e, 1], [e + 6, 1], [e + 15, 0]]})
	S.p(150, 7, "anil", e, 40, {"pos": V(0, 0.2, 0), "forma": 1, "area": V(1.6, 0.8, 1.6), "vel": 9.0, "abre": 0.4, "freio": 1.4, "vida": 18, "atraso": 2, "tam": 0.12, "tam2": 0.05, "forca": 0.9, "grav": -5.0})
	for k in 4: S.c("anel", "chao", ["rubro2", "rosa", "azulado", "anil"][k], e, e + 17, {"pos": V(0, 0.10 + 0.03 * k, 0), "raio": 0.80 + 0.02 * k, "larg": 0.07, "fa": 2.0, "gira": 0.4, "turb": 0.07, "fio": 0.6, "forca": 1.15}, {"esc": [[e, 0.9], [e + 4, 3.7], [e + 17, 4.4]], "come": [[e, 0], [e + 6, 0.15], [e + 17, 1.0]]})
	S.luz("5058ff", 0, 40, V(0, 2.0, 0), 8.0, {"luz": [[0, 3.0], [6, 1.5], [e, 1.8], [e + 2, 7.0], [e + 8, 2.5], [40, 0]]})
