class_name Fighter
extends CharacterBody2D

# Padrão de tamanho de TODOS os lutadores. Cada personagem pode ter sprites de
# qualquer resolução: o Fighter escala o AnimatedSprite2D para que o frame de
# referência ("idle") fique com BODY_HEIGHT px de altura na tela e, a cada
# frame, encosta o fundo do desenho na origem do nó (os pés no chão).
# Por isso a cena do personagem deve ter o nó raiz com scale 1 e todos os
# frames com a mesma largura e o corpo centralizado nela (ver README).
#
# Existem três "caixas" de colisão:
# - CollisionShape2D (retângulo): corpo físico, para andar, pular e limitar
#   quanto um lutador entra no outro. A largura é a do desenho do idle (até a
#   ponta do punho, nos dois lados) reduzida por MAX_OVERLAP: com 0.5, os
#   desenhos podem se sobrepor até metade dessa largura, e não mais que isso.
#   Não muda a cada frame de propósito, para o chão e o empurrão não
#   "tremerem". Se não existir na cena, é criado aqui.
# - Hurtbox (Area2D criada aqui): onde o lutador APANHA. Segue o desenho do
#   frame atual, pixel a pixel (ver SpriteShapes).
# - AttackBox (Area2D criada aqui): onde o golpe ACERTA. É a parte do desenho
#   que fica na frente do corpo, e só existe enquanto _is_attack_frame() for true.
# Para ver tudo isso no jogo: Depurar > Formas de Colisão Visíveis.

signal health_changed(current: int, maximum: int)
signal special_changed(current: int, maximum: int)
signal died

