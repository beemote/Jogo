class_name Itens
## Itens da 2.0: tabelas compactas que Dados abre ao começar (armas novas, formas, armaduras, capas, comidas, montarias e as habilidades de cada um).

const FORMAS := "abcdefgh"
const MIN_FORMA := [1, 1, 2, 2, 3, 4, 5, 6]      ## nível em que cada forma começa a existir
## linha: [nomes das formas novas (d..h, ou a..h se a linha é nova), mãos por forma, ...dados da linha nova]
const NOMES := {
	"espada": ["Montante de Guerra", "Espada Costela", "Cimitarra em Brasa", "Lâmina do Rei Menino", "Espada de Cristal"], "machado": ["Machado de Cerco", "Machado Mandíbula", "Machado Tição", "Machado Coroado", "Machado Geminado"],
	"martelo": ["Bate-estaca", "Crânio de Colosso", "Martelo Caldeira", "Martelo do Juiz", "Martelo Estelar"], "adagas": ["Adagas de Assalto", "Dentes de Jacaré", "Línguas de Fogo", "Adagas da Corte", "Lascas de Luar"],
	"arco": ["Arco Longo de Guerra", "Arco de Costela", "Arco Candeia", "Arco da Princesa", "Arco Aurora"], "fogo": ["Cajado do Artilheiro", "Cajado do Boi Queimado", "Cajado Vulcão", "Cajado do Sol Coroado", "Cajado Rubi"],
	"gelo": ["Cajado da Muralha Branca", "Cajado do Alce Morto", "Cajado da Chama Fria", "Cajado da Rainha Branca", "Cajado Geleira"], "raio": ["Cajado da Bobina", "Cajado do Touro Elétrico", "Cajado da Faísca Negra", "Cajado do Trovão-rei", "Cajado Prisma"],
	"vida": ["Cajado do Curandeiro", "Cajado do Cervo Antigo", "Cajado do Vaga-lume", "Cajado da Santa", "Cajado Esmeralda"],
	"lanca": ["Lança", "Partasana", "Tridente das Águas", "Forcado de Guerra", "Lança Espinha", "Alabarda em Brasa", "Lança do Alferes", "Lança Boreal"], "besta": ["Besta", "Besta do Caçador", "Besta Repetidora", "Besta de Cerco", "Besta de Chifre", "Besta Fogueteira", "Besta do Duque", "Besta Prisma"],
	"maca": ["Maça", "Cetro de Ferro", "Maça do Silêncio", "Estrela da Manhã", "Maça de Vértebra", "Maça Candente", "Cetro do Bispo", "Maça Geodo"], "bastao": ["Bastão", "Bastão Ferrado", "Bastão das Duas Luas", "Bastão Pontiagudo", "Bastão de Fêmur", "Bastão Tocha", "Bastão do Mestre", "Bastão de Vidro"],
	"luvas": ["Manoplas", "Manoplas do Lutador", "Garras da Meia-noite", "Punhos de Ferro", "Garra de Tatu", "Punhos em Brasa", "Luvas do Campeão", "Punhos de Quartzo"], "foice": ["Foice", "Foice da Colheita", "Ceifa-almas", "Foice de Batalha", "Foice Mandíbula", "Foice Rubra", "Foice da Rainha", "Foice Crescente"],
	"boleadeira": ["Boleadeira", "Boleadeira do Gaúcho", "Boleadeira do Minuano", "Boleadeira de Ferro", "Boleadeira de Osso", "Boleadeira de Fogo", "Boleadeira do Patrão", "Boleadeira Estelar"],
	"luz": ["Cajado de Luz", "Cajado do Sol Nascente", "Cajado do Primeiro Dia", "Cajado do Inquisidor", "Cajado do Carneiro Santo", "Cajado Candelabro", "Cajado das Asas", "Cajado Topázio"], "arcano": ["Cajado Arcano", "Cajado do Enigma", "Cajado da Fenda", "Cajado do Eco", "Cajado do Bode", "Cajado da Chama Rosa", "Cajado do Astrólogo", "Cajado Ametista"],
	"sombra": ["Cajado Sombrio", "Cajado da Praga", "Cajado do Abismo", "Cajado do Carrasco", "Cajado do Corvo", "Cajado da Febre", "Cajado da Viúva", "Cajado Obsidiana"], "fera": ["Cajado da Fera", "Cajado da Alcateia", "Cajado da Onça-pajé", "Cajado do Javali", "Cajado do Gavião", "Cajado do Boitatá", "Cajado da Suçuarana", "Cajado Âmbar"]}
const MAOS := {"espada": "21111", "machado": "21212", "lanca": "12222222", "maca": "11121111", "boleadeira": "11121111"}   ## o resto usa duas mãos
const LINHAS := {
	"lanca": {"alc": 3.0, "anim": ["estocada", "golpe2"], "vel": 1.05, "of": "forja", "mat": {"barra": 12, "tabua": 6}}, "besta": {"alc": 10.0, "anim": ["disparar"], "vel": 1.18, "tiro": "flecha", "of": "serraria", "mat": {"tabua": 12, "barra": 8}},
	"maca": {"alc": 2.2, "anim": ["golpe2", "golpe1"], "vel": 1.08, "of": "forja", "mat": {"barra": 14, "curtido": 4}}, "bastao": {"alc": 2.6, "anim": ["golpe1", "golpe2"], "vel": 0.9, "of": "serraria", "mat": {"tabua": 14, "curtido": 4}},
	"luvas": {"alc": 1.8, "anim": ["golpe1", "estocada"], "vel": 0.64, "of": "curtume", "mat": {"curtido": 12, "barra": 6}}, "foice": {"alc": 2.9, "anim": ["golpe1", "golpe2"], "vel": 1.12, "of": "forja", "mat": {"barra": 12, "tabua": 8}},
	"boleadeira": {"alc": 7.5, "anim": ["golpe1"], "vel": 1.05, "tiro": "terra", "of": "curtume", "mat": {"curtido": 10, "bloco": 8}}, "luz": {"alc": 9.5, "anim": ["conjurar"], "vel": 1.08, "tiro": "luz", "of": "serraria", "mat": {"tabua": 12, "tecido": 6}},
	"arcano": {"alc": 9.5, "anim": ["conjurar"], "vel": 1.05, "tiro": "arcano", "of": "serraria", "mat": {"tabua": 12, "bloco": 6}}, "sombra": {"alc": 9.5, "anim": ["conjurar"], "vel": 1.1, "tiro": "sombra", "of": "serraria", "mat": {"tabua": 12, "curtido": 6}},
	"fera": {"alc": 9.0, "anim": ["conjurar"], "vel": 1.0, "tiro": "vento", "of": "serraria", "mat": {"tabua": 12, "curtido": 6}}}
const TALENTOS := {"lanca": "Lanças", "besta": "Bestas", "maca": "Maças", "bastao": "Bastões", "luvas": "Manoplas", "foice": "Foices", "boleadeira": "Boleadeiras", "luz": "Luz", "arcano": "Arcano", "sombra": "Sombra", "fera": "Fera"}

