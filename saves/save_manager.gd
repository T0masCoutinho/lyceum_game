extends Node

const SLOT_COUNT := 3
const SAVE_DIR := "user://saves/"
const AUTOSAVE_PATH := "user://saves/autosave.tres"
const DEBATE_SCENE := "res://scenes/debate.tscn"
const SELECTOR_SCENE := "res://scenes/level_selector.tscn"

var pending_resume: SaveData = null


func slot_path(slot: int) -> String:
	return "%sslot_%d.tres" % [SAVE_DIR, slot]

func slot_exists(slot: int) -> bool:
	return ResourceLoader.exists(slot_path(slot))

func has_autosave() -> bool:
	return ResourceLoader.exists(AUTOSAVE_PATH)

func any_manual_exists() -> bool:
	for i in range(1, SLOT_COUNT + 1):
		if slot_exists(i):
			return true
	return false

func read_slot(slot: int) -> SaveData:
	return _read(slot_path(slot))


# --- Autosave: always mirrors the player's current position ---

func autosave() -> void:
	var data := SaveData.new()
	data.levels_unlocked = GameState.levels_unlocked
	_write(data, AUTOSAVE_PATH)

func load_autosave() -> bool:
	var data := _read(AUTOSAVE_PATH)
	if data == null:
		return false
	GameState.levels_unlocked = data.levels_unlocked
	pending_resume = null
	return true

func new_game() -> void:
	GameState.levels_unlocked = 0
	GameState.selected_level = null
	pending_resume = null
	autosave()


# --- Manual slots ---

func save_manual(slot: int, snapshot: SaveData) -> bool:
	snapshot.levels_unlocked = GameState.levels_unlocked
	snapshot.in_debate = true
	return _write(snapshot, slot_path(slot))

func save_progress(slot: int) -> bool:
	var data := SaveData.new()
	data.levels_unlocked = GameState.levels_unlocked
	data.in_debate = false
	return _write(data, slot_path(slot))


func load_slot(slot: int) -> bool:
	var data := read_slot(slot)
	if data == null:
		return false
	GameState.levels_unlocked = data.levels_unlocked
	pending_resume = null
	if data.in_debate:
		var level := load(data.level_path) as LevelData
		if level != null:
			GameState.selected_level = level
			GameState.selected_index = data.level_index
			pending_resume = data
	autosave()   # the autosave follows wherever the player just went
	return true

# Where to go after load_slot().
func scene_after_load() -> String:
	if pending_resume != null:
		var path := GameState.selected_level.scene_path
		return path if path != "" else DEBATE_SCENE
	return SELECTOR_SCENE


func _write(data: SaveData, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	data.saved_at = int(Time.get_unix_time_from_system())
	var err := ResourceSaver.save(data, path)
	if err != OK:
		push_error("Save failed: " + error_string(err))
		return false
	return true

func _read(path: String) -> SaveData:
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as SaveData
