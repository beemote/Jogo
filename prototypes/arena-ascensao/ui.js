// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Interface em canvas (modo imediato): botões registrados a cada quadro ------------------------------
let ui = [], mx = -1, my = -1, uiModal = false;
const TABS = ['Liga', 'Lutadores', 'Itens', 'Loja', 'História'];
function rr(c, x, y, w, h, r) { c.beginPath(); c.moveTo(x + r, y); c.arcTo(x + w, y, x + w, y + h, r); c.arcTo(x + w, y + h, x, y + h, r); c.arcTo(x, y + h, x, y, r); c.arcTo(x, y, x + w, y, r); c.closePath(); }
function toast(t) { state.toast = { t: 2.4, txt: t }; }
function btn(x, y, w, h, label, fn, o = {}) {
  const en = o.en !== false, hov = en && mx >= x && mx <= x + w && my >= y && my <= y + h, c = ctx;
  rr(c, x, y, w, h, 10);
  c.fillStyle = !en ? 'rgba(60,54,84,.7)' : o.active ? '#6a4cc4' : hov ? (o.hot || '#5a45a8') : (o.col || '#3b2f78'); c.fill();
  c.strokeStyle = !en ? '#4a4466' : o.active || o.gold ? '#ffcf4a' : '#8a78d8'; c.lineWidth = o.gold ? 3 : 2; c.stroke();
  const sz = o.size || 22;
  if (o.sub) { text(label, x + w / 2, y + h / 2 - 9, sz, en ? '#fff' : '#8a8498'); text(o.sub, x + w / 2, y + h / 2 + 14, 17, en ? (o.subCol || '#ffe9a8') : '#7a7488'); }
  else text(label, x + w / 2, y + h / 2, sz, en ? '#fff' : '#8a8498');
  ui.push({ x, y, w, h, fn: en ? fn : null, modal: uiModal });
}
function panel(x, y, w, h, title) {
  const c = ctx; rr(c, x, y, w, h, 14); c.fillStyle = 'rgba(14,10,34,.86)'; c.fill(); c.strokeStyle = '#3a2f66'; c.lineWidth = 2; c.stroke();
  if (title) text(title, x + 16, y + 22, 20, '#ffcf4a', 'left');
}
function wrapLines(s, maxW, size) {
  ctx.font = `${size}px ${FONT}`; const out = []; let line = '';
  for (const w of String(s).split(' ')) { const t = line ? line + ' ' + w : w; if (ctx.measureText(t).width > maxW && line) { out.push(line); line = w; } else line = t; }
  if (line) out.push(line); return out;
}
function para(s, x, y, maxW, size, col, lh) { wrapLines(s, maxW, size).forEach((l, i) => text(l, x, y + i * (lh || size + 6), size, col, 'left')); return wrapLines(s, maxW, size).length; }
function stars(c, x, y, n, max = 5, sz = 9) { for (let i = 0; i < max; i++) star(c, x + i * (sz * 2.2), y, sz, i < n ? '#ffcf4a' : '#3a3358'); }
function figAt(arch, hue, x, gy, scale, face = 1, alpha = 1) { drawFig(ctx, { x, gy, face, arch, hue, t: state.tt, scale, arm: 0.5 + Math.sin(state.tt * 3) * 0.06, alpha }); }
function pw(v) { return Math.round(v).toLocaleString('pt-BR'); }

// ---- entrada de ponteiro ---------------------------------------------------------------------------------------------
function toLogical(e) { const r = canvas.getBoundingClientRect(); return [(e.clientX - r.left) * W / r.width, (e.clientY - r.top) * H / r.height]; }
const ptrBtn = new Map();
addEventListener('pointermove', e => { [mx, my] = toLogical(e); });
addEventListener('pointerdown', e => {
  [mx, my] = toLogical(e);
  if (scene === 'play' && isTouch !== undefined && state.duel) {
    for (const b of TBTN) if (Math.hypot(mx - b.x, my - b.y) <= b.r + 8) { down.add(b.code); hit.add(b.code); ptrBtn.set(e.pointerId, b.code); return; }
  }
  if (scene === 'title' && !state.toast) { /* clique inicia pelo botão */ }
});
addEventListener('pointerup', e => {
  const code = ptrBtn.get(e.pointerId); if (code) { down.delete(code); ptrBtn.delete(e.pointerId); return; }
  [mx, my] = toLogical(e);
  for (let i = ui.length - 1; i >= 0; i--) { const u = ui[i]; if (uiModal && !u.modal) continue; if (mx >= u.x && mx <= u.x + u.w && my >= u.y && my <= u.y + u.h) { if (u.fn) u.fn(); return; } }
});
addEventListener('wheel', e => {
  if (scene !== 'hub') return; const d = Math.sign(e.deltaY);
  if (state.tab === 0) state.rowTop = Math.max(0, Math.min(20, state.rowTop + d)); if (state.tab === 2) state.itemPage = Math.max(0, state.itemPage + d);
});