## modelos de habilidade: a tabela lá embaixo só diz o que muda
const M := {
	"queda": {"t": "area", "dano": 4.4, "alc": 10.0, "r": 3.6, "c": 0.5, "cd": 18.0, "en": 30, "anim": "invocar", "grande": true}, "meteoro": {"t": "area", "dano": 5.0, "alc": 11.0, "r": 4.2, "c": 0.5, "atraso": 0.7, "cd": 20.0, "en": 34, "anim": "invocar", "fx": "meteoro", "grande": true},
	"salto": {"t": "investida", "dano": 3.8, "alc": 9.0, "r": 3.6, "c": 0.08, "cd": 16.0, "en": 29, "salto": true, "anim": "saltar"}, "atravessa": {"t": "investida", "dano": 3.5, "alc": 9.5, "r": 2.6, "c": 0.06, "cd": 15.0, "en": 28, "caminho": true, "anim": "girar"},
	"roda": {"t": "volta", "dano": 3.9, "r": 4.8, "c": 0.3, "cd": 16.0, "en": 29, "anim": "girar"}, "suga": {"t": "volta", "dano": 3.6, "r": 5.8, "puxa": 4.6, "c": 0.35, "cd": 17.0, "en": 30, "anim": "invocar"}, "empurra": {"t": "volta", "dano": 3.6, "r": 5.0, "empurra": 5.0, "c": 0.3, "cd": 16.0, "en": 29, "anim": "invocar"},
	"tufao": {"t": "tufao", "dano": 1.0, "r": 3.2, "dur": 3.2, "cd": 17.0, "en": 29, "anim": "girar"}, "chao": {"t": "zona", "dano": 0.82, "alc": 11.0, "r": 4.6, "dur": 4.0, "passo": 0.5, "c": 0.45, "cd": 19.0, "en": 32, "anim": "invocar"}, "tremor": {"t": "zona", "dano": 0.88, "alc": 0.0, "r": 6.0, "dur": 3.2, "passo": 0.5, "c": 0.4, "cd": 19.0, "en": 31, "anim": "golpe2", "fx": "tremor"},
	"linha": {"t": "tiro", "dano": 4.2, "alc": 14.0, "vel": 32.0, "tam": 1.4, "fura": true, "c": 0.42, "cd": 17.0, "en": 31, "anim": "conjurar", "grande": true}, "leque": {"t": "tiro", "dano": 1.5, "alc": 12.0, "vel": 20.0, "qtd": 7, "abre": 60.0, "fura": true, "c": 0.35, "cd": 16.0, "en": 30, "anim": "conjurar"},
	"enxame": {"t": "tiro", "dano": 1.1, "alc": 14.0, "vel": 12.0, "qtd": 6, "abre": 130.0, "guia": true, "c": 0.4, "cd": 17.0, "en": 30, "anim": "invocar", "fx": "orbe"}, "estrela": {"t": "tiro", "dano": 1.7, "alc": 9.0, "vel": 16.0, "qtd": 12, "abre": 360.0, "fura": true, "c": 0.35, "cd": 16.0, "en": 30, "anim": "girar"},
	"elos": {"t": "corrente", "dano": 2.8, "alc": 11.0, "r": 7.0, "saltos": 8, "c": 0.3, "cd": 16.0, "en": 31, "anim": "conjurar"}, "golpao": {"t": "golpe", "dano": 3.9, "alc": 4.2, "ang": 50.0, "c": 0.35, "cd": 15.0, "en": 28, "final": 0.8, "anim": "golpe2"}, "sopro": {"t": "golpe", "dano": 3.7, "alc": 8.0, "ang": 38.0, "c": 0.35, "cd": 16.0, "en": 30, "anim": "conjurar", "fx": "cone"},
	"flor": {"t": "volta", "dano": 2.5, "cura": 4.5, "r": 5.6, "c": 0.4, "cd": 19.0, "en": 32, "anim": "invocar"}, "forca": {"t": "buff", "cd": 20.0, "en": 26, "anim": "invocar"},
	"q_corte": {"t": "golpe", "dano": 1.5, "alc": 3.2, "ang": 62.0, "c": 0.12, "cd": 2.6, "en": 9, "anim": "golpe1"}, "q_ponta": {"t": "golpe", "dano": 1.85, "alc": 5.2, "ang": 16.0, "c": 0.16, "cd": 3.0, "en": 10, "anim": "estocada"}, "q_soco": {"t": "golpe", "dano": 1.45, "alc": 2.6, "ang": 52.0, "c": 0.05, "cd": 1.9, "en": 7, "anim": "golpe1"},
	"q_tiro": {"t": "tiro", "dano": 1.7, "alc": 12.0, "vel": 24.0, "c": 0.22, "cd": 2.6, "en": 9, "anim": "conjurar"}, "q_bola": {"t": "tiro", "dano": 1.6, "alc": 11.0, "vel": 17.0, "exp": 2.0, "c": 0.28, "cd": 2.8, "en": 10, "anim": "conjurar", "fx": "bola"}, "q_leque": {"t": "tiro", "dano": 0.95, "alc": 10.0, "vel": 22.0, "qtd": 3, "abre": 28.0, "c": 0.2, "cd": 3.2, "en": 11, "anim": "conjurar"},
	"q_area": {"t": "area", "dano": 1.65, "alc": 11.0, "r": 1.9, "c": 0.28, "cd": 2.8, "en": 10, "anim": "conjurar"}, "q_volta": {"t": "volta", "dano": 1.55, "r": 3.1, "c": 0.16, "cd": 3.3, "en": 11, "anim": "girar"}, "q_onda": {"t": "tiro", "dano": 1.6, "alc": 9.0, "vel": 14.0, "tam": 1.0, "fura": true, "c": 0.24, "cd": 3.6, "en": 12, "anim": "golpe1"},
	"w_salto": {"t": "investida", "dano": 1.9, "alc": 8.0, "r": 2.8, "c": 0.05, "cd": 11.0, "en": 16, "salto": true, "anim": "saltar"}, "w_avanca": {"t": "investida", "dano": 1.6, "alc": 8.0, "r": 2.0, "c": 0.0, "cd": 10.0, "en": 15, "caminho": true, "anim": "correr"}, "w_piscar": {"t": "piscar", "alc": 8.0, "cd": 11.0, "en": 14, "anim": "girar"},
	"w_puxa": {"t": "volta", "dano": 0.9, "r": 6.2, "puxa": 5.0, "c": 0.2, "cd": 13.0, "en": 16, "anim": "invocar"}, "w_empurra": {"t": "volta", "dano": 1.5, "r": 3.8, "empurra": 4.5, "c": 0.12, "cd": 10.0, "en": 16, "anim": "invocar"}, "w_chao": {"t": "zona", "dano": 0.5, "alc": 10.0, "r": 3.2, "dur": 5.0, "passo": 0.5, "c": 0.25, "cd": 12.0, "en": 18, "anim": "invocar"},
	"w_prende": {"t": "area", "dano": 1.0, "alc": 10.0, "r": 2.6, "c": 0.28, "cd": 12.0, "en": 16, "anim": "invocar"}, "w_buff": {"t": "buff", "cd": 15.0, "en": 15, "anim": "invocar"}, "w_leque": {"t": "tiro", "dano": 0.95, "alc": 9.0, "vel": 22.0, "qtd": 5, "abre": 52.0, "c": 0.12, "cd": 8.0, "en": 14, "anim": "golpe1"}, "w_recua": {"t": "investida", "alc": 6.5, "r": 0, "c": 0.0, "cd": 10.0, "en": 13, "re": true, "salto": true, "anim": "saltar"},
	"a_buff": {"t": "buff", "cd": 26.0, "en": 12}, "a_volta": {"t": "volta", "dano": 1.4, "r": 4.2, "cd": 24.0, "en": 12, "anim": "invocar"}, "a_cura": {"t": "cura", "cura": 3.2, "cd": 28.0, "en": 14}, "a_piscar": {"t": "piscar", "alc": 9.0, "cd": 22.0, "en": 12}, "a_avanca": {"t": "investida", "dano": 1.0, "alc": 9.0, "r": 2.4, "c": 0.0, "cd": 20.0, "en": 10, "anim": "correr"}, "a_salto": {"t": "investida", "dano": 1.0, "alc": 9.0, "r": 2.6, "c": 0.0, "cd": 21.0, "en": 11, "salto": true, "anim": "saltar"}}
