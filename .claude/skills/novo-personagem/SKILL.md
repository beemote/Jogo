---
name: novo-personagem
description: Cria ou refaz personagens, armaduras, armas, monstros, chefes, cenários, chãos, árvores e mapas para jogo em Godot no estilo talhado do Ferrovento (facetas grandes de quina viva como madeira entalhada, poucas cores chapadas, debruns grossos), esculpidos por programa no Blender com cor, relevo e material. Use quando pedirem "cria um personagem", "novo monstro", "armadura", "faz um mapa", "árvore", "cenário", "nesse estilo", "igual a esta imagem", ou quando mandarem imagem ou vídeo de personagem, criatura ou mapa como referência.
---

# Personagem, monstro ou mapa no estilo da casa

Responda em português do Brasil. O jogo é o Ferrovento: repositório `beemote/Jogo`, branch `ferrovento`, Godot 4.3 (`gl_compatibility`, tem de rodar em celular). Antes de começar, leia [ESTUDO.md](ESTUDO.md): são as medidas e as regras tiradas da referência.

## ESTILO ATUAL: TALHADO (4.3). Comece por aqui
O dono aprovou este estilo e ele vale para tudo: gente, roupas, armas, criaturas, montarias, casas, árvores, pedras e chão. Onde o resto deste arquivo disser outra coisa (metal realista, muito relevo fino, espinhos, galhada), **vale esta seção**.

**Aparência**
- Facetas grandes de quina viva, como madeira entalhada. Nada arredondado nem com cara de massinha.
- 3 ou 4 cores por peça, um pouco apagadas, chapadas, com degradê suave e um fio claro na quina. Sem ruído, sem fibra, sem brilho de plástico.
- Debrum grosso e modelado, pano dobrado grosso, listras e carimbos pintados. Uma única cor que brilha.
- **Nada de espinho nem chifre por enfeite.** O dono reclamou disso. Cada criatura nasce de um objeto ou de uma ideia (escorpião-guindaste, vespa-lamparina, tatu-caldeira) e tem silhueta só dela.
- Galho pelado saindo da copa também parece chifre: feche a copa por cima.

**Ferramentas** (todas em `arte/escultor/`, gravam direto no projeto)
| O que | Arquivo | Exemplo |
|---|---|---|
| base das facetas | `faceta.py` | usada pelas outras |
| gente, rosto e roupas | `talhe.py`, `talhe_pecas.py` | `python arte/escultor/talhe.py . cabeca_placa_e` |
| armas | `armas_talhadas.py` | `python arte/escultor/armas_talhadas.py . espada_c` |
| bichos e montarias | `bichos_talhados.py`, `bichos_corpos.py` | `python arte/escultor/bichos_talhados.py . lobo` |
| criaturas de fenda | `criaturas.py` | `python arte/escultor/faceta.py . golem` |
| casas, plantas, masmorra | `obra_talhada.py` | `python arte/escultor/obra_talhada.py . casa_a,poco` |
| chão | `chao_talhado.py` | `python arte/escultor/chao_talhado.py .` |

Depois de gerar: `python3 testes/prepara_tex.py; bash testes/importa.sh`.

**Peso:** o Godot não cria versões leves de malha facetada, então o número de triângulos da peça é o que o celular desenha sempre. Referência: árvore até 1.600, parede de masmorra 500, moita 160, flor 90, bicho comum perto de 4.000. Tire o que fica escondido dentro da copa e as costas de parede.

**Antes de entregar:** `python3 testes/anatomia.py` com 0 reprovados; olhar mão, pegada e capa parado, andando, batendo e coletando; trocar arma e armadura e ver na mochila; olhar dentro do jogo na câmera de jogo; abrir o APK com `testes/celular.sh`.

## Regras principais
- A referência ensina o **estilo**. O desenho é nosso: nada de copiar personagem, monstro, nome, marca, símbolo ou imagem de outro jogo, e nenhum arquivo de fora entra no repositório.
- Pessoas têm proporção real: cerca de 8 cabeças de altura, mão e pé pequenos. Nada de cabeção nem olho grande.
- Uma silhueta que se lê de longe (galhada, asas no elmo, corcunda, manto) mais um único ponto de brilho.
- **Corpo não se inventa com cápsula, movimento não se inventa com seno.** O dono recusou os dois ("engessados", "magros e deformados"). Anatomia sai do corpo base; andar, correr, golpear e cair saem de captura de movimento.
- Nada é aprovado só por foto: olhe a folha de quadros de **cada** animação e entregue filme.
- Nada de luz pintada na cor. Quem faz a luz é o relevo, a aspereza e o metal.

