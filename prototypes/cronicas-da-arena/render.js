// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Arte e desenho. A arte é lida de assets/sprites.json: cada personagem pode ser uma imagem estática
// (placeholder, com movimento simulado) OU uma folha de sprite com animações reais (idle/walk/attack/hit/death).
// Trocar a arte = trocar o JSON e os arquivos; o resto do jogo não muda.
const IMG = {};            // cache de imagens
let MANIFEST = { sprites: {} };
function loadImg(src) { return IMG[src] || (IMG[src] = new Promise(res => { const i = new Image(); i.onload = () => res(i); i.onerror = () => res(null); i.src = (window.PACK && window.PACK[src]) || src; })); }
const SPR = {};            // key -> { img, sheet?, aspect, tint cache }
async function loadArt() {
  MANIFEST = { sprites: window.SPRITES || {} };
  const jobs = [];
  for (const [k, d] of Object.entries(MANIFEST.sprites)) jobs.push(loadImg(d.src).then(img => { if (img) SPR[k] = Object.assign({ img, key: k, tints: {} }, d); }));
  for (const b of BIOMES) jobs.push(loadImg(`assets/tex/${b.tex}.webp`).then(img => { b.texImg = img; }));
  for (const n of ['torch', 'torch_stand', 'barrel', 'urn', 'crate_intact', 'crate_damaged', 'stone_well', 'pot', 'chest_closed', 'chest_open', 'door_open', 'door_closed']) jobs.push(loadImg(`assets/prop/${n}.webp`));
  await Promise.all(jobs);
  for (const n of Object.keys(IMG)) IMG[n].then(i => { IMG[n] = i; });
  await Promise.all(Object.values(IMG));
}
const propImg = n => IMG[`assets/prop/${n}.webp`];
const ctxSpell = {}; function spellImg(n) { const k = iconUrl(n); if (!IMG[k]) loadImg(k).then(i => { IMG[k] = i; }); return IMG[k]; }

// tinta (filtro de cor) em cache por sprite
function tinted(sp, filter) {
  if (!filter || filter === 'none') return sp.img;
  if (sp.tints[filter]) return sp.tints[filter];
  const c = document.createElement('canvas'); c.width = sp.img.width; c.height = sp.img.height; const x = c.getContext('2d'); x.filter = filter; x.drawImage(sp.img, 0, 0); sp.tints[filter] = c; return c;
}
function silhouette(sp, col) { // versão de cor sólida para o brilho de dano
  const k = 'sil' + col; if (sp.tints[k]) return sp.tints[k];
  const c = document.createElement('canvas'); c.width = sp.img.width; c.height = sp.img.height; const x = c.getContext('2d'); x.drawImage(sp.img, 0, 0); x.globalCompositeOperation = 'source-in'; x.fillStyle = col; x.fillRect(0, 0, c.width, c.height); sp.tints[k] = c; return c;
}
function spriteKeyFor(u) { return u.kind === 'hero' ? u.img : u.kind === 'boss' ? u.img : u.img; }
// quadro de uma animação (para folhas de sprite). Retorna null se o sprite for estático.
function sheetFrame(sp, anim, t) {
  if (!sp.anims) return null; const a = sp.anims[anim] || sp.anims.idle; if (!a) return null;
  const f = a.loop === false ? Math.min(a.frames - 1, Math.floor(t * a.fps)) : Math.floor(t * a.fps) % a.frames;
  return { sx: (a.col0 || 0) * sp.fw + f * sp.fw, sy: a.row * sp.fh, sw: sp.fw, sh: sp.fh };
}

