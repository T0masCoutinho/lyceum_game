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

var _confirm: ConfirmationDialog
var _pending_slot: int = 0


func _ready() -> void:
	add_to_group("slot_menu")
	z_index = 200
	title_label.text = "SAVE GAME" if mode == "save" else "LOAD GAME"

	for i in slot_buttons.size():
		var slot := i + 1
		slot_buttons[i].get_node("Label").text = _slot_text(slot)
		slot_buttons[i].disabled = (mode == "load" and not SaveManager.slot_exists(slot))
		slot_buttons[i].pressed.connect(_on_slot_pressed.bind(slot))

	back_button.pressed.connect(_on_back_pressed)

	_confirm = ConfirmationDialog.new()
	_confirm.confirmed.connect(_on_overwrite_confirmed)
	add_child(_confirm)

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
