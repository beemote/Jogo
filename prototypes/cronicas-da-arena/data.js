// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Dados do jogo: elementos, classes, talentos, itens, mapas ----------------------------------
const ELEM = {
  phys: { nome: 'Físico', cor: '#e8e0d0' }, fire: { nome: 'Fogo', cor: '#ff8a3a' }, ice: { nome: 'Gelo', cor: '#7fd8ff' },
  lightning: { nome: 'Raio', cor: '#ffe45a' }, dark: { nome: 'Trevas', cor: '#c07cff' }, water: { nome: 'Água', cor: '#4aa4ff' },
};
// ícones de habilidade (números do pacote CC0 de ícones), escolhidos por tema
const ICONS = {
  fire: [1, 8, 15, 22, 29, 36, 43, 52, 78, 84, 117, 156, 162, 170, 176], ice: [2, 9, 16, 23, 37, 44, 53, 65, 75, 77, 79, 116, 142, 148, 157],
  lightning: [3, 10, 17, 24, 31, 38, 48, 64, 99, 136], dark: [4, 7, 14, 18, 25, 28, 35, 42, 49, 54, 67, 105, 133, 137, 147, 175],
  water: [6, 30, 32, 45, 51, 92, 93, 111, 124, 139, 155, 161, 166, 119], nature: [5, 12, 19, 26, 34, 47, 96, 98, 128, 160, 174],
  shield: [13, 94, 113, 118, 120, 134, 135, 141], heal: [20, 146, 151, 132, 153, 154], phys: [27, 56, 58, 59, 61, 68, 69, 70, 71, 72, 95, 97, 101, 102, 103, 106, 122, 131, 145, 158, 169, 171, 173, 178],
  buff: [11, 33, 46, 39, 114, 165, 172, 179], arrow: [74, 60, 110, 115, 130, 76], potion: [143, 144, 149, 168],
};
const iconUrl = n => `assets/spell/icon_${n}.webp`;
const pick = (list, i) => list[((i % list.length) + list.length) % list.length];
function hashStr(s) { let h = 7; for (const c of s) h = (h * 31 + c.charCodeAt(0)) | 0; return Math.abs(h); }

