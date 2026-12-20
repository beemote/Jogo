// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Duelo 1v1 em tempo real ---------------------------------------------------------------------
const ARENA_L = 160, ARENA_R = W - 160;
const KEYS = {
  left: ['ArrowLeft', 'KeyA'], right: ['ArrowRight', 'KeyD'], light: ['KeyJ', 'KeyZ'], heavy: ['KeyK', 'KeyX'],
  guard: ['KeyL', 'KeyC', 'ArrowDown', 'KeyS'], dash: ['Space', 'ShiftLeft', 'KeyN'],
  s0: ['KeyU', 'Digit1'], s1: ['KeyI', 'Digit2'], s2: ['KeyO', 'Digit3'],
};
const anyDown = list => list.some(k => down.has(k));
const anyHit = list => list.some(k => hit.has(k));
const bonus = (f, k) => f.buffs.reduce((a, b) => a + (b.k === k ? b.v : 0), 0);
const atkOf = f => f.st.atk * (1 + bonus(f, 'atk'));
const defOf = f => f.st.def * (1 + bonus(f, 'def'));
const spdOf = f => f.st.spd * (1 + bonus(f, 'spd'));
const lightR = f => f.st.alc, heavyR = f => f.st.alc * tune.heavyReach;

function mkF(side, d) {
  return {
    side, nome: d.nome, arch: d.arch, hue: d.hue, st: d.st, hpMax: d.st.hp, hp: d.st.hp, poder: d.poder, skills: d.skills.slice(0, 3),
    cd: {}, x: side ? W / 2 + 280 : W / 2 - 280, face: side ? -1 : 1, kvx: 0, foco: 30, act: null, guard: false, guardT: 0, stun: 0, inv: 0,
    dashT: 0, dashCd: 0, dashDir: 0, buffs: [], counter: 0, counterM: 0, healT: 0, healRate: 0, combo: 0, comboT: 0, flash: 0, t: 0,
    walk: 0, swing: 0, trail: 1, lunge: null, arm: 0.5, lean: 0, buf: null,
  };
}
function startDuel(me, rv) {
  const p = mkF(0, me), e = mkF(1, rv);
  const lvl = Math.min(1, (rv.idx || 0) / 29 + (S.temporada || 0) * 0.25);
  e.ai = {
    t: 0.6, plan: null, planUntil: 0, style: rv.estilo || 'calculista', level: lvl, seen: null, reactAt: 0, reacted: true,
    react: tune.botReact + (tune.botReactMin - tune.botReact) * lvl, read: tune.botRead + (tune.botReadMax - tune.botRead) * lvl,
    mem: { light: 1, heavy: 1, guard: 1 },
  };
  state.duel = {
    p, e, proj: [], traps: [], fx: [], t: 0, time: tune.matchTime, ended: false, endT: 0, winner: null, shake: 0, hitstop: 0, intro: 2.2,
    rival: rv, me, how: '', stats: { dealt: 0, taken: 0, parries: 0, maxCombo: 0 }, slow: 0,
  };
  scene = 'play';
}

function fx(D, o) { D.fx.push(Object.assign({ t: 0, life: 0.6, vx: 0, vy: 0 }, o)); }
function spark(D, x, y, col, n = 8, sp = 260) {
  for (let i = 0; i < n; i++) { const a = rng() * 6.28, v = (0.3 + rng()) * sp; fx(D, { type: 'dot', x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 60, life: 0.35 + rng() * 0.2, col, size: 3 + rng() * 3 }); }
}
function popText(D, x, y, txt, col, size = 30) { fx(D, { type: 'text', x, y, vy: -70, txt, col, size, life: 0.9 }); }

function other(D, f) { return f === D.p ? D.e : D.p; }
function inReach(f, o, reach) { return Math.abs(f.x - o.x) <= reach + 18 && Math.sign(o.x - f.x || f.face) === f.face; }

