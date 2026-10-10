@tool
extends EditorScript

const OPPONENT_PATH := "res://debate/data/opponents/testDebater.tres"
const LIBRARY_PATH := "res://debate/data/argument_library.tres"

func _run() -> void:
	var opponent: Debater = load(OPPONENT_PATH)
	var lib: ArgumentLibrary = load(LIBRARY_PATH)
	_test_pattern(opponent)
	_test_random(opponent)
	_test_reactive(opponent)
	_test_edge_cases(opponent)
	_test_dealer(lib)

func _test_pattern(opponent: Debater) -> void:
	print("--- PATTERN: should repeat the pool in order ---")
	var d: Debater = opponent.duplicate()
	d.strategy = Debater.DebateStrat.PATTERN
	for tick in range(opponent.pool.size() * 2):
		print(tick, " -> ", DebaterAI.pick_argument(d, tick, null).arg_name)

func _test_random(opponent: Debater) -> void:
	print("--- RANDOM: should vary ---")
	var d: Debater = opponent.duplicate()
	d.strategy = Debater.DebateStrat.RANDOM
	var picks: Array[String] = []
	for i in 20:
		picks.append(DebaterAI.pick_argument(d, i, null).arg_name)
	print(picks)

func _test_reactive(opponent: Debater) -> void:
	print("--- REACTIVE: vs Logic, only Ethics should come back ---")
	var d: Debater = opponent.duplicate()
	d.strategy = Debater.DebateStrat.REACTIVE
	var logic_arg: DebateArgument = null
	for a in d.pool:
		if a.arg_type == TypeChart.Type.LOGIC:
			logic_arg = a
	if logic_arg == null:
		print("No Logic argument in the test pool, add one")
		return
	var wrong := 0
	for i in 50:
		var pick := DebaterAI.pick_argument(d, i, logic_arg)
		if pick.arg_type != TypeChart.Type.ETHICS:
			wrong += 1
	print("wrong picks out of 50: ", wrong, " (expected 0)")

func _test_edge_cases(opponent: Debater) -> void:
	print("--- EDGE CASES ---")
	var d: Debater = opponent.duplicate()
	d.strategy = Debater.DebateStrat.REACTIVE
	print("REACTIVE with null player_play: ", DebaterAI.pick_argument(d, 0, null).arg_name)
	var empty := Debater.new()
	print("Empty pool returns null: ", DebaterAI.pick_argument(empty, 0, null) == null)

func _test_dealer(lib: ArgumentLibrary) -> void:
	print("--- HAND DEALER ---")
	for penalty in [1.0, 0.5]:
		var lopsided := 0
		var duplicates := 0
		for i in 1000:
			var hand := HandDealer.deal(lib, 4, penalty)
			if _max_copies(hand) == 4:
				lopsided += 1
			if _has_duplicate(hand):
				duplicates += 1
		print("penalty ", penalty, ": four-of-one-type hands = ", lopsided, "/1000, duplicate-argument hands = ", duplicates)
	print("hand_size 10 on this library gives ", HandDealer.deal(lib, 10).size(), " (library has ", lib.arguments.size(), ")")

func _max_copies(hand: Array[DebateArgument]) -> int:
	var counts := {}
	var best := 0
	for a in hand:
		counts[a.arg_type] = counts.get(a.arg_type, 0) + 1
		best = maxi(best, counts[a.arg_type])
	return best

func _has_duplicate(hand: Array[DebateArgument]) -> bool:
	for i in hand.size():
		for j in range(i + 1, hand.size()):
			if hand[i] == hand[j]:
				return true
	return false
