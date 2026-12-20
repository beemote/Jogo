# Game Brief: Crônicas da Arena

## In your words
"O que me empolga, eu gosto muito de PVP. Muito de PVP. PVP estilo MMORPG. Entendeu? Onde você pega itens, crafta itens, farma itens, vai pro PVP, mata monstro, sobe de nível, vai pro PVP contra jogadores, sem toda aquela chatice ficar fazendo fazenda, pesca, profissão, isso, aquilo. O negócio é criar um personagem onde você já pode matar os primeiros monstros, vai subindo. Você tem que ter estratégia."
"Summoner Wars [...] tem uns mapas, você tem que ter estratégia para passar cada mapa, tem cada habilidade para você poder passar o mapa [...] mas no estilo livre, como se fosse uma sala de boss, onde você tem que passar por monstros ou onda de monstros. E aí você tira PVP com outros jogadores, pegar itens."
"Estilo idle. Você pode dar o play ali, o personagem solta as habilidades do jogo sozinho, ataca os monstros sozinho, mais livre [...] como se fosse uma arena mesmo, com vários biomas, vários tipos de mapas [...] vários personagens com itens, com craft, com tudo."
"Não precisa ter uma variedade muito grande de habilidades, mas uma variedade muito grande de talentos para build. [...] mago elétrico, gelo, fogo, escuridão, água [...] híbrido, tanque, ataque, defesa, debuffs [...] árvore gigantesca de talentos [...] para todas as classes [...] pode mudar a build dependendo do mapa, boss, PVP."
"No PVP a build é travada antes de ir pro PVP."
"Mas tem que ser num gráfico bom. [...] Eu quero um gráfico profissional." (referência: captura de ARPG sombrio em pixel art isométrico, com retrato com vida/mana/exp, minimapa, missões, barra de habilidades 1 a 6, botões BOSS e PVP, chat Geral/Grupo/Guilda e coluna de ícones à esquerda)
"Não adianta só os personagens ilustrados, tem que ter os assets de movimentação, né? E tem que ser todos no mesmo gráfico."

**Working title:** Crônicas da Arena

**Pitch:** RPG idle de arena livre: o herói luta sozinho contra ondas de monstros e chefes em 5 biomas, e o jogador ganha poder montando, a cada mapa, chefe e PVP, uma build numa árvore de talentos gigante.

**Genre:** ARPG idle de arena com árvore de talentos e PVP *(inferred (strong))*

**Controls:** Mouse ou toque nos botões (JOGAR/PAUSAR, velocidade ×1 ×2 ×3, CHEFE, PVP, painéis) · Espaço ou P: jogar/pausar · B: chefe · 1 2 3: velocidade · M: silenciar · Esc: fechar painel.

**Question:** Um RPG idle de arena livre, com árvore de talentos gigante, fica divertido ao trocar a build para cada mapa, boss e PVP?

**Hooks:**
- Cada bioma resiste a um elemento e é fraco a outro: o mesmo herói vira mago de fogo, gelo, raio, trevas ou água (ou tanque) só trocando talentos.
- A árvore é uma teia única de 160+ nós com pedras-chave que convertem todas as habilidades de elemento, e 3 slots de build por classe.
- No PVP a build é travada ao entrar: a decisão acontece antes da luta.

## Look and references
- Look: 2D pixel art isométrico de fantasia sombria; arena em elipse de pedra com tochas, partículas e neblina por bioma; HUD dourado com retrato, minimapa, missões, barra de habilidades, chat e coluna de ícones, como a imagem de referência do usuário. Heróis, monstros e chefes são sprites pixel art animados de um único pacote CC0 (Zuujis), no mesmo estilo; ataque, dano e morte são simulados em código.
- References: Summoner Wars (estratégia de mapa e chefe), jogos idle de fases, ARPGs sombrios de pixel art isométrico.
- View: isometric · Camera: fixa, arena inteira na tela.

## First minute
Título → JOGAR. O herói (Vera) já mata os primeiros monstros sozinho, sobe de nível, ganha ponto de talento e primeiro item, e a fase 1 acaba em cerca de 20 s, passando sozinha para a 2.

## Challenge
Cada bioma tem um elemento fraco e um resistente, e o chefe de cada mapa tem um golpe próprio (invocação, gelo, pancada, maldição, investida). Se o herói cair para o chefe, o jogo recua uma fase e pede para trocar a build. O PVP traz adversários com builds de outros arquétipos e itens do mesmo nível.

## Core loop
- O herói luta sozinho: abates dão XP, ouro, materiais e itens.
- O jogador ajusta a build (3 slots), itens e forja; escolhe fase, chefe ou PVP.
- Concluir fases dá pontos de talento e destrava biomas; o PVP muda o rating.

## Goal & fail state
- Concluir as 25 fases (5 chefes) e subir o rating no PVP.
- Cair para um chefe só recua uma fase e desliga o avanço automático de chefe; nada é perdido.

## Features
- [x] Arena livre com combate automático e habilidades automáticas (idle), com Jogar/Pausar e velocidade ×1 ×2 ×3
- [x] 6 classes com 4 habilidades cada e ultimate carregada por energia
- [x] Árvore de talentos gigante: 9 ramos (5 elementos, ataque, debuff, defesa, tanque), híbridos, nós de classe e pedras-chave que convertem o elemento
- [x] 3 slots de build por classe, sugestão automática de build e build ideal para o mapa
- [x] 5 biomas, 25 fases e 5 chefes com golpes próprios; fraqueza e resistência por bioma
- [x] Itens em 6 espaços e 5 raridades com afixos, equipar automático, forja, melhoria e venda
- [x] PVP contra jogadores simulados com a build travada antes da luta e rating
- [x] HUD completo: retrato, vida, energia, exp, minimapa, missões, barra de habilidades, chat, botões CHEFE e PVP

## Out of scope
- Quadros próprios de ataque, dano e morte nos sprites → o pacote só traz parado e andando; o resto é simulado
- PVP com jogadores de verdade, guilda e chat real → precisa de servidor: não feito
- Troca e mercado entre jogadores → precisa de servidor: não feito

## Build order
1. Combate idle e fases com chefes.
2. Itens, forja e talentos.
3. PVP, HUD e polimento visual.

---
**Kill condition:** se trocar a build por mapa não mudar o jeito de lutar depois de duas rodadas de ajuste.

**Who it's for / what they feel:** quem gosta de PVP estilo MMORPG sem a parte de fazenda e profissão e quer sentir o herói ficando forte por escolhas de build.

**Games you love / don't:** Summoner Wars.
