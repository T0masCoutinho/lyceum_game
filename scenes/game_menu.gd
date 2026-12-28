
extends Control

@onready var first_screen: Control = $FirstScreen
@onready var title_video: VideoStreamPlayer = $FirstScreen/VideoStreamPlayer

@onready var main_menu: Control = $MainMenu
@onready var menu_video: VideoStreamPlayer = $MainMenu/VideoStreamPlayer

const MENU_CLICK_SOUND: AudioStream = preload(
	"res://sounds/sfx/creatorshome-select-003-menu.mp3"
)

# ==========================================
# TEXTURAS
# ==========================================

const TEXTURE_PATH := "res://UI/TitleMenu/"
const PILLAR_PATH := TEXTURE_PATH + "Pillar-accent.png"
const KEYBOARD_GUIDE_PATH := TEXTURE_PATH + "Keyboard-guide.png"


# ==========================================
# CONFIGURACAO DO LAYOUT
# ==========================================

# Resolucao de referencia.
const REFERENCE_SIZE := Vector2(600.0, 648.0)

# Largura visivel pretendida dos botoes.
# A altura sera calculada a partir do SVG.
const BUTTON_WIDTH := 500.0

# Distancia vertical entre o inicio de cada botao.
# Pode haver overlap entre os botoes.
const BUTTON_SPACING := 65

# Posicao do primeiro botao.
const FIRST_BUTTON_Y := 40.0

# Distancia do conjunto ao lado direito.
const MENU_RIGHT_MARGIN := 85.0

# Deslocacao horizontal de todo o conjunto.
# Negativo = esquerda, positivo = direita.
const MENU_OFFSET_X := 0.0

# Pilar lateral.
const PILLAR_WIDTH := 9.0
const PILLAR_LEFT_OFFSET := 12.0
const PILLAR_TOP_PADDING := 70
const PILLAR_BOTTOM_PADDING := -60.0

# Barra inferior de controlos.
const KEYBOARD_GUIDE_HEIGHT := 30.0
const KEYBOARD_GUIDE_GAP := -60.0

# Dimensao maxima relativa ao ecra.
const MAX_MENU_WIDTH_RATIO := 0.55

const SLOT_MENU := preload("res://scenes/slot_menu.tscn")
const OPTIONS_MENU := preload("res://scenes/options_menu.tscn")

# ==========================================
# OPCOES
# ==========================================

const OPTIONS := [
	{"node": "New_Game", "file": "NewGame"},
	{"node": "Continue", "file": "Continue"},
	{"node": "Load", "file": "Load"},
	{"node": "Options", "file": "Options"},
	{"node": "Album", "file": "Album"},
	{"node": "Credits", "file": "Credits"},
	{"node": "Exit", "file": "Exit"}
]


# ==========================================
# VARIAVEIS
# ==========================================

var menu_buttons: Array[TextureButton] = []
var normal_textures: Array[Texture2D] = []
var selected_textures: Array[Texture2D] = []

var selected_index: int = 0
var menu_open: bool = false

var pillar_accent: TextureRect
var keyboard_guide: TextureRect
var _options_menu: Control
var _slot_menu: Control


# ==========================================
# READY
# ==========================================

func _ready() -> void:
	MusicManager.play_main_menu()

	main_menu.hide()
	first_screen.show()
	title_video.play()

	# Manter o video atras da UI.
	main_menu.move_child(menu_video, 0)

	# Configurar botoes existentes.
	for option in OPTIONS:
		var button := main_menu.get_node_or_null(
			option["node"]
		) as TextureButton

		if button == null:
			push_error(
				"TextureButton nao encontrado: "
				+ option["node"]
			)
			continue

		var normal_path: String = (
			TEXTURE_PATH
			+ option["file"]
			+ "-unselected.svg"
		)

		var selected_path: String = (
			TEXTURE_PATH
			+ option["file"]
			+ "-selected.svg"
		)

		var normal: Texture2D = (
			load(normal_path) as Texture2D
		)

		var selected: Texture2D = (
			load(selected_path) as Texture2D
		)

		if normal == null:
			push_error(
				"SVG nao encontrado: " + normal_path
			)

		if selected == null:
			push_error(
				"SVG nao encontrado: " + selected_path
			)

		if normal == null and selected == null:
			continue

		menu_buttons.append(button)
		normal_textures.append(normal)
		selected_textures.append(selected)

		# Nao depender do tamanho automatico do SVG.
		button.ignore_texture_size = true

		# A caixa tera a mesma proporcao do SVG.
		button.stretch_mode = (
			TextureButton.STRETCH_SCALE
		)

		button.custom_minimum_size = Vector2.ZERO

		button.size_flags_horizontal = (
			Control.SIZE_SHRINK_BEGIN
		)

		button.size_flags_vertical = (
			Control.SIZE_SHRINK_BEGIN
		)

		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP

		button.set_anchors_preset(
			Control.PRESET_TOP_LEFT
		)

		button.rotation = 0.0
		button.scale = Vector2.ONE
		button.z_index = 3

		button.texture_normal = (
			normal if normal != null else selected
		)

		button.texture_hover = (
			selected if selected != null else normal
		)

		button.texture_pressed = button.texture_hover
		button.texture_focused = null

		var index: int = menu_buttons.size() - 1

		button.mouse_entered.connect(
			select_button.bind(index)
		)

		button.pressed.connect(
			activate_button.bind(index)
		)

	_create_decorations()
	update_button_textures()

	call_deferred("configure_menu_layout")

	get_viewport().size_changed.connect(
		configure_menu_layout
	)


