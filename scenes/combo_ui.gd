
extends Control

@onready var combo_number: Label = $ComboNumber
@onready var combo_text: Label = $ComboText
@onready var break_text: Label = $BreakText

var current_combo: int = 0
var active_tween: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	combo_number.text = "0"
	combo_text.text = "COMBO"
	break_text.text = "COMBO\nBROKEN!"
	
	
	combo_number.modulate.a = 1.0
	combo_text.modulate.a = 1.0
	break_text.modulate.a = 0.0
	
	combo_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	break_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	combo_number.visible = false
	combo_text.visible = false
	break_text.visible = false


func update_combo(new_combo: int) -> void:
	var previous_combo := current_combo
	current_combo = new_combo

	if active_tween and active_tween.is_running():
		active_tween.kill()

	combo_number.text = str(new_combo)
	combo_number.visible = true

	if new_combo < previous_combo and previous_combo >= 2:
		animate_break()

	elif new_combo > previous_combo:
		show_normal_combo()
		if new_combo >= 2:
			animate_increment()

	else:
		show_normal_combo()


func show_normal_combo() -> void:
	combo_number.scale = Vector2.ONE
	combo_number.modulate.a = 1.0

	combo_text.visible = true
	combo_text.modulate.a = 1.0

	break_text.visible = false
	break_text.modulate.a = 0.0


func animate_increment() -> void:
	combo_number.pivot_offset = combo_number.size / 2.0
	combo_number.scale = Vector2(1.4, 1.4)

	active_tween = create_tween()
	active_tween.tween_property(
		combo_number, "scale", Vector2.ONE, 0.3
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func animate_break() -> void:
	# Manter o numero visivel
	combo_number.visible = true
	combo_number.scale = Vector2.ONE
	combo_number.modulate.a = 1.0

	# Esconder combo e mostrar broken
	combo_text.visible = false
	break_text.visible = true

	break_text.modulate.a = 0.0
	break_text.pivot_offset = break_text.size / 2.0
	break_text.scale = Vector2(1.2, 1.2)

	active_tween = create_tween()

	# Entrada com boom e fade-in
	active_tween.set_parallel(true)

	active_tween.tween_property(
		break_text, "modulate:a", 1.0, 0.2
	)

	active_tween.tween_property(
		break_text, "scale", Vector2.ONE, 0.3
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	active_tween.set_parallel(false)

	# Dar pra ver a mensagem
	active_tween.tween_interval(0.7)

	# Fade-out da mensagem
	active_tween.tween_property(
		break_text, "modulate:a", 0.0, 0.4
	)

	# Regressar ao texto COMBO
	active_tween.tween_callback(_return_to_combo)


func _return_to_combo() -> void:
	break_text.visible = false

	combo_text.visible = true
	combo_text.modulate.a = 0.0

	active_tween = create_tween()
	active_tween.tween_property(
		combo_text, "modulate:a", 1.0, 0.4
	)


func reset_silently() -> void:
	if active_tween and active_tween.is_running():
		active_tween.kill()

	current_combo = 0
	combo_number.text = "0"
	show_normal_combo()
