// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Simulação do combate (sem DOM): heróis, monstros, bosses, habilidades, status ---------------------
const ARENA = { cx: 640, cy: 430, rx: 470, ry: 150 };
const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const R1 = (v) => Math.round(v * 10) / 10;

// ---- atributos do herói a partir de nível, itens e talentos -------------------------------------------------
function emptyMods() { return Object.create(null); }
function addFx(m, fx) { for (const [k, v] of Object.entries(fx)) { if (k === 'convert') m.convert = v; else m[k] = (m[k] || 0) + v; } }
function itemFx(it) {
  const o = {}, f = it.lvlMul;
  const st = BASE_STAT[it.slot]; const mul = RAR[it.r].mul * Math.pow(1.13, it.ilvl) * (1 + 0.12 * (it.up || 0));
  for (let i = 0; i < st.length; i += 2) o[st[i]] = (o[st[i]] || 0) + st[i + 1] * (['crit', 'moveSpd', 'dmgAll'].includes(st[i]) ? Math.sqrt(mul) : mul);
  for (const a of it.aff) o[a.k] = (o[a.k] || 0) + a.v * (1 + 0.04 * (it.up || 0));
  return o;
}
function heroStats(cls, lvl, pts, itemsEq) {
  const C = CLASSES[cls], m = emptyMods(); const flat = { atk: 0, hp: 0, def: 0 };
  for (const it of itemsEq) { const fx = itemFx(it); for (const [k, v] of Object.entries(fx)) { if (k === 'atk' || k === 'hp' || k === 'def') flat[k] += v; else m[k] = (m[k] || 0) + v; } }
  const conv = [];
  for (const id of pts) { const nd = TAL[id]; if (!nd) continue; if (nd.fx.convert) conv.push(nd.fx.convert); addFx(m, nd.fx); }
  if (conv.length) m.convert = conv[conv.length - 1]; else delete m.convert;
  let hp = (C.hp * (1 + tune.heroHpLvl * (lvl - 1)) + flat.hp) * (1 + (m.hpPct || 0) / 100);
  let atk = (C.atk * (1 + tune.heroAtkLvl * (lvl - 1)) + flat.atk) * (1 + (m.atkPct || 0) / 100);
  let def = (C.def * (1 + 0.08 * (lvl - 1)) + flat.def) * (1 + (m.defPct || 0) / 100);
  const crit = 5 + (m.crit || 0), spd = C.spd * (1 + (m.moveSpd || 0) / 100);
  const power = Math.round(hp / 10 + atk * 3 + Math.max(0, def) * 2 + crit * 2 + (m.dmgAll || 0) * 2);
  return { hp: Math.max(50, hp), atk, def: Math.max(0, def), crit, spd, m, power, elem: m.convert || C.elem };
}