const EST := {"S": ["sangra", 5.0, 0.3], "V": ["veneno", 5.0, 0.32], "Q": ["queima", 4.0, 0.34], "L": ["lento", 2.5, 0.4], "P": ["preso", 1.7, 0], "A": ["atordoado", 1.1, 0], "C": ["silencio", 2.5, 0]}
const SOM := {"aco": "golpe_0", "fogo": "fogo", "gelo": "gelo", "raio": "raio", "vida": "vida", "sangue": "golpe_1", "terra": "terra", "vento": "salto", "sombra": "sombra", "luz": "escudo", "veneno": "sombra", "arcano": "sombra"}
const BUFF := {"f": "furia", "v": "pressa", "e": "escudo", "s": "sede", "g": "regen", "d": "defesa", "n": "energia", "l": "ligeiro", "o": "oculto", "r": "reflete"}
## id | nome | símbolo | elemento | modelo | estado | o que muda (número=valor, b:letra/segundos/valor para reforços)
const TABELA := """
espada_d|Muralha de Aço|espada_luz|aco|golpao|A|alc=5
espada_e|Costelas do Morto|corte_duplo|sombra|sopro|V|
espada_f|Cortina de Brasa|corte|fogo|tufao|Q|
espada_g|Ordem do Rei|grito|luz|forca||b:f/8/0.45,b:e/8/4,b:v/8/0.2
espada_h|Mil Reflexos|giro|gelo|estrela||
machado_d|Derruba-portão|salto|terra|salto|A|r=4.2
machado_e|Mordida|sangue|sangue|golpao|S|suga=0.25
machado_f|Lenha no Fogo|machado_giro|fogo|roda|Q|
machado_g|Machado Voador|machado|luz|linha||vel=22
machado_h|Dança Gêmea|machado_giro|gelo|tufao|L|
martelo_d|Estaca no Chão|tremor|terra|linha|A|fx=pedras,vel=14
martelo_e|Urro do Colosso|grito|sangue|empurra|L|r=6
martelo_f|Caldeira Virada|explosao|fogo|chao|Q|fx=chamas
martelo_g|Sentença do Juiz|martelo|luz|queda|A|fx=espada
martelo_h|Queda de Estrela|meteoro|arcano|meteoro|A|
adagas_d|Assalto|adagas|aco|atravessa|S|cd=13
adagas_e|Bocarra|caveira|sangue|salto|S|suga=0.2
adagas_f|Labaredas Gêmeas|adagas|fogo|leque|Q|
adagas_g|Mesura Fatal|estocada|luz|golpao||final=1.4,c=0.2
adagas_h|Chuva de Lascas|adaga_voa|gelo|estrela|L|
arco_d|Flecha de Cerco|flecha_carga|terra|linha|A|fx=flecha,vel=34,anim=disparar
arco_e|Flechas do Além|flechas3|sombra|enxame|V|anim=disparar
arco_f|Flecha Incendiária|flecha|fogo|queda|Q|anim=disparar,r=4.2
arco_g|Salva Real|flechas3|luz|leque||fx=flecha,qtd=9,abre=80,anim=disparar,dano=1.35
arco_h|Aurora|chuva_f|gelo|chao|L|fx=flechas,anim=disparar
fogo_d|Bombarda|meteoro|fogo|meteoro|A|r=3.6,dano=5.4
fogo_e|Estouro da Boiada|investida|fogo|enxame|Q|
fogo_f|Boca do Vulcão|explosao|fogo|tremor|Q|fx=chamas
fogo_g|Coroa Solar|esfera|luz|roda|Q|r=5.6
fogo_h|Raio Rubi|sopro|fogo|linha|Q|vel=30,tam=1
gelo_d|Muralha Branca|escudo|gelo|forca||b:e/8/7,b:r/8/0.4
gelo_e|Manada Fantasma|espirito|gelo|leque|L|
gelo_f|Fogo Frio|sopro|gelo|sopro|P|
gelo_g|Reino Congelado|floco|gelo|suga|P|
gelo_h|Avanço da Geleira|lasca|gelo|linha|L|fx=pedras,vel=13,tam=1.8
raio_d|Descarga|raio|raio|roda|A|r=5.6
raio_e|Investida Elétrica|investida|raio|atravessa|A|
raio_f|Nuvem Negra|tempestade|sombra|chao|C|fx=raios
raio_g|Trovão-rei|raio|luz|queda|A|fx=raio,r=4.4
raio_h|Prisma|corrente|luz|leque||qtd=9,abre=90,dano=1.3
vida_d|Mãos de Cura|cura_area|vida|forca||b:g/9/1.0,b:d/9/0.22
vida_e|Galhada|raizes|vida|linha|P|
vida_f|Nuvem de Vaga-lumes|espirito|luz|enxame||suga=0.3
vida_g|Milagre|florescer|luz|flor||cura=7,dano=1.6
vida_h|Jardim Esmeralda|florescer|vida|chao|P|suga=0.25
lanca_q1|Estocada Longa|estocada|aco|q_ponta||
lanca_q2|Varredura|giro|aco|q_volta|L|
lanca_w1|Arremetida|investida|terra|w_avanca|L|
lanca_w2|Fincar Pé|escudo|aco|w_buff||b:d/6/0.3,b:f/6/0.15
lanca_a|Lança do Trovão|estocada|raio|linha|A|vel=26
lanca_b|Voo da Garça|salto|vento|salto||r=4
lanca_c|Maré Alta|puxar|gelo|suga|L|
lanca_d|Três Pontas|flechas3|aco|sopro|S|
lanca_e|Espinhaço|raizes|sangue|chao|S|
lanca_f|Arco Rubro|corte|fogo|roda|Q|
lanca_g|Estandarte|grito|luz|forca||b:f/9/0.35,b:l/9/0.3,b:g/9/0.4
lanca_h|Vento Boreal|floco|gelo|atravessa|P|
besta_q1|Virote|flecha|aco|q_tiro||fx=flecha,vel=32,anim=disparar
besta_q2|Virote Explosivo|explosao|fogo|q_bola||anim=disparar
besta_w1|Recuo|bota|vento|w_recua||
besta_w2|Rede|armadilha|terra|w_prende|P|anim=disparar
besta_a|Tiro de Perfuração|flecha_carga|aco|linha||fx=flecha,vel=36,anim=disparar
besta_b|Marca do Caçador|olho|sangue|forca||b:f/8/0.4,b:v/8/0.3
besta_c|Rajada|flechas3|aco|leque||fx=flecha,qtd=10,abre=24,dano=1.0,anim=disparar
besta_d|Virote de Cerco|meteoro|terra|queda|A|anim=disparar
besta_e|Virote Farpado|sangue|sangue|linha|S|fx=flecha,vel=30,anim=disparar
besta_f|Foguetório|bola_fogo|fogo|enxame|Q|anim=disparar
besta_g|Duelo Marcado|espada_luz|luz|golpao||alc=9,ang=14,anim=disparar
besta_h|Estilhaço Prismático|lasca|arcano|estrela||anim=disparar
maca_q1|Pancada|punho|aco|q_corte|L|
maca_q2|Choque Sagrado|punho|luz|q_area||alc=6
maca_w1|Puxão|puxar|luz|w_puxa||
maca_w2|Casca Dura|escudo|terra|w_buff||b:e/6/3.4
maca_a|Martírio|grito|luz|empurra|A|
maca_b|Imposição|escudo_reflete|luz|forca||b:e/8/5,b:r/8/0.4,b:f/8/0.2
maca_c|Silêncio|sombra|sombra|suga|C|
maca_d|Estrela Cadente|meteoro|luz|meteoro||
maca_e|Vértebra Viva|caveira|sombra|linha|V|
maca_f|Ferro em Brasa|punho|fogo|golpao|Q|
maca_g|Bênção do Bispo|cura_area|luz|flor||
maca_h|Geodo|rocha|arcano|chao|L|
bastao_q1|Batida Dupla|corte_duplo|aco|q_soco||
bastao_q2|Hélice|giro|vento|q_volta||
bastao_w1|Salto de Vara|salto|vento|w_salto|A|
bastao_w2|Ritmo|bota|vento|w_buff||b:l/7/0.4,b:v/7/0.2
bastao_a|Redemoinho|giro|vento|tufao||r=3.6
bastao_b|Quebra-joelho|tremor|terra|roda|A|
bastao_c|Duas Luas|corte_duplo|sombra|leque||qtd=2,abre=30,dano=2.9
bastao_d|Espeto|estocada|sangue|atravessa|S|
bastao_e|Batuque dos Ossos|caveira|sombra|tremor|V|
bastao_f|Malabares|muralha_fogo|fogo|estrela|Q|
bastao_g|Lição do Mestre|punho|luz|golpao|A|
bastao_h|Vidro Moído|lasca|gelo|sopro|S|
luvas_q1|Um-dois|punho|aco|q_soco||
luvas_q2|Gancho|punho|terra|q_corte|A|cd=4.5,ang=40
luvas_w1|Esquiva|piscar|vento|w_piscar||alc=6,cd=8
luvas_w2|Provocar|grito|sangue|w_puxa|L|
luvas_a|Cem Socos|punho|sangue|tufao||r=2.8,dano=1.1
luvas_b|Direto de Direita|investida|aco|atravessa|A|
luvas_c|Unhas da Noite|adagas|sombra|salto|S|final=0.6
luvas_d|Bate-chão|tremor|terra|empurra|L|
luvas_e|Bola de Tatu|rocha|terra|linha|A|fx=pedras,vel=15
luvas_f|Punho Vulcão|explosao|fogo|queda|Q|alc=6
luvas_g|Fôlego de Campeão|punho|luz|forca||b:l/8/0.5,b:s/8/0.25,b:f/8/0.2
luvas_h|Nocaute|punho|gelo|golpao|P|dano=4.4
foice_q1|Colheita|corte|aco|q_corte||alc=3.6
foice_q2|Onda Cortante|corte|vento|q_onda||
foice_w1|Gadanho|puxar|sombra|w_puxa|S|
foice_w2|Sede da Lâmina|sangue|sangue|w_buff||b:s/7/0.28,b:f/7/0.12
foice_a|Meia-lua|corte|luz|roda||r=5.4
foice_b|Safra|florescer|vida|flor||cura=3.5,dano=3
foice_c|Ceifa|caveira|sombra|golpao||final=1.5,alc=5
foice_d|Volta do Mundo|giro|aco|tufao||
foice_e|Mandíbula|sangue|sangue|suga|S|
foice_f|Poente|corte_duplo|fogo|linha|Q|
foice_g|Vênia da Rainha|corte_duplo|luz|atravessa||
foice_h|Crescente|corte|gelo|leque|L|
boleadeira_q1|Lançada|esfera|terra|q_tiro|L|anim=golpe1
boleadeira_q2|Rodeio|giro|vento|q_volta||
boleadeira_w1|Laço|armadilha|terra|w_prende|P|
boleadeira_w2|Galope|montar|vento|w_buff||b:v/6/0.45,b:l/6/0.2
boleadeira_a|Três Pedras|rocha|terra|enxame|L|
boleadeira_b|Pealo|puxar|terra|suga|P|
boleadeira_c|Minuano|tempestade|gelo|chao|L|fx=neve
boleadeira_d|Bola de Ferro|rocha|aco|queda|A|
boleadeira_e|Chocalho|caveira|sombra|estrela|C|
boleadeira_f|Bolas de Fogo|bola_fogo|fogo|leque|Q|fx=bola
boleadeira_g|Boleada do Patrão|esfera|luz|elos|A|
boleadeira_h|Órbita|esfera|arcano|tufao||r=4
luz_q1|Raio de Sol|esfera|luz|q_tiro||
luz_q2|Clarão|espada_luz|luz|q_area||
luz_w1|Halo|escudo|luz|w_buff||b:e/6/3.4,b:g/6/0.3
luz_w2|Cegar|olho|luz|w_prende|C|
luz_a|Coluna do Sol|espada_luz|luz|queda|Q|
luz_b|Alvorada|florescer|luz|flor||
luz_c|Primeiro Dia|explosao|luz|suga|A|
luz_d|Julgamento|espada_luz|luz|meteoro|C|fx=espada,atraso=0.4
luz_e|Rebanho|espirito|luz|enxame||suga=0.25
luz_f|Velas Acesas|muralha_fogo|luz|chao|Q|fx=chamas
luz_g|Asas Abertas|fenix|luz|linha||fx=fenix,vel=16,tam=1.9
luz_h|Facetas|corrente|luz|elos||
arcano_q1|Dardo Arcano|lasca|arcano|q_tiro||
arcano_q2|Trinca|flechas3|arcano|q_leque||
arcano_w1|Atalho|piscar|arcano|w_piscar||
arcano_w2|Campo Mudo|foco|arcano|w_prende|C|
arcano_a|Colapso|puxar|arcano|suga||dano=3.9
arcano_b|Enigma|olho|arcano|chao|C|
arcano_c|Fenda|piscar|arcano|linha||tam=1.8,vel=14
arcano_d|Eco|corrente|arcano|elos||
arcano_e|Marrada|investida|arcano|empurra|A|
arcano_f|Chama Rosa|sopro|arcano|sopro|Q|
arcano_g|Mapa das Estrelas|tempestade|arcano|estrela||qtd=16,dano=1.4
arcano_h|Sobrecarga Ametista|foco|arcano|forca||b:f/8/0.7,b:n/8/8
sombra_q1|Seta Sombria|esfera|sombra|q_tiro|V|
sombra_q2|Mancha|sombra|sombra|q_area||
sombra_w1|Medo|caveira|sombra|w_empurra|L|
sombra_w2|Cova|armadilha|sombra|w_chao|L|
sombra_a|Mãos do Breu|raizes|sombra|chao|P|
sombra_b|Praga|veneno|veneno|enxame|V|
sombra_c|Abismo|sombra|sombra|suga|C|
sombra_d|Guilhotina|machado|sombra|queda||final=1.0
sombra_e|Revoada Negra|fenix|sombra|leque||
sombra_f|Febre|veneno|veneno|roda|V|r=5.6
sombra_g|Beijo da Viúva|cura|sangue|linha|S|suga=0.5
sombra_h|Vidro Negro|lasca|sombra|meteoro||
fera_q1|Garra Espiritual|corte_duplo|vento|q_onda|S|
fera_q2|Ferrão|veneno|veneno|q_tiro|V|
fera_w1|Pele de Onça|olho|sangue|w_buff||b:v/7/0.35,b:f/7/0.15
fera_w2|Bote|salto|sangue|w_salto|S|
fera_a|Forma de Fera|punho|sangue|forca||b:f/9/0.35,b:l/9/0.35,b:s/9/0.15
fera_b|Alcateia|espirito|vento|enxame|S|
fera_c|Onça-pajé|olho|sangue|salto|S|r=4.4,suga=0.2
fera_d|Estouro do Javali|investida|terra|atravessa|A|
fera_e|Mergulho do Gavião|fenix|vento|queda||r=3.8
fera_f|Cobra de Fogo|sopro|fogo|linha|Q|fx=fenix,tam=1.8
fera_g|Rugido|grito|terra|empurra|A|r=6
fera_h|Âmbar|rocha|luz|chao|P|
cabeca_placa_b|Voz de Comando|grito|luz|a_buff||b:f/7/0.15,b:d/7/0.15
cabeca_placa_c|Chifrada|investida|terra|a_volta|A|empurra=4
cabeca_placa_d|Bafo de Forja|explosao|fogo|a_volta|Q|
cabeca_placa_e|Casulo|escudo|gelo|a_buff||b:e/5/5.5
cabeca_placa_f|Autoridade|puxar|luz|a_volta|C|puxa=5,r=6
cabeca_couro_b|Faro|bota|vento|a_buff||b:v/8/0.3,b:l/8/0.15
cabeca_couro_c|Instinto|sangue|sangue|a_buff||b:s/8/0.18,b:l/8/0.2
cabeca_couro_d|Cinza nos Olhos|sombra|terra|a_volta|C|
cabeca_couro_e|Olhos da Coruja|sombra|sombra|a_buff||b:o/5/0,b:v/5/0.2
cabeca_couro_f|Sangue Frio|foco|gelo|a_buff||b:f/6/0.28
cabeca_pano_b|Memória|purificar|arcano|a_buff||b:n/6/11,b:f/6/0.1
cabeca_pano_c|Transe|cura_area|vida|a_buff||b:g/8/0.6
cabeca_pano_d|Combustão|foco|fogo|a_volta|Q|r=4.8
cabeca_pano_e|Alinhamento|foco|arcano|a_buff||b:f/6/0.2,b:n/6/6
cabeca_pano_f|Santuário|escudo|luz|a_buff||b:e/6/3,b:g/6/0.35
peito_placa_b|Baluarte|escudo|aco|a_buff||b:d/8/0.42
peito_placa_c|Carapaça|escudo|terra|a_buff||b:d/7/0.25,b:s/7/0.15
peito_placa_d|Armadura Rubra|escudo_reflete|fogo|a_buff||b:r/8/0.6,b:d/8/0.15
peito_placa_e|Gelo Eterno|prisao|gelo|a_volta|P|r=4.6
peito_placa_f|Palavra Real|cura|luz|a_buff||b:e/7/4,b:f/7/0.15
peito_couro_b|Sombra da Mata|sombra|vida|a_buff||b:o/6/0
peito_couro_c|Fúria|punho|sangue|a_buff||b:f/7/0.3
peito_couro_d|Rescaldo|cura|fogo|a_cura||
peito_couro_e|Penumbra|piscar|sombra|a_piscar||
peito_couro_f|Mão Leve|adagas|aco|a_buff||b:l/7/0.5
peito_pano_b|Fluxo|purificar|gelo|a_buff||b:n/8/12
peito_pano_c|Casca de Árvore|escudo|vida|a_buff||b:d/7/0.25,b:g/7/0.4
peito_pano_d|Pira|muralha_fogo|fogo|a_volta|Q|r=5,dano=2
peito_pano_e|Gravidade|puxar|arcano|a_volta|L|puxa=5,r=6.5
peito_pano_f|Intercessão|cura_area|luz|a_cura||cura=4.2,cd=32
pes_placa_b|Marcha|bota|aco|a_buff||b:v/6/0.35,b:d/6/0.12
pes_placa_c|Pisão|tremor|terra|a_volta|L|dano=1.8
pes_placa_d|Pés de Brasa|bota|fogo|a_avanca|Q|
pes_placa_e|Deslizar|bota|gelo|a_avanca|L|alc=11
pes_placa_f|Passo de Rei|investida|luz|a_salto|A|
pes_couro_b|Pulo de Lebre|salto|vento|a_salto||alc=11
pes_couro_c|Perseguir|investida|sangue|a_avanca|S|alc=11
pes_couro_d|Cortina de Fumaça|sombra|terra|a_buff||b:o/3/0,b:v/3/0.4
pes_couro_e|Voo Mudo|bota|sombra|a_piscar||cd=19
pes_couro_f|Dança|bota|luz|a_buff||b:v/5/0.35,b:l/5/0.25
pes_pano_b|Passo Mental|piscar|arcano|a_piscar||alc=11,cd=24
pes_pano_c|Raízes nos Pés|raizes|vida|a_volta|P|
pes_pano_d|Rastro de Fogo|salto|fogo|a_salto|Q|
pes_pano_e|Flutuar|bota|gelo|a_buff||b:v/7/0.4
pes_pano_f|Peregrino|bota|vida|a_buff||b:v/6/0.3,b:g/6/0.4
"""
static func habilidades() -> Dictionary:
	var r := {}
	for l in TABELA.split("\n", false):
		var c := l.split("|"); var h: Dictionary = M[c[4]].duplicate(true); h["n"] = c[1]; h["ic"] = c[2] + "_" + c[3]; h["el"] = c[3]; h["som"] = SOM[c[3]]; var b := []
		if c[5] != "": h["est"] = EST[c[5]].duplicate()
		for q in c[6].split(",", false):
			if q.begins_with("b:"): var p := q.substr(2).split("/"); b.append([BUFF[p[0]], float(p[1]), float(p[2])])
			else: var p := q.split("="); h[p[0]] = float(p[1]) if p[1].is_valid_float() else p[1]
		if h.has("qtd"): h.qtd = int(h.qtd)
		if h.t == "buff": h["est"] = b
		if h.t == "piscar" and h.has("est"): h.erase("est")
		if h.get("re", false): h["est_p"] = [["pressa", 2.5, 0.3]]
		if h.get("anim", "") == "" : h.erase("anim")
		if not h.has("fx"): var f: String = {"linha": {"gelo": "lasca", "vida": "folha"}.get(c[3], ""), "leque": {"gelo": "lasca", "vida": "folha", "aco": "faca"}.get(c[3], ""), "estrela": {"gelo": "lasca", "aco": "faca"}.get(c[3], ""), "queda": {"gelo": "espinhos", "vida": "raizes", "luz": "espada", "raio": "raio"}.get(c[3], ""), "chao": {"fogo": "chamas", "gelo": "neve", "raio": "raios", "terra": "tremor", "sombra": "chamas"}.get(c[3], ""), "w_prende": {"gelo": "espinhos", "vida": "raizes"}.get(c[3], ""), "w_chao": "chamas", "q_tiro": {"gelo": "lasca", "vida": "folha"}.get(c[3], "")}.get(c[4], ""); if f != "": h["fx"] = f
		h["d"] = conta(h); r[c[0]] = h
	return r
