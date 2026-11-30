# res://debate/debate_state.gd
class_name DebateState
extends RefCounted

signal combo_changed(player_combo: int, opponent_combo: int)
signal round_resolved(result: TypeChart.Result)
signal point_won(by_player: bool)

var opponent: Debater
var player_combo: int = 0
var opponent_combo: int = 0
var opponent_tick: int = 0                       # advances once per round, for PATTERN
var last_player_play: DebateArgument = null
var repeat_type: int = -1
var repeat_count: int = 0


func _init(p_opponent: Debater) -> void:
	opponent = p_opponent


## The opponent's counter to the argument the player just played (exchange 1).
func opponent_counter(player_card: DebateArgument) -> DebateArgument:
	_track_repeat(player_card)
	return DebaterAI.pick_argument(opponent, opponent_tick, player_card, repeat_count)


## The opponent's opening argument (exchange 2). Passes the player's last play,
## or null if you'd rather it not react here.
func opponent_opening() -> DebateArgument:
	return DebaterAI.pick_argument(opponent, opponent_tick, last_player_play)


## Always pass (player_card, opponent_card) in that order, in both exchanges.
func resolve_round(player_card: DebateArgument, opponent_card: DebateArgument) -> void:
	var result := TypeChart.matchup(player_card.arg_type, opponent_card.arg_type)
	match result:
		TypeChart.Result.Win:
			player_combo += 1
			opponent_combo = maxi(opponent_combo - 1, 0)
		TypeChart.Result.Loss:
			opponent_combo += 1
			player_combo = maxi(player_combo - 1, 0)
		TypeChart.Result.Neutral:
			pass
	last_player_play = player_card
	opponent_tick += 1
	round_resolved.emit(result)
	combo_changed.emit(player_combo, opponent_combo)
	_check_break()


func reset_combos() -> void:
	player_combo = 0
	opponent_combo = 0
	repeat_type = -1
	repeat_count = 0
	opponent_tick = 0
	combo_changed.emit(player_combo, opponent_combo)


func _check_break() -> void:
	if player_combo >= opponent.break_threshold:
		point_won.emit(true)
	elif opponent_combo >= opponent.break_threshold:
		point_won.emit(false)
		
		
func _track_repeat(card: DebateArgument) -> void:
	if card.arg_type == repeat_type:
		repeat_count += 1
	else:
		repeat_type = card.arg_type
		repeat_count = 1
