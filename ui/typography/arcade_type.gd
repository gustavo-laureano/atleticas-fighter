@tool
class_name ArcadeType
extends RefCounted

## Tokens do sistema tipográfico arcade (HUD no estilo Metal Slug / Street
## Fighter Alpha). Tudo o que define a aparência de um texto (família, peso,
## tamanho, espaçamento, contorno, sombra e degradê) sai daqui. Os estilos
## prontos ficam em ui/typography/styles/*.tres (ArcadeTextStyle) e são
## aplicados com o nó ArcadeLabel. Ver ui/typography/README.md.
##
## Escala: o jogo roda numa tela lógica de 1920x1080 (stretch canvas_items).
## Os tokens são medidos em "pixels arcade": 1 px arcade = PX px da tela
## lógica, ou seja, uma tela arcade de 480x270. As três fontes têm grade de
## 8 px, então todo tamanho é múltiplo de 8 px arcade: cada pixel da fonte vira
## um bloco inteiro de pixels na tela, sem distorção nem meio-pixel.

const PX := 4

# --- Paleta ---------------------------------------------------------------
const WHITE := Color("#FFFFFF")
const LIGHT_GRAY := Color("#D6D6D6")
const YELLOW := Color("#FFD84A")
const ORANGE := Color("#FF8A24")
const OUTLINE := Color("#080808")
const SHADOW := Color("#000000")
const LIGHT_BLUE := Color("#AFC8FF")
const NAVY := Color("#101B48")
# Derivadas da paleta: meio-termo amarelo/laranja (faixa do meio do degradê)
# e a sombra azul-escura dos nomes (azul-marinho escurecido).
const AMBER := Color("#FFB137")
const NAVY_SHADOW := Color("#070C22")

enum Ink { WHITE, LIGHT_GRAY, YELLOW, ORANGE, OUTLINE, SHADOW, LIGHT_BLUE, NAVY, NAVY_SHADOW }

const INKS := {
	Ink.WHITE: WHITE,
	Ink.LIGHT_GRAY: LIGHT_GRAY,
	Ink.YELLOW: YELLOW,
	Ink.ORANGE: ORANGE,
	Ink.OUTLINE: OUTLINE,
	Ink.SHADOW: SHADOW,
	Ink.LIGHT_BLUE: LIGHT_BLUE,
	Ink.NAVY: NAVY,
	Ink.NAVY_SHADOW: NAVY_SHADOW,
}

# --- Família e peso -------------------------------------------------------
# PRESS_START_2P: números e anúncios (pesada, larga).
# SILKSCREEN: nomes de jogadores e personagens (larga, estilizada).
# PIXEL_OPERATOR: textos auxiliares e labels compactos (versão "8" da família,
# feita para a grade de 8 px).
enum Family { PRESS_START_2P, SILKSCREEN, PIXEL_OPERATOR }

# Peso vem de arquivos de fonte próprios (nunca negrito sintético, que borra o
# pixel). Press Start 2P só tem um peso: BOLD usa o mesmo arquivo.
enum Weight { REGULAR, BOLD }

const _FONT_FILES := {
	Family.PRESS_START_2P: [
		preload("res://assets/fonts/press_start_2p/PressStart2P-Regular.ttf"),
		preload("res://assets/fonts/press_start_2p/PressStart2P-Regular.ttf"),
	],
	Family.SILKSCREEN: [
		preload("res://assets/fonts/silkscreen/Silkscreen-Regular.ttf"),
		preload("res://assets/fonts/silkscreen/Silkscreen-Bold.ttf"),
	],
	Family.PIXEL_OPERATOR: [
		preload("res://assets/fonts/pixel_operator/PixelOperator8.ttf"),
		preload("res://assets/fonts/pixel_operator/PixelOperator8-Bold.ttf"),
	],
}

# Topo e base das maiúsculas acima da linha de base, em fração do tamanho da
# fonte (medido nos .ttf). Usado para encaixar o degradê nas letras.
const _CAPS := {
	Family.PRESS_START_2P: Vector2(1.0, 0.125),
	Family.SILKSCREEN: Vector2(0.625, 0.0),
	Family.PIXEL_OPERATOR: Vector2(0.875, 0.0),
}

# --- Tamanho (px arcade; × PX na tela) -------------------------------------
# SM 8 → 32 px | MD 16 → 64 px | LG 24 → 96 px | XL 32 → 128 px | XXL 48 → 192 px
# SM é o mínimo legível: abaixo disso a fonte perde a grade.
enum Size { SM = 8, MD = 16, LG = 24, XL = 32, XXL = 48 }
const SIZE_STEP := 8

