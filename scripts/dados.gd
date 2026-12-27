extends Node
## Tudo que é número, nome e texto do jogo mora aqui.

const NIVEIS := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const QUALIDADE := ["Comum", "Boa", "Notável", "Excelente", "Obra-prima"]
const COR_NIVEL := [Color.WHITE, Color("a39b92"), Color("c98a55"), Color("5fae5a"), Color("4f8fe8"), Color("a862e8"), Color("f0a830"), Color("e8483a"), Color("d8d0ff")]
## cor que pinta as partes de metal/tecido marcadas nos modelos
const TINTA := [Color.WHITE, Color("8d8a86"), Color("c07c4a"), Color("8fa3b8"), Color("4c86c6"), Color("7a4fc4"), Color("e8b03a"), Color("c23a30"), Color("d4ccff")]
var EL := {
	"aco": [Color("cfe0ff"), Color.WHITE], "fogo": [Color("ff6a1a"), Color("fff0b0")], "gelo": [Color("4fb8ff"), Color("f0fbff")],
	"raio": [Color("8f6bff"), Color("f4efff")], "vida": [Color("58d860"), Color("f4ffd0")], "sangue": [Color("e8323c"), Color("ffd8c8")],
	"terra": [Color("e07a2c"), Color("ffe0a0")], "vento": [Color("4fe0c0"), Color("f0fff8")], "sombra": [Color("8a3fd0"), Color("e8c0ff")],
	"luz": [Color("ffc84a"), Color("fffbe8")], "veneno": [Color("8fd020"), Color("f0ffb0")], "arcano": [Color("ff5ac8"), Color("ffe6fa")]}

## matéria-prima: nome por nível
var MAT := {
	"madeira": ["Madeira", ["", "Galho Seco", "Tora de Cambará", "Tora de Canela", "Tora de Araucária", "Tora de Jacarandá", "Tora de Ipê-áureo", "Tora de Pau-brasa", "Tora de Luar"]],
	"pedra": ["Pedra", ["", "Cascalho", "Pedra-sabão", "Gnaisse", "Quartzito", "Ônix", "Pedra-da-lua", "Pedra-sangue", "Pedra-estrela"]],
	"minerio": ["Minério", ["", "Sucata", "Minério de Cobre", "Minério de Ferro", "Minério de Níquel", "Minério de Cobalto", "Solarita Bruta", "Rubrita Bruta", "Lumita Bruta"]],
	"fibra": ["Fibra", ["", "Capim Seco", "Juta", "Sisal", "Rami", "Seda-de-cipó", "Fio-de-lua", "Fibra-de-brasa", "Fibra-aurora"]],
	"couro": ["Couro", ["", "Retalho de Couro", "Couro Cru", "Couro Grosso", "Couro Pesado", "Couro Selvagem", "Couro Ancestral", "Couro Rubro", "Couro Estelar"]],
	"tabua": ["Tábuas", ["", "Ripas", "Tábuas de Cambará", "Tábuas de Canela", "Tábuas de Araucária", "Tábuas de Jacarandá", "Tábuas de Ipê-áureo", "Tábuas de Pau-brasa", "Tábuas de Luar"]],
	"bloco": ["Blocos", ["", "Blocos Rústicos", "Blocos de Sabão", "Blocos de Gnaisse", "Blocos de Quartzito", "Blocos de Ônix", "Blocos da Lua", "Blocos de Pedra-sangue", "Blocos de Estrela"]],
	"barra": ["Barras", ["", "Barras de Sucata", "Barras de Bronze", "Barras de Ferro", "Barras de Aço", "Barras de Cobalto", "Barras de Solarita", "Barras de Rubrita", "Barras de Lumita"]],
	"tecido": ["Tecido", ["", "Pano Cru", "Tecido de Juta", "Tecido de Sisal", "Tecido de Rami", "Seda Fina", "Seda Lunar", "Seda de Brasa", "Seda da Aurora"]],
	"curtido": ["Couro Curtido", ["", "Couro Remendado", "Couro Curtido", "Couro Batido", "Couro Reforçado", "Couro Selvagem Curtido", "Couro Ancestral Curtido", "Couro Rubro Curtido", "Couro Estelar Curtido"]],
	"essencia": ["Essência", ["", "Essência Pálida", "Essência Morna", "Essência Clara", "Essência Viva", "Essência Azul", "Essência Solar", "Essência Rubra", "Essência Estelar"]],
	"peixe": ["Peixe", ["", "Lambari", "Traíra", "Tucunaré", "Dourado", "Pirarucu", "Peixe-da-lua", "Peixe-brasa", "Peixe-estrela"]],
	"colheita": ["Colheita", ["", "", "Milho", "Mandioca", "Abóbora", "Café", "Cacau-áureo", "Pimenta-brasa", "Pitaia-lunar"]],
	"criacao": ["Produto de Criação", ["", "", "Ovos", "Leite de Cabra", "Leite de Vaca", "Mel", "Ovos de Ema-áurea", "Queijo de Búfala", "Ovos de Ema-lunar"]],
	"reliquia": ["Relíquia", ["", "", "Relíquia Partida", "Relíquia Fosca", "Relíquia Acesa", "Relíquia Profunda", "Relíquia Solar", "Relíquia Rubra", "Relíquia Estelar"]],
	"carga": ["Carga", ["", "Farinha do Ipê", "Cerâmica Rubra", "Peixe Defumado", "Queijo da Serra", "Erva-mate", "Mel de Ipê", "Pólvora Negra", "Vidro de Luar"]]}
const REFINO := {"madeira": "tabua", "pedra": "bloco", "minerio": "barra", "fibra": "tecido", "couro": "curtido"}

## linhas de arma: nome, elemento, alcance, som, animações, habilidades (Q, W, E) e modelos
var ARMAS := {
	"espada": {"n": ["Espada", "Lâmina do Vendaval", "Quebra-coroas"], "alc": 2.3, "anim": ["golpe1", "golpe2"], "vel": 1.0, "q": ["esp_corte", "esp_estocada"], "w": ["esp_brado", "esp_giro"], "e": ["esp_luz", "esp_vendaval", "esp_coroa"], "maos": [1, 1, 1], "of": "forja", "mat": {"barra": 12, "curtido": 6}},
	"machado": {"n": ["Machado", "Machado Rubro", "Machado Faminto"], "alc": 2.3, "anim": ["golpe1", "golpe2"], "vel": 1.12, "q": ["mac_corte", "mac_giro"], "w": ["mac_salto", "mac_sede"], "e": ["mac_tornado", "mac_execucao", "mac_fome"], "maos": [1, 2, 2], "of": "forja", "mat": {"barra": 12, "tabua": 6}},
	"martelo": {"n": ["Martelo", "Martelo do Trovão", "Marreta da Forja Velha"], "alc": 2.4, "anim": ["golpe2", "golpe1"], "vel": 1.25, "q": ["mar_golpe", "mar_onda"], "w": ["mar_salto", "mar_puxar"], "e": ["mar_terremoto", "mar_juizo", "mar_vulcao"], "maos": [2, 2, 2], "of": "forja", "mat": {"barra": 14, "tabua": 4}},
	"adagas": {"n": ["Adagas", "Presas da Noite", "Garras do Breu"], "alc": 1.9, "anim": ["golpe1", "estocada"], "vel": 0.72, "q": ["ada_corte", "ada_veneno"], "w": ["ada_passo", "ada_leque"], "e": ["ada_ceifa", "ada_sombra", "ada_breu"], "maos": [2, 2, 2], "of": "curtume", "mat": {"curtido": 10, "barra": 8}},
	"arco": {"n": ["Arco", "Arco do Vento", "Arco dos Encantados"], "alc": 10.5, "anim": ["disparar"], "vel": 1.0, "tiro": "flecha", "q": ["arc_tiro", "arc_triplo"], "w": ["arc_recuo", "arc_armadilha"], "e": ["arc_chuva", "arc_carregada", "arc_encanto"], "maos": [2, 2, 2], "of": "serraria", "mat": {"tabua": 14, "tecido": 4}},
	"fogo": {"n": ["Cajado de Fogo", "Cajado da Fênix", "Cajado do Sol Caído"], "alc": 9.5, "anim": ["conjurar"], "vel": 1.1, "tiro": "fogo", "q": ["fog_bola", "fog_sopro"], "w": ["fog_muralha", "fog_explosao"], "e": ["fog_meteoro", "fog_fenix", "fog_sol"], "maos": [2, 2, 2], "of": "serraria", "mat": {"tabua": 12, "barra": 6}},
	"gelo": {"n": ["Cajado de Gelo", "Cajado da Geada", "Cajado da Última Neve"], "alc": 9.5, "anim": ["conjurar"], "vel": 1.1, "tiro": "gelo", "q": ["gel_lasca", "gel_leque"], "w": ["gel_prisao", "gel_armadura"], "e": ["gel_nevasca", "gel_estrela", "gel_lanca"], "maos": [2, 2, 2], "of": "serraria", "mat": {"tabua": 12, "bloco": 6}},
	"raio": {"n": ["Cajado de Raio", "Cajado da Tormenta", "Cajado do Céu Partido"], "alc": 9.5, "anim": ["conjurar"], "vel": 1.05, "tiro": "raio", "q": ["rai_raio", "rai_corrente"], "w": ["rai_piscar", "rai_campo"], "e": ["rai_tempestade", "rai_esfera", "rai_ceu"], "maos": [2, 2, 2], "of": "serraria", "mat": {"tabua": 12, "barra": 6}},
	"vida": {"n": ["Cajado da Vida", "Cajado Florido", "Cajado da Mata Antiga"], "alc": 9.0, "anim": ["conjurar"], "vel": 1.05, "tiro": "vida", "q": ["vid_folha", "vid_toque"], "w": ["vid_raizes", "vid_renovar"], "e": ["vid_florescer", "vid_espiritos", "vid_mata"], "maos": [2, 2, 2], "of": "serraria", "mat": {"tabua": 12, "tecido": 6}}}
const TIPOS_ARM := {"placa": ["de Placa", "barra", "forja", 0.105, 1.25], "couro": ["de Couro", "curtido", "curtume", 0.092, 1.25], "pano": ["de Pano", "tecido", "tear", 0.078, 1.15]}
const PARTES := {"cabeca": ["Elmo", "Capuz", "Chapéu"], "peito": ["Armadura", "Casaco", "Túnica"], "pes": ["Grevas", "Botas", "Sapatos"]}
var HAB_ARM := {"cabeca_placa": "cab_escudo", "cabeca_couro": "cab_olho", "cabeca_pano": "cab_purifica", "peito_placa": "pei_reflete", "peito_couro": "pei_furia", "peito_pano": "pei_foco", "pes_placa": "pes_investida", "pes_couro": "pes_vento", "pes_pano": "pes_piscar"}
var MONTARIAS := Itens.MONTARIAS

