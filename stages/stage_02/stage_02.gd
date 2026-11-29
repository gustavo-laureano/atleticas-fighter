extends Node2D

# Cria os dois lutadores escolhidos na tela de seleção: o jogador 1 no
# PlayerSpawn e o jogador 2 no Player2Spawn, e mostra o rosto, o nome e a vida
# de cada um na HUD. Se a fase for aberta direto no editor (F6), usa o
# default_character nos dois.

# Quando um lutador morre, espera DEATH_DELAY (para a animação de morte aparecer)
# e mostra a tela de fim de luta (MatchEnd: "PLAYER X WINS!", revanche ou seleção).
const DEATH_DELAY := 1.5

@export var default_character: CharacterData

@onready var spawns: Array[Marker2D] = [$PlayerSpawn, $Player2Spawn]
@onready var hud: CanvasLayer = $CanvasLayer
@onready var background: Sprite2D = $Sprite2D

var _left_wall: CollisionShape2D
var _right_wall: CollisionShape2D
var _match_over := false


func _ready() -> void:
	_create_screen_walls()
	_fit_background()
	get_viewport().size_changed.connect(_fit_background)

	for i in 2:
		var data: CharacterData = GameState.selected_characters[i]
		if data == null:
			data = default_character
		hud.setup_player(i, data)

		var player: Fighter = data.scene.instantiate()
		player.name = "Player%d" % (i + 1)
		player.player_id = i + 1
		player.position = spawns[i].position
		# Conecta antes do add_child para a HUD receber a vida inicial emitida no _ready do Fighter.
		player.health_changed.connect(hud.set_health.bind(i))
		player.special_changed.connect(hud.set_special.bind(i))
		player.died.connect(_on_fighter_died.bind(i))
		add_child(player)
		# O jogador 2 começa olhando para o jogador 1.
		player.sprite.flip_h = player.player_id == 2

	# Começa a luta: toca o áudio FIGHT e mostra "FIGHT!" na tela.
	# A música da luta entra quando o FIGHT termina.
	var intro := FightIntro.new()
	intro.tree_exited.connect(Music.play_fight)
	add_child(intro)


# `loser` é o índice do lutador que morreu (0 = jogador 1). Quem sobrou venceu.
func _on_fighter_died(loser: int) -> void:
	if _match_over:
		return
	_match_over = true
	await get_tree().create_timer(DEATH_DELAY).timeout
	var match_end := MatchEnd.new()
	match_end.winner = 2 - loser
	add_child(match_end)


# Cria paredes invisíveis nas bordas esquerda e direita da tela.
func _create_screen_walls() -> void:
	var walls := StaticBody2D.new()
	walls.name = "ScreenWalls"
	add_child(walls)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(100.0, 4000.0)
	_left_wall = CollisionShape2D.new()
	_left_wall.shape = shape
	walls.add_child(_left_wall)
	_right_wall = CollisionShape2D.new()
	_right_wall.shape = shape
	walls.add_child(_right_wall)


# Ajusta o fundo para cobrir 100% da tela em qualquer proporção/janela (sem faixa cinza)
# e posiciona as paredes invisíveis exatamente nas bordas da tela.
func _fit_background() -> void:
	var vp := get_viewport_rect().size
	if _left_wall != null:
		_left_wall.position = Vector2(-50.0, vp.y * 0.5)
	if _right_wall != null:
		_right_wall.position = Vector2(vp.x + 50.0, vp.y * 0.5)
	if background == null or background.texture == null:
		return
	var tex := background.texture.get_size()
	var s := maxf(vp.x / tex.x, vp.y / tex.y)
	background.position = vp * 0.5
	background.scale = Vector2(s, s)
