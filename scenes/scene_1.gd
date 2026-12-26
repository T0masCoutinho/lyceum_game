extends Node2D

var tutorial_step: int = 0
var is_player_turn: bool = false
var dialogue_resource = preload("res://dialogue/scene_1.dialogue")


@onready var combo_ui = $HUDlayer/HUDcontainer/ComboUI
@onready var point_counter: Control = get_node_or_null("HUDlayer/point_counter") as Control

# points
@onready var points_ui: Control = $HUDlayer/HUDcontainer/PointsUI
@onready var points_bg: TextureRect = $HUDlayer/HUDcontainer/PointsUI/Background

@onready var player_left_label: Label = $HUDlayer/HUDcontainer/PointsUI/PlayerLeft
@onready var player_right_label: Label = $HUDlayer/HUDcontainer/PointsUI/PlayerRight
@onready var opponent_left_label: Label = $HUDlayer/HUDcontainer/PointsUI/OpponentLeft
@onready var opponent_right_label: Label = $HUDlayer/HUDcontainer/PointsUI/OpponentRight


# Painel de informacao do adversario (o fundo e criado a partir de UI/Oponent-Info.png).
@onready var opponent_info_overlay: Control = $HUDlayer/HUDcontainer/OpponentInfoOverlay
var opponent_info_card: TextureRect
var opponent_info_name: Label
var opponent_info_description: Label
var opponent_info_close: Button

const OPPONENT_INFO_TEXTURE := "res://UI/Oponent-Info.png"
const DEFAULT_OPPONENT_DESCRIPTION := "This man is known to engage sequentially in his debates, cycling through a series of arguments."

# fonts for oponent card
const OPPONENT_NAME_FONT = preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")
const OPPONENT_DESCRIPTION_FONT = preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")

@export var opponent_info_offset: Vector2 = Vector2(-150, 0)
@export var opponent_close_offset: Vector2 = Vector2(-15, 20)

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
	# Tamanho da área ocupada pelo ecrã mas não necessáriamente o tamanho do texto/botão
	close_button.size = Vector2(100, 100)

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
	# Desativar a antiga barra cinzenta, mantendo o respetivo nó e script no projeto.
	if is_instance_valid(point_counter):
		point_counter.hide()

	_setup_points_ui_layout()
	_update_points_ui()
	if not get_viewport().size_changed.is_connected(_setup_points_ui_layout):
		get_viewport().size_changed.connect(_setup_points_ui_layout)
	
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

	_setup_opponent_info()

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

