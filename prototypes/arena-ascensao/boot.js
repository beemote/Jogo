// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Cenas e inicialização ----------------------------------------------------------------------
let saveLoaded = false;
function reset() {
  seed = Number(params.get('seed')) || CONFIG.seed;
  if (!saveLoaded) { carregar(); saveLoaded = true; }
  const ant = state;
  state = { t: 0, score: 0, gained: '', tt: 0, tab: 0, selRival: 0, selLut: S.ativo, selItem: null, selCap: 0, itemPage: 0, rowTop: 0, modal: null, toast: null, duel: null, result: null, story: null, prepRival: null, rankAntes: 1 };
  state.selRival = nearestAbove(); state.rowTop = Math.max(0, Math.min(20, meuRank() - 6)); lojaGerar(false);
}
function drawToast() {
  const t = state.toast; if (!t) return;
  ctx.globalAlpha = Math.min(1, t.t * 2); rr(ctx, 800, 72, 456, 42, 12); ctx.fillStyle = 'rgba(20,14,44,.95)'; ctx.fill(); ctx.strokeStyle = '#ffcf4a'; ctx.lineWidth = 2; ctx.stroke();
  text(t.txt, 1028, 93, 20, '#fff'); ctx.globalAlpha = 1;
}
function tickCommon(dt) { state.tt += dt; if (state.toast) { state.toast.t -= dt; if (state.toast.t <= 0) state.toast = null; } }
const scenes = {
  figures: { update(dt) { tickCommon(dt); }, draw() { drawFigures(); } },
  title: { update(dt) { tickCommon(dt); if (pressed('Enter') || pressed('Space')) scene = 'hub'; }, draw() { drawTitle(); } },
  hub: {
    update(dt) { tickCommon(dt); if (state.modal) { if (pressed('Escape')) state.modal = null; return; } hubKeys(); if (pressed('Escape')) scene = 'title'; },
    draw() {
      drawArena(ctx, state.tt); ctx.fillStyle = 'rgba(8,6,20,.72)'; ctx.fillRect(0, 0, W, H);
      topBar(); [tabLiga, tabLutadores, tabItens, tabLoja, tabHistoria][state.tab](); drawModal(); drawToast();
    },
  },
  prep: {
    update(dt) { tickCommon(dt); if (pressed('Escape')) scene = 'hub'; if (pressed('Enter') || pressed('Space')) iniciarLuta(); },
    draw() { scenePrep(); },
  },
  story: { update(dt) { tickCommon(dt); if (pressed('Enter') || pressed('Space')) state.storyAdv && state.storyAdv(); }, draw() { sceneStory(); } },
  results: { update(dt) { tickCommon(dt); if (pressed('Enter') || pressed('Space')) sairResultados(); }, draw() { sceneResults(); drawToast(); } },
  play: {
    update(dt) {
      if (!state.duel) startDuel(loadoutOf(S.ativo), gerarRival(0, S.temporada));
      if (pressed('KeyP') || pressed('Escape')) { scene = 'pause'; return; }
      state.t += dt; stepDuel(dt);
    },
    draw() { if (!state.duel) startDuel(loadoutOf(S.ativo), gerarRival(0, S.temporada)); drawDuel(); },
  },
  pause: {
    update() { if (pressed('KeyP') || pressed('Escape')) scene = 'play'; },
    draw() {
      drawDuel(); const c = ctx; c.fillStyle = 'rgba(8,6,20,.7)'; c.fillRect(0, 0, W, H);
      text('PAUSA', W / 2, 150, 64, '#ffcf4a');
      ['Andar: A/D ou setas', 'Golpe leve: J (rápido)  ·  Golpe pesado: K (lento, quebra guarda)', 'Guarda: segurar L ou S (no início do golpe inimigo = PARRY)', 'Esquiva: Espaço (invulnerável por um instante)', 'Habilidades: U, I, O (ou 1, 2, 3), gastam Foco'].forEach((s, i) => text(s, W / 2, 230 + i * 36, 22, '#fff'));
      btn(W / 2 - 330, 460, 300, 56, 'Continuar (P)', () => { scene = 'play'; }, { size: 24, gold: true });
      btn(W / 2 + 30, 460, 300, 56, 'Desistir da luta', () => { const D = state.duel; D.ended = true; D.winner = 1; D.how = 'DESISTÊNCIA'; finishDuel(); }, { size: 22 });
    },
  },
};
reset();
scene = params.get('scene') || 'title';
if (scene === 'play') startDuel(loadoutOf(S.ativo), gerarRival(Number(params.get('rival')) || 0, S.temporada));
last = clock.now();
if (params.get('manual') === '1') drawFrame();
else { requestAnimationFrame(frame); setInterval(timer, 50); }
