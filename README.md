# Ferrovento

RPG de mundo aberto visto de cima, feito em Godot 4.3. Toda a arte sai de scripts do Blender e todos os sons são gerados por programa.

## Ataque no toque, grama e copas (4.4)
- Golpe básico: um toque, um golpe (`_bate` em `scripts/jogador.gd`), com o tempo da arma entre um e outro (perto de 1 s). Tocar antes da hora guarda um golpe só. Vale com o direcional puxado. Ninguém ataca nem revida sozinho. O botão mostra o relógio.
- Capim: cada touceira tomba em volta do próprio pé (`rastro` em `shaders/folha.gdshader`), sem esticar. Em MultiMesh o pé de cada planta vai em INSTANCE_CUSTOM (`_pe_de` em `scripts/mundo.gd`): MODEL_MATRIX ali é a do bloco inteiro.
- Copa que cobre o herói some inteira (`shaders/copa.gdshaderinc`). Árvores com tronco alto e copa em cima.
- Provas: parte 29 de `testes/logica.sh` e foto 47.

## Estilo talhado (4.3)
Tudo que aparece no mundo (gente, roupas, armas, criaturas, montarias, casas, árvores, pedras e chão) usa o mesmo desenho: facetas grandes de quina viva, como madeira entalhada, poucas cores chapadas e debruns grossos. Sem ruído, sem fibra e sem espinho por enfeite: cada criatura nasce de um objeto ou de uma ideia (escorpião-guindaste, vespa-lamparina, tatu-caldeira).
- `arte/escultor/faceta.py`: a base (tinta por faceta, membro, casco, placa com debrum, argola, pano). Todas as outras ferramentas saem dela.
- Gente e roupas: `talhe.py` + `talhe_pecas.py`. Armas: `armas_talhadas.py`. Bichos e montarias: `bichos_talhados.py` + `bichos_corpos.py`. Criaturas de fenda: `criaturas.py`.
- Cenário: `obra_talhada.py` (usa as plantas de `obra.py`, pedra por pedra e telha por telha). Chão: `chao_talhado.py`.
- Uso: `python arte/escultor/obra_talhada.py . casa_a,poco` e depois `python3 testes/prepara_tex.py; bash testes/importa.sh`.
- Conferir uma peça: `testes/provador.sh saida.png "x.casa_a:::::30;lobo:::andar:.3:50" col=2`. Ícones: `testes/icones.gd`.

## Personagens, monstros e troca de equipamento (4.2)
- Mãos: os dedos fecham para a palma (`corpo.py` para a geração se fecharem para as costas da mão). `python3 testes/anatomia.py` confere punho, cotovelo, joelho e pegada em todos os movimentos.
- Roupas, armaduras, rosto e cabelo: `trajes.py` (peças) em cima de `alfaiate.py` (costura, debrum, sombra). Uso: `python arte/escultor/trajes.py . todos|peito_placa,cabeca_pano_b`.
- Monstros, bichos e montarias: `bestiario.py` (`python arte/escultor/bestiario.py . todos|lobo,golem`). Anatomia e movimentos continuam em `fauna.py`/`fauna2.py`; pelo em mechas, pedra lapidada e peças próprias ficam no bestiário.
- Mochila mostra o personagem vestido (`scripts/boneco.gd`). Ícones de arma e roupa saem dos modelos: `testes/icones.gd`.
- Nível alto acende o metal na cor do nível (`poder` em `shaders/vivo.gdshader`).
- Prova da troca: foto 45. Depois de gerar peças: `python3 testes/prepara_tex.py; bash testes/importa.sh`.

