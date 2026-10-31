class_name ArgumentCard
extends Control

signal argument_submitted

@onready var button: TextureButton = $TextureButton
@onready var expanded_panel: Panel = $ExpandedPanel
@onready var title_label: Label = $TextureButton/Title
@onready var category_label: Label = $ExpandedPanel/Content/VBoxContainer/Header/Category
@onready var argument_title: Label = $ExpandedPanel/Content/VBoxContainer/ArgumentTitle
@onready var description: Label = $ExpandedPanel/Content/VBoxContainer/Description

var active_tween: Tween
var hover_version: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false

	button.mouse_filter = Control.MOUSE_FILTER_STOP
	expanded_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	expanded_panel.visible = false
	expanded_panel.modulate.a = 0.0

	_ignore_child_mouse(button)
	_ignore_child_mouse(expanded_panel)

	button.mouse_entered.connect(_show_panel)
	button.mouse_exited.connect(_schedule_hide)

	expanded_panel.mouse_entered.connect(_cancel_hide)
	expanded_panel.mouse_exited.connect(_schedule_hide)

	expanded_panel.gui_input.connect(_on_panel_input)


func _ignore_child_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_child_mouse(child)


func _show_panel() -> void:
	hover_version += 1
	z_index = 10

	if active_tween:
		active_tween.kill()

	expanded_panel.visible = true

	active_tween = create_tween()
	active_tween.tween_property(
		expanded_panel, "modulate:a", 1.0, 0.2
	)


func _cancel_hide() -> void:
	hover_version += 1


func _schedule_hide() -> void:
	hover_version += 1
	var version := hover_version

	await get_tree().create_timer(0.12).timeout

	if not is_inside_tree() or version != hover_version:
		return

	var pos := get_global_mouse_position()

	if button.get_global_rect().has_point(pos):
		return

	if expanded_panel.get_global_rect().has_point(pos):
		return

	_hide_panel()


func _hide_panel() -> void:
	if active_tween:
		active_tween.kill()

	active_tween = create_tween()
	active_tween.tween_property(
		expanded_panel, "modulate:a", 0.0, 0.2
	)
	active_tween.tween_callback(func() -> void:
		expanded_panel.visible = false
		z_index = 0
	)


func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			expanded_panel.accept_event()
			argument_submitted.emit()
			
			
func set_argument(
	short_title: String,
	full_title: String,
	details: String
) -> void:
	title_label.text = short_title
	category_label.text = short_title
	argument_title.text = full_title
	description.text = details
