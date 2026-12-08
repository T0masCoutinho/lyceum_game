
extends Node2D

var tutorial_step: int = 0
var is_player_turn: bool = false
var dialogue_resource = preload("res://dialogue/scene_1.dialogue")


@onready var combo_ui = $HUDlayer/HUDcontainer/ComboUI

# chart
@onready var chart_button: TextureButton = $HUDlayer/HUDcontainer/ChartButton
@onready var chart_overlay: Control = $HUDlayer/HUDcontainer/ChartOverlay
@onready var close_chart_button: Button = $HUDlayer/HUDcontainer/ChartOverlay/ChartPopup/CloseButton
@onready var chart_popup: Control = $HUDlayer/HUDcontainer/ChartOverlay/ChartPopup
@onready var chart_texture: TextureRect = $HUDlayer/HUDcontainer/ChartOverlay/ChartPopup/ChartTexture

# arguments
var argument_queue: ArgumentQueue = ArgumentQueue.new()
var selected_argument: int = -1
var state_flag: bool = false

enum Phase { TUTORIAL, PLAYER_ARGUES, PLAYER_COUNTERS }

var phase: Phase = Phase.TUTORIAL
var opponent_arg: DebateArgument = null

# Debate variables
var state: DebateState
var opponent_log := OpponentLog.new()

# Points Variables
var player_points: int = 0
var opponent_points: int = 0

@export var library: ArgumentLibrary

@onready var card_panels: Array[ArgumentCard] = [
	$HUDlayer/argument_1,
	$HUDlayer/argument_2,
	$HUDlayer/argument_3
]

var hand: Array[DebateArgument] = []
var selected_index: int = -1
var submitting: bool = false
const CHART_CLOSE_OFFSET := Vector2(-100.0, 65.0)

var showing_argument_dialogue: bool = false
var tutorial_completion_started: bool = false


# COMBO

func _on_combo_changed(player_combo: int, opponent_combo: int) -> void:
	print("combo  player ", player_combo, "  opponent ", opponent_combo) # To see current combos in the terminal
	combo_ui.update_combo(player_combo)
	


# Apenas para testar o combo
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_2:
				combo_ui.update_combo(2)
			KEY_3:
				combo_ui.update_combo(3)
			KEY_4:
				combo_ui.update_combo(4)
			KEY_1:
				combo_ui.update_combo(1)
			KEY_0:
				combo_ui.update_combo(0)


# ARGUMENT CARDS

# Clicar no painel expandido submete o argumento
func _on_argument_card_submitted(index: int) -> void:
	if submitting:
		return

	if index < 0 or index >= hand.size():
		return

	if index >= card_panels.size():
		return

	if not card_panels[index].is_visible_in_tree():
		return

	selected_index = index
	_on_submit_button_pressed()
	
func _center_chart_popup() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size

	# Tamanho máximo do popup em relação ao ecrã
	var max_size := viewport_size * Vector2(0.65, 0.85)

	# Tamanho original da textura
	var texture_size := chart_texture.texture.get_size()

	# Ajustar sem distorcer a imagem
	var scale_factor: float = minf(
		max_size.x / texture_size.x,
		max_size.y / texture_size.y
	)

	var popup_size := texture_size * scale_factor

	# Ignorar os offsets e anchors anteriores
	chart_popup.set_anchors_preset(Control.PRESET_TOP_LEFT)
	chart_popup.position = Vector2.ZERO
	chart_popup.scale = Vector2.ONE

	# Aplicar tamanho calculado
	chart_popup.size = popup_size

	# Fazer a textura preencher o popup
	chart_texture.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	chart_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chart_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	# Centrar no ecrã
	chart_popup.position = (viewport_size - popup_size) / 2.0
	
	var close_button: Button = chart_popup.get_node("CloseButton")

	close_button.custom_minimum_size = Vector2.ZERO
	close_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	close_button.size = Vector2(55, 55)

	close_button.position = Vector2(
		popup_size.x - close_button.size.x,
		0.0
	) + CHART_CLOSE_OFFSET


func _on_chart_viewport_resized() -> void:
	_resize_chart_overlay()
	_center_chart_popup()


func _resize_chart_overlay() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size

	chart_overlay.top_level = true
	chart_overlay.set_anchors_preset(Control.PRESET_TOP_LEFT)
	chart_overlay.position = Vector2.ZERO
	chart_overlay.scale = Vector2.ONE
	chart_overlay.size = viewport_size

	var dim: ColorRect = chart_overlay.get_node("dim")

	dim.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)
	
	

	# Estender ligeiramente para além dos limites
	# para eliminar eventuais margens
	dim.offset_top = -10.0
	dim.offset_left = -10.0
	dim.offset_right = 10.0
	dim.offset_bottom = 10.0
	
	# HELPER FUNC PARA POSICIONAR O CARD DO OPPONENT
func OPPONENT_CARD_POS() -> Vector2:
	return get_viewport_rect().size * Vector2(0.7, 0.3)   # tune to sit by the opponent
