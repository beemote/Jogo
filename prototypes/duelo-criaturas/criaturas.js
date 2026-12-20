// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Criaturas originais: tipos, status base, 4 golpes cada ------------------------------------------------------
ELEM.nature = { nome: 'Natureza', cor: '#6fd36f' };
// Tabela de tipos (2 = forte, 0.5 = fraco). Regra de jogo, sem dados de outro jogo.
const TYPE_CHART = {
  fire: { ice: 2, nature: 2, water: 0.5, fire: 0.5 }, water: { fire: 2, water: 0.5, nature: 0.5, lightning: 0.5 },
  nature: { water: 2, lightning: 2, fire: 0.5, ice: 0.5, nature: 0.5 }, ice: { nature: 2, dark: 2, fire: 0.5, water: 0.5, ice: 0.5 },
  lightning: { water: 2, ice: 2, nature: 0.5, dark: 0.5, lightning: 0.5 }, dark: { lightning: 2, nature: 2, ice: 0.5, dark: 0.5 },
};
const TYPE_IDS = ['fire', 'water', 'nature', 'ice', 'lightning', 'dark'];
const TH = { fire: 'fire', water: 'water', nature: 'nature', ice: 'ice', lightning: 'lightning', dark: 'dark' };
// kits de golpes por arquétipo: [básico, golpe 2, golpe 3, golpe final (carrega com energia)]
const KITS = {
  lutador: [{ t: 'arc', m: 1.0, cd: 0.9, r: 120 }, { t: 'dash', m: 1.8, cd: 7, r: 360, rad: 90, stun: 1 }, { t: 'buff', atk: 0.25, def: 0.15, dur: 8, cd: 14 }, { t: 'nova', m: 3.6, cd: 30, r: 240, ult: 1 }],
  mago: [{ t: 'proj', m: 1.0, cd: 0.85, r: 340, spd: 540, pierce: 0 }, { t: 'ground', m: 2.2, cd: 8, r: 380, rad: 150 }, { t: 'heal', heal: 0.26, cd: 16 }, { t: 'nova', m: 3.4, cd: 30, r: 270, ult: 1 }],
  atirador: [{ t: 'proj', m: 0.95, cd: 0.7, r: 430, spd: 720, pierce: 0 }, { t: 'proj', m: 2.4, cd: 6, r: 460, spd: 900, pierce: 6 }, { t: 'ground', m: 2.0, cd: 9, r: 430, rad: 140 }, { t: 'proj', m: 1.5, cd: 28, r: 460, spd: 760, n: 7, spread: 0.7, ult: 1 }],
  tanque: [{ t: 'arc', m: 1.1, cd: 1.1, r: 115 }, { t: 'nova', m: 2.1, cd: 8, r: 190, stun: 1 }, { t: 'shield', shield: 0.3, def: 0.2, dur: 10, cd: 14 }, { t: 'ground', m: 3.5, cd: 30, r: 330, rad: 240, ult: 1 }],
};
function kit(arq, el, nomes, descs, base) {
  return KITS[arq].map((k, i) => Object.assign({}, k, { id: 'g' + i, nome: nomes[i], desc: descs[i], icon: `${TH[el]}:${(base + i * 2) % 9}` }));
}
const CREATURES = {
  gotejo: { nome: 'Gotejo', titulo: 'Gosma d\'água', img: 'slime', elem: 'water', arq: 'mago', hp: 430, atk: 34, def: 12, spd: 105, range: 330, desc: 'Uma gosma que atira jatos d\'água e cura os aliados.', skills: kit('mago', 'water', ['Esguicho', 'Chuva Mansa', 'Bolha Curativa', 'Maré Cheia'], ['Jato de água.', 'Chuva em área.', 'Cura 26% da vida.', 'Onda enorme em volta.'], 0) },
  lobrasa: { nome: 'Lobrasa', titulo: 'Lobo de brasa', img: 'wolf', elem: 'fire', arq: 'lutador', hp: 480, atk: 33, def: 15, spd: 140, melee: true, desc: 'Veloz e feroz: salta nos inimigos e queima.', skills: kit('lutador', 'fire', ['Mordida Quente', 'Salto Ardente', 'Uivo de Guerra', 'Explosão de Brasas'], ['Mordida em arco.', 'Salta e atordoa.', '+25% ataque.', 'Explosão de fogo.'], 1) },
  trovino: { nome: 'Trovino', titulo: 'Carneiro-trovão', img: 'ram', elem: 'lightning', arq: 'lutador', hp: 520, atk: 31, def: 17, spd: 125, melee: true, desc: 'Investe com chifres carregados de raio.', skills: kit('lutador', 'lightning', ['Chifrada', 'Investida Elétrica', 'Carga Estática', 'Trovão Total'], ['Cabeçada.', 'Avança e atordoa.', '+25% ataque.', 'Raios em volta.'], 2) },
  brasalar: { nome: 'Brasalar', titulo: 'Dragãozinho', img: 'dragon', elem: 'fire', arq: 'atirador', hp: 440, atk: 36, def: 13, spd: 110, range: 400, desc: 'Cospe bolas de fogo à distância.', skills: kit('atirador', 'fire', ['Cuspe de Fogo', 'Lança de Brasa', 'Chão em Chamas', 'Leque Incandescente'], ['Bola de fogo.', 'Atravessa inimigos.', 'Área de fogo.', '7 bolas em leque.'], 0) },
  glaciar: { nome: 'Glaciar', titulo: 'Serpe de gelo', img: 'wyrm', elem: 'ice', arq: 'mago', hp: 460, atk: 33, def: 14, spd: 105, range: 380, desc: 'Congela quem fica no caminho.', skills: kit('mago', 'ice', ['Estilhaço', 'Nevasca', 'Gelo Curativo', 'Zero Absoluto'], ['Lança de gelo.', 'Tempestade de neve.', 'Cura 26%.', 'Congelamento em volta.'], 1) },
  nevoa: { nome: 'Névoa', titulo: 'Fantasma', img: 'ghost', elem: 'dark', arq: 'mago', hp: 400, atk: 37, def: 9, spd: 115, range: 360, desc: 'Frágil, mas castiga com trevas e maldições.', skills: kit('mago', 'dark', ['Sopro Frio', 'Poça Sombria', 'Dreno Vital', 'Noite Sem Fim'], ['Rajada sombria.', 'Área de trevas.', 'Recupera vida.', 'Escuridão em volta.'], 0) },
  zarpo: { nome: 'Zarpo', titulo: 'Diabrete', img: 'imp', elem: 'dark', arq: 'lutador', hp: 420, atk: 34, def: 12, spd: 135, melee: true, desc: 'Rápido e traiçoeiro, amaldiçoa o alvo.', skills: kit('lutador', 'dark', ['Garrada', 'Salto Sombrio', 'Frenesi', 'Erupção Negra'], ['Arranhão.', 'Salta e atordoa.', '+25% ataque.', 'Explosão de trevas.'], 2) },
  teiaveneno: { nome: 'Teiaveneno', titulo: 'Aranha', img: 'spider', elem: 'nature', arq: 'lutador', hp: 440, atk: 32, def: 13, spd: 130, melee: true, desc: 'Prende e enfraquece os inimigos com teia e veneno.', skills: kit('lutador', 'nature', ['Picada', 'Bote da Teia', 'Casca Dura', 'Ninho Venenoso'], ['Mordida lenta.', 'Salta e prende.', '+25% ataque.', 'Veneno em volta.'], 0) },
  olhao: { nome: 'Olhão', titulo: 'Olho voador', img: 'eye', elem: 'lightning', arq: 'atirador', hp: 380, atk: 38, def: 8, spd: 100, range: 430, desc: 'Atira raios de longe, mas aguenta pouco.', skills: kit('atirador', 'lightning', ['Faísca', 'Raio Perfurante', 'Campo Elétrico', 'Chuva de Raios'], ['Disparo elétrico.', 'Atravessa tudo.', 'Área elétrica.', '7 raios em leque.'], 1) },
  lumiagua: { nome: 'Lumiágua', titulo: 'Fogo-fátuo', img: 'wisp', elem: 'water', arq: 'mago', hp: 450, atk: 28, def: 18, spd: 110, range: 320, desc: 'Luz azul que protege e cura o time.', skills: kit('mago', 'water', ['Gota de Luz', 'Orvalho', 'Luz Curativa', 'Dilúvio'], ['Gota mágica.', 'Orvalho em área.', 'Cura 26%.', 'Dilúvio em volta.'], 3) },
  esporin: { nome: 'Esporin', titulo: 'Cogumelo', img: 'shroom', elem: 'nature', arq: 'tanque', hp: 600, atk: 26, def: 22, spd: 90, melee: true, desc: 'Muito resistente, solta esporos que enfraquecem.', skills: kit('tanque', 'nature', ['Cabeçada Mole', 'Estouro de Esporos', 'Casco de Folhas', 'Floresta Viva'], ['Pancada.', 'Esporos e atordoamento.', 'Escudo de 30%.', 'Raízes gigantes.'], 2) },
  gargel: { nome: 'Gargel', titulo: 'Gárgula de gelo', img: 'gargoyle', elem: 'ice', arq: 'tanque', hp: 620, atk: 27, def: 24, spd: 90, melee: true, desc: 'Pedra congelada: quase impossível de derrubar.', skills: kit('tanque', 'ice', ['Garra de Gelo', 'Pisão Gélido', 'Pele de Geada', 'Avalanche'], ['Garrada.', 'Abala o chão.', 'Escudo de 30%.', 'Avalanche em área.'], 0) },
};
// o motor lê CLASSES: aqui as criaturas ocupam esse lugar
for (const k of Object.keys(CLASSES)) delete CLASSES[k];
Object.assign(CLASSES, CREATURES); CLASS_IDS.length = 0; CLASS_IDS.push(...Object.keys(CREATURES));
const CR_IDS = CLASS_IDS.slice();
const typeMul = (a, d) => (TYPE_CHART[a] || {})[d] || 1;
