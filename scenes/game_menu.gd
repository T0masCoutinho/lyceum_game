extends Control

# para o menuzinho inicial do press start
@onready var first_screen: Control = $FirstScreen
@onready var title_video: VideoStreamPlayer = $FirstScreen/VideoStreamPlayer

@onready var main_menu: Control = $MainMenu
@onready var menu_video: VideoStreamPlayer = $MainMenu/VideoStreamPlayer
@onready var buttons: VBoxContainer = $MainMenu/VBoxContainer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	main_menu.hide()
	first_screen.show()
	title_video.play()
	
func _input(event: InputEvent) -> void:
	if main_menu.visible:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		open_menu()
		get_viewport().set_input_as_handled()

	elif event is InputEventMouseButton and event.pressed:
		open_menu()
		get_viewport().set_input_as_handled()

func open_menu() -> void:
	title_video.stop()
	first_screen.hide()

	main_menu.show()
	menu_video.play()
	
func _unhandled_input(event: InputEvent) -> void:
		if not first_screen.visible:
			return
			
		if event is InputEventKey and event.pressed and not event.echo:
			open_main_menu()
		elif event is InputEventMouseButton and event.pressed:
			open_main_menu()
			
func open_main_menu() -> void:
	title_video.stop()
	first_screen.hide()
	main_menu.show()
	get_viewport().set_input_as_handled()
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_quit_button_pressed() -> void:
	get_tree().quit() # Replace with function body.


func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/scene_1.tscn") # Replace with function body.


func _on_load_button_pressed() -> void:
	pass # Replace with function body.


func _on_credits_button_pressed() -> void:
	pass # Replace with function body.
