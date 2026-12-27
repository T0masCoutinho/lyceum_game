
extends CanvasLayer
## A basic dialogue balloon for use with Dialogue Manager.


## The dialogue resource
@export var dialogue_resource: DialogueResource

## Start from a given cue when using balloon as a [Node] in a scene.
@export var start_from_cue: String = ""

## If running as a [Node] in a scene then auto start the dialogue.
@export var auto_start: bool = false

## If all other input is blocked as long as dialogue is shown.
@export var will_block_other_input: bool = true

## The action to use for advancing the dialogue
@export var next_action: StringName = &"ui_accept"

## The action to use to skip typing the dialogue
@export var skip_action: StringName = &"ui_cancel"


# ==========================================
# TEXTURAS DO FIGMA
# ==========================================

const BLUE_DIALOGUE = preload(
	"res://UI/Dialogues/dialogue_blue.png"
)

const RED_DIALOGUE = preload(
	"res://UI/Dialogues/dialogue_red.png"
)

const BLACK_DIALOGUE = preload(
	"res://UI/Dialogues/dialogue_black.png"
)

const BLUE_NAME = preload(
	"res://UI/Dialogues/name_blue.png"
)

const RED_NAME = preload(
	"res://UI/BlankOpponentNamePlate.png"
)

const BLACK_NAME = preload(
	"res://UI/Dialogues/name_black.png"
)


# ==========================================
# CONFIGURACAO VISUAL
# ==========================================

@export_group("Dialogue Layout")
@export var name_plate_top_offset: float = 30.0
@export var name_plate_side_margin: float = 12.0
@export var name_plate_width: float = 230.0
@export var name_plate_height: float = 55.0


# ==========================================
# REFERENCIAS AOS NOS
# ==========================================

## The base balloon anchor
@onready var balloon: Control = $Balloon

@onready var dialogue_background: TextureRect = (
	$Balloon/DialogueBackground
)

@onready var name_plate: TextureRect = (
	$Balloon/NamePlate
)

## The label showing the name of the currently speaking character
@onready var character_label: RichTextLabel = (
	find_child("CharacterLabel", true, false) as RichTextLabel
)

## The label showing the currently spoken dialogue
@onready var dialogue_label: DialogueLabel = (
	find_child("DialogueLabel", true, false) as DialogueLabel
)

## The menu of responses
@onready var responses_menu: DialogueResponsesMenu = (
	find_child("ResponsesMenu", true, false) as DialogueResponsesMenu
)

## Indicator to show that player can progress dialogue.
@onready var progress: Polygon2D = (
	find_child("Progress", true, false) as Polygon2D
)

## A sound player for voice lines (if they exist).
@onready var audio_stream_player: AudioStreamPlayer = (
	find_child("AudioStreamPlayer", true, false) as AudioStreamPlayer
)


# ==========================================
# ESTADO DO DIALOGO
# ==========================================

## Temporary game states
var temporary_game_states: Array = []

## See if we are waiting for the player
var is_waiting_for_input: bool = false

## See if we are running a long mutation and should hide the balloon
var will_hide_balloon: bool = false

## A dictionary to store any ephemeral variables
var locals: Dictionary = {}

var _locale: String = TranslationServer.get_locale()

var current_speaker: String = ""


## The current line
var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			apply_dialogue_line()
		else:
			# The dialogue has finished so close the balloon
			if owner == null:
				queue_free()
			else:
				hide()
	get:
		return dialogue_line


## A cooldown timer for delaying the balloon hide when encountering a mutation.
var mutation_cooldown: Timer = Timer.new()

var name_label: Label
const NAME_FONT = preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")

# ==========================================
# READY
# ==========================================

func _ready() -> void:
	balloon.hide()

	assert(
		dialogue_label != null,
		"DialogueLabel nao encontrado"
	)

	assert(
		responses_menu != null,
		"ResponsesMenu nao encontrado"
	)

	Engine.get_singleton(
		"DialogueManager"
	).mutated.connect(_on_mutated)

	# If the responses menu doesn't have a next action set, use this one
	if responses_menu.next_action.is_empty():
		responses_menu.next_action = next_action

	mutation_cooldown.timeout.connect(
		_on_mutation_cooldown_timeout
	)

	add_child(mutation_cooldown)

	# Criar AudioStreamPlayer se nao existir.
	if audio_stream_player == null:
		audio_stream_player = AudioStreamPlayer.new()
		audio_stream_player.name = "AudioStreamPlayer"
		add_child(audio_stream_player)

	# Manter as ligacoes existentes sem duplicar sinais.
	if not balloon.gui_input.is_connected(
		_on_balloon_gui_input
	):
		balloon.gui_input.connect(
			_on_balloon_gui_input
		)

	if not responses_menu.response_selected.is_connected(
		_on_responses_menu_response_selected
	):
		responses_menu.response_selected.connect(
			_on_responses_menu_response_selected
		)

	_configure_dialogue_ui()

	if auto_start:
		if not is_instance_valid(dialogue_resource):
			assert(
				false,
				DMConstants.get_error_message(
					DMConstants.ERR_MISSING_RESOURCE_FOR_AUTOSTART
				)
			)
		start()