const DIZ_EST := {"sangra": "faz sangrar", "veneno": "envenena", "queima": "põe fogo", "lento": "atrasa", "preso": "prende no lugar", "atordoado": "atordoa", "silencio": "impede magias"}
const DIZ_BUFF := {"furia": "+%d%% de dano", "pressa": "+%d%% de velocidade", "defesa": "-%d%% de dano recebido", "ligeiro": "+%d%% de velocidade de ataque", "reflete": "devolve %d%% do dano", "sede": "%d%% do dano vira vida"}
static func conta(h: Dictionary) -> String:   ## escreve a descrição a partir dos números
	var s := ""
	match h.t:
		"golpe": s = "Sopro em cone à sua frente" if h.get("fx", "") == "cone" else ("Golpe reto e comprido" if h.ang < 25 else "Golpe largo à sua frente")
		"volta": s = ("Puxa todos em volta para perto" if h.has("puxa") else ("Empurra todos em volta" if h.has("empurra") else "Acerta todos em volta")) if not h.has("cura") else "Cura você e fere todos em volta"
		"area": s = "Cai no lugar escolhido" if h.r > 3 else "Acerta o lugar escolhido"
		"zona": s = "O chão fere por %d segundos" % h.dur if h.alc > 0 else "O chão em volta fere por %d segundos" % h.dur
		"tiro": s = ("%d projéteis" % h.qtd + (" que perseguem os inimigos" if h.get("guia", false) else (" para todos os lados" if h.abre > 300 else " em leque")) if h.get("qtd", 1) > 1 else ("Explode ao acertar" if h.has("exp") else "Projétil")) + (" que atravessa a fila de inimigos" if h.get("fura", false) and h.get("qtd", 1) == 1 else "")
		"investida": s = "Pula para longe da mira" if h.get("re", false) else ("Salta no lugar escolhido" if h.get("salto", false) else "Avança acertando quem está no caminho")
		"piscar": s = "Some e reaparece no lugar escolhido"
		"cura": s = "Recupera vida na hora"
		"corrente": s = "Pula por até %d inimigos" % (h.saltos + 1)
		"tufao": s = "Gira por %d segundos enquanto anda" % h.dur
		"buff":
			var L := []
			for e in h.est: L.append({"escudo": "um escudo", "regen": "vida aos poucos", "energia": "energia aos poucos", "oculto": "ficar invisível às criaturas"}[e[0]] if not DIZ_BUFF.has(e[0]) else DIZ_BUFF[e[0]] % (e[2] * 100))
			return "Por %d segundos: %s." % [h.est[0][1], ", ".join(L)]
	if h.has("est"): s += " e " + DIZ_EST[h.est[0]] if h.est is Array and h.est[0] is String else ""
	if h.has("final"): s += ". Mais forte contra quem está quase caindo"
	if h.has("suga"): s += ". Parte do dano vira vida"
	return s + "."