## O que perguntar
Nada, se der para decidir. Basta uma imagem, um vídeo **ou** uma frase. O que faltar, escolha e diga o que escolheu.

## Passo a passo
1. **Referência, se houver.** Vídeo: `ffmpeg -i v.mp4 -vf "fps=1,scale=640:-1,tile=3x3" f_%02d.png` e olhe todas as folhas. Anote silhueta, camadas de roupa de dentro para fora, materiais, 4 cores e onde brilha. Mapa: anote chão, o que cerca a cena, o que está espalhado, de onde vem a luz. Compare os números com `python3 arte/escultor/mede.py "nome=arquivos"`.
2. **Traga as bases gratuitas, uma vez por máquina:** `bash arte/escultor/baixa_base.sh <pasta>` e `source <pasta>/base.env`. São o corpo do MakeHuman (recursos em CC0) e os movimentos da CMU (uso livre, também comercial; crédito: mocap.cs.cmu.edu). Não entram no repositório.
3. **Escolha o molde** em `monstros.py` (classes de `Molde`, registradas em `FERAS`):
   | Molde | Serve para | Movimentos |
   |---|---|---|
   | `Guerreiro` | herói, cavaleiro, soldado de placa, capa que voa | parado andar correr golpe1 golpe2 golpe3 girar conjurar dano morrer |
   | `Vidente` | manto, mago, cultista | parado andar correr conjurar golpe1 golpe2 invocar dano morrer |
   | `Ossudo` | morto de armadura, corpo seco | parado andar correr golpe1 golpe2 invocar dano morrer |
   | `Carrasco` | bruto e chefe pesado de dois pés (2,65 m) | parado andar correr golpe1 golpe2 girar invocar dano morrer |
   | `Carniceiro` | bicho que corre de quatro e levanta para bater | parado andar correr golpe1 golpe2 invocar dano morrer |

   Cenário: `cenario.py` (muro, arco, coluna, toco, caida, entulho, braseiro, jaula, ossada, arvore, estatua, estandarte, pedras). Chão: `chaos.py`. O `heroi.py` antigo só empresta peças (elmo, espada).
4. **Escreva a classe nova**, nesta ordem:
   - `CORPO`: mistura de alvos do MakeHuman (idade, músculo, peso, ombro em V), `escala` por osso (engrossar braço, alongar antebraço), `alt` em metros, `punho` para mão fechada na arma. `GRADE`: .006 gente, .009 gigante.
   - `panos`: fios de osso para capa, saia, corrente e trapo (`fios`, `aneis`). Eles são simulados, não animados à mão.
   - `corpo`: veste de dentro para fora com `Veste`; uma lista de grupos, um por material.
   - `animar`: escolha os trechos da captura e corrija mira, mão e boca.
5. **Esculpa e fotografe:** `bash arte/escultor/testam.sh <pasta> 1024 nome corpo arma` faz `v_nome.png`. `D`, `Y` = distância e altura da câmera; `D3`, `Y3` = as da foto de perto. Cenário: `MOD=cenario.py bash arte/escultor/treina.sh <pasta> 1024 muro arco`. Chão: `python arte/escultor/chaos.py <pasta> todos 1024`. Final em 2048.
6. **Confira o movimento**, sempre:
   - Folha: `bash testes/folha.sh <foto.png> <modelo.glb> <pasta> anims=andar,golpe1,morrer nq=8 espada=<arma.glb>`.
   - De perto, em filme: `bash testes/desfile.sh <saida.mp4> <modelo.glb> <pasta> <pasta cenário> seq=parado:1.5,andar:2,golpe1 espada=<arma.glb>`.
   - Na cena: `bash testes/arena.sh <foto.png> <modelos> <cenário> cam=jogo` (`cam=medio|heroi|perto|fera`, `mapa=ruina|mata`) e a luta inteira com `bash testes/filme_arena.sh <saida.mp4> <modelos> <cenário> 4 2.7`. Precisa dos cinco moldes na pasta; o roteiro é a tabela `ROT` de `arena.gd`.
   - Defeitos a procurar: pé patinando, pé afundado, mão solta da arma, arma atravessando o corpo, pano dentro da perna, pose parada demais.
7. **Entregue** a foto lado a lado com a referência, a cena na câmera do jogo e o que ainda está diferente. Só depois do sim, leve para dentro do jogo e rode os testes dele.

Python com `bpy` 4.2, numpy, scipy, scikit-image e Pillow: defina `PY`. Godot 4.3: defina `GODOT`.

## Como se esculpe (`motor.py`)
`g = G(material, cor, k=fusão, res=tamanho do voxel, dec=quanto sobra dos triângulos, gasto=0..1, sujo=0..1, dir=fio, lama=altura, musgo=0..1, sangue=0..1)`