## Habilidades. t: golpe, volta, area, tiro, investida, piscar, buff, cura, zona, corrente, tufao
## dano = vezes o ataque; alc = alcance; r = raio; c = preparo (s); cd = recarga; en = energia; est = [estado, segundos, valor]
const SUPREMAS := ["sup_1", "sup_2", "sup_3", "sup_4", "sup_5", "sup_6", "sup_7", "sup_8", "sup_9", "sup_10", "sup_11", "sup_12", "sup_13", "sup_14", "sup_15", "sup_16", "sup_17", "sup_18", "sup_19", "sup_20", "sup_21", "sup_22", "sup_23", "sup_24", "sup_25", "sup_26"]
var HAB := {
	"sup_1": {"n": "Rodas Rubras", "ic": "sup_1", "el": "fogo", "t": "suprema", "sup": 1, "alc": 9.0, "r": 4.2, "c": 0.0, "cd": 16, "en": 26, "anim": "conjurar", "som": "fogo", "d": "Três rodas de fogo saem rolando em leque, deixam o chão em chamas e estouram no fim."},
	"sup_2": {"n": "Foice Branca", "ic": "sup_2", "el": "luz", "t": "suprema", "sup": 2, "alc": 0.0, "r": 6.0, "c": 0.0, "cd": 14, "en": 26, "anim": "girar", "som": "vento", "d": "Dois giros brancos em volta de você, sem parar de andar, e cinco lâminas voam para fora."},
	"sup_3": {"n": "Astro Morto", "ic": "sup_3", "el": "arcano", "t": "suprema", "sup": 3, "alc": 9.0, "r": 4.6, "c": 0.0, "cd": 18, "en": 26, "anim": "conjurar", "som": "arcano", "d": "Abre um buraco negro onde você mirar: puxa todos para o meio e estoura em lâminas violeta."},
	"sup_4": {"n": "Serpente das Águas", "ic": "sup_4", "el": "gelo", "t": "suprema", "sup": 4, "alc": 8.0, "r": 4.2, "c": 0.0, "cd": 16, "en": 26, "anim": "conjurar", "som": "agua", "d": "Uma serpente de água salta do chão, faz o arco e mergulha sobre os inimigos à frente."},
	"sup_5": {"n": "Lua de Sangue", "ic": "sup_5", "el": "sangue", "t": "suprema", "sup": 5, "alc": 9.0, "r": 4.4, "c": 0.0, "cd": 18, "en": 26, "anim": "invocar", "som": "sangue", "d": "Raízes de sangue prendem quem está no ponto mirado e uma rosa de cristal bebe a vida deles."},
	"sup_6": {"n": "Jaula do Sol Morto", "ic": "sup_6", "el": "raio", "t": "suprema", "sup": 6, "alc": 9.0, "r": 3.6, "c": 0.0, "cd": 17, "en": 26, "anim": "disparar", "som": "raio", "d": "Fecha uma jaula de luz onde você mirar, bate com dois pilares e o centro irrompe."},
	"sup_7": {"n": "Coroa de Rocha Viva", "ic": "sup_7", "el": "fogo", "t": "suprema", "sup": 7, "alc": 0.0, "r": 4.6, "c": 0.0, "cd": 17, "en": 26, "anim": "girar", "som": "fogo", "d": "Aros de fogo se fecham em você e o chão explode numa coroa de rochas em brasa."},
	"sup_8": {"n": "Mira das Sete Luzes", "ic": "sup_8", "el": "arcano", "t": "suprema", "sup": 8, "alc": 9.5, "r": 4.2, "c": 0.0, "cd": 17, "en": 26, "anim": "conjurar", "som": "arcano", "d": "Sete focos cercam o ponto mirado, disparam juntos e abrem uma esfera de energia."},
	"sup_9": {"n": "Lança do Dragão Branco", "ic": "sup_9", "el": "gelo", "t": "suprema", "sup": 9, "alc": 9.0, "r": 4.2, "c": 0.0, "cd": 17, "en": 26, "anim": "conjurar", "som": "gelo", "d": "Uma lança de gelo com cabeça de fera atravessa o ar e ergue cristais gigantes."},
	"sup_10": {"n": "Queda das Lanças Negras", "ic": "sup_10", "el": "sombra", "t": "suprema", "sup": 10, "alc": 9.0, "r": 4.6, "c": 0.0, "cd": 18, "en": 26, "anim": "invocar", "som": "sombra", "d": "Seis lanças escuras cercam o alvo e uma sétima, enorme, parte o chão no meio."},
	"sup_11": {"n": "Carta do Destino", "ic": "sup_11", "el": "luz", "t": "suprema", "sup": 11, "alc": 0.0, "r": 4.8, "c": 0.0, "cd": 18, "en": 26, "anim": "invocar", "som": "luz", "d": "Uma carta vira no alto, o céu se escreve no chão e colunas de luz ferem inimigos e curam você."},
	"sup_12": {"n": "Chafariz de Lava", "ic": "sup_12", "el": "fogo", "t": "suprema", "sup": 12, "alc": 9.0, "r": 4.4, "c": 0.0, "cd": 17, "en": 26, "anim": "conjurar", "som": "fogo", "d": "O chão avisa em vermelho, racha em veias de lava e sete chafarizes de fogo sobem."},
	"sup_13": {"n": "Asas da Aurora", "ic": "sup_13", "el": "luz", "t": "suprema", "sup": 13, "alc": 0.0, "r": 5.0, "c": 0.0, "cd": 17, "en": 26, "anim": "invocar", "som": "luz", "d": "Fitas de luz se enrolam em você, um par de asas abre no alto e colunas empurram quem estiver perto."},
	"sup_14": {"n": "Risco do Vazio", "ic": "sup_14", "el": "sombra", "t": "suprema", "sup": 14, "alc": 9.0, "r": 3.8, "c": 0.0, "cd": 16, "en": 26, "anim": "disparar", "som": "sombra", "d": "Um risco de luz atravessa tudo à frente e a sombra gira cortando no meio do caminho."},
	"sup_15": {"n": "Duas Marés", "ic": "sup_15", "el": "gelo", "t": "suprema", "sup": 15, "alc": 9.0, "r": 4.8, "c": 0.0, "cd": 17, "en": 26, "anim": "conjurar", "som": "gelo", "d": "Dois paredões de água se erguem dos lados e se chocam em cima dos inimigos."},
	"sup_16": {"n": "Flor de Vidro", "ic": "sup_16", "el": "luz", "t": "suprema", "sup": 16, "alc": 9.0, "r": 4.2, "c": 0.0, "cd": 16, "en": 26, "anim": "conjurar", "som": "luz", "d": "Uma estrela dourada crava no chão e pétalas de vidro abrem duas vezes, cortando em volta."},
	"sup_17": {"n": "Raio do Firmamento", "ic": "sup_17", "el": "raio", "t": "suprema", "sup": 17, "alc": 10.0, "r": 4.2, "c": 0.0, "cd": 18, "en": 26, "anim": "disparar", "som": "raio", "d": "Um quadro de luz marca o lugar, quatro feixes se juntam e o raio desce do céu."},
	"sup_18": {"n": "Lótus de Espinhos", "ic": "sup_18", "el": "vida", "t": "suprema", "sup": 18, "alc": 9.0, "r": 4.4, "c": 0.0, "cd": 18, "en": 26, "anim": "invocar", "som": "vida", "d": "Um espinheiro prende os inimigos, o botão cresce e a flor gigante abre bebendo a vida deles."},
	"sup_19": {"n": "Astrolábio", "ic": "sup_19", "el": "arcano", "t": "suprema", "sup": 19, "alc": 0.0, "r": 4.8, "c": 0.0, "cd": 18, "en": 26, "anim": "invocar", "som": "arcano", "d": "Anéis do céu giram à sua volta com planetas em órbita e se fecham numa coluna de estrelas."},
	"sup_20": {"n": "Fendas Carmesins", "ic": "sup_20", "el": "sangue", "t": "suprema", "sup": 20, "alc": 9.0, "r": 4.4, "c": 0.0, "cd": 17, "en": 26, "anim": "girar", "som": "sangue", "d": "Rasgos vermelhos atravessam a área um atrás do outro e estacas brotam do chão."},
	"sup_21": {"n": "Cortes do Fim", "ic": "sup_21", "el": "vento", "t": "suprema", "sup": 21, "alc": 9.0, "r": 4.4, "c": 0.0, "cd": 17, "en": 26, "anim": "girar", "som": "vento", "d": "O espaço fica riscado de cortes parados e, um instante depois, todos acertam de uma vez."},
	"sup_22": {"n": "Estrela de Brasa", "ic": "sup_22", "el": "fogo", "t": "suprema", "sup": 22, "alc": 9.0, "r": 4.6, "c": 0.0, "cd": 17, "en": 26, "anim": "conjurar", "som": "fogo", "d": "Um selo se acende e estoura numa estrela de seis braços de fogo que continua queimando."},
	"sup_23": {"n": "Relógio Branco", "ic": "sup_23", "el": "gelo", "t": "suprema", "sup": 23, "alc": 0.0, "r": 5.0, "c": 0.0, "cd": 18, "en": 26, "anim": "invocar", "som": "gelo", "d": "Um mostrador gigante gira sob você, o ponteiro bate e lâminas brancas explodem em volta."},
	"sup_24": {"n": "Globo do Trovão", "ic": "sup_24", "el": "raio", "t": "suprema", "sup": 24, "alc": 9.0, "r": 4.6, "c": 0.0, "cd": 18, "en": 26, "anim": "conjurar", "som": "raio", "d": "Um globo de raios cresce no alto, despenca e a descarga varre o chão."},
	"sup_25": {"n": "Prisma Caótico", "ic": "sup_25", "el": "arcano", "t": "suprema", "sup": 25, "alc": 0.0, "r": 4.8, "c": 0.0, "cd": 18, "en": 26, "anim": "girar", "som": "arcano", "d": "Um anel escuro gira em você soltando feixes de todas as cores e estoura no final."},
	"sup_26": {"n": "Punho do Raio Dourado", "ic": "sup_26", "el": "luz", "t": "suprema", "sup": 26, "alc": 10.0, "r": 2.6, "c": 0.0, "cd": 16, "en": 26, "anim": "disparar", "som": "raio", "d": "Um soco solta um feixe dourado enrolado em molas de luz e deixa o rasgo aceso no chão."},
	"esp_coroa": {"n": "Tributo de Aço", "ic": "giro_vento", "el": "vento", "t": "volta", "dano": 3.9, "r": 5.6, "puxa": 4.5, "c": 0.3, "cd": 17, "en": 30, "est": ["lento", 2.5, 0.4], "anim": "girar", "som": "explosao", "d": "Suga todos em volta para perto e corta tudo de uma vez."},
	"mac_fome": {"n": "Banquete", "ic": "salto_sangue", "el": "sangue", "t": "investida", "dano": 3.6, "alc": 9, "r": 3.8, "c": 0.1, "cd": 16, "en": 30, "suga": 0.3, "est": ["sangra", 5, 0.35], "anim": "saltar", "som": "urro", "salto": true, "d": "Salta sobre o alvo, abre feridas e bebe parte do dano como vida."},
	"mar_vulcao": {"n": "Boca da Forja", "ic": "meteoro_terra", "el": "fogo", "t": "zona", "dano": 1.0, "alc": 6, "r": 4.4, "dur": 4, "passo": 0.5, "c": 0.45, "cd": 19, "en": 32, "est": ["queima", 3, 0.25], "anim": "golpe2", "som": "fogo", "fx": "chamas", "d": "Racha o chão e deixa a terra queimando por 4 segundos."},
	"ada_breu": {"n": "Mil Garras", "ic": "adagas_sombra", "el": "sombra", "t": "tufao", "dano": 1.05, "r": 3.0, "dur": 3.0, "cd": 17, "en": 28, "est": ["veneno", 3, 0.2], "anim": "girar", "som": "sombra", "d": "Vira um redemoinho de garras envenenadas enquanto anda."},
	"arc_encanto": {"n": "Revoada", "ic": "flechas3_luz", "el": "luz", "t": "tiro", "dano": 1.7, "alc": 13, "vel": 22, "qtd": 7, "abre": 46, "fura": true, "c": 0.35, "cd": 16, "en": 30, "anim": "disparar", "som": "flecha", "fx": "flecha", "d": "Sete flechas de luz que atravessam tudo."},
	"fog_sol": {"n": "Sol Caído", "ic": "explosao_fogo", "el": "fogo", "t": "area", "dano": 5.0, "alc": 11, "r": 4.8, "c": 0.5, "atraso": 0.9, "cd": 21, "en": 36, "est": ["queima", 5, 0.4], "anim": "invocar", "som": "fogo", "fx": "meteoro", "grande": true, "d": "Um pedaço de sol cai e deixa todos em chamas."},
	"gel_lanca": {"n": "Última Neve", "ic": "raizes_gelo", "el": "gelo", "t": "tiro", "dano": 4.4, "alc": 14, "vel": 20, "tam": 1.3, "fura": true, "c": 0.4, "cd": 17, "en": 32, "est": ["preso", 1.8, 0], "anim": "conjurar", "som": "gelo", "fx": "lasca", "d": "Uma lança de gelo atravessa a fila de inimigos e prende todos."},
	"rai_ceu": {"n": "Céu Partido", "ic": "corrente_luz", "el": "raio", "t": "corrente", "dano": 3.0, "alc": 11, "r": 7, "saltos": 9, "c": 0.3, "cd": 16, "en": 32, "est": ["atordoado", 0.7, 0], "anim": "conjurar", "som": "raio", "d": "Um raio que pula por até dez inimigos."},
	"vid_mata": {"n": "Abraço da Mata", "ic": "raizes_vida", "el": "vida", "t": "volta", "dano": 2.4, "cura": 6.0, "r": 6.0, "c": 0.35, "cd": 19, "en": 34, "est": ["preso", 1.8, 0], "anim": "invocar", "som": "vida", "d": "Raízes prendem todos em volta e devolvem muita vida a você."},
	"c_laminas": {"n": "Chuva de Lâminas", "el": "aco", "t": "tiro", "dano": 1.3, "alc": 18, "vel": 11, "qtd": 14, "abre": 340, "c": 1.0, "cd": 8, "anim": "girar", "som": "golpe_0", "fx": "faca"},
	"c_ferro": {"n": "Sentença de Ferro", "el": "luz", "t": "area", "dano": 2.6, "alc": 16, "r": 4.6, "c": 1.3, "cd": 7, "est": ["atordoado", 0.8, 0], "anim": "golpe2", "som": "explosao", "fx": "espada", "grande": true},
	"c_vento": {"n": "Ferrovento", "el": "vento", "t": "volta", "dano": 2.3, "r": 8.5, "puxa": 3.0, "c": 1.7, "cd": 13, "est": ["lento", 3, 0.4], "anim": "invocar", "som": "explosao"},
	"esp_corte": {"n": "Corte Amplo", "ic": "corte_aco", "el": "aco", "t": "golpe", "dano": 1.5, "alc": 3.2, "ang": 65, "c": 0.12, "cd": 2.6, "en": 9, "anim": "golpe1", "som": "golpe_1", "d": "Um corte largo que acerta todos à sua frente."},
	"esp_estocada": {"n": "Estocada", "ic": "estocada_aco", "el": "aco", "t": "golpe", "dano": 1.9, "alc": 5.0, "ang": 17, "c": 0.18, "cd": 3.2, "en": 10, "est": ["sangra", 4, 0.22], "anim": "estocada", "som": "golpe_2", "d": "Perfura em linha reta e deixa sangrando."},
	"esp_brado": {"n": "Brado de Guerra", "ic": "grito_aco", "el": "luz", "t": "buff", "cd": 14, "en": 14, "est": [["furia", 6, 0.25], ["pressa", 6, 0.25]], "anim": "invocar", "som": "escudo", "d": "Seu grito aumenta dano e velocidade por 6 segundos."},
	"esp_giro": {"n": "Lâmina Giratória", "ic": "giro_aco", "el": "aco", "t": "volta", "dano": 1.8, "r": 3.2, "c": 0.15, "cd": 9, "en": 15, "est": ["lento", 2.5, 0.35], "anim": "girar", "som": "golpe_0", "d": "Gira acertando tudo em volta e atrasa os inimigos."},
	"esp_luz": {"n": "Espada dos Céus", "ic": "espada_luz_luz", "el": "luz", "t": "area", "dano": 4.2, "alc": 9, "r": 3.4, "c": 0.45, "cd": 18, "en": 30, "est": ["atordoado", 1.4, 0], "anim": "invocar", "som": "explosao", "fx": "espada", "d": "Uma espada de luz despenca no lugar escolhido e atordoa."},
	"esp_vendaval": {"n": "Passo do Vendaval", "ic": "corte_duplo_aco", "el": "vento", "t": "investida", "dano": 3.4, "alc": 9, "r": 2.6, "c": 0.08, "cd": 15, "en": 28, "anim": "girar", "som": "salto", "caminho": true, "d": "Atravessa os inimigos cortando todos no caminho."},
	"mac_corte": {"n": "Talho Profundo", "ic": "sangue_sangue", "el": "sangue", "t": "golpe", "dano": 1.4, "alc": 3.0, "ang": 55, "c": 0.16, "cd": 2.8, "en": 9, "est": ["sangra", 5, 0.32], "anim": "golpe2", "som": "golpe_0", "d": "Golpe pesado que abre um ferimento."},
	"mac_giro": {"n": "Arco de Ferro", "ic": "machado_aco", "el": "aco", "t": "volta", "dano": 1.55, "r": 3.0, "c": 0.18, "cd": 3.4, "en": 11, "anim": "girar", "som": "golpe_1", "d": "Gira o machado ao redor do corpo."},
	"mac_salto": {"n": "Salto do Lenhador", "ic": "salto_terra", "el": "terra", "t": "investida", "dano": 2.0, "alc": 8, "r": 2.8, "c": 0.05, "cd": 11, "en": 16, "est": ["lento", 2.5, 0.4], "anim": "saltar", "som": "terra", "salto": true, "d": "Pula no lugar escolhido e racha o chão."},
	"mac_sede": {"n": "Sede de Batalha", "ic": "cura_sangue", "el": "sangue", "t": "buff", "cd": 16, "en": 15, "est": [["sede", 7, 0.30], ["furia", 7, 0.12]], "anim": "invocar", "som": "rosnado", "d": "Por 7 segundos, parte do dano que causa vira vida."},
	"mac_tornado": {"n": "Tufão Escarlate", "ic": "machado_giro_sangue", "el": "sangue", "t": "tufao", "dano": 0.95, "r": 3.4, "dur": 3.2, "cd": 18, "en": 30, "anim": "girar", "som": "golpe_0", "d": "Gira sem parar enquanto anda, cortando tudo por perto."},
	"mac_execucao": {"n": "Sentença", "ic": "explosao_sangue", "el": "sangue", "t": "golpe", "dano": 3.6, "alc": 4.0, "ang": 50, "c": 0.4, "cd": 15, "en": 28, "final": 1.0, "anim": "golpe2", "som": "explosao", "d": "Golpe brutal. Dobra o dano em quem está quase caindo."},
	"mar_golpe": {"n": "Marretada", "ic": "martelo_terra", "el": "terra", "t": "area", "dano": 1.6, "alc": 2.6, "r": 2.3, "c": 0.26, "cd": 3.0, "en": 10, "est": ["lento", 2, 0.4], "anim": "golpe2", "som": "terra", "d": "Esmaga o chão à frente e atrasa os inimigos."},
	"mar_onda": {"n": "Onda de Pedra", "ic": "tremor_terra", "el": "terra", "t": "tiro", "dano": 1.6, "alc": 9, "vel": 13, "tam": 1.1, "fura": true, "c": 0.26, "cd": 3.8, "en": 12, "anim": "golpe1", "som": "terra", "fx": "pedras", "d": "Uma fileira de pedras rasga o chão em linha reta."},
	"mar_salto": {"n": "Queda do Colosso", "ic": "rocha_terra", "el": "terra", "t": "investida", "dano": 1.9, "alc": 7, "r": 3.0, "c": 0.05, "cd": 13, "en": 18, "est": ["atordoado", 1.1, 0], "anim": "saltar", "som": "terra", "salto": true, "d": "Salta e cai com tudo, atordoando."},
	"mar_puxar": {"n": "Chamado de Ferro", "ic": "puxar_luz", "el": "luz", "t": "volta", "dano": 0.8, "r": 6.5, "c": 0.2, "cd": 13, "en": 16, "puxa": 5.0, "anim": "invocar", "som": "escudo", "d": "Arrasta todos os inimigos próximos para perto de você."},
	"mar_terremoto": {"n": "Terremoto", "ic": "tremor_terra", "el": "terra", "t": "zona", "dano": 0.85, "alc": 0, "r": 6.0, "dur": 3.2, "passo": 0.5, "c": 0.4, "cd": 20, "en": 32, "est": ["lento", 1, 0.5], "anim": "golpe2", "som": "explosao", "fx": "tremor", "d": "O chão treme por 3 segundos em volta de onde você bateu."},
	"mar_juizo": {"n": "Martelo do Trovão", "ic": "raio_luz", "el": "luz", "t": "area", "dano": 4.4, "alc": 9, "r": 3.2, "c": 0.5, "cd": 18, "en": 30, "est": ["atordoado", 1.6, 0], "anim": "invocar", "som": "raio", "fx": "raio", "d": "Chama um trovão que esmaga e atordoa."},
	"ada_corte": {"n": "Cortes Gêmeos", "ic": "adagas_aco", "el": "aco", "t": "golpe", "dano": 1.6, "alc": 2.6, "ang": 55, "c": 0.06, "cd": 2.0, "en": 7, "anim": "golpe1", "som": "golpe_2", "d": "Dois cortes muito rápidos."},
	"ada_veneno": {"n": "Lâmina Peçonhenta", "ic": "veneno_veneno", "el": "veneno", "t": "golpe", "dano": 1.0, "alc": 2.8, "ang": 40, "c": 0.08, "cd": 2.8, "en": 9, "est": ["veneno", 6, 0.38], "anim": "estocada", "som": "golpe_2", "d": "Corte que envenena por 6 segundos."},
	"ada_passo": {"n": "Passo Sombrio", "ic": "piscar_sombra", "el": "sombra", "t": "piscar", "alc": 7, "cd": 9, "en": 13, "est": [["pressa", 2.5, 0.3]], "anim": "girar", "som": "sombra", "d": "Some e reaparece no lugar escolhido, mais rápido."},
	"ada_leque": {"n": "Leque de Facas", "ic": "adaga_voa_sombra", "el": "sombra", "t": "tiro", "dano": 0.95, "alc": 8, "vel": 22, "qtd": 5, "abre": 50, "c": 0.1, "cd": 8, "en": 14, "anim": "golpe1", "som": "golpe_2", "fx": "faca", "d": "Arremessa cinco facas em leque."},
	"ada_ceifa": {"n": "Ceifa Final", "ic": "caveira_sombra", "el": "sombra", "t": "investida", "dano": 4.4, "alc": 9, "r": 2.0, "c": 0.05, "cd": 15, "en": 28, "final": 0.7, "anim": "estocada", "som": "sombra", "d": "Avança num piscar de olhos. Mais forte contra quem está ferido."},
	"ada_sombra": {"n": "Manto da Noite", "ic": "sombra_sombra", "el": "sombra", "t": "buff", "cd": 20, "en": 26, "est": [["oculto", 5, 0], ["pressa", 5, 0.4], ["furia", 7, 0.7]], "anim": "invocar", "som": "sombra", "d": "Fica invisível às criaturas e prepara um ataque devastador."},
	"arc_tiro": {"n": "Tiro Certeiro", "ic": "flecha_vento", "el": "vento", "t": "tiro", "dano": 1.75, "alc": 13, "vel": 30, "c": 0.2, "cd": 2.6, "en": 9, "anim": "disparar", "som": "flecha", "fx": "flecha", "d": "Uma flecha rápida e precisa."},
	"arc_triplo": {"n": "Tiro Triplo", "ic": "flechas3_vento", "el": "vento", "t": "tiro", "dano": 0.95, "alc": 11, "vel": 26, "qtd": 3, "abre": 26, "c": 0.2, "cd": 3.2, "en": 11, "anim": "disparar", "som": "flecha", "fx": "flecha", "d": "Três flechas abertas em leque."},
	"arc_recuo": {"n": "Salto para Trás", "ic": "sombra_vento", "el": "vento", "t": "investida", "alc": 6.5, "r": 0, "c": 0, "cd": 10, "en": 13, "re": true, "est_p": [["pressa", 2.5, 0.3]], "anim": "saltar", "som": "salto", "salto": true, "d": "Pula para longe da mira e ganha velocidade."},
	"arc_armadilha": {"n": "Armadilha", "ic": "armadilha_terra", "el": "terra", "t": "area", "dano": 0.9, "alc": 9, "r": 2.4, "atraso": 0.5, "c": 0.2, "cd": 12, "en": 15, "est": ["preso", 2.4, 0], "anim": "esfolar", "som": "pedra_0", "d": "Prende no chão quem estiver na área."},
	"arc_chuva": {"n": "Chuva de Flechas", "ic": "chuva_f_vento", "el": "vento", "t": "zona", "dano": 0.75, "alc": 12, "r": 4.0, "dur": 3.5, "passo": 0.45, "c": 0.4, "cd": 18, "en": 30, "est": ["lento", 1, 0.3], "anim": "disparar", "som": "flecha", "fx": "flechas", "d": "Flechas caem do céu por alguns segundos."},
	"arc_carregada": {"n": "Flecha do Trovão", "ic": "flecha_carga_raio", "el": "raio", "t": "tiro", "dano": 4.6, "alc": 16, "vel": 36, "tam": 0.9, "fura": true, "c": 0.8, "cd": 16, "en": 30, "anim": "disparar", "som": "raio", "fx": "flecha", "grande": true, "d": "Carrega e dispara uma flecha que atravessa tudo."},
	"fog_bola": {"n": "Bola de Fogo", "ic": "bola_fogo_fogo", "el": "fogo", "t": "tiro", "dano": 1.7, "alc": 11, "vel": 17, "exp": 2.0, "c": 0.3, "cd": 2.7, "en": 10, "est": ["queima", 3, 0.2], "anim": "conjurar", "som": "fogo", "fx": "bola", "d": "Explode no impacto e põe fogo."},
	"fog_sopro": {"n": "Sopro de Brasa", "ic": "sopro_fogo", "el": "fogo", "t": "golpe", "dano": 1.45, "alc": 6, "ang": 34, "c": 0.2, "cd": 3.2, "en": 12, "est": ["queima", 4, 0.28], "anim": "conjurar", "som": "fogo", "fx": "cone", "d": "Um cone de chamas à sua frente."},
	"fog_muralha": {"n": "Tapete de Chamas", "ic": "muralha_fogo_fogo", "el": "fogo", "t": "zona", "dano": 0.5, "alc": 10, "r": 3.0, "dur": 5, "passo": 0.5, "c": 0.25, "cd": 12, "en": 18, "anim": "invocar", "som": "fogo", "fx": "chamas", "d": "Deixa o chão em chamas por 5 segundos."},
	"fog_explosao": {"n": "Estouro", "ic": "explosao_fogo", "el": "fogo", "t": "volta", "dano": 1.6, "r": 3.6, "c": 0.12, "cd": 10, "en": 16, "empurra": 4.0, "anim": "invocar", "som": "explosao", "d": "Explode em volta de você e empurra os inimigos."},
	"fog_meteoro": {"n": "Meteoro", "ic": "meteoro_fogo", "el": "fogo", "t": "area", "dano": 5.2, "alc": 12, "r": 4.2, "c": 0.6, "atraso": 0.7, "cd": 20, "en": 34, "est": ["queima", 5, 0.4], "anim": "invocar", "som": "explosao", "fx": "meteoro", "d": "Uma rocha em chamas cai do céu e devasta a área."},
	"fog_fenix": {"n": "Voo da Fênix", "ic": "fenix_fogo", "el": "fogo", "t": "tiro", "dano": 4.0, "alc": 15, "vel": 15, "tam": 1.9, "fura": true, "c": 0.45, "cd": 18, "en": 32, "est": ["queima", 4, 0.4], "anim": "invocar", "som": "fogo", "fx": "fenix", "d": "Uma ave de fogo atravessa o campo queimando tudo."},
	"gel_lasca": {"n": "Lança de Gelo", "ic": "lasca_gelo", "el": "gelo", "t": "tiro", "dano": 1.6, "alc": 12, "vel": 21, "c": 0.25, "cd": 2.5, "en": 9, "est": ["lento", 2.5, 0.3], "anim": "conjurar", "som": "gelo", "fx": "lasca", "d": "Perfura e atrasa o alvo."},
	"gel_leque": {"n": "Estilhaços", "ic": "floco_gelo", "el": "gelo", "t": "tiro", "dano": 0.85, "alc": 9, "vel": 19, "qtd": 4, "abre": 40, "c": 0.22, "cd": 3.2, "en": 11, "est": ["lento", 1.5, 0.25], "anim": "conjurar", "som": "gelo", "fx": "lasca", "d": "Quatro lascas de gelo em leque."},
	"gel_prisao": {"n": "Prisão Glacial", "ic": "prisao_gelo", "el": "gelo", "t": "area", "dano": 1.1, "alc": 10, "r": 2.6, "c": 0.3, "cd": 13, "en": 17, "est": ["preso", 2.2, 0], "anim": "invocar", "som": "gelo", "fx": "espinhos", "d": "Espinhos de gelo prendem quem estiver na área."},
	"gel_armadura": {"n": "Armadura de Gelo", "ic": "escudo_gelo", "el": "gelo", "t": "buff", "cd": 15, "en": 16, "est": [["escudo", 6, 3.2]], "anim": "invocar", "som": "gelo", "d": "Uma casca de gelo absorve dano."},
	"gel_nevasca": {"n": "Nevasca", "ic": "nevasca_gelo", "el": "gelo", "t": "zona", "dano": 0.72, "alc": 12, "r": 5.0, "dur": 4.5, "passo": 0.5, "c": 0.5, "cd": 20, "en": 33, "est": ["lento", 1, 0.55], "anim": "invocar", "som": "gelo", "fx": "neve", "d": "Uma tempestade de neve congela a área."},
	"gel_estrela": {"n": "Estrela da Geada", "ic": "esfera_gelo", "el": "gelo", "t": "area", "dano": 4.4, "alc": 11, "r": 3.6, "c": 0.55, "cd": 18, "en": 31, "est": ["preso", 1.8, 0], "anim": "invocar", "som": "gelo", "fx": "espinhos", "grande": true, "d": "Um jardim de cristais explode do chão."},
	"rai_raio": {"n": "Relâmpago", "ic": "raio_raio", "el": "raio", "t": "area", "dano": 1.65, "alc": 11, "r": 1.7, "c": 0.28, "cd": 2.6, "en": 10, "anim": "conjurar", "som": "raio", "fx": "raio", "d": "Um raio cai no lugar escolhido."},
	"rai_corrente": {"n": "Corrente Elétrica", "ic": "corrente_raio", "el": "raio", "t": "corrente", "dano": 1.25, "alc": 10, "r": 6, "saltos": 4, "c": 0.25, "cd": 3.4, "en": 12, "anim": "conjurar", "som": "raio", "d": "Pula de inimigo em inimigo."},
	"rai_piscar": {"n": "Salto Elétrico", "ic": "piscar_raio", "el": "raio", "t": "piscar", "alc": 8, "dano": 0.9, "r": 2.5, "cd": 11, "en": 15, "anim": "girar", "som": "raio", "d": "Vira relâmpago e estoura onde chega."},
	"rai_campo": {"n": "Campo Magnético", "ic": "puxar_raio", "el": "raio", "t": "area", "dano": 0.9, "alc": 10, "r": 4.5, "c": 0.3, "cd": 13, "en": 17, "puxa": 4.0, "est": ["silencio", 2, 0], "anim": "invocar", "som": "raio", "d": "Puxa os inimigos para o centro e cala suas magias."},
	"rai_tempestade": {"n": "Tempestade", "ic": "tempestade_raio", "el": "raio", "t": "zona", "dano": 0.9, "alc": 12, "r": 4.8, "dur": 4, "passo": 0.5, "c": 0.5, "cd": 20, "en": 34, "anim": "invocar", "som": "raio", "fx": "raios", "d": "Raios caem sem parar sobre a área."},
	"rai_esfera": {"n": "Orbe da Tormenta", "ic": "esfera_raio", "el": "raio", "t": "tiro", "dano": 3.9, "alc": 14, "vel": 9, "tam": 1.7, "fura": true, "c": 0.4, "cd": 17, "en": 31, "est": ["atordoado", 0.8, 0], "anim": "conjurar", "som": "raio", "fx": "orbe", "d": "Um orbe lento que atordoa tudo que atravessa."},
	"vid_folha": {"n": "Lâmina de Folha", "ic": "folha_vida", "el": "vida", "t": "tiro", "dano": 1.45, "alc": 11, "vel": 20, "c": 0.22, "cd": 2.4, "en": 8, "suga": 0.35, "anim": "conjurar", "som": "fibra_0", "fx": "folha", "d": "Fere o alvo e devolve parte como vida."},
	"vid_toque": {"n": "Toque Vital", "ic": "cura_vida", "el": "vida", "t": "cura", "cura": 2.2, "c": 0.35, "cd": 4, "en": 15, "anim": "invocar", "som": "vida", "d": "Recupera sua vida na hora."},
	"vid_raizes": {"n": "Raízes Vivas", "ic": "raizes_vida", "el": "vida", "t": "area", "dano": 1.0, "alc": 10, "r": 2.6, "c": 0.28, "cd": 12, "en": 16, "est": ["preso", 2.5, 0], "anim": "invocar", "som": "madeira_0", "fx": "raizes", "d": "Raízes brotam e agarram os inimigos."},
	"vid_renovar": {"n": "Renovação", "ic": "cura_area_vida", "el": "vida", "t": "buff", "cd": 14, "en": 18, "est": [["regen", 8, 0.55]], "anim": "invocar", "som": "vida", "d": "Recupera vida aos poucos por 8 segundos."},
	"vid_florescer": {"n": "Florescer", "ic": "florescer_vida", "el": "vida", "t": "volta", "dano": 2.6, "cura": 3.5, "r": 5.5, "c": 0.45, "cd": 19, "en": 32, "anim": "invocar", "som": "vida", "d": "A terra floresce: cura você e fere os inimigos em volta."},
	"vid_espiritos": {"n": "Espíritos da Mata", "ic": "espirito_vida", "el": "vida", "t": "tiro", "dano": 1.15, "alc": 13, "vel": 12, "qtd": 5, "abre": 110, "guia": true, "suga": 0.25, "c": 0.4, "cd": 17, "en": 30, "anim": "invocar", "som": "vida", "fx": "orbe", "d": "Cinco espíritos perseguem os inimigos e trazem vida de volta."},
	"cab_escudo": {"n": "Muralha", "ic": "escudo_aco", "el": "aco", "t": "buff", "cd": 24, "en": 12, "est": [["escudo", 6, 4.0]], "som": "escudo", "d": "Absorve muito dano por 6 segundos."},
	"cab_olho": {"n": "Olho da Onça", "ic": "olho_vento", "el": "vento", "t": "buff", "cd": 26, "en": 10, "est": [["furia", 8, 0.18], ["pressa", 8, 0.10]], "som": "rosnado", "d": "Foco de caçador: mais dano por 8 segundos."},
	"cab_purifica": {"n": "Mente Clara", "ic": "purificar_luz", "el": "luz", "t": "buff", "cd": 26, "en": 0, "est": [["energia", 5, 12]], "limpa": true, "som": "vida", "d": "Remove males e devolve energia."},
	"pei_reflete": {"n": "Couraça Espinhosa", "ic": "escudo_reflete_luz", "el": "luz", "t": "buff", "cd": 28, "en": 14, "est": [["defesa", 6, 0.35], ["reflete", 6, 0.35]], "som": "escudo", "d": "Recebe menos dano e devolve parte dele."},
	"pei_furia": {"n": "Sangue Quente", "ic": "punho_sangue", "el": "sangue", "t": "buff", "cd": 28, "en": 14, "est": [["ligeiro", 7, 0.35], ["sede", 7, 0.10]], "som": "rosnado", "d": "Ataca mais rápido e rouba vida."},
	"pei_foco": {"n": "Sobrecarga", "ic": "foco_raio", "el": "raio", "t": "buff", "cd": 28, "en": 0, "est": [["furia", 7, 0.32]], "som": "raio", "d": "Suas magias ficam muito mais fortes."},
	"pes_investida": {"n": "Trombada", "ic": "investida_terra", "el": "terra", "t": "investida", "dano": 0.8, "alc": 8, "r": 2.0, "c": 0, "cd": 20, "en": 10, "est": ["atordoado", 0.8, 0], "anim": "correr", "som": "terra", "d": "Avança com o ombro e atordoa."},
	"pes_vento": {"n": "Pés de Vento", "ic": "bota_vento", "el": "vento", "t": "buff", "cd": 20, "en": 8, "est": [["pressa", 5, 0.6]], "som": "salto", "d": "Corre muito mais rápido por 5 segundos."},
	"pes_piscar": {"n": "Dobra", "ic": "bota_raio", "el": "raio", "t": "piscar", "alc": 9, "cd": 22, "en": 12, "som": "sombra", "d": "Aparece num lugar próximo num piscar de olhos."},
	# criaturas
	"m_investida": {"n": "Investida", "el": "terra", "t": "investida", "dano": 1.7, "alc": 8, "r": 1.6, "c": 0.7, "cd": 8, "anim": "correr", "som": "rosnado", "caminho": true},
	"m_bote": {"n": "Bote", "el": "sangue", "t": "investida", "dano": 1.6, "alc": 7, "r": 1.7, "c": 0.55, "cd": 7, "est": ["sangra", 4, 0.2], "anim": "golpe2", "som": "rosnado", "salto": true},
	"m_teia": {"n": "Teia", "el": "aco", "t": "tiro", "dano": 0.9, "alc": 9, "vel": 12, "c": 0.6, "cd": 7, "est": ["preso", 1.4, 0], "anim": "invocar", "som": "fibra_1", "fx": "orbe"},
	"m_veneno": {"n": "Cuspe", "el": "veneno", "t": "area", "dano": 1.3, "alc": 9, "r": 2.2, "c": 0.8, "cd": 7, "est": ["veneno", 4, 0.25], "anim": "invocar", "som": "coaxo"},
	"m_raizes": {"n": "Raízes", "el": "vida", "t": "area", "dano": 1.4, "alc": 9, "r": 2.4, "c": 0.9, "cd": 8, "est": ["preso", 1.3, 0], "anim": "invocar", "som": "madeira_1", "fx": "raizes"},
	"m_tremor": {"n": "Tremor", "el": "terra", "t": "volta", "dano": 1.9, "r": 4.0, "c": 1.0, "cd": 8, "est": ["lento", 2, 0.4], "anim": "golpe2", "som": "terra"},
	"m_gelo": {"n": "Estilhaço", "el": "gelo", "t": "area", "dano": 1.8, "alc": 9, "r": 2.8, "c": 1.0, "cd": 7, "est": ["lento", 3, 0.5], "anim": "invocar", "som": "gelo", "fx": "espinhos"},
	"m_brasa": {"n": "Erupção", "el": "fogo", "t": "area", "dano": 1.8, "alc": 9, "r": 2.8, "c": 1.0, "cd": 7, "est": ["queima", 4, 0.25], "anim": "invocar", "som": "fogo"},
	"m_patada": {"n": "Patada", "el": "sangue", "t": "golpe", "dano": 2.0, "alc": 4.0, "ang": 60, "c": 0.8, "cd": 7, "est": ["atordoado", 0.6, 0], "anim": "golpe2", "som": "urro"},
	"m_corte": {"n": "Corte", "el": "aco", "t": "golpe", "dano": 1.7, "alc": 3.6, "ang": 55, "c": 0.65, "cd": 6, "anim": "golpe2", "som": "golpe_0"},
	"m_sombra": {"n": "Seta Sombria", "el": "sombra", "t": "tiro", "dano": 1.4, "alc": 11, "vel": 12, "c": 0.5, "cd": 4, "anim": "conjurar", "som": "sombra", "fx": "orbe"},
	"m_cova": {"n": "Cova Fria", "el": "sombra", "t": "zona", "dano": 0.5, "alc": 9, "r": 3.0, "dur": 3, "passo": 0.5, "c": 1.0, "cd": 11, "anim": "invocar", "som": "sombra", "fx": "chamas"},
	"c_espinhos": {"n": "Jardim de Espinhos", "el": "vida", "t": "area", "dano": 2.4, "alc": 14, "r": 4.5, "c": 1.4, "cd": 9, "est": ["preso", 1.4, 0], "anim": "invocar", "som": "terra", "fx": "raizes", "grande": true},
	"c_sementes": {"n": "Sementes Vivas", "el": "veneno", "t": "tiro", "dano": 1.2, "alc": 16, "vel": 9, "qtd": 9, "abre": 200, "c": 1.0, "cd": 7, "anim": "conjurar", "som": "vida", "fx": "orbe"},
	"c_esmaga": {"n": "Esmagamento", "el": "terra", "t": "volta", "dano": 2.6, "r": 7.0, "c": 1.6, "cd": 10, "est": ["atordoado", 0.9, 0], "anim": "golpe2", "som": "explosao"},
	"c_brasas": {"n": "Chuva de Brasa", "el": "fogo", "t": "zona", "dano": 0.8, "alc": 14, "r": 5.0, "dur": 4, "passo": 0.5, "c": 1.2, "cd": 12, "anim": "invocar", "som": "fogo", "fx": "chamas"},
	"c_salto": {"n": "Salto Real", "el": "veneno", "t": "investida", "dano": 2.3, "alc": 14, "r": 5.0, "c": 1.0, "cd": 9, "est": ["veneno", 5, 0.3], "anim": "golpe2", "som": "coaxo", "salto": true},
	"c_bafo": {"n": "Bafo do Brejo", "el": "veneno", "t": "golpe", "dano": 2.2, "alc": 10, "ang": 35, "c": 1.2, "cd": 8, "est": ["veneno", 5, 0.4], "anim": "invocar", "som": "coaxo", "fx": "cone"},
	"c_gelo": {"n": "Avalanche", "el": "gelo", "t": "area", "dano": 2.4, "alc": 14, "r": 5.0, "c": 1.4, "cd": 9, "est": ["lento", 3, 0.5], "anim": "invocar", "som": "gelo", "fx": "espinhos", "grande": true}}