# Monta o card sobre a imagem original, sem alterar os restantes paineis do HUD.
func _setup_opponent_info() -> void:
	if opponent_info_overlay == null:
		push_error("OpponentInfoOverlay nao encontrado.")
		return

	var texture: Texture2D = load(OPPONENT_INFO_TEXTURE) as Texture2D
	if texture == null:
		push_error("Imagem de informacao nao encontrada: " + OPPONENT_INFO_TEXTURE)
		return

	# O backdrop antigo contem o InfoLabel que cobria a imagem.
	# Mantemo-lo na cena para nao quebrar as ligacoes existentes.
	var old_backdrop: Control = opponent_info_overlay.get_node_or_null("backdrop") as Control
	if old_backdrop != null:
		old_backdrop.hide()

	opponent_info_overlay.top_level = true
	opponent_info_overlay.set_anchors_preset(Control.PRESET_TOP_LEFT)
	opponent_info_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	opponent_info_card = TextureRect.new()
	opponent_info_card.name = "OpponentInfoCard"
	opponent_info_card.texture = texture
	opponent_info_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	opponent_info_card.stretch_mode = TextureRect.STRETCH_SCALE
	opponent_info_card.mouse_filter = Control.MOUSE_FILTER_STOP
	opponent_info_overlay.add_child(opponent_info_card)

	opponent_info_name = Label.new()
	opponent_info_name.add_theme_font_override("font", OPPONENT_NAME_FONT)
	opponent_info_name.name = "OpponentName"
	opponent_info_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opponent_info_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	opponent_info_name.add_theme_color_override("font_color", Color("#f5e9bb"))
	opponent_info_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	opponent_info_card.add_child(opponent_info_name)

	opponent_info_description = Label.new()
	opponent_info_description.add_theme_font_override("font", OPPONENT_DESCRIPTION_FONT)
	opponent_info_description.name = "OpponentDescription"
	opponent_info_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opponent_info_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opponent_info_description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	opponent_info_description.add_theme_color_override("font_color", Color("#f8f2e3"))
	opponent_info_card.add_child(opponent_info_description)

	opponent_info_close = Button.new()
	opponent_info_close.name = "CloseOpponentInfo"
	opponent_info_close.text = "X"
	opponent_info_close.flat = true
	opponent_info_close.focus_mode = Control.FOCUS_NONE

	# Mesma fonte e cor base do nome do adversario.
	opponent_info_close.add_theme_font_override("font", OPPONENT_NAME_FONT)
	opponent_info_close.add_theme_color_override("font_color", Color("#F5E9BB"))
	opponent_info_close.add_theme_color_override("font_hover_color", Color("#FFAB55"))
	opponent_info_close.add_theme_color_override("font_pressed_color", Color("#B85419"))
	opponent_info_close.add_theme_color_override("font_hover_pressed_color", Color("#B85419"))
	opponent_info_close.add_theme_color_override("font_focus_color", Color("#F5E9BB"))

	opponent_info_close.pressed.connect(_on_exit_info_pressed)
	opponent_info_card.add_child(opponent_info_close)

	# O card acompanha alteracoes na resolucao, tal como o chart.
	get_viewport().size_changed.connect(_layout_opponent_info)
	_layout_opponent_info()
	_refresh_opponent_info()
	opponent_info_overlay.hide()


func _layout_opponent_info() -> void:
	if opponent_info_card == null:
		return

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	opponent_info_overlay.position = Vector2.ZERO
	opponent_info_overlay.scale = Vector2.ONE
	opponent_info_overlay.size = viewport_size

	var texture_size: Vector2 = opponent_info_card.texture.get_size()
	var scale_factor: float = minf(
		viewport_size.x * 0.32 / texture_size.x,
		viewport_size.y * 0.33 / texture_size.y
	)
	var card_size: Vector2 = texture_size * scale_factor
	opponent_info_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var target_position := viewport_size * Vector2(0.72, 0.35)

	opponent_info_card.position = (
		target_position
		- card_size * 0.5
		+ opponent_info_offset
	)
	opponent_info_card.size = card_size

	# Posicoes proporcionais a imagem, segundo o design do Figma.
	opponent_info_name.position = card_size * Vector2(0.10, 0.24)
	opponent_info_name.size = card_size * Vector2(0.78, 0.22)
	opponent_info_name.add_theme_font_size_override(
		"font_size", maxi(18, roundi(card_size.y * 0.125))
	)

	opponent_info_description.position = card_size * Vector2(0.10, 0.56)
	opponent_info_description.size = card_size * Vector2(0.79, 0.28)
	opponent_info_description.add_theme_font_size_override(
		"font_size", maxi(13, roundi(card_size.y * 0.065))
	)

	opponent_info_close.position = card_size * Vector2(0.91, 0.055) + opponent_close_offset
	opponent_info_close.size = Vector2(
		maxf(28.0, card_size.x * 0.06),
		maxf(28.0, card_size.y * 0.12)
	)
	opponent_info_close.add_theme_font_size_override(
		"font_size", maxi(24, roundi(card_size.y * 0.15))
	)


func _refresh_opponent_info() -> void:
	if opponent_info_name == null or opponent_info_description == null:
		return
	if state == null or state.opponent == null:
		return

	var enemy: Debater = state.opponent
	var enemy_name: String = enemy.display_name.strip_edges()
	opponent_info_name.text = enemy_name.to_upper() if not enemy_name.is_empty() else "PHOENIX"
	var details: String = enemy.description.strip_edges()
	opponent_info_description.text = (
		details if not details.is_empty() else DEFAULT_OPPONENT_DESCRIPTION
	)