# ==========================================
# CRIAR DECORACOES
# ==========================================

func _make_decoration(
	node_name: String,
	image_path: String
) -> TextureRect:

	var image := TextureRect.new()

	image.name = node_name
	image.texture = load(image_path) as Texture2D

	if image.texture == null:
		push_warning(
			"Imagem nao encontrada: " + image_path
		)

	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE

	image.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)

	image.mouse_filter = Control.MOUSE_FILTER_IGNORE

	main_menu.add_child(image)

	image.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	image.z_index = 2

	return image


func _create_decorations() -> void:
	pillar_accent = _make_decoration(
		"PillarAccent",
		PILLAR_PATH
	)

	keyboard_guide = _make_decoration(
		"KeyboardGuide",
		KEYBOARD_GUIDE_PATH
	)


# ==========================================
# CALCULAR TAMANHO DO BOTAO
# ==========================================

func _get_button_size(
	button: TextureButton,
	target_width: float
) -> Vector2:

	var texture: Texture2D = button.texture_normal

	if texture == null:
		return Vector2(target_width, 65.0)

	var original_size: Vector2 = texture.get_size()

	if original_size.x <= 0.0 or original_size.y <= 0.0:
		return Vector2(target_width, 65.0)

	# Mantem exatamente a proporcao do SVG.
	var ratio: float = (
		original_size.y / original_size.x
	)

	return Vector2(
		target_width,
		target_width * ratio
	)


# ==========================================
# LAYOUT RESPONSIVO
# ==========================================

func configure_menu_layout() -> void:
	if menu_buttons.is_empty():
		return

	var view: Vector2 = (
		get_viewport().get_visible_rect().size
	)

	var scale_factor: float = minf(
		view.x / REFERENCE_SIZE.x,
		view.y / REFERENCE_SIZE.y
	)

	# Largura pretendida dos botoes.
	var button_width: float = (
		BUTTON_WIDTH * scale_factor
	)

	# Evitar que ocupem demasiado do ecra.
	button_width = minf(
		button_width,
		view.x * MAX_MENU_WIDTH_RATIO
	)

	var spacing: float = (
		BUTTON_SPACING * scale_factor
	)

	# Posicionar o conjunto no lado direito.
	var x: float = (
		view.x
		- MENU_RIGHT_MARGIN * scale_factor
		- button_width
		+ MENU_OFFSET_X * scale_factor
	)

	var y: float = (
		FIRST_BUTTON_Y * scale_factor
	)

	# Calcular dimensoes dos botoes.
	var button_sizes: Array[Vector2] = []

	for button in menu_buttons:
		var button_size: Vector2 = _get_button_size(
			button,
			button_width
		)

		button_sizes.append(button_size)

	# Distribuir verticalmente.
	for i in menu_buttons.size():
		var button: TextureButton = menu_buttons[i]

		button.set_anchors_preset(
			Control.PRESET_TOP_LEFT
		)

		button.position = Vector2(
			x,
			y + float(i) * spacing
		)

		button.size = button_sizes[i]
		button.scale = Vector2.ONE
		button.rotation = 0.0

		# Permitir que as imagens se sobreponham.
		button.clip_contents = false
		button.z_index = 3 + i

	# Posicao inferior do ultimo botao.
	var last_index: int = menu_buttons.size() - 1

	var last_bottom: float = (
		y
		+ float(last_index) * spacing
		+ button_sizes[last_index].y
	)

	# Barra de instrucoes de teclado.
	var guide_y: float = (
		last_bottom + KEYBOARD_GUIDE_GAP * scale_factor
	)

	if keyboard_guide != null and keyboard_guide.texture != null:
		var texture_size: Vector2 = keyboard_guide.texture.get_size()
		var guide_width: float = button_sizes[last_index].x
		var guide_height: float = (
			guide_width * texture_size.y / maxf(texture_size.x, 1.0)
		)

		# Mesma largura e alinhamento do botao Exit.
		# Garantir que o guia fica visivel no ecra.
		guide_y = minf(
			guide_y,
			maxf(0.0, view.y - guide_height - 4.0 * scale_factor)
		)

		keyboard_guide.set_anchors_preset(Control.PRESET_TOP_LEFT)
		keyboard_guide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		keyboard_guide.stretch_mode = TextureRect.STRETCH_SCALE
		keyboard_guide.scale = Vector2.ONE
		keyboard_guide.position = Vector2(menu_buttons[last_index].position.x, guide_y)
		keyboard_guide.size = Vector2(guide_width, guide_height)
		keyboard_guide.z_index = 2

	# Pilar ao lado esquerdo dos botoes.
	if pillar_accent != null:
		var pillar_top: float = (
			y + PILLAR_TOP_PADDING * scale_factor
		)

		var pillar_bottom: float = (
			guide_y
			+ KEYBOARD_GUIDE_HEIGHT * scale_factor
			- PILLAR_BOTTOM_PADDING * scale_factor
		)

		pillar_accent.position = Vector2(
			x - PILLAR_LEFT_OFFSET * scale_factor,
			pillar_top
		)

		pillar_accent.size = Vector2(
			PILLAR_WIDTH * scale_factor,
			maxf(
				0.0,
				pillar_bottom - pillar_top
			)
		)

		pillar_accent.z_index = 2


