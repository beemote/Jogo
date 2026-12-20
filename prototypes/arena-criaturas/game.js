// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Lógica: times de criaturas, arena 3x3 automática, escada de rivais, nível e novas criaturas -------------------
const SAVE_KEY = 'arena-criaturas-v1', MAXLV = 50, TIERS = 10;
let P, A = null, G = { toast: [], chat: [], banner: null, focus: 0, after: 0, result: null };
const lvOf = id => P.lv[id].lvl;
const xpNeed = lvl => Math.round(40 * Math.pow(1.22, lvl - 1));
const FIRST = ['gotejo', 'lobrasa', 'trovino', 'brasalar', 'esporin', 'nevoa'];
function newSave() {
  seed = Number(new URLSearchParams(location.search).get('seed')) || CONFIG.seed || 1;
  const P0 = { v: 1, unlocked: FIRST.slice(), lv: {}, team: ['lobrasa', 'gotejo', 'esporin'], tier: 0, maxTier: 0, run: false, speed: 1, auto: true, wins: 0, losses: 0 };
  for (const id of CR_IDS) P0.lv[id] = { lvl: 1, xp: 0 };
  return P0;
}
function save() { try { localStorage.setItem(SAVE_KEY, JSON.stringify(P)); } catch (e) { } }
function load() { try { if (/[?&]fresh=1/.test(location.search)) return null; const s = JSON.parse(localStorage.getItem(SAVE_KEY)); return s && s.v === 1 ? s : null; } catch (e) { return null; } }
function resetSave() { P = newSave(); startBattle(0); }
function say(txt, col) { G.chat.push({ txt, col: col || '#d8d0f0' }); if (G.chat.length > 40) G.chat.shift(); G.chatDirty = true; }
function toast(txt, col) { G.toast.push({ txt, col: col || '#ffe9a8', t: 0 }); if (G.toast.length > 4) G.toast.shift(); }
function banner(txt, sub, col) { G.banner = { txt, sub, col: col || '#ffe9a8', t: 0 }; }
const stats = (id, lvl) => heroStats(id, lvl, [], []);
function rivalTeam(tier) {
  const lvl = 1 + tier * 2, pool = CR_IDS.slice(), out = [];
  const st = seed; seed = 1000 + tier * 97; // rival fixo por degrau
  while (out.length < 3) out.push(pool.splice(Math.floor(rng() * pool.length), 1)[0]);
  seed = st; return out.map((id, i) => ({ id, lvl: lvl + (tier % 5 === 4 ? 2 : 0) }));
}
function startBattle(tier) {
  tier = clamp(tier, 0, Math.min(TIERS - 1, P.maxTier)); P.tier = tier; G.result = null; G.after = 0;
  A = newArena('arena', tier); A.biome = tier % 5; A.kills = 0;
  const my = P.team.map((id, i) => { const u = mkHero(id, stats(id, lvOf(id)), 0, ARENA.cx - 300 + i * 40, ARENA.cy - 90 + i * 90); u.cid = id; u.lvl = lvOf(id); return u; });
  const rv = rivalTeam(tier).map((r, i) => { const u = mkHero(r.id, stats(r.id, r.lvl), 1, ARENA.cx + 300 - i * 40, ARENA.cy - 90 + i * 90, CLASSES[r.id].nome); u.cid = r.id; u.lvl = r.lvl; u.face = -1; u.filter = i === 0 ? 'hue-rotate(60deg) saturate(1.2)' : i === 1 ? 'hue-rotate(160deg) saturate(1.1)' : 'hue-rotate(260deg) saturate(1.2)'; return u; });
  A.units.push(...my, ...rv); A.mine = my; A.rival = rv; G.focus = Math.min(G.focus, 2);
  banner(`Arena ${tier + 1}`, `${BIOMES[A.biome].nome} · Time rival: ${rv.map(u => u.name).join(', ')}`, tier % 5 === 4 ? '#ff8a7a' : '#ffe9a8');
  say(`Arena ${tier + 1}: seu time contra ${rv.map(u => u.name + ' Nv' + u.lvl).join(', ')}.`, '#9fd0ff'); save();
}
function addXp(id, n) {
  const c = P.lv[id]; if (c.lvl >= MAXLV) return; c.xp += n;
  while (c.lvl < MAXLV && c.xp >= xpNeed(c.lvl)) { c.xp -= xpNeed(c.lvl); c.lvl++; toast(`${CLASSES[id].nome} subiu para o nível ${c.lvl}!`, '#ffe14a'); say(`${CLASSES[id].nome} chegou ao nível ${c.lvl}.`, '#ffe14a'); G.ding = 1; }
}
function finish(win) {
  G.result = win ? 'VITÓRIA' : 'DERROTA'; G.after = 3.5; save();
  if (win) {
    P.wins++; const xp = Math.round(60 * Math.pow(1.2, A.stage));
    P.team.forEach(id => addXp(id, xp)); say(`Vitória! Cada criatura ganhou ${xp} de XP.`, '#7fff9a'); G.cleared = 1;
    if (A.stage >= P.maxTier && P.maxTier < TIERS - 1) P.maxTier++;
    const lock = CR_IDS.filter(i => !P.unlocked.includes(i));
    if (lock.length && P.unlockedAt !== A.stage) { const n = lock[Math.floor(rng() * lock.length)]; P.unlocked.push(n); P.unlockedAt = A.stage; toast(`Nova criatura: ${CLASSES[n].nome}!`, '#7fff9a'); say(`Você ganhou uma nova criatura: ${CLASSES[n].nome} (${ELEM[CLASSES[n].elem].nome}).`, '#7fff9a'); }
    banner('VITÓRIA', 'Próxima arena em instantes', '#7fff9a');
  } else { P.losses++; const xp = Math.round(25 * Math.pow(1.2, A.stage)); P.team.forEach(id => addXp(id, xp)); say('Seu time caiu (ganhou um pouco de XP). Troque os tipos do time ou treine na arena anterior.', '#ff8a7a'); banner('DERROTA', 'Dica: veja a tabela de tipos', '#ff8a7a'); }
}
function setTeam(slot, id) { // não repete criatura
  const i = P.team.indexOf(id); if (i >= 0) P.team[i] = P.team[slot]; P.team[slot] = id; save(); startBattle(P.tier);
}
function simStep(dt) {
  if (!A) return;
  for (const t of G.toast) t.t += dt; G.toast = G.toast.filter(t => t.t < 3.2); if (G.banner) { G.banner.t += dt; if (G.banner.t > 3.2) G.banner = null; }
  if (!P.run) return;
  stepArena(A, dt); A.ev.length = 0;
  if (G.result) { G.after -= dt; if (G.after <= 0) startBattle(G.result === 'VITÓRIA' ? (P.auto ? Math.min(P.tier + 1, P.maxTier) : P.tier) : (P.auto ? Math.max(0, P.tier - 1) : P.tier)); return; }
  if (A.rival.every(u => u.dead)) finish(true); else if (A.mine.every(u => u.dead)) finish(false);
}
function initGame() { P = load() || newSave(); if (!P.unlocked) P = newSave(); startBattle(Math.min(P.tier, P.maxTier)); say('Bem-vindo à Arena de Criaturas (prévia).', '#9fd0ff'); }
