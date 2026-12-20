// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Interface em DOM sobre o canvas: HUD, painéis, árvore de talentos ---------------------------------------------
const $ = s => document.querySelector(s);
const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const ic = n => `<img class="ic" src="assets/inv/${n}.png">`;
const fmt = n => n >= 1e6 ? (n / 1e6).toFixed(1) + 'M' : n >= 1e4 ? (n / 1e3).toFixed(1) + 'k' : String(Math.round(n));
const elChip = e => `<span class="chip" style="--c:${ELEM[e].cor}">${ELEM[e].nome}</span>`;
let PANEL = null, TV = { x: 0, y: 0, k: 0.5 }, tmode = 'add', sel = { stage: null, item: null, craftSlot: 'arma', cristal: false, opps: null, tab: 'geral' };
const BR_THEME = { fire: 'fire', ice: 'ice', lightning: 'lightning', dark: 'dark', water: 'water', atk: 'phys', tank: 'shield', def: 'buff', debuff: 'nature' };
function skillIconNum(cls, i, elem, conv) {
  const s = CLASSES[cls].skills[i]; let [th, ix] = s.icon.split(':'); ix = +ix;
  if (conv && elem !== 'phys' && !['heal', 'buff', 'shield'].includes(s.t)) th = elem; return pick(ICONS[th], ix + (conv ? i * 3 : 0));
}
const nodeIcon = n => { const th = n.branch === 'cls' ? 'buff' : n.branch === 'hyb' ? BR_THEME[n.id.split('_')[1]] : (BR_THEME[n.branch] || 'phys'); return iconUrl(pick(ICONS[th], hashStr(n.id) % 50)); };

