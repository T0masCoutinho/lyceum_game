
extends RefCounted
class_name ArgumentDialogue


static func show_argument(
	speaker: String,
	argument: DebateArgument
) -> void:
	if argument == null:
		return

	# Impedir que o conteudo crie linhas adicionais
	# na sintaxe do Dialogue Manager.
	var content: String = argument.content
	content = content.replace("\r", " ")
	content = content.replace("\n", " ")
	content = content.strip_edges()

	if content.is_empty():
		return

	var dialogue_text: String = (
		"~ start\n"
		+ speaker + ": " + content + "\n"
		+ "=> END"
	)

	var resource: DialogueResource = (
		DialogueManager.create_resource_from_text(dialogue_text)
		as DialogueResource
	)

	if resource == null:
		return

	DialogueManager.show_dialogue_balloon(
		resource,
		"start"
	)

	await DialogueManager.dialogue_ended
