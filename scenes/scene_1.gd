extends Node2D

var tutorial_step: int = 0
var is_player_turn: bool = false
var dialogue_resource = preload("res://dialogue/scene_1.dialogue")
var selected_argument: int = -1
var state_flag: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Debug prints
	# print(TypeChart.matchup(TypeChart.Type.LOGIC, TypeChart.Type.RELIGION))
	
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
		$argument_1.visible = true 
		$argument_2.visible = true 
		$argument_3.visible = true 


func _on_argument_gui_input(event: InputEvent, argument_id: int) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			selected_argument = argument_id
			$HUDlayer/HUDcontainer/SubmitButton.visible = true
			
			$argument_1.modulate = Color.WHITE
			$argument_2.modulate = Color.WHITE
			$argument_3.modulate = Color.WHITE
			
			match argument_id:
				1: $argument_1.modulate = Color.YELLOW
				2: $argument_2.modulate = Color.YELLOW
				3: $argument_3.modulate = Color.YELLOW

func _on_submit_button_pressed() -> void:
	$argument_1.visible = false 
	$argument_2.visible = false
	$argument_3.visible = false 
	$HUDlayer/HUDcontainer/SubmitButton.visible = true
	DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
	$counterArgument.visible = true
	$HUDlayer/HUDcontainer/ChartButton.visible = true
	tutorial_step += 1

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
	$HUDlayer/HUDcontainer/ChartButton/ChartOverlay.visible = false	

func _on_opponent_click_area_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			$HUDlayer/HUDcontainer/OpponentInfoOverlay.visible  = not $HUDlayer/HUDcontainer/OpponentInfoOverlay.visible
			if tutorial_step == 4:
				DialogueManager.show_dialogue_balloon(dialogue_resource, "start")
				tutorial_step += 1

func _on_exit_info_pressed() -> void:
	$HUDlayer/HUDcontainer/OpponentInfoOverlay.visible = false
	
