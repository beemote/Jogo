// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Lógica do jogo: progresso, talentos, itens, fases, chefes e PVP -----------------------------------------------
const SAVE_KEY = 'cronicas-da-arena-v1';
const MAXLV = 60, INV_MAX = 30, BUILD_SLOTS = 3;
let P, A = null, G = { toast: [], chat: [], dead: 0, bossFails: 0, pvp: null, banner: null, acc: 0 };

// ---- sequência de uma build automática (cada nó fica ligado ao anterior) -------------------------------------------
function autoSeq(cls, elem, role) {
  const trunk = b => [0, 1, 2, 3, 4, 5, 6, 7, 8].map(k => `${b}_${k}`), arms = b => [1, 2, 3].map(j => `${b}_a0_${j}`).concat([1, 2, 3].map(j => `${b}_a1_${j}`));
  const E = trunk(elem), R = trunk(role), seq = [`cls_${cls}_0`];
  let e = 0, r = 0; while (e < 9 || r < 9) { for (let i = 0; i < 2 && e < 9; i++) seq.push(E[e++]); if (r < 9) seq.push(R[r++]); }
  seq.push(`cls_${cls}_1`); seq.push(...arms(elem), ...arms(role));
  for (const h of TAL_IDS) if (h.startsWith('hy_') && (h.includes(elem) || h.includes(role))) seq.push(h);
  return seq.filter(id => TAL[id]);
}
function autoBuild(cls, elem, role, pts) { return autoSeq(cls, elem, role).slice(0, Math.max(0, pts)); }
function isConnected(set) { // todos os nós alocados alcançam a Origem?
  const s = new Set(set), seen = new Set(['hub']), q = ['hub'];
  while (q.length) { const id = q.pop(); for (const n of TAL[id].nb) if (s.has(n) && !seen.has(n)) { seen.add(n); q.push(n); } }
  return set.every(id => seen.has(id));
}
function totalPts(lvl, maxStage) { return tune.talentPtsBase + (lvl - 1) * tune.talentPtsLvl + maxStage * tune.talentPtsStage; }

// ---- itens ------------------------------------------------------------------------------------------------------
let ITEM_ID = 1;
function genItem(ilvl, rbias = 0, slot) {
  slot = slot || pick(SLOTS, Math.floor(rng() * SLOTS.length)).id;
  const roll = rng() + rbias * 0.06; let r = roll > 0.985 ? 4 : roll > 0.93 ? 3 : roll > 0.78 ? 2 : roll > 0.5 ? 1 : 0; r = Math.min(4, Math.max(0, r + (rbias >= 1 ? 1 : 0)));
  const aff = [], pool = AFFIXES.slice(); for (let i = 0; i < r + (r > 0 ? 0 : 0); i++) { const a = pool.splice(Math.floor(rng() * pool.length), 1)[0]; aff.push({ k: a[0], l: a[1], v: Math.round((a[2] + (a[3] - a[2]) * rng()) * (1 + ilvl * 0.025) * 10) / 10 }); }
  return { id: ITEM_ID++, slot, r, ilvl, up: 0, aff, name: `${pick(ITEM_NAMES[slot], Math.floor(rng() * 9))} ${ITEM_MATS[Math.min(4, Math.floor(ilvl / 6))]}` };
}
const SLOT_INV = Object.fromEntries(SLOTS.map(s => [s.id, s.inv]));
const itemIcon = it => `assets/inv/${SLOT_INV[it.slot]}.png`;
function itemLines(it) { const fx = itemFx(it), out = []; for (const [k, v] of Object.entries(fx)) { const l = FX_LABEL[k]; if (l) out.push(`+${Math.round(v * 10) / 10}${l[1].startsWith('%') ? '%' : l[1]} ${l[0]}`); else if (k === 'atk' || k === 'hp' || k === 'def') out.push(`+${Math.round(v)} ${({ atk: 'Ataque', hp: 'Vida', def: 'Defesa' })[k]}`); } return out; }
function itemValue(it) { return Math.round(tune.goldBase * Math.pow(tune.goldGrow, it.ilvl) * (1 + it.r * 1.5) * 2); }

