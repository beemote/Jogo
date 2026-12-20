// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
const $ = s => document.querySelector(s);
const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const fmt = n => n >= 1e4 ? (n / 1e3).toFixed(1) + 'k' : String(Math.round(n));
const chip = e => `<span class="chip" style="--c:${ELEM[e].cor}">${ELEM[e].nome}</span>`;
let PANEL = null, slotPick = 0;
function skIcon(id, i) { const [th, ix] = CLASSES[id].skills[i].icon.split(':'); return iconUrl(pick(ICONS[th], +ix)); }
function eff(a, d) { const m = typeMul(a, d); return m > 1 ? `<b class="up">forte</b>` : m < 1 ? `<b class="dn">fraco</b>` : `<b>neutro</b>`; }
function buildHud() {
  $('#hud').innerHTML = `<div id="team" class="frame"></div><div id="rival" class="frame"></div>
  <div id="stageinfo" class="frame"><div id="sname"></div><div id="sweak"></div></div>
  <div id="chat" class="frame"><div id="clog"></div></div>
  <div id="skills"></div>
  <div id="btns"><div class="row"><button data-act="play" id="bplay" class="big"></button><button data-act="rematch" class="mid">Revanche</button></div><div class="row"><button data-act="panel" data-v="pick" class="big">Criatura</button><button data-act="panel" data-v="types" class="big">Tipos</button></div></div>
  <div id="pad"><div id="stick"><i></i></div></div>
  <div id="toasts"></div><div id="banner"></div>`;
  const st = $('#stick'), kn = st.querySelector('i'); let id = null, cx = 0, cy = 0;
  const upd = e => { let dx = e.clientX - cx, dy = e.clientY - cy; const l = Math.hypot(dx, dy), m = 46; if (l > m) { dx = dx / l * m; dy = dy / l * m; } kn.style.transform = `translate(${dx}px,${dy}px)`; G.joy = { x: dx / m, y: dy / m }; };
  st.addEventListener('pointerdown', e => { id = e.pointerId; st.setPointerCapture(id); const r = st.getBoundingClientRect(); cx = r.left + r.width / 2; cy = r.top + r.height / 2; upd(e); });
  st.addEventListener('pointermove', e => { if (e.pointerId === id) upd(e); });
  const end = e => { if (e.pointerId === id) { id = null; G.joy = null; kn.style.transform = ''; } };
  st.addEventListener('pointerup', end); st.addEventListener('pointercancel', end);
}
let hudT = 0, lastKey = '';
function card(u) {
  const C = CLASSES[u.cid];
  return `<div class="cc ${u.dead ? 'dead' : ''}"><img src="assets/port/${C.img}.webp"><div class="ci"><div class="cn"><b>${C.nome}</b> <small>Nv ${u.lvl}</small> ${chip(C.elem)}</div><div class="bar hp"><i style="width:${100 * clamp(u.hp / u.hpMax, 0, 1)}%"></i></div><div class="bar en"><i style="width:${clamp(u.energy, 0, 100)}%"></i></div></div></div>`;
}
function updateHud(force) {
  const now = clock.now(); if (!force && now - hudT < 0.05) return; hudT = now; if (!A) return;
  const f = A.mine[0], r = A.rival[0];
  $('#team').innerHTML = card(f); $('#rival').innerHTML = `<div class="rh">Adversário (bot)</div>` + card(r) + `<div class="adv">${chip(f.elem)} contra ${chip(r.elem)}: ${eff(f.elem, r.elem)}</div>`;
  $('#sname').innerHTML = `<b>Arena Elementais</b> <small>(${P.wins}V ${P.losses}D · sequência ${P.streak})</small>`;
  $('#sweak').innerHTML = 'WASD ou setas: mover · 1 a 4 ou Espaço: golpes · R: revanche';
  $('#bplay').textContent = P.run ? 'PAUSAR' : 'JOGAR';
  const key = f.cid; if (key !== lastKey) { lastKey = key; $('#skills').innerHTML = [0, 1, 2, 3].map(i => { const s = CLASSES[f.cid].skills[i]; return `<div class="sk ${s.ult ? 'ult' : ''}" id="sk${i}" data-act="cast" data-v="${i}" title="${esc(s.nome)}: ${esc(s.desc)}"><img src="${skIcon(f.cid, i)}"><b>${i + 1}</b><div class="cd" id="cd${i}"></div><small>${esc(s.nome)}</small></div>`; }).join('') + `<div id="skn"></div>`; }
  f.skills.forEach((sl, i) => { const e = $('#cd' + i); if (!e) return; e.style.height = (sl.s.ult ? 100 * (1 - clamp(f.energy / 100, 0, 1)) : 100 * clamp(sl.cd / sl.s.cd, 0, 1)) + '%'; $('#sk' + i).classList.toggle('ready', !!sl.s.ult && f.energy >= 100); });
  $('#skn').innerHTML = `<b>${esc(CLASSES[f.cid].nome)}</b> ${chip(f.elem)}<small>${esc(CLASSES[f.cid].desc)}</small>`;
  $('#toasts').innerHTML = G.toast.map(t => `<div class="toast" style="color:${t.col};opacity:${clamp(3.2 - t.t, 0, 1)}">${esc(t.txt)}</div>`).join('');
  const bn = $('#banner'); if (G.banner) { bn.style.display = 'block'; bn.style.opacity = G.result ? 1 : clamp(Math.min(G.banner.t * 3, 3.2 - G.banner.t), 0, 1); bn.innerHTML = `<h2 style="color:${G.banner.col}">${esc(G.banner.txt)}</h2><p>${esc(G.banner.sub)}</p>`; if (G.result) G.banner.t = 0.5; } else bn.style.display = 'none';
  if (G.chatDirty || force) { G.chatDirty = false; const cl = $('#clog'); cl.innerHTML = G.chat.slice(-6).map(c => `<div style="color:${c.col}">${esc(c.txt)}</div>`).join(''); cl.scrollTop = 1e5; }
}
function openPanel(id) { PANEL = PANEL === id ? null : id; renderPanel(); }
function closePanel() { PANEL = null; renderPanel(); }
function renderPanel() {
  const el = $('#panel'); if (!PANEL) { el.style.display = 'none'; return; }
  el.style.display = 'flex'; el.innerHTML = `<div class="ph"><h3>${{ pick: 'Escolha sua criatura', types: 'Tabela de tipos' }[PANEL]}</h3><button data-act="close">✕</button></div><div class="pb" id="pb"></div>`;
  ({ pick: pPick, types: pTypes })[PANEL]($('#pb'));
}
function crCard(id, extra) {
  const C = CLASSES[id], s = stats(id, tune.duelLevel);
  return `<div class="cr ${P.pick === id ? 'on' : ''}" ${extra || ''}><img src="assets/char/${C.img}.webp"><b>${C.nome}</b><small>${C.titulo}</small><div>${chip(C.elem)}</div><div class="st">Vida ${fmt(s.hp)} · Atq ${fmt(s.atk)} · Def ${fmt(s.def)} · Vel ${Math.round(s.spd)}</div><div class="mvs2">${C.skills.map((m, i) => `<img src="${skIcon(id, i)}" title="${esc(m.nome)}: ${esc(m.desc)}">`).join('')}</div></div>`;
}
function pPick(b) {
  b.innerHTML = `<p class="hint">Escolha a criatura que você vai controlar. O adversário é um bot com outra criatura sorteada.</p><div class="crgrid">${CR_IDS.map(id => crCard(id, `data-act="pick" data-v="${id}"`)).join('')}</div>`;
}
function pTypes(b) {
  b.innerHTML = `<p class="hint">Linha ataca coluna: <b class="up">2x</b> forte, <b class="dn">0,5x</b> fraco. A criatura com golpes de um tipo usa esse tipo em todos os golpes.</p><table class="tt"><tr><th></th>${TYPE_IDS.map(t => `<th>${chip(t)}</th>`).join('')}</tr>${TYPE_IDS.map(a => `<tr><th>${chip(a)}</th>${TYPE_IDS.map(d => { const m = typeMul(a, d); return `<td class="${m > 1 ? 'up' : m < 1 ? 'dn' : ''}">${m === 1 ? '·' : m === 2 ? '2x' : '0,5x'}</td>`; }).join('')}</tr>`).join('')}</table>
  <p class="hint">Status: Fogo queima, Gelo deixa lento e congela, Raio salta entre alvos e atordoa, Trevas amaldiçoa (mais dano recebido), Água empurra, Natureza deixa lento e enfraquece.</p>`;
}
function act(a, v, t) {
  switch (a) {
    case 'play': P.run = !P.run; break;
    case 'panel': openPanel(v); return; case 'close': closePanel(); return;
    case 'pick': P.pick = v; closePanel(); startDuel(v); P.run = true; break;
    case 'rematch': rematch(); break;
    case 'cast': G.cast = +v; return;
  }
  save(); if (PANEL) renderPanel(); updateHud(true);
}
document.addEventListener('click', e => { const t = e.target.closest('[data-act]'); if (t) { startAudio(); act(t.dataset.act, t.dataset.v, t); } });
