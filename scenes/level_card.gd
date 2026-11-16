extends Control

signal chosen(data: LevelData)

var data: LevelData


func set_data(d: LevelData, locked: bool) -> void:
	data = d
	$Portrait.texture = d.portrait
	$NameLabel.text = d.display_name
	$DifficultyLabel.text = "★".repeat(d.difficulty) + "☆".repeat(5 - d.difficulty)
	$LockOverlay.visible = locked
	$Button.disabled = locked

	if not $Button.pressed.is_connected(_on_pressed):
		$Button.pressed.connect(_on_pressed)


func _on_pressed() -> void:
	chosen.emit(data)
