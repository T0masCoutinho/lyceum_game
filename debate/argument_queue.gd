
class_name ArgumentQueue
extends RefCounted

# fila de mãos preparadas
var pending_hands: Array = []

# guarda as variantes ainda disponíveis em cada categoria
var remaining_variants: Dictionary = {}

# penalty para repetir categoria de argument
@export var repeat_penalty: float = 0.1   

func _init() -> void:
	for arg_type in ArgumentGenerator.get_types():
		remaining_variants[arg_type] = []

	# preparar a primeira mão
	queue_next_hand()


# cria uma mão com exatamente 3 categorias diferentes
func queue_next_hand() -> void:
	var types := ArgumentGenerator.get_types()
	var new_hand: Array[DebateArgument] = []
	var copies := {}   # type -> how many are already in this hand

	for i in range(3):
		# weight each type: penalty ^ copies already drawn
		var weights: Array[float] = []
		var total := 0.0
		for t in types:
			var w := pow(repeat_penalty, copies.get(t, 0))
			weights.append(w)
			total += w

		var roll := randf() * total
		var chosen: int = types[types.size() - 1]
		for j in types.size():
			roll -= weights[j]
			if roll <= 0.0:
				chosen = types[j]
				break

		var argument := _draw_from_category(chosen)
		if argument != null:
			new_hand.append(argument)
			copies[chosen] = copies.get(chosen, 0) + 1

	pending_hands.append(new_hand)


# escolhe um template, evitando repetiçoes consecutivas
func _draw_from_category(arg_type: int) -> DebateArgument:
	var available: Array = remaining_variants[arg_type]

	if available.is_empty():
		var templates := ArgumentGenerator.get_templates(arg_type)

		for i in templates.size():
			available.append(i)

		available.shuffle()

	if available.is_empty():
		return null

	var variant: int = available.pop_back()

	return ArgumentGenerator.create_argument(
		arg_type,
		variant
	)


# Retira a próxima mão e prepara outra.
func take_next_hand() -> Array[DebateArgument]:
	if pending_hands.is_empty():
		queue_next_hand()

	var next_hand: Array[DebateArgument] = (
		pending_hands.pop_front()
	)

	#preparar a prox mao c antecedencia
	queue_next_hand()

	return next_hand


# reinicia a fila, por ex num novo debate
func reset() -> void:
	pending_hands.clear()
	remaining_variants.clear()

	for arg_type in ArgumentGenerator.get_types():
		remaining_variants[arg_type] = []

	queue_next_hand()
