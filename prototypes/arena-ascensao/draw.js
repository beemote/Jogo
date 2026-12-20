// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Desenho: lutadores, arena, ícones (tudo em código, sem emoji) ------------------------------
function hsl(h, s, l, a = 1) { return `hsla(${Math.round(h)},${Math.round(s)}%,${Math.round(Math.max(0, Math.min(98, l)))}%,${a})`; }
function limb(c, x1, y1, x2, y2, w, col) {
  c.strokeStyle = col; c.lineWidth = w; c.lineCap = 'round'; c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke();
}
function poly(c, pts, fill, stroke) {
  c.beginPath(); pts.forEach((p, i) => i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1])); c.closePath();
  if (fill) { c.fillStyle = fill; c.fill(); } if (stroke) { c.strokeStyle = stroke; c.lineWidth = 2; c.stroke(); }
}
function circ(c, x, y, r, fill) { c.beginPath(); c.arc(x, y, r, 0, Math.PI * 2); c.fillStyle = fill; c.fill(); }
function star(c, x, y, r, fill, pts = 5) {
  c.beginPath();
  for (let i = 0; i < pts * 2; i++) {
    const a = -Math.PI / 2 + i * Math.PI / pts, rr = i % 2 ? r * 0.45 : r;
    c.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr);
  }
  c.closePath(); c.fillStyle = fill; c.fill();
}

