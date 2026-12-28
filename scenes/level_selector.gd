
extends Control

@export var levels: Array[LevelData] = []
@export var card_scene: PackedScene

@export var arrow_side_margin: float = 100.0
@export var arrow_size: Vector2 = Vector2(100, 100)

@onready var view: Control = $Viewport
@onready var track: Control = $Viewport/Track
@onready var left_button: TextureButton = $LeftButton
@onready var right_button: TextureButton = $RightButton

var cards: Array[Control] = []
var index: int = 0
var tween: Tween

# Debug const para selecionar qualquer nivel
const UNLOCK_ALL := false   

func _ready() -> void:
	for i in levels.size():
		var card := card_scene.instantiate()
		track.add_child(card)
		card.set_data(levels[i], i > GameState.levels_unlocked and not UNLOCK_ALL)
		card.chosen.connect(_on_level_chosen)
		cards.append(card)

	view.resized.connect(_layout)
	$LeftButton.pressed.connect(func() -> void: _go_to(index - 1))
	$RightButton.pressed.connect(func() -> void: _go_to(index + 1))

	call_deferred("_position_arrows")
	get_viewport().size_changed.connect(_position_arrows)

	_layout()

const CARD_SIZE := Vector2(480, 560)

func _position_arrows() -> void:
	var screen_size: Vector2 = get_viewport_rect().size

	left_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	right_button.set_anchors_preset(Control.PRESET_TOP_LEFT)

	left_button.custom_minimum_size = Vector2.ZERO
	right_button.custom_minimum_size = Vector2.ZERO

	left_button.size = arrow_size
	right_button.size = arrow_size

	left_button.position = Vector2(
		arrow_side_margin,
		(screen_size.y - arrow_size.y) / 2.0
	)

	right_button.position = Vector2(
		screen_size.x - arrow_side_margin - arrow_size.x,
		(screen_size.y - arrow_size.y) / 2.0
	)

func _layout() -> void:
	for i in cards.size():
		cards[i].size = CARD_SIZE
		# Each card sits centred inside its own screen-wide slot
		cards[i].position = Vector2(
			view.size.x * i + (view.size.x - CARD_SIZE.x) / 2.0,
			(view.size.y - CARD_SIZE.y) / 2.0
		)
	_go_to(index, false)

func _go_to(i: int, animate: bool = true) -> void:
	index = clampi(i, 0, cards.size() - 1)
	var target := Vector2(-view.size.x * index, 0.0)

	if tween:
		tween.kill()
	if animate:
		tween = create_tween()
		tween.tween_property(track, "position", target, 0.35) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		track.position = target

	$LeftButton.visible = index > 0
	$RightButton.visible = index < cards.size() - 1
	
	for j in cards.size():
		cards[j].set_selected(j == index)		

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		_go_to(index - 1)
		
	elif event.is_action_pressed("ui_right"):
		_go_to(index + 1)

func _on_level_chosen(data: LevelData) -> void:
	GameState.selected_level = data
	GameState.selected_index = levels.find(data)
	get_tree().change_scene_to_file(data.scene_path)
