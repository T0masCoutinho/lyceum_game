
extends Node2D

var tutorial_step: int = 0
var is_player_turn: bool = false
var dialogue_resource = preload("res://dialogue/scene_1.dialogue")


@onready var combo_ui = $HUDlayer/HUDcontainer/ComboUI

# chart
@onready var chart_button: TextureButton = $HUDlayer/HUDcontainer/ChartButton
@onready var chart_overlay: Control = _find_chart_overlay()
@onready var chart_popup: Control = _find_chart_popup()
@onready var close_chart_button: BaseButton = _find_chart_close_button()
@onready var chart_dim: ColorRect = _find_chart_dim()

const CHART_CLOSE_OFFSET := Vector2(-100.0, 65.0)
# arguments
var argument_queue: ArgumentQueue = ArgumentQueue.new()
var selected_argument: int = -1
var state_flag: bool = false

enum Phase { TUTORIAL, PLAYER_ARGUES, PLAYER_COUNTERS }

var phase: Phase = Phase.TUTORIAL
var opponent_card: DebateArgument = null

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
var showing_argument_dialogue: bool = false


# =========================
# COMBO
# =========================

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


# =========================
# ARGUMENT CARDS
# =========================

# Clicar no painel expandido submete o argumento.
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


# =========================
# READY
# =========================

func _ready() -> void:
	MusicManager.play_battle()
	#chart
	if chart_overlay == null or chart_popup == null or chart_dim == null:
		push_error("Chart incompleto: confirmar ChartOverlay/ChartPopup/dim no HUDlayer.")
		if chart_button != null:
			chart_button.disabled = true
	else:
		chart_overlay.visible = false
		_setup_chart_layout()
		get_viewport().size_changed.connect(_setup_chart_layout)
		if chart_button != null and not chart_button.pressed.is_connected(_on_chart_button_pressed):
			chart_button.pressed.connect(_on_chart_button_pressed)
		if close_chart_button != null and not close_chart_button.pressed.is_connected(_on_chart_exit_pressed):
			close_chart_button.pressed.connect(_on_chart_exit_pressed)

	assert(library != null, "Assign the library in the inspector")

	# Primeiro criar o estado do debate.
	state = DebateState.new(
		preload("res://debate/data/opponents/testDebater.tres")
	)

	# Criar uma cópia do adversário para não alterar o recurso original.
	state.opponent = state.opponent.duplicate(true)

	# Substituir os argumentos antigos pelos templates.
	state.opponent.pool = ArgumentGenerator.create_all()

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
# Recomenda-se desligar os sinais antigos no editor.
func _on_argument_gui_input(
	event: InputEvent,
	argument_id: int
) -> void:
	pass


# =========================
# SUBMIT ARGUMENT
# =========================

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
	var played: DebateArgument = hand[selected_index]
	_hide_hand()
	$HUDlayer/HUDcontainer/SubmitButton.hide()

	match phase:
		Phase.TUTORIAL:
			# Primeiro o jogador fala, depois o adversario responde.
			await _show_debate_argument("Atlas", played)

			var counter: DebateArgument = state.opponent_counter(played)
			opponent_log.record(counter)
			$counterArgument/Label.text = counter.content
			$counterArgument.visible = true
			await _show_debate_argument("Phoenix", counter)

			state.resolve_round(played, counter)
			DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
			$HUDlayer/HUDcontainer/ChartButton.visible = true
			tutorial_step += 1

		Phase.PLAYER_ARGUES:
			await _show_debate_argument("Atlas", played)

			var counter: DebateArgument = state.opponent_counter(played)
			opponent_log.record(counter)
			$counterArgument/Label.text = counter.content
			$counterArgument.visible = true
			await _show_debate_argument("Phoenix", counter)

			state.resolve_round(played, counter)
			await get_tree().create_timer(2.0).timeout
			_begin_player_counters()

		Phase.PLAYER_COUNTERS:
			# O adversario ja falou ao iniciar esta fase.
			await _show_debate_argument("Atlas", played)
			state.resolve_round(played, opponent_card)
			await get_tree().create_timer(2.0).timeout
			_begin_player_argues()