// ---- barra superior e abas ------------------------------------------------------------------------------------------
function topBar() {
  const c = ctx; c.fillStyle = 'rgba(8,6,20,.92)'; c.fillRect(0, 0, W, 64);
  text('ARENA ASCENSÃO', 24, 32, 30, '#ffcf4a', 'left');
  iconSkill(c, 'ouro', 420, 32, 26, '#fff'); text(pw(S.ouro), 440, 32, 26, '#ffe9a8', 'left');
  text('Poder ' + pw(poderJogador()), 600, 32, 26, '#fff', 'left');
  iconSkill(c, 'trofeu', 800, 32, 24, '#ffcf4a'); text('Ranking #' + meuRank() + ' de 31', 822, 32, 26, '#fff', 'left');
  text('Temporada ' + (S.temporada + 1), W - 24, 32, 24, '#b9a8ff', 'right');
  TABS.forEach((t, i) => btn(24 + i * 154, 72, 148, 42, t, () => { state.tab = i; }, { active: state.tab === i, size: 21 }));
  if (!state.toast) text('1-5 abas · Enter lutar · Esc menu', W - 24, 94, 17, 'rgba(255,255,255,.55)', 'right');
}

// ---- LIGA ---------------------------------------------------------------------------------------------------------------
function dificuldade(rv) {
  const r = rv.poder / Math.max(1, loadoutOf(S.ativo).poder);
  return r < 0.8 ? ['Fácil', '#6fd36f'] : r < 1.1 ? ['Equilibrado', '#ffe45e'] : r < 1.5 ? ['Difícil', '#ff9a4a'] : ['Brutal', '#ff5a5a'];
}
function tabLiga() {
  const c = ctx, L = ranking(), rv = rivais();
  panel(24, 124, 700, 572, 'Ranking de Poder');
  const rows = 11, top = Math.max(0, Math.min(L.length - rows, state.rowTop));
  for (let i = 0; i < rows; i++) {
    const e = L[top + i]; if (!e) break; const y = 156 + i * 48, rank = top + i + 1;
    c.fillStyle = e.eu ? 'rgba(255,207,74,.22)' : (state.selRival === (e.r && e.r.idx)) ? 'rgba(138,120,216,.35)' : 'rgba(255,255,255,.04)'; rr(c, 36, y, 676, 42, 8); c.fill();
    text('#' + rank, 60, y + 21, 22, rank <= 3 ? '#ffcf4a' : '#d8d0f0', 'left');
    if (e.eu) { text('VOCÊ  ·  ' + LUT_BY[S.ativo].nome, 130, y + 21, 22, '#ffe9a8', 'left'); text(pw(e.poder), 560, y + 21, 22, '#ffe9a8', 'right'); }
    else {
      const r = e.r; if (r.guardiao) iconSkill(c, 'trofeu', 118, y + 21, 18, '#ffcf4a');
      text(r.nome, 140, y + 21, 22, '#fff', 'left'); text(r.arch.cls + ' · ' + nomeEstilo(r.estilo), 330, y + 21, 16, '#b9a8ff', 'left'); text(pw(r.poder), 590, y + 21, 22, '#ffe9a8', 'right');
      if (venceu(r.idx)) text('Vencido', 700, y + 21, 17, '#6fd36f', 'right');
      ui.push({ x: 36, y, w: 676, h: 42, fn: () => { state.selRival = r.idx; }, modal: false });
    }
  }
  btn(640, 126, 40, 26, '▲'.replace('▲', '^'), () => { state.rowTop = Math.max(0, state.rowTop - 3); }, { size: 18 });
  btn(684, 126, 36, 26, 'v', () => { state.rowTop = Math.min(19, state.rowTop + 3); }, { size: 18 });
  // detalhe do rival
  const r = rv[state.selRival]; panel(744, 124, 512, 572, 'Desafio');
  figAt(r.arch.arch, r.hue, 1000, 380, 1.1, -1);
  text(r.nome, 1000, 160, 30, '#fff'); text(r.arch.cls + (r.guardiao ? ' · Guardião' : ''), 1000, 190, 20, '#b9a8ff');
  const [dl, dc] = dificuldade(r); text('Poder ' + pw(r.poder) + '  ·  ' + dl, 1000, 392, 24, dc);
  text('Estilo: ' + nomeEstilo(r.estilo), 1000, 426, 22, '#ffe9a8'); para(ESTILO_DICA[r.estilo], 776, 452, 450, 19, '#d8d0f0', 24);
  const gold = Math.round((tune.goldBase + r.poder * tune.goldPerPower) * (venceu(r.idx) ? 1 : 3));
  iconSkill(c, 'ouro', 790, 534, 22, '#fff'); text('Recompensa: ' + pw(gold) + (venceu(r.idx) ? '' : '  (primeira vitória x3)'), 812, 534, 20, '#ffe9a8', 'left');
  text('+ chance de item e de fragmentos de ' + r.arch.nome, 776, 562, 18, '#b9a8ff', 'left');
  text('Seu lutador: ' + LUT_BY[S.ativo].nome + ' (Poder ' + pw(loadoutOf(S.ativo).poder) + ')', 776, 598, 19, '#fff', 'left');
  btn(776, 622, 200, 56, 'Trocar lutador', () => { state.tab = 1; state.selLut = S.ativo; }, { size: 20 });
  btn(996, 622, 236, 56, 'DESAFIAR', () => irParaPrep(r), { size: 28, gold: true, col: '#6a3fc4' });
}
function irParaPrep(rv) { state.prepRival = rv; scene = 'prep'; }