// Resolve um golpe de att em def. Retorna 'hit' | 'block' | 'parry' | 'counter' | 'miss'
function strike(D, att, def, o) {
  if (def.inv > 0 || D.ended) return 'miss';
  const cy = GY - 80;
  if (def.counter > 0 && o.k !== 'trap') { // postura de contra-ataque
    def.counter = 0; def.inv = 0.3; def.act = { k: 'rec', t: 0, su: 0, rc: 0.3, N: 1, gap: 0, i: 1 };
    att.stun = Math.max(att.stun, 0.55); att.act = null; att.lunge = null; D.hitstop = 0.12; D.shake = 8;
    popText(D, def.x, cy - 60, 'CONTRA!', '#7fe8ff', 34); spark(D, def.x, cy, '#7fe8ff', 12);
    if (Math.abs(def.x - att.x) < 260) strike(D, def, att, { k: 'skill', m: def.counterM, stun: 0.5, noCounter: true });
    tone(660, 0.15, 'triangle', 0.3); return 'counter';
  }
  let mult = 1, res = 'hit';
  const guarding = def.guard && !def.act && def.stun <= 0 && o.k !== 'trap' && !o.ignoreGuard;
  if (guarding) {
    if (o.k === 'heavy') {
      def.guard = false; def.stun = tune.guardBreakStun; mult *= 0.6; popText(D, def.x, cy - 70, 'GUARDA QUEBRADA', '#ff9a4a', 26); tone(130, 0.3, 'sawtooth', 0.35);
    } else if (o.k === 'proj') {
      mult *= 0.3; res = 'block'; def.foco += 3; popText(D, def.x, cy - 40, 'BLOQUEOU', '#9fd8ff', 22); tone(300, 0.08, 'square', 0.2);
    } else if (def.guardT <= tune.parryWindow) {
      att.stun = tune.parryStun; att.act = null; att.lunge = null; def.foco = Math.min(100, def.foco + 18);
      D.hitstop = 0.13; D.shake = 7; if (def === D.p) D.stats.parries++;
      popText(D, def.x + def.face * 30, cy - 70, 'PARRY!', '#ffe45e', 38); spark(D, def.x + def.face * 40, cy, '#ffe45e', 14, 340);
      tone(880, 0.18, 'triangle', 0.35); att.kvx = -att.face * 200; return 'parry';
    } else {
      mult *= tune.blockChip; res = 'block'; def.foco += 5; att.kvx = -att.face * 180; def.kvx = att.face * 140;
      popText(D, def.x, cy - 40, 'BLOQUEOU', '#9fd8ff', 22); spark(D, def.x + def.face * 30, cy, '#9fd8ff', 6, 160); tone(250, 0.08, 'square', 0.22);
    }
  }
  const A = atkOf(att), Dd = defOf(def);
  let dmg = A * o.m * (A / (A + Dd * tune.defK)) * tune.dmgScale * mult;
  att.combo = att.comboT > 0 ? att.combo + 1 : 1; att.comboT = 1.0;
  dmg *= Math.max(0.4, 1 - (att.combo - 1) * tune.comboDecay);
  let crit = false;
  if (res === 'hit' && rng() * 100 < att.st.crit) { dmg *= 1.6; crit = true; }
  const startup = def.act && def.act.t < def.act.su && def.act.k !== 'rec';
  if (res === 'hit' && startup) { dmg *= 1.25; popText(D, def.x, cy - 75, 'INTERROMPEU', '#ff7a7a', 22); }
  dmg = Math.max(1, dmg);
  def.hp -= dmg; D.stats[att === D.p ? 'dealt' : 'taken'] += dmg;
  if (att === D.p) D.stats.maxCombo = Math.max(D.stats.maxCombo, att.combo);
  att.foco = Math.min(100, att.foco + tune.focoHit); def.foco = Math.min(100, def.foco + tune.focoHurt);
  if (res === 'hit' || o.k === 'heavy') {
    const stun = o.stun != null ? o.stun : o.k === 'heavy' ? tune.heavyStun : o.k === 'proj' ? tune.hitStun * 0.8 : tune.hitStun;
    if (res === 'hit') def.stun = Math.max(def.stun, stun);
    def.act = null; def.lunge = null; def.guard = def.stun > 0 ? false : def.guard;
    def.kvx = att.face * (o.kb || (o.k === 'heavy' ? 420 : 230)); def.flash = 1;
    D.hitstop = Math.max(D.hitstop, o.k === 'heavy' ? 0.1 : 0.05); D.shake = Math.max(D.shake, o.k === 'heavy' ? 9 : 4);
    spark(D, def.x - att.face * 6, cy, crit ? '#ffd84a' : '#fff1c8', crit ? 14 : 8);
    tone(crit ? 520 : o.k === 'heavy' ? 140 : 200, 0.1, 'square', 0.32);
  }
  const shown = Math.round(dmg);
  if (res === 'hit') popText(D, def.x + (rng() - 0.5) * 30, cy - 100, (crit ? 'CRÍTICO ' : '') + shown, crit ? '#ffd84a' : '#ffffff', crit ? 34 : 26);
  if (att.combo >= 3 && att === D.p) popText(D, att.x, cy - 140, `COMBO x${att.combo}`, '#ffb43a', 26);
  return res;
}

function addCd(f, id) { f.cd[id] = SK[id].cd; }
function startAct(f, kind, sk) {
  f.guard = false;
  let su, rc, N = 1, gap = 0;
  if (kind === 'light') { su = tune.lightSu; rc = tune.lightRc; }
  else if (kind === 'heavy') { su = tune.heavySu; rc = tune.heavyRc; }
  else {
    const d = SK[sk]; su = d.su || 0.15; rc = 0.3;
    if (d.t === 'rapid') { N = d.n; gap = 0.11; rc = 0.28; } else if (d.t === 'volley') { N = d.n; gap = 0.17; rc = 0.25; }
    else if (d.t === 'counter') { su = 0.05; rc = d.dur + 0.2; } else if (d.t === 'lunge') rc = 0.4; else if (d.t === 'burst') rc = 0.45;
    else if (d.t === 'buff' || d.t === 'heal') rc = 0.3;
  }
  f.act = { k: kind, sk, type: sk ? SK[sk].t : kind, t: 0, su, rc, N, gap, i: 0 };
  f.swing = 0; f.trail = 0;
}

