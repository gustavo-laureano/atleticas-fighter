@tool
class_name ArcadeLabel
extends Label

## Label com um estilo arcade (ArcadeTextStyle). Use no lugar de um Label
## comum: escolha o `text_style` e mude `text` normalmente. Fonte, tamanho,
## contorno, sombra e degradê vêm do estilo; não edite o label_settings
## direto (ele é gerado a partir do estilo).
##
## Exemplo em código:
##     var timer := ArcadeLabel.new()
##     timer.text_style = preload("res://ui/typography/styles/numeric.tres")
##     timer.text = "99"

enum Side { NONE, P1, P2 }

const SHADER := preload("res://ui/typography/arcade_text.gdshader")

@export var text_style: ArcadeTextStyle:
	set(value):
		if text_style and text_style.changed.is_connected(_restyle):
			text_style.changed.disconnect(_restyle)
		text_style = value
		if text_style and not text_style.changed.is_connected(_restyle):
			text_style.changed.connect(_restyle)
		_restyle()

## Tamanho fora do padrão do estilo (px arcade). O contorno e a sombra
## acompanham o tamanho.
@export_enum("Do estilo:0", "SM:8", "MD:16", "LG:24", "XL:32", "XXL:48") var size_override := 0:
	set(value):
		size_override = value
		_restyle()

## Cor sólida no lugar do preenchimento do estilo (alfa 0 = usa o estilo).
@export var fill_override := Color(0, 0, 0, 0):
	set(value):
		fill_override = value
		_restyle()

## P1 alinha à esquerda, P2 à direita.
@export var player_side := Side.NONE:
	set(value):
		player_side = value
		_apply_side()

## Largura máxima do texto (px da tela). Se não couber, o tamanho desce de
## 8 em 8 px arcade (mantém a grade) até caber ou chegar no mínimo (SM).
@export var fit_width := 0.0:
	set(value):
		fit_width = value
		_restyle()

var _text_size := 0
var _styled_text := ""


func _ready() -> void:
	_restyle()


func _notification(what: int) -> void:
	# O label_settings e o material são gerados: não vão para o .tscn.
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		label_settings = null
		material = null
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_restyle()


func _draw() -> void:
	if text_style == null:
		return
	if text != _styled_text:
		_styled_text = text
		if _fitted_size() != _text_size:
			_restyle()
			return
	_update_gradient()


func _restyle() -> void:
	if text_style == null:
		return
	uppercase = text_style.uppercase
	_apply_side()
	_styled_text = text
	_text_size = _fitted_size()
	label_settings = text_style.label_settings(_text_size, fill_override)
	if text_style.uses_gradient(fill_override):
		var shader_material := material as ShaderMaterial
		if shader_material == null or shader_material.shader != SHADER:
			shader_material = ShaderMaterial.new()
			shader_material.shader = SHADER
			material = shader_material
		_set_bands(shader_material, text_style.gradient_bands())
	elif material is ShaderMaterial and (material as ShaderMaterial).shader == SHADER:
		material = null
	queue_redraw()


func _apply_side() -> void:
	match player_side:
		Side.P1:
			horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		Side.P2:
			horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _fitted_size() -> int:
	var base: int = size_override if size_override > 0 else text_style.size
	if fit_width <= 0.0 or text.is_empty():
		return base
	var shown := text.to_upper() if uppercase else text
	var font := text_style.font()
	var fitted := base
	while fitted > ArcadeType.Size.SM \
			and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted * ArcadeType.PX).x > fit_width:
		fitted -= ArcadeType.SIZE_STEP
	return fitted


func _set_bands(shader_material: ShaderMaterial, bands: Array) -> void:
	var ends := Vector3.ONE
	for i in 4:
		var band: Array = bands[mini(i, bands.size() - 1)]
		shader_material.set_shader_parameter("band_%d" % i, band[0])
		if i < 3:
			ends[i] = band[1] if i < bands.size() - 1 else 1.0
	shader_material.set_shader_parameter("band_ends", ends)


# Diz ao shader onde estão as maiúsculas, em px locais, para o degradê
# acompanhar o texto em qualquer alinhamento.
func _update_gradient() -> void:
	var shader_material := material as ShaderMaterial
	if shader_material == null or shader_material.shader != SHADER or text.is_empty():
		return
	var font_size := label_settings.font_size
	var line_box := get_character_bounds(0)
	var baseline := line_box.position.y + label_settings.font.get_ascent(font_size)
	var caps := ArcadeType.caps(text_style.family)
	shader_material.set_shader_parameter("cap_top", baseline - caps.x * font_size)
	shader_material.set_shader_parameter("cap_height", (caps.x - caps.y) * font_size)
	# Todas as fontes do sistema têm grade de 8: 1 pixel da fonte = tamanho / 8.
	shader_material.set_shader_parameter("row_height", font_size / float(ArcadeType.SIZE_STEP))
	var stride := 0.0
	if get_line_count() > 1:
		stride = get_line_height() + label_settings.line_spacing
	shader_material.set_shader_parameter("line_stride", stride)