// ---- classes jogáveis (poucas habilidades; a árvore de talentos é o que muda a build) --------------
// t: arc | proj | nova | ground | dash | buff | shield | heal ; m = multiplicador do ataque
const CLASSES = {
  vera: { nome: 'Vera', titulo: 'Cavaleira', img: 'battleworn_knight', h: 190, elem: 'phys', hp: 520, atk: 30, def: 18, spd: 120, melee: true,
    desc: 'Guerreira resistente: avança, protege e pune. Boa para qualquer build de linha de frente.',
    skills: [
      { id: 'golpe', nome: 'Golpe de Espada', t: 'arc', m: 1.0, cd: 0.95, r: 120, icon: 'phys:0', desc: 'Ataque básico em arco.' },
      { id: 'escudo', nome: 'Investida do Escudo', t: 'dash', m: 1.7, cd: 7, r: 360, rad: 90, stun: 1, icon: 'shield:0', desc: 'Avança até o alvo e atordoa.' },
      { id: 'brado', nome: 'Brado de Guerra', t: 'buff', atk: 0.25, def: 0.25, dur: 8, cd: 14, icon: 'buff:0', desc: '+25% ataque e defesa por 8s.' },
      { id: 'julga', nome: 'Julgamento', t: 'nova', m: 3.6, cd: 30, r: 230, ult: 1, icon: 'phys:5', desc: 'Explosão enorme ao redor.' }] },
  sylva: { nome: 'Sylva', titulo: 'Arqueira', img: 'forest_archer', h: 190, elem: 'phys', hp: 380, atk: 36, def: 10, spd: 130, range: 430,
    desc: 'Dano à distância. Mantém distância e abate de longe; frágil de perto.',
    skills: [
      { id: 'flecha', nome: 'Flecha', t: 'proj', m: 0.95, cd: 0.7, r: 430, spd: 720, pierce: 0, icon: 'arrow:0', desc: 'Disparo básico.' },
      { id: 'chuva', nome: 'Chuva de Flechas', t: 'ground', m: 2.2, cd: 8, r: 430, rad: 150, icon: 'arrow:2', desc: 'Dano em área no alvo.' },
      { id: 'perf', nome: 'Tiro Perfurante', t: 'proj', m: 2.4, cd: 6, r: 460, spd: 900, pierce: 6, icon: 'arrow:1', desc: 'Atravessa vários inimigos.' },
      { id: 'salva', nome: 'Salva Total', t: 'proj', m: 1.5, cd: 28, r: 460, spd: 760, n: 7, spread: 0.7, ult: 1, icon: 'arrow:3', desc: '7 flechas em leque.' }] },
  mico: { nome: 'Mico', titulo: 'Druida', img: 'mushroom_druid', h: 170, elem: 'water', hp: 400, atk: 34, def: 12, spd: 115, range: 380,
    desc: 'Mago de natureza. Magias em área e cura. Ótimo para virar qualquer elemento.',
    skills: [
      { id: 'orbe', nome: 'Orbe Natural', t: 'proj', m: 1.0, cd: 0.9, r: 380, spd: 520, pierce: 0, icon: 'water:0', desc: 'Orbe mágico básico.' },
      { id: 'espinhos', nome: 'Espinhos Vivos', t: 'ground', m: 2.0, cd: 7, r: 400, rad: 140, icon: 'nature:5', desc: 'Raízes ferem uma área.' },
      { id: 'cura', nome: 'Cura Silvestre', t: 'heal', heal: 0.28, cd: 16, icon: 'heal:0', desc: 'Cura 28% da vida.' },
      { id: 'furacao', nome: 'Furacão Selvagem', t: 'nova', m: 3.3, cd: 30, r: 260, ult: 1, icon: 'water:2', desc: 'Vendaval em volta.' }] },
  valdemar: { nome: 'Valdemar', titulo: 'Conde Sombrio', img: 'noble_vampire', h: 190, elem: 'dark', hp: 420, atk: 35, def: 11, spd: 125, range: 360,
    desc: 'Feiticeiro de sangue. Dano alto e roubo de vida; mais forte com Trevas.',
    skills: [
      { id: 'raio', nome: 'Raio Sombrio', t: 'proj', m: 1.0, cd: 0.8, r: 360, spd: 640, pierce: 0, icon: 'dark:0', desc: 'Projétil sombrio.' },
      { id: 'orbe', nome: 'Orbe Abissal', t: 'proj', m: 2.2, cd: 6, r: 400, spd: 480, pierce: 3, icon: 'dark:6', desc: 'Orbe lento que atravessa.' },
      { id: 'pacto', nome: 'Pacto de Sangue', t: 'nova', m: 1.8, cd: 10, r: 170, heal: 0.08, icon: 'dark:2', desc: 'Dano em volta e cura um pouco.' },
      { id: 'noite', nome: 'Noite Eterna', t: 'nova', m: 3.8, cd: 32, r: 290, ult: 1, icon: 'dark:12', desc: 'A escuridão engole tudo.' }] },
  tork: { nome: 'Tork', titulo: 'Mestre Forjador', img: 'stout_dwarf', h: 170, elem: 'fire', hp: 600, atk: 28, def: 22, spd: 100, melee: true,
    desc: 'Anão tanque de martelo. Lento, mas aguenta tudo e esmaga em área.',
    skills: [
      { id: 'martelo', nome: 'Martelada', t: 'arc', m: 1.15, cd: 1.15, r: 115, icon: 'fire:3', desc: 'Pancada pesada em arco.' },
      { id: 'sismica', nome: 'Martelada Sísmica', t: 'nova', m: 2.2, cd: 8, r: 190, stun: 1, icon: 'fire:6', desc: 'Abala o chão em volta.' },
      { id: 'forja', nome: 'Escudo de Forja', t: 'shield', shield: 0.3, def: 0.2, dur: 10, cd: 14, icon: 'shield:2', desc: 'Escudo de 30% da vida.' },
      { id: 'fornalha', nome: 'Fornalha', t: 'ground', m: 3.6, cd: 30, r: 330, rad: 250, ult: 1, icon: 'fire:9', desc: 'Erupção gigante no alvo.' }] },
  gorak: { nome: 'Gorak', titulo: 'Bárbaro Lobo', img: 'wolf_barbarian', h: 195, elem: 'phys', hp: 480, atk: 33, def: 15, spd: 135, melee: true,
    desc: 'Combatente veloz e agressivo. Salta nos inimigos e cresce com ataque rápido.',
    skills: [
      { id: 'machado', nome: 'Machado Selvagem', t: 'arc', m: 1.05, cd: 0.8, r: 125, icon: 'phys:8', desc: 'Golpes rápidos de machado.' },
      { id: 'salto', nome: 'Salto Selvagem', t: 'dash', m: 2.0, cd: 7, r: 380, rad: 110, icon: 'phys:10', desc: 'Salta e esmaga no alvo.' },
      { id: 'furia', nome: 'Fúria da Alcateia', t: 'buff', atk: 0.4, spdA: 0.3, dur: 8, cd: 15, icon: 'buff:3', desc: '+40% ataque e velocidade de ataque.' },
      { id: 'rugido', nome: 'Rugido Mortal', t: 'nova', m: 3.4, cd: 28, r: 250, ult: 1, icon: 'phys:14', desc: 'Rugido devastador.' }] },
};
const CLASS_IDS = Object.keys(CLASSES);
// personagens extras (só arte): usados como bosses e adversários de PVP
const EXTRA_CHARS = { clockwork_owl: 'Coruja Mecânica', deepsea_knight: 'Cavaleiro Abissal', frog_paladin: 'Paladino Rã', gnome_merchant: 'Gnomo Alquimista', monster_hunter: 'Caçador de Monstros', mouse_knight: 'Cavaleiro Rato', pirate_crab: 'Capitão Caranguejo', ragdoll_warriro: 'Guerreiro Vudu', samurai_cat: 'Gato Samurai', turtle_monk: 'Monge Tartaruga' };
const CHAR_ASPECT = { battleworn_knight: 339 / 520, clockwork_owl: 415 / 520, deepsea_knight: 498 / 520, forest_archer: 289 / 520, frog_paladin: 480 / 520, gnome_merchant: 378 / 520, monster_hunter: 268 / 520, mouse_knight: 469 / 520, mushroom_druid: 463 / 520, noble_vampire: 339 / 520, pirate_crab: 513 / 520, ragdoll_warriro: 464 / 520, samurai_cat: 415 / 520, stout_dwarf: 431 / 520, turtle_monk: 440 / 520, wolf_barbarian: 460 / 520 };