## criaturas: nome, vida x, dano x, velocidade, alcance, raio do corpo, habilidades, couro (0-1), som, bravo?
## voz de quem não tem gravação própria
const VOZ := {"lobo_neve": "lobo", "golem_gelo": "golem", "golem_brasa": "golem", "esqueleto_mago": "esqueleto", "rainha_raiz": "ente", "bandido": "gente", "rival": "", "cacador": "gente", "rei_ferro": "chefe", "ventania": "", "monge": "gente", "druida": "gente", "cavaleiro": "gente", "encantado": "", "cervo": "", "capivara": ""}
var BICHOS := {
	"cervo": ["Cervo-do-campo", 0.8, 0.7, 4.6, 1.8, 0.5, [], 1.0, "", false], "capivara": ["Capivara", 1.0, 0.6, 3.6, 1.6, 0.5, [], 1.0, "", false],
	"javali": ["Javali", 1.0, 1.0, 4.4, 1.7, 0.55, ["m_investida"], 1.0, "rosnado", true], "lobo": ["Lobo-guará Sombrio", 0.9, 1.05, 5.4, 1.8, 0.5, ["m_bote"], 1.0, "uivo", true],
	"lobo_neve": ["Lobo da Serra", 0.95, 1.1, 5.4, 1.8, 0.5, ["m_bote"], 1.0, "uivo", true], "onca": ["Onça-pintada", 1.1, 1.2, 5.8, 1.9, 0.55, ["m_bote"], 1.0, "rosnado", true],
	"urso_neve": ["Urso da Serra", 1.6, 1.25, 4.4, 2.3, 0.8, ["m_patada"], 1.2, "urro", true], "sapo": ["Sapo-boi Gigante", 1.0, 0.95, 4.0, 1.9, 0.6, ["m_veneno"], 0.6, "coaxo", true],
	"aranha": ["Caranguejeira", 0.95, 1.1, 5.0, 2.0, 0.65, ["m_teia"], 0.3, "rosnado", true], "ente": ["Ente Retorcido", 1.5, 1.15, 3.4, 2.4, 0.7, ["m_raizes"], 0.0, "madeira_1", true],
	"bandido": ["Cangaceiro", 1.0, 1.1, 4.6, 2.2, 0.45, ["m_corte"], 0.0, "", true], "esqueleto": ["Afogado", 1.0, 1.1, 4.2, 2.2, 0.45, ["m_corte"], 0.0, "", true],
	"esqueleto_mago": ["Afogado Feiticeiro", 0.8, 1.15, 3.8, 9.5, 0.45, ["m_sombra", "m_cova"], 0.0, "", true], "golem": ["Golem de Pedra", 1.9, 1.3, 3.2, 2.5, 0.85, ["m_tremor"], 0.0, "terra", true],
	"golem_gelo": ["Golem de Gelo", 1.8, 1.3, 3.3, 2.5, 0.85, ["m_gelo"], 0.0, "terra", true],
	"golem_brasa": ["Golem de Brasa", 1.7, 1.35, 3.4, 2.5, 0.85, ["m_brasa"], 0.0, "terra", true], "rainha_raiz": ["Rainha-Raiz", 1.0, 1.0, 3.2, 3.4, 1.4, ["c_espinhos", "c_sementes"], 0.0, "madeira_2", true],
	"rival": ["Rival", 1.0, 1.0, 5.0, 2.3, 0.45, [], 0.0, "", true], "cacador": ["Caçador de Recompensa", 1.0, 1.0, 5.2, 2.3, 0.45, [], 0.0, "", true], "rei_ferro": ["Rei de Ferro", 1.25, 1.05, 4.0, 3.2, 1.0, ["c_ferro"], 0.0, "urro", true]}