func _on_opponent_click_area_input_event(
	viewport: Node,
	event: InputEvent,
	shape_idx: int
) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_refresh_opponent_info()
			opponent_info_overlay.visible = not opponent_info_overlay.visible

			if tutorial_step == 5:
				DialogueManager.show_dialogue_balloon(
					dialogue_resource,
					"start"
				)
				tutorial_step += 1


func _on_exit_info_pressed() -> void:
	opponent_info_overlay.visible = false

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
		
	_update_points_ui()
	# O contador antigo está escondido: não é necessário atualizar a UI anterior.
	# point_counter.update_points(player_points, opponent_points)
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
		GameState.levels_unlocked = maxi(GameState.levels_unlocked, 1)
		get_tree().change_scene_to_file("res://scenes/level_selector.tscn")
		
# points

# Os quatro números são os dois dígitos de cada pontuação.
func _update_points_ui() -> void:
	var player_text: String = str(player_points).pad_zeros(2)
	var opponent_text: String = str(opponent_points).pad_zeros(2)

	# A imagem tem dois cartões azuis e dois vermelhos.
	player_left_label.text = player_text.substr(player_text.length() - 2, 1)
	player_right_label.text = player_text.substr(player_text.length() - 1, 1)
	opponent_left_label.text = opponent_text.substr(opponent_text.length() - 2, 1)
	opponent_right_label.text = opponent_text.substr(opponent_text.length() - 1, 1)


# Coloca o placard no topo, centrado, e os dígitos DENTRO dos cartões.
# Posições proporcionais à textura, para manter o alinhamento ao redimensionar.
func _setup_points_ui_layout() -> void:
	if points_ui == null or points_bg == null:
		return

	var viewport_size: Vector2 = get_viewport().get_visible_rect().size

	# O HUDcontainer pode ter âncoras/offsets próprios: não herdar a sua transformação.
	points_ui.top_level = true
	points_ui.set_anchors_preset(Control.PRESET_TOP_LEFT)
	points_ui.scale = Vector2.ONE
	points_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Dimensão máxima e margem superior do placard (ajustáveis aqui).
	var target_width: float = minf(340.0, viewport_size.x * 0.50)
	var top_margin: float = 20.0

	# Mantém a proporção original da imagem e não a estica.
	var texture_size: Vector2 = Vector2(666.0, 300.0)
	if points_bg.texture != null:
		texture_size = points_bg.texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return

	var target_height: float = target_width * texture_size.y / texture_size.x
	var panel_size := Vector2(target_width, target_height)
	points_ui.size = panel_size
	points_ui.position = Vector2(
		(viewport_size.x - panel_size.x) * 0.5,
		top_margin
	)

	points_bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	points_bg.position = Vector2.ZERO
	points_bg.size = panel_size
	points_bg.scale = Vector2.ONE
	points_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	points_bg.stretch_mode = TextureRect.STRETCH_SCALE
	points_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Centros aproximados dos quatro cartões na imagem original:
	# 13.2%, 35.8%, 64.5% e 87.1% da largura.
	var card_centers: Array[float] = [0.132, 0.358, 0.645, 0.871]
	var labels: Array[Label] = [
		player_left_label,
		player_right_label,
		opponent_left_label,
		opponent_right_label
	]
	var digit_width: float = panel_size.x * 0.205
	var digit_height: float = panel_size.y * 0.69
	var digit_y: float = panel_size.y * 0.26
	var digit_font_size: int = maxi(20, roundi(panel_size.y * 0.48))

	for i in labels.size():
		var label: Label = labels[i]
		if label == null:
			push_error("PointsUI: falta o Label no índice " + str(i))
			continue
		label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		label.position = Vector2(
			panel_size.x * card_centers[i] - digit_width * 0.5,
			digit_y
		)
		label.size = Vector2(digit_width, digit_height)
		label.scale = Vector2.ONE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font", OPPONENT_NAME_FONT)
		label.add_theme_font_size_override("font_size", digit_font_size)
		label.add_theme_color_override("font_color", Color("#FFF0C8"))