# ------------------------------------------------------------------ armaduras
const CONJ := {"placa": ["", "do Guardião", "da Fera", "da Brasa", "do Luar", "do Rei"], "couro": ["", "do Batedor", "do Caçador", "do Cinzeiro", "da Coruja", "do Barão"], "pano": ["", "do Sábio", "do Xamã", "do Piromante", "do Astrônomo", "do Arcebispo"]}
const MIN_CONJ := [1, 2, 2, 3, 4, 5]
const COR_CONJ := {"placa": [Color.WHITE, Color(1.15, 1.02, 0.72), Color(0.82, 0.66, 0.52), Color(0.88, 0.54, 0.48), Color(0.86, 0.98, 1.25), Color(1.45, 1.28, 1.02)], "couro": [Color.WHITE, Color(0.70, 0.95, 0.62), Color(1.18, 0.82, 0.55), Color(0.78, 0.68, 0.70), Color(0.95, 1.0, 1.35), Color(1.45, 0.80, 0.84)], "pano": [Color.WHITE, Color(0.62, 0.78, 1.18), Color(0.80, 1.02, 0.58), Color(1.22, 0.52, 0.42), Color(0.98, 0.82, 1.12), Color(2.1, 1.9, 1.35)]}
static func conj(id: String) -> int: return maxi(0, FORMAS.find(id.get_slice("_", 2))) if id.get_slice_count("_") > 2 else 0
static func malha_de(id: String) -> String: return "capa" if id.begins_with("capa") else (id.get_slice("_", 0) + "_" + id.get_slice("_", 1) if conj(id) > 0 else id)