// ---- LUTADORES ------------------------------------------------------------------------------------------------------------
function skillRows(x, y, w, id, rowH = 46) {
  const c = ctx, o = S.lutadores[id], d = LUT_BY[id];
  d.skills.forEach((sk, i) => {
    const s = SK[sk], on = o.skills.includes(sk), yy = y + i * rowH;
    rr(c, x, yy, w, rowH - 6, 8); c.fillStyle = on ? 'rgba(106,76,196,.45)' : 'rgba(255,255,255,.05)'; c.fill(); c.strokeStyle = on ? '#ffcf4a' : '#3a2f66'; c.lineWidth = 2; c.stroke();
    iconSkill(c, s.t, x + 26, yy + (rowH - 6) / 2, 28, on ? '#fff' : '#8a8498');
    text(s.nome, x + 54, yy + 13, 19, on ? '#fff' : '#a69fc0', 'left'); text(s.desc + '  ·  Foco ' + s.foco + ' · ' + s.cd + 's', x + 54, yy + 31, 15, '#b9a8ff', 'left');
    text(on ? 'No time' : 'Fora', x + w - 12, yy + (rowH - 6) / 2, 16, on ? '#ffcf4a' : '#6a6080', 'right');
    ui.push({ x, y: yy, w, h: rowH - 6, fn: () => toggleSkill(id, sk), modal: uiModal });
  });
}
function tabLutadores() {
  const c = ctx; panel(24, 124, 350, 572, 'Seus lutadores');
  LUT.forEach((l, i) => {
    const o = S.lutadores[l.id], y = 156 + i * 88, sel = state.selLut === l.id;
    rr(c, 36, y, 326, 80, 10); c.fillStyle = sel ? 'rgba(138,120,216,.4)' : 'rgba(255,255,255,.05)'; c.fill(); c.strokeStyle = sel ? '#ffcf4a' : '#3a2f66'; c.lineWidth = 2; c.stroke();
    c.save(); c.beginPath(); c.rect(36, y, 90, 80); c.clip(); figAt(l.arch, l.hue, 80, y + 74, 0.5, 1, o ? 1 : 0.35); c.restore();
    text(l.nome + (S.ativo === l.id ? '  (ativo)' : ''), 134, y + 20, 21, o ? '#fff' : '#8a8498', 'left'); text(l.cls, 134, y + 44, 16, '#b9a8ff', 'left');
    if (o) { text('Nv ' + o.lvl, 134, y + 64, 16, '#ffe9a8', 'left'); stars(c, 220, y + 64, o.star, 5, 7); text(pw(poderDe(lutadorStats(l.id))), 350, y + 22, 18, '#ffe9a8', 'right'); }
    else { iconSkill(c, 'trava', 340, y + 24, 20, '#8a8498'); text('Fragmentos ' + ((S.fragLoc && S.fragLoc[l.id]) || 0) + '/3', 134, y + 64, 16, '#8a8498', 'left'); }
    ui.push({ x: 36, y, w: 326, h: 80, fn: () => { state.selLut = l.id; }, modal: false });
  });
  const id = state.selLut, d = LUT_BY[id], o = S.lutadores[id];
  panel(388, 124, 868, 572);
  figAt(d.arch, d.hue, 540, 330, 1.0, 1, o ? 1 : 0.4);
  text(d.nome + ' · ' + d.cls, 410, 148, 26, '#fff', 'left');
  if (!o) {
    para(d.hist, 410, 360, 420, 20, '#d8d0f0', 26);
    text('Fragmentos: ' + ((S.fragLoc && S.fragLoc[id]) || 0) + '/3 (vença rivais desta classe)', 410, 440, 19, '#b9a8ff', 'left');
    btn(410, 470, 360, 60, 'Contratar', () => { if (contratar(id)) toast(d.nome + ' entrou para o time!'); else toast('Ouro insuficiente'); }, { en: S.ouro >= custoContratar(), size: 24, sub: pw(custoContratar()) + ' ouro' });
    skillRows(800, 360, 440, id);
    return;
  }
  stars(c, 416, 180, o.star, 5, 11); text('Nível ' + o.lvl + ' / ' + tune.levelCap, 530, 180, 20, '#ffe9a8', 'left');
  const st = lutadorStats(id), base = statsOf(d, o, []);
  const rows = [['Vida', 'hp'], ['Ataque', 'atk'], ['Defesa', 'def'], ['Velocidade', 'spd'], ['Crítico', 'crit']];
  rows.forEach(([n, k], i) => {
    const y = 200 + i * 29; text(n, 700, y, 21, '#d8d0f0', 'left'); text(k === 'crit' ? st[k].toFixed(1) + '%' : pw(st[k]), 860, y, 22, '#fff', 'left');
    const b = st[k] - base[k]; if (b > 0.4) text('+' + (k === 'crit' ? b.toFixed(1) : Math.round(b)), 960, y, 18, '#6fd36f', 'left');
  });
  text('Poder', 1100, 214, 20, '#b9a8ff'); text(pw(poderDe(st)), 1100, 252, 44, '#ffcf4a');
  btn(700, 340, 170, 50, 'Evoluir', () => { if (evoluirLut(id)) toast('Nível ' + o.lvl); }, { en: o.lvl < tune.levelCap && S.ouro >= custoNivel(o), size: 21, sub: o.lvl >= tune.levelCap ? 'máximo' : pw(custoNivel(o)) + ' ouro' });
  btn(884, 340, 170, 50, 'Estrela', () => { if (estrelaLut(id)) toast('Estrela ' + o.star + '!'); }, { en: o.star < 5 && o.frag >= custoEstrela(o), size: 21, sub: o.star >= 5 ? 'máximo' : o.frag + '/' + custoEstrela(o) + ' fragm.' });
  btn(1068, 340, 170, 50, S.ativo === id ? 'Ativo' : 'Usar', () => { S.ativo = id; salvar(); toast(d.nome + ' é seu lutador ativo'); }, { en: S.ativo !== id, size: 21 });
  ARQ_SLOTS.forEach((sl, i) => {
    const x = 400 + i * 284, y = 402, it = o.eq[sl] != null ? S.itens.find(q => q.uid === o.eq[sl]) : null;
    rr(c, x, y, 276, 64, 10); c.fillStyle = 'rgba(255,255,255,.06)'; c.fill(); c.strokeStyle = it ? RAR[it.r].cor : '#3a2f66'; c.lineWidth = 2; c.stroke();
    iconSkill(c, sl, x + 28, y + 32, 30, it ? RAR[it.r].cor : '#6a6080');
    if (it) { text(itemNome(it) + (it.lvl ? ' +' + it.lvl : ''), x + 56, y + 20, 18, RAR[it.r].cor, 'left'); text(itemDesc(it), x + 56, y + 44, 14, '#d8d0f0', 'left'); }
    else { text(SLOT_NOME[sl], x + 56, y + 20, 18, '#8a8498', 'left'); text('vazio · clique para equipar', x + 56, y + 44, 15, '#6a6080', 'left'); }
    ui.push({ x, y, w: 276, h: 64, fn: () => { state.modal = { slot: sl, id }; }, modal: false });
  });
  text('Habilidades (escolha 3 de 4)', 410, 488, 18, '#ffcf4a', 'left'); skillRows(400, 502, 840, id, 48);
}