function fire(D, f, o, a, idx) {
  const cy = GY - 80;
  if (a.k === 'light') { if (inReach(f, o, lightR(f))) strike(D, f, o, { k: 'light', m: tune.lightM }); tone(420, 0.05, 'triangle', 0.12); return; }
  if (a.k === 'heavy') { if (inReach(f, o, heavyR(f))) strike(D, f, o, { k: 'heavy', m: tune.heavyM }); tone(180, 0.1, 'triangle', 0.2); return; }
  const d = SK[a.sk];
  switch (d.t) {
    case 'lunge': f.lunge = { t: 0, dur: 0.17, dir: f.face, dist: d.dist, m: d.m }; f.inv = Math.max(f.inv, 0.06); tone(300, 0.1, 'sawtooth', 0.18); break;
    case 'counter': f.counter = d.dur; f.counterM = d.m; popText(D, f.x, cy - 110, 'POSTURA!', '#7fe8ff', 22); break;
    case 'buff': f.buffs.push({ k: d.k, v: d.v, t: d.dur }); spark(D, f.x, cy, '#7fff9a', 10, 160); popText(D, f.x, cy - 110, d.desc, '#7fff9a', 20); tone(520, 0.18, 'triangle', 0.25); break;
    case 'heal': f.healT = 3; f.healRate = d.v * f.hpMax / 3; spark(D, f.x, cy, '#8fffb0', 12, 120); tone(600, 0.25, 'sine', 0.25); break;
    case 'burst': {
      spark(D, f.x, GY - 20, '#ffcf6a', 16, 380); fx(D, { type: 'ring', x: f.x, y: GY - 10, r: d.r, life: 0.35, col: '#ffcf6a' });
      if (Math.abs(f.x - o.x) <= d.r + 18) strike(D, f, o, { k: 'skill', m: d.m, stun: d.stun, kb: 520 }); tone(110, 0.25, 'sawtooth', 0.3); D.shake = Math.max(D.shake, 7); break;
    }
    case 'rapid': if (inReach(f, o, lightR(f) * 1.1)) strike(D, f, o, { k: 'skill', m: d.m, stun: 0.2, kb: 90 }); tone(380 + idx * 40, 0.05, 'square', 0.15); f.swing = 1; f.trail = 0; break;
    case 'pull':
      if (Math.abs(f.x - o.x) <= d.r && o.inv <= 0) {
        fx(D, { type: 'line', x: f.x, y: cy, x2: o.x, y2: cy, life: 0.25, col: '#e8e0c8' });
        o.x = f.x + f.face * (lightR(f) * 0.85); o.x = Math.max(ARENA_L, Math.min(ARENA_R, o.x));
        strike(D, f, o, { k: 'skill', m: d.m, stun: d.stun, ignoreGuard: true });
      } break;
    case 'proj': case 'volley': {
      const big = d.t === 'proj' && (d.spd < 500);
      D.proj.push({ x: f.x + f.face * 40, y: cy - (d.t === 'volley' ? (idx - 1) * 6 : 0), vx: f.face * d.spd, owner: f, m: d.m, stun: d.stun, kind: a.sk, hue: f.hue, arrow: d.spd >= 600, big, life: 2.5 });
      tone(500 - idx * 30, 0.09, 'triangle', 0.18); f.swing = 1; break;
    }
    case 'trap': {
      const tx = Math.max(ARENA_L, Math.min(ARENA_R, f.x + f.face * 150));
      D.traps.push({ x: tx, owner: f, m: d.m, stun: d.stun, t: 10, kind: a.sk, hue: f.hue }); tone(220, 0.12, 'square', 0.15); break;
    }
  }
}