// ---- herói atual -------------------------------------------------------------------------------------------------
const H = () => P.h[P.cur];
const activeBuild = h => (G.pvp && G.pvp.lock && h === H()) ? G.pvp.lock : h.builds[h.sel];
function eqList(h) { return SLOTS.map(s => h.eq[s.id]).filter(Boolean); }
function statsOf(cls, h) { return heroStats(cls, h.lvl, activeBuild(h), eqList(h)); }
function freePts(h = H()) { return totalPts(h.lvl, P.maxStage) - h.builds[h.sel].length; }
function xpNeed(lvl) { return Math.round(tune.xpBase * Math.pow(tune.xpGrow, lvl - 1)); }
function newHeroState(cls) {
  const C = CLASSES[cls], h = { lvl: 1, xp: 0, eq: {}, builds: [[], [], []], sel: 0, auto: [true, false, false], plan: [[C.elem === 'phys' ? 'fire' : C.elem, 'atk'], ['ice', 'def'], ['lightning', 'debuff']] };
  h.builds[0] = autoBuild(cls, h.plan[0][0], h.plan[0][1], totalPts(1, 0));
  return h;
}
function newSave() {
  const P0 = { v: 1, cur: 'vera', h: {}, gold: 80, mats: { ferro: 6, couro: 4, essencia: 2, cristal: 0 }, inv: [], stage: 0, maxStage: 0, kills: 0, rating: 1000, wins: 0, losses: 0, run: false, autoAdv: true, autoBoss: true, autoEquip: true, autoTal: true, speed: 1, seen: {} };
  for (const c of CLASS_IDS) P0.h[c] = newHeroState(c);
  seed = Number(new URLSearchParams(location.search).get('seed')) || CONFIG.seed.value || 1;
  for (const c of CLASS_IDS) { const w = genItem(1, 0, 'arma'); w.r = 0; w.aff = []; P0.h[c].eq.arma = w; }
  return P0;
}
function save() { try { localStorage.setItem(SAVE_KEY, JSON.stringify(P)); } catch (e) { } }
function load() { try { if (/[?&]fresh=1/.test(location.search)) return null; const s = JSON.parse(localStorage.getItem(SAVE_KEY)); return s && s.v === 1 ? s : null; } catch (e) { return null; } }
function resetSave() { try { localStorage.removeItem(SAVE_KEY); } catch (e) { } P = newSave(); startStage(0); }

// ---- mensagens e chat ------------------------------------------------------------------------------------------------
function say(ch, who, txt, col) { G.chat.push({ ch, who, txt, col: col || '#d8d0f0', t: Date.now() }); if (G.chat.length > 60) G.chat.shift(); G.chatDirty = true; }
function toast(txt, col) { G.toast.push({ txt, col: col || '#ffe9a8', t: 0 }); if (G.toast.length > 4) G.toast.shift(); }
function banner(txt, sub, col) { G.banner = { txt, sub, col: col || '#ffe9a8', t: 0 }; }
const FAKE = ['Ravena_BR: alguém pra boss da cripta?', 'ThorX: build de gelo tankando o Vulcão, funciona!', 'LadyZ: dropei lendário na tundra', 'DarkLegion: PVP aberto, quem topa?', 'Fabricio: troquei pra raio e a cripta ficou fácil', 'Neve77: quem tem Maré Viva? vale a pena?', 'Mirella: gelo congela o Ronin certinho'];
const FAKEG = ['[Guilda] Cassio: reunião de guilda hoje 20h', '[Guilda] Sakura: guerra de guilda no sábado', '[Guilda] Zeca: doei cristais pro cofre'];