// ---- árvore de talentos: uma teia gigante (9 ramos + híbridos + nós de classe) --------------------------
const BR = [ // ordem ao redor do círculo
  { id: 'fire', nome: 'Fogo', cor: '#ff7a2a', el: 'fire' }, { id: 'atk', nome: 'Ataque', cor: '#ff4a5a' }, { id: 'lightning', nome: 'Raio', cor: '#ffe14a', el: 'lightning' },
  { id: 'debuff', nome: 'Debuff', cor: '#b0e04a' }, { id: 'ice', nome: 'Gelo', cor: '#6fd0ff', el: 'ice' }, { id: 'def', nome: 'Defesa', cor: '#4ad0b0' },
  { id: 'water', nome: 'Água', cor: '#3f8bff', el: 'water' }, { id: 'tank', nome: 'Tanque', cor: '#c8a050' }, { id: 'dark', nome: 'Trevas', cor: '#b06bff', el: 'dark' },
];
// cada ramo: nós menores (min), notáveis (not) e a pedra-chave (key). Efeitos em chaves somadas.
const BR_DEF = {
  fire: { min: [['Brasa Viva', { dmgFire: 6 }], ['Chama Ágil', { burnChance: 8 }], ['Calor Crescente', { burnDps: 14 }], ['Cinzas', { dmgFire: 5, burnChance: 4 }]],
    not: [['Pira Ardente', { dmgFire: 15, burnChance: 15 }], ['Calor Intenso', { burnDps: 40, burnTime: 1 }]], key: ['Alma de Magma', { convert: 'fire', dmgFire: 20, burnExplode: 1 }, 'Todas as suas habilidades viram Fogo. Inimigos queimando explodem ao morrer.'] },
  ice: { min: [['Geada', { dmgIce: 6 }], ['Brisa Fria', { chillChance: 9 }], ['Pele de Neve', { chillPower: 8 }], ['Cristal', { dmgIce: 5, chillChance: 4 }]],
    not: [['Geada Eterna', { freezeChance: 12 }], ['Cristalização', { dmgIce: 15, frozenVuln: 20 }]], key: ['Zero Absoluto', { convert: 'ice', freezeChance: 15, shatter: 1 }, 'Todas as habilidades viram Gelo. Congelados estilhaçam ao morrer, ferindo os vizinhos.'] },
  lightning: { min: [['Faísca', { dmgLit: 6 }], ['Condutor', { chainChance: 8 }], ['Choque', { stunChance: 5 }], ['Carga Estática', { atkSpd: 3, dmgLit: 3 }]],
    not: [['Cadeia Voltaica', { chain: 2 }], ['Sobrecarga', { dmgLit: 15, stunChance: 10 }]], key: ['Tempestade Viva', { convert: 'lightning', chain: 3, chainDmg: 20 }, 'Todas as habilidades viram Raio. O raio salta por 3 inimigos a mais.'] },
  dark: { min: [['Sombra', { dmgDark: 6 }], ['Sede', { lifesteal: 2 }], ['Mau Agouro', { curse: 6 }], ['Véu Negro', { dmgDark: 4, lifesteal: 1 }]],
    not: [['Sede Sombria', { lifesteal: 6 }], ['Maldição Profunda', { curse: 15 }]], key: ['Pacto Sombrio', { convert: 'dark', hpPct: -20, dmgAll: 35, lifesteal: 6 }, 'Todas as habilidades viram Trevas. -20% de vida, +35% de dano e roubo de vida.'] },
  water: { min: [['Gota', { dmgWater: 6 }], ['Empurrão', { knock: 10 }], ['Fluxo', { regen: 0.4 }], ['Torrente', { cdr: 3 }]],
    not: [['Maré Alta', { regen: 1.4 }], ['Correnteza', { knock: 30, dmgWater: 12 }]], key: ['Maré Viva', { convert: 'water', regen: 2.5, healOnKill: 3, cdr: 10 }, 'Todas as habilidades viram Água. Cura constante e ao abater inimigos.'] },
  atk: { min: [['Força', { atkPct: 5 }], ['Precisão', { crit: 3 }], ['Golpe Duro', { critDmg: 10 }], ['Ritmo', { atkSpd: 4 }]],
    not: [['Golpe Letal', { crit: 8, critDmg: 25 }], ['Frenesi', { atkSpd: 15 }]], key: ['Fúria Cega', { atkSpd: 40, atkPct: 15, defPct: -20 }, '+40% velocidade de ataque e +15% ataque, mas -20% defesa.'] },
  tank: { min: [['Vigor', { hpPct: 6 }], ['Couraça', { defPct: 6 }], ['Espinhos', { thorns: 3 }], ['Fôlego', { regen: 0.3 }]],
    not: [['Pele de Ferro', { defPct: 20, hpPct: 8 }], ['Escudo Espinhoso', { thorns: 15 }]], key: ['Fortaleza', { dmgTaken: -25, thorns: 20, hpPct: 20 }, '-25% de dano recebido, +20% de vida e reflete dano.'] },
  def: { min: [['Reflexo', { dodge: 3 }], ['Guarda', { dmgTaken: -2.5 }], ['Barreira', { shieldCast: 3 }], ['Passo Leve', { moveSpd: 3 }]],
    not: [['Esquiva Fluida', { dodge: 10 }], ['Véu Protetor', { shieldCast: 8 }]], key: ['Barreira Eterna', { shieldRegen: 25, dmgTaken: -10 }, 'Um escudo de 25% da vida se renova a cada 8s.'] },
  debuff: { min: [['Peçonha', { slowHit: 5 }], ['Ponto Fraco', { vuln: 4 }], ['Desgaste', { weaken: 4 }], ['Alcance', { aoe: 4 }]],
    not: [['Marca da Presa', { vuln: 12 }], ['Enfraquecer', { weaken: 15 }]], key: ['Marcado para Morrer', { vuln: 20, markSpread: 1 }, 'Inimigos marcados recebem +20% de dano e passam a marca ao morrer.'] },
};
const CLASS_NODES = {
  vera: [['Égide Radiante', { dmgTaken: -15, thorns: 10, defPct: 10 }, 'Proteção divina: menos dano e reflexo.'], ['Cruzada', { atkPct: 20, cdr: 10 }, 'Ofensiva sagrada: ataque e recargas.']],
  sylva: [['Olho de Falcão', { crit: 15, projPierce: 1, projRange: 20 }, 'Mira perfeita e flechas que atravessam.'], ['Chuva Perpétua', { groundDmg: 30, aoe: 25 }, 'Áreas maiores e mais fortes.']],
  mico: [['Seiva Vital', { regen: 1.2, healPower: 40 }, 'Cura e regeneração muito maiores.'], ['Natureza Furiosa', { groundDmg: 25, dmgAll: 15 }, 'Magias de área furiosas.']],
  valdemar: [['Sangue Antigo', { lifesteal: 8, dmgAll: 15 }, 'Mais roubo de vida e dano.'], ['Névoa Noturna', { dodge: 15, dmgDark: 15 }, 'Esquiva e Trevas reforçadas.']],
  tork: [['Martelo Rúnico', { novaDmg: 30, aoe: 15 }, 'Explosões em volta bem mais fortes.'], ['Pele de Pedra', { defPct: 30, hpPct: 10 }, 'Quase indestrutível.']],
  gorak: [['Sede de Sangue', { lifesteal: 5, atkSpd: 15 }, 'Mais velocidade e roubo de vida.'], ['Alfa da Alcateia', { atkPct: 20, hpPct: 10 }, 'Ataque e vida de líder.']],
};
function buildTalents() {
  const nodes = {}, edges = {}; let n = 0;
  const add = (id, o) => { nodes[id] = Object.assign({ id, nb: [] }, o); edges[id] = edges[id] || []; return nodes[id]; };
  const link = (a, b) => { if (!edges[a].includes(b)) edges[a].push(b); if (!edges[b].includes(a)) edges[b].push(a); };
  add('hub', { x: 0, y: 0, nome: 'Origem', tipo: 'hub', fx: {}, cor: '#ffe9a8', branch: 'hub' });
  const step = 360 / BR.length, ring = {};
  BR.forEach((br, bi) => {
    const def = BR_DEF[br.id], ang = (-90 + bi * step) * Math.PI / 180, ca = Math.cos(ang), sa = Math.sin(ang);
    const P = (r, off = 0) => ({ x: ca * r - sa * off, y: sa * r + ca * off }); let prev = 'hub', mi = 0, ni = 0; ring[br.id] = [];
    for (let k = 0; k < 9; k++) {
      const r = 150 + k * 92, id = `${br.id}_${k}`; let o;
      if (k === 8) o = { tipo: 'key', nome: def.key[0], fx: def.key[1], desc: def.key[2] };
      else if (k === 3 || k === 6) { const t = def.not[ni++ % def.not.length]; o = { tipo: 'not', nome: t[0], fx: t[1] }; }
      else { const t = def.min[mi++ % def.min.length]; o = { tipo: 'min', nome: t[0], fx: t[1] }; }
      add(id, Object.assign(o, P(r), { branch: br.id, cor: br.cor, k })); link(prev, id); prev = id; ring[br.id].push(id);
    }
    // braços laterais (dois por ramo), partindo dos nós 2 e 4
    [[2, -1], [4, 1]].forEach(([from, side], ai) => {
      let pv = `${br.id}_${from}`;
      for (let j = 1; j <= 3; j++) {
        const r = 150 + from * 92 + j * 70, id = `${br.id}_a${ai}_${j}`; let o;
        if (j === 3) { const t = def.not[(ai + 1) % def.not.length]; o = { tipo: 'not', nome: t[0] + ' II', fx: Object.fromEntries(Object.entries(t[1]).map(([k, v]) => [k, Math.round(v * 0.8 * 10) / 10])) }; }
        else { const t = def.min[(mi++ + ai) % def.min.length]; o = { tipo: 'min', nome: t[0], fx: t[1] }; }
        add(id, Object.assign(o, P(r, side * (60 + j * 34)), { branch: br.id, cor: br.cor, k: from })); link(pv, id); pv = id;
      }
    });
  });
  // híbridos: ligam o nó 4 de ramos vizinhos por dois nós de mistura
  BR.forEach((br, bi) => {
    const nx = BR[(bi + 1) % BR.length], a = nodes[`${br.id}_4`], b = nodes[`${nx.id}_4`];
    const fa = nodes[`${br.id}_1`].fx, fb = nodes[`${nx.id}_1`].fx; let prev = a.id;
    [0.35, 0.65].forEach((t, i) => {
      const id = `hy_${br.id}_${nx.id}_${i}`, mid = { x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t }, mag = Math.hypot(mid.x, mid.y), push = 1.12;
      const fx = {}; for (const [k, v] of Object.entries(i ? fb : fa)) fx[k] = Math.round(v * 0.75 * 10) / 10;
      add(id, { tipo: 'hyb', nome: i ? `${nx.nome}+${br.nome}` : `${br.nome}+${nx.nome}`, fx, x: mid.x * push, y: mid.y * push, branch: 'hyb', cor: '#d8d0f0' }); link(prev, id); prev = id;
    }); link(prev, b.id);
  });
  // nós de classe, perto do centro
  CLASS_IDS.forEach(c => CLASS_NODES[c].forEach((t, i) => { const id = `cls_${c}_${i}`; add(id, { tipo: 'cls', nome: t[0], fx: t[1], desc: t[2], cls: c, x: (i ? 1 : -1) * 78, y: 0, branch: 'cls', cor: '#ffd36a' }); link('hub', id); }));
  for (const id in nodes) nodes[id].nb = edges[id];
  return nodes;
}
const TAL = buildTalents();
const TAL_IDS = Object.keys(TAL);
const FX_LABEL = {
  dmgAll: ['Dano', '%'], dmgFire: ['Dano de Fogo', '%'], dmgIce: ['Dano de Gelo', '%'], dmgLit: ['Dano de Raio', '%'], dmgDark: ['Dano de Trevas', '%'], dmgWater: ['Dano de Água', '%'],
  burnChance: ['Chance de queimar', '%'], burnDps: ['Dano da queimadura', '%'], burnTime: ['Duração da queimadura', 's'], chillChance: ['Chance de resfriar', '%'], chillPower: ['Lentidão do gelo', '%'],
  freezeChance: ['Chance de congelar', '%'], frozenVuln: ['Dano extra em congelados', '%'], chain: ['Saltos do raio', ''], chainChance: ['Chance de salto do raio', '%'], chainDmg: ['Dano dos saltos', '%'], stunChance: ['Chance de atordoar', '%'],
  lifesteal: ['Roubo de vida', '%'], curse: ['Maldição (dano extra no alvo)', '%'], knock: ['Empurrão', '%'], regen: ['Regeneração (vida/s)', '%'], cdr: ['Recarga', '%'], healOnKill: ['Cura ao abater', '%'], healPower: ['Poder de cura', '%'],
  atkPct: ['Ataque', '%'], crit: ['Chance crítica', '%'], critDmg: ['Dano crítico', '%'], atkSpd: ['Velocidade de ataque', '%'], hpPct: ['Vida', '%'], defPct: ['Defesa', '%'], thorns: ['Reflexo de dano', '%'],
  dodge: ['Esquiva', '%'], dmgTaken: ['Dano recebido', '%'], shieldCast: ['Escudo ao usar habilidade', '% vida'], shieldRegen: ['Escudo periódico', '% vida'], moveSpd: ['Velocidade de movimento', '%'],
  slowHit: ['Lentidão ao acertar', '%'], vuln: ['Dano extra em alvos marcados', '%'], weaken: ['Inimigos causam menos dano', '%'], aoe: ['Área das habilidades', '%'], novaDmg: ['Dano das explosões', '%'], groundDmg: ['Dano das magias de área', '%'], projPierce: ['Perfuração extra', ''], projRange: ['Alcance dos projéteis', '%'],
};
function fxText(fx) {
  const out = [];
  for (const [k, v] of Object.entries(fx)) {
    if (k === 'convert') { out.push(`Habilidades viram ${ELEM[v].nome}`); continue; }
    if (k === 'burnExplode') { out.push('Queimados explodem ao morrer'); continue; } if (k === 'shatter') { out.push('Congelados estilhaçam'); continue; } if (k === 'markSpread') { out.push('A marca passa ao morrer'); continue; }
    const l = FX_LABEL[k]; if (l) out.push(`${v > 0 && k !== 'dmgTaken' ? '+' : ''}${v}${l[1] === '%' || l[1] === '% vida' ? '%' : l[1]} ${l[0]}`);
  }
  return out;
}