// ---- ITENS --------------------------------------------------------------------------------------------------------------------
function itensOrdenados() { return S.itens.slice().sort((a, b) => b.r - a.r || ARQ_SLOTS.indexOf(a.slot) - ARQ_SLOTS.indexOf(b.slot) || b.lvl - a.lvl || a.uid - b.uid); }
function tabItens() {
  const c = ctx, L = itensOrdenados(), per = 9, pages = Math.max(1, Math.ceil(L.length / per)); state.itemPage = Math.max(0, Math.min(pages - 1, state.itemPage));
  panel(24, 124, 700, 572, 'Inventário (' + L.length + ')');
  L.slice(state.itemPage * per, state.itemPage * per + per).forEach((it, i) => {
    const y = 156 + i * 52, sel = state.selItem === it.uid, dn = dono(it);
    rr(c, 36, y, 676, 46, 8); c.fillStyle = sel ? 'rgba(138,120,216,.4)' : 'rgba(255,255,255,.05)'; c.fill(); c.strokeStyle = sel ? '#ffcf4a' : RAR[it.r].cor; c.lineWidth = sel ? 3 : 1.5; c.stroke();
    iconSkill(c, it.slot, 62, y + 23, 26, RAR[it.r].cor); text(itemNome(it) + (it.lvl ? ' +' + it.lvl : ''), 90, y + 15, 19, RAR[it.r].cor, 'left'); text(itemDesc(it), 90, y + 35, 14, '#d8d0f0', 'left');
    if (dn) text(dn.nome, 700, y + 23, 16, '#6fd36f', 'right'); else text(RAR[it.r].nome, 700, y + 23, 16, '#8a8498', 'right');
    ui.push({ x: 36, y, w: 676, h: 46, fn: () => { state.selItem = it.uid; }, modal: false });
  });
  btn(36, 640, 120, 44, '< Pág.', () => { state.itemPage = Math.max(0, state.itemPage - 1); }, { size: 18 });
  text((state.itemPage + 1) + ' / ' + pages, 380, 662, 20, '#d8d0f0');
  btn(592, 640, 120, 44, 'Pág. >', () => { state.itemPage = Math.min(pages - 1, state.itemPage + 1); }, { size: 18 });
  panel(744, 124, 512, 572, 'Detalhes');
  const it = S.itens.find(i => i.uid === state.selItem) || null;
  if (!it) { text('Escolha um item da lista', 1000, 300, 22, '#8a8498'); text('Evolua até +' + ITEM_MAX + ', equipe nos lutadores', 1000, 336, 18, '#6a6080'); return; }
  const dn = dono(it), ativoO = S.lutadores[S.ativo];
  iconSkill(c, it.slot, 800, 190, 56, RAR[it.r].cor);
  text(itemNome(it), 1020, 180, 26, RAR[it.r].cor); text(RAR[it.r].nome + ' · ' + SLOT_NOME[it.slot] + ' · Nível +' + it.lvl, 1020, 212, 19, '#d8d0f0');
  text(itemDesc(it), 1000, 262, 18, '#fff');
  if (it.lvl < ITEM_MAX) { const nx = { ...it, lvl: it.lvl + 1 }; text('Próximo nível: ' + itemDesc(nx), 1000, 296, 16, '#6fd36f'); }
  const atual = ativoO.eq[it.slot] != null ? S.itens.find(q => q.uid === ativoO.eq[it.slot]) : null;
  text(dn ? 'Equipado em ' + dn.nome : 'Livre', 1000, 340, 20, dn ? '#6fd36f' : '#b9a8ff');
  if (atual && atual !== it) text('Em ' + LUT_BY[S.ativo].nome + ': ' + itemNome(atual) + ' +' + atual.lvl, 1000, 370, 16, '#8a8498');
  btn(776, 410, 460, 54, 'Equipar em ' + LUT_BY[S.ativo].nome, () => { equipar(S.ativo, it); toast('Equipado'); }, { en: atual !== it, size: 22, gold: true });
  btn(776, 478, 224, 54, 'Evoluir', () => { if (evoluirItem(it)) toast('Item evoluiu para +' + it.lvl); }, { en: it.lvl < ITEM_MAX && S.ouro >= itemUpCost(it), size: 21, sub: it.lvl >= ITEM_MAX ? 'máximo' : pw(itemUpCost(it)) + ' ouro' });
  btn(1012, 478, 224, 54, 'Vender', () => { const g = Math.round(itemPreco(it) * tune.sellRate); if (venderItem(it)) { toast('Vendido por ' + g); state.selItem = null; } }, { en: !dn, size: 21, sub: '+' + pw(Math.round(itemPreco(it) * tune.sellRate)) + ' ouro' });
  if (dn) btn(776, 546, 460, 44, 'Desequipar de ' + dn.nome, () => { desequipar(dn.id, it.slot); }, { size: 18 });
}