Materiais: `aco ferro ouro malha couro pano pele carne osso cabelo casca madeira pedra luz`. Cada um já traz relevo fino, desgaste na quina, sujeira no canto e aspereza.

| Peça | Para quê |
|---|---|
| `g.cap elip caixa toro` e `g.esp(...)` | massas; `esp` espelha e troca `.L` por `.R`; `corta=True` escava |
| `placa(g, centro, normal, a, b, curva, quina, tipo, deco)` | lâmina solta: ombreira, escarcela, joelheira. `tipo`: ret, gota, leque, ponta, asa, oval |
| `membro(g, a, b, r1, r2, frente, ang)` | chapa que abraça braço ou perna |
| `casca(g, superfície, recorte, caixa)` | chapa moldada em qualquer forma: couraça, elmo com fenda de olhos, cinto |
| `pano(g, centro, normal, largura, comprimento, dobras, nd, rasgo, furos)` | capa, tabardo, trapo com dobras e barra rasgada |
| `filigrana('trama'\|'centro'\|'faixa', grossura)` | gravação em `deco`; a cor vem de `folheado` do grupo |
| `osso=` | nome do osso, ou função que devolve pesos por altura (saia, capa) |

## Vestir o corpo (`corpo.py`, classe `Veste`)
| Peça | Para quê |
|---|---|
| `V.pele(g, inf)` | o próprio corpo, com músculo; `inf` engorda |
| `V.chapa(g, fora, recorte, ...)` | chapa moldada na anatomia, `fora` metros acima da pele |
| `V.trecho(a, b, t0, t1, R, ang)` | recorte de braçal e greva ao longo de um osso |
| `V.parte(ossos...)` | recorte pela parte do corpo |
| `V.tira(g, pontos, largura)` e `V.corrente(g, pontos)` | cinto, bandoleira e corrente coladas na pele |
| `V.cola(p, fora)` | leva um ponto à superfície e devolve a normal: é assim que espinho e ombreira nunca flutuam |
| `V.W` | pesos do corpo; use em tudo que dobra |

## Mexer (`captura.py`, classe `Ator`)
| Função | Para quê |
|---|---|
| `folha(clipe, arquivo)` | folha numerada para escolher o trecho da captura |
| `A.ciclo(clipe, a, b, mn, mx)` | acha o melhor laço para parado, andar e correr |
| `A.golpe(clipe, [(quadro, segundo), ...], base)` | golpe com tempo refeito: preparo lento, batida rápida, peso na volta |
| `segura(A, c, direção)` e `mira(A, c, t0, t1, direção)` | arma firme na mão e apontada para onde deve |
| `tranco(A, base)` | reação ao golpe |
| `desaba(A, c, t0, t1, arma=(comprimento, raio))` | na morte, braços e arma caem até o chão |
| `boca(A, c, graus)` | mandíbula |
| `Quatro` | quatro apoios com pata presa no chão, para bicho |
| `finaliza(A, arm, clipes, vento)` | simula os panos e grava |

- Golpe comum dura de 0,9 a 1,2 s no herói e de 1,6 a 1,8 s no bruto. O peso vem do tempo.
- A velocidade do jogo tem de casar com a passada: `passada()` em `arena.gd` mede. Sem isso o pé patina.
- Golpe que acerta precisa de resposta no mesmo quadro: `dano` no alvo, faísca ou poeira, tremida curta.

## O que dá cara de profissional
- Chapa é `placa`/`membro`/`casca`, nunca cápsula. Cápsula vira massinha.
- `k=0` em metal e pano; `k` de .01 a .03 em carne e couro.
- Camadas sobrepostas (3 a 5 lâminas por ombro), rebites, fivela, corrente, tira de couro.
- `res` menor que a espessura da chapa: 5 mm para chapa de 7 mm. Se a peça sair furada, é isto.
- `escala=` igual ao tamanho do bicho (1,5 para o carrasco, 2,6 para muro): o grão acompanha.
- Metal nunca muito preto: a cor base fica entre `#43444a` e `#7b7a78`.
- Mapa: chão calmo no meio, borda cheia e escura, coisa quebrada espalhada em montes, e sombra comprida de algo que está fora da tela.
- Tudo respira: capim e folha com `mato.gdshader`, fogo com `fogueira.gdshader`, poeira no ar, faíscas, facho de sol.
- Mata fechada precisa de bem mais luz ambiente que a ruína (1,9 contra 0,30), senão as copas apagam a cena. Meça com `mede.py`: metade da tela entre .14 e .22.
- Personagem descola do chão com `vulto` em `escultor.gdshader` (1 = luz só dele). Nunca com luz extra na cena: ela clareia o mapa.
- Um clarão fraco e neutro acompanha o herói para ele nunca sumir na sombra.