# =========================
# READY
# =========================

func _ready() -> void:
	MusicManager.play_battle()
	#chart
	get_viewport().size_changed.connect(_on_chart_viewport_resized)
	assert(chart_overlay != null, "ChartOverlay nao encontrado")
	assert(close_chart_button != null, "CloseButton nao encontrado")
	assert(chart_button != null, "ChartButton nao encontrado")
	chart_overlay.visible = false
	_resize_chart_overlay()
	_center_chart_popup()

	if not chart_button.pressed.is_connected(_on_chart_button_pressed):
		chart_button.pressed.connect(_on_chart_button_pressed)
	if not close_chart_button.pressed.is_connected(_on_chart_exit_pressed):
		close_chart_button.pressed.connect(_on_chart_exit_pressed)

	assert(library != null, "Assign the library in the inspector")

	# Primeiro criar o estado do debate.
	state = DebateState.new(
		preload("res://debate/data/opponents/level_1.tres")
	)

	# Criar uma cópia do adversário para não alterar o recurso original.
	state.opponent = state.opponent.duplicate(true)

	# Substituir os argumentos antigos pelos templates.
	state.opponent.pool = ArgumentGenerator.create_ordered([
		TypeChart.Type.LOGIC,
		TypeChart.Type.RELIGION,
		TypeChart.Type.ETHICS,
		TypeChart.Type.SOCIETY,
	])

	# Confirmar que o adversário tem argumentos.
	assert(
		not state.opponent.pool.is_empty(),
		"Opponent pool is empty!"
	)

	# Ligar os sinais.
	state.point_won.connect(_on_point_won)
	state.combo_changed.connect(_on_combo_changed)

	# Ligar os cartões.
	for i in card_panels.size():
		var card := card_panels[i]

		assert(
			card != null,
			"ArgumentCard não encontrado no índice " + str(i)
		)

		if not card.argument_submitted.is_connected(_on_argument_card_submitted.bind(i)):
			card.argument_submitted.connect(_on_argument_card_submitted.bind(i))

	# Esconder o botão de submissão antigo.
	$HUDlayer/HUDcontainer/SubmitButton.hide()

	# Iniciar tutorial.
	if not DialogueManager.dialogue_ended.is_connected(_on_dialogue_ended):
		DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	DialogueManager.show_dialogue_balloon(
		dialogue_resource,
		"start"
	)

	print("=== TESTE ARGUMENT CARDS ===")
	print("HUDlayer existe: ", has_node("HUDlayer"))
	print("Argument 1: ", get_node_or_null("HUDlayer/argument_1"))
	print("Argument 2: ", get_node_or_null("HUDlayer/argument_2"))
	print("Argument 3: ", get_node_or_null("HUDlayer/argument_3"))

# =========================
# DIALOGUE / TUTORIAL
# =========================

func _on_dialogue_ended(resource: DialogueResource) -> void:
	# As falas dinamicas dos argumentos nao avancam o tutorial.
	if showing_argument_dialogue:
		return

	if tutorial_step == 0:
		$DebateBackground.visible = true
		$player.visible = true
		$oponent.visible = true

		tutorial_step += 1

		DialogueManager.show_dialogue_balloon(
			dialogue_resource,
			"start"
		)

	elif tutorial_step == 1:
		tutorial_step += 1
		is_player_turn = true
		_deal_hand()

	elif tutorial_step == 7:
		tutorial_step += 1
		_start_debate()


# Mantida para não quebrar ligações antigas.
# Recomenda-se desligar os sinais antigos no editor
func _on_argument_gui_input(
	event: InputEvent,
	argument_id: int
) -> void:
	pass


# SUBMIT ARGUMENT

# Apresenta o argumento no CustomBalloon e espera pelo jogador.
func _show_debate_argument(speaker: String, argument: DebateArgument) -> void:
	if argument == null:
		return

	showing_argument_dialogue = true
	await ArgumentDialogue.show_argument(speaker, argument)
	showing_argument_dialogue = false


func _on_submit_button_pressed() -> void:
	if submitting:
		return

	if selected_index < 0 or selected_index >= hand.size():
		return

	submitting = true

	var played := hand[selected_index]

	_hide_hand()

	$HUDlayer/HUDcontainer/SubmitButton.hide()

	match phase:
		Phase.TUTORIAL:
			# Primeiro o jogador fala, depois o adversario responde.
			await _show_debate_argument("Atlas", played)

			var counter: DebateArgument = state.opponent_counter(played)
			opponent_log.record(counter)

			$HUDlayer/opponent_card.set_argument(counter)
			$HUDlayer/opponent_card.show_bubble()
			await _show_debate_argument("Phoenix", counter)

			state.resolve_round(played, counter)

			DialogueManager.show_dialogue_balloon(
				dialogue_resource,
				"start"
			)

			$HUDlayer/HUDcontainer/ChartButton.visible = true

			tutorial_step += 1

			# A próxima mão será desbloqueada em _deal_hand().

		Phase.PLAYER_ARGUES:
			await _show_debate_argument("Atlas", played)

			var counter: DebateArgument = state.opponent_counter(played)
			opponent_log.record(counter)

			$HUDlayer/opponent_card.set_argument(counter)
			$HUDlayer/opponent_card.show_bubble()
			await _show_debate_argument("Phoenix", counter)

			state.resolve_round(played, counter)

			await get_tree().create_timer(2.0).timeout

			_begin_player_counters()

		Phase.PLAYER_COUNTERS:
			# O adversario ja falou ao iniciar esta fase.
			await _show_debate_argument("Atlas", played)
			state.resolve_round(played, opponent_arg)

			await get_tree().create_timer(2.0).timeout

			_begin_player_argues()


