class_name OpponentLog
extends RefCounted

signal changed

var counts: Dictionary = {}                      # TypeChart.Type -> int
var sequence: Array[DebateArgument] = []

func record(card: DebateArgument) -> void:
	counts[card.arg_type] = counts.get(card.arg_type, 0) + 1
	sequence.append(card)
	changed.emit()
