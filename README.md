# Nossa skill: criar personagens, monstros e mapas

Tudo o que dá ao Ferrovento o visual sombrio e realista: metal gravado, malha, couro, carne, osso e ruína, esculpidos por programa, com corpo de verdade e movimento capturado de gente de verdade.

![Ruína](exemplos/ruina.jpg)
![Mata](exemplos/mata.jpg)
![Herói](exemplos/heroi.jpg)
![Carrasco](exemplos/carrasco.jpg)
![Ossudo, carniceiro e vidente](exemplos/moldes.jpg)

## Como pedir
1. Abra o Claude no repositório **Jogo**, branch **ferrovento** (a skill já está instalada lá).
2. Mande uma imagem, um vídeo **ou** uma frase:
   - `/novo-personagem uma arqueira de couro com capuz`
   - `/novo-personagem um chefe aranha de ferro velho`
   - `/novo-personagem um mapa de praia com navio naufragado`

A ficha completa está em [COMO_PEDIR.md](.claude/skills/novo-personagem/COMO_PEDIR.md) e o estudo do estilo em [ESTUDO.md](.claude/skills/novo-personagem/ESTUDO.md).

## O que tem aqui
- `.claude/skills/novo-personagem/`: o passo a passo que o Claude segue
- `motor/arte/escultor/`: o escultor, o corpo (`corpo.py`), o movimento (`captura.py`), os cinco moldes (`monstros.py`), o cenário e os chãos
- **Estilo atual, talhado (4.3):** `faceta.py` (base), `talhe.py` (gente e roupas), `armas_talhadas.py`, `bichos_talhados.py`, `criaturas.py`, `obra_talhada.py` (casas, árvores, masmorra) e `chao_talhado.py`; fotos em `exemplos/talhado_*.jpg`
- Versão do jogo (4.0): gente e armaduras (`pessoa.py`, `passos.py`), armas (`armas.py`), criaturas (`feras.py`, `fauna.py`, `fauna2.py`) e cidade, mata, ruína e masmorra (`obra.py`, `folhagem.py`)
- `motor/shaders/` e `motor/testes/`: materiais do Godot, vitrine, folha de quadros, desfile e arena para fotografar e filmar

Os modelos prontos não ficam guardados: os programas refazem tudo. Todos os desenhos são nossos; a referência serviu só para aprender o estilo.

## Bases gratuitas
`bash motor/arte/escultor/baixa_base.sh <pasta>` baixa as duas; nenhuma fica guardada aqui.
- **Corpo:** [MakeHuman](https://github.com/makehumancommunity/makehuman), recursos em CC0.
- **Movimento:** CMU Graphics Lab Motion Capture Database, [mocap.cs.cmu.edu](http://mocap.cs.cmu.edu), uso livre, também comercial. O crédito é pedido por eles e deve aparecer nos créditos do jogo.
