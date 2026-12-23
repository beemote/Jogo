# Regras do projeto (para qualquer IA ou pessoa)

- Responda em **português do Brasil**, simples e curto.
- Este é um projeto separado. **Nunca** altere os repositórios `elyndra` e `elyndra-godot`: eles são só o modelo de onde os dados vieram.
- **O servidor é dono de tudo** (vida, dano, itens, dinheiro, veículos). O aparelho só desenha e pede.
- Tudo configurável fica em `dados/*.json`, com IDs. Os drops dos monstros não mudam. Nenhuma função é removida.
- Modelos: só os feitos em `blender/*.py`. Nada copiado de outros jogos. Sons só CC0.
- Nada parado: todo personagem tem animação e todos seguem o mesmo estilo gráfico.
- Tem de caber em 844×390 (celular deitado) e 1280×720.
- Chaves de assinatura (`*.keystore`, `*.jks`) e senhas nunca vão para o GitHub. Nunca `push --force`. Nada direto na `main`.

## Como o 3D funciona
- A simulação continua em 2D (pixels do mapa; 32 px = 1 ladrilho = 1 metro). O autoload `Vista` (`cliente/mundo3d/vista.gd`) desenha em 3D: (x, y) → (x/32, altura, y/32).
- `Boneco` (2D, invisível) manda no `Ator3D` (o corpo). `Vista.seguir` prende uma peça 3D a um nó 2D que anda; `Vista.fixar`, a um que não anda.
- O que é riscado no chão (círculos, marcas, anéis) é desenhado em 2D e projetado no terreno (`Vista.riscos`).
- Índices de modelos: `dados/modelos3d.json` (peças), `personagens3d.json`, `objetos3d.json`, `salas3d.json`, `efeitos3d.json`; estilo e luz em `mundo3d.json`.

## Refazer os modelos
`blender/gerar.sh` (precisa do Python com `bpy`, `pillow` e `numpy`). Ícones das montarias: `testes/foto3d.sh icones_montaria`. Mapa do mundo: `testes/mapa_mundi.gd` e `blender/mapa_mundi.py`.

## Testes
- `testes/rodar.sh <nome>`: `etapa1`…`etapa13`, `scripts`, `tudo3d` (tudo tem modelo?), `voar` (montarias voadoras).
- Com fotos: `testes/foto3d.sh <vista_foto|salas_foto|coisas_foto|fx_foto|telas_foto|peso_foto>`.
