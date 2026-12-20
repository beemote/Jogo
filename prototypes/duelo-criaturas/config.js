// PROTOTYPE - NOT FOR PRODUCTION
// Question: Um duelo em tempo real, andando e soltando golpes elementais com recarga contra um bot, é divertido de jogar?
// Date: 2026-12-20
// Todo valor de ajuste fica aqui (value, min, max, step); o jogo lê por tune.<nome>.
const V = (value, min, max, step) => ({ value, min, max, step });
window.CONFIG = {
  seed: 1,
  volume: V(0.5, 0, 1, 0.05),
  duelLevel: V(10, 1, 50, 1),              // nível das duas criaturas no duelo
  botLevelBonus: V(0, -5, 10, 1),          // nível extra do bot
  playerSpeed: V(1.15, 0.6, 2, 0.05),      // multiplicador de velocidade do jogador
  botReact: V(0.35, 0, 1.5, 0.05),         // atraso do bot para soltar golpes (s)
  // --- herói ---
  heroHpLvl: V(0.13, 0.02, 0.4, 0.01),     // crescimento de vida por nível
  heroAtkLvl: V(0.11, 0.02, 0.4, 0.01),    // crescimento de ataque por nível
  talentPtsBase: V(3, 0, 20, 1),            // pontos de talento no nível 1
  talentPtsLvl: V(1, 0, 5, 1),              // pontos por nível
  talentPtsStage: V(1, 0, 5, 1),            // pontos por fase concluída
  xpBase: V(60, 10, 400, 5),                // XP do nível 1 ao 2
  xpGrow: V(1.2, 1.05, 1.5, 0.01),          // razão de XP por nível
  respawnTime: V(3, 1, 10, 0.5),            // s para renascer
  // --- inimigos e fases ---
  stageHpGrow: V(1.2, 1.1, 1.8, 0.01),     // razão de vida por fase
  stageAtkGrow: V(1.12, 1.05, 1.6, 0.01),   // razão de ataque por fase
  monsterBaseHp: V(70, 20, 400, 5),
  monsterBaseAtk: V(9, 2, 60, 1),
  killsPerStage: V(14, 4, 60, 1),           // abates para concluir uma fase
  maxAlive: V(7, 2, 20, 1),                 // monstros vivos ao mesmo tempo
  spawnEvery: V(1.1, 0.3, 5, 0.1),          // s entre surgimentos
  bossHpMul: V(14, 3, 60, 1),
  bossAtkMul: V(2.2, 1, 6, 0.1),
  resistMul: V(0.55, 0.1, 1, 0.05),         // dano contra elemento resistido
  weakMul: V(1.5, 1, 3, 0.05),              // dano contra elemento fraco
  // --- combate ---
  defK: V(100, 20, 400, 10),                // dano x K/(K+def)
  burnTime: V(4, 1, 10, 0.5), chillTime: V(3, 1, 8, 0.5), freezeTime: V(1.6, 0.5, 5, 0.1), stunTime: V(0.8, 0.2, 3, 0.1),
  curseTime: V(5, 1, 12, 0.5), potionHeal: V(0.35, 0.1, 0.8, 0.05), potionCd: V(25, 5, 90, 1),
  ultChargeHit: V(1.2, 0.2, 5, 0.1), ultChargeTaken: V(0.8, 0, 5, 0.1),
  // --- loot ---
  dropItem: V(0.1, 0, 1, 0.01), dropItemBoss: V(1, 0, 1, 0.05), goldBase: V(6, 1, 100, 1), goldGrow: V(1.18, 1.05, 1.5, 0.01),
  matDrop: V(0.4, 0, 1, 0.05), upgradeCost: V(40, 5, 400, 5), craftGold: V(120, 10, 1000, 10),
  // --- PVP ---
  pvpWin: V(25, 5, 60, 1), pvpLose: V(15, 0, 60, 1), pvpTime: V(75, 20, 180, 5),
};
