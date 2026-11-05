
class_name ArgumentQueue
extends RefCounted

# fila de mãos preparadas
var pending_hands: Array = []

# guarda as variantes ainda disponíveis em cada categoria
var remaining_variants: Dictionary = {}


func _init() -> void:
	for arg_type in ArgumentGenerator.get_types():
		remaining_variants[arg_type] = []

	# preparar a primeira mão
	queue_next_hand()


# cria uma mão com exatamente 3 categorias diferentes
func queue_next_hand() -> void:
	var categories := ArgumentGenerator.get_types()

	# mix das quatro categorias
	categories.shuffle()

	var new_hand: Array[DebateArgument] = []

	# selecionar apenas três categorias:
	for i in range(3):
		var arg_type: int = categories[i]

		var argument := _draw_from_category(arg_type)

		if argument != null:
			new_hand.append(argument)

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