// ---- LOJA ------------------------------------------------------------------------------------------------------------------------
function tabLoja() {
  const c = ctx; lojaGerar(false);
  panel(24, 124, 780, 572, 'Loja do dia (muda a cada duelo)');
  S.loja.stock.forEach((it, i) => {
    const x = 40 + (i % 3) * 252, y = 160 + Math.floor(i / 3) * 264;
    rr(c, x, y, 240, 250, 12); c.fillStyle = it.vendido ? 'rgba(255,255,255,.03)' : 'rgba(255,255,255,.07)'; c.fill(); c.strokeStyle = RAR[it.r].cor; c.lineWidth = 2; c.globalAlpha = it.vendido ? 0.4 : 1; c.stroke();
    iconSkill(c, it.slot, x + 120, y + 52, 58, RAR[it.r].cor);
    text(itemNome(it), x + 120, y + 106, 19, RAR[it.r].cor); text(RAR[it.r].nome + ' · ' + SLOT_NOME[it.slot], x + 120, y + 130, 16, '#d8d0f0');
    wrapLines(itemDesc(it), 216, 15).forEach((l, k) => text(l, x + 120, y + 156 + k * 19, 15, '#fff'));
    c.globalAlpha = 1;
    btn(x + 20, y + 196, 200, 44, it.vendido ? 'Vendido' : 'Comprar', () => { if (comprar(it)) toast('Comprado: ' + itemNome(it)); }, { en: !it.vendido && S.ouro >= it.preco, size: 20, sub: it.vendido ? undefined : pw(it.preco) + ' ouro' });
  });
  panel(824, 124, 432, 572, 'Forja e troca');
  para('Troque 3 itens livres da mesma raridade por 1 item aleatório da raridade seguinte.', 842, 170, 396, 17, '#d8d0f0', 22);
  for (let r = 0; r < 4; r++) {
    const n = S.itens.filter(i => i.r === r && !dono(i)).length, y = 240 + r * 76;
    rr(c, 840, y, 400, 66, 10); c.fillStyle = 'rgba(255,255,255,.05)'; c.fill();
    text('3x ' + RAR[r].nome, 856, y + 22, 19, RAR[r].cor, 'left'); text('livres: ' + n, 856, y + 46, 16, '#8a8498', 'left');
    btn(1010, y + 8, 220, 50, '→ ' + RAR[r + 1].nome, () => { const novo = forjar(r); if (novo) toast('Forjou: ' + itemNome(novo)); }, { en: n >= 3, size: 19, col: '#3b2f78' });
  }
  btn(842, 560, 396, 52, 'Renovar a loja', () => { S.ouro -= tune.shopRefresh; lojaGerar(true); }, { en: S.ouro >= tune.shopRefresh, size: 21, sub: pw(tune.shopRefresh) + ' ouro' });
  text('Venda itens na aba Itens', 1040, 640, 17, '#8a8498');
}