const SIZE = { colosso: 1.28, espada: 1, lanca: 1.04, monge: 0.96, arco: 0.98, mago: 1.0 };
// o: {x, gy, face, arch, hue, t, walk(0..1), arm(angle), swing(0..1), guard, stun, flash, lean, alpha, dash, cast}
function drawFig(c, o) {
  const s = (o.scale || 1) * (SIZE[o.arch] || 1), h = o.hue, fl = o.flash || 0, t = o.t || 0;
  const main = hsl(h, 55, 44 + fl * 45), dark = hsl(h, 50, 27 + fl * 45), lite = hsl(h, 65, 66 + fl * 30);
  const skin = hsl(28 + (h % 20), 50, 72 + fl * 20), metal = hsl(210, 12, 80 + fl * 15), gold = hsl(44, 85, 58 + fl * 20);
  c.save(); c.globalAlpha = o.alpha == null ? 1 : o.alpha;
  // sombra no chão
  c.fillStyle = 'rgba(0,0,0,.38)'; c.beginPath(); c.ellipse(o.x, o.gy + 2, 40 * s, 9 * s, 0, 0, Math.PI * 2); c.fill();
  c.translate(o.x, o.gy); c.scale(o.face * s, s);
  const walk = o.walk || 0, ph = t * 11;
  const bob = o.stun > 0 ? 0 : (walk ? Math.abs(Math.sin(ph)) * -3 : Math.sin(t * 3) * 1.6);
  const lean = (o.lean || 0) + (o.dash ? 14 : 0) + (o.guard ? -4 : 0);
  const big = o.arch === 'colosso';
  const tw = big ? 38 : o.arch === 'mago' ? 26 : 30;
  const hipY = -52 + bob, shY = -92 + bob;
  // perna de trás
  const sw = walk ? Math.sin(ph) * 15 : 0, stance = o.guard ? 8 : 0;
  limb(c, -3, hipY, -10 - sw - stance, -2, big ? 15 : 11, dark);
  // braço de trás
  const backA = o.guard ? -1.0 : 1.15;
  limb(c, -2 + lean * 0.7, shY + 4, -2 + lean * 0.7 + Math.cos(backA) * 28, shY + 4 + Math.sin(backA) * 28, big ? 12 : 9, skin);
  // torso
  poly(c, [[-tw / 2 + lean * 0.2, hipY], [tw / 2 + lean * 0.2, hipY], [tw / 2 - 2 + lean * 0.9, shY], [-tw / 2 + 2 + lean * 0.9, shY]], main, dark);
  poly(c, [[-tw / 2 + lean * 0.2, hipY - 4], [tw / 2 + lean * 0.2, hipY - 4], [tw / 2 + lean * 0.2, hipY + 4], [-tw / 2 + lean * 0.2, hipY + 4]], dark);
  if (o.arch === 'espada') poly(c, [[-6 + lean * 0.9, shY], [8 + lean * 0.9, shY], [3 + lean * 0.5, shY + 24], [-6 + lean * 0.5, shY + 22]], gold);
  if (o.arch === 'mago') poly(c, [[-tw / 2 - 2, hipY], [tw / 2 + 2, hipY], [tw / 2 + 8, hipY + 36], [-tw / 2 - 8, hipY + 36]], main, dark);
  if (o.arch === 'colosso') { poly(c, [[-tw / 2, shY], [tw / 2, shY], [tw / 2 + 8, shY + 8], [-tw / 2 - 8, shY + 8]], metal, dark); }
  // perna da frente
  limb(c, 4, hipY, 10 + sw + stance, -2, big ? 15 : 11, main);
  circ(c, 12 + sw + stance, -1, big ? 8 : 6, dark);
  // cabeça
  const hx = lean * 1.1, hy = -108 + bob, hr = big ? 16 : 13;
  circ(c, hx, hy, hr, skin);
  headgear(c, o.arch, hx, hy, hr, main, dark, lite, gold, metal, skin);
  circ(c, hx + 6, hy - 1, 2, '#1a1424'); // olho
  // braço da frente + arma
  const a = o.arm == null ? 0.5 : o.arm;
  const shx = 3 + lean * 0.8, shyy = shY + 4, L = big ? 38 : 34;
  const hxd = shx + Math.cos(a) * L, hyd = shyy + Math.sin(a) * L;
  limb(c, shx, shyy, hxd, hyd, big ? 13 : 10, skin);
  weapon(c, o, hxd, hyd, a, { main, dark, lite, gold, metal, skin });
  if (o.guard) { // escudo de energia
    c.strokeStyle = 'rgba(140,210,255,.85)'; c.lineWidth = 5; c.beginPath(); c.arc(shx + 16, shY + 22, 52, -1.0, 1.0); c.stroke();
    c.strokeStyle = 'rgba(190,235,255,.25)'; c.lineWidth = 16; c.beginPath(); c.arc(shx + 16, shY + 22, 52, -1.0, 1.0); c.stroke();
  }
  if (o.stun > 0) for (let i = 0; i < 3; i++) { const aa = t * 6 + i * 2.1; star(c, hx + Math.cos(aa) * 22, hy - 24 + Math.sin(aa) * 6, 5, '#ffe45e'); }
  c.restore();
}
function headgear(c, arch, hx, hy, hr, main, dark, lite, gold, metal, skin) {
  if (arch === 'espada') { circ(c, hx - 2, hy - 4, hr, dark); circ(c, hx + 3, hy + 1, hr - 1, skin); poly(c, [[hx - 12, hy + 2], [hx - 26, hy + 8], [hx - 24, hy + 14], [hx - 10, hy + 8]], '#c8323c'); }
  if (arch === 'lanca') { poly(c, [[hx - 12, hy - 4], [hx + 12, hy - 4], [hx + 12, hy - 9], [hx - 12, hy - 9]], gold); circ(c, hx - 15, hy + 2, 6, dark); limb(c, hx - 14, hy, hx - 26, hy + 16, 6, dark); }
  if (arch === 'monge') { poly(c, [[hx - 13, hy - 5], [hx + 13, hy - 5], [hx + 13, hy - 10], [hx - 13, hy - 10]], '#e8e0c8'); poly(c, [[hx - 13, hy - 6], [hx - 26, hy + 2], [hx - 22, hy + 6], [hx - 12, hy - 2]], '#e8e0c8'); }
  if (arch === 'arco') { poly(c, [[hx - 15, hy + 6], [hx - 6, hy - 18], [hx + 8, hy - 16], [hx + 15, hy + 4], [hx + 2, hy - 6]], main, dark); circ(c, hx + 4, hy + 2, hr - 3, skin); }
  if (arch === 'mago') { poly(c, [[hx - 18, hy - 7], [hx + 18, hy - 7], [hx + 3, hy - 44], [hx - 4, hy - 38]], main, dark); poly(c, [[hx - 18, hy - 7], [hx + 18, hy - 7], [hx + 18, hy - 12], [hx - 18, hy - 12]], gold); poly(c, [[hx - 6, hy + 8], [hx + 8, hy + 8], [hx + 4, hy + 26], [hx - 4, hy + 24]], '#d8d8e8'); }
  if (arch === 'colosso') { poly(c, [[hx - 16, hy + 2], [hx + 16, hy + 2], [hx + 14, hy - 12], [hx - 14, hy - 12]], metal, dark); poly(c, [[hx - 14, hy - 8], [hx - 28, hy - 26], [hx - 20, hy - 6]], '#e8e0c8'); poly(c, [[hx + 14, hy - 8], [hx + 28, hy - 26], [hx + 20, hy - 6]], '#e8e0c8'); }
}
function weapon(c, o, x, y, a, p) {
  const sw = o.swing || 0;
  c.save(); c.translate(x, y);
  if (o.arch === 'espada') {
    c.rotate(a - 0.25); poly(c, [[-4, -3], [66, -2], [74, 0], [66, 3], [-4, 3]], p.metal, '#7a8494'); poly(c, [[-2, -9], [4, -9], [4, 9], [-2, 9]], p.gold);
  } else if (o.arch === 'lanca') {
    c.rotate(a - 0.1); limb(c, -34, 0, 112, 0, 5, '#7a5a3a'); poly(c, [[112, -7], [136, 0], [112, 7]], p.metal, '#7a8494'); circ(c, 110, 0, 4, p.gold);
  } else if (o.arch === 'monge') {
    circ(c, 4, 0, 9, '#f0e6cf'); circ(c, 4, 0, 9, 'rgba(255,170,60,' + (0.1 + sw * 0.5) + ')');
  } else if (o.arch === 'arco') {
    c.rotate(a - 0.1); c.strokeStyle = '#8a5a30'; c.lineWidth = 5; c.beginPath(); c.arc(8, 0, 36, -1.25, 1.25); c.stroke();
    c.strokeStyle = '#e8e0c8'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(8 + Math.cos(-1.25) * 36, Math.sin(-1.25) * 36); c.lineTo(8 - 6 - sw * 14, 0); c.lineTo(8 + Math.cos(1.25) * 36, Math.sin(1.25) * 36); c.stroke();
    if (o.cast || sw > 0) limb(c, -6 - sw * 14, 0, 44, 0, 2.5, '#d8d0b8');
  } else if (o.arch === 'mago') {
    c.rotate(a - 1.2); limb(c, -30, 0, 70, 0, 5, '#6a4a2a'); const g = 0.6 + 0.4 * Math.sin((o.t || 0) * 6) + sw;
    c.fillStyle = hsl(o.hue, 90, 70, 0.25 + g * 0.2); c.beginPath(); c.arc(76, 0, 16 + g * 4, 0, 6.3); c.fill(); circ(c, 76, 0, 8, hsl(o.hue, 90, 75));
  } else if (o.arch === 'colosso') {
    c.rotate(a - 0.3); limb(c, -10, 0, 86, 0, 8, '#6a4a2a'); poly(c, [[70, -22], [108, -22], [108, 22], [70, 22]], '#7e8794', '#4a5260'); poly(c, [[70, -22], [108, -22], [108, -14], [70, -14]], '#a4acb8');
  }
  c.restore();
}
// golpe visível (rastro do ataque)
function drawTrail(c, o, reach) {
  c.save(); c.translate(o.x, o.gy - 70 * (SIZE[o.arch] || 1)); c.scale(o.face, 1);
  const k = o.trail; // 0..1
  c.strokeStyle = `rgba(255,236,170,${0.8 * (1 - k)})`; c.lineWidth = 10 * (1 - k) + 2; c.lineCap = 'round';
  c.beginPath(); c.arc(0, 8, reach * 0.8, -1.2 + k * 0.4, 0.9 + k * 0.4); c.stroke();
  c.restore();
}