// ---- cenário por bioma --------------------------------------------------------------------------------------
const FLOOR = {};
function floorFor(bi) {
  if (FLOOR[bi]) return FLOOR[bi]; const b = BIOMES[bi], c = document.createElement('canvas'); c.width = 1280; c.height = 720; const x = c.getContext('2d');
  // céu / fundo
  const g = x.createLinearGradient(0, 0, 0, 330); g.addColorStop(0, b.sky[0]); g.addColorStop(1, b.sky[1]); x.fillStyle = g; x.fillRect(0, 0, 1280, 720);
  const hs = hashStr(b.id);
  for (let l = 0; l < 3; l++) { // silhuetas de colinas/árvores em camadas
    x.fillStyle = `rgba(8,10,20,${0.35 + l * 0.2})`; x.beginPath(); x.moveTo(0, 330);
    for (let px = 0; px <= 1280; px += 40) { const hh = 40 + ((hs >> l) % 30) + Math.sin(px * 0.011 + l * 2 + hs) * 30 + Math.sin(px * 0.037 + l) * 14; x.lineTo(px, 300 - hh + l * 36); }
    x.lineTo(1280, 340); x.closePath(); x.fill();
  }
  if (b.id === 'floresta' || b.id === 'tundra') for (let i = 0; i < 16; i++) { const tx = 40 + i * 80 + ((hs * (i + 1)) % 30), ty = 270 + (i % 3) * 14, th = 90 + (i * 37) % 50; x.fillStyle = b.id === 'tundra' ? '#dfeaf5' : '#10301f'; x.beginPath(); x.moveTo(tx, ty - th); x.lineTo(tx + 26, ty); x.lineTo(tx - 26, ty); x.fill(); x.beginPath(); x.moveTo(tx, ty - th * 0.65); x.lineTo(tx + 34, ty + 10); x.lineTo(tx - 34, ty + 10); x.fill(); }
  if (b.id === 'vulcao') { x.fillStyle = '#3a0e08'; x.beginPath(); x.moveTo(820, 330); x.lineTo(990, 130); x.lineTo(1160, 330); x.fill(); const lg = x.createLinearGradient(0, 130, 0, 330); lg.addColorStop(0, 'rgba(255,140,40,.9)'); lg.addColorStop(1, 'rgba(255,60,0,0)'); x.fillStyle = lg; x.fillRect(975, 132, 30, 120); }
  if (b.id === 'cripta') { x.fillStyle = '#0c0618'; for (let i = 0; i < 9; i++) { const px = 60 + i * 150; x.fillRect(px, 130, 36, 210); x.beginPath(); x.arc(px + 75, 190, 40, Math.PI, 0); x.lineTo(px + 115, 340); x.lineTo(px + 36, 340); x.fill(); } }
  if (b.id === 'deserto') { x.fillStyle = 'rgba(60,20,8,.6)'; x.beginPath(); x.moveTo(0, 330); x.quadraticCurveTo(300, 200, 640, 300); x.quadraticCurveTo(980, 220, 1280, 320); x.lineTo(1280, 340); x.lineTo(0, 340); x.fill(); }
  // chão: textura do bioma em elipse grande, com perspectiva (achatada) e borda de pedra
  const cx = ARENA.cx, cy = ARENA.cy; x.save();
  x.fillStyle = '#10121c'; x.fillRect(0, 330, 1280, 390);
  x.beginPath(); x.ellipse(cx, cy + 8, ARENA.rx + 90, ARENA.ry + 70, 0, 0, 6.3); x.clip();
  if (b.texImg) { const pat = document.createElement('canvas'); pat.width = pat.height = 256; const px = pat.getContext('2d'); if (b.tint !== 'none') px.filter = b.tint; px.drawImage(b.texImg, 0, 0, 256, 256); const p = x.createPattern(pat, 'repeat'); x.save(); x.translate(cx - 700, cy - 300); x.scale(1, 0.5); x.fillStyle = p; x.fillRect(0, 0, 1400, 1200); x.restore(); }
  const vg = x.createRadialGradient(cx, cy, 60, cx, cy, ARENA.rx + 120); vg.addColorStop(0, 'rgba(0,0,0,0)'); vg.addColorStop(1, 'rgba(0,0,0,.65)'); x.fillStyle = vg; x.fillRect(0, 180, 1280, 540); x.restore();
  // anel de pedra
  for (let k = 0; k < 2; k++) { x.strokeStyle = k ? 'rgba(120,112,100,.9)' : 'rgba(30,26,22,.9)'; x.lineWidth = k ? 6 : 14; x.beginPath(); x.ellipse(cx, cy + 8, ARENA.rx + 90, ARENA.ry + 70, 0, 0, 6.3); x.stroke(); }
  // runa dourada central
  x.save(); x.translate(cx, cy + 6); x.scale(1, 0.34); x.strokeStyle = 'rgba(255,205,100,.35)'; x.lineWidth = 5; x.beginPath(); x.arc(0, 0, 170, 0, 6.3); x.stroke(); x.beginPath(); x.arc(0, 0, 120, 0, 6.3); x.stroke();
  for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; x.beginPath(); x.moveTo(Math.cos(a) * 120, Math.sin(a) * 120); x.lineTo(Math.cos(a) * 170, Math.sin(a) * 170); x.stroke(); } x.restore();
  FLOOR[bi] = c; return c;
}
// partículas ambientais por bioma
const AMB = []; function ambInit() { for (let i = 0; i < 70; i++) AMB.push({ x: Math.random() * 1280, y: Math.random() * 720, v: 0.3 + Math.random(), p: Math.random() * 6 }); }
ambInit();
function drawAmbient(c, bi, t) {
  const b = BIOMES[bi]; c.save();
  for (const a of AMB) {
    let x = a.x, y = a.y;
    if (b.fx === 'snow') { y = (a.y + t * 40 * a.v) % 720; x = a.x + Math.sin(t + a.p) * 20; c.fillStyle = 'rgba(255,255,255,.75)'; c.beginPath(); c.arc(x, y, 1.5 + a.v, 0, 6.3); c.fill(); }
    else if (b.fx === 'embers') { y = 720 - ((a.y + t * 50 * a.v) % 720); x = a.x + Math.sin(t * 2 + a.p) * 14; c.fillStyle = `rgba(255,${120 + a.v * 60},40,.8)`; c.fillRect(x, y, 2.5, 2.5); }
    else if (b.fx === 'fireflies') { x = a.x + Math.sin(t * 0.6 + a.p) * 30; y = 200 + (a.y % 420) + Math.cos(t * 0.5 + a.p) * 20; c.fillStyle = `rgba(190,255,120,${0.3 + 0.5 * Math.abs(Math.sin(t * 2 + a.p))})`; c.beginPath(); c.arc(x, y, 2.2, 0, 6.3); c.fill(); }
    else if (b.fx === 'wisps') { x = a.x + Math.sin(t * 0.4 + a.p) * 40; y = 160 + (a.y % 480) - (t * 10 * a.v) % 60; c.fillStyle = `rgba(190,150,255,${0.2 + 0.3 * Math.abs(Math.sin(t + a.p))})`; c.beginPath(); c.arc(x, y, 3 + a.v * 2, 0, 6.3); c.fill(); }
    else { x = (a.x + t * 60 * a.v) % 1280; y = 300 + (a.y % 380); c.fillStyle = 'rgba(255,220,160,.25)'; c.fillRect(x, y, 14, 2); }
  } c.restore();
}
function drawProps(c, bi, t) {
  const b = BIOMES[bi], spots = [[150, 330, 'torch_stand', 78], [1130, 330, 'torch_stand', 78], [60, 470, b.prop[1], 70], [1220, 480, b.prop[2], 70], [260, 600, b.prop[1] === 'barrel' ? 'barrel' : 'urn', 60], [1040, 610, 'urn', 60]];
  for (const [x, y, n, h] of spots) { const im = propImg(n); if (!im) continue; const w = im.width * h / im.height; c.fillStyle = 'rgba(0,0,0,.35)'; c.beginPath(); c.ellipse(x, y, w * 0.45, 7, 0, 0, 6.3); c.fill(); c.drawImage(im, x - w / 2, y - h, w, h); if (n === 'torch_stand') { const g = c.createRadialGradient(x, y - h * 0.8, 4, x, y - h * 0.8, 130); g.addColorStop(0, `rgba(255,170,70,${0.35 + 0.08 * Math.sin(t * 9 + x)})`); g.addColorStop(1, 'rgba(255,170,70,0)'); c.globalCompositeOperation = 'lighter'; c.fillStyle = g; c.fillRect(x - 130, y - h * 0.8 - 130, 260, 260); c.globalCompositeOperation = 'source-over'; } }
}