# ==========================================
# CONFIGURAR UI
# ==========================================

func _configure_dialogue_ui() -> void:
	balloon.clip_contents = false

	dialogue_background.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	name_plate.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	# Garantir que a imagem de fundo acompanha o balao.
	dialogue_background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	dialogue_background.expand_mode = (
		TextureRect.EXPAND_IGNORE_SIZE
	)

	dialogue_background.stretch_mode = (
		TextureRect.STRETCH_SCALE
	)

	# A placa do nome e independente do fundo.
	name_plate.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	name_plate.expand_mode = (
		TextureRect.EXPAND_IGNORE_SIZE
	)

	name_plate.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)

	name_plate.size = Vector2(
		name_plate_width,
		name_plate_height
	)

	# Esconder o label antigo porque o nome ja esta no PNG.
	if character_label != null:
		character_label.hide()

	# Estado inicial: narrador sem nome.
	dialogue_background.texture = BLACK_DIALOGUE
	name_plate.hide()

	# Reposicionar a placa se o tamanho do balao mudar.
	if not balloon.resized.is_connected(
		_update_name_plate_position
	):
		balloon.resized.connect(
			_update_name_plate_position
	)
	
	name_label = Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	name_label.add_theme_font_override("font", NAME_FONT)
	name_label.add_theme_font_size_override("font_size", 26)
	name_label.add_theme_color_override("font_color", Color("#f5e9bb"))
	name_plate.add_child(name_label)
	name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	name_label.visible = false


# ==========================================
# ESTILO DE CADA PERSONAGEM
# ==========================================

func _apply_speaker_style() -> void:
	if dialogue_line == null:
		return

	var speaker: String = (
		dialogue_line.character.strip_edges().to_lower()
	)

	current_speaker = speaker

		# Por defeito, narrador desconhecido.
	dialogue_background.texture = BLACK_DIALOGUE
	name_plate.hide()
	name_label.visible = false

	match speaker:
		"atlas", "player":
			dialogue_background.texture = BLUE_DIALOGUE
			name_plate.texture = BLUE_NAME
			print("AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA")
			name_plate.show()

		"phoenix", "opponent":
			dialogue_background.texture = RED_DIALOGUE
			name_plate.texture = RED_NAME
			name_plate.show()

			var level: LevelData = GameState.selected_level
			print("PLATE -> level: ", level, " | opponent name: ", level.opponent.display_name if level != null and level.opponent != null else "none")
			if level != null and level.opponent != null:
				name_label.text = level.opponent.display_name.to_upper()
			else:
				name_label.text = "PHOENIX"   # tutorial fallback
			name_label.visible = true

		"aphidnos":
			dialogue_background.texture = BLACK_DIALOGUE
			name_plate.texture = BLACK_NAME
			name_plate.show()

		"narrator", "narrador", "", "???":
			dialogue_background.texture = BLACK_DIALOGUE
			name_plate.hide()

		_:
			dialogue_background.texture = BLACK_DIALOGUE
			name_plate.hide()

	# Nunca mostrar o CharacterLabel antigo.
	if character_label != null:
		character_label.hide()

	_update_name_plate_position()


# ==========================================
# POSICIONAR PLACA DO NOME
# ==========================================

func _update_name_plate_position() -> void:
	if not is_instance_valid(name_plate):
		return

	if not is_instance_valid(balloon):
		return

	if not name_plate.visible:
		return

	var balloon_width: float = balloon.size.x
	var plate_width: float = name_plate.size.x

	var x: float = name_plate_side_margin

	match current_speaker:
		"atlas", "player":
			# Placa a esquerda.
			x = name_plate_side_margin

		"phoenix", "opponent":
			# Placa a direita.
			x = balloon_width - plate_width - name_plate_side_margin

		"aphidnos":
			# Placa centrada.
			x = (balloon_width - plate_width) / 2.0

	name_plate.position = Vector2(
		x,
		-name_plate_top_offset
	)


# ==========================================
# PROCESS
# ==========================================

