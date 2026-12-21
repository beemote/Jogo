# Cataclismo Arcano

Duelo PvP de magos em **Godot 4.3**. As magias são gigantes e surreais e destroem o mundo pixel a pixel.

## Como jogar
Abra a pasta `cataclismo/` no Godot 4.3 e aperte F5.
- **[1]** Duelo local, 2 jogadores no mesmo PC.
- **[2]** Contra o computador.

| | Jogador 1 | Jogador 2 | Controle |
|---|---|---|---|
| Andar | A / D | ← / → | analógico / direcional |
| Pular | W ou Espaço | ↑ | A |
| Faísca (tiro básico) | F | K | X |
| Magia gigante | G | L | B |
| Trocar magia | Q / E | O / P | LB / RB |

Quem cair no abismo ou ficar sem vida perde a rodada. Vence quem ganhar 3 rodadas.

## Magias gigantes (custam mana)
- **Meteoro Colossal (70):** uma rocha em chamas cai do céu onde está o inimigo e abre uma cratera enorme.
- **Buraco Negro (80):** suga os magos e o próprio terreno, depois implode.
- **Tsunami de Lava (60):** uma onda de lava corre pelo chão, derrete a superfície e arrasta o inimigo.
- **Raio Rachador (50):** racha o mapa de cima a baixo, criando um abismo.
- **Chuva de Bigornas (55):** dezenas de bigornas caem sobre o inimigo.
- **Gravidade Invertida (65):** o inimigo e os detritos caem para cima.

## Testes
- Fotos: `xvfb-run godot --rendering-driver opengl3 --resolution 1600x900 --path cataclismo res://testes/fotos.tscn` (pasta na variável `DEST`).
- Estresse: `godot --headless --path cataclismo res://testes/estresse.tscn`, dois bots duelando em velocidade 4x.

## Arquivos
- `scripts/terreno.gd`: terreno destrutível e detritos que voam e se reassentam.
- `scripts/jogo.gd`: magos, magias, bot, rodadas, desenho e HUD.