// ---- unidades ---------------------------------------------------------------------------------------------------
let UID = 1;
const spH = (key, d) => (window.SPRITES && window.SPRITES[key] && window.SPRITES[key].h) || d;
function baseUnit(o) {
  return Object.assign({ id: UID++, x: ARENA.cx, y: ARENA.cy, face: 1, dead: false, deadT: 0, flash: 0, t: Math.random() * 6, st: {}, shield: 0, shieldT: 0, buffs: [], atkCd: 0.3, action: null, popAcc: 0, vx: 0, vy: 0, kx: 0, ky: 0 }, o);
}
function mkHero(cls, stats, team, x, y, name) {
  const C = CLASSES[cls];
  return baseUnit({ kind: 'hero', team, cls, name: name || C.nome, x, y, hp: stats.hp, hpMax: stats.hp, atk: stats.atk, def: stats.def, crit: stats.crit, spd: stats.spd, m: stats.m, elem: stats.elem, r: 26, h: spH(C.img, C.h),
    skills: C.skills.map(s => ({ s, cd: s.ult ? 0 : Math.random() * 2 })), energy: 0, potionCd: 0, img: C.img, melee: !!C.melee, range: C.range || 120, shieldRegenT: 8, power: stats.power });
}
function mkMonster(kind, biome, stageIdx, opts = {}) {
  const k = kind, a = rng() * Math.PI * 2, x = ARENA.cx + Math.cos(a) * ARENA.rx * 0.95, y = ARENA.cy + Math.sin(a) * ARENA.ry * 0.95;
  const hp = tune.monsterBaseHp * k.hp * Math.pow(tune.stageHpGrow, stageIdx) * (opts.elite ? 2.2 : 1), atk = tune.monsterBaseAtk * k.atk * Math.pow(tune.stageAtkGrow, stageIdx) * (opts.elite ? 1.4 : 1);
  return baseUnit({ kind: 'mob', team: 1, mk: k.id, name: k.nomes[biome], x, y, hp, hpMax: hp, atk, def: 4 + stageIdx * 2.2, spd: k.spd * (1 + rng() * 0.15), r: 22, h: spH(k.imgs[biome], k.h) * (opts.elite ? 1.25 : 1), range: k.range, melee: true, fly: !!k.fly,
    img: k.imgs[biome], biome, elite: !!opts.elite, weak: BIOMES[biome].weak, res: BIOMES[biome].res, atkSpd: 1.3, stage: stageIdx, m: emptyMods(), elem: 'phys', crit: 0 });
}
function mkBoss(biome, stageIdx) {
  const b = BOSSES[biome], hp = tune.monsterBaseHp * tune.bossHpMul * b.hp * Math.pow(tune.stageHpGrow, stageIdx), atk = tune.monsterBaseAtk * tune.bossAtkMul * b.atk * Math.pow(tune.stageAtkGrow, stageIdx);
  return baseUnit({ kind: 'boss', team: 1, mk: b.id, name: b.nome, x: ARENA.cx + 260, y: ARENA.cy - 40, hp, hpMax: hp, atk, def: 10 + stageIdx * 2.6, spd: 62, r: 54, h: b.h, range: 90, melee: true, img: b.img, filter: b.filter, biome,
    weak: BIOMES[biome].weak, res: b.elem, atkSpd: 1.7, stage: stageIdx, boss: b, skillT: 4, m: emptyMods(), elem: 'phys', crit: 0 });
}

// ---- arena -------------------------------------------------------------------------------------------------------
function newArena(mode, stageIdx) { return { mode, stage: stageIdx, units: [], proj: [], fx: [], pops: [], tele: [], t: 0, spawnT: 0.5, shake: 0, over: null, hero: null, ev: [] }; }
const heroOf = A => A.units.find(u => u.kind === 'hero' && u.team === 0);
const enemiesOf = (A, u) => A.units.filter(e => !e.dead && e.team !== u.team);
function pop(A, u, txt, col, big) { A.pops.push({ x: u.x + (rng() - 0.5) * 24, y: u.y - u.h * 0.7, txt, col, big, t: 0 }); }
function fx(A, o) { A.fx.push(Object.assign({ t: 0, life: 0.5 }, o)); }

function effDef(u) { let d = u.def; for (const b of u.buffs) d *= 1 + (b.def || 0); return d; }
function effAtk(u) { let a = u.atk; for (const b of u.buffs) a *= 1 + (b.atk || 0); return a; }
function effSpdA(u) { let s = 1 + (u.m.atkSpd || 0) / 100; for (const b of u.buffs) s += b.spdA || 0; if (u.st.slow) s *= 1 - u.st.slow.v * 0.5; return s; }
function modElem(u, el) { return (u.m['dmg' + ({ fire: 'Fire', ice: 'Ice', lightning: 'Lit', dark: 'Dark', water: 'Water' }[el] || 'x')] || 0); }

