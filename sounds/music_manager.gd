
extends Node

# ==========================================
# MUSIC TRACKS
# ==========================================

const MAIN_MENU_MUSIC := "res://sounds/music/Waltz Of Resplendent Wind.wav"

const BATTLE_TRACKS: Array[String] = [
	"res://sounds/music/Falsus Decretum-tension.mp3",
	"res://sounds/music/Generic Battle.mp3"
]


# ==========================================
# FADE SETTINGS
# ==========================================

const MUSIC_VOLUME_DB := -10.0
const SILENT_VOLUME_DB := -60.0

# Duracao do fade entre musicas.
const CROSSFADE_DURATION := 3.0


# ==========================================
# MUSIC STATE
# ==========================================

enum MusicMode {
	NONE,
	MAIN_MENU,
	BATTLE
}

var current_mode: MusicMode = MusicMode.NONE
var current_battle_index: int = -1

var player_a: AudioStreamPlayer
var player_b: AudioStreamPlayer

var current_player: AudioStreamPlayer
var active_tween: Tween

var transitioning: bool = false


# ==========================================
# READY
# ==========================================

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	player_a = AudioStreamPlayer.new()
	player_a.name = "MusicPlayerA"
	player_a.process_mode = Node.PROCESS_MODE_ALWAYS
	player_a.volume_db = SILENT_VOLUME_DB
	add_child(player_a)

	player_b = AudioStreamPlayer.new()
	player_b.name = "MusicPlayerB"
	player_b.process_mode = Node.PROCESS_MODE_ALWAYS
	player_b.volume_db = SILENT_VOLUME_DB
	add_child(player_b)

	player_a.finished.connect(
		_on_player_finished.bind(player_a)
	)

	player_b.finished.connect(
		_on_player_finished.bind(player_b)
	)


# ==========================================
# PROCESS
# ==========================================

func _process(_delta: float) -> void:
	if transitioning:
		return

	if current_mode == MusicMode.NONE:
		return

	if current_player == null:
		return

	if not current_player.playing:
		return

	if current_player.stream == null:
		return

	var duration: float = current_player.stream.get_length()

	if duration <= 0.0:
		return

	var remaining: float = (
		duration - current_player.get_playback_position()
	)

	# Iniciar a transicao antes da musica terminar.
	if remaining <= CROSSFADE_DURATION:
		_advance_music()


# ==========================================
# MAIN MENU MUSIC
# ==========================================

func play_main_menu() -> void:
	if (
		current_mode == MusicMode.MAIN_MENU
		and current_player != null
		and current_player.playing
	):
		return

	current_mode = MusicMode.MAIN_MENU
	current_battle_index = -1

	_crossfade_to(MAIN_MENU_MUSIC)


# ==========================================
# BATTLE MUSIC
# ==========================================

func play_battle() -> void:
	if (
		current_mode == MusicMode.BATTLE
		and current_player != null
		and current_player.playing
	):
		return

	current_mode = MusicMode.BATTLE

	# Primeira musica de batalha aleatoria.
	current_battle_index = randi_range(
		0,
		BATTLE_TRACKS.size() - 1
	)

	_crossfade_to(
		BATTLE_TRACKS[current_battle_index]
	)


# ==========================================
# NEXT MUSIC
# ==========================================

func _advance_music() -> void:
	if transitioning:
		return

	match current_mode:
		MusicMode.MAIN_MENU:
			# Repetir a musica do menu.
			_crossfade_to(MAIN_MENU_MUSIC)

		MusicMode.BATTLE:
			# Alternar entre as musicas de combate.
			current_battle_index = (
				current_battle_index + 1
			) % BATTLE_TRACKS.size()

			_crossfade_to(
				BATTLE_TRACKS[current_battle_index]
			)


# ==========================================
# CROSSFADE
# ==========================================

func _crossfade_to(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_error("Musica nao encontrada: " + path)
		return

	var track: AudioStream = load(path) as AudioStream

	if track == null:
		push_error("Erro ao carregar musica: " + path)
		return

	# Cancelar uma transicao anterior.
	if active_tween != null:
		if active_tween.is_running():
			active_tween.kill()

	var old_player: AudioStreamPlayer = current_player
	var new_player: AudioStreamPlayer

	# Escolher o reprodutor que nao esta ativo.
	if current_player == player_a:
		new_player = player_b
	else:
		new_player = player_a

	# Preparar a nova musica.
	new_player.stop()
	new_player.stream = track
	new_player.volume_db = SILENT_VOLUME_DB

	transitioning = true
	current_player = new_player

	new_player.play()

	# Tween funciona mesmo com o jogo pausado.
	active_tween = create_tween()
	active_tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	active_tween.set_parallel(true)

	# Fade in da nova musica.
	active_tween.tween_property(
		new_player,
		"volume_db",
		MUSIC_VOLUME_DB,
		CROSSFADE_DURATION
	)

	# Fade out da musica anterior.
	if old_player != null and old_player.playing:
		active_tween.tween_property(
			old_player,
			"volume_db",
			SILENT_VOLUME_DB,
			CROSSFADE_DURATION
		)

	# Terminar a transicao.
	active_tween.finished.connect(
		func() -> void:
			if old_player != null:
				old_player.stop()

			transitioning = false
	)


# ==========================================
# MUSIC FINISHED
# ==========================================

func _on_player_finished(
	player: AudioStreamPlayer
) -> void:
	if transitioning:
		return

	# Ignorar o reprodutor antigo.
	if player != current_player:
		return

	if current_mode != MusicMode.NONE:
		_advance_music()


# ==========================================
# STOP MUSIC
# ==========================================

func stop_music() -> void:
	current_mode = MusicMode.NONE
	current_battle_index = -1
	transitioning = false

	if active_tween != null:
		active_tween.kill()

	player_a.stop()
	player_b.stop()

	current_player = null


# ==========================================
# VOLUME
# ==========================================

func set_music_volume(volume_db: float) -> void:
	# Atualizar o volume de referencia.
	# Usado nas proximas transicoes.
	if current_player != null:
		current_player.volume_db = volume_db