## Coleta, movimento e cenário (4.1)
- O botão de ação pega sempre o que está mais perto (`perto_de_mim` em `scripts/principal.gd`); só quem está atacando passa na frente.
- Um gesto e uma ferramenta por ofício: minerar, cortar, ceifar, esfolar e pescar (`lida` em `arte/escultor/passos.py`, tabela `OFICIO` em `scripts/jogador.gd`).
- Recursos encantados (+1 a +4) rendem essência; o sorteio muda a cada hora. Foco: 1000 por dia, economiza material nas oficinas. Temporada: pontos e 12 prêmios por mês, em Missões.
- Ajuste automático do gráfico (`ritmo` em `scripts/principal.gd`): se o jogo engasgar, alivia em até 4 degraus. Opções > Ajuste automático.
- Chão: `python arte/escultor/chaos.py <pasta> <nomes> 1024` e depois `chaos.py pacote <pasta> texturas`. Árvores: `frondosa` em `obra.py`; folhas: `folhagem.py texturas/folhas.png`. Piso de masmorra: `shaders/laje.gdshader`.
- Provas: partes 23 (coleta), 24 (foco, temporada, encantados), 25 (tempo de cada quadro) e 26 (ajuste automático) de `testes/logica.sh`; fotos 42 e 43.

## Personagens, criaturas e mapas (4.0)
Tudo que aparece na tela foi refeito com o "escultor": formas matemáticas viram malha leve, e o detalhe fino vai para a textura.

- `arte/escultor/motor.py` esculpe, recorta e pinta. `pessoa.py` (gente, roupas, rosto), `armas.py`, `feras.py` + `fauna.py` + `fauna2.py` (criaturas e montarias), `passos.py` (movimentos), `obra.py` (construções, árvores, minérios, masmorra), `chaos.py` (chão), `folhagem.py`.
- Refazer uma peça: `python arte/escultor/obra.py . poco` e depois `python3 testes/prepara_tex.py && bash testes/importa.sh`. A base de corpo e movimento vem de `arte/escultor/baixa_base.sh`.
- `shaders/vivo.gdshader` (gente e bichos), `esculpido.gdshader` (cenário e armas), `folha.gdshader`, `chao.gdshader`.
- Conferir sem abrir o jogo: `testes/provador.sh`. Fotos por bioma: `testes/biomas.sh <saida> zona:bicho,bicho:arma:roupa`.
- `testes/assento.py` mede a altura da sela de cada montaria.
- Corpo: MakeHuman (CC0). Movimento: mocap.cs.cmu.edu, base criada com apoio da NSF EIA-0196217.

## Estilo visual (2.1)

Mundo escuro, pedra fria e luz baixa: quem ilumina a cena é a magia. O chão racha em lava e esfria até virar fenda preta, o corpo de quem conjura e de quem apanha fica em brasa, e os golpes em linha são raios contínuos.

- `scripts/efeitos.gd` tem as peças (estrela, racha, feixe, brasa, faíscas, chamas, lascas) e as receitas de cada tipo de magia, iguais para todos os elementos.
- `shaders/calor.gdshaderinc` é a rampa de cor que todos usam. `arte/texturas_efeito.py` gera as fendas e o ruído.
- Opções > Efeitos das magias: Leves (padrão no celular) ou Completos.
- Vídeo de demonstração: `--write-movie saida.avi --fixed-fps 30 -- --roteiro=res://testes/roteiro.gd --parte=30`

## Jogar com amigos (4.5)
Cooperativo como em jogos de ação em que se chama ajuda: uma pessoa abre o próprio mundo e recebe um código; quem tem o código entra de qualquer rede, com o próprio personagem, como companheiro ou como rival. Até 8 pessoas.