// ---- arena -----------------------------------------------------------------------------------------
const GY = 500; // linha do chão (px)
function hash(n) { const x = Math.sin(n * 127.1) * 43758.5453; return x - Math.floor(x); }
let bgCache = null;
function buildBg() {
  const b = document.createElement('canvas'); b.width = W; b.height = H; const c = b.getContext('2d');
  let g = c.createLinearGradient(0, 0, 0, GY); g.addColorStop(0, '#0d0b22'); g.addColorStop(0.55, '#1b1740'); g.addColorStop(1, '#2a2058');
  c.fillStyle = g; c.fillRect(0, 0, W, GY);
  // estrelas
  for (let i = 0; i < 70; i++) circ(c, hash(i) * W, hash(i + 90) * 130, 0.8 + hash(i + 7) * 1.2, `rgba(255,255,255,${0.2 + hash(i + 3) * 0.5})`);
  // muralha de arcos
  c.fillStyle = '#2a2542'; c.fillRect(0, 150, W, GY - 150);
  for (let i = 0; i < 9; i++) {
    const x = 40 + i * 150; c.fillStyle = '#17132c'; c.beginPath(); c.moveTo(x, 330); c.lineTo(x, 230); c.arc(x + 55, 230, 55, Math.PI, 0); c.lineTo(x + 110, 330); c.fill();
    c.fillStyle = '#383158'; c.fillRect(x - 12, 150, 12, 180); c.fillRect(x + 110, 150, 12, 180);
  }
  // plateia em silhueta, 3 fileiras
  for (let r = 0; r < 3; r++) {
    const y = 340 + r * 44; c.fillStyle = ['#120f26', '#0e0b1e', '#0a0816'][r]; c.fillRect(0, y, W, 60);
    for (let i = 0; i < 52; i++) {
      const x = i * 26 + (r % 2) * 13 + hash(i + r * 60) * 6, hh = 8 + hash(i * 3 + r) * 3;
      circ(c, x, y + 12, hh, ['#2b2547', '#231e3c', '#1c1730'][r]);
      c.fillRect(x - 8, y + 18, 16, 14);
      if (hash(i * 7 + r) > 0.86) { c.fillStyle = hsl(hash(i) * 360, 60, 50); c.fillRect(x + 6, y - 6, 3, 18); poly(c, [[x + 9, y - 6], [x + 22, y - 1], [x + 9, y + 4]], hsl(hash(i) * 360, 60, 50)); }
    }
  }
  // chão de areia
  g = c.createLinearGradient(0, GY - 6, 0, H); g.addColorStop(0, '#6e5636'); g.addColorStop(0.15, '#8d7248'); g.addColorStop(1, '#3a2c1c');
  c.fillStyle = g; c.fillRect(0, GY - 6, W, H - GY + 6);
  c.fillStyle = '#4a3a24'; c.fillRect(0, GY - 8, W, 4);
  // runa dourada no chão (sinal da Arena)
  c.save(); c.translate(W / 2, GY + 64); c.scale(1, 0.22);
  c.strokeStyle = 'rgba(255,205,90,.55)'; c.lineWidth = 7; c.beginPath(); c.arc(0, 0, 250, 0, 6.3); c.stroke();
  c.lineWidth = 4; c.beginPath(); c.arc(0, 0, 200, 0, 6.3); c.stroke();
  for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; limb(c, Math.cos(a) * 200, Math.sin(a) * 200, Math.cos(a) * 250, Math.sin(a) * 250, 5, 'rgba(255,205,90,.55)'); }
  star(c, 0, 0, 120, 'rgba(255,205,90,.35)', 4);
  c.restore();
  // tochas
  for (const x of [70, 1210]) {
    const gr = c.createRadialGradient(x, 300, 4, x, 300, 150); gr.addColorStop(0, 'rgba(255,170,70,.5)'); gr.addColorStop(1, 'rgba(255,170,70,0)');
    c.fillStyle = gr; c.fillRect(x - 150, 150, 300, 300);
    c.fillStyle = '#4a3a2a'; c.fillRect(x - 5, 305, 10, 70);
  }
  bgCache = b;
}
function drawArena(c, t) {
  if (!bgCache) buildBg();
  c.drawImage(bgCache, 0, 0, W, H);
  for (const x of [70, 1210]) { // chamas animadas
    const f = Math.sin(t * 9 + x) * 4;
    poly(c, [[x - 11, 305], [x + 11, 305], [x + 5 + f, 270], [x + f, 252]], '#ff8a2a'); poly(c, [[x - 6, 305], [x + 6, 305], [x + f * 0.5, 276]], '#ffd36a');
  }
}