function stepFighter(D, f, o, cmd, dt) {
  f.t += dt; f.flash = Math.max(0, f.flash - dt * 5); f.trail = Math.min(1, f.trail + dt * 5); f.swing = Math.max(0, f.swing - dt * 5);
  f.foco = Math.min(100, f.foco + tune.focoPassive * dt);
  for (const k in f.cd) f.cd[k] = Math.max(0, f.cd[k] - dt);
  f.buffs = f.buffs.filter(b => (b.t -= dt) > 0);
  if (f.healT > 0) { f.healT -= dt; f.hp = Math.min(f.hpMax, f.hp + f.healRate * dt); }
  if (f.counter > 0) f.counter -= dt;
  f.comboT -= dt; f.inv = Math.max(0, f.inv - dt); f.dashCd = Math.max(0, f.dashCd - dt);
  f.x += f.kvx * dt; f.kvx *= Math.exp(-9 * dt);
  f.walk = 0; f.lean = 0; f.dash = false;
  if (f.stun > 0) { f.stun -= dt; f.act = null; f.guard = false; f.lunge = null; f.dashT = 0; f.arm = -0.3; f.lean = -8; f.face = o.x >= f.x ? 1 : -1; return; }
  if (f.dashT > 0) { f.dashT -= dt; f.x += f.dashDir * tune.dashDist / tune.dashTime * dt; f.dash = true; f.lean = 8; f.arm = 0.9; return; }
  if (f.lunge) {
    const L = f.lunge; L.t += dt; f.x += L.dir * L.dist / L.dur * dt; f.lean = 14; f.arm = 0; f.swing = 1;
    if (L.t >= L.dur) { f.lunge = null; if (Math.abs(f.x - o.x) <= lightR(f) + 40) strike(D, f, o, { k: 'skill', m: L.m, stun: 0.45, kb: 380 }); }
    return;
  }
  if (!f.act) f.face = o.x >= f.x ? 1 : -1;
  if (f.act) {
    const a = f.act; a.t += dt; f.guard = false;
    while (a.i < a.N && a.t >= a.su + a.i * a.gap) { fire(D, f, o, a, a.i); a.i++; }
    if (a.t >= a.su + (a.N - 1) * a.gap + a.rc) f.act = null;
  }
  if (f.act) { // pose do braço durante o golpe
    const a = f.act, p = Math.min(1, a.t / Math.max(0.01, a.su));
    if (a.k === 'rec') f.arm = 0.5;
    else if (p < 1) f.arm = 0.5 + (a.k === 'heavy' ? -2.7 : -1.7) * p;
    else f.arm = (a.k === 'heavy' ? -2.2 : -1.2) + Math.min(1, (a.t - a.su) / 0.1) * (a.k === 'heavy' ? 3.4 : 2.4);
    if (a.k === 'heavy') f.lean = p < 1 ? -6 * p : 10;
    if (a.type === 'counter') f.arm = -0.9;
    return;
  }
  // livre: guarda, andar e começar ações
  const bufd = cmd;
  if (bufd.guard && !f.guard) { f.guard = true; f.guardT = 0; }
  if (!bufd.guard) f.guard = false;
  if (f.guard) f.guardT += dt;
  const busyAtk = bufd.light || bufd.heavy || bufd.skill >= 0 || bufd.dash;
  if (busyAtk) f.guard = false;
  if (bufd.dash && f.dashCd <= 0) {
    f.dashDir = bufd.move || -f.face; f.dashT = tune.dashTime; f.inv = tune.dashTime + 0.02; f.dashCd = tune.dashCd; f.guard = false; tone(240, 0.08, 'sawtooth', 0.12);
    fx(D, { type: 'dust', x: f.x, y: GY, life: 0.3 }); return;
  }
  if (bufd.skill >= 0) {
    const id = f.skills[bufd.skill], d = id && SK[id];
    if (d && (f.cd[id] || 0) <= 0 && f.foco >= d.foco) { f.foco -= d.foco; addCd(f, id); startAct(f, 'skill', id); f.cmdUsed = true; return; }
  }
  if (bufd.heavy) { startAct(f, 'heavy'); return; }
  if (bufd.light) { startAct(f, 'light'); return; }
  const mv = bufd.move || 0;
  if (mv) { const sp = spdOf(f) * tune.moveMul * (f.guard ? 0.35 : 1); f.x += mv * sp * dt; f.walk = 1; f.face = o.x >= f.x ? 1 : -1; }
  f.arm = f.guard ? -0.9 : 0.5 + Math.sin(f.t * 3) * 0.06; if (f.guard) f.lean = -4;
}

