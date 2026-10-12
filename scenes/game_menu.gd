
extends Control

@onready var first_screen: Control = $FirstScreen
@onready var title_video: VideoStreamPlayer = $FirstScreen/VideoStreamPlayer

@onready var main_menu: Control = $MainMenu
@onready var menu_video: VideoStreamPlayer = $MainMenu/VideoStreamPlayer
@onready var button_container: VBoxContainer = $MainMenu/VBoxContainer

const TEXTURE_PATH = "res://UI/TitleMenu/"

const BUTTON_SIZE = Vector2(420, 72)
const BUTTON_SPACING = 0

const OPTIONS = [
	{"node": "New_Game", "file": "NewGame"},
	{"node": "Continue", "file": "Continue"},
	{"node": "Load", "file": "Load"},
	{"node": "Options", "file": "Options"},
	{"node": "Album", "file": "Album"},
	{"node": "Credits", "file": "Credits"},
	{"node": "Exit", "file": "Exit"}
]

var menu_buttons: Array[TextureButton] = []
var normal_textures: Array[Texture2D] = []
var selected_textures: Array[Texture2D] = []

var selected_index := 0
var menu_open := false


func _ready() -> void:
	main_menu.hide()
	first_screen.show()
	title_video.play()

	button_container.add_theme_constant_override("separation", BUTTON_SPACING)

	for i in range(OPTIONS.size()):
		var option = OPTIONS[i]
		var button := button_container.get_node_or_null(
			option["node"]
		) as TextureButton

		if button == null:
			push_error("TextureButton não encontrado: " + option["node"])
			continue

		var normal_path: String = TEXTURE_PATH + option["file"] + "-unselected.svg"
		var selected_path: String = TEXTURE_PATH + option["file"] + "-selected.svg"

		var normal := load(normal_path) as Texture2D
		var selected := load(selected_path) as Texture2D

		if normal == null:
			push_error("SVG não encontrado: " + normal_path)

		if selected == null:
			push_error("SVG não encontrado: " + selected_path)

		if normal == null and selected == null:
			continue

		menu_buttons.append(button)
		normal_textures.append(normal)
		selected_textures.append(selected)

		# Manter o tamanho original dos SVGs
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.custom_minimum_size = BUTTON_SIZE
		button.custom_maximum_size = Vector2(-1, -1)

		# Não deixar o container esticar o botão
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.focus_mode = Control.FOCUS_NONE

		# Texturas
		button.texture_normal = normal if normal != null else selected
		button.texture_hover = selected if selected != null else normal
		button.texture_pressed = selected if selected != null else normal
		button.texture_focused = null

		# Seleção pelo rato
		button.mouse_entered.connect(select_button.bind(menu_buttons.size() - 1))

		# Clique
		button.pressed.connect(activate_button.bind(menu_buttons.size() - 1))

	configure_menu_layout()
	update_button_textures()


func configure_menu_layout() -> void:
	var total_height : float = (
		BUTTON_SIZE.y * menu_buttons.size()
		+ BUTTON_SPACING * max(menu_buttons.size() - 1, 0)
	)

	button_container.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_LEFT
	)

	button_container.custom_minimum_size = Vector2(
		BUTTON_SIZE.x,
		total_height
	)

	button_container.size = Vector2(
		BUTTON_SIZE.x,
		total_height
	)

	button_container.position = Vector2(
		max(0.0, main_menu.size.x - BUTTON_SIZE.x - 80.0),
		max(0.0, (main_menu.size.y - total_height) / 2.0)
	)

	button_container.scale = Vector2.ONE
	button_container.clip_contents = false
	button_container.queue_sort()


func _input(event: InputEvent) -> void:
	if not menu_open:
		if event is InputEventKey and event.pressed and not event.echo:
			open_main_menu()
			get_viewport().set_input_as_handled()

		elif event is InputEventMouseButton and event.pressed:
			open_main_menu()
			get_viewport().set_input_as_handled()

		return

	if menu_buttons.is_empty():
		return

	if event.is_action_pressed("ui_down") and not event.is_echo():
		select_button((selected_index + 1) % menu_buttons.size())
		get_viewport().set_input_as_handled()

	elif event.is_action_pressed("ui_up") and not event.is_echo():
		select_button(
			(selected_index - 1 + menu_buttons.size()) % menu_buttons.size()
		)
		get_viewport().set_input_as_handled()

	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		activate_button(selected_index)
		get_viewport().set_input_as_handled()


func open_main_menu() -> void:
	menu_open = true

	title_video.stop()
	first_screen.hide()

	main_menu.show()
	menu_video.play()

	select_button(0)


func select_button(index: int) -> void:
	if index < 0 or index >= menu_buttons.size():
		return

	selected_index = index
	update_button_textures()


func update_button_textures() -> void:
	for i in range(menu_buttons.size()):
		var button := menu_buttons[i]

		if i == selected_index:
			button.texture_normal = (
				selected_textures[i]
				if selected_textures[i] != null
				else normal_textures[i]
			)
		else:
			button.texture_normal = (
				normal_textures[i]
				if normal_textures[i] != null
				else selected_textures[i]
			)


func activate_button(index: int) -> void:
	if index < 0 or index >= menu_buttons.size():
		return

	match menu_buttons[index].name:
		"New_Game":
			get_tree().change_scene_to_file("res://scenes/scene_1.tscn")
		"Continue":
			print("Continue")
		"Load":
			print("Load")
		"Options":
			print("Options")
		"Album":
			print("Album")
		"Credits":
			print("Credits")
		"Exit":
			get_tree().quit()
