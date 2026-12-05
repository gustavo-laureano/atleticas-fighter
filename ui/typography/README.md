# Sistema tipográfico arcade

Textos de HUD no estilo Metal Slug / Street Fighter Alpha: fonte pixel,
contorno escuro, sombra dura deslocada e degradê em faixas opcional.

| Arquivo | O que é |
|---|---|
| `arcade_type.gd` (`ArcadeType`) | Tokens: paleta, família, peso, tamanho, espaçamento, contorno, sombra e degradês |
| `arcade_text_style.gd` (`ArcadeTextStyle`) | Estilo = combinação de tokens (Resource, editável no inspetor) |
| `arcade_label.gd` (`ArcadeLabel`) | Label que aplica um estilo |
| `arcade_text.gdshader` | Degradê em faixas no preenchimento |
| `styles/*.tres` | Os quatro estilos prontos |
| `typography_preview.tscn` | Vitrine com todos os estilos sobre um cenário (rode com F6) |

## Estilos

| Estilo | Uso | Fonte | Padrão |
|---|---|---|---|
| `numeric.tres` | placar, cronômetro, contadores, pontuação | Press Start 2P | LG, degradê amarelo/laranja, contorno 2, sombra preta para baixo |
| `label.tres` | ESPECIAL, TIME, LEVEL, CREDIT | Pixel Operator 8 Bold | SM, cinza-claro, contorno 1, sombra discreta |
| `player_name.tres` | nomes de jogadores e personagens | Silkscreen Bold | SM, branco, letras espaçadas, contorno azul-marinho, sombra azul-escura |
| `announce.tres` | READY, FIGHT, KO, VICTORY, DEFEAT | Press Start 2P | XXL, degradê branco/amarelo/laranja, contorno 2, sombra pronunciada |

## Uso

No editor: crie um `Label`, troque o script para `arcade_label.gd` e escolha o
`Text Style`. Não edite o `label_settings` à mão: ele é gerado pelo estilo.

Em código:

```gdscript
const NUMERIC := preload("res://ui/typography/styles/numeric.tres")
const LABEL := preload("res://ui/typography/styles/label.tres")
const PLAYER_NAME := preload("res://ui/typography/styles/player_name.tres")
const ANNOUNCE := preload("res://ui/typography/styles/announce.tres")

# Cronômetro / pontuação
var timer := ArcadeLabel.new()
timer.text_style = NUMERIC
timer.text = "99"

# Pontuação em branco sólido em vez do degradê
var score := ArcadeLabel.new()
score.text_style = NUMERIC
score.size_override = ArcadeType.Size.MD
score.fill_override = ArcadeType.WHITE
score.text = "012400"

# Label compacto
var special := ArcadeLabel.new()
special.text_style = LABEL
special.fill_override = ArcadeType.YELLOW
special.text = "Especial"          # o estilo já põe em maiúsculas

# Nome do jogador: P1 à esquerda, P2 à direita
var p2_name := ArcadeLabel.new()
p2_name.text_style = PLAYER_NAME
p2_name.player_side = ArcadeLabel.Side.P2
p2_name.fit_width = 420.0          # diminui de 8 em 8 px arcade se não couber
p2_name.text = "Bravios"

# Anúncio
var fight := ArcadeLabel.new()
fight.text_style = ANNOUNCE
fight.fit_width = 1700.0
fight.text = "FIGHT!"
```

Um estilo novo é um `.tres` novo (ou `estilo.duplicate()` em código) mudando
só os tokens: por exemplo DEFEAT com `gradient = ICE`.

## Escala e nitidez

- 1 px arcade = 4 px da tela lógica de 1920x1080 (`ArcadeType.PX`).
- As três fontes têm grade de 8 px: os tamanhos são múltiplos de 8 px arcade
  (SM 8, MD 16, LG 24, XL 32, XXL 48), então cada pixel da fonte vira um bloco
  inteiro de pixels. SM é o mínimo legível; `fit_width` nunca desce abaixo dele.
- Contorno e sombra são cópias do texto deslocadas em px arcade inteiros
  (cantos quadrados, sem blur). Num tamanho menor que o padrão do estilo, eles
  diminuem junto, nunca abaixo de 1 px arcade.
- Contorno e sombra são desenhados fora do retângulo do Label e não são
  cortados (o Label não usa clip).
- Em telas 1080p e 4K a escala é inteira e o pixel fica perfeito. Em 1440p o
  jogo inteiro (sprites incluídos) escala 1,33x e os pixels ficam levemente
  desiguais. Isso só se resolve no projeto todo, com
  `display/window/stretch/scale_mode = "integer"`.