function hurt(A, src, dst, raw, elem, o = {}) {
  if (dst.dead || (dst.inv && dst.inv > 0)) return 0;
  if (dst.kind === 'hero' && dst.m.dodge && !o.noDodge && rng() * 100 < dst.m.dodge) { pop(A, dst, 'ESQUIVOU', '#9fe', false); return 0; }
  let d = raw * (1 + (src.m.dmgAll || 0) / 100) * (1 + modElem(src, elem) / 100);
  if (o.cls === 'nova') d *= 1 + (src.m.novaDmg || 0) / 100; if (o.cls === 'ground') d *= 1 + (src.m.groundDmg || 0) / 100;
  let crit = false; if (src.crit && rng() * 100 < src.crit) { crit = true; d *= 1.5 + (src.m.critDmg || 0) / 100; }
  if (dst.kind !== 'hero') { if (dst.weak === elem) d *= tune.weakMul; else if (dst.res === elem) d *= tune.resistMul; }
  if (dst.kind === 'hero' && typeof TYPE_CHART !== 'undefined') { const tm = (TYPE_CHART[elem] || {})[dst.elem]; if (tm) { d *= tm; if (A.t - (dst._tp || -9) > 1.5) { dst._tp = A.t; if (tm > 1) pop(A, dst, 'SUPER EFETIVO', '#ffd84a', false); else pop(A, dst, 'pouco efetivo', '#9ab', false); } } }
  let vuln = 0; if (dst.st.curse) vuln += dst.st.curse.v; if (dst.st.mark) vuln += dst.st.mark.v; if (dst.st.freeze) vuln += src.m.frozenVuln || 0; d *= 1 + vuln / 100;
  if (src.st.weak) d *= 1 - src.st.weak.v / 100;
  d *= tune.defK / (tune.defK + effDef(dst));
  if (dst.kind === 'hero') d *= Math.max(0.1, 1 + (dst.m.dmgTaken || 0) / 100);
  if (d < 1) d = 1;
  if (dst.shield > 0) { const ab = Math.min(dst.shield, d); dst.shield -= ab; d -= ab; if (d <= 0) { pop(A, dst, 'bloqueado', '#bff', false); return 0; } }
  dst.hp -= d; dst.flash = 0.12;
  const big = crit || d > dst.hpMax * 0.1; pop(A, dst, Math.round(d) + (crit ? '!' : ''), crit ? '#ffd84a' : (ELEM[elem] || ELEM.phys).cor, crit);
  if (src.kind === 'hero') { src.energy = Math.min(100, src.energy + tune.ultChargeHit); const ls = (src.m.lifesteal || 0) + (elem === 'dark' && src.elem === 'dark' ? 2 : 0); if (ls) src.hp = Math.min(src.hpMax, src.hp + d * ls / 100); }
  if (dst.kind === 'hero') { dst.energy = Math.min(100, dst.energy + tune.ultChargeTaken); if (dst.m.thorns && !o.thorn && dist(src, dst) < 200) hurt(A, dst, src, d * dst.m.thorns / 100, 'phys', { thorn: 1, noDodge: 1 }); }
  // efeitos elementais
  if (src.kind === 'hero' && !o.noFx) {
    const m = src.m;
    if (elem === 'fire' && rng() * 100 < 20 + (m.burnChance || 0)) dst.st.burn = { t: tune.burnTime + (m.burnTime || 0), dps: d * 0.3 * (1 + (m.burnDps || 0) / 100), src };
    if (elem === 'ice') { if (rng() * 100 < 30 + (m.chillChance || 0)) dst.st.slow = { t: tune.chillTime, v: 0.3 + (m.chillPower || 0) / 100 }; if (rng() * 100 < (m.freezeChance || 0) + 3) { dst.st.freeze = { t: tune.freezeTime }; fx(A, { type: 'ring', x: dst.x, y: dst.y, c: ELEM.ice.cor, life: 0.4, r: 50 }); } }
    if (elem === 'lightning' && !o.chain) { let n = (src.m.chain || 0) + 1; if (rng() * 100 < 35 + (m.chainChance || 0) || (m.chain || 0) > 0) chainLightning(A, src, dst, d, n); if (rng() * 100 < 6 + (m.stunChance || 0)) dst.st.stun = { t: tune.stunTime }; }
    else if (m.stunChance && rng() * 100 < m.stunChance) dst.st.stun = { t: tune.stunTime };
    if (elem === 'nature') { if (rng() < 0.3) dst.st.slow = { t: 3, v: 0.35 }; if (rng() < 0.2) dst.st.weak = { t: 4, v: 15 }; }
    if (elem === 'dark') dst.st.curse = { t: tune.curseTime, v: 8 + (m.curse || 0) }; else if (m.curse && rng() < 0.3) dst.st.curse = { t: tune.curseTime, v: m.curse };
    if (elem === 'water') { const k = 30 + (m.knock || 0) * 1.6, a = Math.atan2(dst.y - src.y, dst.x - src.x); dst.kx += Math.cos(a) * k * 5; dst.ky += Math.sin(a) * k * 2.5; }
    if (m.slowHit && rng() * 100 < 50) dst.st.slow = { t: 2, v: Math.max(dst.st.slow ? dst.st.slow.v : 0, m.slowHit / 100 + 0.1) };
    if (m.vuln && !dst.st.mark && rng() < 0.4) dst.st.mark = { t: 6, v: m.vuln };
    if (m.weaken) dst.st.weak = { t: 4, v: m.weaken };
  }
  if (dst.hp <= 0) kill(A, dst, src);
  return d;
}
function chainLightning(A, src, from, d, n) {
  let cur = from; const hit = new Set([from.id]);
  for (let i = 0; i < n; i++) {
    const nx = A.units.filter(e => !e.dead && e.team !== src.team && !hit.has(e.id) && dist(e, cur) < 230).sort((a, b) => dist(a, cur) - dist(b, cur))[0]; if (!nx) break;
    hit.add(nx.id); fx(A, { type: 'bolt', x: cur.x, y: cur.y - cur.h * 0.5, x2: nx.x, y2: nx.y - nx.h * 0.5, life: 0.25, c: ELEM.lightning.cor });
    hurt(A, src, nx, d * (0.55 + (src.m.chainDmg || 0) / 100), 'lightning', { chain: 1, noFx: 0 }); cur = nx;
  }
}
function kill(A, u, src) {
  if (u.dead) return; u.dead = true; u.deadT = 0; u.hp = 0;
  if (src && src.kind === 'hero') {
    if (src.m.healOnKill) src.hp = Math.min(src.hpMax, src.hp + src.hpMax * src.m.healOnKill / 100);
    if (u.st.burn && src.m.burnExplode) { fx(A, { type: 'ring', x: u.x, y: u.y, c: ELEM.fire.cor, life: 0.45, r: 120 }); for (const e of enemiesOf(A, u)) if (dist(e, u) < 120) hurt(A, src, e, u.hpMax * 0.12 + src.atk * 1.2, 'fire', { noFx: 1 }); }
    if (u.st.freeze && src.m.shatter) { fx(A, { type: 'ring', x: u.x, y: u.y, c: ELEM.ice.cor, life: 0.45, r: 130 }); for (const e of enemiesOf(A, u)) if (dist(e, u) < 130) hurt(A, src, e, src.atk * 2, 'ice', { noFx: 1 }); }
    if (u.st.mark && src.m.markSpread) { const e = enemiesOf(A, u).sort((a, b) => dist(a, u) - dist(b, u))[0]; if (e) e.st.mark = { t: 6, v: u.st.mark.v }; }
  }
  A.ev.push({ k: 'kill', u, src });
}

