# Game Brief: Arena Elementais

## In your words
"Agora deixa o jogo numa tela maior no navegador na horizontal."
"Coloco o cooldown nas skills. Coloco o ícone das skills de cada skill. E coloco uma arena maior."
"onde eu posso escolher um dos 5 pokémons, ele já vai ter as habilidades, os status, tudo. Eu vou poder batalhar com um outro pokémon que é boot"
"faça o mesmo que fez lá atrás o pokémon mais sem usar os pokemons crie os próprios"
"era o arena elementais"

**Working title:** Arena Elementais

**Pitch:** Duelo em tempo real numa arena grande na horizontal: você escolhe uma criatura elemental original, anda pela arena e solta 4 golpes com recarga e ícone contra um bot, com vantagem e fraqueza de tipos.

**Genre:** Duelo de criaturas em tempo real *(inferred (strong))*

**Controls:** WASD ou setas: mover · 1 a 4 ou botões dos golpes: golpes (Espaço/J: golpe básico) · R: revanche · P: pausar · M: silenciar · Esc: fechar painel · no celular, direcional na tela e toque nos golpes.

**Question:** Andar e soltar golpes elementais com recarga contra um bot, escolhendo a criatura certa para o tipo do rival, é divertido por si só?

**Hooks:**
- 12 criaturas originais de 6 tipos, cada uma com 4 golpes próprios, recarga e ícone.
- A tabela de tipos dá vantagem 2x ou desvantagem 0,5x e mostra SUPER EFETIVO na hora.
- O golpe final carrega com os golpes dados e recebidos.

## Look and references
- Look: pixel art numa arena grande de pedra com tochas e partículas; criaturas animadas de pacote CC0; HUD com vida, energia, ícones de golpes com recarga e adversário.
- References: jogos de duelo de criaturas por tipo; só mecânicas gerais, nomes, criaturas e arte são originais ou CC0.
- View: isometric · Camera: fixa, arena inteira na tela.

## First minute
Título → ESCOLHER CRIATURA → clica numa das 12 → o duelo começa já; em cerca de 30 s alguém vence, e R inicia a revanche.

## Challenge
O bot usa todos os golpes na hora certa e a criatura dele é sorteada. Vence quem usa melhor a distância, a recarga e o tipo.

## Core loop
- Andar para manter distância ou encostar, conforme a criatura.
- Soltar golpes com recarga e carregar o golpe final.
- Vencer sobe a sequência; derrota ou vitória leva à revanche ou a outra criatura.

## Goal & fail state
- Zerar a vida do bot.
- Cair a zero de vida é derrota; revanche na hora, sem perder nada.

## Features
- [x] Duelo em tempo real, movimento livre pela arena e golpes nas teclas 1 a 4
- [x] 12 criaturas originais animadas, 6 tipos, 4 golpes cada com ícone e recarga na barra
- [x] Tabela de vantagens de tipos com aviso SUPER EFETIVO
- [x] Bot que usa todos os golpes
- [x] Escolha de criatura e painel de tipos
- [x] Controle por toque com direcional na tela

## Out of scope
- Quadros próprios de ataque, dano e morte nos sprites → simulados em código
- Duelo online contra outra pessoa → precisa de servidor: não feito
