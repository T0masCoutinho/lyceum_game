extends Control

signal slot_chosen(slot: int)
signal cancelled

var mode: String = "load"   # set before add_child()

@onready var title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var back_button: Button = $CenterContainer/VBoxContainer/BackButton
@onready var slot_buttons: Array[BaseButton] = [
	$CenterContainer/VBoxContainer/slot1,
	$CenterContainer/VBoxContainer/slot2,
	$CenterContainer/VBoxContainer/slot3,
]

const MENU_FONT: FontFile = preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")
const BACKGROUND_VIDEO: VideoStream = preload("res://Video/BackgroundOnly.ogv")
const GOLD := Color("#E3B568")
const TEXT_COLOR := Color("#F5EDD8")
const FRAME_COLOR := Color(0.82, 0.75, 0.62, 0.45)
const SLOT_HEIGHT := 90.0
const BACK_HEIGHT := 55.0
const SLOT_SPACING := 12

var _confirm: ConfirmationDialog
var _pending_slot: int = 0
var _slot_frames: Array[Panel] = []
var _background_video: VideoStreamPlayer


func _ready() -> void:
	add_to_group("slot_menu")
	z_index = 200
	process_mode = Node.PROCESS_MODE_ALWAYS

	_setup_background()
	_setup_layout()
	title_label.text = "SAVE GAME" if mode == "save" else "LOAD GAME"

	for i in slot_buttons.size():
		var slot := i + 1
		var button := slot_buttons[i] as TextureButton
		var heading: Label = button.get_node("Label") as Label
		heading.text = "SLOT %d" % slot
		_setup_slot(button, heading, _slot_details(slot), slot)
		button.disabled = (mode == "load" and not SaveManager.slot_exists(slot))
		button.pressed.connect(_on_slot_pressed.bind(slot))

	back_button.pressed.connect(_on_back_pressed)

	_confirm = ConfirmationDialog.new()
	_confirm.confirmed.connect(_on_overwrite_confirmed)
	add_child(_confirm)

	get_viewport().size_changed.connect(_resize_menu)
	call_deferred("_resize_menu")


func _setup_background() -> void:
	var old_panel: Control = get_node_or_null("Panel") as Control
	if old_panel != null:
		old_panel.hide()

	_background_video = VideoStreamPlayer.new()
	_background_video.name = "BackgroundVideo"
	_background_video.stream = BACKGROUND_VIDEO
	_background_video.autoplay = true
	_background_video.loop = true
	_background_video.expand = true
	_background_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background_video)
	move_child(_background_video, 0)
	_background_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background_video.play()

	var overlay: ColorRect = $ColorRect
	overlay.color = Color(0.055, 0.055, 0.070, 0.78)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _setup_layout() -> void:
	var vbox: VBoxContainer = $CenterContainer/VBoxContainer
	vbox.add_theme_constant_override("separation", SLOT_SPACING)

	title_label.custom_minimum_size = Vector2(0, 68)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_override("font", MENU_FONT)
	title_label.add_theme_font_size_override("font_size", 45)
	title_label.add_theme_color_override("font_color", TEXT_COLOR)

	back_button.text = "BACK"
	back_button.custom_minimum_size = Vector2(0, BACK_HEIGHT)
	back_button.add_theme_font_override("font", MENU_FONT)
	back_button.add_theme_font_size_override("font_size", 30)
	back_button.add_theme_color_override("font_color", TEXT_COLOR)
	back_button.add_theme_color_override("font_hover_color", GOLD)
	back_button.add_theme_color_override("font_pressed_color", GOLD.darkened(0.2))
	back_button.add_theme_stylebox_override("normal", _make_style(Color(0.075, 0.073, 0.078, 0.92), GOLD, 1))
	back_button.add_theme_stylebox_override("hover", _make_style(Color(0.12, 0.11, 0.12, 0.97), GOLD, 2))
	back_button.add_theme_stylebox_override("pressed", _make_style(Color(0.15, 0.12, 0.10, 0.97), GOLD.darkened(0.15), 2))
	back_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _setup_slot(button: TextureButton, heading: Label, details: String, slot: int) -> void:
	button.custom_minimum_size = Vector2(0, SLOT_HEIGHT)
	button.ignore_texture_size = true
	button.mouse_filter = Control.MOUSE_FILTER_STOP

	var frame := Panel.new()
	frame.name = "SlotFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(frame)
	button.move_child(frame, 0)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", _make_style(Color(0.075, 0.072, 0.076, 0.92), FRAME_COLOR, 1))
	_slot_frames.append(frame)

	heading.set_anchors_preset(Control.PRESET_TOP_LEFT)
	heading.position = Vector2(20, 10)
	heading.size = Vector2(400, 27)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_theme_font_override("font", MENU_FONT)
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", TEXT_COLOR)

	var detail_label := Label.new()
	detail_label.name = "SlotDetails"
	detail_label.text = details
	detail_label.position = Vector2(20, 38)
	detail_label.size = Vector2(600, 48)
	detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_label.add_theme_font_override("font", MENU_FONT)
	detail_label.add_theme_font_size_override("font_size", 17)
	detail_label.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_child(detail_label)

	button.mouse_entered.connect(_on_slot_hover.bind(slot, true))
	button.mouse_exited.connect(_on_slot_hover.bind(slot, false))