// ---- habilidades ---------------------------------------------------------------------------------------------------
function skillElem(u, s) { return u.elem; }
function useSkill(A, u, sl, tgt) {
  const s = sl.s, el = u.kind === 'hero' ? u.elem : 'phys', a = effAtk(u), ang = Math.atan2(tgt.y - u.y, tgt.x - u.x), aoe = 1 + (u.m.aoe || 0) / 100;
  u.face = tgt.x >= u.x ? 1 : -1; u.action = { t: 0, dur: 0.28, type: s.t };
  if (s.ult) u.energy = 0;
  if (u.m.shieldCast && !s.ult) addShield(u, u.hpMax * u.m.shieldCast / 100, 6);
  const rad = (s.rad || s.r) * aoe;
  switch (s.t) {
    case 'arc':
      fx(A, { type: 'arc', x: u.x, y: u.y - u.h * 0.4, a: ang, r: s.r, c: (ELEM[el] || ELEM.phys).cor, life: 0.25 });
      for (const e of enemiesOf(A, u)) { const d = dist(e, u); if (d < s.r + e.r && Math.abs(angDiff(Math.atan2(e.y - u.y, e.x - u.x), ang)) < 1.1) hurt(A, u, e, a * s.m, el, { cls: 'arc' }); }
      break;
    case 'proj': {
      const n = s.n || 1; for (let i = 0; i < n; i++) {
        const sp = n > 1 ? (i - (n - 1) / 2) * (s.spread || 0.3) / (n - 1) * 2 : 0, aa = ang + sp;
        A.proj.push({ x: u.x + Math.cos(aa) * 30, y: u.y - u.h * 0.45, gy: u.y, vx: Math.cos(aa) * s.spd, vy: Math.sin(aa) * s.spd * 0.6, dmg: a * s.m, el, team: u.team, src: u, pierce: (s.pierce || 0) + (u.m.projPierce || 0), hit: new Set(), life: (s.r * (1 + (u.m.projRange || 0) / 100)) / s.spd, c: (ELEM[el] || ELEM.phys).cor, arrow: u.cls === 'sylva' });
      } break; }
    case 'nova':
      fx(A, { type: 'nova', x: u.x, y: u.y, r: rad, c: (ELEM[el] || ELEM.phys).cor, life: 0.5, ult: s.ult });
      for (const e of enemiesOf(A, u)) if (dist(e, u) < rad + e.r) { hurt(A, u, e, a * s.m, el, { cls: 'nova' }); if (s.stun) e.st.stun = { t: tune.stunTime * 1.2 }; }
      if (s.heal) u.hp = Math.min(u.hpMax, u.hp + u.hpMax * s.heal); A.shake = Math.max(A.shake, s.ult ? 10 : 4); break;
    case 'ground': {
      const tx = clamp(tgt.x, ARENA.cx - ARENA.rx, ARENA.cx + ARENA.rx), ty = tgt.y;
      A.tele.push({ x: tx, y: ty, r: rad, t: 0, dur: 0.45, c: (ELEM[el] || ELEM.phys).cor, team: u.team, src: u, dmg: a * s.m, el, cls: 'ground', ult: s.ult, ok: 1 }); break; }
    case 'dash': {
      const d = Math.min(dist(u, tgt), s.r); u.dash = { tx: u.x + Math.cos(ang) * d, ty: u.y + Math.sin(ang) * d, t: 0, dur: 0.22, s, el, a }; u.inv = 0.3; break; }
    case 'buff': u.buffs.push({ atk: s.atk, def: s.def, spdA: s.spdA, t: s.dur }); fx(A, { type: 'aura', u, c: '#ffd36a', life: 0.8 }); break;
    case 'shield': addShield(u, u.hpMax * s.shield, s.dur); u.buffs.push({ def: s.def || 0, t: s.dur }); fx(A, { type: 'aura', u, c: '#7fd8ff', life: 0.8 }); break;
    case 'heal': u.hp = Math.min(u.hpMax, u.hp + u.hpMax * s.heal * (1 + (u.m.healPower || 0) / 100)); fx(A, { type: 'aura', u, c: '#7fff9a', life: 0.8 }); pop(A, u, '+vida', '#7fff9a', false); break;
  }
  sl.cd = s.ult ? 2 : s.cd * Math.max(0.3, 1 - (u.m.cdr || 0) / 100) / (s.cd < 1.3 ? effSpdA(u) : 1);
}
function angDiff(a, b) { let d = a - b; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI; return d; }
function addShield(u, v, dur) { u.shield = Math.max(u.shield, v); u.shieldT = dur; }