// ---- HUD ---------------------------------------------------------------------------------------------------------
function buildHud() {
  $('#hud').innerHTML = `
  <div id="portrait" class="frame"><div class="pimg"><img id="pimg"></div><div class="pbars"><div class="pname"><b id="pname"></b><span id="plvl"></span></div>
    <div class="bar hp"><i id="hpb"></i><span id="hpt"></span></div><div class="bar en"><i id="enb"></i><span id="ent">Energia da ult</span></div><div class="bar xp"><i id="xpb"></i><span id="xpt"></span></div></div></div>
  <div id="stageinfo" class="frame"><div id="sname"></div><div class="bar kl"><i id="klb"></i><span id="klt"></span></div><div id="sweak"></div></div>
  <div id="res" class="frame"><span title="Ouro"><img class="ic" src="assets/inv/bag_of_gold.png"> <b id="rg"></b></span><span title="Minério"><img class="ic" src="assets/inv/cube.png"> <b id="rm0"></b></span><span title="Couro"><img class="ic" src="assets/inv/leaf.png"> <b id="rm1"></b></span><span title="Essência"><img class="ic" src="assets/inv/scroll.png"> <b id="rm2"></b></span><span title="Cristal"><img class="ic" src="assets/inv/mana_potion.png"> <b id="rm3"></b></span></div>
  <div id="mini" class="frame"><canvas id="mm" width="240" height="140"></canvas><div id="mmt"></div></div>
  <div id="quest" class="frame"><h4>Missões</h4><div id="qbody"></div></div>
  <div id="lefticons"></div>
  <div id="chat" class="frame"><div class="tabs" id="ctabs"><b data-act="ctab" data-v="geral">Geral</b><b data-act="ctab" data-v="grupo">Grupo</b><b data-act="ctab" data-v="guilda">Guilda</b></div><div id="clog"></div></div>
  <div id="skills"></div>
  <div id="btns"><div class="row"><button data-act="play" id="bplay" class="big"></button><button data-act="speed" id="bspd" class="mid"></button></div><div class="row"><button data-act="boss" id="bboss" class="big boss">CHEFE</button><button data-act="panel" data-v="pvp" id="bpvp" class="big pvp">PVP</button></div></div>
  <div id="toasts"></div><div id="banner"></div>`;
  const icons = [['map', 'scroll', 'Mapa'], ['heroes', 'shield', 'Heróis'], ['talents', 'staff', 'Talentos'], ['items', 'bag_of_gold', 'Itens'], ['forge', 'axe', 'Forja'], ['pvp', 'sword', 'PVP'], ['cfg', 'cube', 'Ajustes']];
  $('#lefticons').innerHTML = icons.map(([id, ic, nm]) => `<button class="licon" data-act="panel" data-v="${id}" title="${nm}"><span><img class="ic big" src="assets/inv/${ic}.png"></span><em>${nm}</em></button>`).join('');
}
let hudT = 0, lastSk = '';
function updateHud(force) {
  const now = clock.now(); if (!force && now - hudT < 0.09) return; hudT = now; if (!A) return;
  const h = H(), C = CLASSES[P.cur], u = A.hero, st = STAGES[P.stage], b = BIOMES[st.biome], need = xpNeed(h.lvl);
  const pi = $('#pimg'); if (pi.dataset.k !== C.img) { pi.dataset.k = C.img; pi.src = `assets/port/${C.img}.webp`; }
  $('#pname').textContent = C.nome + ' · ' + C.titulo; $('#plvl').textContent = 'Nv ' + h.lvl;
  $('#hpb').style.width = (100 * clamp(u.hp / u.hpMax, 0, 1)) + '%'; $('#hpt').textContent = `${fmt(Math.max(0, u.hp))} / ${fmt(u.hpMax)}`;
  $('#enb').style.width = clamp(u.energy, 0, 100) + '%'; $('#enb').classList.toggle('full', u.energy >= 100);
  $('#xpb').style.width = (100 * h.xp / need) + '%'; $('#xpt').textContent = h.lvl >= MAXLV ? 'NÍVEL MÁXIMO' : `EXP ${fmt(h.xp)} / ${fmt(need)}`;
  const pv = A.mode === 'pvp';
  $('#sname').innerHTML = pv ? `<b>ARENA PVP</b> · ${esc(G.pvp.opp.name)} · ${Math.max(0, Math.ceil(G.pvp.t))}s` : `<b>${esc(st.nome)}</b> <small>(${P.stage + 1}/${STAGES.length})</small>`;
  const tgt = A.mode === 'boss' ? 1 : tune.killsPerStage, kv = A.mode === 'boss' ? (A.units.find(m => m.kind === 'boss') || { hp: 0, hpMax: 1 }) : null;
  $('#klb').style.width = pv ? (100 * clamp(G.pvp.en.hp / G.pvp.en.hpMax, 0, 1)) + '%' : kv ? (100 * clamp(kv.hp / kv.hpMax, 0, 1)) + '%' : (100 * clamp(A.kills / tgt, 0, 1)) + '%';
  $('#klb').className = pv || kv ? 'boss' : ''; $('#klt').textContent = pv ? `Inimigo ${fmt(G.pvp.en.hp)} / ${fmt(G.pvp.en.hpMax)}` : kv ? `${BOSSES[st.biome].nome}` : `Abates ${A.kills} / ${tgt}`;
  $('#sweak').innerHTML = pv ? `Build travada · ${elChip(u.elem)}` : `Fraco: ${elChip(b.weak)} Resiste: ${elChip(b.res)} · Você: ${elChip(u.elem)}`;
  $('#rg').textContent = fmt(P.gold); Object.keys(MATS).forEach((k, i) => $('#rm' + i).textContent = P.mats[k]);
  $('#mmt').textContent = pv ? 'PVP' : st.nome;
  // minimapa
  const m = $('#mm').getContext('2d'); m.clearRect(0, 0, 240, 140); m.fillStyle = b.sky[1]; m.fillRect(0, 0, 240, 140); m.fillStyle = '#1a1626'; m.beginPath(); m.ellipse(120, 74, 108, 52, 0, 0, 6.3); m.fill(); m.strokeStyle = '#b8924a'; m.lineWidth = 3; m.stroke();
  for (const e of A.units) if (!e.dead) { m.fillStyle = e.kind === 'hero' ? (e.team ? '#ff6a6a' : '#7fff9a') : e.kind === 'boss' ? '#ff3a3a' : '#e0a050'; m.beginPath(); m.arc(120 + (e.x - ARENA.cx) / ARENA.rx * 100, 74 + (e.y - ARENA.cy) / ARENA.ry * 46, e.kind === 'boss' ? 6 : e.kind === 'hero' ? 4.5 : 3, 0, 6.3); m.fill(); }
  // missões
  const q = [], cleared = P.maxStage > P.stage;
  if (!pv) { q.push([A.mode === 'boss' ? `Derrote ${BOSSES[st.biome].nome}` : `Abata ${tgt} monstros`, A.mode === 'boss' ? 0 : A.kills / tgt]); const bi2 = bossIdx(); if (A.mode !== 'boss') q.push([`Chefe: ${BOSSES[STAGES[bi2].biome].nome}`, P.maxStage >= bi2 ? 1 : 0]); }
  q.push([`Rating PVP ${P.rating}`, clamp((P.rating - 1000) / 200 + 0.05, 0, 1)]); q.push([`Pontos de talento livres: ${freePts()}`, freePts() > 0 ? 1 : 0]);
  $('#qbody').innerHTML = q.map(([t, p]) => `<div class="q ${p >= 1 ? 'done' : ''}"><span>${p >= 1 ? '✔' : '◆'}</span> ${esc(t)}</div>`).join('');
  // botões
  $('#bplay').textContent = P.run ? '⏸ PAUSAR' : '▶ JOGAR'; $('#bspd').textContent = '×' + P.speed;
  const bb = $('#bboss'); bb.disabled = !canBoss(); bb.textContent = A.mode === 'boss' ? 'LUTANDO…' : canBoss() ? '☠ CHEFE' : 'CHEFE'; bb.classList.toggle('pulse', canBoss() && !P.autoBoss);
  $('#bpvp').classList.toggle('on', pv);
  // barra de habilidades
  const key = [P.cur, u.elem, P.run].join();
  if (key !== lastSk) { lastSk = key; $('#skills').innerHTML = [0, 1, 2, 3].map(i => { const s = C.skills[i], conv = u.m && u.m.convert; return `<div class="sk ${s.ult ? 'ult' : ''}" id="sk${i}" title="${esc(s.nome)}: ${esc(s.desc)}"><img src="${iconUrl(skillIconNum(P.cur, i, u.elem, conv))}"><b>${i + 1}</b><div class="cd" id="cd${i}"></div><div class="ring" id="rg${i}"></div></div>`; }).join('') + `<div class="sk pot" title="Poção automática (abaixo de 35% de vida)"><img src="assets/inv/health_potion.png"><b>5</b><div class="cd" id="cd4"></div></div><div class="sk auto ${P.run ? 'on' : ''}" title="Modo automático"><span>AUTO</span><b>6</b></div>`; }
  u.skills.forEach((sl, i) => { const e = $('#cd' + i); if (!e) return; const f = sl.s.ult ? 0 : clamp(sl.cd / (sl.s.cd * Math.max(0.3, 1 - (u.m.cdr || 0) / 100)), 0, 1); e.style.height = (100 * f) + '%'; const el = $('#sk' + i); el.classList.toggle('ready', sl.s.ult && u.energy >= 100); if (sl.s.ult) { $('#rg' + i).style.background = `conic-gradient(#6fd0ff ${u.energy * 3.6}deg, transparent 0)`; } });
  const pc = $('#cd4'); if (pc) pc.style.height = (100 * clamp(u.potionCd / tune.potionCd, 0, 1)) + '%';
  // toasts, faixa
  $('#toasts').innerHTML = G.toast.map(t => `<div class="toast" style="color:${t.col};opacity:${clamp(3.2 - t.t, 0, 1)}">${esc(t.txt)}</div>`).join('');
  const bn = $('#banner'); if (G.banner) { bn.style.display = 'block'; bn.style.opacity = clamp(Math.min(G.banner.t * 3, 3.2 - G.banner.t), 0, 1); bn.innerHTML = `<h2 style="color:${G.banner.col}">${esc(G.banner.txt)}</h2><p>${esc(G.banner.sub)}</p>`; } else bn.style.display = 'none';
  if (G.chatDirty || force) { G.chatDirty = false; const cl = $('#clog'); cl.innerHTML = G.chat.filter(c => sel.tab === 'geral' ? true : c.ch === sel.tab).slice(-7).map(c => `<div><b style="color:#ffd36a">${esc(c.who)}:</b> <span style="color:${c.col}">${esc(c.txt)}</span></div>`).join(''); cl.scrollTop = 1e5; document.querySelectorAll('#ctabs b').forEach(b => b.classList.toggle('on', b.dataset.v === sel.tab)); }
  document.querySelectorAll('.licon').forEach(b => b.classList.toggle('on', b.dataset.v === PANEL));
}