// ---- IA do rival -------------------------------------------------------------------------------------
function botCmd(D, b, p, dt) {
  const B = b.ai, c = { move: 0, light: 0, heavy: 0, guard: 0, dash: 0, skill: -1 };
  const dx = p.x - b.x, d = Math.abs(dx), dir = Math.sign(dx) || b.face;
  // memória dos hábitos do jogador
  if (p.act && p.act !== B.lastPAct) { B.lastPAct = p.act; if (p.act.k === 'light' || p.act.k === 'heavy') B.mem[p.act.k] += 1; }
  if (p.guard && !B.pg) B.mem.guard += 1; B.pg = p.guard;
  if (b.stun > 0 || b.act || b.dashT > 0 || b.lunge) { B.plan = null; return c; }
  if (B.plan && D.t < B.planUntil) { // plano em andamento
    if (B.plan === 'guard') c.guard = 1; else if (B.plan === 'back') c.move = -dir; else if (B.plan === 'fwd') c.move = dir;
    if (B.plan === 'guard' && (p.stun > 0 || (!p.act && d > heavyR(p) + 60))) { B.plan = null; }
    return c;
  }
  const mine = b.skills.map((id, i) => ({ id, i, d: SK[id] })).filter(s => (b.cd[s.id] || 0) <= 0 && b.foco >= s.d.foco);
  // reação ao que o jogador começa (com atraso humano)
  if (p.act && B.seen !== p.act) { B.seen = p.act; B.reactAt = D.t + B.react * (0.7 + rng() * 0.7); B.reacted = false; }
  if (!p.act) B.seen = null;
  if (p.act && !B.reacted && D.t >= B.reactAt) {
    B.reacted = true;
    const read = B.read * (B.style === 'calculista' ? 1.15 : B.style === 'agressivo' ? 0.7 : 1);
    if (rng() < read) {
      const a = p.act;
      if (a.k === 'heavy' && d <= heavyR(p) + 50) {
        if (d <= lightR(b) + 10 && a.t < a.su - 0.05) { c.light = 1; return c; }
        c.dash = 1; c.move = -dir; return c;
      }
      if (a.k === 'light' && d <= lightR(p) + 60 && b.style !== 'agressivo') { B.plan = 'guard'; B.planUntil = D.t + 0.4; c.guard = 1; return c; }
      if (a.k === 'skill' && a.type !== 'counter' && d < 340) {
        if (rng() < 0.5) { c.dash = 1; c.move = -dir; return c; } B.plan = 'guard'; B.planUntil = D.t + 0.5; c.guard = 1; return c;
      }
    }
  }
  B.t -= dt;
  if (B.t > 0) { // andar entre decisões
    if (B.drift) c.move = B.drift; return c;
  }
  B.t = 0.18 + rng() * 0.25 * (1 - B.level * 0.6);
  B.drift = 0;
  const st = B.style, m = B.mem, tot = m.light + m.heavy + m.guard;
  const reach = lightR(b);
  const punish = p.stun > 0.12 || (p.act && p.act.t > p.act.su);
  // habilidades
  if (mine.length && rng() < (st === 'veloz' ? 0.5 : 0.32)) {
    const opts = mine.filter(s => {
      const t = s.d.t;
      if (t === 'proj' || t === 'volley') return d > 200;
      if (t === 'trap') return d > 120 && d < 360;
      if (t === 'lunge') return d > reach + 40 && d < s.d.dist + reach;
      if (t === 'burst') return d < s.d.r;
      if (t === 'rapid') return d <= reach + 20;
      if (t === 'pull') return d > 160 && d < s.d.r;
      if (t === 'buff') return d > 250 && !b.buffs.length;
      if (t === 'heal') return b.hp / b.hpMax < 0.55;
      if (t === 'counter') return d < 220;
      return false;
    });
    if (opts.length) { c.skill = opts[Math.floor(rng() * opts.length)].i; return c; }
  }
  if (punish && d <= heavyR(b) + 10) { if (d <= reach + 10 && rng() < 0.4) c.light = 1; else c.heavy = 1; return c; }
  if (d > heavyR(b) - 4) { // aproximar ou manter distância
    if (st === 'veloz' && rng() < 0.4) { B.drift = -dir * 0; if (b.dashCd <= 0 && rng() < 0.5) { c.dash = 1; c.move = dir; return c; } }
    B.drift = dir; c.move = dir; return c;
  }
  // em alcance: escolher entre leve, pesado, guarda, recuar
  let wL = 3, wH = 2, wG = 1.2, wB = 0.6;
  if (st === 'agressivo') { wL = 4; wH = 2.5; wG = 0.3; wB = 0.2; }
  if (st === 'defensivo') { wL = 1.6; wH = 1.5; wG = 4; wB = 0.8; }
  if (st === 'brutal') { wL = 1.2; wH = 5; wG = 0.6; wB = 0.3; }
  if (st === 'veloz') { wL = 3; wH = 1.2; wG = 0.8; wB = 2; }
  if (st === 'calculista' || B.level > 0.3) { // lê os hábitos
    const k = (st === 'calculista' ? 3 : 1.2) * (0.4 + B.level);
    wG += k * (m.light / tot); wH += k * (m.guard / tot) * 2.2 + (p.guard ? 2 : 0); wL += k * (m.heavy / tot) * 1.8;
  }
  if (p.guard && p.guardT > tune.parryWindow) wH += 2.5;
  const r = rng() * (wL + wH + wG + wB);
  if (r < wL) { if (d <= reach + 8) c.light = 1; else { c.move = dir; B.drift = dir; } }
  else if (r < wL + wH) { if (d <= heavyR(b) + 8) c.heavy = 1; else { c.move = dir; B.drift = dir; } }
  else if (r < wL + wH + wG) { B.plan = 'guard'; B.planUntil = D.t + 0.35 + rng() * 0.3; c.guard = 1; }
  else { B.plan = 'back'; B.planUntil = D.t + 0.3; c.move = -dir; }
  return c;
}

// ---- comando do jogador (teclado + toque) com buffer de entrada -------------------------------------------------------
function playerCmd(D, dt) {
  const P = D.p, c = { move: 0, light: 0, heavy: 0, guard: 0, dash: 0, skill: -1 };
  c.move = (anyDown(KEYS.right) ? 1 : 0) - (anyDown(KEYS.left) ? 1 : 0);
  c.guard = anyDown(KEYS.guard) ? 1 : 0;
  const fresh = { light: anyHit(KEYS.light), heavy: anyHit(KEYS.heavy), dash: anyHit(KEYS.dash), skill: -1 };
  [KEYS.s0, KEYS.s1, KEYS.s2].forEach((k, i) => { if (anyHit(k)) fresh.skill = i; });
  if (fresh.light || fresh.heavy || fresh.dash || fresh.skill >= 0) P.buf = { light: fresh.light, heavy: fresh.heavy, dash: fresh.dash, skill: fresh.skill, t: tune.inputBuffer };
  if (P.buf) { P.buf.t -= dt; if (P.buf.t < 0) P.buf = null; }
  const free = !P.act && P.dashT <= 0 && !P.lunge && P.stun <= 0;
  if (free && P.buf) { c.light = P.buf.light ? 1 : 0; c.heavy = P.buf.heavy ? 1 : 0; c.dash = P.buf.dash ? 1 : 0; c.skill = P.buf.skill; P.buf = null; }
  return c;
}

