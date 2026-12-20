// PROTOTYPE - NOT FOR PRODUCTION
'use strict';
// ---- Progresso: salvar, itens, ranking, recompensas ---------------------------------------------
const SAVE_KEY = 'arena-ascensao-v1';
let S = null;
function novoSave() {
  S = { ouro: tune.startGold, lutadores: {}, itens: [], uid: 1, ativo: 'kael', vencidos: {}, temporada: 0, duelos: 0, vitorias: 0, derrotas: 0, loja: { n: -1, stock: [] }, capsVistos: {}, melhorSerie: 0, serie: 0 };
  S.lutadores.kael = { lvl: 1, star: 0, frag: 0, eq: {}, skills: LUT_BY.kael.skills.slice(0, 3) };
  const a = gerarItem('arma', 0), b = gerarItem('armadura', 0);
  S.itens.push(a, b); S.lutadores.kael.eq.arma = a.uid; S.lutadores.kael.eq.armadura = b.uid;
  for (const l of LUT) if (!S.lutadores[l.id]) S.lutadores[l.id] = null;
  salvar();
}
function salvar() { try { localStorage.setItem(SAVE_KEY, JSON.stringify(S)); } catch (e) { /* sem armazenamento: segue sem salvar */ } }
function carregar() {
  try { if (params.get('reset') !== '1') { const j = localStorage.getItem(SAVE_KEY); if (j) { S = JSON.parse(j); return true; } } } catch (e) { /* ignora */ }
  novoSave(); return false;
}
function gerarItem(slot, r) {
  return { uid: S.uid++, slot, r, nameIdx: Math.floor(rng() * 5), lvl: 0 };
}
function rolarRaridade(bonus) { // bonus 0..1 desloca para raridades altas
  const w = [60, 28, 9, 2.5, 0.5].map((x, i) => x * Math.pow(1 + bonus * 2.5, i));
  let r = rng() * w.reduce((a, b) => a + b, 0);
  for (let i = 0; i < 5; i++) { if ((r -= w[i]) < 0) return i; } return 0;
}
const dono = it => LUT.find(l => S.lutadores[l.id] && Object.values(S.lutadores[l.id].eq).includes(it.uid));
function lutadorStats(id) { const o = S.lutadores[id]; return statsOf(LUT_BY[id], o, S.itens); }
function loadoutOf(id) { const d = LUT_BY[id], o = S.lutadores[id], st = statsOf(d, o, S.itens); return { nome: d.nome, arch: d.arch, hue: d.hue, st, poder: poderDe(st), skills: o.skills, def: d }; }
function poderJogador() {
  let main = 0, rest = 0;
  for (const l of LUT) { const o = S.lutadores[l.id]; if (!o) continue; const p = poderDe(statsOf(l, o, S.itens)); if (l.id === S.ativo) main = p; else rest += p; }
  return Math.round(main + rest * 0.1);
}
function rivais() { return Array.from({ length: 30 }, (_, i) => gerarRival(i, S.temporada)); }
function ranking() { // lista ordenada por Poder (maior primeiro), com o jogador
  const L = rivais().map(r => ({ r, poder: r.poder })); L.push({ eu: true, poder: poderJogador() });
  L.sort((a, b) => b.poder - a.poder || (a.eu ? -1 : 1)); return L;
}
const meuRank = () => ranking().findIndex(x => x.eu) + 1;
const venceu = i => !!S.vencidos[S.temporada + ':' + i];