// ---- painéis ----------------------------------------------------------------------------------------------------------
function openPanel(id) { PANEL = PANEL === id ? null : id; renderPanel(); }
function closePanel() { PANEL = null; renderPanel(); }
function renderPanel() {
  const el = $('#panel'); if (!PANEL) { el.style.display = 'none'; el.innerHTML = ''; return; }
  const titles = { map: 'Mapa de Elyr', heroes: 'Heróis', talents: 'Árvore de Talentos', items: 'Inventário', forge: 'Forja', pvp: 'Arena PVP', cfg: 'Ajustes e Balanceamento' };
  el.style.display = 'flex'; el.innerHTML = `<div class="ph"><h3>${titles[PANEL]}</h3><button data-act="close">✕</button></div><div class="pb" id="pb"></div>`;
  ({ map: pMap, heroes: pHeroes, talents: pTalents, items: pItems, forge: pForge, pvp: pPvp, cfg: pCfg })[PANEL]($('#pb'));
}
function pMap(b) {
  b.innerHTML = '<div class="maprows">' + BIOMES.map((bm, bi) => `<div class="mrow" style="background:linear-gradient(90deg,${bm.sky[0]},#16121f)"><div class="mhead"><h4>${bm.nome}</h4><p>${esc(bm.tip)}</p><div>Fraco: ${elChip(bm.weak)} Resiste: ${elChip(bm.res)}</div><div class="boss">Chefe: ${esc(BOSSES[bi].nome)}<br><small>${esc(BOSSES[bi].tip)}</small></div></div><div class="mst">` +
    STAGES.filter(s => s.biome === bi).map(s => { const ok = s.idx <= P.maxStage; return `<button class="st ${s.boss ? 'bs' : ''} ${s.idx === P.stage ? 'cur' : ''} ${ok ? '' : 'lock'}" ${ok ? '' : 'disabled'} data-act="goStage" data-v="${s.idx}"><b>${s.boss ? '☠' : s.n}</b><small>${ok ? (s.idx < P.maxStage ? '✔' : 'novo') : ' '}</small></button>`; }).join('') + `</div></div>`).join('') + '</div>';
}
function pHeroes(b) {
  const C = CLASSES[P.cur], h = H(), s = statsOf(P.cur, h);
  b.innerHTML = `<div class="hgrid">${CLASS_IDS.map(c => `<div class="hcard ${c === P.cur ? 'on' : ''}" data-act="cls" data-v="${c}"><img src="assets/port/${CLASSES[c].img}.webp"><b>${CLASSES[c].nome}</b><small>${CLASSES[c].titulo} · Nv ${P.h[c].lvl}</small></div>`).join('')}</div>
  <div class="hdet"><div class="hl"><img class="hbig" src="assets/char/${C.img}.webp"></div><div class="hr"><h4>${C.nome}, ${C.titulo}</h4><p>${esc(C.desc)}</p>
  <div class="stats"><span>Poder <b>${fmt(s.power)}</b></span><span>Vida <b>${fmt(s.hp)}</b></span><span>Ataque <b>${fmt(s.atk)}</b></span><span>Defesa <b>${fmt(s.def)}</b></span><span>Crítico <b>${s.crit.toFixed(0)}%</b></span><span>Elemento ${elChip(s.elem)}</span></div>
  <h5>Habilidades (poucas, o poder vem dos talentos)</h5>${C.skills.map((k, i) => `<div class="skr"><img src="${iconUrl(skillIconNum(P.cur, i, s.elem, s.m.convert))}"><div><b>${esc(k.nome)}</b>${k.ult ? ' <em>ULTIMATE</em>' : ''}<small>${esc(k.desc)}${k.cd ? ' · recarga ' + k.cd + 's' : ''}</small></div></div>`).join('')}
  <p class="hint">As habilidades mudam de elemento conforme sua build. A mesma classe vira mago de fogo, gelo, raio, trevas ou água, ou um tanque.</p></div></div>`;
}
function pItems(b) {
  const h = H();
  b.innerHTML = `<div class="isplit"><div class="ieq"><h5>Equipado (${CLASSES[P.cur].nome})</h5>${SLOTS.map(sl => { const it = h.eq[sl.id]; return `<div class="irow ${it ? '' : 'empty'}">${it ? itemRow(it, `<button data-act="unequip" data-v="${sl.id}">Tirar</button>`) : `<img src="assets/inv/${sl.inv}.png"><div><b>${sl.nome}</b><small>vazio</small></div>`}</div>`; }).join('')}
  <label class="chk"><input type="checkbox" data-act="tgl" data-v="autoEquip" ${P.autoEquip ? 'checked' : ''}> Equipar melhores itens automaticamente</label></div>
  <div class="iinv"><h5>Mochila (${P.inv.length}/${INV_MAX})</h5>${P.inv.length ? P.inv.slice().sort((a, c) => itemValue(c) - itemValue(a)).map(it => { const cur = h.eq[it.slot], up = betterThan(it, cur); return `<div class="irow">${itemRow(it, `<span class="cmp ${up ? 'up' : 'dn'}">${up ? '▲' : '▼'}</span><button data-act="equip" data-v="${it.id}">Equipar</button><button data-act="sell" data-v="${it.id}">Vender ${fmt(itemValue(it))} ouro</button>`)}</div>`; }).join('') : '<p class="hint">Mochila vazia. Itens caem de monstros, chefes e PVP, ou saem da Forja.</p>'}</div></div>`;
}
function itemRow(it, btns) { return `<img src="${itemIcon(it)}"><div class="it"><b style="color:${RAR[it.r].cor}">${esc(it.name)}${it.up ? ' +' + it.up : ''}</b><small>${RAR[it.r].nome} · nível ${it.ilvl} · ${esc(SLOTS.find(s => s.id === it.slot).nome)}</small><small class="ln">${itemLines(it).join(' · ')}</small></div><div class="ib">${btns}</div>`; }
function pForge(b) {
  const h = H(), c = craftCost();
  b.innerHTML = `<div class="isplit"><div class="ieq"><h5>Criar item</h5><p class="hint">Cria um item de nível ${P.maxStage + 2}, no mínimo Incomum. Cristal Raro melhora a chance de rarezas altas.</p>
  <div class="slots">${SLOTS.map(s => `<button class="${sel.craftSlot === s.id ? 'on' : ''}" data-act="cslot" data-v="${s.id}"><img src="assets/inv/${s.inv}.png">${s.nome}</button>`).join('')}</div>
  <label class="chk"><input type="checkbox" data-act="cris" ${sel.cristal ? 'checked' : ''}> Usar 1 Cristal Raro (você tem ${P.mats.cristal})</label>
  <div class="cost">Custo: ${fmt(c.gold)} de ouro · ${c.ferro} Minério · ${c.essencia} Essência</div><button class="big" data-act="craft" ${P.gold >= c.gold && P.mats.ferro >= c.ferro && P.mats.essencia >= c.essencia && (!sel.cristal || P.mats.cristal > 0) ? '' : 'disabled'}>Forjar</button><div id="craftres">${sel.lastCraft ? '<h5>Resultado</h5><div class="irow">' + itemRow(sel.lastCraft, '') + '</div>' : ''}</div>
  <h5>Materiais</h5><div class="mats">${Object.entries(MATS).map(([k, m]) => `<span><img src="assets/inv/${m.inv}.png"> ${m.nome}: <b>${P.mats[k]}</b></span>`).join('')}</div></div>
  <div class="iinv"><h5>Melhorar equipamento (até +10)</h5>${SLOTS.map(s => { const it = h.eq[s.id]; if (!it) return ''; const uc = upCost(it), ok = it.up < 10 && P.gold >= uc.gold && P.mats.ferro >= uc.ferro; return `<div class="irow">${itemRow(it, it.up >= 10 ? '<small>MÁX</small>' : `<small>${fmt(uc.gold)} ouro · ${uc.ferro} minério</small><button data-act="up" data-v="${it.id}" ${ok ? '' : 'disabled'}>Melhorar</button>`)}</div>`; }).join('')}<p class="hint">Cada nível melhora +12% do item base e +4% dos afixos.</p></div></div>`;
}
function pPvp(b) {
  const h = H(), s = statsOf(P.cur, h); if (!sel.opps) sel.opps = genOpponents(); const lk = pvpLocked();
  b.innerHTML = `<div class="pvptop"><div><b>Rating ${P.rating}</b> <small>${P.wins} vitórias · ${P.losses} derrotas</small></div><div>Sua build: slot ${h.sel + 1} · ${elChip(s.elem)} · Poder <b>${fmt(s.power)}</b></div></div>
  <p class="hint">No PVP a build fica <b>travada</b> assim que você entra: monte e confira sua árvore antes. Troque o slot de build para enfrentar cada arquétipo.</p>
  <div class="oppgrid">${sel.opps.map((o, i) => `<div class="opp"><img src="assets/port/${CLASSES[o.cls].img}.webp"><h4>${esc(o.name)}</h4><small>${CLASSES[o.cls].titulo} · Nv ${o.lvl}</small><div>${elChip(o.stats.elem)} <span class="chip" style="--c:#c8a050">${BR.find(x => x.id === o.arch[1]).nome}</span></div><div class="pw">Poder <b>${fmt(o.stats.power)}</b> <em class="${o.stats.power > s.power ? 'dn' : 'up'}">${o.stats.power > s.power ? 'mais forte' : 'mais fraco'}</em></div><button class="big pvp" data-act="fight" data-v="${i}" ${lk ? 'disabled' : ''}>Travar build e lutar</button></div>`).join('')}</div>
  <button data-act="reopp">↻ Novos adversários</button>`;
}
function pCfg(b) {
  const ks = Object.keys(CONFIG).filter(k => CONFIG[k] && typeof CONFIG[k] === 'object');
  b.innerHTML = `<div class="isplit"><div class="ieq"><h5>Jogo</h5>${[['autoAdv', 'Avançar fase automaticamente'], ['autoBoss', 'Enfrentar chefes automaticamente'], ['autoEquip', 'Equipar melhores itens'], ['autoTal', 'Distribuir pontos de talento nas builds automáticas']].map(([k, t]) => `<label class="chk"><input type="checkbox" data-act="tgl" data-v="${k}" ${P[k] ? 'checked' : ''}> ${t}</label>`).join('')}
  <button data-act="reset">Apagar progresso e recomeçar</button><p class="hint">Todo número do jogo está em config.js e aparece aqui. O balanceamento é um rascunho.</p></div>
  <div class="iinv"><h5>Valores ajustáveis</h5>${ks.map(k => { const c = CONFIG[k]; return `<div class="tnrow"><span>${k}</span><input type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${c.value}" data-act="tune" data-v="${k}"><b id="tv_${k}">${c.value}</b></div>`; }).join('')}</div></div>`;
}
// ---- árvore de talentos (SVG com pan e zoom) --------------------------------------------------------------------------------------
function pTalents(b) {
  const h = H(), bld = h.builds[h.sel], lk = pvpLocked(), total = totalPts(h.lvl, P.maxStage);
  b.innerHTML = `<div class="tsplit"><div id="tview"><svg id="tsvg" xmlns="http://www.w3.org/2000/svg"></svg><div class="thint">Arraste para mover · roda do mouse para zoom · clique para escolher · modo Remover para devolver pontos</div></div>
  <div class="tside"><div class="tpts"><b>${total - bld.length}</b> pontos livres <small>(${bld.length}/${total} usados)</small></div>${lk ? '<div class="lock">Build travada para o PVP</div>' : ''}
  <div class="slots3">${[0, 1, 2].map(i => `<button class="${h.sel === i ? 'on' : ''}" data-act="bslot" data-v="${i}" ${lk ? 'disabled' : ''}>Build ${i + 1}<small>${h.builds[i].length} pts${h.auto[i] ? ' · auto' : ''}</small></button>`).join('')}</div>
  <div class="modes"><button class="${tmode === 'add' ? 'on' : ''}" data-act="tmode" data-v="add">Adicionar</button><button class="${tmode === 'rem' ? 'on' : ''}" data-act="tmode" data-v="rem">Remover</button></div>
  <h5>Sugerir build</h5><div class="sug"><label>Elemento <select id="selE">${BR.filter(x => x.el).map(x => `<option value="${x.id}" ${(h.plan[h.sel][0] === x.id) ? 'selected' : ''}>${x.nome}</option>`).join('')}</select></label><label>Papel <select id="selR">${['atk', 'tank', 'def', 'debuff'].map(r => `<option value="${r}" ${h.plan[h.sel][1] === r ? 'selected' : ''}>${BR.find(x => x.id === r).nome}</option>`).join('')}</select></label><button data-act="suggest" ${lk ? 'disabled' : ''}>Montar</button><button data-act="mapbuild" ${lk ? 'disabled' : ''}>Ideal para este mapa</button><button data-act="clearb" ${lk ? 'disabled' : ''}>Limpar</button></div>
  <h5>Efeitos totais</h5><div class="fxs" id="fxs"></div><div id="tinfo" class="tinfo">Passe o mouse sobre um talento.</div></div></div>`;
  drawTree(); const s = statsOf(P.cur, h); $('#fxs').innerHTML = `<div>Elemento: ${elChip(s.elem)}</div><div>Poder <b>${fmt(s.power)}</b> · Vida ${fmt(s.hp)} · Ataque ${fmt(s.atk)}</div>` + Object.entries(s.m).filter(([k]) => k !== 'convert').slice(0, 14).map(([k, v]) => { const l = FX_LABEL[k]; return l ? `<div>${v > 0 && k !== 'dmgTaken' ? '+' : ''}${Math.round(v * 10) / 10}${l[1].startsWith('%') ? '%' : l[1]} ${l[0]}</div>` : ''; }).join('');
}
function drawTree() {
  const svg = $('#tsvg'); if (!svg) return; const h = H(), bld = new Set(h.builds[h.sel]); const v = $('#tview'), W0 = v.clientWidth || 700, H0 = v.clientHeight || 480;
  const vis = TAL_IDS.filter(id => !TAL[id].cls || TAL[id].cls === P.cur); let o = '';
  const gx = TV.k, tx = W0 / 2 + TV.x, ty = H0 / 2 + TV.y; svg.setAttribute('viewBox', `0 0 ${W0} ${H0}`); svg.setAttribute('width', W0); svg.setAttribute('height', H0);
  o += `<g transform="translate(${tx},${ty}) scale(${gx})">`;
  for (const id of vis) for (const n of TAL[id].nb) if (id < n && vis.includes(n)) { const a = TAL[id], c = TAL[n], on = (bld.has(id) || id === 'hub') && (bld.has(n) || n === 'hub'); o += `<line x1="${a.x}" y1="${a.y}" x2="${c.x}" y2="${c.y}" stroke="${on ? (c.cor === '#ffd36a' ? a.cor : c.cor) : '#2b2840'}" stroke-width="${on ? 6 : 3}" opacity="${on ? 0.95 : 0.7}"/>`; }
  for (const id of vis) {
    const n = TAL[id], on = bld.has(id) || id === 'hub', can = canAlloc(id), r = { hub: 24, min: 13, not: 19, key: 27, hyb: 14, cls: 20 }[n.tipo];
    o += `<g class="tn ${on ? 'on' : can ? 'can' : 'off'}" data-id="${id}" transform="translate(${n.x},${n.y})"><circle r="${r + 4}" fill="#0c0a14" stroke="${on ? n.cor : can ? '#fff' : '#3a3550'}" stroke-width="${n.tipo === 'key' ? 5 : 3}"/><clipPath id="c${id}"><circle r="${r}"/></clipPath>${id === 'hub' ? `<circle r="${r}" fill="#ffe9a8"/>` : `<image href="${nodeIcon(n)}" x="${-r}" y="${-r}" width="${2 * r}" height="${2 * r}" clip-path="url(#c${id})" opacity="${on ? 1 : can ? 0.8 : 0.35}"/>`}${n.tipo === 'key' ? `<circle r="${r + 9}" fill="none" stroke="${n.cor}" stroke-width="2" opacity=".6"/>` : ''}</g>`;
  }
  svg.innerHTML = o + '</g>';
}
function nodeInfo(id) {
  const n = TAL[id], br = BR.find(x => x.id === n.branch), on = H().builds[H().sel].includes(id);
  $('#tinfo').innerHTML = `<b style="color:${n.cor}">${esc(n.nome)}</b> <small>${{ hub: 'Origem', min: 'Menor', not: 'Notável', key: 'PEDRA-CHAVE', hyb: 'Híbrido', cls: 'Classe' }[n.tipo]}${br ? ' · ' + br.nome : ''}${on ? ' · escolhido' : ''}</small><div>${fxText(n.fx).map(esc).join('<br>')}</div>${n.desc ? `<p>${esc(n.desc)}</p>` : ''}`;
}