# Altura do lutador na tela (1080 px de tela). HITBOX_SIZE é o corpo físico e
# deve acompanhar: ~64% do BODY_HEIGHT de altura, 30% de largura.
const BODY_HEIGHT := 480.0
const HITBOX_SIZE := Vector2(144, 307)
# Altura TOTAL dos dois pulos: a de passar por cima de um lutador (BODY_HEIGHT)
# com 20 px de folga. O 2º pulo sai com AIR_JUMP_FACTOR (0.6) da velocidade do
# 1º e sobe ~36% da altura dele, então o 1º sobe ~368 px:
# JUMP_VELOCITY = -sqrt(2 * 980 * GRAVITY_SCALE * 368) ~= -1139 (gravidade padrão do Godot 2D).
const JUMP_HEIGHT := BODY_HEIGHT + 20.0
# Recuo defendendo: nos primeiros BLOCK_SLOW_TIME segundos segurando para trás
# o lutador anda devagar (BLOCK_WALK_SPEED px/s); depois volta à velocidade normal.
const BLOCK_WALK_SPEED := 110.0
const BLOCK_SLOW_TIME := 0.25
var _back_block_started_ms := -1
# Gravidade dos lutadores (multiplica a do projeto). Maior = pulo mais rápido,
# menos "flutuando". O pulo precisa subir mais que BODY_HEIGHT para passar por
# cima do outro.
const GRAVITY_SCALE := 1.8
# O segundo pulo (no ar) usa essa fração da força do primeiro, para os dois
# juntos não levarem o lutador para fora da tela.
const AIR_JUMP_FACTOR := 0.6
const REFERENCE_ANIMATION := &"idle"
# A AttackBox só considera o desenho a partir dessa distância do centro do
# corpo, na direção para onde o lutador olha (punho, pé, etc.).
const ATTACK_FRONT_X := HITBOX_SIZE.x / 2.0
# Duração de TODO golpe (soco em pé, ataque agachado...), em segundos, não
# importa quantos frames a animação tenha: os frames dividem esse tempo.
const ATTACK_DURATION := 0.18
# Recuperação (como no Street Fighter): depois de um golpe o lutador fica
# parado na pose, sem atacar nem andar, e apertar ataque nesse tempo não faz
# nada. É o que impede ficar apertando sem parar. Encadear o próximo golpe
# DURANTE o atual (combo) continua valendo.
# Street Fighter: golpe leve inteiro = ~0,2 a 0,25 s. Ajuste entre 0.08 e 0.12.
const ATTACK_RECOVERY := 0.10
# Recuperação maior depois do último golpe de um combo completo (não cancela).
const COMBO_RECOVERY := 0.30
# Depois desse tempo de recuperação (a partir do fim do golpe, ou seja, depois
# do frame de impacto) andar ou pular CANCELA o resto dela. Tem que ser menor
# que ATTACK_RECOVERY; 0 = cancela já no fim do golpe, igual a ATTACK_RECOVERY =
# nunca cancela.
const RECOVERY_CANCEL_AFTER := 0.04
# Buffer de ataque: um clique até esse tempo antes de o lutador ficar livre
# fica guardado e sai sozinho assim que der (SF5: ~3 frames normal, 6 especial;
# 0.1 s = 6 frames). Muito baixo "perde" o botão, muito alto enfileira golpes.
const ATTACK_BUFFER := 0.10
# Janela depois do início do golpe em que ainda dá para virar para o lado que
# está sendo segurado (bater para trás sem travar).
const ATTACK_TURN_WINDOW := 0.05
# Tempo do avanço no início do golpe (a distância é por golpe, em cada lutador).
const LUNGE_TIME := 0.06
# Andar: tempo para chegar na velocidade máxima e para parar. 0 = instantâneo.
const WALK_ACCEL_TIME := 0.06
const WALK_DECEL_TIME := 0.05
# Pulo: um apertar de pulo até esse tempo antes de poder pular fica guardado.
const JUMP_BUFFER := 0.10
# Pulo de altura variável: soltar o botão com o lutador subindo limita a
# velocidade de subida a essa fração da do pulo (1.0 = altura fixa; 0.5 = o
# pulo mais curto tem ~1/4 da altura).
const JUMP_CUT := 0.5
# Agachar e levantar: depois de trocar de postura, ela fica travada por esse
# tempo. Apertar e soltar rápido não faz o lutador ficar subindo e descendo.
const CROUCH_LOCK := 0.25
# Quanto um lutador pode entrar no outro, em fração da largura do desenho.
# 0 = só se encostam, 0.5 = até metade, 1 = atravessa.
const MAX_OVERLAP := 0.5
# Camada de física 3 ("hurtbox" em Projeto > Configurações > Nomes de Camadas).
const HURTBOX_LAYER := 1 << 2
# Barra de especial (Super Gauge, como no Street Fighter): começa vazia, enche
# ao acertar golpes e ao apanhar, e o especial só sai com ela cheia.
# Corpos: um lutador no ar atravessa o outro (para pular por cima). Quando os
# dois voltam ao chão ainda sobrepostos, são empurrados para os lados nessa
# velocidade (px/s) até se separarem.
const PASS_PUSH_SPEED := 450.0
const SPECIAL_MAX := 100
const SPECIAL_GAIN_ON_HIT := 15
const SPECIAL_GAIN_ON_DAMAGE := 10
const SPECIAL_GAIN_ON_BLOCK := 5
# Defesa (block): reduz o dano recebido (chip damage), evita a pose de dano
# ("hurt") e empurra levemente quem defendeu (blockstun).
const BLOCK_DAMAGE_FACTOR := 0.2
const BLOCK_KNOCKBACK_FACTOR := 0.4
const BLOCK_PUSHBACK := 250.0
const BLOCK_STUN_TIME := 0.14
# Quanto tempo a pose de aterrissagem ("land") aparece ao tocar o chão.
# Quanto tempo a pose de dano ("hurt") fica na tela ao apanhar.
const HURT_TIME := 0.25
# Empurrão (knockback) de quem apanha de um golpe forte, como o especial: sai
# na velocidade pedida (px/s) e perde força até parar em KNOCKBACK_TIME.
const KNOCKBACK_TIME := 0.3
const LAND_MS := 120
# Golpe baixo (agachado) que acerta sem defesa LEVANTA quem apanhou, e ele fica
# em pé por esse tempo (s). Assim dois lutadores agachados trocando golpes não
# travam um ao outro: quem apanha sai da postura agachada.
const LOW_HIT_STAND_TIME := 0.35
# A cada LOW_STREAK_HITS golpes baixos seguidos que acertam (um até
# LOW_STREAK_WINDOW s depois do outro), o último arremessa quem apanhou,
# igual ao último golpe do combo em pé.
const LOW_STREAK_HITS := 3
const LOW_STREAK_WINDOW := 1.2
# Arremesso (ragdoll) do último golpe do combo: quem apanha (sem defender) é
# jogado para trás em arco (pose "hurt", inclinando para trás), e ao tocar o
# chão fica caído no 2º frame da animação "die" (KNOCKDOWN_FRAME): quica uma
# vez, fica no chão KNOCKDOWN_TIME e levanta (pose "hurt") em GETUP_TIME.
# Sem esse frame, o desenho gira até deitar (90 graus). Fica sem controle e
# invencível do arremesso até levantar (sem "juggle" infinito).
# LAUNCH_VELOCITY: x = para trás (px/s), y = para cima (negativo).
# Com a gravidade dos lutadores voa ~0,75 s e ~400 px antes do quique.
const LAUNCH_VELOCITY := Vector2(550.0, -650.0)
const LAUNCH_BOUNCE := -260.0           # impulso para cima do quique
const LAUNCH_BOUNCE_X_FACTOR := 0.5     # quanto da velocidade para trás sobra no quique
const LAUNCH_SPIN_SPEED := 4.0          # rad/s girando no ar
const LAUNCH_AIR_TILT := deg_to_rad(35.0)  # inclinação máxima no ar (com o frame caído)
const KNOCKDOWN_ANIMATION := &"die"
const KNOCKDOWN_FRAME := 1              # 2º frame do die
const LAUNCH_GROUND_FRICTION := 2000.0  # px/s² deslizando deitado
const KNOCKDOWN_TIME := 0.5
const GETUP_TIME := 0.2
# Altura (px, a partir do pé) do meio do corpo deitado, quando não há o
# frame caído e o desenho é girado 90 graus.
const LYING_HEIGHT := 90.0

# Aura branca durante o especial (objects/bola_basquete/aura_especial.png,
# gerada por tools/gerar_aura.py). Quadro 128x160 de pixel-art, ampliado.
const AURA_TEXTURE := preload("res://objects/bola_basquete/aura_especial.png")
const AURA_FRAME := Vector2i(128, 160)
# Em relação ao sprite do personagem (que é ampliado até BODY_HEIGHT).
const AURA_SCALE := 3.0
const AURA_CENTER := Vector2(0, -155)  # centro do corpo, a partir do pe
const AURA_FPS := 18.0

@export var max_health: int = 100
@export var attack_damage: int = 4
# Qual jogador controla este lutador. Define o prefixo das ações de input
# (Projeto > Configurações > Mapa de Entrada): o jogador 1 usa "p1_jump",
# "p1_attack"... e o jogador 2 usa "p2_jump", "p2_attack"...
@export_range(1, 2) var player_id: int = 1

var current_health: int = 0
var current_special: int = 0