# CHART

func _on_chart_button_pressed() -> void:
	_resize_chart_overlay()

	chart_overlay.show()
	_center_chart_popup()

	if tutorial_step == 3:
		tutorial_step += 1
		$HUDlayer/opponent_card.hide_bubble()
		state_flag = true

		DialogueManager.show_dialogue_balloon(
			dialogue_resource,
			"start"
		)


func _on_chart_exit_pressed() -> void:
	chart_overlay.visible = false

	if tutorial_step == 4:
		tutorial_step += 1
		DialogueManager.show_dialogue_balloon(
			dialogue_resource,
			"start"
		)


func _on_chart_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var popup: Control = $HUDlayer/HUDcontainer/ChartOverlay/ChartPopup
			var popup_rect: Rect2 = popup.get_global_rect()

			if not popup_rect.has_point(chart_overlay.get_global_mouse_position()):
				_on_chart_exit_pressed()

# OPPONENT INFO

func _on_opponent_click_area_input_event(
	viewport: Node,
	event: InputEvent,
	shape_idx: int
) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			$HUDlayer/HUDcontainer/OpponentInfoOverlay.visible = (
				not $HUDlayer/HUDcontainer/OpponentInfoOverlay.visible
			)

			if tutorial_step == 5:
				DialogueManager.show_dialogue_balloon(
					dialogue_resource,
					"start"
				)

				tutorial_step += 1


func _on_exit_info_pressed() -> void:
	$HUDlayer/HUDcontainer/OpponentInfoOverlay.visible = false

	if tutorial_step == 6:
		DialogueManager.show_dialogue_balloon(
			dialogue_resource,
			"start"
		)

		tutorial_step += 1


# PROPER DEBATE

#OLD

##old
#panel.set_argument(
#hand[i].arg_name,
#hand[i].arg_name,
#hand[i].content
#)
# Só permitir novas submissões depois
# de preparar completamente a mão

func _deal_hand() -> void:
	# Obter três argumentos preparados pela queue
	hand = argument_queue.take_next_hand()

	selected_index = -1

	for i in card_panels.size():
		var panel := card_panels[i]

		if i < hand.size():
			# atualizar categoria, textura, cor e texto
			panel.set_argument(hand[i])

			panel.modulate = Color.WHITE
			panel.visible = true

		else:
			panel.visible = false

	# so permitir submissões depois da mão estar pronta
	submitting = false


func _hide_hand() -> void:
	for panel in card_panels:
		panel.visible = false


# OLD

#func _start_debate() -> void:
	#combo_ui.reset_silently()
	#state.reset_combos()
#
	#_begin_player_argues()

func _start_debate() -> void:
	combo_ui.reset_silently()
	state.reset_combos()

	argument_queue.reset()

	_begin_player_argues()

func _begin_player_argues() -> void:
	phase = Phase.PLAYER_ARGUES

	$HUDlayer/opponent_card.hide_bubble()

	_deal_hand()


func _begin_player_counters() -> void:
	phase = Phase.PLAYER_COUNTERS

	opponent_arg = state.opponent_opening()
	opponent_log.record(opponent_arg)

	$HUDlayer/opponent_card.set_argument(opponent_arg)
	$HUDlayer/opponent_card.show_bubble()

	# O adversario apresenta o argumento antes de mostrar a mao ao jogador.
	await _show_debate_argument("Phoenix", opponent_arg)
	_deal_hand()



func _on_point_won(by_player: bool) -> void:
	if by_player:
		player_points += 1
	else:
		opponent_points += 1
	print(
		"Point won by ",
		"player" if by_player else "opponent"
	)

	combo_ui.reset_silently()
	state.reset_combos()
	
	if player_points == 2 and not tutorial_completion_started:
		tutorial_completion_started = true
		_on_tutorial_won()
		
#Debug last func.

func _on_tutorial_won() -> void:
		DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
		await DialogueManager.dialogue_ended
<<<<<<< HEAD
		get_tree().change_scene_to_file("res://scenes/level_selector.tscn")
=======
		get_tree().change_scene_to_file("res://scenes/level_selector.tscn")
>>>>>>> 05665ee9b231c2a98310621c46ffbca4029c445b