var HAB_CHEFE := {"rainha_raiz": ["c_espinhos", "c_sementes"], "golem_brasa": ["c_esmaga", "c_brasas"], "sapo": ["c_salto", "c_bafo"], "golem_gelo": ["c_esmaga", "c_gelo"], "ente": ["c_espinhos", "c_sementes"], "rei_ferro": ["c_ferro", "c_laminas", "c_vento", "c_esmaga"]}

## ---- continente: 8 biomas, 8 cidades
const BIOMAS := ["Mata do Cambará", "Chapada Rubra", "Brejo Fundo", "Serra Branca", "Campina Dourada", "Ipezal", "Cinzal", "Lumeeira"]
const BASE_BIO := [0, 1, 2, 3, 1, 0, 1, 3]
const TOM := [Vector3(1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 1), Vector3(1.26, 0.98, 0.58), Vector3(1.06, 1.02, 0.92), Vector3(0.62, 0.56, 0.60), Vector3(0.72, 0.82, 1.16)]
const TITULOS := {"forja": ["Ferreiro", "Ferreira"], "fornalha": ["Mestre", "Mestra"], "serraria": ["Seu", "Dona"], "curtume": ["Seu", "Dona"], "tear": ["Tecelão", "Tecelã"], "cantaria": ["Pedreiro", "Pedreira"], "estabulo": ["Vaqueiro", "Vaqueira"], "casa_c": ["Cozinheiro", "Cozinheira"], "arena": ["Mestre", "Mestra"], "mercado": ["Mascate", "Mascate"], "banco": ["Banqueiro", "Banqueira"], "casa_torre": ["Mago", "Maga"], "prefeitura": ["Prefeito", "Prefeita"]}
## esp: o que a cidade refina melhor; carga: mercadoria que só ela vende; gente: nomes (feminino com *), na ordem de TITULOS
const CIDADES := {
	"porto_ipe": {"esp": "madeira", "carga": "Farinha do Ipê", "gente": "Bento Iara* Tomé Zefa* Rosa* Raul Chico Nair* Dário Abel Inês* Anselmo Helena*", "fala": "Porto de rio, casa de quem chega."},
	"barro_alto": {"esp": "pedra", "carga": "Cerâmica Rubra", "gente": "Damasceno Jurema* Quitéria* Olavo Cida* Zeca Lia* Tião Rita* Farias Elói Morgana* Aparício", "fala": "Olaria, poeira vermelha e gente de palavra."},
	"palafitas": {"esp": "couro", "carga": "Peixe Defumado", "gente": "Nilo Socorro* Marajó Dalva* Tainá* Ubirajara Janaína* Pedro Iracema* Vado Cleonice* Raoni Amara*", "fala": "Casas altas sobre a água parada."},
	"santa_nevoa": {"esp": "minerio", "carga": "Queijo da Serra", "gente": "Otto Gertrude* Klaus Berta* Helga* Anton Frida* Bruno Ingrid* Emil Leopoldo Sofia* Augusto", "fala": "O sino toca quando a neblina desce."},
	"estancia": {"esp": "fibra", "carga": "Erva-mate", "gente": "Gaudêncio Anahí* Laçador Mercedes* Ramona* Ciro Blau Eulália* Neco Bibiana* Honório Zuleica* Rodrigo", "fala": "Campo aberto até onde a vista cansa."},
	"vila_florada": {"esp": "fibra", "carga": "Mel de Ipê", "gente": "Valdir Flora* Jacinto Violeta* Margarida* Narciso Açucena* Hortência* Silvano Íris* Florêncio Dália* Rosalvo", "fala": "Aqui sempre é tempo de flor."},
	"forte_cinza": {"esp": "minerio", "carga": "Pólvora Negra", "gente": "Brás Carvoeira* Fuligem Escória* Cinira* Tenório Corvo Brasilina* Sargento Vulcano Faustina* Tição Comandante", "fala": "Último portão antes da terra queimada."},
	"lumiar": {"esp": "madeira", "carga": "Vidro de Luar", "gente": "Astério Selene* Hélio Aurora* Stella* Órion Nébula* Vesper Alva* Cometa Lúcio Celeste* Lucerna*", "fala": "A noite aqui nunca escurece de todo."}}