# --- Espaçamento entre letras (px arcade) ---------------------------------
enum Tracking { NORMAL = 0, WIDE = 1 }

# --- Contorno (px arcade em volta da letra, contorno quadrado) -------------
enum Stroke { NONE = 0, THIN = 1, BOLD = 2 }

# --- Sombra (deslocamento em px arcade, sempre para baixo) -----------------
enum Shadow { NONE, SUBTLE, DROP, HEAVY }

const SHADOW_OFFSETS := {
	Shadow.NONE: Vector2i(0, 0),
	Shadow.SUBTLE: Vector2i(0, 1),
	Shadow.DROP: Vector2i(1, 2),
	Shadow.HEAVY: Vector2i(2, 4),
}

# --- Degradê (faixas duras, de cima para baixo) ----------------------------
# Cada faixa: [cor, fim da faixa em fração da altura da maiúscula]. As bordas
# caem sempre entre linhas de pixel da fonte: nada de transição suave.
enum TextGradient { NONE, GOLD, FIRE, ICE }

const GRADIENTS := {
	# Números (tempo, placar): amarelo em cima, laranja embaixo.
	TextGradient.GOLD: [[YELLOW, 0.5], [AMBER, 0.75], [ORANGE, 1.0]],
	# Anúncios (FIGHT, KO, VICTORY): brilho branco no topo.
	TextGradient.FIRE: [[WHITE, 0.25], [YELLOW, 0.6], [ORANGE, 1.0]],
	# Anúncios frios (DEFEAT) e destaques azuis.
	TextGradient.ICE: [[WHITE, 0.5], [LIGHT_BLUE, 1.0]],
}

static var _fonts := {}
static var _pixel_files := {}


static func ink(value: Ink) -> Color:
	return INKS[value]


## Fonte da família/peso, com o espaçamento entre letras aplicado.
static func font(family: Family, weight: Weight = Weight.REGULAR, tracking: int = Tracking.NORMAL) -> Font:
	var key := "%d/%d/%d" % [family, weight, tracking]
	if _fonts.has(key):
		return _fonts[key]
	var result: Font = _pixel_file(_FONT_FILES[family][weight])
	if tracking != 0:
		var variation := FontVariation.new()
		variation.base_font = result
		variation.spacing_glyph = tracking * PX
		result = variation
	_fonts[key] = result
	return result


## Topo e base das maiúsculas acima da linha de base (fração do tamanho).
static func caps(family: Family) -> Vector2:
	return _CAPS[family]


## Ajusta um efeito (contorno, sombra) ao tamanho em uso: o estilo define o
## efeito no tamanho base dele, e um texto menor recebe um efeito
## proporcionalmente menor, nunca abaixo de 1 px arcade.
static func scaled(value: int, size: int, base_size: int) -> int:
	if value == 0:
		return 0
	var result := roundi(float(value) * size / maxf(base_size, 1.0))
	return maxi(1, absi(result)) * signi(value)


## Deslocamentos (px arcade) das cópias do texto que formam o contorno e a
## sombra. Contorno: quadrado de `stroke` em volta da letra. Sombra: o texto
## já contornado, deslocado por `shadow`. Só entram as cópias de sombra que não
## ficam escondidas debaixo do contorno.
static func effect_offsets(stroke: int, shadow: Vector2i) -> Dictionary:
	var outline: Array[Vector2i] = []
	for y in range(-stroke, stroke + 1):
		for x in range(-stroke, stroke + 1):
			if x != 0 or y != 0:
				outline.append(Vector2i(x, y))
	var drop: Array[Vector2i] = []
	if shadow != Vector2i.ZERO:
		for base in outline + [Vector2i.ZERO]:
			var offset: Vector2i = base + shadow
			if absi(offset.x) > stroke or absi(offset.y) > stroke:
				drop.append(offset)
	return {"outline": outline, "shadow": drop}


# As fontes pixel só ficam nítidas sem antialiasing, hinting e subpixel. As
# fontes novas já vêm importadas assim; a Press Start 2P é fallback da
# Daydream nos menus, então o import dela fica como está e o sistema usa uma
# cópia configurada.
static func _pixel_file(file: FontFile) -> FontFile:
	if file.antialiasing == TextServer.FONT_ANTIALIASING_NONE \
			and file.hinting == TextServer.HINTING_NONE \
			and file.subpixel_positioning == TextServer.SUBPIXEL_POSITIONING_DISABLED:
		return file
	var key := file.resource_path
	if not _pixel_files.has(key):
		var copy := file.duplicate() as FontFile
		copy.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		copy.hinting = TextServer.HINTING_NONE
		copy.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_pixel_files[key] = copy
	return _pixel_files[key]