// ---- fases --------------------------------------------------------------------------------------------------------------
const biomeOf = () => A ? (A.mode === 'pvp' ? G.pvp.biome : STAGES[A.stage].biome) : 0;
function startStage(idx, opts = {}) {
  idx = clamp(idx, 0, Math.min(STAGES.length - 1, P.maxStage));
  P.stage = idx; G.pvp = null; const st = STAGES[idx];
  A = newArena(st.boss ? 'boss' : 'stage', idx); A.kills = 0; A.spawned = 0; A.biome = st.biome;
  const h = mkHero(P.cur, statsOf(P.cur, H()), 0, ARENA.cx - 180, ARENA.cy + 20); h.name = CLASSES[P.cur].nome; A.units.push(h); A.hero = h;
  if (st.boss) { A.units.push(mkBoss(st.biome, idx)); banner(BOSSES[st.biome].nome, 'CHEFE · ' + BOSSES[st.biome].tip, '#ff8a7a'); }
  else banner(st.nome, BIOMES[st.biome].tip, '#ffe9a8');
  G.dead = 0; say('geral', 'Sistema', `Você entrou em ${st.nome}.`, '#9fd0ff'); save();
}
function refreshHero() { // recalcula atributos sem reiniciar a luta
  if (!A || !A.hero) return; const u = A.hero, s = statsOf(u.cls, P.h[u.cls]), f = u.hp / u.hpMax;
  Object.assign(u, { hpMax: s.hp, hp: Math.max(1, s.hp * f), atk: s.atk, def: s.def, crit: s.crit, spd: s.spd, m: s.m, elem: s.elem, power: s.power });
}
function heroPower() { return statsOf(P.cur, H()).power; }
function stageTarget() { const st = STAGES[P.stage]; return st.boss ? 1 : tune.killsPerStage; }
function addXp(n) {
  const h = H(); if (h.lvl >= MAXLV) return; h.xp += n;
  while (h.lvl < MAXLV && h.xp >= xpNeed(h.lvl)) { h.xp -= xpNeed(h.lvl); h.lvl++; toast(`NÍVEL ${h.lvl}!  +${tune.talentPtsLvl} ponto(s) de talento`, '#ffe14a'); say('geral', 'Sistema', `${CLASSES[P.cur].nome} chegou ao nível ${h.lvl}!`, '#ffe14a'); G.ding = 1; autoSpend(); refreshHero(); if (A && A.hero) { A.hero.hp = A.hero.hpMax; fx(A, { type: 'aura', u: A.hero, c: '#ffe14a', life: 1 }); } }
}
function autoSpend() { // distribui pontos livres nas builds marcadas como automáticas
  if (!P.autoTal) return; const h = H();
  for (let i = 0; i < BUILD_SLOTS; i++) if (h.auto[i]) { const pts = totalPts(h.lvl, P.maxStage); h.builds[i] = autoBuild(P.cur, h.plan[i][0], h.plan[i][1], pts); }
}
function dropLoot(u) {
  const st = A.stage, isBoss = u.kind === 'boss', gold = Math.round(tune.goldBase * Math.pow(tune.goldGrow, st) * (isBoss ? 8 : u.elite ? 2.5 : 1) * (0.8 + rng() * 0.4));
  P.gold += gold;
  if (rng() < tune.matDrop * (isBoss ? 3 : 1)) { const r = rng() * (isBoss ? 100 : 95), k = r < 45 ? 'ferro' : r < 78 ? 'couro' : r < 93 ? 'essencia' : 'cristal'; P.mats[k] += isBoss ? 3 : 1; pop(A, u, '+' + MATS[k].nome, '#cfe', false); }
  if (rng() < (isBoss ? tune.dropItemBoss : tune.dropItem * (u.elite ? 3 : 1))) { const it = genItem(st + 1 + (isBoss ? 1 : 0), isBoss ? 1 : u.elite ? 0.5 : 0); gain(it); }
}
function gain(it) {
  say('grupo', 'Saque', `${it.name} (${RAR[it.r].nome}) · nível ${it.ilvl}`, RAR[it.r].cor); if (it.r >= 2) toast(`${RAR[it.r].nome}: ${it.name}`, RAR[it.r].cor); G.drop = 1;
  const cur = H().eq[it.slot];
  if (P.autoEquip && betterThan(it, cur)) { if (cur) P.inv.push(cur); H().eq[it.slot] = it; refreshHero(); } else P.inv.push(it);
  while (P.inv.length > INV_MAX) { const w = P.inv.reduce((a, b) => itemValue(a) <= itemValue(b) ? a : b); P.inv.splice(P.inv.indexOf(w), 1); P.gold += itemValue(w); }
}
function betterThan(it, cur) { const h = H(); const withIt = eqList(h).filter(e => e !== cur).concat([it]); const a = heroStats(P.cur, h.lvl, activeBuild(h), withIt).power, b = statsOf(P.cur, h).power; return a > b; }
function handleEvents() {
  for (const e of A.ev) if (e.k === 'kill') {
    const u = e.u; if (u.team === 1 && u.kind !== 'hero') {
      G.kill = 1; if (A.mode === 'pvp') continue;
      const st = A.stage, xp = tune.xpBase * Math.pow(tune.xpGrow, st * 0.9) / tune.killsPerStage * 1.35 * (u.kind === 'boss' ? 6 : u.elite ? 2 : 1);
      addXp(xp); dropLoot(u); if (u.stage === A.stage || u.kind === 'boss') A.kills++; P.kills++;
    }
  }
  A.ev.length = 0;
}
function spawnMob() {
  const st = STAGES[A.stage], bi = st.biome, kinds = MONSTER_KINDS; const k = kinds[Math.floor(rng() * kinds.length)];
  const m = mkMonster(k, bi, A.stage, { elite: rng() < 0.08 }); A.units.push(m); A.spawned++;
}
function stageClear() {
  const st = STAGES[A.stage]; const first = A.stage >= P.maxStage; if (first) { P.maxStage = Math.min(STAGES.length - 1, A.stage + 1); }
  G.bossFails = 0; autoSpend(); say('geral', 'Sistema', `${st.nome} concluída!` + (first ? ' Novo ponto de talento.' : ''), '#7fff9a'); toast(st.boss ? `CHEFE DERROTADO: ${BOSSES[st.biome].nome}` : `Fase concluída: ${st.nome}`, '#7fff9a'); G.cleared = 1;
  let next = A.stage; const n = A.stage + 1;
  if (P.autoAdv && n < STAGES.length && n <= P.maxStage && (!STAGES[n].boss || P.autoBoss)) next = n;
  startStage(next);
}
function heroDied() {
  G.dead += 0; const st = STAGES[A.stage];
  if (A.mode === 'boss') { G.bossFails++; P.autoBoss = false; say('geral', 'Sistema', `Você caiu para ${BOSSES[st.biome].nome}. Troque a build (${ELEM[BIOMES[st.biome].weak].nome} é a fraqueza do mapa) e use o botão CHEFE.`, '#ff8a7a'); toast('Derrotado! Ajuste a build e tente de novo', '#ff8a7a'); startStage(Math.max(0, A.stage - 1)); return; }
  say('geral', 'Sistema', 'Você caiu. Renascendo…', '#ff8a7a'); G.dead = tune.respawnTime;
}
function tickStage(dt) {
  const u = A.hero; handleEvents();
  if (u.dead) {
    if (!G.dead0) { G.dead0 = 1; heroDied(); if (A.hero !== u) { G.dead0 = 0; return; } }
    G.dead -= dt;
    if (G.dead <= 0) { u.dead = false; u.deadT = 0; u.hp = u.hpMax; u.shield = 0; u.st = {}; u.x = ARENA.cx - 180; u.y = ARENA.cy + 20; u.energy = 0; for (const m of A.units) if (m.team === 1 && m.kind === 'mob') { m.dead = true; m.deadT = 2; } A.spawned = A.kills; G.dead0 = 0; }
    return;
  }
  const st = STAGES[A.stage];
  if (A.mode === 'stage') {
    A.spawnT -= dt; const alive = A.units.filter(m => m.team === 1 && !m.dead).length;
    if (A.spawnT <= 0 && alive < tune.maxAlive && A.spawned - A.kills < tune.maxAlive + 3 && A.spawned < tune.killsPerStage + 0) { spawnMob(); A.spawnT = tune.spawnEvery; }
    if (A.kills >= tune.killsPerStage) stageClear();
  } else if (A.mode === 'boss') { const b = A.units.find(m => m.kind === 'boss'); if (b && b.dead) stageClear(); }
}

