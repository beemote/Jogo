# Game Brief: Arena Ascensão

## In your words
"Eu queria pensar numa classificação nova, num jogo diferente que ainda não existe, competitivo e divertido. Só que eu não tenho uma ideia para isso, porque MMORPG hoje está muito estagnado, muitas pessoas estão fazendo. Então eu pensei em algo com partidas rápidas, mais competitivo, ao mesmo tempo que a pessoa tem que ter a habilidade, estratégia, só que diferente do que temos hoje."
Resposta ao pedido de conceito: "uma arena que precisa combater um contra um e você precisa conquistar combatentes e eu preciso de um jogo que não seja demorado cada partida seja rápido estilo luta que tenha estratégia e habilidades igual um RPG que tenha itens para que fique mais forte poder lutar que tem uma história que tenha competitividade ter ranking de poder do mais forte que tu ganha mais etc tem a troca para comprar mas ao mesmo tempo que tem uma evolução evoluir é sempre evoluindo mais forte"

**Working title:** Arena Ascensão

**Pitch:** Duelo-RPG: lutas 1v1 de ~75 segundos lidas por postura (golpe leve, pesado, guarda), em que cada vitória rende ouro, itens e novos combatentes para subir no ranking de Poder até o Vértice.

**Genre:** duelo-RPG de arena (luta 2D lateral + coleção de lutadores + itens + ranking de Poder) *(inferred (strong))*

**Controls:** A/D ou setas andam · J golpe leve · K golpe pesado · L guarda (segurar) · Espaço esquiva · U/I/O (ou 1/2/3) habilidades · mouse/toque nos menus e botões na tela.

**Question:** Uma luta curta de leitura (leve vence pesado, pesado quebra guarda, guarda defende leve) somada à evolução do lutador dá vontade de "só mais uma luta"?

**Hooks:**
- O triângulo leve › pesado › guarda, com defesa perfeita (parry) que pune.
- Montar o lutador antes da luta: 3 de 4 habilidades + 3 itens, e o rival avisa o estilo dele.
- Ranking pelo Poder: tudo que você evolui (nível, estrelas, itens) sobe o número, e a Liga mostra quem você ultrapassou.

## Look and references
- Look: 2D lateral, arena de coliseu à noite (índigo e pedra) com tochas laranja e plateia em silhueta; lutadores desenhados em código, cada um com silhueta própria (espada, lança longa, punhos, arco, cajado de mago, martelo gigante); ouro como cor de destaque do Poder; sinal marcante: runa dourada no chão da arena.
- References: jogos de luta 2D (a leitura de golpe leve/pesado/guarda), RPGs de coleção (lutadores, estrelas, itens por raridade).
- View: 2D · Camera: fixa, arena inteira na tela.

## First minute
Título → Liga. Você já tem o Kael. Enter lança o primeiro duelo: um rival fraco ensina na prática (ele ataca leve, você guarda; ele faz golpe pesado, você contra-ataca com leve). Em ~60 s a luta acaba, você recebe ouro e um item e vê o Poder subir no ranking.

## Challenge
O primeiro rival é fácil; do 3º rival em diante o bot lê seu estilo (se você só guarda, ele usa golpe pesado). Guardiões a cada 6 posições têm estilo próprio. Derrota não tira nada: dá ouro menor. Mais tarde: temporadas com rivais 1,5x mais fortes.

## Core loop
- Escolher rival na Liga e montar o lutador (habilidades, itens) → lutar ~75 s.
- Ganhar ouro, itens e fragmentos de lutadores → evoluir nível, estrelas, itens; comprar/forjar na loja.
- Poder sobe, ranking sobe, desbloqueia o próximo capítulo da história e o próximo Guardião.

## Goal & fail state
- Chegar ao 1º lugar do ranking de Poder vencendo o Vértice; depois a próxima temporada recomeça mais difícil.
- Perder uma luta (vida zero ou menos vida no tempo) só rende menos ouro e nenhuma perda de progresso.

## Features
- [x] Duelo 1v1 em tempo real: leve, pesado, guarda/parry, esquiva, 3 habilidades com Foco e recarga
- [x] 6 lutadores colecionáveis, cada um com silhueta e 4 habilidades
- [x] Rivais com IA que lê o jogador, 30 posições na Liga com Guardiões
- [x] Itens (arma, armadura, amuleto) por raridade, evolução, venda
- [x] Loja rotativa e forja (3 itens iguais → 1 melhor)
- [x] Ranking de Poder, nível e estrelas dos lutadores
- [x] História em 5 capítulos ligada aos Guardiões

## Out of scope
- Multiplayer online e ranking real entre jogadores → precisa de servidor: não feito
- Mais de 6 lutadores → grow it
- Servidor e contas, troca de itens entre jogadores → precisa de servidor: não feito

## Build order
1. Duelo + bot (o coração: é divertido lutar?).
2. Lutadores, itens, evolução e Poder.
3. Liga, loja, forja, história.

---
**Kill condition:** se o duelo não for divertido por 10 minutos depois de duas rodadas de ajuste.

**Who it's for / what they feel:** quem gosta de lutar rápido e de ver o personagem ficar mais forte; sensação de domínio.

**Games you love / don't:** nenhum nomeado.
