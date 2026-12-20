# Game Brief: Arena de Criaturas

## In your words
"vamos voltar a ideia si Pokémon mais asn usar as imagens do pokémon crie parecidas mais use as habilidades, status , os estilos que pegamos no Github , a arena que já fizemos"
"faça o mesmo que fez lá atrás o pokémon mais sem usar os pokemons crie os próprios"
"colocou personagem e monstros sem movimento , por isso queria usar o de pokémon porque todos tem movimento"

**Working title:** Arena de Criaturas

**Pitch:** Arena livre onde você monta um time de 3 criaturas originais, cada uma com tipo, atributos e 4 golpes com recarga, e as vê lutar sozinhas contra times rivais numa escada de 10 arenas, ganhando nível e destravando criaturas novas.

**Genre:** Batalha automática de times de criaturas *(inferred (strong))*

**Controls:** Mouse ou toque nos botões (Pausar, velocidade ×1 ×2 ×3, Time, Criaturas, Tipos) · Espaço ou P: pausar · 1 2 3: velocidade · Esc: fechar painel.

**Question:** Escolher o time certo contra a vantagem de tipos dos rivais, vendo todos os golpes animados, é divertido o bastante para subir as 10 arenas?

**Hooks:**
- Cada criatura tem um tipo (fogo, água, natureza, gelo, raio, trevas) e a tabela de vantagens decide o time ideal para cada rival.
- Todas as 12 criaturas são originais, animadas e têm 4 golpes com recarga e efeitos de status.
- Vencer destrava criaturas novas e dá nível; derrota recua uma arena, sem perder nada.

## Look and references
- Look: pixel art de fantasia numa arena em elipse de pedra; criaturas animadas de um pacote CC0 (Zuujis); ataque, dano e morte simulados em código; HUD com cartas do time, rivais com vantagem de tipo e barra de golpes.
- References: jogos de batalha de criaturas por tipo e jogos de times de monstros; só as mecânicas gerais, sem nomes, criaturas ou arte de nenhum deles.
- View: isometric · Camera: fixa, arena inteira na tela.

## First minute
Título → JOGAR. Um time de 3 criaturas já luta sozinho contra o primeiro time rival, aparecem avisos de SUPER EFETIVO, e a primeira arena acaba em cerca de 30 s, destravando uma criatura nova.

## Challenge
Cada arena traz um time rival mais forte, com 2 chefes (arenas 5 e 10). Montar o time com vantagem de tipo contra o rival e ter criaturas de nível alto vence; senão o jogo recua uma arena e dá experiência.

## Core loop
- O time luta sozinho: golpes com recarga, status (lentidão, fraqueza, veneno, queimadura) e ultimate.
- O jogador troca criaturas do time e escolhe a arena.
- Vencer dá experiência, sobe a escada e destrava criaturas.

## Goal & fail state
- Vencer as 10 arenas.
- Perder só recua uma arena e dá experiência.

## Features
- [x] Arena livre com combate automático em times 3 contra 3, com Pausar e velocidade ×1 ×2 ×3
- [x] 12 criaturas originais animadas, 6 tipos, 4 golpes cada com recarga e ultimate
- [x] Tabela de vantagem de tipos com aviso SUPER EFETIVO e pouco efetivo
- [x] Status de combate: lentidão, fraqueza, veneno, queimadura, escudo e cura
- [x] Escada de 10 arenas com times rivais e chefes, experiência, níveis até 50 e criaturas destravadas
- [x] Painéis Time, Criaturas e Tipos

## Out of scope
- Quadros próprios de ataque, dano e morte nos sprites → simulados em código
- PVP real e troca de criaturas entre jogadores → precisa de servidor: não feito
