# Nossa habilidade: criar skills nesse estilo

Aqui está guardado tudo o que faz as habilidades do Ferrovento terem esse visual.

![As vinte do segundo estudo](catalogo.png)

## Como pedir
1. Abra o Claude no repositório **Jogo**, branch **ferrovento** (a habilidade já está instalada lá).
2. Mande um vídeo **ou** escreva uma frase. Exemplos:
   - "Faz uma habilidade nesse estilo" + o vídeo
   - `/nova-habilidade um dragão de gelo que congela quem estiver na frente`
   - `/nova-habilidade troca o visual do Meteoro por este vídeo`

Só isso já basta. Se quiser escolher nome, elemento, força ou arma, há uma ficha para copiar em [COMO_PEDIR.md](.claude/skills/nova-habilidade/COMO_PEDIR.md).

## O que tem aqui
- `.claude/skills/nova-habilidade/`: a habilidade do Claude (o passo a passo que ele segue)
- `motor/`: o código dos efeitos, os shaders, as texturas e os programas que geram as texturas

## Usar em outro jogo Godot
Copie `.claude/` e o conteúdo de `motor/` para a raiz do outro projeto e peça ao Claude: "encaixa esse motor de habilidades no meu jogo". Os desenhos funcionam em Godot 4.3 com `gl_compatibility`; as ligações com dano, personagem e som são de cada jogo. O jogo funcionando, para servir de exemplo, está no branch `ferrovento`.