// ---- PVP: a build é travada antes de entrar ---------------------------------------------------------------------------
function genOpponents() {
  const out = [], h = H(), names = PVP_NAMES.slice(); const adj = [-1, 0, 2];
  for (let i = 0; i < 3; i++) {
    const cls = CLASS_IDS[Math.floor(rng() * CLASS_IDS.length)], arch = PVP_ARCH[Math.floor(rng() * PVP_ARCH.length)], lvl = clamp(h.lvl + adj[i], 1, MAXLV), ilvl = Math.max(1, P.maxStage + 1 + adj[i]);
    const eq = {}; for (const s of SLOTS) eq[s.id] = genItem(ilvl, 0.4 + i * 0.5, s.id);
    const o = { name: names.splice(Math.floor(rng() * names.length), 1)[0], cls, lvl, arch, eq, build: autoBuild(cls, arch[0], arch[1], totalPts(lvl, P.maxStage)) };
    o.stats = heroStats(cls, lvl, o.build, Object.values(eq)); out.push(o);
  }
  return out;
}
function startPvp(o) {
  const h = H(), lock = h.builds[h.sel].slice();
  G.pvp = { lock, opp: o, biome: P.stage >= 0 ? STAGES[P.stage].biome : 0, t: tune.pvpTime, result: null };
  A = newArena('pvp', P.stage); A.kills = 0; A.biome = G.pvp.biome;
  const me = mkHero(P.cur, statsOf(P.cur, h), 0, ARENA.cx - 240, ARENA.cy + 10); me.name = CLASSES[P.cur].nome; A.units.push(me); A.hero = me;
  const en = mkHero(o.cls, o.stats, 1, ARENA.cx + 240, ARENA.cy + 10, o.name); A.units.push(en); G.pvp.en = en; en.face = -1; en.filter = 'hue-rotate(150deg) saturate(1.3) brightness(1.05)';
  banner('PVP · build travada', `${o.name} (${CLASSES[o.cls].titulo} · ${ELEM[o.stats.elem].nome})`, '#ff8a7a'); say('geral', 'Sistema', `PVP contra ${o.name}. Sua build ficou travada até o fim da luta.`, '#ff8a7a');
}
function tickPvp(dt) {
  A.ev.length = 0; const p = G.pvp; if (p.result) { p.after -= dt; if (p.after <= 0) startStage(P.stage); return; }
  p.t -= dt; const me = A.hero, en = p.en; let win = null;
  if (en.dead) win = true; else if (me.dead) win = false; else if (p.t <= 0) win = me.hp / me.hpMax >= en.hp / en.hpMax;
  if (win !== null) {
    const d = win ? tune.pvpWin : -tune.pvpLose; P.rating = Math.max(0, P.rating + d); win ? P.wins++ : P.losses++;
    p.result = win ? 'VITÓRIA' : 'DERROTA'; p.after = 4;
    if (win) { const it = genItem(P.maxStage + 2, 1.2); gain(it); P.gold += Math.round(120 * Math.pow(tune.goldGrow, P.maxStage)); addXp(xpNeed(H().lvl) * 0.25); }
    banner(p.result, `${d >= 0 ? '+' : ''}${d} de rating` + (win ? ' · item de recompensa' : ''), win ? '#7fff9a' : '#ff8a7a'); say('geral', 'Sistema', `${p.result} contra ${p.opp.name} (${d >= 0 ? '+' : ''}${d}).`, win ? '#7fff9a' : '#ff8a7a');
  }
}