# ------------------------------------------------------------------ mão esquerda: nome, defesa, vida, dano, energia, velocidade, recarga, cura, descrição
const MAO2 := {"escudo_a": ["Escudo", 0.05, 0.9, 0.0, 0, 0.0, 0.0, 0.0], "escudo_b": ["Escudo Rubro", 0.05, 0.9, 0.05, 0, 0.0, 0.0, 0.0], "mao_broquel": ["Broquel", 0.08, 0.5, 0.0, 0, 0.0, 0.0, 0.0], "mao_espelho": ["Espelho de Combate", 0.04, 0.4, 0.0, 0, 0.0, 0.05, 0.0], "mao_tocha": ["Tocha", 0.0, 0.3, 0.09, 0, 0.0, 0.0, 0.0], "mao_orbe": ["Orbe", 0.0, 0.2, 0.07, 30, 0.0, 0.0, 0.0], "mao_grimorio": ["Grimório", 0.0, 0.2, 0.04, 20, 0.0, 0.06, 0.0],
	"mao_totem": ["Totem", 0.02, 0.6, 0.0, 10, 0.0, 0.0, 0.15], "mao_chifre": ["Chifre de Guerra", 0.0, 0.5, 0.03, 0, 0.05, 0.0, 0.0], "mao_lanterna": ["Lanterna", 0.0, 0.5, 0.0, 40, 0.0, 0.03, 0.0], "mao_amuleto": ["Amuleto", 0.0, 0.4, 0.0, 15, 0.0, 0.08, 0.0]}
## capas: nome, cor, cidade, [vida x, defesa, dano, energia, velocidade, recarga, cura]
const CAPAS := {"capa": ["Capa", Color.WHITE, "", [0.6, 0.0, 0.0, 6, 0.0, 0.0, 0.0]], "capa_porto_ipe": ["Capa do Ipê", Color(1.25, 1.05, 0.35), "porto_ipe", [1.1, 0.0, 0.0, 6, 0.0, 0.0, 0.0]], "capa_barro_alto": ["Capa de Barro", Color(1.15, 0.55, 0.38), "barro_alto", [0.6, 0.04, 0.0, 6, 0.0, 0.0, 0.0]], "capa_palafitas": ["Capa da Maré", Color(0.42, 0.78, 0.72), "palafitas", [0.6, 0.0, 0.0, 6, 0.0, 0.0, 0.18]], "capa_santa_nevoa": ["Capa da Névoa", Color(1.05, 1.15, 1.30), "santa_nevoa", [0.5, 0.02, 0.0, 16, 0.0, 0.03, 0.0]],
	"capa_estancia": ["Poncho da Estância", Color(1.20, 0.86, 0.50), "estancia", [0.6, 0.0, 0.0, 6, 0.06, 0.0, 0.0]], "capa_vila_florada": ["Capa Florada", Color(1.25, 0.58, 0.88), "vila_florada", [0.5, 0.0, 0.0, 24, 0.0, 0.0, 0.08]], "capa_forte_cinza": ["Capa de Cinzas", Color(0.45, 0.40, 0.42), "forte_cinza", [0.5, 0.0, 0.07, 4, 0.0, 0.0, 0.0]], "capa_lumiar": ["Capa de Luar", Color(0.62, 0.62, 1.30), "lumiar", [0.5, 0.0, 0.0, 10, 0.0, 0.07, 0.0]]}