// ---- HISTÓRIA -----------------------------------------------------------------------------------------------------------------
function capLiberado(i) { return i === 0 || !!S.capsVistos[i]; }
function tabHistoria() {
  const c = ctx; panel(24, 124, 420, 572, 'Capítulos');
  HISTORIA.forEach((h, i) => {
    const y = 156 + i * 80, lib = capLiberado(i), sel = state.selCap === i;
    rr(c, 36, y, 396, 70, 10); c.fillStyle = sel ? 'rgba(138,120,216,.4)' : 'rgba(255,255,255,.05)'; c.fill(); c.strokeStyle = sel ? '#ffcf4a' : '#3a2f66'; c.lineWidth = 2; c.stroke();
    text(lib ? h.titulo : 'Capítulo ' + (i + 1) + ': ???', 52, y + 26, 19, lib ? '#fff' : '#6a6080', 'left');
    const gi = Object.keys(GUARDIOES).find(k => GUARDIOES[k] === i); text(lib ? 'Liberado' : 'Vença ' + RIVAIS_NOME[gi], 52, y + 50, 16, lib ? '#6fd36f' : '#8a8498', 'left');
    ui.push({ x: 36, y, w: 396, h: 70, fn: () => { state.selCap = i; }, modal: false });
  });
  panel(460, 124, 796, 572); const i = state.selCap, h = HISTORIA[i], lib = capLiberado(i);
  if (!lib) { text('Capítulo trancado', 858, 360, 28, '#6a6080'); return; }
  text(h.titulo, 484, 156, 26, '#ffcf4a', 'left'); let y = 200;
  for (const [who, line] of h.lines.concat(S.capsVistos[i] === 2 ? h.fim : [])) {
    text(who, 484, y, 20, '#b9a8ff', 'left'); y += 28; y += para(line, 484, y, 740, 20, '#fff', 28) * 28 + 18;
  }
}