## Versão do jogo (4.0): leve, para celular
Os moldes acima são os de vitrine (muito triângulo). Dentro do jogo tudo sai destes arquivos, já no tamanho certo e gravando direto no projeto:

| Arquivo | Faz | Chamada |
|---|---|---|
| `pessoa.py` | rosto, cabelo, barba, roupas e armaduras (`peito_placa_c`, `cabeca_couro_a`…) | `python arte/escultor/pessoa.py . peito_placa_c` |
| `armas.py` | todas as armas, por linha e forma | `python arte/escultor/armas.py . espada_c` |
| `feras.py` + `fauna.py` | bichos de quatro patas e montarias com sela | `python arte/escultor/fauna.py . onca` |
| `fauna2.py` | golem, ente, esqueleto, cobra, aranha, escorpião, vespa, ave | `python arte/escultor/fauna.py . golem` |
| `obra.py` | construções, árvores, plantas, minérios, masmorra | `python arte/escultor/obra.py . poco` |
| `passos.py` | todos os movimentos de gente | |

Depois: `python3 testes/prepara_tex.py`, `bash testes/importa.sh`, e olhar com `testes/provador.sh` (gente, roupa, arma, montado) e `testes/biomas.sh` (dentro do mapa). Sela mudou: `python3 testes/assento.py <registros>`.

Lições que custaram caro:
- **Rosto não se esculpe com bola.** Use a malha da cabeça do MakeHuman (`g.malha`), olho do tamanho da pálpebra, sobrancelha macia, lábio pintado no lugar da boca. O dono recusou rosto de olho saltado.
- Cabelo e barba são muitos fios finos, não uma touca.
- Bicho de quatro patas: fusão (`kb`) pequena no focinho e nas patas e grande no tronco (`kf`), senão vira massinha. Olho e nariz passam por `gruda`.
- `alvo` baixo demais faz a redução soldar a peça e abrir buraco: menos de 400 triângulos em parede, baú ou barril não serve. Buraco preto na foto é triângulo virado ou normal de canto errada; os dois já são tratados em `esculpe`.
- Cor de vértice acima de 1 dá a volta e vira preto (`pinta_` corta).
- Folha usa a normal dela mesma, sem virar no verso (`folha.gdshader`), senão metade da copa fica preta.
- Branco puro estoura no sol e apaga as magias: neve perto de .45 e bicho branco no máximo .64.

## Limites
- Celular: esculpa a versão do jogo com `DEC=.4` e textura 1024. A versão cheia é para foto e PC.
- No máximo 4 esculturas ao mesmo tempo.
- Peça lenta costuma ser ruído demais dentro da forma: ponha o detalhe fino no material, não no campo.
- Tufo de pelo no máximo com .10 de comprimento: o campo do corpo só enxerga até aí.
- A primeira escultura de um corpo novo demora alguns minutos; depois o campo fica guardado em `TMPDIR`.
- Função criada dentro de laço deve receber as variáveis por valor padrão (`lambda P, a=a:`), senão todas usam a última.
- Emenda nas chapas quando o braço sobe muito é normal; confira os golpes e a queda.
- **Chão em camadas (Texture2DArray): nunca comprimir** (`compress/mode=0`, 512 px). Comprimida, o Godot 4.3 lê além da memória e o Android fecha o jogo na abertura; no PC não aparece. Confira todo APK com `testes/celular.sh`.

## Acabamento da versão 4.2 (caminho antigo, só para consulta)
- **Roupas, armaduras, cabelo e rosto**: `NP=4 python arte/escultor/trajes.py . <peça,…|todos>` (motor em `alfaiate.py`). Cada peça é separada: trocar uma muda só ela.
- **Monstros, bichos e montarias**: `NP=4 python arte/escultor/bestiario.py . <nome,…|todos>`. Pelo em mechas de verdade, pedra em blocos, placas e arreios próprios.
- **Animações**: `python arte/escultor/passos.py .` e depois `python testes/anatomia.py` (tem de dar 0 reprovados).
- **Dedos**: `corpo.py` para com erro se algum dedo dobrar para as costas da mão. Não desligar.
- **Sempre olhar** frente, lado e costas, parado, atacando e coletando, com `testes/provador.sh`. Número certo não substitui ver a imagem.
- **Capa**: usar `frente` = 0.17 em `vivo.gdshader`; assim a armadura não fura a capa quando o corpo se curva.
