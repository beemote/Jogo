// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Dados do jogo: lutadores, habilidades, itens, rivais, história ------------------------
const ARQ_SLOTS = ['arma', 'armadura', 'amuleto'];
const SLOT_NOME = { arma: 'Arma', armadura: 'Armadura', amuleto: 'Amuleto' };
const RAR = [
  { nome: 'Comum', cor: '#b9b4a6', mul: 1.0, preco: 60 },
  { nome: 'Incomum', cor: '#6fd36f', mul: 1.3, preco: 160 },
  { nome: 'Raro', cor: '#5aa7ff', mul: 1.7, preco: 420 },
  { nome: 'Épico', cor: '#c07bff', mul: 2.3, preco: 1100 },
  { nome: 'Lendário', cor: '#ffb43a', mul: 3.1, preco: 2900 },
];
const MATERIAL = ['de Madeira', 'de Ferro', 'de Prata', 'de Ônix', 'da Aurora'];
const ITEM_BASE = { // atributos base por espaço (multiplicados pela raridade e pelo nível)
  arma: { nomes: ['Lâmina', 'Machado', 'Cajado', 'Garra', 'Martelo'], atk: 11 },
  armadura: { nomes: ['Couraça', 'Manto', 'Colete', 'Elmo'], hp: 95, def: 7 },
  amuleto: { nomes: ['Amuleto', 'Anel', 'Talismã', 'Brasão'], spd: 12, crit: 3.5 },
};

const LUT = [
  { id: 'kael', nome: 'Kael', cls: 'Espadachim', arch: 'espada', hue: 212, hp: 720, atk: 38, def: 24, spd: 250, crit: 10, alc: 82,
    hist: 'Ex-guarda do portão leste. Luta com técnica limpa e contra-ataques.', skills: ['estocada', 'contra', 'furia', 'redemoinho'] },
  { id: 'sora', nome: 'Sora', cls: 'Lanceira', arch: 'lanca', hue: 168, hp: 690, atk: 36, def: 22, spd: 240, crit: 8, alc: 122,
    hist: 'Caçadora das dunas. Domina o espaço com a lança longa.', skills: ['investida', 'gancho', 'chuva', 'muralha'] },
  { id: 'bram', nome: 'Bram', cls: 'Monge', arch: 'monge', hue: 28, hp: 650, atk: 34, def: 20, spd: 292, crit: 14, alc: 64,
    hist: 'Monge de punhos rápidos. Perto do rival, ninguém o segura.', skills: ['milsocos', 'respira', 'reflexo', 'onda'] },
  { id: 'lyra', nome: 'Lyra', cls: 'Arqueira', arch: 'arco', hue: 118, hp: 600, atk: 40, def: 16, spd: 268, crit: 16, alc: 74,
    hist: 'Atiradora da floresta. Controla o ringue com flechas e armadilhas.', skills: ['flecha', 'espinhos', 'vento', 'salva'] },
  { id: 'mord', nome: 'Mordain', cls: 'Mago', arch: 'mago', hue: 275, hp: 580, atk: 42, def: 14, spd: 236, crit: 12, alc: 70,
    hist: 'Mago exilado. Frágil, mas cada magia muda o rumo da luta.', skills: ['orbe', 'gelo', 'cura', 'runa'] },
  { id: 'gor', nome: 'Gorrak', cls: 'Colosso', arch: 'colosso', hue: 4, hp: 1000, atk: 44, def: 30, spd: 200, crit: 6, alc: 96,
    hist: 'Gigante da pedreira. Lento, mas cada golpe move a arena.', skills: ['terremoto', 'brutal', 'pele', 'arremesso'] },
];
const LUT_BY = Object.fromEntries(LUT.map(l => [l.id, l]));

