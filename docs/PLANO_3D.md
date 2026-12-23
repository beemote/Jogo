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

## Estilo visual (alvo atual)
3D pintado à mão, câmera inclinada, sol baixo e quente, sombra azulada. Só o estilo serve de referência: nenhum modelo, textura ou marca de outro jogo.
- Chão: `blender/pintar_chao.py` (lajes, relva e terra traço a traço) e `blender/pintado.py` → `assets/pintado/`. Praça das vilas e beiradas: `cliente/mundo3d/terreno.gd`.
- Peças: cada face escolhe uma pincelada (`MAT` em `blender/malha.py`), quina chanfrada clara; os `.glb` não trazem normais, a luz é por face em `modelo.gdshader`.
- Pessoas: `blender/real.py` e `gente_real.py`. Corpo e roupa de base: dados CC0 do MakeHuman e do ara3d-data. Fotos de base das pinturas: Poly Haven (CC0).
- Armaduras: `blender/armadura.py` (chapa com friso, ombreira, saiote, tabardo, murça, saia, capa, pele), `forja.py` (elmos e armas) e `conjuntos.py` (quem veste o quê: receita de cada herói; guarda, skin e povo saem das cores da ficha).
- Movimento das pessoas: `blender/movimento.py` passa movimentos gravados (Quaternius, Universal Animation Library 1 e 2, CC0) para o nosso esqueleto; `golpes.py` lista os golpes. No jogo, `cliente/mundo3d/corpo_vivo.gd` mistura andar/trotar/correr pela velocidade real, bate andando, inclina nas curvas e balança capa e panos. Números e o movimento de cada habilidade: `dados/mundo3d.json` → `movimento`.
- Bichos, monstros, montarias e chefes: receitas em `blender/bichos.py`, `monstro.py` (duas pernas) e `asas.py`; `escultura.py` funde a carne numa forma só, veste mantas e correias, põe pelo, escamas e luz pintada. Material `cliente/real/bicho.gdshader`. Só alguns: `bash blender/gerar_chars.sh '<regex>'`. Foto com criaturas (e cavaleiro): `BICHOS=` em `testes/vista_foto.gd`.
- Não rodar `gerar.sh` enquanto os personagens são gerados: ele apaga `blender/indice_partes`.

### Como é pintado
- Texturas de peças: `blender/pintar_peca.py`; chão: `pintar_chao.py`; folhas prontas em `assets/pintado`.
- Salas e masmorras: `cliente/mundo3d/piso.gdshader`; a luz de tochas e cristais vai pintada no chão (`focos` em `mundo3d.json` → `masm`), sem pesar no celular.
- Efeitos: `efeito.gdshader` (peças) e `brilho.gdshader` (luz pintada).
- Painel e janelas: molduras de `blender/pintar_ui.py` (`assets/ui/v4`), cores e formas em `cliente/ui/tema.gd`; ícones por `pintar_icones.py`; livro por `pintar_livro.py`.
- Mapa-múndi: `blender/pintar_mapa.py`. Arte de abertura: `blender/pintar_abertura.py`.

## Falta
- Testar em celular de verdade (aqui só há placa de vídeo simulada; a velocidade real não foi medida).
- Gerar APK e EXE.
- Montar os pedaços do mapa fora do fio principal (hoje de 12 a 34 ms cada, com picos de até 140 ms na primeira vez).
