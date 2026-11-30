
class_name ArgumentGenerator
extends RefCounted


# templates iniciais so pa testar
# mais tarde, este método vai receber argumentos de uma IA
const TEMPLATES = {
	TypeChart.Type.LOGIC: [
		{
			"title": "Modus Ponens",
			"content": "If a claim implies a result, and the claim is true, the result must follow."
		},
		{
			"title": "False Dilemma",
			"content": "Presenting only two options is misleading when other possibilities exist."
		}
	],

	TypeChart.Type.ETHICS: [
		{
			"title": "The Greater Good",
			"content": "A choice is justified when it produces the greatest benefit for those affected."
		},
		{
			"title": "Moral Duty",
			"content": "Some actions remain wrong even when they could produce a useful outcome."
		}
	],

	TypeChart.Type.RELIGION: [
		{
			"title": "Sacred Tradition",
			"content": "Long-standing spiritual teachings can guide moral choices across generations."
		},
		{
			"title": "Faith and Meaning",
			"content": "Religious belief can offer purpose and ethical direction beyond material concerns."
		}
	],

	TypeChart.Type.SOCIETY: [
		{
			"title": "Social Contract",
			"content": "Fair rules protect individual freedoms while allowing communities to cooperate."
		},
		{
			"title": "Common Welfare",
			"content": "Public decisions should consider how they affect the whole community."
		}
	]
}


static func get_types() -> Array[int]:
	return [
		TypeChart.Type.LOGIC,
		TypeChart.Type.ETHICS,
		TypeChart.Type.RELIGION,
		TypeChart.Type.SOCIETY
	]


static func get_templates(arg_type: int) -> Array:
	return TEMPLATES.get(arg_type, [])


static func create_argument(
	arg_type: int,
	variant: int
) -> DebateArgument:
	var templates := get_templates(arg_type)

	if variant < 0 or variant >= templates.size():
		push_error("Invalid argument variant")
		return null

	var data: Dictionary = templates[variant]

	var argument := DebateArgument.new()
	argument.arg_type = arg_type
	argument.arg_name = data["title"]
	argument.content = data["content"]

	return argument


# Também dá pa usar precisamente esta lógica nos enemies
static func create_all() -> Array[DebateArgument]:
	var arguments: Array[DebateArgument] = []

	for arg_type in get_types():
		var templates := get_templates(arg_type)

		for i in templates.size():
			arguments.append(
				create_argument(arg_type, i)
			)

	return arguments
	
## Builds a pool from a list of types, in that exact order.
## Repeated types use successive variants, so [LOGIC, LOGIC] gives both Logic cards.
static func create_ordered(order: Array) -> Array[DebateArgument]:
	var result: Array[DebateArgument] = []
	var used := {}   # type -> how many variants already taken

	for t in order:
		var templates := get_templates(t)
		if templates.is_empty():
			continue
		var n: int = used.get(t, 0)
		result.append(create_argument(t, n % templates.size()))
		used[t] = n + 1

	return result
