@tool
class_name ArcadeTextStyle
extends Resource

## Estilo de texto arcade: uma combinação de tokens de ArcadeType. Os estilos
## prontos (numérico, label, nome de jogador, anúncio) ficam em
## ui/typography/styles/. Use com ArcadeLabel.
##
## Ordem de pintura: sombra deslocada, depois contorno, depois preenchimento
## (cor sólida ou degradê).

@export_group("Tipografia")
@export var family := ArcadeType.Family.PIXEL_OPERATOR:
	set(value):
		family = value
		emit_changed()
@export var weight := ArcadeType.Weight.REGULAR:
	set(value):
		weight = value
		emit_changed()
@export var size := ArcadeType.Size.SM:
	set(value):
		size = value
		emit_changed()
@export var tracking := ArcadeType.Tracking.NORMAL:
	set(value):
		tracking = value
		emit_changed()
@export var uppercase := true:
	set(value):
		uppercase = value
		emit_changed()

@export_group("Preenchimento")
@export var ink := ArcadeType.Ink.WHITE:
	set(value):
		ink = value
		emit_changed()
## Degradê em faixas no lugar de `ink` (NONE = cor sólida).
@export var gradient := ArcadeType.TextGradient.NONE:
	set(value):
		gradient = value
		emit_changed()

@export_group("Contorno")
@export var stroke := ArcadeType.Stroke.THIN:
	set(value):
		stroke = value
		emit_changed()
@export var stroke_ink := ArcadeType.Ink.OUTLINE:
	set(value):
		stroke_ink = value
		emit_changed()

@export_group("Sombra")
@export var shadow := ArcadeType.Shadow.SUBTLE:
	set(value):
		shadow = value
		emit_changed()
@export var shadow_ink := ArcadeType.Ink.SHADOW:
	set(value):
		shadow_ink = value
		emit_changed()


func font() -> Font:
	return ArcadeType.font(family, weight, tracking)


## true se o preenchimento é degradê (precisa do shader do ArcadeLabel).
func uses_gradient(fill_override := Color.TRANSPARENT) -> bool:
	return gradient != ArcadeType.TextGradient.NONE and fill_override.a == 0.0


## LabelSettings deste estilo no tamanho `text_size` (px arcade).
## `fill_override` troca o preenchimento por uma cor sólida (alfa 0 = não troca).
func label_settings(text_size: int, fill_override := Color.TRANSPARENT) -> LabelSettings:
	var settings := LabelSettings.new()
	settings.font = font()
	settings.font_size = text_size * ArcadeType.PX
	settings.line_spacing = ArcadeType.SIZE_STEP / 4 * ArcadeType.PX
	if fill_override.a > 0.0:
		settings.font_color = fill_override
	elif uses_gradient():
		# Branco puro marca o preenchimento para o shader pintar o degradê.
		settings.font_color = Color.WHITE
	else:
		settings.font_color = ArcadeType.ink(ink)

	var stroke_px := ArcadeType.scaled(stroke, text_size, size)
	var base_shadow: Vector2i = ArcadeType.SHADOW_OFFSETS[shadow]
	var shadow_px := Vector2i(
		ArcadeType.scaled(base_shadow.x, text_size, size),
		ArcadeType.scaled(base_shadow.y, text_size, size))
	var offsets := ArcadeType.effect_offsets(stroke_px, shadow_px)
	var outline: Array[Vector2i] = offsets.outline
	var drop: Array[Vector2i] = offsets.shadow

	# Contorno e sombra são cópias do texto deslocadas em pixels inteiros:
	# cantos quadrados, sem blur. A cópia de índice 0 é pintada por cima, então
	# o contorno vem primeiro e a sombra depois.
	settings.stacked_shadow_count = outline.size() + drop.size()
	var index := 0
	for offset in outline:
		_set_copy(settings, index, offset, ArcadeType.ink(stroke_ink))
		index += 1
	for offset in drop:
		_set_copy(settings, index, offset, ArcadeType.ink(shadow_ink))
		index += 1
	return settings


## Faixas de cor do degradê para o shader (até 4 faixas).
func gradient_bands() -> Array:
	return ArcadeType.GRADIENTS.get(gradient, [])


func _set_copy(settings: LabelSettings, index: int, offset: Vector2i, color: Color) -> void:
	settings.set_stacked_shadow_offset(index, Vector2(offset * ArcadeType.PX))
	settings.set_stacked_shadow_color(index, color)
	settings.set_stacked_shadow_outline_size(index, 0)
