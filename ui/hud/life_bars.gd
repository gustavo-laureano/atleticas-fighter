extends Control

# Barras de vida no estilo Street Fighter / King of Fighters (referência em
# referencia/life bar.png): rosto e nome de cada lutador nas pontas, barras
# saindo do centro, caixa "KO" no meio e o tempo da luta embaixo dela.
# Barras, molduras e rostos são desenhados aqui no _draw(), então não dependem
# de imagens prontas. Os textos (nome, KO, tempo e ESPECIAL) são ArcadeLabel do
# sistema tipográfico (ui/typography), posicionados em _layout_labels().

signal time_up

const ROUND_TIME := 99

# Estilos de texto (tokens em ui/typography/arcade_type.gd).
const NAME_STYLE := preload("res://ui/typography/styles/player_name.tres")
const TIMER_STYLE := preload("res://ui/typography/styles/numeric.tres")
const LABEL_STYLE := preload("res://ui/typography/styles/label.tres")
const ANNOUNCE_STYLE := preload("res://ui/typography/styles/announce.tres")
const SPECIAL_TEXT := "ESPECIAL"

# Medidas em px da tela (viewport 1920 x 1080).
const MARGIN := Vector2(36, 26)
const FACE_SIZE := 116
const BAR_HEIGHT := 40
const BAR_TOP := 46
const KO_SIZE := Vector2(112, 64)
const BORDER := 4
# Textos: distância do nome até o rosto, largura máxima do nome, distância do
# ESPECIAL até a barra e largura da área do tempo.
const NAME_GAP := 12
const NAME_MAX_WIDTH := 420.0
const SPECIAL_LABEL_GAP := 16
const SPECIAL_LABEL_WIDTH := 300.0
const TIMER_WIDTH := 400.0

const COLOR_OUTLINE := Color("0b0b10")
const COLOR_FRAME := Color("c9ccd6")
const COLOR_EMPTY := Color("3a0f12")
const COLOR_TRAIL := Color("e9c43b")
const COLOR_FILL := Color("2fa844")
const COLOR_FILL_LIGHT := Color("7be36f")
const COLOR_FILL_DARK := Color("1d6b2c")
const COLOR_KO_BORDER := Color("2b6ef0")
const COLOR_KO_BG := Color("101828")

# Barra de especial, embaixo da vida, saindo do lado do rosto.
const SPECIAL_HEIGHT := 16
const SPECIAL_GAP := 14
const SPECIAL_LENGTH := 0.6
const COLOR_SPECIAL_EMPTY := Color("10162e")
const COLOR_SPECIAL := Color("2b6ef0")
const COLOR_SPECIAL_FULL := Color("ffd23a")
const SPECIAL_BLINK_MS := 250

# Recorte automático do rosto (frações da altura do desenho do portrait).
const FACE_BAND := 0.06
const FACE_SIDE := 0.24
const FACE_FORWARD := 0.12

var _names: Array[String] = ["", ""]
var _faces: Array[Texture2D] = [null, null]
# Vida atual (0..1) e a faixa amarela que "segue" a vida depois de um dano.
var _health: Array[float] = [1.0, 1.0]
var _trail: Array[float] = [1.0, 1.0]
var _trail_tweens: Array[Tween] = [null, null]
var _special: Array[float] = [0.0, 0.0]
var _time_left := float(ROUND_TIME)

var _name_labels: Array[ArcadeLabel] = []
var _special_labels: Array[ArcadeLabel] = []
var _ko_label: ArcadeLabel
var _timer_label: ArcadeLabel


func _ready() -> void:
	_ensure_labels()
	resized.connect(_layout_labels)
	_layout_labels()


func setup_player(index: int, data: CharacterData) -> void:
	_names[index] = data.display_name.to_upper()
	_faces[index] = data.face if data.face else _auto_face(data.portrait)
	_ensure_labels()
	_name_labels[index].text = _names[index]
	queue_redraw()


func set_health(current: int, maximum: int, index: int) -> void:
	if maximum <= 0:
		return
	var ratio := clampf(float(current) / maximum, 0.0, 1.0)
	_health[index] = ratio
	if ratio > _trail[index]:
		_trail[index] = ratio
	else:
		# Como nos jogos de luta: o pedaço perdido fica amarelo um instante e
		# depois desce até a vida atual.
		if _trail_tweens[index]:
			_trail_tweens[index].kill()
		var tween := create_tween()
		tween.tween_interval(0.4)
		tween.tween_method(_set_trail.bind(index), _trail[index], ratio, 0.35)
		_trail_tweens[index] = tween
	queue_redraw()


func set_special(current: int, maximum: int, index: int) -> void:
	if maximum <= 0:
		return
	_special[index] = clampf(float(current) / maximum, 0.0, 1.0)
	_ensure_labels()
	_special_labels[index].visible = _special[index] >= 1.0
	queue_redraw()