// ---- talentos / forja -----------------------------------------------------------------------------------------------------
const pvpLocked = () => !!(G.pvp && !G.pvp.result);
function canAlloc(id) {
  const h = H(), b = h.builds[h.sel], n = TAL[id]; if (!n || n.tipo === 'hub' || pvpLocked() || b.includes(id) || freePts() <= 0) return false; if (n.cls && n.cls !== P.cur) return false;
  return n.nb.some(x => x === 'hub' || b.includes(x));
}
function alloc(id) { if (!canAlloc(id)) return false; const h = H(); h.builds[h.sel].push(id); h.auto[h.sel] = false; refreshHero(); save(); return true; }
function refund(id) { const h = H(), b = h.builds[h.sel]; if (pvpLocked() || !b.includes(id)) return false; const rest = b.filter(x => x !== id); if (!isConnected(rest)) return false; h.builds[h.sel] = rest; h.auto[h.sel] = false; refreshHero(); save(); return true; }
function selectBuild(i) { if (pvpLocked()) return; H().sel = i; refreshHero(); save(); }
function suggestBuild(elem, role) { if (pvpLocked()) return; const h = H(); h.plan[h.sel] = [elem, role]; h.auto[h.sel] = true; h.builds[h.sel] = autoBuild(P.cur, elem, role, totalPts(h.lvl, P.maxStage)); refreshHero(); save(); }
function clearBuild() { if (pvpLocked()) return; const h = H(); h.builds[h.sel] = []; h.auto[h.sel] = false; refreshHero(); save(); }
function equip(it) { const h = H(), cur = h.eq[it.slot]; P.inv.splice(P.inv.indexOf(it), 1); if (cur) P.inv.push(cur); h.eq[it.slot] = it; refreshHero(); save(); }
function unequip(slot) { const h = H(); if (h.eq[slot] && P.inv.length < INV_MAX) { P.inv.push(h.eq[slot]); delete h.eq[slot]; refreshHero(); save(); } }
function salvage(it) { const i = P.inv.indexOf(it); if (i < 0) return; P.inv.splice(i, 1); P.gold += itemValue(it); P.mats.ferro += 1 + it.r; if (it.r >= 2) P.mats.essencia += it.r - 1; if (it.r >= 4) P.mats.cristal += 1; save(); }
const craftCost = () => ({ gold: Math.round(tune.craftGold * Math.pow(tune.goldGrow, P.maxStage)), ferro: 4, essencia: 2 });
function craft(slot, useCristal) {
  const c = craftCost(); if (P.gold < c.gold || P.mats.ferro < c.ferro || P.mats.essencia < c.essencia || (useCristal && P.mats.cristal < 1)) return null;
  P.gold -= c.gold; P.mats.ferro -= c.ferro; P.mats.essencia -= c.essencia; if (useCristal) P.mats.cristal -= 1;
  let it = genItem(P.maxStage + 2, 0.6 + (useCristal ? 1 : 0), slot); if (it.r < 1) { it.r = 1; it.aff = [Object.assign({}, { k: 'atkPct', l: 'Ataque', v: 4 })]; }
  gain(it); save(); return it;
}
const upCost = it => ({ gold: Math.round(tune.upgradeCost * (it.up + 1) * Math.pow(tune.goldGrow, it.ilvl)), ferro: it.up + 1 });
function upgrade(it) { if (it.up >= 10) return false; const c = upCost(it); if (P.gold < c.gold || P.mats.ferro < c.ferro) return false; P.gold -= c.gold; P.mats.ferro -= c.ferro; it.up++; refreshHero(); save(); return true; }
function switchClass(c) { if (pvpLocked()) return; P.cur = c; startStage(P.stage); }

