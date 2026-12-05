class_name FightIntro
extends CanvasLayer

# Anúncio do início da luta: toca o áudio FIGHT e mostra "FIGHT!" no estilo de
# anúncio do sistema tipográfico (ui/typography/styles/announce.tres: degradê
# branco/amarelo/laranja, contorno e sombra pretos). O texto "bate" na tela
# (cresce além do tamanho, assenta), com flash branco e tremida, e depois some.
# Uso (na fase): add_child(FightIntro.new())

const SOUND: AudioStream = preload("res://FIGHT_vorbis.ogg")
const ANNOUNCE_STYLE := preload("res://ui/typography/styles/announce.tres")
const TEXT := "FIGHT!"
# Largura máxima do texto (px da tela 1920 x 1080).
const MAX_WIDTH := 1700.0
# Tempos (segundos).
const SLAM_TIME := 0.22
const HOLD_TIME := 0.7
const FADE_TIME := 0.3
const SHAKE_TIME := 0.3
const SHAKE_STRENGTH := 14.0

var _label: Label
var _shake_left := 0.0


func _ready() -> void:
	layer = 100

	# Flash branco rápido no impacto.
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(1, 1, 1, 0.7)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)

	_label = _make_label()
	add_child(_label)

	var player := AudioStreamPlayer.new()
	player.stream = SOUND
	add_child(player)
	player.play()

	await get_tree().process_frame
	_label.pivot_offset = _label.size / 2.0
	_label.scale = Vector2.ONE * 2.6
	_label.modulate.a = 0.0
	_label.rotation_degrees = -4.0
	_shake_left = SHAKE_TIME

	var tween := create_tween().set_parallel()
	tween.tween_property(flash, "color:a", 0.0, 0.25)
	# Entra grande e "bate" no tamanho normal, com um repique.
	var slam := tween.tween_property(_label, "scale", Vector2.ONE, SLAM_TIME)
	slam.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(_label, "modulate:a", 1.0, SLAM_TIME * 0.5)
	tween.tween_property(_label, "rotation_degrees", 0.0, SLAM_TIME)
	tween.tween_property(_label, "modulate:a", 0.0, FADE_TIME).set_delay(SLAM_TIME + HOLD_TIME)
	await tween.finished
	if player.playing:
		await player.finished
	queue_free()


func _process(delta: float) -> void:
	# Tremida do texto logo depois do impacto.
	if _shake_left > 0.0 and is_instance_valid(_label):
		_shake_left -= delta
		var amount := SHAKE_STRENGTH * clampf(_shake_left / SHAKE_TIME, 0.0, 1.0)
		_label.position = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
	elif is_instance_valid(_label):
		_label.position = Vector2.ZERO


func _make_label() -> ArcadeLabel:
	var label := ArcadeLabel.new()
	label.text_style = ANNOUNCE_STYLE
	label.fit_width = MAX_WIDTH
	label.text = TEXT
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