# =========================
# CHART
# =========================

func _on_chart_button_pressed() -> void:
	if chart_overlay == null or chart_popup == null:
		return
	_setup_chart_layout()
	chart_overlay.visible = true

	if tutorial_step == 3:
		tutorial_step += 1
		$counterArgument.visible = false
		state_flag = true
		DialogueManager.show_dialogue_balloon(
			dialogue_resource,
			"start"
		)


func _on_chart_exit_pressed() -> void:
	if chart_overlay == null:
		return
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
			if chart_popup == null or chart_overlay == null:
				return
			var popup_rect: Rect2 = chart_popup.get_global_rect()

			if not popup_rect.has_point(chart_overlay.get_global_mouse_position()):
				_on_chart_exit_pressed()

# =========================
# OPPONENT INFO
# =========================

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


# =========================
# PROPER DEBATE
# =========================

#OLD

##old
#panel.set_argument(
#hand[i].arg_name,
#hand[i].arg_name,
#hand[i].content
#)
# Só permitir novas submissões depois
# de preparar completamente a mão.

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

	$counterArgument.visible = false

	_deal_hand()


func _begin_player_counters() -> void:
	phase = Phase.PLAYER_COUNTERS
	opponent_card = state.opponent_opening()
	opponent_log.record(opponent_card)

	$counterArgument/Label.text = opponent_card.content
	$counterArgument.visible = true

	# O adversario apresenta o argumento antes de mostrar a mao ao jogador.
	await _show_debate_argument("Phoenix", opponent_card)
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
	
	if player_points == 2:
		_on_tutorial_won()
		
#Debug last func.

func _on_tutorial_won() -> void:
		DialogueManager.show_dialogue_balloon(
			dialogue_resource,
			"start"
		)
		get_tree().quit()


# Encontrar o ChartOverlay independentemente do pai onde foi colocado.
func _find_chart_overlay() -> Control:
	var overlay_node: Control = get_node_or_null("HUDlayer/HUDcontainer/ChartOverlay") as Control
	if overlay_node == null:
		overlay_node = get_node_or_null("HUDlayer/ChartOverlay") as Control
	return overlay_node


func _find_chart_popup() -> Control:
	if chart_overlay == null:
		return null
	return chart_overlay.get_node_or_null("ChartPopup") as Control


func _find_chart_close_button() -> BaseButton:
	if chart_popup == null:
		return null
	return chart_popup.get_node_or_null("CloseButton") as BaseButton


func _find_chart_dim() -> ColorRect:
	if chart_overlay == null:
		return null
	return chart_overlay.get_node_or_null("dim") as ColorRect


func _setup_chart_layout() -> void:
	if chart_overlay == null or chart_popup == null or chart_dim == null:
		return

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size

	# Top level evita que a posicao/escala do HUDcontainer desloque o overlay.
	chart_overlay.top_level = true
	chart_overlay.set_anchors_preset(Control.PRESET_TOP_LEFT)
	chart_overlay.position = Vector2.ZERO
	chart_overlay.scale = Vector2.ONE
	chart_overlay.size = viewport_size
	chart_overlay.clip_contents = false

	# O blur cobre o viewport inteiro, mantendo o ShaderMaterial existente.
	chart_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chart_dim.position = Vector2.ZERO
	chart_dim.size = viewport_size
	chart_dim.scale = Vector2.ONE

	# Centrar apenas o popup. Nao alterar o tamanho da textura nem dos botoes.
	chart_popup.set_anchors_preset(Control.PRESET_TOP_LEFT)
	chart_popup.scale = Vector2.ONE
	chart_popup.position = (viewport_size - chart_popup.size) * 0.5
	
		# Posicionar o X relativamente ao canto superior direito do chart.
	close_chart_button.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	close_chart_button.position = Vector2(
		chart_popup.size.x - close_chart_button.size.x,
		0.0
	) + CHART_CLOSE_OFFSET