- O mundo roda no aparelho de quem abriu (`Servidor` com `coop = true`) e some quando essa pessoa sai. Quem visitava volta para o próprio mundo, no lugar onde estava, com tudo o que ganhou: o personagem é sempre salvo no aparelho dele.
- Companheiros formam um grupo só e entram juntos nas masmorras. Rivais lutam com todos fora das cidades. O anfitrião pode ligar a luta livre. Há duelo por convite, e cair para outro jogador não tira nada.
- **Caminho pela internet:** `scripts/ponte.gd` liga o anfitrião a `servidor/ponte/ponte.js`, que só repassa os recados (não guarda nada). Celular em rede móvel não aceita ligação de fora, por isso a ponte é necessária.
- O jogo lê o endereço da ponte em `servidor/ponte/endereco.txt` neste ramo (`wss://...`): **colocar ou trocar a ponte não pede versão nova do jogo**.
- Sem ponte, o jogo tenta abrir a porta do roteador (UPnP) e o código passa a ter 7 letras, com o endereço do anfitrião dentro. Se nem isso der, o mundo aparece só para quem está no mesmo Wi-Fi.
- **Pôr a ponte no ar, grátis:** `servidor/ponte/gratis.js` roda no plano gratuito da Cloudflare. Crie o segredo `CLOUDFLARE_API_TOKEN` (modelo "Edit Cloudflare Workers") neste repositório e rode de novo a ação "Subir a ponte": ela publica, confere com `prova.js` e grava o endereço.
- Com três pessoas a ponte recebe perto de 37 recados por segundo; o plano gratuito dá em torno de 15 horas por dia de mundos assim, somando todos. Passou disso, só volta no dia seguinte.
- `ponte.js` faz o mesmo em qualquer máquina própria (`bun ponte.js` ou o `Dockerfile`), com HTTPS na frente. No Railway: ramo `ferrovento`, Root Directory `servidor/ponte`, gerar domínio e gravar `wss://dominio` em `endereco.txt` (a ação "Conferir a ponte" testa).
- Provas: `BUN=/caminho/do/bun testes/rede.sh <saida> 7 8` (abre a ponte junto; com `WRANGLER=/caminho/wrangler.js` usa a gratuita) e parte 9 para fotos.

## Mundo compartilhado (3.0)
O mesmo jogo, com outras pessoas: conversa, grupo, guilda com cofre, feira entre jogadores, troca, correio, duelo, luta entre pessoas nas terras mortais (quem cai deixa a mochila), torres disputadas por guildas e masmorras em grupo. Jogar sozinho continua sem precisar de internet.

- **Mesma rede Wi-Fi, sem custo:** tela inicial > Jogar online > Abrir mundo neste aparelho. Os outros veem o mundo na lista ou digitam o endereço. O mundo fica aberto enquanto esse jogo estiver aberto.
- **Pela internet:** um computador ligado o tempo todo roda o servidor. Exporte a opção "Servidor" (Linux) e use `servidor/Dockerfile`, ou rode `ferrovento-servidor --headless -- --servidor --porta=7575 --nome="Meu mundo" --dados=/pasta`. A porta é a 7575 (ou a variável `PORT`); com endereço de site o jogo liga por `wss://`, então a hospedagem precisa ter HTTPS.
- A primeira conta criada é a administradora: `/expulsar`, `/banir`, `/perdoar` e `/aviso` na conversa.
- `scripts/servidor.gd` manda em contas, salvamentos, mapas, túmulos, feira, guildas e torres. Cada jogo cuida da própria vida e mochila, e um dos jogos de cada mapa move as criaturas: **um programa alterado consegue trapacear**, então serve para jogar entre conhecidos; antes de abrir ao público é preciso levar essas contas para o servidor.
- Provas: `testes/rede.sh <saida> 1 2 3 4 5 6` (um servidor e três jogos por parte) e `testes/carga_rede.gd` (muita gente ao mesmo tempo).

## Habilidades (3.3)
Todas as habilidades de armas, armaduras, criaturas e chefes usam o mesmo motor e o mesmo estilo das do botão X, que agora são 26.

- `scripts/desenho.gd`: um desenho por tipo de golpe, magia, zona, aura e arremesso. `DES` diz qual habilidade usa qual; quem não está lá usa o padrão do tipo.
- `scripts/estudo.gd`: os vinte desenhos do segundo estudo de vídeos. `arte/texturas_estudo.py` gera os selos.
- Pedir uma nova: `/nova-habilidade` no Claude (`.claude/skills/nova-habilidade/COMO_PEDIR.md`).
- Fotos: parte 37 (`--de=0 --passo=20` ou `--h=id,id`) e parte 38 (`--hs=7,8`, botão X quadro a quadro). Lista completa: `--roteiro=res://testes/lista.gd`.

## Botão X (3.2)
Habilidades no estilo dos vídeos de referência, em tamanho de combate: saem na hora, duram de 1 a 1,7 segundo, caem onde se mira e não mexem na câmera nem prendem quem lança. A escolha fica em Habilidades.

