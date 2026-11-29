extends Node

# Autoload (Projeto > Configurações > Globais) com o nome "Music".
# Toca a trilha sonora de cada parte do jogo. Basta colocar os arquivos nas pastas:
#
#   res://audio/musica/menu/   -> menu principal e seleção de personagem
#   res://audio/musica/luta/   -> durante a luta
#
# Formatos aceitos: .ogg, .mp3 e .wav. Com várias músicas numa pasta, elas tocam
# em ordem aleatória, uma depois da outra, sem parar.

const MENU_DIR := "res://audio/musica/menu"
const FIGHT_DIR := "res://audio/musica/luta"
const EXTENSIONS := ["ogg", "mp3", "wav"]
const VOLUME_DB := -6.0

var _player: AudioStreamPlayer
var _context := ""
var _playlist: Array[AudioStream] = []
var _index := 0


func _ready() -> void:
	# A música continua tocando quando o jogo está pausado (tela de fim de luta).
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.volume_db = VOLUME_DB
	add_child(_player)
	_player.finished.connect(_play_next)


func play_menu() -> void:
	_play_context("menu", MENU_DIR)


func play_fight() -> void:
	_play_context("luta", FIGHT_DIR)


func stop() -> void:
	_context = ""
	_player.stop()


func _play_context(context: String, dir: String) -> void:
	# Trocar de cena dentro do mesmo contexto (ex.: menu -> seleção) não reinicia a música.
	if context == _context and _player.playing:
		return
	_context = context
	_playlist = _load_folder(dir)
	_playlist.shuffle()
	_index = 0
	_play_next()


func _play_next() -> void:
	if _playlist.is_empty():
		_player.stop()
		return
	_player.stream = _playlist[_index]
	_index = (_index + 1) % _playlist.size()
	_player.play()


func _load_folder(dir: String) -> Array[AudioStream]:
	var streams: Array[AudioStream] = []
	var seen := {}
	for file in DirAccess.get_files_at(dir):
		# No jogo exportado (ou no editor, para arquivos recém-copiados) o nome
		# aparece com o sufixo .remap ou .import; o recurso real é sem ele.
		var file_name := file.trim_suffix(".remap").trim_suffix(".import")
		if not EXTENSIONS.has(file_name.get_extension().to_lower()) or seen.has(file_name):
			continue
		seen[file_name] = true
		var stream := load(dir.path_join(file_name)) as AudioStream
		if stream:
			streams.append(stream)
	return streams