// ---- laço do jogo ---------------------------------------------------------------------------------------------------------
function initGame() { P = load() || newSave(); if (!P.h[P.cur]) P.cur = 'vera'; startStage(Math.min(P.stage, P.maxStage)); say('geral', 'Sistema', 'Bem-vindo a Crônicas da Arena (prévia).', '#9fd0ff'); FAKE.slice(0, 3).forEach(t => { const [w, x] = t.split(': '); say('geral', w, x, '#d8d0f0'); }); say('guilda', 'Guilda', FAKEG[0], '#9fe0a0'); }
function simStep(dt) { // um passo fixo do jogo
  if (!A) return; G.acc += dt;
  for (const t of G.toast) t.t += dt; G.toast = G.toast.filter(t => t.t < 3.2); if (G.banner) { G.banner.t += dt; if (G.banner.t > 3.2) G.banner = null; }
  if (!P.run) return;
  stepArena(A, dt);
  if (A.mode === 'pvp') tickPvp(dt); else tickStage(dt);
  if (G.acc > 14 + (rng() * 8)) { G.acc = 0; const t = FAKE[Math.floor(rng() * FAKE.length)].split(': '); say('geral', t[0], t[1], '#d8d0f0'); if (rng() < 0.4) say('guilda', 'Guilda', FAKEG[Math.floor(rng() * FAKEG.length)], '#9fe0a0'); }
}
// ---- botões do HUD -------------------------------------------------------------------------------------------------------
const bossIdx = () => Math.floor(P.stage / 5) * 5 + 4;
const canBoss = () => !pvpLocked() && bossIdx() <= P.maxStage && A && A.mode !== 'boss';
function goBoss() { if (!canBoss()) return false; startStage(bossIdx()); return true; }