// ---- desenho de unidades -------------------------------------------------------------------------------------------
function unitSprite(u) { return SPR[u.img] || SPR[u.kind === 'hero' ? CLASSES[u.cls].img : null]; }
function drawUnit(c, u, t) {
  const sp = unitSprite(u); const depth = 0.82 + 0.3 * clamp((u.y - (ARENA.cy - ARENA.ry)) / (2 * ARENA.ry), 0, 1);
  const h = u.h * depth, aspect = sp ? (sp.fw ? sp.fw / sp.fh : sp.img.width / sp.img.height) : 0.6, w = h * aspect;
  const dead = u.dead, dk = dead ? Math.min(1, u.deadT / 0.7) : 0, alpha = dead ? 1 - clamp((u.deadT - 0.4) / 0.8, 0, 1) : 1;
  const bob = dead ? 0 : u.moving ? Math.abs(Math.sin(u.t * 11)) * 6 : Math.sin(u.t * 2.6) * 2;
  const act = u.action ? u.action.t / u.action.dur : 0, lunge = u.action && !dead ? Math.sin(act * Math.PI) * (u.action.type === 'attack' || u.action.type === 'arc' ? 22 : 8) * depth : 0;
  c.save(); c.globalAlpha = alpha;
  // sombra
  c.fillStyle = 'rgba(0,0,0,.4)'; c.beginPath(); c.ellipse(u.x, u.y + 2, w * 0.38, h * 0.07, 0, 0, 6.3); c.fill();
  if (u.fly) { /* morcego flutua */ }
  const lift = u.fly ? 40 * depth + Math.sin(u.t * 6) * 6 : 0;
  c.translate(u.x + u.face * lunge, u.y - lift); if (dead) c.rotate(u.face * dk * 1.4);
  const sq = u.action ? 1 + Math.sin(act * Math.PI) * 0.05 : 1; c.scale(u.face * (u.dash ? 1.12 : 1) * sq, (1 - (u.moving ? 0 : 0)) / sq);
  const tilt = u.moving ? Math.sin(u.t * 11) * 0.05 : 0; c.rotate(tilt);
  if (sp) {
    const filt = u.filter || (u.kind === 'mob' ? BIOME_FILTER[u.biome] : 'none'); let src = tinted(sp, filt), fr = null;
    if (sp.anims) { const an = dead ? 'death' : u.action ? (u.action.type === 'attack' || u.action.type === 'arc' ? 'attack' : 'cast') : u.moving ? 'walk' : 'idle'; fr = sheetFrame(sp, MANIFEST.sprites[u.img].anims[an] ? an : 'idle', an === 'death' ? u.deadT : u.t); }
    if (fr) c.drawImage(src, fr.sx, fr.sy, fr.sw, fr.sh, -w / 2, -h - bob, w, h); else c.drawImage(src, -w / 2, -h - bob, w, h);
    if (u.flash > 0) { c.globalAlpha = alpha * Math.min(0.85, u.flash * 8); c.drawImage(silhouette(sp, '#ffffff'), -w / 2, -h - bob, w, h); c.globalAlpha = alpha; }
    if (u.st.freeze) { c.globalAlpha = alpha * 0.55; c.globalCompositeOperation = 'source-atop'; c.drawImage(silhouette(sp, '#8fe4ff'), -w / 2, -h - bob, w, h); c.globalCompositeOperation = 'source-over'; c.globalAlpha = alpha; }
  }
  c.restore();
  if (dead) return;
  // barra de vida e status
  const bw = Math.max(46, Math.min(110, w * 0.7)), by = u.y - h - 14 - lift;
  if (u.kind !== 'hero' || A_SHOWHERO) {
    c.fillStyle = 'rgba(0,0,0,.65)'; c.fillRect(u.x - bw / 2 - 1, by - 1, bw + 2, 8); c.fillStyle = u.kind === 'hero' ? '#4fd76a' : u.kind === 'boss' ? '#ff5a5a' : u.elite ? '#ffb43a' : '#e0453a'; c.fillRect(u.x - bw / 2, by, bw * clamp(u.hp / u.hpMax, 0, 1), 6);
    if (u.shield > 0) { c.fillStyle = 'rgba(140,220,255,.9)'; c.fillRect(u.x - bw / 2, by - 4, bw * clamp(u.shield / u.hpMax, 0, 1), 3); }
  }
  let ix = u.x - 14 * Object.keys(u.st).length / 2 * 0; let k = 0; for (const [s, e] of Object.entries(u.st)) { const col = { burn: '#ff8a3a', slow: '#7fd8ff', freeze: '#bff', stun: '#ffe45a', curse: '#c07cff', mark: '#ff4a5a', weak: '#9c9' }[s]; c.fillStyle = col; c.beginPath(); c.arc(u.x - bw / 2 + 5 + k * 12, by - 10, 4, 0, 6.3); c.fill(); k++; }
  if (u.kind === 'boss' || u.name && u.kind === 'hero') { c.font = '600 17px Georgia, serif'; c.textAlign = 'center'; c.lineWidth = 4; c.strokeStyle = '#0b0818'; c.strokeText(u.name, u.x, by - 16); c.fillStyle = u.team ? '#ffd0d0' : '#fff'; c.fillText(u.name, u.x, by - 16); }
}
let A_SHOWHERO = true;
function drawFx(c, A) {
  c.save(); c.globalCompositeOperation = 'lighter';
  for (const t of A.tele) { const k = t.t / t.dur; c.fillStyle = t.c + '33'; c.strokeStyle = t.c; c.lineWidth = 3; c.beginPath(); c.ellipse(t.x, t.y, t.r, t.r * 0.45, 0, 0, 6.3); c.fill(); c.globalAlpha = 0.9; c.stroke(); c.fillStyle = t.c + '66'; c.beginPath(); c.ellipse(t.x, t.y, t.r * Math.min(1, k), t.r * 0.45 * Math.min(1, k), 0, 0, 6.3); c.fill(); c.globalAlpha = 1; }
  for (const f of A.fx) {
    const k = f.t / f.life; c.globalAlpha = 1 - k;
    if (f.type === 'nova') { c.strokeStyle = f.c; c.lineWidth = f.ult ? 14 : 8; c.beginPath(); c.ellipse(f.x, f.y, f.r * (0.2 + k * 0.8), f.r * 0.45 * (0.2 + k * 0.8), 0, 0, 6.3); c.stroke(); const g = c.createRadialGradient(f.x, f.y, 0, f.x, f.y, f.r * k); g.addColorStop(0, f.c + '00'); g.addColorStop(1, f.c + '55'); c.fillStyle = g; c.beginPath(); c.ellipse(f.x, f.y, f.r * k, f.r * 0.45 * k, 0, 0, 6.3); c.fill(); }
    else if (f.type === 'ring') { c.strokeStyle = f.c; c.lineWidth = 5; c.beginPath(); c.ellipse(f.x, f.y, f.r * (0.3 + k), f.r * 0.45 * (0.3 + k), 0, 0, 6.3); c.stroke(); }
    else if (f.type === 'arc') { c.strokeStyle = f.c; c.lineWidth = 14 * (1 - k) + 2; c.lineCap = 'round'; c.beginPath(); c.arc(f.x, f.y, f.r * 0.8, f.a - 1.0 + k * 0.4, f.a + 1.0 + k * 0.4); c.stroke(); }
    else if (f.type === 'bolt') { c.strokeStyle = f.c; c.lineWidth = 3 + 3 * (1 - k); c.beginPath(); c.moveTo(f.x, f.y); const n = 6; for (let i = 1; i < n; i++) { const tt = i / n; c.lineTo(f.x + (f.x2 - f.x) * tt + (Math.random() - 0.5) * 22, f.y + (f.y2 - f.y) * tt + (Math.random() - 0.5) * 22); } c.lineTo(f.x2, f.y2); c.stroke(); }
    else if (f.type === 'spark') { c.fillStyle = f.c; for (let i = 0; i < 6; i++) { const a = i * 1.05 + f.t * 3; c.fillRect(f.x + Math.cos(a) * 20 * k - 2, f.y + Math.sin(a) * 20 * k - 2, 4, 4); } }
    else if (f.type === 'aura') { const u = f.u; c.strokeStyle = f.c; c.lineWidth = 5; c.beginPath(); c.ellipse(u.x, u.y, 50 * (0.5 + k), 20 * (0.5 + k), 0, 0, 6.3); c.stroke(); c.fillStyle = f.c; for (let i = 0; i < 5; i++) c.fillRect(u.x - 30 + i * 15, u.y - k * 110 - i * 8, 3, 8); }
  }
  for (const p of A.proj) { c.globalAlpha = 1; const g = c.createRadialGradient(p.x, p.y, 0, p.x, p.y, p.arrow ? 16 : 22); g.addColorStop(0, '#fff'); g.addColorStop(0.35, p.c); g.addColorStop(1, p.c + '00'); c.fillStyle = g; c.beginPath(); c.arc(p.x, p.y, p.arrow ? 16 : 22, 0, 6.3); c.fill(); c.strokeStyle = p.c; c.lineWidth = 4; c.beginPath(); c.moveTo(p.x, p.y); c.lineTo(p.x - p.vx * 0.05, p.y - p.vy * 0.05); c.stroke(); }
  c.restore();
}
function drawArenaScene(c, A, bi) {
  const t = A.t; c.drawImage(floorFor(bi), 0, 0); drawProps(c, bi, t);
  const list = A.units.slice().sort((a, b) => a.y - b.y);
  c.save(); if (A.shake > 0) c.translate((Math.random() - 0.5) * A.shake, (Math.random() - 0.5) * A.shake);
  for (const u of list) drawUnit(c, u, t); drawFx(c, A);
  for (const p of A.pops) { const k = p.t / 0.9; c.globalAlpha = 1 - k * k; c.font = `bold ${p.big ? 32 : 22}px Georgia, serif`; c.textAlign = 'center'; c.lineWidth = 5; c.strokeStyle = '#0b0818'; c.strokeText(p.txt, p.x, p.y - k * 56); c.fillStyle = p.col; c.fillText(p.txt, p.x, p.y - k * 56); c.globalAlpha = 1; }
  c.restore(); drawAmbient(c, bi, t);
  const v = c.createRadialGradient(640, 400, 260, 640, 400, 760); v.addColorStop(0, 'rgba(0,0,0,0)'); v.addColorStop(1, 'rgba(0,0,0,.55)'); c.fillStyle = v; c.fillRect(0, 0, 1280, 720);
}
