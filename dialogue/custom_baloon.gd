extends CanvasLayer
## A basic dialogue balloon for use with Dialogue Manager.

@export var atlas_name_offset_x: float = 60.0
@export var phoenix_name_offset_x: float = -60.0

@export_group("Opponent Nameplate")
# Confirma o nome exato do ficheiro blank na pasta UI.
@export_file("*.png") var opponent_blank_nameplate_path: String = "res://UI/BlankOpponentNamePlate.png"
@export var opponent_display_name: String = "Phoenix"
@export var opponent_name_font_size: int = 26
@export var opponent_name_text_offset: Vector2 = Vector2(15.0, 9.0)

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

@onready var dialogue_click_sfx: AudioStreamPlayer = AudioStreamPlayer.new()

const DIALOGUE_CLICK_SOUND: AudioStream = preload(
	"res://sounds/sfx/universfield-click-button-dialogue.mp3"
)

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
	"res://UI/Dialogues/name_red.png"
)

# Fonte usada no nome dinamico do adversario.
const OPPONENT_PLATE_FONT = preload(
	"res://fonts/caesar-dressing/CaesarDressing-Regular.ttf"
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
@export var balloon_max_width: float = 900.0
@export var balloon_height: float = 205.0
@export var balloon_side_margin: float = 20.0
@export var balloon_bottom_margin: float = 25.0
@export var text_margin_left: int = 105
@export var text_margin_right: int = 105
@export var text_margin_top: int = 55
@export var text_margin_bottom: int = 40

@export_group("Text and Continue Indicator")
@export_range(10, 40, 1) var dialogue_font_size: int = 23
@export var pillar_texture: Texture2D
@export var pillar_size: Vector2 = Vector2(26.0, 34.0)
@export var pillar_right_margin: float = 65.0
@export var pillar_bottom_margin: float = 18.0
@export_range(0.2, 2.0, 0.1) var pillar_blink_duration: float = 0.7


# ==========================================
# REFERENCIAS AOS NOS
# ==========================================

## The base balloon anchor
var balloon: Control
var dialogue_background: TextureRect
var name_plate: TextureRect
var opponent_name_text: RichTextLabel
var text_container: MarginContainer
var pillar_indicator: TextureRect
var pillar_blink_tween: Tween

## The label showing the name of the currently speaking character
var character_label: RichTextLabel

## The label showing the currently spoken dialogue
var dialogue_label: DialogueLabel

## The menu of responses
var responses_menu: DialogueResponsesMenu

## Indicator to show that player can progress dialogue.
var progress: Polygon2D

## A sound player for voice lines (if they exist).
var audio_stream_player: AudioStreamPlayer


# ==========================================
# ENCONTRAR NOS DA CENA
# ==========================================

func _resolve_nodes() -> bool:
	# Procurar os nos pelos nomes, independentemente do caminho.
	balloon = find_child("Balloon", true, false) as Control
	dialogue_label = find_child("DialogueLabel", true, false) as DialogueLabel
	responses_menu = find_child("ResponsesMenu", true, false) as DialogueResponsesMenu
	character_label = find_child("CharacterLabel", true, false) as RichTextLabel
	progress = find_child("Progress", true, false) as Polygon2D
	audio_stream_player = find_child("AudioStreamPlayer", true, false) as AudioStreamPlayer

	# As cenas geradas pelo addon podem usar outros nomes.
	if responses_menu == null:
		responses_menu = _find_responses_menu(self)

	# Se o Control principal tem outro nome, usar o ancestral do DialogueLabel.
	if balloon == null and dialogue_label != null:
		var ancestor: Node = dialogue_label.get_parent()
		while ancestor != null and ancestor.get_parent() != self:
			ancestor = ancestor.get_parent()
		if ancestor is Control:
			balloon = ancestor as Control

	if balloon == null:
		push_error("CustomBalloon: nao foi encontrado nenhum Control para o Balloon. Confirma a arvore do .tscn.")
		return false

	dialogue_background = find_child("DialogueBackground", true, false) as TextureRect
	name_plate = find_child("NamePlate", true, false) as TextureRect
	if dialogue_label != null:
		var parent_node: Node = dialogue_label.get_parent()
		while parent_node != null and not (parent_node is MarginContainer):
			parent_node = parent_node.get_parent()
		text_container = parent_node as MarginContainer

	# Criar as texturas visuais se a cena ainda nao tiver estes nos.
	if dialogue_background == null:
		dialogue_background = TextureRect.new()
		dialogue_background.name = "DialogueBackground"
		balloon.add_child(dialogue_background)
		balloon.move_child(dialogue_background, 0)

	if name_plate == null:
		name_plate = TextureRect.new()
		name_plate.name = "NamePlate"
		balloon.add_child(name_plate)
		# Colocar a placa por cima do fundo, mas antes do texto.
		balloon.move_child(name_plate, 1)

	if dialogue_label == null:
		push_error("CustomBalloon: DialogueLabel nao encontrado.")
		return false

	if responses_menu == null:
		push_error("CustomBalloon: DialogueResponsesMenu nao encontrado. Adiciona o menu de respostas da cena balloon.tscn original.")
		return false

	return true


func _find_responses_menu(root: Node) -> DialogueResponsesMenu:
	for child in root.get_children():
		if child is DialogueResponsesMenu:
			return child as DialogueResponsesMenu
		var found: DialogueResponsesMenu = _find_responses_menu(child)
		if found != null:
			return found
	return null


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

# A revelacao mantem-se entre instancias do balao durante o jogo.
# Para voltar ao estado desconhecido num novo jogo, usar reset_narrator_identity().
static var aphidnos_revealed: bool = false


static func reset_narrator_identity() -> void:
	aphidnos_revealed = false


## The current line
var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			apply_dialogue_line()
		else:
			# The dialogue has finished so close the balloon
			_hide_pillar_indicator()
			if owner == null:
				queue_free()
			else:
				hide()
	get:
		return dialogue_line


## A cooldown timer for delaying the balloon hide when encountering a mutation.
var mutation_cooldown: Timer = Timer.new()


# ==========================================
# READY
# ==========================================

func _ready() -> void:
		# Som de avancar dialogo
	dialogue_click_sfx.stream = DIALOGUE_CLICK_SOUND
	dialogue_click_sfx.volume_db = -6.0
	dialogue_click_sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(dialogue_click_sfx)
	
	if not _resolve_nodes():
		return

	balloon.hide()

	Engine.get_singleton("DialogueManager").mutated.connect(_on_mutated)

	# If the responses menu doesn't have a next action set, use this one
	if responses_menu.next_action.is_empty():
		responses_menu.next_action = next_action

	mutation_cooldown.timeout.connect(_on_mutation_cooldown_timeout)
	add_child(mutation_cooldown)

	# Preparar o indicador de continuacao.
	_create_pillar_indicator()

	# Criar AudioStreamPlayer se nao existir.
	if audio_stream_player == null:
		audio_stream_player = AudioStreamPlayer.new()
		audio_stream_player.name = "AudioStreamPlayer"
		add_child(audio_stream_player)

	# Manter as ligacoes existentes sem duplicar sinais.
	if not balloon.gui_input.is_connected(_on_balloon_gui_input):
		balloon.gui_input.connect(_on_balloon_gui_input)

	if not responses_menu.response_selected.is_connected(
		_on_responses_menu_response_selected
	):
		responses_menu.response_selected.connect(
			_on_responses_menu_response_selected
		)

	_configure_dialogue_ui()
	if not GameSettings.settings_changed.is_connected(_refresh_dialogue_font):
		GameSettings.settings_changed.connect(_refresh_dialogue_font)
	_position_dialogue_balloon()
	if not get_viewport().size_changed.is_connected(_position_dialogue_balloon):
		get_viewport().size_changed.connect(_position_dialogue_balloon)

	if auto_start:
		if not is_instance_valid(dialogue_resource):
			push_error("CustomBalloon: falta atribuir dialogue_resource para auto_start.")
			return
		start()


# ==========================================
# CONFIGURAR UI
# ==========================================

func _configure_dialogue_ui() -> void:
	balloon.clip_contents = false
	balloon.top_level = true

	# A imagem deve ficar por tras do texto e da placa.
	balloon.move_child(dialogue_background, 0)
	balloon.move_child(name_plate, 1)
	_configure_text_layout()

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

	# O CharacterLabel antigo fica escondido: o nome dinamico vive
	# dentro do proprio name_plate, garantindo o alinhamento.
	if character_label != null:
		character_label.hide()

	_setup_opponent_name_text()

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


# ==========================================
# NOME DINAMICO DO ADVERSARIO
# ==========================================

func _setup_opponent_name_text() -> void:
	if opponent_name_text != null:
		return
	opponent_name_text = RichTextLabel.new()
	opponent_name_text.name = "DynamicOpponentName"
	opponent_name_text.bbcode_enabled = true
	opponent_name_text.scroll_active = false
	opponent_name_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opponent_name_text.fit_content = false
	opponent_name_text.add_theme_font_override("normal_font", OPPONENT_PLATE_FONT)
	opponent_name_text.add_theme_font_size_override("normal_font_size", opponent_name_font_size)
	name_plate.add_child(opponent_name_text)
	_position_opponent_name_text()
	opponent_name_text.hide()


func _position_opponent_name_text() -> void:
	if not is_instance_valid(opponent_name_text) or not is_instance_valid(name_plate):
		return
	opponent_name_text.set_anchors_preset(Control.PRESET_TOP_LEFT)
	opponent_name_text.position = opponent_name_text_offset
	opponent_name_text.size = Vector2(
		name_plate.size.x,
		maxf(1.0, name_plate.size.y - opponent_name_text_offset.y)
	)
	opponent_name_text.add_theme_font_size_override("normal_font_size", opponent_name_font_size)


func _show_opponent_name(raw_name: String) -> void:
	if opponent_name_text == null:
		return
	var actual_name: String = raw_name.strip_edges()
	if actual_name.to_lower() == "opponent" or actual_name.is_empty():
		var level: LevelData = GameState.selected_level
		if level != null and level.opponent != null \
				and level.opponent.display_name.strip_edges() != "":
			actual_name = level.opponent.display_name
		else:
			actual_name = opponent_display_name
	# Evitar que caracteres BBCode no nome sejam interpretados como tags.
	actual_name = actual_name.replace("[", "［").replace("]", "］")
	opponent_name_text.text = (
		"[center][color=#E3B568]•[/color]  "
		+ "[color=#F5E9BB]" + actual_name.to_upper() + "[/color]"
		+ "  [color=#E3B568]•[/color][/center]"
	)
	_position_opponent_name_text()
	opponent_name_text.show()


# ==========================================
# AJUSTAR TEXTO AOS LIMITES DA MOLDURA
# ==========================================

func _configure_text_layout() -> void:
	if text_container == null:
		push_error("CustomBalloon: MarginContainer do texto nao encontrado.")
		return

	# Manter toda a area de texto dentro da moldura dourada.
	text_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text_container.add_theme_constant_override("margin_left", text_margin_left)
	text_container.add_theme_constant_override("margin_right", text_margin_right)
	text_container.add_theme_constant_override("margin_top", text_margin_top)
	text_container.add_theme_constant_override("margin_bottom", text_margin_bottom)

	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_label.add_theme_font_size_override("normal_font_size", dialogue_font_size)
	_refresh_dialogue_font()


func _refresh_dialogue_font() -> void:
	if not is_instance_valid(dialogue_label):
		return
	dialogue_label.add_theme_font_override("normal_font", GameSettings.get_dialogue_font())


# ==========================================
# POSICIONAR O BALAO NO FUNDO DO ECRA
# ==========================================

func _position_dialogue_balloon() -> void:
	if not is_instance_valid(balloon):
		return

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var target_width: float = minf(
		balloon_max_width,
		maxf(100.0, viewport_size.x - balloon_side_margin * 2.0)
	)
	var target_height: float = minf(
		balloon_height,
		maxf(80.0, viewport_size.y - balloon_bottom_margin)
	)

	# top_level evita herdar a posicao de outros Control.
	balloon.top_level = true
	balloon.set_anchors_preset(Control.PRESET_TOP_LEFT)
	balloon.custom_minimum_size = Vector2.ZERO
	balloon.scale = Vector2.ONE
	balloon.size = Vector2(target_width, target_height)
	balloon.position = Vector2(
		(viewport_size.x - target_width) / 2.0,
		viewport_size.y - target_height - balloon_bottom_margin
	)

	# Ajustar tambem os filhos depois do tamanho final.
	dialogue_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_configure_text_layout()
	_update_name_plate_position()
	_position_pillar_indicator()


# ==========================================
# INDICADOR DE CONTINUACAO
# ==========================================

func _create_pillar_indicator() -> void:
	pillar_indicator = TextureRect.new()
	pillar_indicator.name = "PillarIndicator"
	pillar_indicator.texture = pillar_texture
	pillar_indicator.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pillar_indicator.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pillar_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pillar_indicator.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pillar_indicator.size = pillar_size
	pillar_indicator.hide()
	balloon.add_child(pillar_indicator)
	_position_pillar_indicator()


func _position_pillar_indicator() -> void:
	if not is_instance_valid(pillar_indicator) or not is_instance_valid(balloon):
		return
	pillar_indicator.size = pillar_size
	pillar_indicator.position = Vector2(
		balloon.size.x - pillar_size.x - pillar_right_margin,
		balloon.size.y - pillar_size.y - pillar_bottom_margin
	)


func _show_pillar_indicator() -> void:
	if not is_instance_valid(pillar_indicator) or pillar_indicator.texture == null:
		return
	_hide_pillar_indicator()
	pillar_indicator.show()
	pillar_indicator.modulate.a = 1.0
	pillar_blink_tween = create_tween().set_loops()
	pillar_blink_tween.tween_property(
		pillar_indicator, "modulate:a", 0.25, pillar_blink_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pillar_blink_tween.tween_property(
		pillar_indicator, "modulate:a", 1.0, pillar_blink_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _hide_pillar_indicator() -> void:
	if pillar_blink_tween != null and pillar_blink_tween.is_valid():
		pillar_blink_tween.kill()
	pillar_blink_tween = null
	if is_instance_valid(pillar_indicator):
		pillar_indicator.hide()
		pillar_indicator.modulate.a = 1.0


# ==========================================
# ESTILO DE CADA PERSONAGEM
# ==========================================

func _apply_speaker_style() -> void:
	if dialogue_line == null:
		return

	var speaker: String = dialogue_line.character.strip_edges().to_lower()
	var spoken_text: String = dialogue_line.text.to_lower()
	# As etiquetas BBCode nao devem impedir a revelacao do nome.
	var bbcode_pattern := RegEx.new()
	bbcode_pattern.compile("\\[[^\\]]*\\]")
	spoken_text = bbcode_pattern.sub(spoken_text, "", true)

	# O narrador revela a sua identidade na frase do tutorial.
	# A revelacao fica guardada mesmo quando o Dialogue Manager cria outro balao.
	if "i am aphidnos" in spoken_text or "i'm aphidnos" in spoken_text:
		aphidnos_revealed = true

	# Se a fala nao tem personagem, assumir narrador.
	# Depois da revelacao, o narrador passa a mostrar APHIDNOS.
	if speaker in ["", "narrator", "narrador", "???"]:
		speaker = "aphidnos" if aphidnos_revealed else "narrator"

	current_speaker = speaker

	# Por defeito, narrador desconhecido.
	dialogue_background.texture = BLACK_DIALOGUE
	name_plate.hide()
	if opponent_name_text != null:
		opponent_name_text.hide()

	match speaker:
		"atlas", "player":
			dialogue_background.texture = BLUE_DIALOGUE
			name_plate.texture = BLUE_NAME
			name_plate.show()

		"phoenix", "opponent":
			dialogue_background.texture = RED_DIALOGUE
			# Nome dinamico sobre a imagem blank da pasta UI.
			var blank_texture: Texture2D = load(opponent_blank_nameplate_path) as Texture2D
			if blank_texture == null:
				push_warning("Nameplate blank nao encontrado: " + opponent_blank_nameplate_path)
				name_plate.texture = RED_NAME
			else:
				name_plate.texture = blank_texture
			name_plate.show()
			_show_opponent_name(dialogue_line.character)

		"aphidnos":
			dialogue_background.texture = BLACK_DIALOGUE
			name_plate.texture = BLACK_NAME
			name_plate.show()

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
	_position_opponent_name_text()
	
	var speaker: String = dialogue_line.character.to_lower()

	match speaker:
		"atlas", "player":
			name_plate.position.x += atlas_name_offset_x
		"phoenix", "opponent":
			name_plate.position.x += phoenix_name_offset_x


# ==========================================
# PROCESS
# ==========================================

func _process(_delta: float) -> void:
	# O indicador antigo do addon e substituido pelo Pilar.
	if progress != null:
		progress.hide()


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
	if balloon == null or dialogue_label == null or responses_menu == null:
		push_error("CustomBalloon: estrutura incompleta. Confirma os nos da cena.")
		return
	temporary_game_states = [self] + extra_game_states
	is_waiting_for_input = false

	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource

	if not cue.is_empty():
		start_from_cue = cue

	if not is_instance_valid(dialogue_resource):
		push_error("CustomBalloon: falta dialogue_resource.")
		return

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
	_hide_pillar_indicator()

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
	_position_dialogue_balloon()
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
		_show_pillar_indicator()


# ==========================================
# NEXT
# ==========================================

## Go to the next line
func next(next_id: String) -> void:
	_hide_pillar_indicator()
	dialogue_line = await dialogue_resource.get_next_dialogue_line(
		next_id,
		temporary_game_states
	)


#region Signals


func _on_mutation_cooldown_timeout() -> void:
	if will_hide_balloon:
		will_hide_balloon = false
		_hide_pillar_indicator()
		balloon.hide()


func _on_mutated(mutation: Dictionary) -> void:
	if not mutation.is_inline:
		_hide_pillar_indicator()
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

	if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
		_play_dialogue_click()
		next(dialogue_line.next_id)
	elif event.is_action_pressed(next_action) and get_viewport().gui_get_focus_owner() == balloon:
		_play_dialogue_click()
		next(dialogue_line.next_id)

func _on_responses_menu_response_selected(
	response: DialogueResponse
) -> void:
	next(response.next_id)

func _play_dialogue_click() -> void:
	dialogue_click_sfx.stop()
	dialogue_click_sfx.play()

#endregion
