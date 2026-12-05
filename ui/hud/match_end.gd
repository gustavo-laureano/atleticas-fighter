class_name MatchEnd
extends CanvasLayer

# Tela de fim de luta: "PLAYER X WINS!" e, embaixo, dois botões: REVANCHE
# (recomeça a fase com os mesmos personagens) e SELEÇÃO (volta para a tela de
# escolha de personagem). A fase cria o overlay, define `winner` (1 ou 2) e
# chama add_child(). Enquanto ele estiver na tela, o jogo fica pausado.
# Uso (na fase): var end := MatchEnd.new(); end.winner = 1; add_child(end)

const CHARACTER_SELECTION_SCENE := "res://ui/character_selection/character_selection.tscn"
const FONT: Font = preload("res://assets/fonts/daydream_3/daydream_3.tres")
const ANNOUNCE_STYLE := preload("res://ui/typography/styles/announce.tres")
# Larguras máximas (px) dentro da tela 1920 x 1080: o texto diminui até caber.
const TITLE_MAX_WIDTH := 1500.0
const BUTTON_MAX_WIDTH := 1100.0
const MIN_TEXT_SIZE := 18
const DIM_COLOR := Color(0, 0, 0, 0.65)
const TITLE_COLOR := Color(1, 0.8470588, 0.2901961, 1)
const OUTLINE_COLOR := Color.BLACK
const BUTTON_COLOR := Color.WHITE
const FOCUS_COLOR := Color(1, 0.8470588, 0.2901961, 1)
const CURSOR := "▶ "
const BUTTON_SIZE := 56
const OUTLINE_SIZE := 18
const SLAM_TIME := 0.25
const BUTTON_FADE_TIME := 0.3
# Locução "PLAYER X WINS" (índice = vencedor - 1).
const WIN_SOUNDS: Array[AudioStream] = [
	preload("res://audio/player1wins.mp3"),
	preload("res://audio/player2wins.mp3"),
]

var winner := 1

var _buttons: Array[Button] = []
var _labels: Dictionary = {}


func _ready() -> void:
	layer = 90
	# Continua funcionando com a árvore pausada (botões e animações).
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = DIM_COLOR
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 56)
	center.add_child(box)

	var title := _make_title("PLAYER %d WINS!" % winner)
	box.add_child(title)

	var rematch := _make_button("REVANCHE", _on_rematch_pressed)
	var menu := _make_button("TROCAR DE PERSONAGEM", _on_menu_pressed)
	box.add_child(rematch)
	box.add_child(menu)
	_buttons = [rematch, menu]

	_link_focus()
	var voice := AudioStreamPlayer.new()
	voice.stream = WIN_SOUNDS[clampi(winner, 1, 2) - 1]
	add_child(voice)
	voice.play()
	# Animação de entrada: o título "bate" na tela e os botões aparecem depois.
	await get_tree().process_frame
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2.ONE * 2.6
	title.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(title, "scale", Vector2.ONE, SLAM_TIME) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(title, "modulate:a", 1.0, SLAM_TIME * 0.5)
	for button in _buttons:
		button.modulate.a = 0.0
		tween.tween_property(button, "modulate:a", 1.0, BUTTON_FADE_TIME).set_delay(SLAM_TIME)
	await tween.finished
	_buttons[0].grab_focus()


# Título no estilo de anúncio do sistema tipográfico (contorno e sombra do
# estilo), preenchido com TITLE_COLOR. Sem o fill_override, usa o degradê do
# estilo.
func _make_title(text: String) -> Label:
	var label := ArcadeLabel.new()
	label.text_style = ANNOUNCE_STYLE
	label.size_override = ArcadeType.Size.XL
	label.fit_width = TITLE_MAX_WIDTH
	label.fill_override = TITLE_COLOR
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _make_button(text: String, pressed_callback: Callable) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", FONT)
	# Conta o cursor ("▶ ") para o texto não estourar quando o botão fica com foco.
	button.add_theme_font_size_override("font_size", _fit_size(CURSOR + text, BUTTON_MAX_WIDTH, BUTTON_SIZE))
	button.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	button.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, BUTTON_COLOR)
	button.custom_minimum_size = Vector2(560, 0)
	_labels[button] = text
	button.text = text
	button.focus_entered.connect(_on_button_focus_changed.bind(button, true))
	button.focus_exited.connect(_on_button_focus_changed.bind(button, false))
	button.pressed.connect(pressed_callback)
	return button


# Maior tamanho (a partir de `size`, sem passar de max_width) em que `text` cabe.
func _fit_size(text: String, max_width: float, size: int) -> int:
	var fitted := size
	while fitted > MIN_TEXT_SIZE and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > max_width:
		fitted -= 1
	return fitted


func _link_focus() -> void:
	var rematch := _buttons[0]
	var menu := _buttons[1]
	rematch.focus_neighbor_top = rematch.get_path_to(menu)
	rematch.focus_neighbor_bottom = rematch.get_path_to(menu)
	menu.focus_neighbor_top = menu.get_path_to(rematch)
	menu.focus_neighbor_bottom = menu.get_path_to(rematch)


func _on_button_focus_changed(button: Button, focused: bool) -> void:
	button.text = (CURSOR + _labels[button]) if focused else _labels[button]
	var color := FOCUS_COLOR if focused else BUTTON_COLOR
	for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, color)


func _on_rematch_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(CHARACTER_SELECTION_SCENE)