// ---- status e IA ---------------------------------------------------------------------------------------------------------
function tickStatus(A, u, dt) {
  const st = u.st;
  if (st.burn) { st.burn.t -= dt; u.hp -= st.burn.dps * dt; u.popAcc += st.burn.dps * dt; if (u.popAcc > u.hpMax * 0.02) { pop(A, u, Math.round(u.popAcc), ELEM.fire.cor, false); u.popAcc = 0; } if (u.hp <= 0) { kill(A, u, st.burn.src); return; } if (st.burn.t <= 0) delete st.burn; }
  for (const k of ['slow', 'freeze', 'stun', 'curse', 'mark', 'weak']) if (st[k]) { st[k].t -= dt; if (st[k].t <= 0) delete st[k]; }
  u.buffs = u.buffs.filter(b => (b.t -= dt) > 0);
  if (u.shield > 0) { u.shieldT -= dt; if (u.shieldT <= 0) u.shield = 0; }
  if (u.inv > 0) u.inv -= dt; if (u.flash > 0) u.flash -= dt;
  if (u.kind === 'hero') {
    const r = (u.m.regen || 0); if (r) u.hp = Math.min(u.hpMax, u.hp + u.hpMax * r / 100 * dt);
    if (u.m.shieldRegen) { u.shieldRegenT -= dt; if (u.shieldRegenT <= 0) { addShield(u, u.hpMax * u.m.shieldRegen / 100, 8); u.shieldRegenT = 8; fx(A, { type: 'aura', u, c: '#7fd8ff', life: 0.6 }); } }
  }
}
function moveUnit(u, dx, dy, dt, sp) {
  const l = Math.hypot(dx, dy) || 1; let s = sp; if (u.st.slow) s *= 1 - u.st.slow.v;
  u.x += dx / l * s * dt; u.y += dy / l * s * dt * 0.62; u.face = dx >= 0 ? 1 : -1; u.moving = true;
}
function clampArena(u) {
  const nx = (u.x - ARENA.cx) / ARENA.rx, ny = (u.y - ARENA.cy) / ARENA.ry, d = Math.hypot(nx, ny);
  if (d > 1) { u.x = ARENA.cx + nx / d * ARENA.rx; u.y = ARENA.cy + ny / d * ARENA.ry; }
}
function stepUnit(A, u, dt) {
  u.t += dt; u.moving = false;
  if (u.dead) { u.deadT += dt; return; }
  tickStatus(A, u, dt); if (u.dead) return;
  if (u.kx || u.ky) { u.x += u.kx * dt; u.y += u.ky * dt; u.kx *= Math.exp(-8 * dt); u.ky *= Math.exp(-8 * dt); if (Math.abs(u.kx) < 2) u.kx = 0; if (Math.abs(u.ky) < 2) u.ky = 0; }
  if (u.action) { u.action.t += dt; if (u.action.t > u.action.dur) u.action = null; }
  if (u.dash) { const d = u.dash; d.t += dt; const k = Math.min(1, d.t / d.dur); u.x += (d.tx - u.x) * Math.min(1, dt * 14); u.y += (d.ty - u.y) * Math.min(1, dt * 14); if (k >= 1) { fx(A, { type: 'nova', x: u.x, y: u.y, r: d.s.rad, c: (ELEM[d.el] || ELEM.phys).cor, life: 0.35 }); for (const e of enemiesOf(A, u)) if (dist(e, u) < d.s.rad * (1 + (u.m.aoe || 0) / 100) + e.r) { hurt(A, u, e, d.a * d.s.m, d.el, { cls: 'nova' }); if (d.s.stun) e.st.stun = { t: tune.stunTime }; } u.dash = null; A.shake = Math.max(A.shake, 5); } clampArena(u); return; }
  if (u.st.freeze || u.st.stun) return;
  if (u.kind === 'hero') heroAI(A, u, dt); else mobAI(A, u, dt);
  clampArena(u);
}
function heroAI(A, u, dt) {
  if (u.manual) return manualControl(A, u, dt);
  const foes = enemiesOf(A, u); u.atkCd -= dt; for (const sl of u.skills) sl.cd -= dt; u.potionCd -= dt;
  if (u.hp < u.hpMax * 0.35 && u.potionCd <= 0 && (u.potions == null || u.potions > 0)) { u.hp = Math.min(u.hpMax, u.hp + u.hpMax * tune.potionHeal); u.potionCd = tune.potionCd; pop(A, u, '+poção', '#ff7a8a', false); fx(A, { type: 'aura', u, c: '#ff7a8a', life: 0.7 }); }
  if (!foes.length) return;
  foes.sort((a, b) => dist(a, u) - dist(b, u)); const tgt = foes[0], d = dist(tgt, u);
  const prefer = u.team === 0 && A.mode === 'pvp' ? tgt : (foes.find(e => e.kind === 'boss' && dist(e, u) < u.range) || tgt);
  const T = prefer, dT = dist(T, u);
  // movimento: corpo a corpo persegue; à distância mantém espaço
  const want = u.melee ? u.range * 0.8 : u.range * 0.75;
  if (u.melee) { if (dT > want) moveUnit(u, T.x - u.x, T.y - u.y, dt, u.spd); }
  else { if (d < u.range * 0.4) moveUnit(u, u.x - tgt.x, u.y - tgt.y, dt, u.spd * 0.95); else if (dT > want) moveUnit(u, T.x - u.x, T.y - u.y, dt, u.spd); }
  if (u.action) return;
  for (let i = u.skills.length - 1; i >= 1; i--) {
    const sl = u.skills[i], s = sl.s; if (sl.cd > 0) continue; if (s.ult && u.energy < 100) continue;
    if (s.t === 'heal' && u.hp > u.hpMax * 0.65) continue; if ((s.t === 'buff' || s.t === 'shield') && dT > u.range * 1.2) continue;
    if (s.t === 'nova' && (foes.filter(e => dist(e, u) < s.r + e.r).length < (s.ult ? 2 : 1))) continue;
    if (['proj', 'ground', 'dash'].includes(s.t) && dT > s.r) continue; if (s.t === 'dash' && dT < 130) continue;
    useSkill(A, u, sl, T); return;
  }
  const b = u.skills[0]; if (u.atkCd <= 0 && dT <= b.s.r + T.r) { useSkill(A, u, b, T); u.atkCd = b.cd / effSpdA(u); }
}
function mobAI(A, u, dt) {
  const foes = enemiesOf(A, u); if (!foes.length) return; foes.sort((a, b) => dist(a, u) - dist(b, u)); const T = foes[0], d = dist(T, u);
  u.atkCd -= dt;
  if (u.kind === 'boss') bossAI(A, u, dt, T);
  if (u.action && u.action.type === 'windup') return;
  const reach = u.range + T.r;
  if (d > reach * 0.9) {
    let sx = 0, sy = 0; for (const o of A.units) if (o !== u && !o.dead && o.team === u.team && o.kind !== 'hero') { const dd = dist(o, u); if (dd < (u.r + o.r) * 0.9 && dd > 0.1) { sx += (u.x - o.x) / dd; sy += (u.y - o.y) / dd; } }
    moveUnit(u, T.x - u.x + sx * 40, T.y - u.y + sy * 40, dt, u.spd);
  } else if (u.atkCd <= 0) {
    u.atkCd = u.atkSpd; u.action = { t: 0, dur: 0.3, type: 'attack' }; u.face = T.x >= u.x ? 1 : -1;
    if (d < reach * 1.4) hurt(A, u, T, u.atk * (u.kind === 'boss' ? 1 : 1), u.kind === 'boss' ? u.boss.elem : 'phys');
  }
}
function bossAI(A, u, dt, T) {
  u.skillT -= dt; if (u.skillT > 0) return; const b = u.boss;
  if (b.skill === 'summon') { u.skillT = 9; u.action = { t: 0, dur: 0.6, type: 'cast' }; for (let i = 0; i < 2; i++) { const m = mkMonster(MONSTER_KINDS[0], u.biome, Math.max(0, u.stage - 2)); m.x = u.x + (i ? 60 : -60); m.y = u.y + 20; A.units.push(m); } pop(A, u, 'INVOCAÇÃO', '#9f9', true); }
  else if (b.skill === 'frost') { u.skillT = 7; A.tele.push({ x: u.x, y: u.y, r: 190, t: 0, dur: 1.0, c: ELEM.ice.cor, team: 1, src: u, dmg: u.atk * 2, el: 'ice', follow: u, freeze: 1, ok: 1 }); pop(A, u, 'GELO!', ELEM.ice.cor, true); }
  else if (b.skill === 'slam') { u.skillT = 6; A.tele.push({ x: T.x, y: T.y, r: 130, t: 0, dur: 1.2, c: ELEM.fire.cor, team: 1, src: u, dmg: u.atk * 3, el: 'fire', ok: 1 }); pop(A, u, 'PANCADA!', ELEM.fire.cor, true); }
  else if (b.skill === 'curse') { u.skillT = 8; T.st.curse = { t: 6, v: 30 }; A.tele.push({ x: T.x, y: T.y, r: 150, t: 0, dur: 1.0, c: ELEM.dark.cor, team: 1, src: u, dmg: u.atk * 2.2, el: 'dark', ok: 1 }); pop(A, u, 'MALDIÇÃO!', ELEM.dark.cor, true); }
  else if (b.skill === 'dash') { u.skillT = 6; u.dash = { tx: T.x, ty: T.y, t: 0, dur: 0.35, s: { rad: 120, m: 0, stun: 1 }, el: 'fire', a: 0 }; A.tele.push({ x: T.x, y: T.y, r: 110, t: 0, dur: 0.5, c: ELEM.fire.cor, team: 1, src: u, dmg: u.atk * 2.5, el: 'fire', ok: 1 }); pop(A, u, 'INVESTIDA!', ELEM.fire.cor, true); }
}