- `scripts/golpes.gd` tem todas: o desenho e, em `jogo(n)`, dano, sons e onde nasce. Para criar outra, junte peças de `scripts/supremo.gd` (anel, tubo, esfera, coluna, partículas) numa linha do tempo de 30 quadros por segundo.
- `shaders/sup/` desenha as peças; `arte/texturas_supremas.py` gera as texturas.
- `scripts/supremas.gd` guarda o estudo quadro a quadro dos vídeos (versões longas, só para o estúdio): `testes/treino.sh <n> <pasta> <quadros>`.
- Fotos: `EXTRA="--h=sup_1 --t=0.2,0.6 --anda=ui_right" testes/roda.sh <saida> 34`; demonstração andando e lutando: parte 36.

## O que já existe
- Continente de 194 mapas ligados por passagens, 8 biomas e 8 cidades, cada uma com oficinas, mercado, banco, arena, mercadoria e capa próprias
- Começo completo (acampamento, guia na tela, primeira cidade) e história em dois capítulos, com 66 missões
- 8 níveis de equipamento, 20 linhas de armas com 8 formas cada, 18 conjuntos de roupa, capas, peças de mão esquerda, 32 montarias, comidas e poções
- Coleta, refino, criação, encantamento até 4, mercado com preços por cidade, comércio de cargas, caravanas, contratos e renome
- 390 masmorras sorteadas a cada visita, 80 fendas com saqueadores, 8 guardiões do continente, os 4 chefes da serra, o Trono de Ferro e o Olho do Vendaval
- Arena com 20 rivais, sítio com lavoura e animais, pesca, tabuleiro de talentos e 32 feitos
- Controles de computador e de toque; 3 personagens salvos (aceita os salvamentos antigos). Salva sozinho a cada conquista, ao trocar de aplicativo, no botão Voltar e ao sair; duas cópias conferidas (`scripts/arquivo.gd`, prova em `testes/salva.sh`)

## Abrir
Godot 4.3 → Importar → `project.godot`.

## Controles no computador
Mouse anda e ataca · Q W E R D F habilidades e X habilidade escolhida (segure para mirar) · 1 poção · 2 comida · Espaço ação · G montaria · H volta à cidade

## Pastas
- `scripts/` código (`dados.gd` tem os números do jogo, `jogo.gd` as regras)
- `arte/` geradores do Blender e dos sons → `modelos/`, `texturas/`, `icones/`, `hud/`, `sons/`, `dados/`
- `arte/comeco.py` roda depois de `mundo.py` (acampamento, bichos iniciais, ruínas)
- `arte/completo.py <dados> <mundo.json> <bloqueio.png>` roda depois de `comeco.py` (sítio, arena, masmorras, pesca, caçadores) e lê a saída dele
- `arte/novidades.py` modela masmorra, sítio, pesca e trono
- `scripts/itens.gd` e `scripts/saga.gd` guardam os itens, as criaturas e a história da 2.0; `dados.gd` junta tudo ao abrir
- `arte/icones2.py` pinta os ícones novos; `arte/enfeites.py` modela os enfeites dos conjuntos; os mapas ficam em `dados/z/`
- `testes/logica.sh <saida> 1 2 ... 21` confere as regras sem abrir janela (22 mede a luta entre pessoas; 12 mede o equilíbrio: `EXTRA=--nv=5`; 9 joga a história: `EXTRA="--arma=arco --de=33 --ate=41"`); 19 viaja, 20 abre todos os mapas (`EXTRA="--passo=3 --de=0"`), 21 confere o capítulo II; a parte 8 (toque) pede `EXTRA=--toque`
- `testes/roda.sh <saida> 1 2 ...` joga sozinho e tira fotos

## Exportar
Projeto → Exportar → Android ou Windows. O APK precisa ser sempre assinado com a mesma chave, que não fica no repositório.

## Antes de entregar um APK
Rode `bash testes/celular.sh <jogo.apk> <pasta> 0 1 2 14 15 16`: abre o próprio APK no modo gráfico do celular, com a proteção de memória do Android. A 4.0 fechava ao abrir porque o Godot 4.3 lê além da memória ao enviar `Texture2DArray` comprimida; por isso `chao_cor.png` e `chao_rel.png` ficam em `compress/mode=0`.