// ---- itens ----------------------------------------------------------------------------------------------
const SLOTS = [
  { id: 'arma', nome: 'Arma', inv: 'sword' }, { id: 'elmo', nome: 'Elmo', inv: 'helmet' }, { id: 'armadura', nome: 'Armadura', inv: 'armour' },
  { id: 'botas', nome: 'Botas', inv: 'boot' }, { id: 'anel', nome: 'Anel', inv: 'ring' }, { id: 'amuleto', nome: 'Amuleto', inv: 'scroll' },
];
const RAR = [{ nome: 'Comum', cor: '#bdb8aa', mul: 1 }, { nome: 'Incomum', cor: '#6fd36f', mul: 1.35 }, { nome: 'Raro', cor: '#5aa7ff', mul: 1.8 }, { nome: 'Épico', cor: '#c07bff', mul: 2.5 }, { nome: 'Lendário', cor: '#ffb43a', mul: 3.4 }];
const BASE_STAT = { arma: ['atk', 6], elmo: ['def', 3, 'hp', 30], armadura: ['hp', 70, 'def', 4], botas: ['moveSpd', 2, 'def', 2], anel: ['crit', 2, 'atk', 2], amuleto: ['dmgAll', 3, 'hp', 25] };
const AFFIXES = [
  ['atkPct', 'Ataque', 4, 12], ['hpPct', 'Vida', 4, 12], ['defPct', 'Defesa', 4, 12], ['crit', 'Chance crítica', 2, 6], ['critDmg', 'Dano crítico', 8, 24], ['atkSpd', 'Vel. de ataque', 3, 9],
  ['cdr', 'Recarga', 3, 9], ['lifesteal', 'Roubo de vida', 1, 4], ['regen', 'Regeneração', 0.2, 0.8], ['dodge', 'Esquiva', 2, 6], ['dmgFire', 'Dano de Fogo', 5, 15], ['dmgIce', 'Dano de Gelo', 5, 15],
  ['dmgLit', 'Dano de Raio', 5, 15], ['dmgDark', 'Dano de Trevas', 5, 15], ['dmgWater', 'Dano de Água', 5, 15], ['thorns', 'Reflexo', 3, 9], ['moveSpd', 'Vel. de movimento', 3, 9],
];
const ITEM_NAMES = { arma: ['Lâmina', 'Cajado', 'Machado', 'Martelo', 'Arco'], elmo: ['Elmo', 'Capuz', 'Coroa'], armadura: ['Couraça', 'Manto', 'Túnica'], botas: ['Botas', 'Sandálias', 'Grevas'], anel: ['Anel', 'Aliança', 'Sinete'], amuleto: ['Amuleto', 'Talismã', 'Relicário'] };
const ITEM_MATS = ['do Iniciante', 'de Ferro', 'de Prata', 'de Ônix', 'da Aurora'];
const MATS = {
  ferro: { nome: 'Minério de Ferro', inv: 'cube' }, couro: { nome: 'Couro Curtido', inv: 'leaf' }, essencia: { nome: 'Essência Arcana', inv: 'scroll' }, cristal: { nome: 'Cristal Raro', inv: 'mana_potion' },
};