## comidas longas: nome, estado, valor base, por nível, o que diz, receita
const COMIDAS := {"moqueca": ["Moqueca", "forte", 0.06, 0.02, "+%d%% de dano", {"peixe": 3, "colheita": 2}], "bolo": ["Bolo da Roça", "farto", 0.15, 0.04, "coleta %d%% mais rápida e rende mais", {"colheita": 3, "criacao": 2}], "feijoada": ["Feijoada", "robusto", 0.03, 0.01, "-%d%% de dano recebido", {"colheita": 3, "couro": 2}], "churrasco": ["Churrasco", "agil", 0.06, 0.02, "+%d%% de velocidade de ataque", {"couro": 4, "colheita": 1}],
	"pamonha": ["Pamonha", "veloz", 0.04, 0.01, "+%d%% de velocidade", {"colheita": 5}], "canjica": ["Canjica", "vigor", 0.20, 0.06, "energia volta %d%% mais rápido", {"colheita": 2, "criacao": 2}], "acaraje": ["Acarajé", "sanguineo", 0.02, 0.01, "%d%% do dano vira vida", {"colheita": 3, "peixe": 2}]}
const POCOES := {"pocao_vida": ["Poção de Vida", "Recupera muita vida na hora.", {"fibra": 6, "essencia": 1}, 25.0], "pocao_energia": ["Poção de Energia", "Recupera energia na hora.", {"fibra": 6, "pedra": 4}, 17.0], "pocao_furia": ["Poção de Fúria", "Por 10 segundos, muito mais dano.", {"fibra": 6, "essencia": 2}, 55.0], "pocao_ferro": ["Poção de Ferro", "Por 10 segundos, recebe bem menos dano.", {"fibra": 6, "minerio": 4, "essencia": 1}, 40.0], "pocao_vento": ["Poção de Vento", "Por 10 segundos, corre muito mais.", {"fibra": 8, "colheita": 1}, 17.0], "pocao_sombra": ["Poção de Sombra", "Por 7 segundos, as criaturas não veem você.", {"fibra": 6, "essencia": 2}, 55.0], "pocao_antidoto": ["Antídoto", "Tira todos os males e cura um pouco.", {"fibra": 8}, 16.0]}
const CO := {"feijoada": 12.5, "churrasco": 11.0, "pamonha": 16.5, "canjica": 20.0, "acaraje": 17.0, "moqueca": 15.0, "bolo": 21.0}

## montarias: nome, nível, velocidade, espaços, preço, modelo, cor, assento [y, z]
const MONTARIAS := {
	"cavalo": ["Cavalo", 3, 1.55, 0, 900, "cavalo", null], "capivara": ["Capivara Cargueira", 3, 1.30, 16, 1200, "capivara", null], "cavalo_malhado": ["Cavalo Malhado", 3, 1.57, 2, 1300, "cavalo", Color(1.35, 1.15, 0.95)], "cavalo_baio": ["Cavalo Baio", 3, 1.58, 0, 1400, "cavalo", Color(1.30, 0.95, 0.55)], "ema_sela": ["Ema de Corrida", 3, 1.66, 0, 1900, "ema_sela", null],
	"cavalo_negro": ["Corcel Negro", 4, 1.75, 0, 4200, "cavalo_negro", null], "cavalo_branco": ["Corcel Branco", 4, 1.75, 0, 4600, "cavalo", Color(1.9, 1.9, 1.9)], "tatu_sela": ["Tatu Couraçado", 4, 1.45, 14, 5200, "tatu_sela", null], "javali_sela": ["Queixada de Sela", 4, 1.62, 6, 4800, "javali_sela", null], "cervo_sela": ["Cervo Galhada", 4, 1.80, 0, 5600, "cervo_sela", null], "capivara_dourada": ["Capivara Dourada", 4, 1.38, 26, 7500, "capivara", Color(1.45, 1.10, 0.45)],
	"onca_selada": ["Onça de Sela", 5, 1.95, 0, 15000, "onca_selada", null], "lobo_sela": ["Lobo-guará de Sela", 5, 1.90, 0, 13000, "lobo_sela", null], "sapo_sela": ["Sapo-boi de Sela", 5, 1.70, 10, 12000, "sapo_sela", null], "touro_sela": ["Touro de Carga", 5, 1.48, 34, 18000, "touro_sela", null], "ema_rubra": ["Ema Rubra", 5, 1.98, 0, 16500, "ema_sela", Color(1.5, 0.6, 0.5)],
	"cavalo_guerra": ["Cavalo de Guerra", 6, 1.85, 8, 42000, "cavalo_guerra", null], "urso_sela": ["Urso da Serra de Sela", 6, 1.72, 20, 46000, "urso_sela", null], "jacare_sela": ["Jacaré de Sela", 6, 1.78, 14, 44000, "jacare_sela", null], "onca_preta": ["Onça-preta de Sela", 6, 2.05, 0, 52000, "onca_selada", Color(0.32, 0.30, 0.38)], "lobo_branco": ["Lobo Branco de Sela", 6, 2.02, 0, 50000, "lobo_sela", Color(1.7, 1.75, 1.9)], "cervo_branco": ["Cervo Branco", 6, 2.04, 0, 54000, "cervo_sela", Color(1.75, 1.72, 1.7)],
	"touro_rubro": ["Touro Rubro", 7, 1.60, 44, 95000, "touro_sela", Color(1.45, 0.45, 0.38)], "urso_negro": ["Urso Negro de Guerra", 7, 1.88, 18, 98000, "urso_sela", Color(0.34, 0.30, 0.34)], "jacare_brasa": ["Jacaré de Brasa", 7, 1.95, 12, 105000, "jacare_sela", Color(1.55, 0.55, 0.35)], "tatu_ferro": ["Tatu de Ferro", 7, 1.66, 30, 99000, "tatu_sela", Color(0.62, 0.68, 0.80)], "javali_brasa": ["Queixada em Brasa", 7, 2.06, 4, 110000, "javali_sela", Color(1.6, 0.5, 0.3)],
	"cavalo_estelar": ["Corcel Estelar", 8, 2.20, 6, 260000, "cavalo_negro", Color(1.6, 1.7, 3.2)], "onca_dourada": ["Onça Dourada", 8, 2.25, 0, 290000, "onca_selada", Color(1.7, 1.35, 0.55)], "cervo_estelar": ["Cervo das Estrelas", 8, 2.22, 4, 280000, "cervo_sela", Color(0.75, 0.95, 1.9)], "touro_estelar": ["Touro das Estrelas", 8, 1.75, 60, 300000, "touro_sela", Color(0.85, 0.8, 1.9)], "sapo_estelar": ["Sapo-rei de Sela", 8, 2.08, 24, 270000, "sapo_sela", Color(1.4, 1.3, 0.4)]}
const ASSENTO := {"capivara": [0.39, 0.0], "onca_selada": [0.17, 0.0], "tatu_sela": [0.20, 0.0], "jacare_sela": [-0.11, 0.0], "touro_sela": [0.65, 0.0], "ema_sela": [0.92, 0.0], "lobo_sela": [0.27, 0.0], "javali_sela": [0.19, 0.0], "urso_sela": [0.43, 0.0], "cervo_sela": [0.73, 0.0], "sapo_sela": [-0.07, 0.0], "touro_bronze": [0.75, 0.0], "cavalo": [0.83, 0.0], "cavalo_negro": [0.83, 0.0], "cavalo_guerra": [0.83, 0.0]}

static func ordena(c: Dictionary) -> Dictionary:   ## talentos de combate: armas primeiro, roupas no fim
	var r := {}
	for k in c: if not k in ["placa", "couro_a", "pano"]: r[k] = c[k]
	r.merge(TALENTOS)
	for k in ["placa", "couro_a", "pano"]: r[k] = c[k]
	return r

