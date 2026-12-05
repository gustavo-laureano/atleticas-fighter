@tool
extends Control

# Tela de seleção de personagem no estilo fliperama 8-bit/16-bit:
# 1P aparece grande à esquerda, 2P aparece grande à direita (espelhado) e a
# grade de seleção fica no centro, logo abaixo do "VS".

const STAGE_SCENE := "res://ui/stage_selection/stage_selection.tscn"
const MAIN_MENU_SCENE := "res://ui/main_menu/main_menu.tscn"
const SLOT_SCENE := preload("res://ui/character_selection/character_slot.tscn")
const ARCADE_FONT := preload("res://assets/fonts/daydream_3/daydream_3.tres")
# Total de espaços na grade (os que faltarem aparecem como bloqueados "?").
const TOTAL_SLOTS := 8

@export var characters: Array[CharacterData] = []:
	set(value):
		characters = value
		if is_node_ready():
			_build_slots()

# Quem está escolhendo agora: 1 = jogador 1, 2 = jogador 2.
var choosing_player := 1

@onready var grid: GridContainer = %Grid
@onready var title: Label = $Layout/Title
@onready var p1_portrait: TextureRect = %P1Portrait
@onready var p1_name: Label = %P1Name
@onready var p2_portrait: TextureRect = %P2Portrait
@onready var p2_name: Label = %P2Name


func _ready() -> void:
	_build_slots()
	if Engine.is_editor_hint():
		return
	Music.play_menu()
	_update_title()
	if characters.size() > 0 and characters[0] != null:
		_set_side_preview(1, characters[0], false)
	if characters.size() > 1 and characters[1] != null:
		_set_side_preview(2, characters[1], false)
	elif characters.size() > 0 and characters[0] != null:
		_set_side_preview(2, characters[0], false)
	if grid.get_child_count() > 0:
		grid.get_child(0).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event.is_action_pressed("ui_cancel"):
		if choosing_player == 2:
			choosing_player = 1
			_update_title()
		else:
			get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _update_title() -> void:
	title.text = "JOGADOR %d, ESCOLHA!" % choosing_player


func _build_slots() -> void:
	for child in grid.get_children():
		if child.owner == null:
			grid.remove_child(child)
			child.queue_free()

	var added := 0
	for data in characters:
		if data == null:
			continue
		var slot: CharacterSlot = SLOT_SCENE.instantiate()
		slot.setup(data)
		slot.focus_entered.connect(_show_preview.bind(data))
		slot.pressed.connect(_confirm.bind(data))
		grid.add_child(slot)
		added += 1

	# Preenche os espaços restantes da grade com personagens bloqueados ("?").
	for i in maxi(0, TOTAL_SLOTS - added):
		grid.add_child(_make_locked_slot())


# Mesmo tamanho e borda dos cards de personagem (character_slot.tscn), para a
# grade ficar simétrica: todos os quadrados iguais.
func _make_locked_slot() -> PanelContainer:
	var panel := PanelContainer.new()
	var reference: Control = SLOT_SCENE.instantiate()
	panel.custom_minimum_size = reference.custom_minimum_size
	reference.free()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.05, 0.07, 0.85)
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.32, 0.25, 0.28, 0.9)
	panel.add_theme_stylebox_override("panel", style)
	var lbl := Label.new()
	lbl.text = "?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", ARCADE_FONT)
	lbl.add_theme_font_size_override("font_size", 48)
	lbl.add_theme_color_override("font_color", Color(0.45, 0.4, 0.42, 0.9))
	panel.add_child(lbl)
	return panel


func _show_preview(data: CharacterData) -> void:
	_set_side_preview(choosing_player, data, true)


func _set_side_preview(player: int, data: CharacterData, animate: bool) -> void:
	var portrait := p1_portrait if player == 1 else p2_portrait
	var label := p1_name if player == 1 else p2_name
	portrait.texture = data.portrait
	label.text = data.display_name.to_upper()
	if animate:
		portrait.pivot_offset = portrait.size * 0.5
		portrait.scale = Vector2(1.08, 1.08)
		create_tween().tween_property(portrait, "scale", Vector2.ONE, 0.14)


func _confirm(data: CharacterData) -> void:
	GameState.selected_characters[choosing_player - 1] = data
	_set_side_preview(choosing_player, data, true)
	if choosing_player == 1:
		choosing_player = 2
		_update_title()
		return
	get_tree().change_scene_to_file(STAGE_SCENE)