func pessoa(cid: String, of: String) -> Array:   ## [nome com título, é mulher]
	if OFICINAS.has(of) and (cid == "porto_ipe" or not TITULOS.has(of)): var o: String = OFICINAS[of][1]; return [o, o.split(" ")[0] in ["Dona", "Mestra", "Tecelã", "Cozinheira", "Banqueira", "Prefeita", "Corretora"]]
	var g: String = CIDADES[cid].gente.split(" ")[TITULOS.keys().find(of)]; var f := g.ends_with("*"); return [TITULOS[of][1 if f else 0] + " " + g.trim_suffix("*"), f]
const REGIOES := ["Mata do Cambará", "Chapada Rubra", "Brejo Fundo", "Serra Branca"]
const PERIGO := [["Segura", Color("6fd06a")], ["Segura", Color("6fd06a")], ["Segura", Color("6fd06a")], ["Arriscada", Color("f0c23a")], ["Arriscada", Color("f0c23a")], ["Mortal", Color("ff5a48")], ["Mortal", Color("ff5a48")], ["Mortal", Color("ff5a48")], ["Mortal", Color("ff5a48")]]

## oficinas da cidade
const OFICINAS := {
	"forja": ["Forja", "Ferreiro Bento"], "fornalha": ["Fornalha", "Mestra Iara"], "serraria": ["Serraria", "Seu Tomé"], "curtume": ["Curtume", "Dona Zefa"],
	"tear": ["Tear", "Tecelã Rosa"], "cantaria": ["Cantaria", "Pedreiro Raul"], "estabulo": ["Estábulo", "Vaqueiro Chico"], "casa_c": ["Taverna", "Cozinheira Nair"],
	"bancada": ["Bancada do Pouso", "Tropeiro Damião"], "sitio": ["Sítio do Ipê", "Corretora Lurdes"], "arena": ["Arena do Ipê", "Mestre Dário"], "mercado": ["Mercado", "Mascate Abel"], "banco": ["Banco", "Banqueira Inês"], "casa_torre": ["Torre de Encanto", "Mago Anselmo"], "prefeitura": ["Prefeitura", "Prefeita Helena"]}