# ------------------------------------------------------------------ criaturas da 2.0
const HAB_BICHO := {
	"m_rola": {"n": "Bola", "el": "terra", "t": "investida", "dano": 1.6, "alc": 9, "r": 1.8, "c": 0.7, "cd": 8, "est": ["lento", 2, 0.4], "anim": "correr", "som": "terra", "caminho": true},
	"m_abocanha": {"n": "Bocarra", "el": "sangue", "t": "golpe", "dano": 2.1, "alc": 4.2, "ang": 40, "c": 0.8, "cd": 7, "est": ["sangra", 5, 0.3], "anim": "golpe2", "som": "rosnado"},
	"m_aperta": {"n": "Aperto", "el": "veneno", "t": "area", "dano": 1.4, "alc": 6, "r": 2.2, "c": 0.8, "cd": 9, "est": ["preso", 1.8, 0], "anim": "golpe2", "som": "coaxo"},
	"m_ferrao": {"n": "Ferroada", "el": "veneno", "t": "golpe", "dano": 1.4, "alc": 3.8, "ang": 25, "c": 0.55, "cd": 6, "est": ["veneno", 5, 0.32], "anim": "golpe2", "som": "golpe_2"},
	"m_fogo": {"n": "Sopro de Brasa", "el": "fogo", "t": "golpe", "dano": 1.8, "alc": 7.5, "ang": 30, "c": 0.9, "cd": 8, "est": ["queima", 4, 0.25], "anim": "invocar", "som": "fogo", "fx": "cone"},
	"c_urro": {"n": "Urro da Serra", "el": "gelo", "t": "volta", "dano": 2.2, "r": 8.0, "c": 1.5, "cd": 11, "est": ["lento", 3, 0.5], "empurra": 5.0, "anim": "golpe2", "som": "urro"},
	"c_estouro": {"n": "Estouro", "el": "terra", "t": "investida", "dano": 2.5, "alc": 15, "r": 4.0, "c": 1.1, "cd": 8, "est": ["atordoado", 0.8, 0], "anim": "correr", "som": "mugido", "caminho": true},
	"c_bote": {"n": "Bote da Pajé", "el": "sangue", "t": "investida", "dano": 2.4, "alc": 15, "r": 3.8, "c": 0.8, "cd": 7, "est": ["sangra", 5, 0.35], "anim": "golpe2", "som": "rosnado", "salto": true},
	"c_vultos": {"n": "Vultos", "el": "sombra", "t": "tiro", "dano": 1.1, "alc": 17, "vel": 9, "qtd": 8, "abre": 300, "guia": true, "c": 1.0, "cd": 10, "anim": "invocar", "som": "sombra", "fx": "orbe"},
	"c_fogaceu": {"n": "Fogaréu", "el": "fogo", "t": "tiro", "dano": 1.5, "alc": 17, "vel": 11, "qtd": 11, "abre": 160, "c": 1.1, "cd": 8, "est": ["queima", 4, 0.3], "anim": "invocar", "som": "fogo", "fx": "bola"},
	"c_chifrada": {"n": "Chifrada de Bronze", "el": "luz", "t": "golpe", "dano": 2.7, "alc": 8, "ang": 45, "c": 1.2, "cd": 7, "est": ["atordoado", 0.9, 0], "anim": "golpe2", "som": "urro"},
	"c_marezao": {"n": "Marezão", "el": "gelo", "t": "zona", "dano": 0.8, "alc": 14, "r": 5.5, "dur": 4, "passo": 0.5, "c": 1.2, "cd": 12, "est": ["lento", 1.5, 0.5], "anim": "invocar", "som": "agua", "fx": "neve"},
	"c_couraca": {"n": "Couraça de Pedra", "el": "terra", "t": "buff", "cd": 20, "est": [["defesa", 6, 0.35], ["reflete", 6, 0.15]], "anim": "invocar", "som": "escudo"},
	"c_foice": {"n": "Talho sem Rosto", "el": "sombra", "t": "volta", "dano": 2.5, "r": 6.5, "c": 1.2, "cd": 8, "est": ["silencio", 2.5, 0], "anim": "girar", "som": "golpe_0"},
	"c_raio": {"n": "Trovão Antigo", "el": "raio", "t": "zona", "dano": 0.85, "alc": 15, "r": 5.0, "dur": 4, "passo": 0.5, "c": 1.2, "cd": 11, "anim": "invocar", "som": "raio", "fx": "raios"}}
const BICHOS := {
	"tatu": ["Tatu-canastra", 1.45, 0.85, 3.7, 1.7, 0.6, ["m_rola"], 1.0, "", true], "ema_brava": ["Ema Brava", 0.85, 1.0, 6.0, 1.9, 0.5, ["m_investida"], 0.8, "pio", true], "jacare": ["Jacaré-açu", 1.35, 1.2, 3.9, 2.2, 0.75, ["m_abocanha"], 1.2, "rosnado", true],
	"sucuri": ["Sucuri", 1.35, 1.15, 3.6, 2.4, 0.7, ["m_aperta"], 1.0, "", true], "touro": ["Touro Bravo", 1.5, 1.2, 4.8, 2.2, 0.8, ["m_investida", "m_patada"], 1.3, "mugido", true], "vespa": ["Vespa Gigante", 0.75, 1.15, 5.6, 2.0, 0.5, ["m_ferrao"], 0.0, "", true],
	"escorpiao": ["Escorpião-rubro", 1.15, 1.2, 4.2, 2.2, 0.75, ["m_ferrao"], 0.3, "", true], "boitata": ["Boitatá", 1.4, 1.25, 4.0, 2.6, 0.7, ["m_fogo", "m_brasa"], 0.0, "fogo", true],
	"monge": ["Monge da Névoa", 1.05, 1.05, 4.5, 2.2, 0.45, [], 0.0, "", true], "druida": ["Druida da Raiz", 0.95, 1.05, 4.4, 2.2, 0.45, [], 0.0, "", true], "cavaleiro": ["Cavaleiro do Ferro", 1.35, 1.15, 4.4, 2.3, 0.45, [], 0.0, "", true], "encantado": ["Encantado", 1.0, 1.15, 4.8, 2.2, 0.45, [], 0.0, "", true], "ventania": ["Ventania", 1.25, 1.1, 4.6, 3.2, 0.9, ["c_vento"], 0.0, "urro", true]}
const HAB_CHEFE := {"ventania": ["c_vento", "c_raio", "c_vultos", "c_gelo", "c_laminas"], "urso_neve": ["c_urro", "c_gelo", "m_patada"], "boitata": ["c_fogaceu", "c_brasas", "m_fogo"], "onca": ["c_bote", "c_vultos", "m_bote"], "golem": ["c_esmaga", "c_couraca", "m_tremor"], "sucuri": ["c_bafo", "c_marezao", "m_aperta"], "touro": ["c_estouro", "c_chifrada", "c_raio"],
	"monge": ["c_ferro", "c_foice", "c_couraca"], "druida": ["c_espinhos", "c_sementes"], "cavaleiro": ["c_laminas", "c_foice", "c_esmaga"], "encantado": ["c_vultos", "c_raio", "c_gelo"], "bandido": ["c_laminas", "m_corte", "c_esmaga"], "esqueleto": ["c_foice", "m_corte", "c_laminas"], "esqueleto_mago": ["c_vultos", "m_cova", "c_raio"],
	"vespa": ["c_sementes", "m_ferrao"], "escorpiao": ["c_bafo", "m_ferrao", "c_esmaga"], "aranha": ["c_sementes", "m_teia", "c_bote"], "tatu": ["c_estouro", "c_couraca"], "jacare": ["m_abocanha", "c_marezao", "c_bote"], "lobo_neve": ["c_bote", "c_urro"], "lobo": ["c_bote", "m_bote"], "ema_brava": ["c_estouro", "m_investida"], "javali": ["c_estouro", "m_investida"]}