var _hurtbox := Area2D.new()
var _attack_box := Area2D.new()
var _hurtbox_nodes: Array[CollisionShape2D] = []
var _attack_box_nodes: Array[CollisionShape2D] = []
# Formas já calculadas por [textura, lado]: { "body": [...], "attack": [...] }.
var _shape_cache: Dictionary = {}
# [textura, lado, atacando] mostrado agora; evita refazer as formas sem necessidade.
var _current_boxes: Array = []
# Quem já levou dano do golpe atual (um golpe acerta cada alvo uma vez só).
var _already_hit: Array[Fighter] = []
# Dano do golpe atual (definido em begin_attack).
var _attack_damage_now := 0
# Golpe baixo (o do agachado) também acerta quem está agachado; os golpes em
# pé passam por cima dele.
var _attack_is_low := false
# Empurrão (px/s) do golpe atual; 0 = não empurra.
var _attack_knockback := 0.0
# Área desenhada de cada textura (Rect2), em px da textura.
var _drawn_rects: Dictionary = {}
# Até quando (Time.get_ticks_msec) o lutador está em recuperação.
var _recovery_until_ms := 0
var _recovery_started_ms := 0
var _recovery_cancelable := true
# Quando o golpe atual começou (para a janela de virar) e até quando o clique
# guardado e o pulo guardado valem.
var _attack_started_ms := 0
var _attack_buffer_until_ms := 0
var _jump_buffer_until_ms := 0
# Avanço do golpe: velocidade (px/s, sempre positiva) e até quando dura.
var _lunge_speed := 0.0
var _lunge_until_ms := 0
# Postura atual (agachado ou não) e até quando ela está travada.
var _crouching := false
var _crouch_locked_until_ms := 0
var _blocking := false
var _blockstun_until_ms := 0
var _was_on_floor := true
var _land_until_ms := 0
var _aura: AnimatedSprite2D
# Até quando a pose de dano ("hurt") aparece, se o lutador tiver essa animação.
var _hurt_until_ms := 0
# Empurrão em andamento: velocidade inicial (com sinal) e até quando.
var _knockback_speed := 0.0
var _knockback_until_ms := 0
# O golpe atual arremessa quem apanha (último golpe do combo).
var _attack_launches := false
# Sequência de golpes baixos que acertaram: quantos e quando foi o último.
var _low_streak := 0
var _low_streak_last_ms := 0
# Arremesso (ragdoll) em andamento. Ver launch().
enum LaunchPhase { NONE, AIR, BOUNCE, DOWN, GETUP }
var _launch_phase := LaunchPhase.NONE
var _launch_dir := 0.0
var _launch_timer := 0.0
var _tilt := 0.0
var _sprite_base_position := Vector2.ZERO

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: CollisionShape2D = get_node_or_null("CollisionShape2D")


func _ready() -> void:
	add_to_group("fighters")
	_apply_standard_size()
	_sprite_base_position = sprite.position
	_create_boxes()
	current_health = max_health
	health_changed.emit(current_health, max_health)
	special_changed.emit(current_special, SPECIAL_MAX)


# Roda todo frame em todos os lutadores (as subclasses usam só _physics_process).
func _process(delta: float) -> void:
	_update_pass_through(delta)
	_update_boxes()
	if _is_attack_frame() and current_health > 0 and not is_launched():
		_check_hits()


# Nome da ação de input deste jogador. Ex.: action("jump") -> "p2_jump".
func action(action_name: String) -> String:
	return "p%d_%s" % [player_id, action_name]


func take_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0 or is_launched():
		return
	if is_blocking():
		var chip := maxi(1, roundi(amount * BLOCK_DAMAGE_FACTOR))
		_set_health(current_health - chip)
		gain_special(SPECIAL_GAIN_ON_BLOCK)
		# Pisca azul claro para mostrar que defendeu o golpe.
		sprite.modulate = Color(0.55, 0.85, 1.0)
		create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.15)
		if current_health > 0:
			_blockstun_until_ms = Time.get_ticks_msec() + roundi(BLOCK_STUN_TIME * 1000.0)
		return
	_set_health(current_health - amount)
	gain_special(SPECIAL_GAIN_ON_DAMAGE)
	# Pisca vermelho para mostrar que apanhou.
	sprite.modulate = Color(1, 0.4, 0.4)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.2)
	if current_health > 0:
		_hurt_until_ms = Time.get_ticks_msec() + roundi(HURT_TIME * 1000.0)