function custoNivel(own) { return Math.round(tune.levelCost * Math.pow(own.lvl, 1.4)); }
function custoEstrela(own) { return 3 * (own.star + 1); }
function evoluirLut(id) { const o = S.lutadores[id]; const c = custoNivel(o); if (o.lvl >= tune.levelCap || S.ouro < c) return false; S.ouro -= c; o.lvl++; salvar(); tone(660, 0.2, 'triangle', 0.3); return true; }
function estrelaLut(id) { const o = S.lutadores[id]; const c = custoEstrela(o); if (o.star >= 5 || o.frag < c) return false; o.frag -= c; o.star++; salvar(); tone(800, 0.25, 'triangle', 0.3); return true; }
function contratar(id) { const n = Object.values(S.lutadores).filter(Boolean).length, c = tune.hireCost * n; if (S.lutadores[id] || S.ouro < c) return false; S.ouro -= c; S.lutadores[id] = { lvl: 1, star: 0, frag: 0, eq: {}, skills: LUT_BY[id].skills.slice(0, 3) }; salvar(); tone(740, 0.3, 'triangle', 0.3); return true; }
const custoContratar = () => tune.hireCost * Object.values(S.lutadores).filter(Boolean).length;
function equipar(id, it) {
  for (const l of LUT) { const o = S.lutadores[l.id]; if (o && o.eq[it.slot] === it.uid) delete o.eq[it.slot]; }
  S.lutadores[id].eq[it.slot] = it.uid; salvar();
}
function desequipar(id, slot) { delete S.lutadores[id].eq[slot]; salvar(); }
function evoluirItem(it) { const c = itemUpCost(it); if (it.lvl >= ITEM_MAX || S.ouro < c) return false; S.ouro -= c; it.lvl++; salvar(); tone(700, 0.15, 'triangle', 0.25); return true; }
function venderItem(it) { if (dono(it)) return false; S.ouro += Math.round(itemPreco(it) * tune.sellRate); S.itens = S.itens.filter(i => i !== it); salvar(); tone(400, 0.1, 'square', 0.2); return true; }
function toggleSkill(id, sk) {
  const o = S.lutadores[id], i = o.skills.indexOf(sk);
  if (i >= 0) { if (o.skills.length > 1) o.skills.splice(i, 1); else return; } else { if (o.skills.length >= 3) o.skills.shift(); o.skills.push(sk); }
  salvar();
}
function lojaGerar(force) {
  if (!force && S.loja.n === S.duelos && S.loja.stock.length) return;
  S.loja.n = S.duelos; const bonus = Math.min(1, (S.vitorias / 40) + S.temporada * 0.2);
  S.loja.stock = Array.from({ length: 6 }, () => { const it = gerarItem(ARQ_SLOTS[Math.floor(rng() * 3)], rolarRaridade(bonus)); it.preco = Math.round(RAR[it.r].preco * 1.6); it.vendido = false; return it; });
  salvar();
}
function comprar(it) { if (it.vendido || S.ouro < it.preco) return false; S.ouro -= it.preco; it.vendido = true; const novo = { ...it }; delete novo.preco; delete novo.vendido; S.itens.push(novo); salvar(); tone(520, 0.12, 'square', 0.2); return true; }
function forjar(r) {
  const livres = S.itens.filter(i => i.r === r && !dono(i)); if (livres.length < 3 || r >= 4) return null;
  livres.sort((a, b) => a.lvl - b.lvl); for (let k = 0; k < 3; k++) S.itens = S.itens.filter(i => i !== livres[k]);
  const novo = gerarItem(ARQ_SLOTS[Math.floor(rng() * 3)], r + 1); S.itens.push(novo); salvar(); tone(900, 0.3, 'triangle', 0.3); return novo;
}

// ---- fim do duelo e recompensas ----------------------------------------------------------------------------
function finishDuel() {
  const D = state.duel, rv = D.rival, ganhou = D.winner === 0, key = S.temporada + ':' + rv.idx, primeira = ganhou && !S.vencidos[key];
  let ouro = Math.round((tune.goldBase + rv.poder * tune.goldPerPower) * (primeira ? 3 : 1)); if (!ganhou) ouro = Math.round(ouro * tune.lossGold);
  const R = { ganhou, ouro, itens: [], frag: null, novoLut: null, rankAntes: state.rankAntes, primeira, how: D.how, stats: D.stats, cap: null, temporada: false };
  S.ouro += ouro; S.duelos++;
  if (ganhou) {
    S.vitorias++; S.serie++; S.melhorSerie = Math.max(S.melhorSerie, S.serie); S.vencidos[key] = true;
    if (rng() < tune.dropChance || primeira) { const bonus = rv.idx / 29, r = Math.max(rolarRaridade(bonus), rv.guardiao && primeira ? 2 : 0); const it = gerarItem(ARQ_SLOTS[Math.floor(rng() * 3)], r); S.itens.push(it); R.itens.push(it); }
    if (rng() < tune.fragChance || rv.guardiao) {
      const id = rv.arch.id, n = rv.guardiao ? 2 : 1, own = S.lutadores[id]; R.frag = { id, n };
      if (own) own.frag += n; else { S.fragLoc = S.fragLoc || {}; S.fragLoc[id] = (S.fragLoc[id] || 0) + n; if (S.fragLoc[id] >= 3) { S.lutadores[id] = { lvl: 1, star: 0, frag: 0, eq: {}, skills: LUT_BY[id].skills.slice(0, 3) }; R.novoLut = id; delete S.fragLoc[id]; } }
    }
    if (rv.guardiao) S.capsVistos[rv.cap] = 2;
    if (rv.guardiao && primeira) { R.cap = rv.cap; if (rv.cap === 4) { R.temporada = true; } }
  } else S.serie = 0;
  R.rankDepois = meuRank(); R.poder = poderJogador();
  if (R.temporada) { /* a nova temporada começa quando o jogador sai dos resultados */ }
  salvar(); state.result = R; scene = 'results';
}
function avancarTemporada() { S.temporada++; salvar(); }