func _process(_delta: float) -> void:
	if is_instance_valid(dialogue_line):
		if progress != null:
			progress.visible = (
				not dialogue_label.is_typing
				and dialogue_line.responses.size() == 0
				and not dialogue_line.has_tag("voice")
			)


func _unhandled_input(_event: InputEvent) -> void:
	# Only the balloon is allowed to handle input while it's showing
	if will_block_other_input:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	## Detect a change of locale and update the current dialogue line to show the new language
	if (
		what == NOTIFICATION_TRANSLATION_CHANGED
		and _locale != TranslationServer.get_locale()
		and is_instance_valid(dialogue_label)
	):
		_locale = TranslationServer.get_locale()

		var visible_ratio: float = dialogue_label.visible_ratio

		await dialogue_line.refresh()

		if visible_ratio < 1:
			dialogue_label.skip_typing()


# ==========================================
# START
# ==========================================

## Start some dialogue
func start(
	with_dialogue_resource: DialogueResource = null,
	cue: String = "",
	extra_game_states: Array = []
) -> void:
	temporary_game_states = [self] + extra_game_states
	is_waiting_for_input = false

	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource

	if not cue.is_empty():
		start_from_cue = cue

	dialogue_line = await dialogue_resource.get_next_dialogue_line(
		start_from_cue,
		temporary_game_states
	)

	show()


# ==========================================
# APPLY DIALOGUE LINE
# ==========================================

## Apply any changes to the balloon given a new [DialogueLine].
func apply_dialogue_line() -> void:
	mutation_cooldown.stop()

	if progress != null:
		progress.hide()

	is_waiting_for_input = false

	balloon.focus_mode = Control.FOCUS_ALL
	balloon.grab_focus()

	# Atualizar o estilo antes de mostrar o texto.
	_apply_speaker_style()

	dialogue_label.hide()
	dialogue_label.dialogue_line = dialogue_line

	responses_menu.hide()
	responses_menu.responses = dialogue_line.responses

	# Show our balloon
	balloon.show()
	will_hide_balloon = false

	dialogue_label.show()

	if not dialogue_line.text.is_empty():
		dialogue_label.type_out()
		await dialogue_label.finished_typing

	# Wait for next line
	if dialogue_line.has_tag("voice"):
		audio_stream_player.stream = load(
			dialogue_line.get_tag_value("voice")
		)

		audio_stream_player.play()
		await audio_stream_player.finished

		next(dialogue_line.next_id)

	elif dialogue_line.responses.size() > 0:
		balloon.focus_mode = Control.FOCUS_NONE
		responses_menu.show()

	elif dialogue_line.time != "":
		var time: float = (
			dialogue_line.text.length() * 0.02
			if dialogue_line.time == "auto"
			else dialogue_line.time.to_float()
		)

		await get_tree().create_timer(time).timeout
		next(dialogue_line.next_id)

	else:
		is_waiting_for_input = true
		balloon.focus_mode = Control.FOCUS_ALL
		balloon.grab_focus()


# ==========================================
# NEXT
# ==========================================

## Go to the next line
func next(next_id: String) -> void:
	dialogue_line = await dialogue_resource.get_next_dialogue_line(
		next_id,
		temporary_game_states
	)


#region Signals


func _on_mutation_cooldown_timeout() -> void:
	if will_hide_balloon:
		will_hide_balloon = false
		balloon.hide()


func _on_mutated(mutation: Dictionary) -> void:
	if not mutation.is_inline:
		is_waiting_for_input = false
		will_hide_balloon = true
		mutation_cooldown.start(0.1)


func _on_balloon_gui_input(event: InputEvent) -> void:
	# See if we need to skip typing of the dialogue
	if dialogue_label.is_typing:
		var mouse_was_clicked: bool = (
			event is InputEventMouseButton
			and event.button_index == MOUSE_BUTTON_LEFT
			and event.is_pressed()
		)

		var skip_button_was_pressed: bool = (
			event.is_action_pressed(skip_action)
		)

		if mouse_was_clicked or skip_button_was_pressed:
			get_viewport().set_input_as_handled()
			dialogue_label.skip_typing()
			return

	if not is_waiting_for_input:
		return

	if dialogue_line.responses.size() > 0:
		return

	# When there are no response options the balloon itself is the clickable thing
	get_viewport().set_input_as_handled()

	if (
		event is InputEventMouseButton
		and event.is_pressed()
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		next(dialogue_line.next_id)

	elif (
		event.is_action_pressed(next_action)
		and get_viewport().gui_get_focus_owner() == balloon
	):
		next(dialogue_line.next_id)


func _on_responses_menu_response_selected(
	response: DialogueResponse
) -> void:
	next(response.next_id)


#endregion
