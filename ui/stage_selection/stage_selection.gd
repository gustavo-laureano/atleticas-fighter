extends Control

# Tela de escolha de mapa com carrossel infinito (vai para esquerda/direita
# sem fim, sempre destacando o mapa central e mostrando os vizinhos nas laterais).

const CHARACTER_SELECT_SCENE := "res://ui/character_selection/character_selection.tscn"
const STAGES := [
	{
		"name": "PORTARIA",
		"scene": "res://stages/stage_01/stage_01.tscn",
		"preview": preload("res://stages/stage_01/uemg1.png"),
	},
	{
		"name": "CAMINHO PARA O BLOCO 5",
		"scene": "res://stages/stage_02/stage_02.tscn",
		"preview": preload("res://stages/stage_02/uemg3.png"),
	},
	{
		"name": "ARENA",
		"scene": "res://stages/stage_03/stage_03.tscn",
		"preview": preload("res://stages/stage_03/arena.png"),
	},
	{
		"name": "BLOCO 4 - PAISAGEM",
		"scene": "res://stages/stage_04/stage_04.tscn",
		"preview": preload("res://stages/stage_04/bloco_4_paisagem.png"),
	},
	{
		"name": "BLOCO 5 - FACHADA",
		"scene": "res://stages/stage_05/stage_05.tscn",
		"preview": preload("res://stages/stage_05/bloco_5_fachada.png"),
	},
	{
		"name": "BLOCO 5 - PAISAGEM",
		"scene": "res://stages/stage_06/stage_06.tscn",
		"preview": preload("res://stages/stage_06/bloco_5_paisagem.png"),
	},
	{
		"name": "BLOCO ADMINISTRATIVO",
		"scene": "res://stages/stage_07/stage_07.tscn",
		"preview": preload("res://stages/stage_07/bloco_administrativo.png"),
	},
	{
		"name": "COLISEU",
		"scene": "res://stages/stage_08/stage_08.tscn",
		"preview": preload("res://stages/stage_08/coliseu.png"),
	},
	{
		"name": "QUADRA",
		"scene": "res://stages/stage_09/stage_09.tscn",
		"preview": preload("res://stages/stage_09/quadra.png"),
	},
	{
		"name": "RECANTO",
		"scene": "res://stages/stage_10/stage_10.tscn",
		"preview": preload("res://stages/stage_10/recanto.png"),
	},
]

var current_index := 0

@onready var prev_card: TextureRect = %PrevCard
@onready var center_card: TextureRect = %CenterCard
@onready var next_card: TextureRect = %NextCard
@onready var stage_name_label: Label = %StageName


func _ready() -> void:
	_refresh_carousel(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right"):
		_step(1)
	elif event.is_action_pressed("ui_left"):
		_step(-1)
	elif event.is_action_pressed("ui_accept"):
		get_tree().change_scene_to_file(STAGES[current_index].scene)
	elif event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(CHARACTER_SELECT_SCENE)


func _step(dir: int) -> void:
	current_index = posmod(current_index + dir, STAGES.size())
	_refresh_carousel(true)


func _refresh_carousel(animate: bool) -> void:
	var count := STAGES.size()
	var prev_idx := posmod(current_index - 1, count)
	var next_idx := posmod(current_index + 1, count)

	prev_card.texture = STAGES[prev_idx].preview
	center_card.texture = STAGES[current_index].preview
	next_card.texture = STAGES[next_idx].preview
	stage_name_label.text = STAGES[current_index].name

	if animate:
		center_card.pivot_offset = center_card.size * 0.5
		center_card.scale = Vector2(1.08, 1.08)
		create_tween().tween_property(center_card, "scale", Vector2.ONE, 0.14)