function stepDuel(dt) {
  const D = state.duel, P = D.p, E = D.e;
  for (const f of D.fx) { f.t += dt; f.x += f.vx * dt; f.y = (f.y || 0) + f.vy * dt; if (f.type === 'dot') f.vy += 700 * dt; }
  D.fx = D.fx.filter(f => f.t < f.life);
  D.shake = Math.max(0, D.shake - dt * 30);
  if (D.hitstop > 0) { D.hitstop -= dt; return; }
  if (D.intro > 0) { D.intro -= dt; P.t += dt; E.t += dt; return; }
  if (D.ended) {
    D.endT += dt; for (const f of [P, E]) { f.t += dt; f.kvx *= Math.exp(-6 * dt); f.x += f.kvx * dt; }
    if (D.endT > 2.4 && (pressed('Enter') || pressed('Space') || D.endT > 4)) finishDuel();
    return;
  }
  D.t += dt; D.time -= dt;
  const pc = playerCmd(D, dt), ec = botCmd(D, E, P, dt);
  stepFighter(D, P, E, pc, dt); stepFighter(D, E, P, ec, dt);
  // projéteis
  for (const pr of D.proj) {
    pr.x += pr.vx * dt; pr.life -= dt; const tg = other(D, pr.owner);
    if (tg.inv <= 0 && Math.abs(pr.x - tg.x) < 34) { const r = strike(D, pr.owner, tg, { k: 'proj', m: pr.m, stun: pr.stun, kb: 160 }); if (r !== 'miss') { pr.life = 0; spark(D, pr.x, GY - 80, hsl(pr.hue, 80, 70), 8, 200); } }
    if (pr.x < ARENA_L - 60 || pr.x > ARENA_R + 60) pr.life = 0;
  }
  D.proj = D.proj.filter(p => p.life > 0);
  for (const tr of D.traps) {
    tr.t -= dt; const tg = other(D, tr.owner);
    if (tg.inv <= 0 && Math.abs(tr.x - tg.x) < 40) { const r = strike(D, tr.owner, tg, { k: 'trap', m: tr.m, stun: tr.stun, kb: 120 }); if (r !== 'miss') { tr.t = 0; spark(D, tr.x, GY - 20, hsl(tr.hue, 80, 70), 14, 300); } }
  }
  D.traps = D.traps.filter(t => t.t > 0);
  // limites e separação
  for (const f of [P, E]) f.x = Math.max(ARENA_L, Math.min(ARENA_R, f.x));
  if (P.inv <= 0 && E.inv <= 0 && !P.lunge && !E.lunge) {
    const gap = Math.abs(P.x - E.x), min = 64;
    if (gap < min) { const push = (min - gap) / 2, s = P.x <= E.x ? -1 : 1; P.x += s * push; E.x -= s * push; P.x = Math.max(ARENA_L, Math.min(ARENA_R, P.x)); E.x = Math.max(ARENA_L, Math.min(ARENA_R, E.x)); }
  }
  // fim
  if (P.hp <= 0 || E.hp <= 0 || D.time <= 0) {
    D.ended = true; D.hitstop = 0.25;
    if (P.hp <= 0 && E.hp <= 0) D.winner = P.hp >= E.hp ? 0 : 1;
    else if (P.hp <= 0) D.winner = 1; else if (E.hp <= 0) D.winner = 0;
    else D.winner = P.hp / P.hpMax >= E.hp / E.hpMax ? 0 : 1;
    D.how = (P.hp <= 0 || E.hp <= 0) ? 'NOCAUTE!' : 'TEMPO!';
    const loser = D.winner === 0 ? E : P; loser.hp = Math.max(0, loser.hp); loser.kvx = (D.winner === 0 ? 1 : -1) * 500; D.shake = 12;
    tone(D.winner === 0 ? 660 : 160, 0.5, 'triangle', 0.35);
  }
}

// ---- desenho do duelo -----------------------------------------------------------------------------------------
function figOpts(f, t) {
  return { scale: 1.25, x: f.x, gy: GY + 30, face: f.face, arch: f.arch, hue: f.hue, t: f.t, walk: f.walk, arm: f.arm, swing: f.swing, guard: f.guard && !f.act, stun: f.stun, flash: f.flash, lean: f.lean, dash: f.dash, cast: f.act && f.act.k === 'skill', alpha: f.inv > 0 && f.dashT > 0 ? 0.55 : 1 };
}
const TBTN = [
  { code: 'ArrowLeft', x: 80, y: 632, r: 44, label: '<', touch: true }, { code: 'ArrowRight', x: 200, y: 632, r: 44, label: '>', touch: true },
  { code: 'KeyL', x: 320, y: 632, r: 44, label: 'Guarda', touch: true, hold: true }, { code: 'Space', x: 430, y: 632, r: 44, label: 'Esquiva', touch: true },
  { code: 'KeyU', x: 640, y: 628, r: 44, label: 'U', sk: 0 }, { code: 'KeyI', x: 735, y: 628, r: 44, label: 'I', sk: 1 }, { code: 'KeyO', x: 830, y: 628, r: 44, label: 'O', sk: 2 },
  { code: 'KeyJ', x: 990, y: 640, r: 48, label: 'Leve', touch: true }, { code: 'KeyK', x: 1120, y: 600, r: 52, label: 'Pesado', touch: true },
];
let isTouch = params.get('touch') === '1' || (typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches);