func _set_trail(value: float, index: int) -> void:
	_trail[index] = value
	queue_redraw()


func _process(delta: float) -> void:
	# Barra cheia pisca: precisa redesenhar todo frame enquanto estiver cheia.
	if _special.has(1.0):
		queue_redraw()
	if _time_left <= 0.0:
		return
	var before := ceili(_time_left)
	_time_left = maxf(_time_left - delta, 0.0)
	if ceili(_time_left) != before:
		_timer_label.text = _timer_text()
	if _time_left == 0.0:
		time_up.emit()


func _draw() -> void:
	for index in 2:
		_draw_side(index)
	_draw_ko_box()


func _draw_side(index: int) -> void:
	var right_side := index == 1
	var face_rect := _face_rect(index)

	# Rosto, com moldura. O do jogador 2 é espelhado para olhar para o centro.
	_draw_frame(face_rect)
	draw_rect(face_rect, Color("23232b"))
	if _faces[index]:
		_draw_face(_faces[index], face_rect, right_side)

	# Barra: vai do rosto até perto da caixa KO. A vida perdida some do lado do
	# centro, como na referência.
	var bar := _bar_rect(index)
	_draw_frame(bar)
	draw_rect(bar, COLOR_EMPTY)
	_draw_fill(bar, _trail[index], right_side, COLOR_TRAIL, COLOR_TRAIL.lightened(0.3), COLOR_TRAIL.darkened(0.3))
	_draw_fill(bar, _health[index], right_side, COLOR_FILL, COLOR_FILL_LIGHT, COLOR_FILL_DARK)
	_draw_special(index, bar, right_side)


# Barra de especial embaixo da vida, mais curta e encostada no lado do rosto.
# Cheia, fica amarela piscando e aparece "ESPECIAL" ao lado dela.
func _draw_special(index: int, life_bar: Rect2, right_side: bool) -> void:
	var bar := _special_rect(life_bar, right_side)
	_draw_frame(bar)
	draw_rect(bar, COLOR_SPECIAL_EMPTY)
	var full := _special[index] >= 1.0
	var base := COLOR_SPECIAL
	if full:
		var blink_on := (Time.get_ticks_msec() / SPECIAL_BLINK_MS) % 2 == 0
		base = COLOR_SPECIAL_FULL if blink_on else Color.WHITE
	_draw_fill(bar, _special[index], right_side, base, base.lightened(0.4), base.darkened(0.3))


# Desenha a foto preenchendo o quadro sem distorcer (corta as sobras do centro
# para fora). `mirrored` espelha para olhar para o outro lado.
func _draw_face(texture: Texture2D, rect: Rect2, mirrored: bool) -> void:
	var tex_size := texture.get_size()
	var side := minf(tex_size.x, tex_size.y)
	var src := Rect2((tex_size.x - side) / 2.0, (tex_size.y - side) / 2.0, side, side)
	if mirrored:
		draw_set_transform(Vector2(rect.end.x, rect.position.y), 0.0, Vector2(-1, 1))
		draw_texture_rect_region(texture, Rect2(Vector2.ZERO, rect.size), src)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(texture, rect, src)


# Preenche `ratio` da barra a partir do lado do rosto, com brilho em cima e
# sombra embaixo (visual pixel art).
func _draw_fill(bar: Rect2, ratio: float, from_right: bool, base: Color, light: Color, dark: Color) -> void:
	if ratio <= 0.0:
		return
	var width := roundf(bar.size.x * ratio)
	var x := bar.end.x - width if from_right else bar.position.x
	draw_rect(Rect2(x, bar.position.y, width, bar.size.y), base)
	draw_rect(Rect2(x, bar.position.y + 4, width, 6), light)
	draw_rect(Rect2(x, bar.end.y - 8, width, 8), dark)


# Contorno escuro + moldura clara em volta de `rect`.
func _draw_frame(rect: Rect2) -> void:
	draw_rect(rect.grow(BORDER * 2), COLOR_OUTLINE)
	draw_rect(rect.grow(BORDER), COLOR_FRAME)


# Caixa do KO (o texto "KO" e o tempo embaixo dela são ArcadeLabel).
func _draw_ko_box() -> void:
	var ko := _ko_rect()
	draw_rect(ko.grow(BORDER * 2), COLOR_OUTLINE)
	draw_rect(ko.grow(BORDER), COLOR_KO_BORDER)
	draw_rect(ko, COLOR_KO_BG)


# --- Geometria (usada pelo _draw() e pelo posicionamento dos textos) ---

func _face_rect(index: int) -> Rect2:
	var face_x := size.x - MARGIN.x - FACE_SIZE if index == 1 else MARGIN.x
	return Rect2(face_x, MARGIN.y, FACE_SIZE, FACE_SIZE)


