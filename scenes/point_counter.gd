extends Control

@onready var player_score: Label = $scores/playerScore
@onready var opponent_score: Label = $scores/enemyScore


func update_points(player_points: int, opponent_points: int) -> void:
	var player_changed := player_score.text != str(player_points)
	var opponent_changed := opponent_score.text != str(opponent_points)

	player_score.text = str(player_points)
	opponent_score.text = str(opponent_points)

	if player_changed:
		_pop(player_score)
	if opponent_changed:
		_pop(opponent_score)


func _pop(label: Label) -> void:
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