// ---- preparação e resultados --------------------------------------------------------------------------------------------------
function ownedIds() { return LUT.filter(l => S.lutadores[l.id]).map(l => l.id); }
function scenePrep() {
  const c = ctx, rv = state.prepRival, id = S.ativo, lo = loadoutOf(id), d = LUT_BY[id], ids = ownedIds();
  drawArena(c, state.tt); c.fillStyle = 'rgba(8,6,20,.82)'; c.fillRect(0, 0, W, H);
  text('Preparar duelo', W / 2, 36, 36, '#ffcf4a');
  panel(40, 70, 590, 560); text(d.nome + ' · ' + d.cls, 60, 100, 26, '#fff', 'left');
  figAt(d.arch, d.hue, 160, 300, 1.15); stars(c, 60, 128, S.lutadores[id].star, 5, 9);
  text('Nv ' + S.lutadores[id].lvl, 230, 128, 18, '#ffe9a8', 'left');
  const rows = [['Vida', 'hp'], ['Ataque', 'atk'], ['Defesa', 'def'], ['Veloc.', 'spd'], ['Crít.', 'crit']];
  rows.forEach(([n, k], i) => { text(n, 300, 170 + i * 30, 19, '#d8d0f0', 'left'); text(k === 'crit' ? lo.st[k].toFixed(1) + '%' : pw(lo.st[k]), 400, 170 + i * 30, 20, '#fff', 'left'); });
  text('Poder ' + pw(lo.poder), 500, 130, 24, '#ffcf4a', 'left');
  btn(60, 330, 80, 44, '<', () => { const k = ids.indexOf(S.ativo); S.ativo = ids[(k + ids.length - 1) % ids.length]; salvar(); }, { en: ids.length > 1, size: 24 });
  text('trocar lutador', 230, 352, 18, '#8a8498'); btn(320, 330, 80, 44, '>', () => { const k = ids.indexOf(S.ativo); S.ativo = ids[(k + 1) % ids.length]; salvar(); }, { en: ids.length > 1, size: 24 });
  text('Habilidades (3 de 4)', 60, 404, 18, '#ffcf4a', 'left'); skillRows(56, 418, 560, id, 50);
  panel(650, 70, 590, 560); text(rv.nome, 670, 100, 26, '#fff', 'left'); text(rv.arch.cls + (rv.guardiao ? ' · Guardião' : ''), 670, 128, 18, '#b9a8ff', 'left');
  figAt(rv.arch.arch, rv.hue, 1000, 300, 1.15, -1);
  const [dl, dcol] = dificuldade(rv); text('Poder ' + pw(rv.poder) + ' · ' + dl, 670, 170, 22, dcol, 'left');
  text('Estilo: ' + nomeEstilo(rv.estilo), 670, 350, 24, '#ffe9a8', 'left'); para(ESTILO_DICA[rv.estilo], 670, 384, 540, 21, '#d8d0f0', 28);
  text('Como vencer', 670, 450, 20, '#ffcf4a', 'left');
  para('Leve vence Pesado (interrompe). Pesado quebra a Guarda. Guarda no início do golpe inimigo faz PARRY e pune. A esquiva (Espaço) é invulnerável por um instante.', 670, 480, 550, 18, '#d8d0f0', 25);
  btn(670, 566, 220, 52, 'Voltar (Esc)', () => { scene = 'hub'; }, { size: 20 });
  btn(910, 566, 316, 52, 'LUTAR (Enter)', () => iniciarLuta(), { size: 28, gold: true, col: '#6a3fc4' });
}
function iniciarLuta() {
  const rv = state.prepRival; state.rankAntes = meuRank();
  const seen = rv.guardiao && !S.capsVistos[rv.cap] && !venceu(rv.idx);
  const go = () => { startDuel(loadoutOf(S.ativo), rv); };
  if (seen) { S.capsVistos[rv.cap] = true; salvar(); abrirHistoria(HISTORIA[rv.cap].lines, go); } else go();
}
function abrirHistoria(lines, then) { const s = { lines, i: 0, then }; state.story = s; state.storyAdv = () => { s.i++; if (s.i >= s.lines.length) s.then(); }; scene = 'story'; }
function sceneResults() {
  const c = ctx, R = state.result; drawArena(c, state.tt); c.fillStyle = 'rgba(8,6,20,.8)'; c.fillRect(0, 0, W, H);
  text(R.ganhou ? 'VITÓRIA' : 'DERROTA', W / 2, 90, 76, R.ganhou ? '#ffcf4a' : '#ff7a6a'); text(R.how + (R.primeira ? '  ·  Primeira vitória sobre ' + state.duel.rival.nome + '!' : ''), W / 2, 150, 24, '#d8d0f0');
  panel(300, 190, 680, 380);
  iconSkill(c, 'ouro', 350, 232, 30, '#fff'); text('+' + pw(R.ouro) + ' ouro', 386, 232, 30, '#ffe9a8', 'left');
  let y = 280;
  for (const it of R.itens) { iconSkill(c, it.slot, 350, y, 28, RAR[it.r].cor); text('Item: ' + itemNome(it) + ' (' + RAR[it.r].nome + ')', 386, y, 22, RAR[it.r].cor, 'left'); y += 42; }
  if (R.frag) { text('Fragmentos de ' + LUT_BY[R.frag.id].nome + ' +' + R.frag.n, 350, y, 22, '#b9a8ff', 'left'); y += 42; }
  if (R.novoLut) { text('NOVO LUTADOR: ' + LUT_BY[R.novoLut].nome + '!', 350, y, 26, '#6fd36f', 'left'); y += 42; }
  text('Ranking: #' + R.rankAntes + (R.rankDepois !== R.rankAntes ? '  →  #' + R.rankDepois : '') + '   ·   Poder ' + pw(R.poder), 350, 520, 24, '#fff', 'left');
  text('Dano causado ' + Math.round(R.stats.dealt) + ' · recebido ' + Math.round(R.stats.taken) + ' · parries ' + R.stats.parries + ' · maior combo ' + R.stats.maxCombo, W / 2, 604, 19, '#b9a8ff');
  btn(500, 630, 280, 56, 'Continuar (Enter)', () => sairResultados(), { size: 24, gold: true, col: '#6a3fc4' });
}
function sairResultados() {
  const R = state.result;
  const fim = () => { if (R.temporada) { avancarTemporada(); toast('Nova temporada! Rivais mais fortes.'); } state.selRival = Math.max(0, Math.min(29, nearestAbove())); scene = 'hub'; };
  if (R.cap != null) abrirHistoria(HISTORIA[R.cap].fim, fim); else fim();
}
function nearestAbove() { const L = ranking(), i = L.findIndex(x => x.eu); for (let k = i - 1; k >= 0; k--) if (L[k].r) return L[k].r.idx; for (let k = i + 1; k < L.length; k++) if (L[k].r) return L[k].r.idx; return 0; }
function sceneStory() {
  const c = ctx, s = state.story; drawArena(c, state.tt); c.fillStyle = 'rgba(8,6,20,.75)'; c.fillRect(0, 0, W, H);
  const [who, line] = s.lines[s.i]; panel(120, 380, 1040, 230);
  text(who, 150, 416, 28, '#ffcf4a', 'left'); para(line, 150, 462, 980, 26, '#fff', 36);
  text('Enter / clique para continuar  (' + (s.i + 1) + '/' + s.lines.length + ')', 1130, 590, 17, '#8a8498', 'right');
  ui.push({ x: 0, y: 0, w: W, h: H, fn: () => state.storyAdv(), modal: false });
}

