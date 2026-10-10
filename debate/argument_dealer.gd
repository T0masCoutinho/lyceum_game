class_name HandDealer
extends RefCounted

# Called when the node enters the scene tree for the first time.
static func deal(lib: ArgumentLibrary, hand_size: int = 4, repeat_penalty: float = 0.3) -> Array[DebateArgument]:
	var hand: Array[DebateArgument] = []
	var remaining: Array[DebateArgument] = lib.arguments.duplicate()
	if remaining.is_empty():
		return hand
	for i in mini(hand_size, remaining.size()):
		# Weight every remaining argument against what's already in the hand
		var weights: Array[float] = []
		var total := 0.0
		for candidate in remaining:
			var copies := 0
			for held in hand:
				if held.arg_type == candidate.arg_type:
					copies += 1
			var w := pow(repeat_penalty, copies)
			weights.append(w)
			total += w
		# Pick an index in proportion to those weights
		var roll := randf() * total
		var index := remaining.size() - 1
		for j in weights.size():
			roll -= weights[j]
			if roll <= 0.0:
				index = j
				break
		hand.append(remaining[index])
		remaining.remove_at(index)
	return hand
		
	