const REFINA_EM := {"fornalha": "minerio", "serraria": "madeira", "curtume": "couro", "tear": "fibra", "cantaria": "pedra"}

## temas de masmorra, um por região: cor da pedra, criaturas, guardião, enfeites
const TEMAS := [
	{"cor": Color("7d9468"), "bichos": ["ente", "aranha", "esqueleto", "lobo"], "chefe": ["ente", "Guardião das Raízes", 1.45], "enf": ["samambaia", "cogumelos", "ossada", "cogumelos_azul"], "luz": Color("b8ff9a")},
	{"cor": Color("b0694a"), "bichos": ["bandido", "golem", "golem_brasa", "esqueleto"], "chefe": ["golem_brasa", "Guardião da Fornalha", 1.35], "enf": ["barris", "caixotes", "ossada", "rocha_rubra"], "luz": Color("ff9a4a")},
	{"cor": Color("5f8a84"), "bichos": ["esqueleto", "esqueleto_mago", "sapo", "aranha"], "chefe": ["sapo", "Guardião do Lodo", 1.9], "enf": ["ossada", "junco", "cogumelos", "barris"], "luz": Color("7fffd0")},
	{"cor": Color("8fb4d8"), "bichos": ["lobo_neve", "golem_gelo", "esqueleto", "esqueleto_mago"], "chefe": ["golem_gelo", "Guardião do Sincelo", 1.35], "enf": ["ossada", "cristal", "caixotes", "rocha_neve"], "luz": Color("8fd8ff")}]
## arena: nome, arma, armadura, nível, quantos entram junto
var RIVAIS := [["Zé Faísca", "espada_a", "couro", 1, 1], ["Tina Flecheira", "arco_a", "couro", 1, 1], ["Bastião", "martelo_a", "placa", 2, 1], ["Irmãs Navalha", "adagas_a", "couro", 2, 2], ["Mestre Cinza", "fogo_a", "pano", 3, 1], ["Rufino Machado", "machado_b", "placa", 3, 1],
	["Dama Geada", "gelo_b", "pano", 4, 1], ["Dupla do Trovão", "raio_a", "pano", 4, 2], ["Capitão Ferreira", "espada_b", "placa", 5, 1], ["Sombra de Aruanda", "adagas_c", "couro", 5, 1], ["Os Três Tições", "fogo_b", "pano", 6, 3], ["Aurora Invicta", "espada_c", "placa", 6, 1]]
## sítio: preço, canteiros, currais, ajudantes
const SITIO := [[0, 0, 0, 0], [600, 4, 1, 0], [6000, 6, 2, 1], [40000, 8, 4, 3]]
const CRIAR := ["", "", "Galinhas", "Cabras", "Vacas", "Abelhas", "Emas-áureas", "Búfalas", "Emas-lunares"]
const T_PLANTA := [0, 0, 240, 420, 660, 960, 1320, 1620, 1980]    ## segundos de verdade, mesmo com o jogo fechado
const T_CRIAR := [0, 0, 360, 540, 840, 1200, 1680, 2100, 2580]
const T_POTRO := 1800
const T_AJUDA := 600
## feitos: nome, descrição, o que conta, quanto, prêmio
var FEITOS := [["Primeiro sangue", "Derrote 25 criaturas", "abates", 25, 100], ["Caçador", "Derrote 250 criaturas", "abates", 250, 1200], ["Flagelo das feras", "Derrote 1.500 criaturas", "abates", 1500, 12000],
	["Mãos calejadas", "Colha 200 recursos", "coletas", 200, 300], ["Braço de ferro", "Colha 2.000 recursos", "coletas", 2000, 4000], ["Pescador de domingo", "Pesque 30 peixes", "peixes", 30, 400], ["Rei do rio", "Pesque 300 peixes", "peixes", 300, 6000],
	["Aprendiz", "Crie 20 itens", "criados", 20, 300], ["Mestre artesão", "Crie 200 itens", "criados", 200, 5000], ["Dedo verde", "Colha 20 canteiros", "lavouras", 20, 800], ["Fazendeiro", "Colha 150 canteiros", "lavouras", 150, 8000],
	["Toca adentro", "Vença uma masmorra", "masmorras", 1, 500], ["Explorador das sombras", "Vença 15 masmorras", "masmorras", 15, 6000], ["Senhor do subsolo", "Vença 60 masmorras", "masmorras", 60, 30000],
	["Sangue na areia", "Vença 3 duelos na arena", "duelos", 3, 500], ["Campeão do Ipê", "Vença os 12 rivais da arena", "liga", 12, 25000], ["Caça-tesouros", "Abra 40 baús", "baus", 40, 2500], ["Toque de Midas", "Encante 15 vezes", "encantos", 15, 3000],
	["Mata-colossos", "Derrote 4 chefes", "chefes", 4, 8000], ["Pesadelo dos chefes", "Derrote 30 chefes", "chefes", 30, 60000], ["Fim do vento", "Derrote o Rei de Ferro", "rei", 1, 50000]]