func heal(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	_set_health(current_health + amount)


func gain_special(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	_set_special(current_special + amount)


func is_special_ready() -> bool:
	return current_special >= SPECIAL_MAX


# Gasta a barra inteira. Retorna false (e não gasta) se ela não estava cheia.
func spend_special() -> bool:
	if not is_special_ready():
		return false
	_set_special(0)
	return true


func die() -> void:
	hide_aura(true)
	died.emit()
	# Para de ler os controles (o _physics_process da subclasse), mas o corpo
	# continua sob gravidade: quem morre no ar cai até o chão.
	set_physics_process(false)
	get_tree().physics_frame.connect(_fall_while_dead)


func _fall_while_dead() -> void:
	velocity.x = move_toward(velocity.x, 0, 20.0)
	if not is_on_floor():
		apply_gravity(get_physics_process_delta_time())
	move_and_slide()


# Subclasses: retorne true enquanto o frame atual for um golpe.
func _is_attack_frame() -> bool:
	return false


# Subclasses: chame no início de cada golpe, para ele poder acertar de novo.
# `damage` < 0 usa o attack_damage do lutador.
# `launches`: o golpe arremessa quem apanha (ver launch()).
func begin_attack(damage := -1, low := false, knockback := 0.0, launches := false) -> void:
	_attack_is_low = low
	_attack_knockback = knockback
	_attack_launches = launches
	_already_hit.clear()
	_attack_started_ms = Time.get_ticks_msec()
	_attack_damage_now = attack_damage if damage < 0 else damage


# Toca um golpe que dura `duration` segundos e, no fim, entra em recuperação
# (ATTACK_RECOVERY). `frames` escolhe quais frames da animação mostrar;
# vazio = todos. `damage` < 0 usa o attack_damage. Use com await.
# O tempo é dividido pela "Duração" relativa de cada frame no SpriteFrames:
# um frame com 2.0 fica o dobro do tempo de um com 1.0.
# Um golpe interrompido (morte ou arremesso) retorna antes do fim.
func play_attack(animation: StringName, frames: Array[int] = [], duration := ATTACK_DURATION, damage := -1, low := false, launches := false) -> void:
	var shown: Array[int] = frames.duplicate()
	if shown.is_empty():
		shown.assign(range(sprite.sprite_frames.get_frame_count(animation)))
	var total_weight := 0.0
	for frame in shown:
		total_weight += sprite.sprite_frames.get_frame_duration(animation, frame)
	# Morto não golpeia: um combo em andamento não pode trocar a animação de morte.
	if current_health <= 0 or is_launched():
		return
	begin_attack(damage, low, 0.0, launches)
	sprite.play(animation)
	sprite.pause()
	for frame in shown:
		if current_health <= 0 or is_launched():
			return
		sprite.frame = frame
		var weight := sprite.sprite_frames.get_frame_duration(animation, frame)
		await get_tree().create_timer(duration * weight / total_weight).timeout
	start_recovery(ATTACK_RECOVERY)


# Deixa o lutador em recuperação por `seconds` (nunca encurta uma já em andamento).
# `cancelable`: se andar/pular pode cortar o fim dela (ver RECOVERY_CANCEL_AFTER).
func start_recovery(seconds: float, cancelable := true) -> void:
	# Arremessado não acumula recuperação: ao levantar já está livre.
	if is_launched():
		return
	var now := Time.get_ticks_msec()
	var until := now + roundi(seconds * 1000.0)
	if until > _recovery_until_ms:
		_recovery_until_ms = until
		_recovery_started_ms = now
		_recovery_cancelable = cancelable


func is_recovering() -> bool:
	return Time.get_ticks_msec() < _recovery_until_ms


# true quando o movimento já pode cortar a recuperação (depois do impacto).
func can_cancel_recovery() -> bool:
	return is_recovering() and _recovery_cancelable \
		and Time.get_ticks_msec() - _recovery_started_ms >= roundi(RECOVERY_CANCEL_AFTER * 1000.0)


func cancel_recovery() -> void:
	_recovery_until_ms = 0
	_lunge_until_ms = 0
	velocity.x = 0.0


# Guarda um clique de ataque feito na hora errada (recuperação ou golpe que não
# é de combo). Use consume_buffered_attack() quando o lutador estiver livre.
func buffer_attack() -> void:
	_attack_buffer_until_ms = Time.get_ticks_msec() + roundi(ATTACK_BUFFER * 1000.0)


func consume_buffered_attack() -> bool:
	if Time.get_ticks_msec() < _attack_buffer_until_ms:
		_attack_buffer_until_ms = 0
		return true
	return false


# true no começo do golpe: ainda dá para virar para onde o jogador segura.
func can_turn_now() -> bool:
	return Time.get_ticks_msec() - _attack_started_ms <= roundi(ATTACK_TURN_WINDOW * 1000.0)


# Jogo de luta: o lutador sempre olha para o adversário. O direcional só move
# (para trás = recua defendendo, ver is_holding_back). Morto ou arremessado não vira.
func face_opponent() -> void:
	if current_health > 0 and not is_launched():
		face_direction(opponent_side())


# Vira o desenho para o lado de `direction` (-1/+1); 0 mantém o lado atual.
func face_direction(direction: float) -> void:
	if direction != 0.0:
		sprite.flip_h = direction < 0.0


# Avanço no início do golpe: anda `distance` px (para onde o lutador olha) em
# LUNGE_TIME. Leia a velocidade com lunge_velocity() enquanto estiver golpeando.
func start_lunge(distance: float) -> void:
	_lunge_speed = distance / LUNGE_TIME
	_lunge_until_ms = Time.get_ticks_msec() + roundi(LUNGE_TIME * 1000.0)


func lunge_velocity() -> float:
	if Time.get_ticks_msec() >= _lunge_until_ms:
		return 0.0
	return -_lunge_speed if sprite.flip_h else _lunge_speed


# Andar com aceleração e frenagem curtas. Chame todo frame no lugar do
# velocity.x = direction * speed.
func move_horizontal(direction: float, speed: float, delta: float) -> void:
	var time := WALK_ACCEL_TIME if direction != 0.0 else WALK_DECEL_TIME
	var step := speed / time * delta if time > 0.0 else INF
	velocity.x = move_toward(velocity.x, direction * speed, step)


# Pulo guardado: chame buffer_jump() ao apertar pulo; quando puder pular, leia
# has_jump_buffered() e gaste com consume_jump_buffer().
func buffer_jump() -> void:
	_jump_buffer_until_ms = Time.get_ticks_msec() + roundi(JUMP_BUFFER * 1000.0)


func has_jump_buffered() -> bool:
	return Time.get_ticks_msec() < _jump_buffer_until_ms


func consume_jump_buffer() -> void:
	_jump_buffer_until_ms = 0


# Pulo de altura variável: chame todo frame (depois da gravidade) com o botão
# de pulo ainda apertado ou não.
func apply_jump_cut(jump_velocity: float, jump_held: bool) -> void:
	if velocity.y < 0.0 and not jump_held:
		velocity.y = maxf(velocity.y, jump_velocity * JUMP_CUT)


func apply_gravity(delta: float) -> void:
	velocity += get_gravity() * GRAVITY_SCALE * delta


# true logo depois de apanhar, para quem tem a animação "hurt".
func is_hurt() -> bool:
	return Time.get_ticks_msec() < _hurt_until_ms and sprite.sprite_frames.has_animation(&"hurt")


# Aura branca atras do personagem, sem precisar de novos frames do especial.
func show_aura() -> void:
	hide_aura(true)
	var frames := SpriteFrames.new()
	frames.rename_animation(&"default", &"aura")
	frames.set_animation_speed(&"aura", AURA_FPS)
	frames.set_animation_loop(&"aura", true)
	for i in AURA_TEXTURE.get_width() / AURA_FRAME.x:
		var atlas := AtlasTexture.new()
		atlas.atlas = AURA_TEXTURE
		atlas.region = Rect2(i * AURA_FRAME.x, 0, AURA_FRAME.x, AURA_FRAME.y)
		frames.add_frame(&"aura", atlas)
	_aura = AnimatedSprite2D.new()
	_aura.sprite_frames = frames
	_aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var body_scale := sprite.scale.x
	_aura.position = AURA_CENTER * body_scale
	_aura.modulate.a = 0.0
	add_child(_aura)
	move_child(_aura, 0)  # desenha antes (atras) do AnimatedSprite2D
	_aura.play(&"aura")
	var tween := _aura.create_tween().set_parallel()
	tween.tween_property(_aura, "modulate:a", 1.0, 0.15)
	_aura.scale = Vector2.ONE * AURA_SCALE * body_scale * 0.6
	tween.tween_property(_aura, "scale", Vector2.ONE * AURA_SCALE * body_scale, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_aura(immediately := false) -> void:
	if not is_instance_valid(_aura):
		return
	var aura := _aura
	_aura = null
	if immediately:
		aura.queue_free()
		return
	var tween := aura.create_tween()
	tween.tween_property(aura, "modulate:a", 0.0, 0.2)
	tween.tween_callback(aura.queue_free)


# Empurra este lutador para o lado de `direction` (-1/+1) a `speed` px/s.
func apply_knockback(direction: float, speed: float) -> void:
	_knockback_speed = signf(direction) * speed
	_knockback_until_ms = Time.get_ticks_msec() + roundi(KNOCKBACK_TIME * 1000.0)


# Velocidade horizontal do empurrão agora (cai linearmente até zero).
func knockback_velocity() -> float:
	var left := _knockback_until_ms - Time.get_ticks_msec()
	if left <= 0:
		return 0.0
	return _knockback_speed * left / (KNOCKBACK_TIME * 1000.0)


# Use no lugar de move_and_slide() nos lutadores: soma o empurrão só neste
# movimento, sem deixá-lo virar parte da velocidade de andar.
func slide_with_knockback() -> void:
	var push := knockback_velocity()
	velocity.x += push
	move_and_slide()
	velocity.x -= push


func is_crouching() -> bool:
	return _crouching


# Tira o lutador da postura agachada e trava ela por `seconds` (golpe baixo
# que acertou). Segurar agachar volta a agachar quando a trava acaba.
func force_stand(seconds := LOW_HIT_STAND_TIME) -> void:
	_crouching = false
	_crouch_locked_until_ms = Time.get_ticks_msec() + roundi(seconds * 1000.0)


func is_launched() -> bool:
	return _launch_phase != LaunchPhase.NONE


# Arremessa o lutador para o lado de `direction` (-1/+1), como um boneco de
# pano: voa em arco girando para trás, quica, fica deitado e levanta. Enquanto
# isso o _physics_process da subclasse fica desligado (sem controle) e a
# hurtbox some (invencível). Golpes em andamento são interrompidos.
func launch(direction: float) -> void:
	if current_health <= 0 or is_launched():
		return
	_launch_dir = signf(direction)
	if _launch_dir == 0.0:
		_launch_dir = 1.0 if sprite.flip_h else -1.0
	_launch_phase = LaunchPhase.AIR
	_launch_timer = 0.0
	hide_aura()
	_crouching = false
	_blocking = false
	_recovery_until_ms = 0
	_lunge_until_ms = 0
	_knockback_until_ms = 0
	_hurt_until_ms = 0
	_blockstun_until_ms = 0
	_attack_buffer_until_ms = 0
	_jump_buffer_until_ms = 0
	# Olha para quem bateu e cai de costas.
	face_direction(-_launch_dir)
	velocity = Vector2(_launch_dir * LAUNCH_VELOCITY.x, LAUNCH_VELOCITY.y)
	if sprite.sprite_frames.has_animation(&"hurt"):
		sprite.play(&"hurt")
	set_physics_process(false)
	get_tree().physics_frame.connect(_launch_step)


func _launch_step() -> void:
	var delta := get_physics_process_delta_time()
	var knockdown_frame := _has_knockdown_frame()
	# Com o frame caído o desenho já está deitado: não gira no chão.
	var lying := 0.0 if knockdown_frame else _launch_dir * PI / 2.0
	_launch_timer += delta
	match _launch_phase:
		LaunchPhase.AIR, LaunchPhase.BOUNCE:
			apply_gravity(delta)
			var falling := velocity.y > 0.0
			move_and_slide()
			if _launch_phase == LaunchPhase.AIR:
				var air_tilt := _launch_dir * LAUNCH_AIR_TILT if knockdown_frame else lying
				_set_tilt(move_toward(_tilt, air_tilt, LAUNCH_SPIN_SPEED * delta))
			if falling and is_on_floor():
				if _launch_phase == LaunchPhase.AIR:
					_launch_phase = LaunchPhase.BOUNCE
					velocity = Vector2(velocity.x * LAUNCH_BOUNCE_X_FACTOR, LAUNCH_BOUNCE)
					# Tocou o chão: fica caído (o quique já é no frame caído).
					_show_knockdown_pose()
					_set_tilt(lying)
				else:
					_launch_phase = LaunchPhase.DOWN
					_launch_timer = 0.0
					_set_tilt(lying)
		LaunchPhase.DOWN:
			velocity.x = move_toward(velocity.x, 0.0, LAUNCH_GROUND_FRICTION * delta)
			apply_gravity(delta)
			move_and_slide()
			if _launch_timer >= KNOCKDOWN_TIME:
				_launch_phase = LaunchPhase.GETUP
				_launch_timer = 0.0
				# Levantando: volta para a pose "hurt".
				if knockdown_frame and sprite.sprite_frames.has_animation(&"hurt"):
					sprite.play(&"hurt")
		LaunchPhase.GETUP:
			velocity.x = 0.0
			apply_gravity(delta)
			move_and_slide()
			_set_tilt(lerpf(lying, 0.0, clampf(_launch_timer / GETUP_TIME, 0.0, 1.0)))
			if _launch_timer >= GETUP_TIME:
				_end_launch()


func _has_knockdown_frame() -> bool:
	return sprite.sprite_frames.has_animation(KNOCKDOWN_ANIMATION) 		and sprite.sprite_frames.get_frame_count(KNOCKDOWN_ANIMATION) > KNOCKDOWN_FRAME


# Pose de caído: o 2º frame do "die", parado (o pé do desenho fica no chão).
func _show_knockdown_pose() -> void:
	if not _has_knockdown_frame():
		return
	sprite.play(KNOCKDOWN_ANIMATION)
	sprite.pause()
	sprite.frame = KNOCKDOWN_FRAME


func _end_launch() -> void:
	if get_tree().physics_frame.is_connected(_launch_step):
		get_tree().physics_frame.disconnect(_launch_step)
	_launch_phase = LaunchPhase.NONE
	_set_tilt(0.0)
	velocity = Vector2.ZERO
	if current_health > 0:
		set_physics_process(true)


# Gira o desenho em torno do meio do corpo (não do pé) e, quanto mais deitado,
# mais desce esse meio, até LYING_HEIGHT: deitado, o corpo fica no chão.
func _set_tilt(angle: float) -> void:
	_tilt = angle
	sprite.rotation = angle
	var standing_pivot := Vector2(0.0, -BODY_HEIGHT / 2.0)
	var t := clampf(absf(angle) / (PI / 2.0), 0.0, 1.0)
	var pivot := Vector2(0.0, -lerpf(BODY_HEIGHT / 2.0, LYING_HEIGHT, t))
	sprite.position = pivot + (_sprite_base_position - standing_pivot).rotated(angle)


func is_blocking() -> bool:
	return _blocking


func update_block(wants_to_block: bool) -> bool:
	if current_health <= 0:
		_blocking = false
	elif Time.get_ticks_msec() < _blockstun_until_ms:
		_blocking = true
	else:
		_blocking = wants_to_block and sprite.sprite_frames.has_animation(&"block")
	return _blocking


# Lado em que está o adversário: -1 (esquerda) ou +1 (direita). Sem adversário
# (ou os dois no mesmo ponto), usa o lado para onde o lutador olha.
func opponent_side() -> float:
	for node in get_tree().get_nodes_in_group("fighters"):
		var other := node as Fighter
		if other != null and other != self and other.current_health > 0:
			var dx := other.global_position.x - global_position.x
			if dx != 0.0:
				return signf(dx)
	return -1.0 if sprite.flip_h else 1.0


# Tekken 8: segurar para trás também defende. "Para trás" é o lado oposto ao
# adversário (não ao que o lutador olha), então virar para o adversário que
# pulou para o outro lado continua funcionando. direction = Input.get_axis.
func is_holding_back(direction: float) -> bool:
	# Analógico dá valores parciais (ex.: -0.7 na diagonal): vale o sinal.
	return signf(direction) == -opponent_side()


# Velocidade do recuo defendendo. Chame todo frame; quando `holding` for false o
# contador zera, então a próxima vez que segurar para trás começa devagar de novo.
func back_block_speed(holding: bool, walk_speed: float) -> float:
	if not holding:
		_back_block_started_ms = -1
		return walk_speed
	if _back_block_started_ms < 0:
		_back_block_started_ms = Time.get_ticks_msec()
	var elapsed := (Time.get_ticks_msec() - _back_block_started_ms) / 1000.0
	return BLOCK_WALK_SPEED if elapsed < BLOCK_SLOW_TIME else walk_speed


# Retângulo do corpo físico no mundo (o CollisionShape2D).
func _body_rect() -> Rect2:
	var size := (hitbox.shape as RectangleShape2D).size
	return Rect2(hitbox.global_position - size / 2.0, size)


# Passar por cima: enquanto um dos dois está no ar, os corpos não se
# bloqueiam. Eles só voltam a se bloquear quando os dois estão no chão e não
# estão mais sobrepostos; se aterrissarem sobrepostos, são empurrados para
# lados opostos até se separarem.
func _update_pass_through(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("fighters"):
		var other := node as Fighter
		# Cada par é tratado uma vez só (pelo lutador de menor id).
		if other == null or other == self or other.get_instance_id() < get_instance_id():
			continue
		var ghost := other in get_collision_exceptions()
		var airborne := not is_on_floor() or not other.is_on_floor()
		var overlapping := _body_rect().intersects(other._body_rect())
		if airborne or (ghost and overlapping):
			if not ghost:
				add_collision_exception_with(other)
				other.add_collision_exception_with(self)
			if overlapping and not airborne:
				var away := signf(global_position.x - other.global_position.x)
				if away == 0.0:
					away = -1.0 if sprite.flip_h else 1.0
				var step := PASS_PUSH_SPEED * delta * 0.5
				global_position.x += away * step
				other.global_position.x -= away * step
		elif ghost:
			remove_collision_exception_with(other)
			other.remove_collision_exception_with(self)


# Subclasses: chame todo frame com o botão de agachar e use o retorno como
# "está agachado". Só troca de postura depois de CROUCH_LOCK; no ar nunca
# fica agachado (e sair do chão não tem trava).
func update_crouch(wants_to_crouch: bool) -> bool:
	if not is_on_floor():
		_crouching = false
	elif wants_to_crouch != _crouching and Time.get_ticks_msec() >= _crouch_locked_until_ms:
		_crouching = wants_to_crouch
		_crouch_locked_until_ms = Time.get_ticks_msec() + roundi(CROUCH_LOCK * 1000.0)
	return _crouching


# Subclasses: chame uma vez por frame, depois do move_and_slide. Retorna true
# durante LAND_MS depois de tocar o chão (hora de mostrar a pose "land").
func update_landing() -> bool:
	if is_on_floor() and not _was_on_floor:
		_land_until_ms = Time.get_ticks_msec() + LAND_MS
	_was_on_floor = is_on_floor()
	return is_on_floor() and Time.get_ticks_msec() < _land_until_ms


# Começa a animação do zero (ex.: cada pulo, inclusive o segundo, no ar).
func restart_animation(animation: StringName) -> void:
	sprite.play(animation)
	sprite.frame = 0


# Use no lugar de sprite.play() quando chamar todo frame. No Godot 4, play()
# numa animação sem loop que já terminou recomeça do início: o pulo tocaria
# de novo no meio do ar.
func play_animation(animation: StringName) -> void:
	if sprite.animation != animation or not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(animation):
		sprite.play(animation)


func _set_health(value: int) -> void:
	var new_health := clampi(value, 0, max_health)
	if new_health == current_health:
		return
	current_health = new_health
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		die()


func _set_special(value: int) -> void:
	var new_special := clampi(value, 0, SPECIAL_MAX)
	if new_special == current_special:
		return
	current_special = new_special
	special_changed.emit(current_special, SPECIAL_MAX)


func _check_hits() -> void:
	for area in _attack_box.get_overlapping_areas():
		var target := area.get_parent() as Fighter
		if target == null or target == self or target in _already_hit:
			continue
		# Golpe em pé não acerta quem está agachado.
		if target.is_crouching() and not _attack_is_low:
			continue
		_already_hit.append(target)
		var blocked := target.is_blocking()
		var launches := _attack_launches
		if _attack_is_low:
			var now := Time.get_ticks_msec()
			if now - _low_streak_last_ms > roundi(LOW_STREAK_WINDOW * 1000.0):
				_low_streak = 0
			_low_streak += 1
			_low_streak_last_ms = now
			if _low_streak >= LOW_STREAK_HITS:
				_low_streak = 0
				launches = true
		hit(target, _attack_damage_now, _attack_knockback, 0.0, launches)
		# Golpe baixo que entrou levanta quem apanhou (o arremesso já cuida disso).
		if _attack_is_low and not blocked and target.current_health > 0 and not target.is_launched():
			target.force_stand()


# Acerto deste lutador em `target`, de golpe ou de projétil (ex.: a bola do
# especial): aplica o dano e enche a barra de especial de quem acertou.
# `knockback` > 0 empurra o alvo nessa velocidade (px/s), para longe de quem
# acertou, ou para o lado de `direction` (-1/+1) se ele for informado.
# `launches`: se o alvo não defendeu, é arremessado (launch) em vez de empurrado.
func hit(target: Fighter, damage: int, knockback := 0.0, direction := 0.0, launches := false) -> void:
	var blocked := target.is_blocking()
	target.take_damage(damage)
	gain_special(SPECIAL_GAIN_ON_HIT / 2 if blocked else SPECIAL_GAIN_ON_HIT)
	if target.current_health <= 0:
		return
	var push := direction
	if push == 0.0:
		push = signf(target.global_position.x - global_position.x)
	if push == 0.0:
		push = -1.0 if sprite.flip_h else 1.0
	if launches and not blocked:
		target.launch(push)
		return
	var final_kb := maxf(knockback * BLOCK_KNOCKBACK_FACTOR, BLOCK_PUSHBACK) if blocked else knockback
	if final_kb > 0.0:
		target.apply_knockback(push, final_kb)


func _apply_standard_size() -> void:
	var reference := sprite.sprite_frames.get_frame_texture(REFERENCE_ANIMATION, 0)
	var body := _drawn_rect(reference)

	sprite.centered = true
	sprite.scale = Vector2.ONE * (BODY_HEIGHT / body.size.y)
	# Cada frame tem a altura do próprio desenho: a cada troca de frame, o pé
	# (fundo do desenho) desse frame é levado para y = 0.
	sprite.frame_changed.connect(_align_frame)
	sprite.animation_changed.connect(_align_frame)
	_align_frame()

	if hitbox == null:
		hitbox = CollisionShape2D.new()
		hitbox.name = "CollisionShape2D"
		add_child(hitbox)

	# Ponta da frente do desenho (o personagem olha para a direita), em px do lutador.
	var front := (body.end.x - reference.get_width() / 2.0) * sprite.scale.x + sprite.position.x
	var shape := RectangleShape2D.new()
	shape.size = Vector2(2.0 * front * (1.0 - MAX_OVERLAP), HITBOX_SIZE.y)
	hitbox.shape = shape
	hitbox.scale = Vector2.ONE
	hitbox.position = Vector2(0, -HITBOX_SIZE.y / 2.0)


# Área realmente desenhada da textura (sem a margem transparente). Usa o mesmo
# contorno da hurtbox, que ignora pixels quase transparentes (brilho, sombra
# suave): eles não podem mudar o tamanho nem a altura do personagem.
func _drawn_rect(texture: Texture2D) -> Rect2:
	if _drawn_rects.has(texture):
		return _drawn_rects[texture]
	var points := PackedVector2Array()
	for outline in SpriteShapes.outlines(texture):
		points.append_array(outline)
	var rect := Rect2(points[0], Vector2.ZERO)
	for point in points:
		rect = rect.expand(point)
	_drawn_rects[texture] = rect
	return rect


# offset (em px da textura) que coloca o fundo do desenho deste frame em y = 0.
func _frame_offset(texture: Texture2D) -> Vector2:
	return Vector2(0, texture.get_height() / 2.0 - _drawn_rect(texture).end.y)


func _align_frame() -> void:
	sprite.offset = _frame_offset(sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame))


func _create_boxes() -> void:
	# A hurtbox só "existe" para ser encontrada; quem procura é a AttackBox.
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = HURTBOX_LAYER
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	add_child(_hurtbox)

	_attack_box.name = "AttackBox"
	_attack_box.collision_layer = 0
	_attack_box.collision_mask = HURTBOX_LAYER
	_attack_box.monitorable = false
	add_child(_attack_box)

	# Calcula todos os frames agora, para não engasgar no meio da luta.
	var canvas_width := sprite.sprite_frames.get_frame_texture(REFERENCE_ANIMATION, 0).get_width()
	for animation in sprite.sprite_frames.get_animation_names():
		for frame in sprite.sprite_frames.get_frame_count(animation):
			var texture := sprite.sprite_frames.get_frame_texture(animation, frame)
			# A altura de cada frame é a do próprio desenho, mas a largura é fixa:
			# o corpo fica no meio da imagem, então outra largura desloca o
			# personagem para o lado (ver README).
			if texture.get_width() != canvas_width:
				push_warning("%s: frame %d de \"%s\" tem %d px de largura, mas o idle tem %d. Exporte todos os frames com a mesma largura." % [
					name, frame, animation, texture.get_width(), canvas_width])
			_shapes_for(texture, 1.0)
			_shapes_for(texture, -1.0)


func _update_boxes() -> void:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var side := -1.0 if sprite.flip_h else 1.0
	var attacking := _is_attack_frame() and current_health > 0 and not is_launched()
	# Morto ou arremessado não tem hurtbox (não apanha).
	var vulnerable := current_health > 0 and not is_launched()
	var key := [texture, side, attacking, vulnerable]
	if key == _current_boxes:
		return
	_current_boxes = key

	var shapes: Dictionary = _shapes_for(texture, side)
	var no_shapes: Array[Shape2D] = []
	_set_area_shapes(_hurtbox, _hurtbox_nodes, shapes.body if vulnerable else no_shapes)
	_set_area_shapes(_attack_box, _attack_box_nodes, shapes.attack if attacking else no_shapes)


# Reaproveita os CollisionShape2D da área: troca só a forma de cada um e
# desliga os que sobram.
func _set_area_shapes(area: Area2D, nodes: Array[CollisionShape2D], shapes: Array[Shape2D]) -> void:
	while nodes.size() < shapes.size():
		var node := CollisionShape2D.new()
		area.add_child(node)
		nodes.append(node)
	for i in nodes.size():
		var active := i < shapes.size()
		if active:
			nodes[i].shape = shapes[i]
		nodes[i].set_deferred("disabled", not active)


func _shapes_for(texture: Texture2D, side: float) -> Dictionary:
	var key := [texture, side]
	if _shape_cache.has(key):
		return _shape_cache[key]

	var texture_size := texture.get_size()
	# Tudo que está na frente do corpo (olhando para a direita).
	var front := PackedVector2Array([
		Vector2(ATTACK_FRONT_X, -10000), Vector2(10000, -10000),
		Vector2(10000, 10000), Vector2(ATTACK_FRONT_X, 10000),
	])
	var body: Array[Shape2D] = []
	var attack: Array[Shape2D] = []
	for outline in SpriteShapes.outlines(texture):
		# Pixels da textura -> coordenadas do lutador (mesma conta do AnimatedSprite2D).
		var polygon := PackedVector2Array()
		for point in outline:
			polygon.append((point - texture_size / 2.0 + _frame_offset(texture)) * sprite.scale + sprite.position)
		var whole: Array[PackedVector2Array] = [polygon]
		body.append_array(_to_convex_shapes(whole, side))
		attack.append_array(_to_convex_shapes(Geometry2D.intersect_polygons(polygon, front), side))

	var result := {"body": body, "attack": attack}
	_shape_cache[key] = result
	return result


# A física só aceita polígonos convexos: quebra o contorno em pedaços convexos
# e espelha para o lado esquerdo quando side = -1.
func _to_convex_shapes(polygons: Array[PackedVector2Array], side: float) -> Array[Shape2D]:
	var shapes: Array[Shape2D] = []
	for original in polygons:
		var polygon := original.duplicate()
		if side < 0:
			for i in polygon.size():
				polygon[i] = Vector2(-polygon[i].x, polygon[i].y)
		var parts := Geometry2D.decompose_polygon_in_convex(polygon)
		if parts.is_empty():
			# Contorno estranho (ex.: se cruza): usa o "envelope" dele.
			parts = [Geometry2D.convex_hull(polygon)]
		for part in parts:
			var shape := ConvexPolygonShape2D.new()
			shape.set_point_cloud(part)
			shapes.append(shape)
	return shapes