func _bar_rect(index: int) -> Rect2:
	var center := size.x / 2.0
	var face_rect := _face_rect(index)
	var gap := KO_SIZE.x / 2.0 + 14
	var bar_start := face_rect.end.x + 14 if index == 0 else center + gap
	var bar_end := center - gap if index == 0 else face_rect.position.x - 14
	return Rect2(bar_start, BAR_TOP, bar_end - bar_start, BAR_HEIGHT)


func _special_rect(life_bar: Rect2, right_side: bool) -> Rect2:
	var length := roundf(life_bar.size.x * SPECIAL_LENGTH)
	var x := life_bar.end.x - length if right_side else life_bar.position.x
	return Rect2(x, life_bar.end.y + BORDER * 2 + SPECIAL_GAP, length, SPECIAL_HEIGHT)


func _ko_rect() -> Rect2:
	var center := size.x / 2.0
	return Rect2(center - KO_SIZE.x / 2.0, BAR_TOP + BAR_HEIGHT / 2.0 - KO_SIZE.y / 2.0, KO_SIZE.x, KO_SIZE.y)


# --- Textos ---

func _ensure_labels() -> void:
	if _timer_label:
		return
	for index in 2:
		var side := ArcadeLabel.Side.P1 if index == 0 else ArcadeLabel.Side.P2
		var name_label := _make_label(NAME_STYLE, _names[index])
		name_label.player_side = side
		name_label.fit_width = NAME_MAX_WIDTH
		_name_labels.append(name_label)
		var special_label := _make_label(LABEL_STYLE, SPECIAL_TEXT)
		special_label.player_side = side
		special_label.fill_override = ArcadeType.YELLOW
		special_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		special_label.visible = _special[index] >= 1.0
		_special_labels.append(special_label)
	# "KO" pequeno dentro da caixa; o tempo um passo abaixo do tamanho padrão do
	# estilo numérico para não encostar no ESPECIAL.
	_ko_label = _make_label(ANNOUNCE_STYLE, "KO", ArcadeType.Size.SM)
	_ko_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ko_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_label = _make_label(TIMER_STYLE, _timer_text(), ArcadeType.Size.MD)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_label(style: ArcadeTextStyle, text: String, text_size := 0) -> ArcadeLabel:
	var label := ArcadeLabel.new()
	label.size_override = text_size
	label.text_style = style
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _layout_labels() -> void:
	for index in 2:
		var right_side := index == 1
		var face := _face_rect(index)
		# Nome embaixo do rosto: alinhado à esquerda no P1 e à direita no P2.
		var name_x := face.end.x - NAME_MAX_WIDTH if right_side else face.position.x
		_place(_name_labels[index], Rect2(name_x, face.end.y + NAME_GAP, NAME_MAX_WIDTH, 0))
		# ESPECIAL ao lado da ponta da barra de especial, do lado do centro.
		var bar := _special_rect(_bar_rect(index), right_side)
		var reach := BORDER * 2 + SPECIAL_LABEL_GAP
		var label_x := bar.position.x - reach - SPECIAL_LABEL_WIDTH if right_side else bar.end.x + reach
		_place(_special_labels[index], Rect2(label_x, bar.position.y, SPECIAL_LABEL_WIDTH, bar.size.y))
	var ko := _ko_rect()
	_place(_ko_label, ko)
	var timer_top := ko.end.y + BORDER * 2 + 12
	_place(_timer_label, Rect2(size.x / 2.0 - TIMER_WIDTH / 2.0, timer_top, TIMER_WIDTH, 0))


func _place(label: Control, rect: Rect2) -> void:
	label.position = rect.position
	# reset_size() antes: o Label só cresce sozinho, nunca encolhe.
	label.reset_size()
	label.size = rect.size


func _timer_text() -> String:
	return "%02d" % ceili(_time_left)


# Recorta a cabeça do topo do portrait (o personagem olha para a direita):
# acha o topo do desenho, o centro da faixa de cima e pega um quadrado um
# pouco à frente, onde fica o rosto.
func _auto_face(portrait: Texture2D) -> Texture2D:
	if portrait == null:
		return null
	var image := portrait.get_image()
	if image.is_compressed():
		image.decompress()
	var used := image.get_used_rect()
	var band := maxi(1, roundi(used.size.y * FACE_BAND))
	var min_x := image.get_width()
	var max_x := -1
	for y in range(used.position.y, used.position.y + band):
		for x in range(used.position.x, used.end.x):
			if image.get_pixel(x, y).a >= 0.5:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
	if max_x < 0:
		return portrait
	var side := roundf(used.size.y * FACE_SIDE)
	var center_x := (min_x + max_x) / 2.0 + side * FACE_FORWARD
	var face := AtlasTexture.new()
	face.atlas = portrait
	face.region = Rect2(center_x - side / 2.0, used.position.y, side, side)
	return face