func _on_slot_hover(slot: int, hovered: bool) -> void:
	var frame: Panel = _slot_frames[slot - 1]
	var fill := Color(0.12, 0.10, 0.085, 0.96) if hovered else Color(0.075, 0.072, 0.076, 0.92)
	var edge := GOLD if hovered else FRAME_COLOR
	frame.add_theme_stylebox_override("panel", _make_style(fill, edge, 2 if hovered else 1))


func _make_style(fill: Color, outline: Color, thickness: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(3)
	return style


func _resize_menu() -> void:
	var width: float = minf(690.0, maxf(260.0, size.x - 56.0))
	var vbox: VBoxContainer = $CenterContainer/VBoxContainer
	vbox.custom_minimum_size = Vector2(width, 0)
	for button in slot_buttons:
		button.custom_minimum_size = Vector2(width, SLOT_HEIGHT)
		var heading: Label = button.get_node("Label") as Label
		heading.size.x = width - 40.0
		var details: Label = button.get_node("SlotDetails") as Label
		details.size.x = width - 40.0


func _slot_details(slot: int) -> String:
	var data: SaveData = SaveManager.read_slot(slot)
	if data == null:
		return "EMPTY"
	var local_time: int = data.saved_at + int(Time.get_time_zone_from_system().bias) * 60
	var when := Time.get_datetime_string_from_unix_time(local_time, true)
	return "LEVEL %d  -  SCORE %d : %d\n%s" % [
		data.level_index + 1, data.player_points, data.opponent_points, when
	]


func _slot_text(slot: int) -> String:
	var data: SaveData = SaveManager.read_slot(slot)
	if data == null:
		return "SLOT %d\nEmpty" % slot
	var local_time: int = data.saved_at + int(Time.get_time_zone_from_system().bias) * 60
	var when := Time.get_datetime_string_from_unix_time(local_time, true)
	return "SLOT %d\nLevel %d  -  score %d : %d\n%s" % [
		slot, data.level_index + 1, data.player_points, data.opponent_points, when
	]


func _on_slot_pressed(slot: int) -> void:
	if mode == "save" and SaveManager.slot_exists(slot):
		_pending_slot = slot
		_confirm.dialog_text = "Overwrite slot %d?" % slot
		_confirm.popup_centered()
	else:
		_choose(slot)


func _on_overwrite_confirmed() -> void:
	_choose(_pending_slot)


func _choose(slot: int) -> void:
	slot_chosen.emit(slot)
	queue_free()


func _on_back_pressed() -> void:
	cancelled.emit()
	queue_free()