// ---- eventos de clique ---------------------------------------------------------------------------------------------------------------
function act(a, v, t) {
  switch (a) {
    case 'play': P.run = !P.run; break; case 'speed': P.speed = P.speed % 3 + 1; break;
    case 'boss': goBoss(); break; case 'panel': if (v === 'pvp') sel.opps = null; openPanel(v); return;
    case 'close': closePanel(); return; case 'ctab': sel.tab = v; G.chatDirty = true; break;
    case 'goStage': if (!pvpLocked()) { startStage(+v); closePanel(); } return;
    case 'cls': switchClass(v); break;
    case 'unequip': unequip(v); break; case 'equip': equip(P.inv.find(i => i.id === +v)); break; case 'sell': salvage(P.inv.find(i => i.id === +v)); break;
    case 'tgl': P[v] = t.checked; break; case 'cslot': sel.craftSlot = v; break; case 'cris': sel.cristal = t.checked; break;
    case 'craft': sel.lastCraft = craft(sel.craftSlot, sel.cristal); break; case 'up': upgrade(H().eq[SLOTS.find(s => H().eq[s.id] && H().eq[s.id].id === +v).id]); break;
    case 'fight': startPvp(sel.opps[+v]); closePanel(); return; case 'reopp': sel.opps = null; break;
    case 'bslot': selectBuild(+v); break; case 'tmode': tmode = v; break;
    case 'suggest': suggestBuild($('#selE').value, $('#selR').value); break;
    case 'mapbuild': { const b = BIOMES[STAGES[P.stage].biome]; suggestBuild(b.weak, STAGES[P.stage].boss || STAGES[bossIdx()].boss && P.stage % 5 === 4 ? 'tank' : 'atk'); break; }
    case 'clearb': clearBuild(); break; case 'reset': if (confirm('Apagar o progresso?')) { resetSave(); closePanel(); } return;
    case 'tune': { CONFIG[v].value = +t.value; const e = $('#tv_' + v); if (e) e.textContent = t.value; dispatchEvent(new Event('tune')); return; }
  }
  save(); if (PANEL) { const sc = $('#pb') && $('#pb').scrollTop; renderPanel(); if (sc) $('#pb').scrollTop = sc; } updateHud(true);
}
document.addEventListener('click', e => {
  const t = e.target.closest('[data-act]'); if (t && t.tagName !== 'INPUT') { startAudio(); act(t.dataset.act, t.dataset.v, t); return; }
  const g = e.target.closest('g.tn'); if (g && !TV.moved) { const id = g.dataset.id; if (tmode === 'rem' || e.shiftKey) refund(id); else alloc(id); renderPanel(); nodeInfo(id); updateHud(true); }
});
document.addEventListener('input', e => { const t = e.target; if (t.dataset && t.dataset.act === 'tune') act('tune', t.dataset.v, t); });
document.addEventListener('change', e => { const t = e.target; if (t.dataset && (t.dataset.act === 'tgl' || t.dataset.act === 'cris')) act(t.dataset.act, t.dataset.v, t); });
document.addEventListener('contextmenu', e => { const g = e.target.closest('g.tn'); if (g) { e.preventDefault(); refund(g.dataset.id); renderPanel(); updateHud(true); } });
document.addEventListener('mouseover', e => { const g = e.target.closest('g.tn'); if (g) nodeInfo(g.dataset.id); });
// pan e zoom
let drag = null;
document.addEventListener('pointerdown', e => { if (e.target.closest('#tview') && !e.target.closest('.thint')) { drag = { x: e.clientX, y: e.clientY, tx: TV.x, ty: TV.y }; TV.moved = false; } });
addEventListener('pointermove', e => { if (!drag) return; const k = STAGE_K || 1, dx = (e.clientX - drag.x) / k, dy = (e.clientY - drag.y) / k; if (Math.abs(dx) + Math.abs(dy) > 4) TV.moved = true; if (TV.moved) { TV.x = drag.tx + dx; TV.y = drag.ty + dy; drawTree(); } });
addEventListener('pointerup', () => { drag = null; setTimeout(() => { TV.moved = false; }, 0); });
document.addEventListener('wheel', e => { if (e.target.closest('#tview')) { e.preventDefault(); TV.k = clamp(TV.k * (e.deltaY < 0 ? 1.12 : 0.89), 0.25, 1.6); drawTree(); } }, { passive: false });
