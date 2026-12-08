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
	$Border.self_modulate = Color.GRAY if locked else Color.WHITE

	if not $Button.pressed.is_connected(_on_pressed):
		$Button.pressed.connect(_on_pressed)


func _on_pressed() -> void:
	chosen.emit(data)
	
func _ready() -> void:
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func set_selected(selected: bool) -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(
		$Border, "modulate",
		Color.WHITE if selected else Color(1, 1, 1, 0.25), 0.2
	)
	tween.tween_property(
		self, "scale",
		Vector2.ONE * (1.04 if selected else 1.0), 0.2
	)
