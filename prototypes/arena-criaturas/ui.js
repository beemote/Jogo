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
  <div id="btns"><div class="row"><button data-act="play" id="bplay" class="big"></button><button data-act="speed" id="bspd" class="mid"></button></div><div class="row"><button data-act="panel" data-v="team" class="big">Time</button><button data-act="panel" data-v="all" class="big">Criaturas</button><button data-act="panel" data-v="types" class="big pvp">Tipos</button></div></div>
  <div id="toasts"></div><div id="banner"></div>`;
}
let hudT = 0, lastKey = '';
function card(u, focus) {
  const C = CLASSES[u.cid];
  return `<div class="cc ${focus ? 'foc' : ''} ${u.dead ? 'dead' : ''}" ${u.team === 0 ? `data-act="focus" data-v="${A.mine.indexOf(u)}"` : ''}><img src="assets/port/${C.img}.webp"><div class="ci"><div class="cn"><b>${C.nome}</b> <small>Nv ${u.lvl}</small> ${chip(C.elem)}</div><div class="bar hp"><i style="width:${100 * clamp(u.hp / u.hpMax, 0, 1)}%"></i></div><div class="bar mp"><i class="${u.energy >= 100 ? 'full' : ''}" style="width:${clamp(u.energy, 0, 100)}%"></i></div></div></div>`;
}
function updateHud(force) {
  const now = clock.now(); if (!force && now - hudT < 0.09) return; hudT = now; if (!A) return;
  const b = BIOMES[A.biome], f = A.mine[G.focus] || A.mine[0];
  $('#team').innerHTML = A.mine.map((u, i) => card(u, i === G.focus)).join('');
  $('#rival').innerHTML = `<div class="rh">Time rival</div>` + A.rival.map(u => card(u, false) + `<div class="adv">${chip(f.elem)} contra ${chip(u.elem)}: ${eff(f.elem, u.elem)}</div>`).join('');
  $('#sname').innerHTML = `<b>Arena ${P.tier + 1}/${TIERS}</b> · ${esc(b.nome)} <small>(${P.wins}V ${P.losses}D)</small>`;
  $('#sweak').innerHTML = P.tier % 5 === 4 ? 'Arena de chefe do bioma: rivais mais fortes' : 'Vença para subir de arena e ganhar uma nova criatura';
  $('#bplay').textContent = P.run ? 'PAUSAR' : 'JOGAR'; $('#bspd').textContent = '×' + P.speed;
  const key = [f.cid, G.focus].join(); if (key !== lastKey) { lastKey = key; $('#skills').innerHTML = [0, 1, 2, 3].map(i => { const s = CLASSES[f.cid].skills[i]; return `<div class="sk ${s.ult ? 'ult' : ''}" id="sk${i}" title="${esc(s.nome)}: ${esc(s.desc)}"><img src="${skIcon(f.cid, i)}"><b>${i + 1}</b><div class="cd" id="cd${i}"></div></div>`; }).join('') + `<div class="skn" id="skn"></div>`; }
  f.skills.forEach((sl, i) => { const e = $('#cd' + i); if (!e) return; e.style.height = (sl.s.ult ? 0 : 100 * clamp(sl.cd / sl.s.cd, 0, 1)) + '%'; $('#sk' + i).classList.toggle('ready', !!sl.s.ult && f.energy >= 100); });
  $('#skn').innerHTML = `<b>${esc(CLASSES[f.cid].nome)}</b> ${chip(f.elem)}<small>${esc(CLASSES[f.cid].desc)}</small>`;
  $('#toasts').innerHTML = G.toast.map(t => `<div class="toast" style="color:${t.col};opacity:${clamp(3.2 - t.t, 0, 1)}">${esc(t.txt)}</div>`).join('');
  const bn = $('#banner'); if (G.banner) { bn.style.display = 'block'; bn.style.opacity = clamp(Math.min(G.banner.t * 3, 3.2 - G.banner.t), 0, 1); bn.innerHTML = `<h2 style="color:${G.banner.col}">${esc(G.banner.txt)}</h2><p>${esc(G.banner.sub)}</p>`; } else bn.style.display = 'none';
  if (G.chatDirty || force) { G.chatDirty = false; const cl = $('#clog'); cl.innerHTML = G.chat.slice(-6).map(c => `<div style="color:${c.col}">${esc(c.txt)}</div>`).join(''); cl.scrollTop = 1e5; }
}
function openPanel(id) { PANEL = PANEL === id ? null : id; renderPanel(); }
function closePanel() { PANEL = null; renderPanel(); }
function renderPanel() {
  const el = $('#panel'); if (!PANEL) { el.style.display = 'none'; return; }
  el.style.display = 'flex'; el.innerHTML = `<div class="ph"><h3>${{ team: 'Montar o time', all: 'Criaturas', types: 'Tabela de tipos' }[PANEL]}</h3><button data-act="close">✕</button></div><div class="pb" id="pb"></div>`;
  ({ team: pTeam, all: pAll, types: pTypes })[PANEL]($('#pb'));
}
function crCard(id, extra) {
  const C = CLASSES[id], s = stats(id, lvOf(id));
  return `<div class="cr" ${extra || ''}><img src="assets/char/${C.img}.webp"><b>${C.nome}</b><small>${C.titulo} · Nv ${lvOf(id)}</small><div>${chip(C.elem)}</div><div class="st">Vida ${fmt(s.hp)} · Atq ${fmt(s.atk)} · Def ${fmt(s.def)} · Vel ${Math.round(s.spd)}</div></div>`;
}
function pTeam(b) {
  b.innerHTML = `<p class="hint">Escolha 3 criaturas. Clique em uma posição do time e depois na criatura. Quanto mais tipos fortes contra o rival, melhor.</p><div class="slotrow">${P.team.map((id, i) => `<div class="slot ${slotPick === i ? 'on' : ''}" data-act="slot" data-v="${i}">${i + 1}º<br><b>${CLASSES[id].nome}</b></div>`).join('')}</div><div class="crgrid">${P.unlocked.map(id => crCard(id, `data-act="pick" data-v="${id}"`)).join('')}</div>`;
}
function pAll(b) {
  b.innerHTML = `<div class="crgrid">${CR_IDS.map(id => P.unlocked.includes(id) ? crCard(id) + `<div class="mvs">${CLASSES[id].skills.map((s, i) => `<div class="mv"><img src="${skIcon(id, i)}"><div><b>${esc(s.nome)}</b>${s.ult ? ' <em>FINAL</em>' : ''}<small>${esc(s.desc)}</small></div></div>`).join('')}</div>` : `<div class="cr lock"><img src="assets/char/${CLASSES[id].img}.webp" style="filter:brightness(0)"><b>???</b><small>Vença arenas para ganhar</small></div>`).join('')}</div>`;
}
function pTypes(b) {
  b.innerHTML = `<p class="hint">Linha ataca coluna: <b class="up">2x</b> forte, <b class="dn">0,5x</b> fraco. A criatura com golpes de um tipo usa esse tipo em todos os golpes.</p><table class="tt"><tr><th></th>${TYPE_IDS.map(t => `<th>${chip(t)}</th>`).join('')}</tr>${TYPE_IDS.map(a => `<tr><th>${chip(a)}</th>${TYPE_IDS.map(d => { const m = typeMul(a, d); return `<td class="${m > 1 ? 'up' : m < 1 ? 'dn' : ''}">${m === 1 ? '·' : m === 2 ? '2x' : '0,5x'}</td>`; }).join('')}</tr>`).join('')}</table>
  <p class="hint">Status: Fogo queima, Gelo deixa lento e congela, Raio salta entre alvos e atordoa, Trevas amaldiçoa (mais dano recebido), Água empurra, Natureza deixa lento e enfraquece.</p>`;
}
function act(a, v, t) {
  switch (a) {
    case 'play': P.run = !P.run; break; case 'speed': P.speed = P.speed % 3 + 1; break;
    case 'panel': openPanel(v); return; case 'close': closePanel(); return; case 'focus': G.focus = +v; lastKey = ''; break;
    case 'slot': slotPick = +v; break; case 'pick': setTeam(slotPick, v); slotPick = (slotPick + 1) % 3; break;
  }
  save(); if (PANEL) renderPanel(); updateHud(true);
}
document.addEventListener('click', e => { const t = e.target.closest('[data-act]'); if (t) { startAudio(); act(t.dataset.act, t.dataset.v, t); } });