// ---- seletor de item (modal) -----------------------------------------------------------------------------------------------------
function drawModal() {
  const m = state.modal; if (!m) { uiModal = false; return; }
  uiModal = true; const c = ctx; c.fillStyle = 'rgba(0,0,0,.65)'; c.fillRect(0, 0, W, H);
  panel(340, 130, 600, 520, 'Equipar ' + SLOT_NOME[m.slot].toLowerCase() + ' em ' + LUT_BY[m.id].nome);
  const L = itensOrdenados().filter(i => i.slot === m.slot).slice(0, 7), o = S.lutadores[m.id];
  if (!L.length) text('Nenhum item deste tipo. Compre na loja.', 640, 300, 20, '#8a8498');
  L.forEach((it, i) => {
    const y = 166 + i * 54, dn = dono(it), isCur = o.eq[m.slot] === it.uid;
    rr(c, 356, y, 568, 48, 8); c.fillStyle = isCur ? 'rgba(111,211,111,.2)' : 'rgba(255,255,255,.06)'; c.fill(); c.strokeStyle = RAR[it.r].cor; c.lineWidth = 1.5; c.stroke();
    text(itemNome(it) + (it.lvl ? ' +' + it.lvl : ''), 372, y + 16, 19, RAR[it.r].cor, 'left'); text(itemDesc(it), 372, y + 36, 14, '#d8d0f0', 'left');
    if (dn) text(isCur ? 'equipado' : dn.nome, 912, y + 24, 15, '#6fd36f', 'right');
    ui.push({ x: 356, y, w: 568, h: 48, fn: () => { equipar(m.id, it); state.modal = null; }, modal: true });
  });
  btn(366, 590, 200, 44, 'Remover', () => { desequipar(m.id, m.slot); state.modal = null; }, { size: 20 });
  btn(714, 590, 200, 44, 'Fechar', () => { state.modal = null; }, { size: 20 });
}

// ---- cenas ---------------------------------------------------------------------------------------------------------------------------
function hubKeys() {
  for (let i = 0; i < 5; i++) if (pressed('Digit' + (i + 1))) state.tab = i;
  if (state.tab === 0) {
    if (pressed('ArrowDown') || pressed('KeyS')) state.selRival = Math.min(29, state.selRival + 1); if (pressed('ArrowUp') || pressed('KeyW')) state.selRival = Math.max(0, state.selRival - 1);
    const L = ranking(), pos = L.findIndex(x => x.r && x.r.idx === state.selRival); if (pos >= 0) { if (pos < state.rowTop) state.rowTop = pos; if (pos > state.rowTop + 10) state.rowTop = pos - 10; }
    if (pressed('Enter') || pressed('Space')) irParaPrep(rivais()[state.selRival]);
  }
}
function drawTitle() {
  const c = ctx; drawArena(c, state.tt); c.fillStyle = 'rgba(8,6,20,.45)'; c.fillRect(0, 0, W, H);
  figAt('espada', 212, 330, 560, 1.7, 1); figAt('colosso', 4, 950, 560, 1.7, -1); figAt('mago', 275, 120, 560, 1.2, 1, 0.9); figAt('arco', 118, 1160, 560, 1.2, -1, 0.9);
  c.save(); c.shadowColor = '#ffb43a'; c.shadowBlur = 30; text('ARENA ASCENSÃO', W / 2, 150, 104, '#ffcf4a'); c.restore();
  text('Duelos de 75 segundos. Colecione lutadores. Suba o ranking de Poder.', W / 2, 232, 28, '#fff');
  text('Leve vence pesado · Pesado quebra guarda · Guarda no tempo certo vira parry', W / 2, 272, 21, '#d8d0f0');
  const has = S && S.duelos > 0;
  btn(W / 2 - 170, 330, 340, 70, has ? 'Continuar' : 'Jogar', () => { scene = 'hub'; }, { size: 36, gold: true, col: '#6a3fc4' });
  if (has) btn(W / 2 - 110, 416, 220, 42, state.confirmNovo ? 'Apagar? clique de novo' : 'Novo jogo', () => { if (state.confirmNovo) { novoSave(); state.confirmNovo = false; } else state.confirmNovo = true; }, { size: 18 });
  text('Enter para começar · M som · P pausa', W / 2, 700, 18, 'rgba(255,255,255,.6)');
}
function drawFigures() {
  const c = ctx; clear('#17102b'); drawArena(c, state.tt); c.fillStyle = 'rgba(8,6,20,.6)'; c.fillRect(0, 0, W, H);
  LUT.forEach((l, i) => { const x = 130 + i * 204; figAt(l.arch, l.hue, x, 300, 1.15); text(l.nome, x, 330, 22, '#fff'); text(l.cls, x, 356, 17, '#b9a8ff'); });
  const rs = [0, 7, 14, 21, 25, 29].map(i => gerarRival(i, 0));
  rs.forEach((r, i) => { const x = 130 + i * 204; figAt(r.arch.arch, r.hue, x, 560, 1.05, -1); text(r.nome, x, 590, 20, '#fff'); text(nomeEstilo(r.estilo), x, 616, 17, '#b9a8ff'); });
}
