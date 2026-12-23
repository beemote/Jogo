# Ferrovento

RPG de mundo aberto visto de cima, feito em Godot 4.3. Toda a arte sai de scripts do Blender e todos os sons são gerados por programa.

## O que já existe (1.0, um jogador, sem internet)
- Começo completo: acampamento do tropeiro, sem equipamento, com guia na tela até a cidade e a primeira montaria
- Cidade de Porto Ipê com 12 oficinas e serviços, e 4 regiões com 6 níveis de perigo
- Coleta, refino, criação, encantamento, mercado com preços que mudam, banco e contratos
- 9 linhas de armas, 3 tipos de armadura; a arma e a roupa definem as habilidades
- Tabuleiro de talentos que sobem pelo uso, 41 missões até o fim da história, montarias, dia e noite e 4 chefes
- 12 masmorras com salas sorteadas a cada visita, guardião e tesouro, e o Trono de Ferro no final
- Arena com 12 rivais, caçadores nas terras mortais, 9 armas de relíquia (terceira forma de cada linha)
- Sítio próprio com lavoura, animais e ajudantes (contam com o jogo fechado), pesca e 21 feitos
- Controles de computador e de toque; 3 personagens salvos

## Abrir
Godot 4.3 → Importar → `project.godot`.

## Controles no computador
Mouse anda e ataca · Q W E R D F habilidades (segure para mirar) · 1 poção · 2 comida · Espaço ação · G montaria · H volta à cidade

## Pastas
- `scripts/` código (`dados.gd` tem os números do jogo, `jogo.gd` as regras)
- `arte/` geradores do Blender e dos sons → `modelos/`, `texturas/`, `icones/`, `hud/`, `sons/`, `dados/`
- `arte/comeco.py` roda depois de `mundo.py` (acampamento, bichos iniciais, ruínas)
- `arte/completo.py <dados> <mundo.json> <bloqueio.png>` roda depois de `comeco.py` (sítio, arena, masmorras, pesca, caçadores) e lê a saída dele
- `arte/novidades.py` modela masmorra, sítio, pesca e trono
- `testes/logica.sh <saida> 1 2 3 4 5 6 7 9 10 11 12 13` confere as regras sem abrir janela (12 mede o equilíbrio: `EXTRA=--nv=5`; 9 joga a história: `EXTRA="--arma=arco --de=33 --ate=41"`); a parte 8 (toque) pede `EXTRA=--toque`
- `testes/roda.sh <saida> 1 2 ...` joga sozinho e tira fotos

## Exportar
Projeto → Exportar → Android ou Windows. O APK precisa ser sempre assinado com a mesma chave, que não fica no repositório.