// t: lunge | counter | buff | burst | rapid | pull | proj | volley | trap | heal
const SK = {
  estocada: { nome: 'Estocada Rápida', t: 'lunge', m: 1.8, cd: 5, foco: 25, su: 0.14, dist: 240, desc: 'Avança e perfura' },
  contra: { nome: 'Contra-Corte', t: 'counter', m: 2.6, cd: 8, foco: 30, dur: 0.75, desc: 'Anula um golpe e revida' },
  furia: { nome: 'Fúria de Aço', t: 'buff', k: 'atk', v: 0.35, dur: 7, cd: 12, foco: 30, su: 0.1, desc: '+35% ataque, 7s' },
  redemoinho: { nome: 'Redemoinho', t: 'burst', m: 1.7, cd: 7, foco: 30, su: 0.2, r: 135, stun: 0.3, desc: 'Golpe em área, empurra' },
  investida: { nome: 'Investida Longa', t: 'lunge', m: 1.6, cd: 5, foco: 25, su: 0.12, dist: 320, desc: 'Avanço longo com a lança' },
  gancho: { nome: 'Gancho de Lança', t: 'pull', m: 0.9, cd: 8, foco: 30, su: 0.2, r: 380, stun: 0.55, desc: 'Puxa o rival (ignora guarda)' },
  chuva: { nome: 'Chuva de Estocadas', t: 'rapid', m: 0.85, n: 4, cd: 8, foco: 35, su: 0.15, desc: '4 golpes rápidos' },
  muralha: { nome: 'Postura da Muralha', t: 'buff', k: 'def', v: 0.5, dur: 6, cd: 11, foco: 25, su: 0.1, desc: '+50% defesa, 6s' },
  milsocos: { nome: 'Mil Punhos', t: 'rapid', m: 0.7, n: 6, cd: 8, foco: 35, su: 0.12, desc: '6 socos em sequência' },
  respira: { nome: 'Respiração Interior', t: 'heal', v: 0.16, cd: 14, foco: 35, su: 0.15, desc: 'Cura 16% da vida' },
  reflexo: { nome: 'Reflexo', t: 'counter', m: 2.3, cd: 7, foco: 25, dur: 0.9, desc: 'Anula um golpe e revida' },
  onda: { nome: 'Onda de Palma', t: 'proj', m: 1.3, cd: 6, foco: 20, su: 0.16, spd: 560, desc: 'Onda de energia' },
  flecha: { nome: 'Flecha Perfurante', t: 'proj', m: 1.6, cd: 5, foco: 20, su: 0.18, spd: 760, desc: 'Flecha veloz' },
  espinhos: { nome: 'Armadilha de Espinhos', t: 'trap', m: 1.4, stun: 0.6, cd: 9, foco: 25, su: 0.15, desc: 'Armadilha no chão' },
  vento: { nome: 'Passo de Vento', t: 'buff', k: 'spd', v: 0.35, dur: 6, cd: 10, foco: 20, su: 0.1, desc: '+35% velocidade, 6s' },
  salva: { nome: 'Salva de Flechas', t: 'volley', m: 0.75, n: 3, cd: 9, foco: 35, su: 0.2, spd: 700, desc: '3 flechas em sequência' },
  orbe: { nome: 'Orbe Arcano', t: 'proj', m: 1.5, cd: 5, foco: 20, su: 0.2, spd: 440, desc: 'Esfera mágica' },
  gelo: { nome: 'Raio Gélido', t: 'proj', m: 0.8, stun: 1.0, cd: 10, foco: 35, su: 0.2, spd: 640, desc: 'Congela por 1s' },
  cura: { nome: 'Cura Etérea', t: 'heal', v: 0.18, cd: 14, foco: 35, su: 0.15, desc: 'Cura 18% da vida' },
  runa: { nome: 'Runa Explosiva', t: 'trap', m: 1.9, stun: 0.5, cd: 9, foco: 25, su: 0.15, desc: 'Runa que explode' },
  terremoto: { nome: 'Terremoto', t: 'burst', m: 2.0, cd: 9, foco: 35, su: 0.28, r: 175, stun: 0.45, desc: 'Abala o chão em volta' },
  brutal: { nome: 'Investida Brutal', t: 'lunge', m: 2.1, cd: 7, foco: 30, su: 0.18, dist: 210, desc: 'Avanço devastador' },
  pele: { nome: 'Pele de Pedra', t: 'buff', k: 'def', v: 0.6, dur: 6, cd: 12, foco: 25, su: 0.1, desc: '+60% defesa, 6s' },
  arremesso: { nome: 'Arremesso de Rocha', t: 'proj', m: 1.9, cd: 8, foco: 30, su: 0.25, spd: 380, desc: 'Pedra pesada' },
};

function nomeEstilo(e) { return { agressivo: 'Agressivo', defensivo: 'Defensivo', calculista: 'Calculista', veloz: 'Veloz', brutal: 'Brutal' }[e]; }
const ESTILO_DICA = {
  agressivo: 'Ataca sem parar. Guarde na hora certa (parry) e puna.',
  defensivo: 'Fica na guarda. Use golpe pesado para quebrar.',
  calculista: 'Lê o que você faz e se adapta. Misture os golpes.',
  veloz: 'Esquiva e circula. Use habilidades de longe.',
  brutal: 'Golpes pesados lentos. Interrompa com golpe leve.',
};

const RIVAIS_NOME = ['Pip', 'Tarsa', 'Lobo Cego', 'Mira', 'Dorn', 'Guardião Brasa', 'Yuki', 'Vesper', 'Caio', 'Nera', 'Brutus', 'Guardiã Maré',
  'Ilka', 'Odo', 'Sanna', 'Rax', 'Teodora', 'Guardião Rocha', 'Kiro', 'Ymir', 'Helga', 'Zane', 'Orla', 'Guardiã Tempestade',
  'Maeve', 'Taro', 'Ulrik', 'Selene', 'Dante', 'O Vértice'];
const ESTILOS = ['agressivo', 'defensivo', 'calculista', 'veloz', 'brutal'];
const GUARDIOES = { 5: 0, 11: 1, 17: 2, 23: 3, 29: 4 }; // posição (0 = mais fraco) → capítulo

