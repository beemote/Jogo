# Elyndra 3D: onde estamos

## Pronto
| Parte | Quanto |
|---|---|
| Personagens, NPCs, monstros, bichos, chefes, veículos e barcos | 380 modelos com animação |
| Peças do mapa (casas, árvores, pedras, cercas, pontes…) | as 1.263 usadas no mundo |
| Prédios por dentro | todas as salas, 447 móveis |
| Masmorras | 5 (Lúcida, Céu, Pedra, Infernal, Oceano), 108 peças |
| Efeitos das habilidades | 376, cada um com receita 3D |
| Fazenda | 51 plantas com crescimento, cercas, espantalho, moinho, poço |
| Barcos, pesca, itens no chão, canhão | em 3D |
| Montarias novas | 10 (8 voadoras), à venda no Mestre do Estábulo |
| Painel | rosto do herói, minimapa, mapa do mundo e bestiário com os modelos 3D |

Os números saem de `testes/tudo3d.gd`. 72 peças não têm forma própria de propósito (espuma, chão ou parte de um modelo maior).

### Montarias novas
Javali, Leão, Vassoura, Nuvem, Pégaso, Lobo Alado, Grifo, Fênix, Dragão de Gelo e Dragão de Fogo. Dados em `dados/game.json` → `vehicles`
(`voa` = altura em metros). As voadoras passam por cima de tudo; o servidor só deixa descer em terra firme.

## Falta
- Testar em celular de verdade (aqui só há placa de vídeo simulada; a velocidade real não foi medida).
- Gerar APK e EXE: faltam os modelos de exportação do Godot nesta máquina.
- Os ícones de itens e habilidades nas janelas continuam os desenhos 2D do jogo original.
- Montar os pedaços do mapa fora do fio principal (hoje de 12 a 34 ms cada, com picos de até 140 ms na primeira vez).
