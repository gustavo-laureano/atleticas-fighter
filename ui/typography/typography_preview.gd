@tool
extends Control

# Vitrine do sistema tipográfico: mostra cada categoria sobre um cenário do
# jogo para conferir contraste e nitidez. Abra typography_preview.tscn e rode
# a cena (F6). Não faz parte do jogo.

const NUMERIC := preload("res://ui/typography/styles/numeric.tres")
const LABEL := preload("res://ui/typography/styles/label.tres")
const PLAYER_NAME := preload("res://ui/typography/styles/player_name.tres")
const ANNOUNCE := preload("res://ui/typography/styles/announce.tres")


func _ready() -> void:
	for child in get_children():
		if child.name != "Background":
			child.queue_free()

	_add(ANNOUNCE, "FIGHT!", Vector2(0, 40), 0, HORIZONTAL_ALIGNMENT_CENTER)
	_add(ANNOUNCE, "READY", Vector2(120, 270), 32, HORIZONTAL_ALIGNMENT_LEFT)
	_add(ANNOUNCE, "KO", Vector2(-120, 270), 32, HORIZONTAL_ALIGNMENT_RIGHT)
	var defeat := _add(ANNOUNCE, "DEFEAT", Vector2(120, 430), 24, HORIZONTAL_ALIGNMENT_LEFT)
	var ice := ANNOUNCE.duplicate() as ArcadeTextStyle
	ice.gradient = ArcadeType.TextGradient.ICE
	defeat.text_style = ice
	_add(ANNOUNCE, "VICTORY", Vector2(-120, 430), 24, HORIZONTAL_ALIGNMENT_RIGHT)

	_add(NUMERIC, "99", Vector2(0, 600), 0, HORIZONTAL_ALIGNMENT_CENTER)
	_add(NUMERIC, "012400", Vector2(120, 620), 16, HORIZONTAL_ALIGNMENT_LEFT)
	var white_score := _add(NUMERIC, "x03", Vector2(-120, 620), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	white_score.fill_override = ArcadeType.WHITE

	var p1 := _add(PLAYER_NAME, "Bravios", Vector2(120, 780), 16, HORIZONTAL_ALIGNMENT_LEFT)
	p1.player_side = ArcadeLabel.Side.P1
	var p2 := _add(PLAYER_NAME, "Crocks", Vector2(-120, 780), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	p2.player_side = ArcadeLabel.Side.P2
	_add(PLAYER_NAME, "Bravios", Vector2(120, 880), 0, HORIZONTAL_ALIGNMENT_LEFT)
	_add(PLAYER_NAME, "Crocks", Vector2(-120, 880), 0, HORIZONTAL_ALIGNMENT_RIGHT)

	_add(LABEL, "Especial", Vector2(120, 960), 0, HORIZONTAL_ALIGNMENT_LEFT)
	var yellow := _add(LABEL, "Especial", Vector2(-120, 960), 0, HORIZONTAL_ALIGNMENT_RIGHT)
	yellow.fill_override = ArcadeType.YELLOW
	_add(LABEL, "Time  Level  Credit 01", Vector2(0, 960), 0, HORIZONTAL_ALIGNMENT_CENTER)


func _add(style: ArcadeTextStyle, text: String, offset: Vector2, text_size: int,
		align: HorizontalAlignment) -> ArcadeLabel:
	var label := ArcadeLabel.new()
	label.text_style = style
	label.size_override = text_size
	label.text = text
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_left = maxf(offset.x, 0.0)
	label.offset_right = minf(offset.x, 0.0)
	label.offset_top = offset.y
	add_child(label)
	return label