function drawBar(c, x, y, w, h, frac, col, back = '#150f22') {
  c.fillStyle = back; c.fillRect(x, y, w, h); c.fillStyle = col; c.fillRect(x, y, Math.max(0, w * Math.max(0, Math.min(1, frac))), h);
  c.strokeStyle = 'rgba(255,255,255,.35)'; c.lineWidth = 2; c.strokeRect(x, y, w, h);
}
function drawDuel() {
  const D = state.duel, c = ctx; if (!D) return;
  c.save();
  if (D.shake > 0) c.translate((Math.random() - 0.5) * D.shake, (Math.random() - 0.5) * D.shake);
  drawArena(c, D.t);
  for (const tr of D.traps) { // armadilhas/runas
    c.save(); c.translate(tr.x, GY + 34); c.globalAlpha = tr.owner === D.p ? 0.95 : 0.55;
    if (tr.kind === 'runa') { c.strokeStyle = hsl(tr.hue, 90, 70); c.lineWidth = 3; c.beginPath(); c.ellipse(0, 0, 30, 8, 0, 0, 6.3); c.stroke(); star(c, 0, 0, 9, hsl(tr.hue, 90, 70), 6); }
    else for (let i = -2; i <= 2; i++) poly(c, [[i * 8 - 4, 4], [i * 8 + 4, 4], [i * 8, -14 + Math.abs(i) * 3]], '#cfd6df');
    c.restore();
  }
  const order = [D.p, D.e].sort((a, b) => a.x - b.x);
  for (const f of D.e.x > D.p.x ? [D.p, D.e] : [D.e, D.p]) {
    drawFig(c, figOpts(f));
    if (f.act && f.act.t >= f.act.su && f.trail < 1 && (f.act.k === 'light' || f.act.k === 'heavy')) drawTrail(c, { x: f.x, gy: GY + 30, face: f.face, arch: f.arch, trail: f.trail }, f.act.k === 'heavy' ? heavyR(f) : lightR(f));
    if (f.counter > 0) { c.strokeStyle = 'rgba(127,232,255,.8)'; c.lineWidth = 4; c.beginPath(); c.ellipse(f.x, GY - 30, 54, 82, 0, 0, 6.3); c.stroke(); }
    if (f.buffs.length) { c.fillStyle = 'rgba(120,255,160,.9)'; for (let i = 0; i < 3; i++) { const yy = GY - 10 - ((f.t * 60 + i * 40) % 120); c.fillRect(f.x - 20 + i * 18, yy, 3, 8); } }
  }
  for (const pr of D.proj) {
    c.save(); c.translate(pr.x, pr.y + 30);
    if (pr.arrow) { c.rotate(pr.vx < 0 ? Math.PI : 0); limb(c, -30, 0, 14, 0, 4, '#d8d0b8'); poly(c, [[22, 0], [10, -6], [10, 6]], '#e8eef5'); }
    else { const r = pr.big ? 18 : 13; c.fillStyle = hsl(pr.hue, 90, 70, 0.3); c.beginPath(); c.arc(0, 0, r * 1.8, 0, 6.3); c.fill(); circ(c, 0, 0, r, hsl(pr.hue, 90, 70)); circ(c, 0, 0, r * 0.5, '#fff'); limb(c, -pr.vx * 0.04, 0, -r, 0, r, hsl(pr.hue, 90, 70, 0.4)); }
    c.restore();
  }
  for (const f of D.fx) {
    const k = f.t / f.life;
    if (f.type === 'dot') { c.fillStyle = f.col; c.globalAlpha = 1 - k; c.fillRect(f.x, f.y, f.size, f.size); c.globalAlpha = 1; }
    else if (f.type === 'ring') { c.strokeStyle = f.col; c.globalAlpha = 1 - k; c.lineWidth = 6; c.beginPath(); c.ellipse(f.x, f.y + 30, f.r * (0.4 + k * 0.6), f.r * 0.18 * (0.4 + k * 0.6), 0, 0, 6.3); c.stroke(); c.globalAlpha = 1; }
    else if (f.type === 'line') { c.strokeStyle = f.col; c.globalAlpha = 1 - k; c.lineWidth = 4; c.beginPath(); c.moveTo(f.x, f.y + 30); c.lineTo(f.x2, f.y2 + 30); c.stroke(); c.globalAlpha = 1; }
    else if (f.type === 'dust') { c.fillStyle = `rgba(200,180,140,${0.5 * (1 - k)})`; c.beginPath(); c.ellipse(f.x, f.y + 30, 20 + k * 40, 8 + k * 6, 0, 0, 6.3); c.fill(); }
    else if (f.type === 'text') {
      c.globalAlpha = Math.min(1, 2 * (1 - k)); c.font = `bold ${f.size}px ${FONT}`; c.textAlign = 'center'; c.textBaseline = 'middle';
      c.lineWidth = 5; c.strokeStyle = '#120c22'; c.strokeText(f.txt, f.x, f.y); c.fillStyle = f.col; c.fillText(f.txt, f.x, f.y); c.globalAlpha = 1;
    }
  }
  c.restore();
  drawHud(D);
}
function drawHud(D) {
  const c = ctx, P = D.p, E = D.e;
  c.fillStyle = 'rgba(8,6,20,.7)'; c.fillRect(0, 0, W, 104);
  // barras de vida espelhadas
  const bw = 470;
  drawBar(c, 40, 30, bw, 26, P.hp / P.hpMax, P.hp / P.hpMax > 0.3 ? '#4fd76a' : '#f2564a');
  drawBar(c, W - 40 - bw, 30, bw, 26, E.hp / E.hpMax, E.hp / E.hpMax > 0.3 ? '#4fd76a' : '#f2564a');
  // barra do rival cresce da direita para a esquerda
  c.fillStyle = '#150f22'; c.fillRect(W - 40 - bw, 30, bw, 26);
  c.fillStyle = E.hp / E.hpMax > 0.3 ? '#4fd76a' : '#f2564a'; const ew = bw * Math.max(0, E.hp / E.hpMax); c.fillRect(W - 40 - ew, 30, ew, 26);
  c.strokeStyle = 'rgba(255,255,255,.35)'; c.lineWidth = 2; c.strokeRect(W - 40 - bw, 30, bw, 26);
  text(P.nome, 40, 14, 22, '#fff', 'left'); text('Poder ' + P.poder, 40 + bw, 14, 20, '#ffcf4a', 'right');
  text(E.nome, W - 40, 14, 22, '#fff', 'right'); text('Poder ' + E.poder, W - 40 - bw, 14, 20, '#ffcf4a', 'left');
  text(Math.ceil(Math.max(0, P.hp)) + '', 52, 43, 18, '#0d0a18', 'left'); text(Math.ceil(Math.max(0, E.hp)) + '', W - 52, 43, 18, '#0d0a18', 'right');
  // foco
  drawBar(c, 40, 66, 280, 12, P.foco / 100, '#4aa8ff'); drawBar(c, W - 40 - 280, 66, 280, 12, 0, '#4aa8ff');
  c.fillStyle = '#4aa8ff'; c.fillRect(W - 40 - 280 * E.foco / 100, 66, 280 * E.foco / 100, 12);
  text('Foco', 332, 72, 16, '#9fd0ff', 'left');
  // tempo
  c.fillStyle = '#1a1230'; c.beginPath(); c.arc(W / 2, 46, 40, 0, 6.3); c.fill(); c.strokeStyle = '#ffcf4a'; c.lineWidth = 4; c.stroke();
  text(String(Math.max(0, Math.ceil(D.time))), W / 2, 46, 40, D.time < 10 ? '#ff7a6a' : '#fff');
  // habilidades e botões de toque
  for (const b of TBTN) {
    if (!b.touch && b.sk == null) continue; if (b.touch && !isTouch) continue;
    const held = down.has(b.code), id = b.sk != null ? P.skills[b.sk] : null, d = id && SK[id], cd = d ? (P.cd[id] || 0) : 0;
    const ready = d && cd <= 0 && P.foco >= d.foco;
    c.beginPath(); c.arc(b.x, b.y, b.r, 0, 6.3); c.fillStyle = held ? 'rgba(255,207,74,.55)' : 'rgba(18,12,34,.72)'; c.fill();
    c.strokeStyle = d ? (ready ? '#ffcf4a' : '#6a6080') : 'rgba(255,255,255,.4)'; c.lineWidth = 3; c.stroke();
    if (d) {
      iconSkill(c, d.t, b.x, b.y - 4, 34, ready ? '#fff' : '#8a8498');
      if (cd > 0) { c.fillStyle = 'rgba(0,0,0,.55)'; c.beginPath(); c.moveTo(b.x, b.y); c.arc(b.x, b.y, b.r - 2, -Math.PI / 2, -Math.PI / 2 + 6.283 * (cd / d.cd)); c.closePath(); c.fill(); text(cd.toFixed(1), b.x, b.y - 4, 22, '#fff'); }
      text(b.label + ' · ' + d.foco, b.x, b.y + b.r + 16, 16, '#d8d0f0');
    } else text(b.label, b.x, b.y, b.r > 40 ? 18 : 22, '#fff');
  }
  if (!isTouch) text('A/D andar · J leve · K pesado · L guarda · Espaço esquiva · U I O habilidades · P pausa', W / 2, 708, 16, 'rgba(255,255,255,.7)');
  // dica do triângulo
  text('Leve vence Pesado · Pesado quebra Guarda · Guarda (no início) faz PARRY no Leve', W / 2, 126, 17, 'rgba(255,230,160,.8)');
  if (D.intro > 0) {
    const k = D.intro; text(k > 1.0 ? 'PRONTO...' : 'LUTE!', W / 2, 260, 84 + (k < 1 ? (1 - k) * 30 : 0), k > 1.0 ? '#fff' : '#ffcf4a');
    text(`${P.nome}  contra  ${E.nome}`, W / 2, 330, 28, '#d8d0f0'); if (D.rival.estilo) text('Estilo: ' + nomeEstilo(D.rival.estilo) + ' · ' + ESTILO_DICA[D.rival.estilo], W / 2, 372, 20, '#ffe9a8');
  }
  if (D.ended) { text(D.how, W / 2, 230, 70, '#fff'); text(D.winner === 0 ? 'VITÓRIA' : 'DERROTA', W / 2, 310, 64, D.winner === 0 ? '#ffcf4a' : '#ff7a6a'); }
}