// ---- ícones ------------------------------------------------------------------------------------
function iconSkill(c, kind, x, y, s, col) {
  c.save(); c.translate(x, y); c.scale(s / 24, s / 24); c.strokeStyle = col; c.fillStyle = col; c.lineWidth = 3; c.lineCap = 'round'; c.lineJoin = 'round';
  const L = (a, b, d, e) => { c.beginPath(); c.moveTo(a, b); c.lineTo(d, e); c.stroke(); };
  if (kind === 'lunge') { L(-14, 0, 10, 0); poly(c, [[14, 0], [4, -8], [4, 8]], col); L(-14, -8, -6, -8); L(-14, 8, -6, 8); }
  else if (kind === 'counter') { c.beginPath(); c.arc(0, 0, 13, Math.PI * 0.8, Math.PI * 2.2); c.stroke(); poly(c, [[10, -12], [16, -2], [6, -3]], col); L(-4, 0, 6, 10); }
  else if (kind === 'buff') { poly(c, [[0, -14], [12, 2], [4, 2], [4, 13], [-4, 13], [-4, 2], [-12, 2]], col); }
  else if (kind === 'burst') { star(c, 0, 0, 15, col, 8); }
  else if (kind === 'rapid') { L(-12, 10, 2, -10); L(-4, 12, 10, -8); L(4, 14, 16, -4); }
  else if (kind === 'pull') { c.beginPath(); c.arc(4, 0, 10, -1.6, 3.4); c.stroke(); L(-14, 0, -4, 0); poly(c, [[-4, -6], [-4, 6], [2, 0]], col); }
  else if (kind === 'proj') { circ(c, 6, 0, 8, col); L(-14, 0, -4, 0); L(-12, -6, -4, -3); L(-12, 6, -4, 3); }
  else if (kind === 'volley') { for (const dy of [-9, 0, 9]) { L(-12, dy, 10, dy); poly(c, [[14, dy], [8, dy - 4], [8, dy + 4]], col); } }
  else if (kind === 'trap') { for (let i = -2; i <= 2; i++) poly(c, [[i * 5 - 3, 10], [i * 5 + 3, 10], [i * 5, -8 + Math.abs(i) * 3]], col); L(-14, 11, 14, 11); }
  else if (kind === 'heal') { poly(c, [[-4, -13], [4, -13], [4, -4], [13, -4], [13, 4], [4, 4], [4, 13], [-4, 13], [-4, 4], [-13, 4], [-13, -4], [-4, -4]], col); }
  else if (kind === 'arma') { poly(c, [[-2, -15], [2, -15], [3, 6], [-3, 6]], col); poly(c, [[-9, 6], [9, 6], [9, 9], [-9, 9]], col); L(0, 9, 0, 15); }
  else if (kind === 'armadura') { poly(c, [[-12, -12], [12, -12], [14, 0], [8, 14], [-8, 14], [-14, 0]], col); }
  else if (kind === 'amuleto') { c.beginPath(); c.arc(0, 4, 9, 0, 6.3); c.stroke(); poly(c, [[0, -14], [5, -7], [-5, -7]], col); circ(c, 0, 4, 3, col); }
  else if (kind === 'ouro') { circ(c, 0, 0, 12, '#ffcf4a'); c.strokeStyle = '#a8761c'; c.beginPath(); c.arc(0, 0, 8, 0, 6.3); c.stroke(); }
  else if (kind === 'trofeu') { poly(c, [[-10, -12], [10, -12], [8, 2], [3, 6], [3, 10], [8, 12], [-8, 12], [-3, 10], [-3, 6], [-8, 2]], col); }
  else if (kind === 'trava') { c.strokeRect(-9, -2, 18, 14); c.beginPath(); c.arc(0, -4, 7, Math.PI, 0); c.stroke(); }
  c.restore();
}
