// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Lógica: duelo em tempo real, você controla uma criatura elemental contra um bot ---------------------------------
const SAVE_KEY = 'arena-elementais-v1';
let P, A = null, G = { toast: [], chat: [], banner: null, focus: 0, after: 0, result: null, cast: -1, joy: null };
const stats = (id, lvl) => heroStats(id, lvl, [], []);
function newSave() { seed = Number(new URLSearchParams(location.search).get('seed')) || CONFIG.seed || 1; return { v: 2, pick: 'lobrasa', run: false, wins: 0, losses: 0, streak: 0 }; }
function save() { try { localStorage.setItem(SAVE_KEY, JSON.stringify(P)); } catch (e) { } }
function load() { try { if (/[?&]fresh=1/.test(location.search)) return null; const s = JSON.parse(localStorage.getItem(SAVE_KEY)); return s && s.v === 2 && CLASSES[s.pick] ? s : null; } catch (e) { return null; } }
function say(txt, col) { G.chat.push({ txt, col: col || '#d8d0f0' }); if (G.chat.length > 40) G.chat.shift(); G.chatDirty = true; }
function toast(txt, col) { G.toast.push({ txt, col: col || '#ffe9a8', t: 0 }); if (G.toast.length > 4) G.toast.shift(); }
function banner(txt, sub, col) { G.banner = { txt, sub, col: col || '#ffe9a8', t: 0 }; }

// controle do jogador: andar com WASD/setas ou segurando o ponteiro; golpes nas teclas 1 a 4 (Espaço/J = golpe básico)
function manualControl(A, u, dt) {
  u.atkCd -= dt; for (const sl of u.skills) sl.cd -= dt; u.potionCd -= dt;
  const foe = A.units.find(e => !e.dead && e.team !== u.team); if (A.over) return;
  let dx = 0, dy = 0;
  if (typeof down !== 'undefined') {
    if (down.has('KeyA') || down.has('ArrowLeft')) dx--; if (down.has('KeyD') || down.has('ArrowRight')) dx++;
    if (down.has('KeyW') || down.has('ArrowUp')) dy--; if (down.has('KeyS') || down.has('ArrowDown')) dy++;
  }
  if (G.joy) { dx += G.joy.x; dy += G.joy.y; }
  if (u.action) { if (foe) u.face = foe.x >= u.x ? 1 : -1; return; }
  if (dx || dy) { moveUnit(u, dx, dy, dt, u.spd * tune.playerSpeed); }
  if (foe) u.face = foe.x >= u.x ? 1 : -1;
  if (!foe) return;
  let want = G.cast; G.cast = -1;
  if (want < 0 && typeof pressed !== 'undefined') for (let i = 0; i < 4; i++) if (pressed('Digit' + (i + 1))) want = i;
  if (want < 0 && typeof down !== 'undefined' && (down.has('Space') || down.has('KeyJ'))) want = 0;
  if (want < 0) return;
  const sl = u.skills[want]; if (!sl || sl.cd > 0) return; if (sl.s.ult && u.energy < 100) { if (want === 3) pop(A, u, 'energia ' + Math.floor(u.energy) + '%', '#9ab', false); return; }
  useSkill(A, u, sl, foe);
}

function startDuel(myId, foeId) {
  myId = myId || P.pick; P.pick = myId;
  if (!foeId) { const pool = CR_IDS.filter(i => i !== myId); const st = seed; foeId = pool[Math.floor(Math.random() * pool.length)]; seed = st; }
  Object.assign(ARENA, { cx: 640, cy: 405, rx: 520, ry: 215 });
  G.result = null; G.after = 0; G.cast = -1;
  A = newArena('duel', 0); A.biome = [0, 1, 2, 3, 4][(P.wins + P.losses) % 5]; A.kills = 0;
  const lv = tune.duelLevel, me = mkHero(myId, stats(myId, lv), 0, ARENA.cx - 330, ARENA.cy, CLASSES[myId].nome);
  const foe = mkHero(foeId, stats(foeId, lv + tune.botLevelBonus), 1, ARENA.cx + 330, ARENA.cy, CLASSES[foeId].nome);
  me.cid = myId; me.lvl = lv; me.manual = true; foe.cid = foeId; foe.lvl = lv + tune.botLevelBonus; foe.face = -1; foe.filter = 'hue-rotate(50deg) saturate(1.1)';
  for (const sl of foe.skills) sl.cd += tune.botReact + 1;
  A.units.push(me, foe); A.mine = [me]; A.rival = [foe]; G.focus = 0;
  banner(CLASSES[myId].nome + ' contra ' + CLASSES[foeId].nome, 'Mova com WASD ou setas, golpes nas teclas 1 a 4', '#ffe9a8');
  say(`Duelo: ${CLASSES[myId].nome} (${ELEM[CLASSES[myId].elem].nome}) contra ${CLASSES[foeId].nome} (${ELEM[CLASSES[foeId].elem].nome}).`, '#9fd0ff'); save();
}
function finish(win) {
  G.result = win ? 'VITÓRIA' : 'DERROTA'; G.after = 99; A.over = 1; G.ding = win ? 1 : 0;
  if (win) { P.wins++; P.streak++; banner('VITÓRIA', 'Revanche com R, ou escolha outra criatura', '#7fff9a'); say('Você venceu o duelo! Sequência: ' + P.streak, '#7fff9a'); }
  else { P.losses++; P.streak = 0; banner('DERROTA', 'Revanche com R, ou escolha outra criatura', '#ff8a7a'); say('Você perdeu. Tente outro tipo ou outro golpe.', '#ff8a7a'); }
  save();
}
function simStep(dt) {
  if (!A) return;
  for (const t of G.toast) t.t += dt; G.toast = G.toast.filter(t => t.t < 3.2); if (G.banner) { G.banner.t += dt; if (G.banner.t > 3.2) G.banner = null; }
  if (!P.run) return;
  stepArena(A, dt); A.ev.length = 0;
  if (G.result) return;
  if (A.rival[0].dead) finish(true); else if (A.mine[0].dead) finish(false);
}
function rematch() { startDuel(P.pick, null); }
function initGame() { P = load() || newSave(); startDuel(P.pick); }
