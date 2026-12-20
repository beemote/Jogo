// PROTOTYPE - NOT FOR PRODUCTION
// Question: Uma luta curta de leitura (leve > pesado > guarda) somada à evolução dá vontade de "só mais uma luta"?
// Date: 2026-12-20
// Todo valor de ajuste fica aqui (value, min, max, step); o jogo lê por tune.<nome>.
const V = (value, min, max, step) => ({ value, min, max, step });
window.CONFIG = {
  seed: 1,
  volume: V(0.5, 0, 1, 0.05),
  // --- duelo ---
  matchTime: V(75, 30, 150, 5),          // s: duração da luta
  dmgScale: V(0.65, 0.2, 3, 0.05),        // multiplicador global de dano
  defK: V(1.0, 0.3, 3, 0.05),            // peso da defesa na fórmula atk*atk/(atk+def*K)
  lightSu: V(0.11, 0.05, 0.3, 0.01),     // s: início do golpe leve
  lightRc: V(0.22, 0.1, 0.5, 0.01),      // s: recuperação do leve
  lightM: V(1.0, 0.4, 2, 0.05),          // x dano
  heavySu: V(0.40, 0.2, 0.8, 0.01),      // s: início do pesado
  heavyRc: V(0.42, 0.2, 0.8, 0.01),      // s: recuperação do pesado
  heavyM: V(2.4, 1, 4, 0.1),             // x dano
  heavyReach: V(1.15, 1, 1.6, 0.05),     // x alcance do leve
  hitStun: V(0.24, 0.1, 0.6, 0.01),      // s: atordoamento do leve
  heavyStun: V(0.55, 0.2, 1, 0.01),      // s: atordoamento do pesado
  parryWindow: V(0.2, 0.05, 0.5, 0.01),  // s: janela do parry desde que começou a guardar
  parryStun: V(0.75, 0.2, 1.5, 0.05),    // s: atacante atordoado após parry
  blockChip: V(0.12, 0, 0.5, 0.01),      // fração do dano que passa na guarda
  guardBreakStun: V(0.85, 0.3, 1.5, 0.05),
  dashDist: V(190, 80, 400, 10),         // px
  dashTime: V(0.18, 0.1, 0.4, 0.01),     // s (também a invulnerabilidade)
  dashCd: V(1.1, 0.3, 3, 0.05),
  moveMul: V(1, 0.5, 2, 0.05),           // x velocidade de andar
  focoPassive: V(5, 0, 20, 0.5),         // foco por s
  focoHit: V(6, 0, 30, 1),               // foco por golpe acertado
  focoHurt: V(8, 0, 30, 1),              // foco por dano sofrido
  comboDecay: V(0.08, 0, 0.3, 0.01),     // perda de dano por golpe do combo
  inputBuffer: V(0.14, 0, 0.4, 0.01),
  // --- IA do rival ---
  botReact: V(0.26, 0.05, 0.8, 0.01),    // s: atraso de reação no início (cai com o ranking)
  botReactMin: V(0.1, 0.03, 0.5, 0.01),
  botRead: V(0.35, 0, 1, 0.05),          // chance base de reagir ao golpe visto
  botReadMax: V(0.85, 0.3, 1, 0.05),
  // --- progressão ---
  levelCap: V(30, 5, 60, 1),
  lvlGrow: V(0.09, 0.02, 0.3, 0.01),     // ganho de atributos por nível
  starGrow: V(0.15, 0.05, 0.5, 0.01),    // ganho por estrela
  itemGrow: V(0.12, 0.03, 0.4, 0.01),    // ganho por nível de item
  levelCost: V(50, 10, 400, 5),          // ouro base de evolução
  rivalBase: V(250, 100, 800, 10),       // Poder do rival mais fraco
  rivalGrow: V(1.085, 1.02, 1.2, 0.005), // razão de Poder entre posições
  seasonMul: V(1.5, 1.1, 3, 0.05),       // x Poder dos rivais por temporada
  goldBase: V(40, 0, 300, 5),
  goldPerPower: V(0.3, 0.05, 1, 0.01),
  lossGold: V(0.35, 0, 1, 0.05),         // fração do ouro dada na derrota
  dropChance: V(0.55, 0, 1, 0.05),
  fragChance: V(0.6, 0, 1, 0.05),
  startGold: V(150, 0, 2000, 10),
  hireCost: V(500, 100, 3000, 50),
  shopRefresh: V(80, 0, 500, 10),
  sellRate: V(0.4, 0.1, 1, 0.05),
};