## Trilha de missões. t: falar, ter, criar, equipar, matar, lider, ir, coletar, refinar, arma, vender, contrato, montaria, encantar, chefe.
## Número no fim do tipo = nível mínimo. "faz": item que a missão pede para criar (a guia leva até o que falta).
const M_CIDADE := 14   ## até aqui o jogador mora no Pouso
var MISSOES := [
	{"n": "Depois da tempestade", "d": "Fale com o tropeiro Damião, perto da fogueira.", "t": "falar", "a": "bancada", "q": 1, "xp": 0, "r": 0},
	{"n": "Galhos secos", "d": "Toda ferramenta começa na madeira. Junte galhos das árvores finas em volta do Pouso.", "t": "ter1", "a": "madeira", "q": 10, "xp": 0, "r": 5},
	{"n": "Cascalho", "d": "Agora a pedra. Toque num monte de cascalho e espere.", "t": "ter1", "a": "pedra", "q": 8, "xp": 0, "r": 5},
	{"n": "Ferramentas de verdade", "d": "Fale com Damião e crie as Ferramentas na bancada dele.", "t": "criar", "a": "kit", "q": 1, "xp": 0, "r": 5, "faz": "kit"},
	{"n": "Mão na massa", "d": "Abra a mochila e toque duas vezes nas Ferramentas para equipar.", "t": "equipar", "a": "kit", "q": 1, "xp": 0, "r": 5, "faz": "kit", "abre": "mochila"},
	{"n": "Primeira arma", "d": "A arma decide quais magias você tem. Crie a sua na bancada e equipe pela mochila.", "t": "equipar", "a": "arma", "q": 1, "xp": 0, "r": 10, "faz": "arma", "abre": "mochila"},
	{"n": "Caça miúda", "d": "Derrube 3 criaturas perto do Pouso. Use as habilidades Q, W e E.", "t": "matar", "a": "", "q": 3, "xp": 60, "r": 15},
	{"n": "Couro", "d": "Toque nas criaturas caídas para esfolar. Junte couro cru.", "t": "ter1", "a": "couro", "q": 4, "xp": 20, "r": 10},
	{"n": "Capim que vira pano", "d": "Colha palha nas touceiras de capim.", "t": "ter1", "a": "fibra", "q": 6, "xp": 20, "r": 10},
	{"n": "Roupa de viagem", "d": "Crie uma peça para o peito na bancada e equipe. Ela dá uma habilidade a mais, na tecla R.", "t": "equipar", "a": "peito", "q": 1, "xp": 20, "r": 10, "faz": "peito", "abre": "mochila"},
	{"n": "Pé na estrada", "d": "Falta o calçado. Ele dá a habilidade da tecla F.", "t": "equipar", "a": "pes", "q": 1, "xp": 20, "r": 10, "faz": "pes", "abre": "mochila"},
	{"n": "Barriga cheia", "d": "Colha mais palha com fruta e prepare comida na bancada. Comer recupera vida aos poucos.", "t": "criar", "a": "comida", "q": 1, "xp": 20, "r": 10, "pocoes": 3, "faz": "comida"},
	{"n": "O Queixada Velho", "d": "Foi ele que espantou a tropa. Damião te deu 3 poções. Coma, use a poção no aperto e enfrente o líder do bando.", "t": "lider", "a": "queixada", "q": 1, "xp": 120, "r": 60},
	{"n": "Rumo a Porto Ipê", "d": "O caminho está livre. Siga a estrada até o portão da cidade.", "t": "ir", "a": "cidade", "q": 1, "xp": 40, "r": 40},
	{"n": "A Prefeita Helena", "d": "Apresente-se na Prefeitura.", "t": "falar", "a": "prefeitura", "q": 1, "xp": 40, "r": 120},
	{"n": "Madeira de lei", "d": "Fora dos muros, um pouco mais longe, cresce madeira de nível II. Suas ferramentas já dão conta.", "t": "coletar2", "a": "madeira", "q": 12, "xp": 80, "r": 80},
	{"n": "Primeiro refino", "d": "Seu Tomé, na Serraria, transforma madeira em tábua. Faça 5.", "t": "refinar2", "a": "tabua", "q": 5, "xp": 80, "r": 90},
	{"n": "O brilho do cobre", "d": "Procure veios de minério de cobre.", "t": "coletar2", "a": "minerio", "q": 12, "xp": 80, "r": 90},
	{"n": "Fogo alto", "d": "Leve o minério para Mestra Iara, na Fornalha, e faça 5 barras.", "t": "refinar2", "a": "barra", "q": 5, "xp": 80, "r": 100},
	{"n": "Bem armado", "d": "Crie uma arma de nível II na oficina dela, ou compre uma no Mercado, e equipe.", "t": "arma", "a": "", "q": 2, "xp": 150, "r": 250, "faz": "arma", "abre": "mochila"},
	{"n": "Comprar e vender", "d": "Venda qualquer coisa para o Mascate Abel, no Mercado. O preço muda conforme se vende e se compra.", "t": "vender", "a": "", "q": 1, "xp": 80, "r": 80, "onde": "mercado"},
	{"n": "Guardado é garantido", "d": "Conheça o Banco. O que fica lá nunca se perde.", "t": "falar", "a": "banco", "q": 1, "xp": 60, "r": 60},
	{"n": "Trabalho não falta", "d": "Cumpra um contrato e receba na Prefeitura.", "t": "contrato", "a": "", "q": 1, "xp": 200, "r": 200, "onde": "prefeitura"},
	{"n": "Quatro patas", "d": "Junte dinheiro e compre ou crie uma montaria com o Vaqueiro Chico.", "t": "montaria", "a": "", "q": 1, "xp": 200, "r": 400, "onde": "estabulo"},
	{"n": "Linha na água", "d": "Pesque 5 peixes na beira do rio. Quando a boia afundar, toque de novo para fisgar.", "t": "coletar1", "a": "peixe", "q": 5, "xp": 120, "r": 250},
	{"n": "Um pedaço de chão", "d": "Compre o sítio com a Corretora Lurdes, fora do portão norte.", "t": "sitio", "a": "", "q": 1, "xp": 120, "r": 300, "onde": "sitio"},
	{"n": "Primeira lavoura", "d": "Plante milho num canteiro. Ele cresce até com o jogo fechado.", "t": "plantar", "a": "", "q": 1, "xp": 120, "r": 200},
	{"n": "Caça de verdade", "d": "Derrote 10 criaturas de nível II ou mais.", "t": "matar2", "a": "", "q": 10, "xp": 160, "r": 260},
	{"n": "Terra arriscada", "d": "Além da primeira faixa a vida é mais dura. Derrote 12 criaturas de nível III.", "t": "matar3", "a": "", "q": 12, "xp": 300, "r": 600},
	{"n": "Debaixo da terra", "d": "Entre numa masmorra e derrube o guardião que vive no fundo.", "t": "masmorra", "a": "", "q": 1, "xp": 400, "r": 900},
	{"n": "Sangue na areia", "d": "Vença um rival na Arena do Ipê. Quem perde não deixa nada para trás.", "t": "arena", "a": "", "q": 1, "xp": 250, "r": 500, "onde": "arena"},
	{"n": "Um toque de magia", "d": "Encante um equipamento na Torre de Encanto. Líderes de bando soltam essências.", "t": "encantar", "a": "", "q": 1, "xp": 300, "r": 700, "onde": "casa_torre"},
	{"n": "Aço nas mãos", "d": "Equipe uma arma de nível IV.", "t": "arma", "a": "", "q": 4, "xp": 500, "r": 1200, "faz": "arma", "abre": "mochila"},
	{"n": "Terra mortal", "d": "Quem cai nas terras mortais deixa a mochila no chão. Derrote 10 criaturas de nível V.", "t": "matar5", "a": "", "q": 10, "xp": 900, "r": 2500},
	{"n": "Arma de outro tempo", "d": "Junte relíquias nas masmorras e forje uma arma de relíquia, a terceira forma de cada linha.", "t": "reliquia", "a": "", "q": 1, "xp": 1000, "r": 3000},
	{"n": "O Sapo-Rei", "d": "No fundo do brejo, ao sul, vive o Sapo-Rei. Acabe com ele.", "t": "chefe", "a": "sapo", "q": 1, "xp": 1500, "r": 5000},
	{"n": "A Rainha-Raiz", "d": "Ao norte, a mata obedece à Rainha-Raiz. Silencie-a.", "t": "chefe", "a": "rainha_raiz", "q": 1, "xp": 2000, "r": 7000},
	{"n": "Colosso de Brasa", "d": "A leste, a terra queima debaixo dele. Derrube-o.", "t": "chefe", "a": "golem_brasa", "q": 1, "xp": 2500, "r": 9000},
	{"n": "Colosso da Serra", "d": "O último dorme no gelo, a oeste.", "t": "chefe", "a": "golem_gelo", "q": 1, "xp": 3000, "r": 12000},
	{"n": "Quem sopra o ferro", "d": "Os quatro caíram, e o vento não parou. Fale com a Prefeita Helena.", "t": "falar", "a": "prefeitura", "fala": "rei", "q": 1, "xp": 0, "r": 0},
	{"n": "O Trono de Ferro", "d": "Desça ao Trono de Ferro, no canto sudoeste do mapa, e acabe com o Rei.", "t": "chefe", "a": "rei_ferro", "q": 1, "xp": 5000, "r": 100000}]
## missão da versão 0.2 -> missão de agora
const M_V2 := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 27, 28, 31, 32, 33, 35, 36, 37, 38, 39]
## missão da versão 0.1 -> missão de agora
const M_ANTIGA := [13, 13, 13, 13, 16, 19, 15, 24, 19, 23, 25, 26, 27, 28, 29, 30, 31, 33]

var FALAS := {
	"abertura": ["", ["Você viajava com uma tropa rumo a Porto Ipê. Na subida da serra, a tempestade virou as carroças e um bando de queixadas espantou os animais.", "Quando você acorda, o céu está limpo. Não sobrou nada: nem arma, nem bota, nem um tostão.", "Há uma fogueira acesa ali perto."]],
	"bancada": ["Tropeiro Damião", ["Olha só, acordou! Achei que a serra tinha levado mais um.", "A estrada para Porto Ipê está logo ali, mas o Queixada Velho e o bando dele tomaram conta. De mãos vazias você não passa.", "Junte galho e cascalho que eu te empresto a bancada. A seta dourada mostra o caminho."]],
	"prefeitura": ["Prefeita Helena", ["Então foi você que abriu a estrada do leste? A cidade agradece.", "Aqui cada um vale pelo que faz. Quem corta madeira fica melhor na madeira, quem luta de espada fica melhor na espada.", "Tome uns réis para começar. Quando quiser serviço, tenho sempre três contratos."]],
	"banco": ["Banqueira Inês", ["Nas terras mortais, quem cai deixa a mochila no chão. O que está comigo, não.", "Guarde aqui o que não for usar na viagem."]],
	"rei": ["Prefeita Helena", ["Quatro colossos, e você ainda está de pé. Mas ouça lá fora: o vento continua com gosto de ferro.", "Minha avó contava de um rei que trocou o coração por uma forja. Chamavam o sopro dele de Ferrovento. Os colossos eram só os pregos da porta.", "Agora a porta abriu. O Trono de Ferro fica no canto sudoeste, entre a serra e o brejo. Vá com a melhor arma que tiver, e volte."]],
	"fim": ["Prefeita Helena", ["O vento parou. Pela primeira vez na minha vida, a serra está quieta.", "Você chegou aqui sem bota nem tostão, e hoje não há nome maior em Porto Ipê.", "A estrada é sua. As masmorras voltam a se encher, a arena tem sempre um desafiante e o seu sítio espera. Fique o quanto quiser, lenda."]]}

var TALENTOS := {
	"Combate": {"espada": "Espadas", "machado": "Machados", "martelo": "Martelos", "adagas": "Adagas", "arco": "Arcos", "fogo": "Fogo", "gelo": "Gelo", "raio": "Raio", "vida": "Vida", "placa": "Placa", "couro_a": "Couro", "pano": "Pano"},
	"Coleta": {"c_madeira": "Lenhador", "c_pedra": "Pedreiro", "c_minerio": "Minerador", "c_fibra": "Colhedor", "c_couro": "Coureiro", "c_peixe": "Pescador", "c_sitio": "Lavrador"},
	"Ofício": {"o_refino": "Refino", "o_forja": "Forja", "o_serraria": "Carpintaria", "o_curtume": "Couraria", "o_tear": "Costura", "o_cantaria": "Ferramentas", "o_casa_c": "Cozinha"}}
const PEDE := [0, 0, 0, 4, 10, 18, 28, 33, 38]  ## talento mínimo por nível de item