// ---- passo da arena ---------------------------------------------------------------------------------------------------------
function stepArena(A, dt) {
  A.t += dt; A.shake = Math.max(0, A.shake - dt * 20);
  for (const u of A.units) stepUnit(A, u, dt);
  // projéteis
  for (const p of A.proj) {
    p.x += p.vx * dt; p.y += p.vy * dt; p.life -= dt; if (p.life <= 0) { p.dead = true; continue; }
    for (const e of A.units) if (!e.dead && e.team !== p.team && !p.hit.has(e.id) && Math.hypot(e.x - p.x, (e.y - e.h * 0.4) - p.y) < e.r + 14) {
      p.hit.add(e.id); hurt(A, p.src, e, p.dmg, p.el); fx(A, { type: 'spark', x: p.x, y: p.y, c: p.c, life: 0.3 }); if (p.pierce-- <= 0) { p.dead = true; break; }
    }
  }
  A.proj = A.proj.filter(p => !p.dead);
  for (const t of A.tele) { t.t += dt; if (t.follow) { t.x = t.follow.x; t.y = t.follow.y; } if (t.t >= t.dur && t.ok) { t.ok = 0; fx(A, { type: 'nova', x: t.x, y: t.y, r: t.r, c: t.c, life: 0.5, ult: t.ult }); A.shake = Math.max(A.shake, 4 + (t.ult ? 6 : 0)); for (const e of A.units) if (!e.dead && e.team !== t.team && dist(e, t) < t.r + e.r) { hurt(A, t.src, e, t.dmg, t.el, { cls: t.cls }); if (t.freeze) e.st.freeze = { t: tune.freezeTime * 0.8 }; } } }
  A.tele = A.tele.filter(t => t.t < t.dur + 0.05);
  for (const f of A.fx) f.t += dt; A.fx = A.fx.filter(f => f.t < f.life);
  for (const p of A.pops) p.t += dt; A.pops = A.pops.filter(p => p.t < 0.9);
  A.units = A.units.filter(u => u.kind === 'hero' || !(u.dead && u.deadT > 1.2));
}
