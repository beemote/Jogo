# Cataclismo Arcano

Duelo PvP de magos em 3D, terceira pessoa, feito em **Godot 4.3**. Magias gigantescas e um
vilarejo em que **tudo** se destrói: casas, torres, árvores, objetos e o próprio chão.

## Como jogar
Abra a pasta `cataclismo/` no Godot 4.3 e aperte F5.

- **[1]** contra o computador · **[2]** duelo local em tela dividida (J2 no controle) · **[3]** treino sozinho (sem rival, sem dano, mana sem fim; R reconstrói o vilarejo)
- WASD andar · mouse mirar · clique lançar · 1 a 9 ou roda trocar magia · espaço pular (e nadar)
- Controle: analógicos · A pular · RT lançar · LB/RB trocar magia
- **Mira**: Q (ou botão direito, ou R3) trava no rival; o contorno no chão mostra a área atingida e fica vermelho quando vai acertar
- **Zoom**: + e − (ou Ctrl + roda, ou direcional do controle)
- **Celular (Android)**: alavanca à esquerda, arrastar à direita mira, dois dedos dão zoom, toque numa magia escolhe (de novo lança), botão grande lança; a mira já começa travada no rival
- Vence quem fizer 3 nocautes.

## As 9 magias
| Magia | O que faz com o mundo |
|---|---|
| 1 Bola de Fogo Colossal | fênix de fogo que explode, abre cratera e começa um incêndio que se espalha |
| 2 Inverno Eterno | cidade de cristais de gelo; congela blocos no ar, o chão, a água e o rival |
| 3 Sopro do Titã | lâminas de vento que arrastam tudo por quase 60 m |
| 4 Floresta Instantânea | árvores colossais e raízes espinhosas estouram o chão |
| 5 Meteoro | explosão de 24 m de raio, cratera funda e fogo |
| 6 Buraco Negro | suga casas, árvores e o chão, e depois explode |
| 7 Tornado | 50 m de altura, persegue o rival e leva o vilarejo embora |
| 8 Fúria do Céu | chuva de raios; incendeia madeira e dá choque em quem estiver na água |
| 9 Dilúvio | onda gigante e enchente de verdade |

## Mundo
- **Construções**: blocos de 1 m com apoio; o que perde a base desaba.
- **Fogo**: passa de peça em peça e pela grama; o que queima vira carvão e cai.
- **Água**: escorre para os lugares baixos, enche crateras, faz destroços boiarem, apaga fogo e seca.
- **Chão**: pode ser cavado, erguido, queimado e congelado; a grama acompanha.

## Arquivos
- `arte/` modelos feitos no **Blender** por script (`pip install bpy scikit-image pillow`, Python 3.11):
  `mago_blender.py` (os dois magos, esqueleto e animações) e `cenario_blender.py` (construção, natureza, objetos, magias)
- `modelos/` os `.glb` prontos · `shaders/` materiais e efeitos
- `scripts/`: `jogo` (partida e física), `construtor` (vilarejo), `terreno` (chão), `agua` (enchente),
  `feiticos` (magias e fogo), `mago`, `modelos`, `arte`, `hud`

## Celular
No Android o jogo liga sozinho os controles de toque (`scripts/toque.gd`) e os gráficos leves (`Arte.leve`):
física a 30 passos por segundo, no máximo 130 destroços soltos, menos grama, sombra curta, sem brilho e magos com menos triângulos (`LEVE=1 python arte/mago_blender.py jade modelos/mago_jade_leve.glb`).
Se passar 2,5 s abaixo de 40 FPS, `Jogo.nivel` baixa a imagem sozinho (até 3 vezes).
No computador, `TOQUE=1 LEVE=1` imita o celular. APK: `godot --headless --export-debug Android jogo.apk`.

## Testes
```
GODOT=/caminho/godot DEST=/tmp/fotos testes/fotos_rapidas.sh       # tira fotos (FOTOS=nome1,nome2 escolhe)
godot --headless --fixed-fps 60 --path . res://testes/estresse.tscn -- 1   # as 9 magias sem parar, mede o tempo por quadro
TOQUE=1 LEVE=1 DEST=/tmp/fotos godot --path . res://testes/toque.tscn   # joga só com toques
godot --path . res://testes/desenho.tscn   # conta o que a placa de vídeo desenha (LEVE=1 = celular)
godot --headless --fixed-fps 60 --path . res://testes/perfil.tscn   # custo da física e do código por magia
```
