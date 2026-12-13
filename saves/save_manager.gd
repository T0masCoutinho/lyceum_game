extends Node

const AUTOSAVE_PATH := "user://saves/autosaves/autosave.tres"
const MANUAL_PATH := "user://saves/manual/manual.tres"


# Filled by load_manual(); debate.gd reads and clears it.
var pending_resume: SaveData = null


func has_autosave() -> bool:
	return ResourceLoader.exists(AUTOSAVE_PATH)

func has_manual_save() -> bool:
	return ResourceLoader.exists(MANUAL_PATH)


func autosave() -> void:
	var data := SaveData.new()
	data.levels_unlocked = GameState.levels_unlocked
	_write(data, AUTOSAVE_PATH)


func load_autosave() -> bool:
	var data := _read(AUTOSAVE_PATH)
	if data == null:
		return false
	GameState.levels_unlocked = data.levels_unlocked
	return true


func save_manual(snapshot: SaveData) -> void:
	snapshot.levels_unlocked = GameState.levels_unlocked
	snapshot.in_debate = true
	_write(snapshot, MANUAL_PATH)


func load_manual() -> bool:
	var data := _read(MANUAL_PATH)
	if data == null or not data.in_debate:
		return false
	var level := load(data.level_path) as LevelData
	if level == null:
		push_warning("Saved level not found: " + data.level_path)
		return false
	GameState.levels_unlocked = maxi(GameState.levels_unlocked, data.levels_unlocked)
	GameState.selected_level = level
	GameState.selected_index = data.level_index
	pending_resume = data
	return true


func delete_all() -> void:
	for path in [AUTOSAVE_PATH, MANUAL_PATH]:
		if ResourceLoader.exists(path):
			DirAccess.remove_absolute(path)


func _write(data: SaveData, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := ResourceSaver.save(data, path)
	if err != OK:
		push_error("Save failed: " + error_string(err))


func _read(path: String) -> SaveData:
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as SaveData