# ==========================================
# INPUT
# ==========================================

func _input(event: InputEvent) -> void:
	if is_instance_valid(_options_menu) or is_instance_valid(_slot_menu):
		return
	if not menu_open:
		if event is InputEventKey:
			if event.pressed and not event.echo:
				open_main_menu()
				get_viewport().set_input_as_handled()

		elif event is InputEventMouseButton:
			if event.pressed:
				open_main_menu()
				get_viewport().set_input_as_handled()

		return

	if menu_buttons.is_empty():
		return

	if (
		event.is_action_pressed("ui_down")
		and not event.is_echo()
	):
		select_button(
			(selected_index + 1) % menu_buttons.size()
		)

		get_viewport().set_input_as_handled()

	elif (
		event.is_action_pressed("ui_up")
		and not event.is_echo()
	):
		select_button(
			(
				selected_index - 1 + menu_buttons.size()
			) % menu_buttons.size()
		)

		get_viewport().set_input_as_handled()

	elif (
		event.is_action_pressed("ui_accept")
		and not event.is_echo()
	):
		activate_button(selected_index)
		get_viewport().set_input_as_handled()


# ==========================================
# ABRIR MENU PRINCIPAL
# ==========================================

func open_main_menu() -> void:
	menu_open = true

	title_video.stop()
	first_screen.hide()

	main_menu.show()
	menu_video.play()

	configure_menu_layout()
	select_button(0)


# ==========================================
# SELECIONAR BOTAO
# ==========================================

func select_button(index: int) -> void:
	if index < 0 or index >= menu_buttons.size():
		return

	selected_index = index
	update_button_textures()


# ==========================================
# ATUALIZAR TEXTURAS
# ==========================================

func update_button_textures() -> void:
	for i in menu_buttons.size():
		var button := menu_buttons[i]

		button.texture_normal = (
			selected_textures[i]
			if i == selected_index
			else normal_textures[i]
		)

		button.texture_hover = selected_textures[i]
		button.texture_pressed = selected_textures[i]

func _play_menu_click() -> void:
	var sfx := AudioStreamPlayer.new()

	sfx.stream = MENU_CLICK_SOUND
	sfx.volume_db = -15.0
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS

	# Adicionar fora da cena do menu para o som
	# continuar mesmo ao mudar de cena.
	get_tree().root.add_child(sfx)

	sfx.finished.connect(sfx.queue_free)
	sfx.play()
# ==========================================
# ATIVAR BOTAO
# ==========================================


func activate_button(index: int) -> void:
	if index < 0 or index >= menu_buttons.size():
		return

	# Tocar som de selecao.
	_play_menu_click()

	match menu_buttons[index].name:
		"New_Game":
			SaveManager.new_game()
			get_tree().change_scene_to_file("res://scenes/scene_1.tscn")

		"Continue":
			if SaveManager.load_autosave():
				get_tree().change_scene_to_file(SaveManager.SELECTOR_SCENE)

		"Load":
			if is_instance_valid(_slot_menu) or is_instance_valid(_options_menu):
				return
			main_menu.hide()
			_slot_menu = SLOT_MENU.instantiate()
			_slot_menu.mode = "load"
			add_child(_slot_menu)
			_slot_menu.cancelled.connect(_on_load_menu_closed)
			_slot_menu.slot_chosen.connect(_on_load_slot_chosen)

		"Options":
			if is_instance_valid(_options_menu) or is_instance_valid(_slot_menu):
				return
			main_menu.hide()
			_options_menu = OPTIONS_MENU.instantiate()
			add_child(_options_menu)
			_options_menu.closed.connect(_on_options_menu_closed)

		"Album":
			print("Album")

		"Credits":
			print("Credits")

		"Exit":
			get_tree().quit()
			
#===============

func _on_load_slot_chosen(slot: int) -> void:
	if SaveManager.load_slot(slot):
		get_tree().change_scene_to_file(SaveManager.scene_after_load())


func _on_options_menu_closed() -> void:
	_options_menu = null
	main_menu.show()
	select_button(selected_index)


func _on_load_menu_closed() -> void:
	_slot_menu = null
	main_menu.show()
	select_button(selected_index)
