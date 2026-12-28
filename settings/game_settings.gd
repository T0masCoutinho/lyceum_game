extends Node

signal settings_changed

const SETTINGS_PATH := "user://game_options.cfg"
const DEFAULT_FONT := preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")
const ODINS_FONT = preload(
    "res://fonts/diogenes/DIOGENES.ttf"
)

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1152, 648),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080)
]

var master_volume: float = 100.0
var music_volume: float = 100.0
var resolution_index: int = 0
var fullscreen: bool = false
var dialogue_font: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_ensure_music_bus()
	_apply_audio()
	_apply_display()

func _ensure_music_bus() -> void:
	var bus_index := AudioServer.get_bus_index("Music")
	if bus_index == -1:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, "Music")
		AudioServer.set_bus_send(bus_index, "Master")
	if is_instance_valid(MusicManager.player_a):
		MusicManager.player_a.bus = &"Music"
	if is_instance_valid(MusicManager.player_b):
		MusicManager.player_b.bus = &"Music"

func _percentage_to_db(value: float) -> float:
	if value <= 0.0:
		return -80.0
	return linear_to_db(value / 100.0)

func _apply_audio() -> void:
	_ensure_music_bus()
	var master_idx := AudioServer.get_bus_index("Master")
	var music_idx := AudioServer.get_bus_index("Music")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, _percentage_to_db(master_volume))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.0)
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, _percentage_to_db(music_volume))
		AudioServer.set_bus_mute(music_idx, music_volume <= 0.0)

func _apply_display() -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var chosen := RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]
		DisplayServer.window_set_size(chosen)
		var screen_size := DisplayServer.screen_get_size()
		DisplayServer.window_set_position((screen_size - chosen) / 2)

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 100.0)
	_apply_audio()
	_save()
	settings_changed.emit()

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 100.0)
	_apply_audio()
	_save()
	settings_changed.emit()

func set_resolution(choice: int) -> void:
	resolution_index = clampi(choice, 0, RESOLUTIONS.size() - 1)
	fullscreen = false
	_apply_display()
	_save()
	settings_changed.emit()

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_display()
	_save()
	settings_changed.emit()

func set_dialogue_font(choice: int) -> void:
	dialogue_font = clampi(choice, 0, 1)
	_save()
	settings_changed.emit()

func get_dialogue_font() -> Font:
	return ODINS_FONT if dialogue_font == 1 else DEFAULT_FONT

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("display", "resolution", resolution_index)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("dialogue", "font", dialogue_font)
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Nao foi possivel guardar as opcoes: " + str(err))

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master", 100.0)), 0.0, 100.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", 100.0)), 0.0, 100.0)
	resolution_index = clampi(int(cfg.get_value("display", "resolution", 0)), 0, RESOLUTIONS.size() - 1)
	fullscreen = bool(cfg.get_value("display", "fullscreen", false))
	dialogue_font = clampi(int(cfg.get_value("dialogue", "font", 0)), 0, 1)
