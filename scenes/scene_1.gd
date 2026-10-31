extends Node2D

var tutorial_step: int = 0
var is_player_turn: bool = false
var dialogue_resource = preload("res://dialogue/scene_1.dialogue")
@onready var combo_ui = $HUDlayer/HUDcontainer/ComboUI
var selected_argument: int = -1
var state_flag: bool = false
enum Phase { TUTORIAL, PLAYER_ARGUES, PLAYER_COUNTERS }
var phase: Phase = Phase.TUTORIAL
var opponent_card: DebateArgument = null

#Debate variables
var state: DebateState
var opponent_log := OpponentLog.new()
@export var library: ArgumentLibrary          # assign in the inspector
@onready var card_panels: Array[Panel] = [$argument_1, $argument_2, $argument_3]
var hand: Array[DebateArgument] = []
var selected_index: int = -1


func _on_combo_changed(
	player_combo: int,
	opponent_combo: int
) -> void:
	combo_ui.update_combo(player_combo)

# so para testar o combo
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
			
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Debug prints
	# print(TypeChart.matchup(TypeChart.Type.LOGIC, TypeChart.Type.RELIGION))
	assert(library != null, "Assign the library in the inspector")
	state = DebateState.new(preload("res://debate/data/opponents/testDebater.tres"))
	assert(not state.opponent.pool.is_empty(), "testDebater.tres has an empty pool")
	state.point_won.connect(_on_point_won)
	
	#To see the combo in the output terminal
	state.combo_changed.connect(_on_combo_changed)

	#Start
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	DialogueManager.show_dialogue_balloon(dialogue_resource, "start")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _on_dialogue_ended(resource: DialogueResource) -> void:
	if tutorial_step == 0: 
		$DebateBackground.visible = true 
		$player.visible = true 
		$oponent.visible = true 
		tutorial_step += 1
		DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
	elif tutorial_step == 1:
		tutorial_step += 1
		is_player_turn = true
		_deal_hand()
	elif tutorial_step == 7:
		tutorial_step += 1
		_start_debate()

func _on_argument_gui_input(event: InputEvent, argument_id: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected_index = argument_id - 1
		$HUDlayer/HUDcontainer/SubmitButton.visible = true
		for i in card_panels.size():
			card_panels[i].modulate = Color.YELLOW if i == selected_index else Color.WHITE

func _on_submit_button_pressed() -> void:
	if selected_index == -1:
		return
	var played := hand[selected_index]
	_hide_hand()
	$HUDlayer/HUDcontainer/SubmitButton.visible = false

	match phase:
		Phase.TUTORIAL:
			var counter := state.opponent_counter(played)
			opponent_log.record(counter)
			$counterArgument/Label.text = counter.content
			$counterArgument.visible = true
			state.resolve_round(played, counter)
			DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
			$HUDlayer/HUDcontainer/ChartButton.visible = true
			tutorial_step += 1
		Phase.PLAYER_ARGUES:
			var counter := state.opponent_counter(played)
			opponent_log.record(counter)
			$counterArgument/Label.text = counter.content
			$counterArgument.visible = true
			state.resolve_round(played, counter)
			await get_tree().create_timer(2.0).timeout
			_begin_player_counters()
		Phase.PLAYER_COUNTERS:
			state.resolve_round(played, opponent_card)
			await get_tree().create_timer(2.0).timeout
			_begin_player_argues()

func _on_chart_button_pressed() -> void:
	$HUDlayer/HUDcontainer/ChartButton/ChartOverlay.visible = not $HUDlayer/HUDcontainer/ChartButton/ChartOverlay.visible
	if tutorial_step == 3:
		DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
		tutorial_step += 1
		$counterArgument.visible = false
		state_flag = true
		if state_flag == true:
			DialogueManager.show_dialogue_balloon(dialogue_resource, "start")

func _on_chart_exit_pressed() -> void:
	if tutorial_step == 4:
		DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
		tutorial_step += 1
	$HUDlayer/HUDcontainer/ChartButton/ChartOverlay.visible = false	

func _on_opponent_click_area_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			$HUDlayer/HUDcontainer/OpponentInfoOverlay.visible  = not $HUDlayer/HUDcontainer/OpponentInfoOverlay.visible
			if tutorial_step == 5:
				DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
				tutorial_step += 1

func _on_exit_info_pressed() -> void:
	$HUDlayer/HUDcontainer/OpponentInfoOverlay.visible = false
	if tutorial_step == 6:
				DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
				tutorial_step += 1
	
############### Proper Debate START
func _deal_hand() -> void:
	hand = HandDealer.deal(library, card_panels.size(), 0.5)
	selected_index = -1
	for i in card_panels.size():
		var panel := card_panels[i]
		panel.modulate = Color.WHITE
		panel.visible = i < hand.size()
		if i < hand.size():
			panel.get_node("Label").text = hand[i].arg_name
			
func _hide_hand() -> void:
	for panel in card_panels:
		panel.visible = false
		
func _start_debate() -> void:
	state.reset_combos()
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
	_deal_hand()

func _on_point_won(by_player: bool) -> void:
	print("Point won by ", "player" if by_player else "opponent")
	state.reset_combos()
	