func _init() -> void:
	MISSOES = MISSOES + Saga.MISSOES; FALAS.merge(Saga.FALAS); RIVAIS = RIVAIS + Saga.RIVAIS; FEITOS = FEITOS + Saga.FEITOS   ## junta as tabelas da 2.0
	HAB.merge(Itens.habilidades()); HAB.merge(Itens.HAB_BICHO); BICHOS.merge(Itens.BICHOS); HAB_CHEFE.merge(Itens.HAB_CHEFE)
	for id in HAB.keys(): HAB[id] = HAB[id].merged({"k": id})   # o desenho procura pelo nome
	for id in HAB.keys():   # cada elemento tem som próprio
		var h: Dictionary = HAB[id]; if h.get("el", "aco") in ["vento", "luz", "arcano", "veneno", "sangue"] and h.get("som", "") in ["sombra", "escudo", "salto", "golpe_0", "golpe_1", "golpe_2", "vida", "coaxo", "raio"]: HAB[id] = h.merged({"som": h.el}, true)
	for l in Itens.NOMES:
		var velha: bool = ARMAS.has(l); var de := 3 if velha else 0; var ms: String = Itens.MAOS.get(l, "")
		if not velha: ARMAS[l] = Itens.LINHAS[l].merged({"n": [], "e": [], "maos": [], "q": [l + "_q1", l + "_q2"], "w": [l + "_w1", l + "_w2"]})
		for k in range(de, 8): ARMAS[l].n.append(Itens.NOMES[l][k - de]); ARMAS[l].e.append("%s_%s" % [l, Itens.FORMAS[k]]); ARMAS[l].maos.append(int(ms[k - de]) if ms != "" else 2)
	for p in PARTES: for m in TIPOS_ARM: for k in range(1, 6): var id: String = "%s_%s_%s" % [p, m, Itens.FORMAS[k]]; HAB_ARM[id] = id
	TALENTOS.Combate = Itens.ordena(TALENTOS.Combate)

func xp_para(n: int) -> int: return int(60.0 * pow(1.16, mini(n, 28)) * (1.0 + n * 0.25))   ## depois do 28 a subida fica reta

func taxa(t: int) -> int: return 0 if t == 1 else 6 * t * t

func linha(id: String) -> String: return id.substr(0, id.length() - 2)

func var_de(id: String) -> int: return maxi(0, Itens.FORMAS.find(id.right(1)))   ## forma da arma, de a até h
func nivel_min(id: String) -> int:
	match tipo(id):
		"arma": return Itens.MIN_FORMA[var_de(id)]
		"cabeca", "peito", "pes": return Itens.MIN_CONJ[Itens.conj(id)]
		"capa": return 1 if id == "capa" else 2
		"mao2": return 2 if id.begins_with("mao_") else 1
		"consumo": return 1 if id in ["comida", "pocao_vida", "pocao_energia"] else 2
		"montaria": return MONTARIAS[id][1]
	return 1

var _tipos := {}
func tipo(id: String) -> String:
	if not _tipos.has(id): _tipos[id] = _tipo(id)
	return _tipos[id]
func _tipo(id: String) -> String:
	if MAT.has(id): return "material"
	if MONTARIAS.has(id): return "montaria"
	if id == "comida" or Itens.COMIDAS.has(id) or Itens.POCOES.has(id): return "consumo"
	if Itens.CAPAS.has(id): return "capa"
	if id in ["bolsa", "kit"]: return id
	if Itens.MAO2.has(id): return "mao2"
	for p in PARTES: if id.begins_with(p): return p
	return "arma"

func nome(i: Dictionary) -> String:
	var t: int = i.get("t", 1)
	var n := ""
	match tipo(i.id):
		"material": n = MAT[i.id][1][t]; return n
		"montaria": return MONTARIAS[i.id][0]
		"arma": n = ARMAS[linha(i.id)].n[var_de(i.id)]
		"mao2": n = Itens.MAO2[i.id][0]
		"capa": n = Itens.CAPAS[i.id][0]
		"bolsa": n = "Bolsa"
		"kit": n = "Ferramentas"
		"consumo": n = ("Fruta fatiada" if t < 3 else "Cozido") if i.id == "comida" else (Itens.COMIDAS[i.id][0] if Itens.COMIDAS.has(i.id) else Itens.POCOES[i.id][0])
		_:
			var p: PackedStringArray = i.id.split("_")
			n = PARTES[p[0]][["placa", "couro", "pano"].find(p[1])]; if Itens.conj(i.id) > 0: n += " " + Itens.CONJ[p[1]][Itens.conj(i.id)]
	return "%s %s%s" % [n, NIVEIS[t], "" if i.get("e", 0) == 0 else " ·%d" % i.e]

func icone(i: Dictionary) -> Texture2D:
	var id: String = i.id
	var t: int = i.get("t", 1)
	if MAT.has(id) or id in ["comida", "bolsa", "kit"]: id = "%s_%d" % [id, t]
	elif tipo(id) in ["arma", "mao2"]: id = "arma_" + id
	return Estilo.tex("res://icones/%s.png" % id)

func empilha(id: String) -> bool: return tipo(id) in ["material", "consumo"] and id != "carga"

## força do item: nível, encantamento e qualidade
func forca(i: Dictionary) -> float: return 100.0 * i.get("t", 1) + 34.0 * i.get("e", 0) + [0, 14, 30, 50, 75][i.get("q", 0)]
func ataque(f: float) -> float: return 13.0 * pow(1.42, (f - 100.0) / 100.0)
func corpo(f: float) -> float: return 30.0 * pow(1.36, (f - 100.0) / 100.0)

## o que é preciso para criar. Devolve {id: quantidade} no nível pedido
func receita(id: String, t: int) -> Dictionary:
	var r := {}
	if t == 1:  # nível I é feito com material bruto, direto na bancada
		match tipo(id):
			"arma": r = {"madeira": 6, "pedra": 4}
			"mao2": r = {"madeira": 5, "pedra": 3}
			"kit": r = {"madeira": 4, "pedra": 4}
			"peito": r = {"fibra": 4, "couro": 3}
			"cabeca", "pes": r = {"fibra": 2, "couro": 1}
			"capa": r = {"fibra": 5, "couro": 2}
			"bolsa": r = {"fibra": 5, "couro": 4}
			"consumo": r = {"comida": {"fibra": 5}, "pocao_vida": {"fibra": 5, "essencia": 1}, "pocao_energia": {"fibra": 6, "pedra": 4}}.get(id, {})
		if tipo(id) == "arma" and id.ends_with("b"): r["essencia"] = 6
		if id == "escudo_b": r["essencia"] = 4
		if not r.is_empty(): return r
	match tipo(id):
		"arma":
			var k := var_de(id); r = ARMAS[linha(id)].mat.duplicate()
			if k > 0: r["essencia"] = [0, 4, 6, 4, 5, 6, 9, 12][k] + 2 * t
			if k in [2, 4, 5, 7]: r["reliquia"] = 5 if k == 7 else 3
		"mao2":
			r = {"barra": 6, "tabua": 6} if id.begins_with("escudo") else {"tabua": 4, "bloco": 4, "tecido": 4}
			if id != "escudo_a": r["essencia"] = 3 + t
		"capa": r = {"tecido": 8, "curtido": 4}; if id != "capa": r["essencia"] = 4 + 2 * t
		"bolsa": r = {"curtido": 8, "tecido": 8}
		"kit": r = {"tabua": 6, "barra": 6, "bloco": 4}
		"consumo": r = {"fibra": 4, "couro": 1} if id == "comida" else (Itens.COMIDAS[id][5] if Itens.COMIDAS.has(id) else Itens.POCOES[id][2]).duplicate()
		"montaria": r = {"curtido": 12 + 4 * t, "tecido": 6 + 2 * t}; if t > 5: r["essencia"] = 10 * (t - 5)
		"cabeca", "pes", "peito":
			var p := 2 if tipo(id) == "peito" else 1; var k := Itens.conj(id); r = {TIPOS_ARM[id.get_slice("_", 1)][1]: 8 * p}
			if k > 0: r["essencia"] = (1 + t + (2 if k == 5 else 0)) * p
			if k in [3, 4]: r["reliquia"] = p
	return r

func oficina_de(id: String) -> String:
	match tipo(id):
		"arma": return ARMAS[linha(id)].of
		"mao2": return "forja" if id.begins_with("escudo") else {"mao_broquel": "forja", "mao_espelho": "forja", "mao_orbe": "forja", "mao_grimorio": "tear", "mao_amuleto": "tear", "mao_chifre": "curtume"}.get(id, "serraria")
		"capa": return "tear"
		"bolsa": return "curtume"
		"kit": return "cantaria"
		"consumo": return "casa_c"
		"montaria": return "estabulo"
		"material": return ""
	return TIPOS_ARM[id.get_slice("_", 1)][2]

func criaveis(of: String) -> Array:
	var r := []
	if of == "bancada":
		r = ["kit"]; for l in ARMAS: r.append(l + "_a")
		for m in ["couro", "pano", "placa"]: for p in ["peito", "pes", "cabeca"]: r.append(p + "_" + m)
		return r + ["escudo_a", "capa", "bolsa", "comida", "pocao_energia"]
	for l in ARMAS: if ARMAS[l].of == of: for v in 8: r.append("%s_%s" % [l, Itens.FORMAS[v]])
	for m in TIPOS_ARM: if TIPOS_ARM[m][2] == of: for p in PARTES: r += conjunto(p, m)
	for i in Itens.MAO2.keys() + ["capa", "capa_" + Jogo.cidade_aqui(), "bolsa", "kit", "comida"] + Itens.COMIDAS.keys() + Itens.POCOES.keys() + MONTARIAS.keys(): if oficina_de(i) == of: r.append(i)
	return r
func conjunto(p: String, m: String) -> Array: return range(6).map(func(k): return "%s_%s" % [p, m] + ("_" + Itens.FORMAS[k] if k > 0 else ""))
func grupo_de(id: String) -> String:   ## agrupa a lista da oficina e do mercado: linha de arma, tipo de roupa ou o resto
	match tipo(id):
		"arma": return linha(id)
		"cabeca", "peito", "pes": return id.get_slice("_", 1)
	return "outros"
func bonus(id: String, t: int) -> Array:   ## escudos, capas e afins: [vida x, defesa, dano, energia, velocidade, recarga, cura]
	if tipo(id) == "mao2": var m: Array = Itens.MAO2[id]; return [m[2], m[1], m[3], m[4], m[5], m[6], m[7]]
	var c: Array = Itens.CAPAS[id][3].duplicate(); c[3] = 6 * t + (c[3] - 6) * 3; return c
func bonus_txt(id: String, t: int, f: float) -> Array:
	var b := bonus(id, t); var L := ["Vida +%d" % (corpo(f) * b[0])]; var N := ["", "Defesa +%d%%", "Dano +%d%%", "Energia +%d", "Velocidade +%d%%", "Recarga -%d%%", "Curas +%d%%"]
	for k in range(1, 7): if b[k] > 0: L.append(N[k] % roundi(b[k] * (1 if k == 3 else 100)))
	return L

## preço de referência em réis
func valor(i: Dictionary) -> float:
	var t: int = i.get("t", 1)
	var b := pow(2.15, t - 1)
	match tipo(i.id):
		"material":
			if i.id == "carga": return 400.0
			if i.id == "essencia": return 30.0 * b
			if i.id == "reliquia": return 170.0 * b
			if i.id in ["peixe", "colheita", "criacao"]: return {"peixe": 5.0, "colheita": 5.0, "criacao": 10.0}[i.id] * b
			return (3.0 if REFINO.has(i.id) else 8.5) * b
		"montaria": return MONTARIAS[i.id][4]
		"consumo": return (9.0 if i.id == "comida" else (Itens.CO[i.id] if Itens.CO.has(i.id) else Itens.POCOES[i.id][3])) * pow(1.8, t - 1)
	var s := 0.0
	var r := receita(i.id, t)
	for k in r: s += valor({"id": k, "t": t}) * r[k]
	return s * 1.15 * [1.0, 1.12, 1.3, 1.6, 2.2][i.get("q", 0)] * [1.0, 1.7, 2.8, 4.6, 8.0][i.get("e", 0)]

func talento_de(id: String) -> String:
	match tipo(id):
		"arma": return linha(id)
		"cabeca", "peito", "pes": return {"placa": "placa", "couro": "couro_a", "pano": "pano"}[id.get_slice("_", 1)]
		"mao2": return "placa"
	return ""

func dinheiro(v: float) -> String:
	var s := str(int(v))
	var o := ""
	while s.length() > 3: o = "." + s.right(3) + o; s = s.left(s.length() - 3)
	return s + o