// ---- mapas, biomas e monstros -------------------------------------------------------------------------------
const BIOMES = [
  { id: 'floresta', nome: 'Floresta Sombria', tex: 'grass', tint: 'none', sky: ['#0f2a22', '#1f4a38'], fog: '#79d6a0', weak: 'fire', res: 'water', fx: 'fireflies', prop: ['torch_stand', 'barrel', 'urn'], tip: 'Criaturas de seiva: fracas ao Fogo, resistentes à Água.' },
  { id: 'tundra', nome: 'Tundra Gélida', tex: 'snow', tint: 'none', sky: ['#14243c', '#35557c'], fog: '#bfe6ff', weak: 'fire', res: 'ice', fx: 'snow', prop: ['torch_stand', 'crate_intact', 'urn'], tip: 'Seres do gelo: fracos ao Fogo, imunes ao Gelo.' },
  { id: 'deserto', nome: 'Deserto Rubro', tex: 'dirt', tint: 'sepia(0.9) saturate(1.6) hue-rotate(-8deg) brightness(1.15)', sky: ['#3b1d12', '#a05a28'], fog: '#ffcf8a', weak: 'water', res: 'fire', fx: 'dust', prop: ['torch_stand', 'barrel', 'crate_damaged'], tip: 'Calor seco: fraco à Água, resistente ao Fogo.' },
  { id: 'cripta', nome: 'Cripta Maldita', tex: 'dirt', tint: 'saturate(0.6) hue-rotate(230deg) brightness(0.7)', sky: ['#120a24', '#2c1850'], fog: '#b58cff', weak: 'lightning', res: 'dark', fx: 'wisps', prop: ['torch_stand', 'urn', 'stone_well'], tip: 'Mortos-vivos: fracos ao Raio, resistentes às Trevas.' },
  { id: 'vulcao', nome: 'Vulcão Ardente', tex: 'dirt', tint: 'sepia(1) saturate(3) hue-rotate(-30deg) brightness(0.65)', sky: ['#260a06', '#6a2210'], fog: '#ff7a3a', weak: 'ice', res: 'fire', fx: 'embers', prop: ['torch_stand', 'urn', 'pot'], tip: 'Magma vivo: fraco ao Gelo, imune ao Fogo.' },
];
// monstros base (arte do pacote) e variações por bioma
const MONSTER_KINDS = [
  { id: 'slime', img: 'slime', h: 78, hp: 1.0, atk: 0.8, spd: 70, range: 46, melee: true, nomes: ['Gosma Verde', 'Gosma Gelada', 'Gosma de Areia', 'Gosma Arcana', 'Gosma de Lava'] },
  { id: 'skel', img: 'skeleton', h: 120, hp: 1.1, atk: 1.0, spd: 80, range: 54, melee: true, nomes: ['Esqueleto Musgoso', 'Esqueleto Gélido', 'Múmia Rubra', 'Esqueleto Sombrio', 'Esqueleto de Magma'] },
  { id: 'bat', img: 'bat', h: 78, hp: 0.6, atk: 0.9, spd: 130, range: 44, melee: true, fly: true, nomes: ['Morcego da Mata', 'Morcego de Gelo', 'Morcego Rubro', 'Morcego Vampírico', 'Morcego de Brasa'] },
];
const BIOME_FILTER = ['none', 'hue-rotate(170deg) saturate(0.9) brightness(1.1)', 'sepia(1) saturate(2.4) hue-rotate(-5deg)', 'hue-rotate(250deg) saturate(1.1) brightness(0.85)', 'hue-rotate(-60deg) saturate(2) brightness(1.0)'];
const BOSSES = [
  { id: 'b0', nome: 'Paladino Rã, Rei do Pântano', img: 'frog_paladin', h: 250, hp: 1, atk: 1, filter: 'none', elem: 'water', skill: 'summon', tip: 'Invoca gosmas. Dano em área ajuda.' },
  { id: 'b1', nome: 'Cavaleiro Abissal Congelado', img: 'deepsea_knight', h: 260, hp: 1.15, atk: 1, filter: 'hue-rotate(40deg) saturate(0.8) brightness(1.15)', elem: 'ice', skill: 'frost', tip: 'Congela quem fica perto. Mantenha distância.' },
  { id: 'b2', nome: 'Capitão Caranguejo das Dunas', img: 'pirate_crab', h: 240, hp: 1.3, atk: 1.05, filter: 'sepia(0.5) saturate(1.5)', elem: 'fire', skill: 'slam', tip: 'Pancadas em área. Escudos e esquiva ajudam.' },
  { id: 'b3', nome: 'Guerreiro Vudu, Senhor dos Ecos', img: 'ragdoll_warriro', h: 250, hp: 1.45, atk: 1.1, filter: 'hue-rotate(240deg) saturate(1.2) brightness(0.9)', elem: 'dark', skill: 'curse', tip: 'Amaldiçoa o herói. Cure e resista.' },
  { id: 'b4', nome: 'Ronin das Cinzas', img: 'samurai_cat', h: 260, hp: 1.7, atk: 1.2, filter: 'hue-rotate(-40deg) saturate(1.8) brightness(0.85)', elem: 'fire', skill: 'dash', tip: 'Investidas rápidas. Gelo e controle vencem.' },
];
const STAGES = [];
BIOMES.forEach((b, bi) => { for (let s = 0; s < 5; s++) STAGES.push({ idx: bi * 5 + s, biome: bi, n: s + 1, boss: s === 4, nome: `${b.nome} ${s + 1}${s === 4 ? ' (Boss)' : ''}` }); });

// ---- PVP: adversários com builds prontas (arquétipo = elemento + papel) ------------------------------------------
const PVP_NAMES = ['Ravena_BR', 'ThorX', 'LadyZ', 'DarkLegion', 'Fabricio', 'Neve77', 'Cassio', 'Mirella', 'Zeca', 'Ônix', 'Sakura', 'Tigrão', 'Bia', 'Draven', 'Luna'];
const PVP_ARCH = [['fire', 'atk'], ['ice', 'debuff'], ['lightning', 'atk'], ['dark', 'tank'], ['water', 'def'], ['fire', 'tank'], ['ice', 'def'], ['lightning', 'debuff'], ['dark', 'atk'], ['water', 'debuff']];
