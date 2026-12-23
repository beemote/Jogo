# Ferrovento

RPG de mundo aberto visto de cima, feito em Godot 4.3. Toda a arte sai de scripts do Blender e todos os sons são gerados por programa.

## O que já existe (0.1, um jogador, sem internet)
- Cidade de Porto Ipê com 12 oficinas e serviços, e 4 regiões com 6 níveis de perigo
- Coleta, refino, criação, encantamento, mercado com preços que mudam, banco e contratos
- 9 linhas de armas, 3 tipos de armadura; a arma e a roupa definem as habilidades
- Talentos que sobem pelo uso, 17 missões, montarias, dia e noite e 4 chefes
- Controles de computador e de toque; 3 personagens salvos

## Abrir
Godot 4.3 → Importar → `project.godot`.

## Controles no computador
Mouse anda e ataca · Q W E R D F habilidades (segure para mirar) · 1 poção · 2 comida · Espaço ação · G montaria · H volta à cidade

## Pastas
- `scripts/` código (`dados.gd` tem os números do jogo, `jogo.gd` as regras)
- `arte/` geradores do Blender e dos sons → `modelos/`, `texturas/`, `icones/`, `hud/`, `sons/`, `dados/`
- `testes/logica.sh <saida> 1 2 3 4 5 6 7` confere as regras sem abrir janela; a parte 8 (toque) pede `EXTRA=--toque`
- `testes/roda.sh <saida> 1 2 ...` joga sozinho e tira fotos

## Exportar
Projeto → Exportar → Android ou Windows. O APK precisa ser sempre assinado com a mesma chave, que não fica no repositório.