const HISTORIA = [
  { titulo: 'Capítulo 1: O Portão de Brasa', lines: [
    ['Narrador', 'A Torre de Ecos abre uma vez por século. Quem chega ao Vértice, o primeiro do ranking, ouve o desejo atendido.'],
    ['Guardião Brasa', 'Todo novato chega com fogo nos olhos. Vamos ver se ele dura mais que uma tocha.'],
  ], fim: [['Guardião Brasa', 'Perdi... A chama agora é sua. Siga: a Maré vigia o próximo portão.']] },
  { titulo: 'Capítulo 2: O Portão da Maré', lines: [
    ['Guardiã Maré', 'Você é rápido, mas o mar sempre volta. Mostre que sabe esperar o momento.'],
  ], fim: [['Guardiã Maré', 'Você leu cada onda. Cuidado: ouvi dizer que o Vértice treina em segredo.']] },
  { titulo: 'Capítulo 3: O Portão de Rocha', lines: [
    ['Guardião Rocha', 'Quem passa por mim leva a arena nas costas. Prove que aguenta o peso.'],
  ], fim: [['Guardião Rocha', 'Pedra também rachou um dia. Vá. A Tempestade já sabe seu nome.']] },
  { titulo: 'Capítulo 4: O Portão da Tempestade', lines: [
    ['Guardiã Tempestade', 'O ranking é um raio: ilumina um e queima os outros. Quer ser esse um?'],
  ], fim: [['Guardiã Tempestade', 'Que luta. O Vértice espera lá em cima. Ele não é o que parece.']] },
  { titulo: 'Capítulo 5: O Vértice', lines: [
    ['O Vértice', 'Cento e doze campeões subiram essa escada. Nenhum quis saber por que ela existe.'],
    ['O Vértice', 'Se me vencer, o desejo é seu. Mas a Torre sempre abre outra vez, mais alta.'],
  ], fim: [['Narrador', 'Você é o primeiro do ranking. A Torre estremece: uma nova temporada começa, com rivais ainda mais fortes.']] },
];

// ---- cálculo de atributos --------------------------------------------------------------------
function itemStats(it) {
  const b = ITEM_BASE[it.slot], k = RAR[it.r].mul * (1 + tune.itemGrow * it.lvl), o = {};
  for (const s of ['atk', 'hp', 'def', 'spd', 'crit']) if (b[s]) o[s] = b[s] * k;
  return o;
}
function itemNome(it) { return `${ITEM_BASE[it.slot].nomes[it.nameIdx % ITEM_BASE[it.slot].nomes.length]} ${MATERIAL[it.r]}`; }
function itemDesc(it) {
  const s = itemStats(it), p = [];
  if (s.atk) p.push(`Ataque +${Math.round(s.atk)}`); if (s.hp) p.push(`Vida +${Math.round(s.hp)}`);
  if (s.def) p.push(`Defesa +${Math.round(s.def)}`); if (s.spd) p.push(`Velocidade +${Math.round(s.spd)}`);
  if (s.crit) p.push(`Crítico +${s.crit.toFixed(1)}%`);
  return p.join(' · ');
}
function itemPreco(it) { return Math.round(RAR[it.r].preco * (1 + 0.4 * it.lvl)); }
function itemUpCost(it) { return Math.round(30 * Math.pow(it.lvl + 1, 1.5) * RAR[it.r].mul); }
const ITEM_MAX = 10;

// base: {hp,atk,def,spd,crit}; own: dono do lutador (nível, estrela, itens)
function statsOf(def, own, itens) {
  const k = (1 + tune.lvlGrow * (own.lvl - 1)) * (1 + tune.starGrow * own.star);
  const st = { hp: def.hp * k, atk: def.atk * k, def: def.def * k, spd: def.spd * (1 + (own.lvl - 1) * 0.004), crit: def.crit, alc: def.alc };
  for (const sl of ARQ_SLOTS) {
    const it = own.eq[sl] != null ? itens.find(i => i.uid === own.eq[sl]) : null;
    if (it) { const s = itemStats(it); for (const x in s) st[x] += s[x]; }
  }
  return st;
}
function poderDe(st) { return Math.round(st.hp / 10 + st.atk * 4 + st.def * 3 + (st.spd - 200) * 0.5 + st.crit * 3); }

function gerarRival(i, temporada) {
  const arch = LUT[(i * 5 + 2) % LUT.length];
  const g = GUARDIOES[i] != null;
  const P = Math.round(tune.rivalBase * Math.pow(tune.rivalGrow, i) * Math.pow(tune.seasonMul, temporada) * (g ? 1.06 : 1));
  const baseP = poderDe({ ...arch, spd: arch.spd });
  const s = P / baseP;
  const estilo = g ? ESTILOS[GUARDIOES[i] % 5] : ESTILOS[(i * 3 + 1) % 5];
  const st = { hp: arch.hp * s, atk: arch.atk * s, def: arch.def * s, spd: arch.spd * (1 + Math.min(0.25, (s - 1) * 0.04)), crit: arch.crit + i * 0.3, alc: arch.alc };
  return { idx: i, nome: RIVAIS_NOME[i], arch, estilo, guardiao: g, cap: g ? GUARDIOES[i] : -1, hue: (arch.hue + i * 37) % 360, st, poder: poderDe(st), skills: arch.skills.slice(0, 3) };
}
