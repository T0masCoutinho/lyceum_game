
extends CanvasLayer

@export_file("*.tscn") var main_menu_scene: String = "res://scenes/game.tscn"

# ==========================================
# PAUSE MENU SFX
# ==========================================

@onready var pause_open_sfx: AudioStream = preload(
	"res://sounds/sfx/pause-menu-open.mp3"
)

@onready var pause_close_sfx: AudioStream = preload(
	"res://sounds/sfx/pause-menu-close.mp3"
)

var sfx_player: AudioStreamPlayer

@onready var overlay: Control = $Overlay
@onready var dim: ColorRect = $Overlay/Dim
@onready var artwork: Control = $Overlay/MenuArtwork

@onready var pillar: TextureRect = $Overlay/MenuArtwork/Pillar
@onready var ornament: TextureRect = $Overlay/MenuArtwork/Ornament
@onready var buttons_group: Control = $Overlay/MenuArtwork/ButtonsGroup

@onready var buttons: Array[TextureButton] = [
	$Overlay/MenuArtwork/ButtonsGroup/ResumeButton,
	$Overlay/MenuArtwork/ButtonsGroup/SaveButton,
	$Overlay/MenuArtwork/ButtonsGroup/LoadButton,
	$Overlay/MenuArtwork/ButtonsGroup/OptionsButton,
	$Overlay/MenuArtwork/ButtonsGroup/TutorialsButton,
	$Overlay/MenuArtwork/ButtonsGroup/MainMenuButton,
	$Overlay/MenuArtwork/ButtonsGroup/DesktopButton
]

var is_paused: bool = false


# ==========================================
# CONFIGURACAO DO MENU
# ==========================================

# Layer elevado para ficar a frente do Dialogue Manager.
const PAUSE_LAYER := 100

# Dimensoes da area do menu.
const DESIGN_SIZE := Vector2(760.0, 620.0)

# Pilar independente dos botoes.
const PILLAR_POSITION := Vector2(0.0, 2.0)
const PILLAR_SIZE := Vector2(158.0, 585.0)

# Tamanho base dos botoes.
const BUTTON_MAX_WIDTH := 410.0
const BUTTON_TARGET_HEIGHT := 58.0

# Espacamento antes da escala do grupo.
const BUTTON_SPACING := 28.0

# Altura final pretendida para o grupo.
# Independente do tamanho do pilar.
const BUTTON_GROUP_TARGET_HEIGHT := 440.0

# Posicao horizontal e sobreposicao com o pilar.
const BUTTONS_PILLAR_OVERLAP := 55.0

# Posicao do menu no ecra.
const MENU_MARGIN_LEFT := 8.0
const MENU_MARGIN_BOTTOM := -15.0

# Ornamento.
const ORNAMENT_POSITION := Vector2(70.0, 20.0)
const ORNAMENT_SIZE := Vector2(450.0, 90.0)

# Fazer pre-load to menu de saves
const SLOT_MENU := preload("res://scenes/slot_menu.tscn")
const OPTIONS_MENU := preload("res://scenes/options_menu.tscn")
const TUTORIALS_MENU := preload("res://scenes/tutorials_menu.tscn")
var _tutorials_menu: Control
var _slot_menu: Control
var _options_menu: Control

# ==========================================
# READY
# ==========================================

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
		# Criar reprodutor dos efeitos sonoros.
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "PauseSFX"
	sfx_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx_player)

	# Todo o menu fica acima do HUD e dos dialogos.
	layer = PAUSE_LAYER

	overlay.hide()

	# Fundo do menu.
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.clip_contents = false
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	artwork.clip_contents = false

	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.z_index = 0

	# O shader de blur fica no Dim.
	# Nao alterar dim.material aqui.

	# Evitar blur herdado nos elementos do menu.
	artwork.use_parent_material = false
	pillar.use_parent_material = false
	ornament.use_parent_material = false
	buttons_group.use_parent_material = false

	artwork.material = null
	pillar.material = null
	ornament.material = null
	buttons_group.material = null

	# Pilar.
	pillar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pillar.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)
	pillar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pillar.z_index = 1

	# Ornamento.
	ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ornament.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornament.z_index = 2

	# Grupo de botoes.
	buttons_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons_group.clip_contents = false
	buttons_group.z_index = 3

	for i in buttons.size():
		var button := buttons[i]

		button.ignore_texture_size = true
		button.stretch_mode = (
			TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		)

		button.custom_minimum_size = Vector2.ZERO
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.clip_contents = false
		button.use_parent_material = false
		button.material = null

		button.set_anchors_preset(
			Control.PRESET_TOP_LEFT
		)

		button.rotation = 0.0
		button.scale = Vector2.ONE
		button.z_index = i

		button.mouse_entered.connect(
			_on_button_hovered.bind(button)
		)

		button.mouse_exited.connect(
			_on_button_unhovered.bind(button)
		)

	# Ligar botoes.
	_connect_button(buttons[0], resume_game)
	_connect_button(buttons[1], _on_save_pressed)
	_connect_button(buttons[2], _on_load_pressed)
	_connect_button(buttons[3], _on_options_pressed)
	_connect_button(buttons[4], _on_tutorials_pressed)
	_connect_button(buttons[5], _on_main_menu_pressed)
	_connect_button(buttons[6], _on_desktop_pressed)

	_setup_layout()

	get_viewport().size_changed.connect(_setup_layout)


# ==========================================
# LIGAR BOTOES
# ==========================================

func _connect_button(
	button: TextureButton,
	callback: Callable
) -> void:
	if not button.pressed.is_connected(callback):
		button.pressed.connect(callback)


# ==========================================
# REDIMENSIONAR BOTOES
# ==========================================

func _resize_button(button: TextureButton) -> void:
	if button.texture_normal == null:
		push_warning(
			"Textura em falta: " + button.name
		)
		return

	var original_size: Vector2 = (
		button.texture_normal.get_size()
	)

	if original_size.x <= 0.0 or original_size.y <= 0.0:
		return

	# Preservar proporcao original.
	var factor: float = minf(
		BUTTON_MAX_WIDTH / original_size.x,
		BUTTON_TARGET_HEIGHT / original_size.y
	)

	button.size = original_size * factor
	button.scale = Vector2.ONE


# ==========================================
# LAYOUT RESPONSIVO
# ==========================================

func _setup_layout() -> void:
	var viewport_size: Vector2 = (
		get_viewport().get_visible_rect().size
	)

	# Overlay cobre todo o ecra.
	overlay.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	overlay.position = Vector2.ZERO
	overlay.size = viewport_size
	overlay.scale = Vector2.ONE

	# Blur cobre todo o ecra.
	dim.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Branco para nao alterar as cores do shader.
	# Mantem o ShaderMaterial que ja configuraste.
	if dim.material != null:
		dim.color = Color.WHITE
	else:
		dim.color = Color(0.0, 0.0, 0.0, 0.55)

	# Escala global para caber na janela.
	var factor: float = minf(
		1.0,
		minf(
			viewport_size.x / DESIGN_SIZE.x,
			viewport_size.y / DESIGN_SIZE.y
		)
	)

	artwork.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	artwork.custom_minimum_size = Vector2.ZERO
	artwork.size = DESIGN_SIZE
	artwork.scale = Vector2.ONE * factor

	# Canto inferior esquerdo.

	# Posicionar o menu para o pilar tocar no fundo do ecra.
	var pillar_bottom: float = (
		PILLAR_POSITION.y + PILLAR_SIZE.y
	)

	artwork.position = Vector2(
		MENU_MARGIN_LEFT,
		viewport_size.y
			- pillar_bottom * factor
			- MENU_MARGIN_BOTTOM
	)


	# Pilar maior, sem alterar os botoes.
	pillar.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	pillar.position = PILLAR_POSITION
	pillar.size = PILLAR_SIZE
	pillar.scale = Vector2.ONE

	# Ornamento nitido.
	ornament.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	ornament.position = ORNAMENT_POSITION
	ornament.size = ORNAMENT_SIZE
	ornament.scale = Vector2.ONE

	# Preparar grupo de botoes.
	buttons_group.set_anchors_preset(
		Control.PRESET_TOP_LEFT
	)

	buttons_group.custom_minimum_size = Vector2.ZERO
	buttons_group.scale = Vector2.ONE

	var group_bounds := Rect2()
	var has_bounds := false

	# Distribuir os botoes.
	for i in buttons.size():
		var button := buttons[i]

		_resize_button(button)

		button.position = Vector2(
			0.0,
			float(i) * BUTTON_SPACING
		)

		button.z_index = i

		var rect := Rect2(
			button.position,
			button.size
		)

		if not has_bounds:
			group_bounds = rect
			has_bounds = true
		else:
			group_bounds = group_bounds.merge(rect)

	if not has_bounds:
		return

	# Escalar o grupo independentemente do pilar.
	var group_scale: float = (
		BUTTON_GROUP_TARGET_HEIGHT
		/ maxf(group_bounds.size.y, 1.0)
	)

	buttons_group.size = group_bounds.size
	buttons_group.scale = Vector2.ONE * group_scale

	# Centrar verticalmente em relacao ao pilar.
	# Manter o inicio dos botoes por cima da borda direita.
	buttons_group.position = Vector2(
		PILLAR_POSITION.x
			+ PILLAR_SIZE.x
			- BUTTONS_PILLAR_OVERLAP
			- group_bounds.position.x * group_scale,

		PILLAR_POSITION.y
			+ (PILLAR_SIZE.y - BUTTON_GROUP_TARGET_HEIGHT) / 2.0
			- group_bounds.position.y * group_scale
	)


# ==========================================
# HOVER
# ==========================================

func _on_button_hovered(button: TextureButton) -> void:
	button.z_index = 100


func _on_button_unhovered(button: TextureButton) -> void:
	var index: int = buttons.find(button)

	if index != -1:
		button.z_index = index


func _submenu_is_open() -> bool:
	return is_instance_valid(_slot_menu) or is_instance_valid(_options_menu) or is_instance_valid(_tutorials_menu)


# ==========================================
# INPUT
# ==========================================

func _input(event: InputEvent) -> void:
	if _submenu_is_open():
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				if is_paused:
					resume_game()
				elif not get_tree().paused:
					pause_game()

				get_viewport().set_input_as_handled()


# ==========================================
# PAUSE
# ==========================================


func pause_game() -> void:
	if is_paused:
		return

	is_paused = true

	_setup_layout()
	overlay.show()
	get_tree().paused = true

	# Reproduzir efeito ao abrir o menu.
	sfx_player.stop()
	sfx_player.stream = pause_open_sfx
	sfx_player.play()


func resume_game() -> void:
	if not is_paused:
		return

	is_paused = false

	overlay.hide()
	get_tree().paused = false
	get_tree().call_group("slot_menu", "queue_free")

	# Reproduzir efeito ao fechar o menu.
	sfx_player.stop()
	sfx_player.stream = pause_close_sfx
	sfx_player.play()



# ==========================================
# SAVE GAME
# ==========================================

func _open_slot_menu(mode: String) -> Control:
	if _submenu_is_open():
		return null
	overlay.hide()
	_slot_menu = SLOT_MENU.instantiate()
	_slot_menu.mode = mode
	add_child(_slot_menu)
	_slot_menu.cancelled.connect(_on_slot_menu_closed)
	return _slot_menu


func _on_slot_menu_closed() -> void:
	_slot_menu = null
	if is_paused:
		_setup_layout()
		overlay.show()


func _on_save_pressed() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var menu := _open_slot_menu("save")
	if menu == null:
		return
	menu.slot_chosen.connect(func(slot: int) -> void:
		if scene.has_method("save_manually") and (not scene.has_method("can_save_now") or scene.can_save_now()):
			scene.save_manually(slot)
		else:
			SaveManager.save_progress(slot)
		_on_slot_menu_closed()
	)


# ==========================================
# LOAD GAME
# ==========================================

func _on_load_pressed() -> void:
	var menu := _open_slot_menu("load")
	if menu != null:
		menu.slot_chosen.connect(_on_load_slot_chosen)


func _on_load_slot_chosen(slot: int) -> void:
	if not SaveManager.load_slot(slot):
		_on_slot_menu_closed()
		return
	is_paused = false
	overlay.hide()
	get_tree().paused = false
	get_tree().change_scene_to_file(SaveManager.scene_after_load())


# ==========================================
# OPTIONS
# ==========================================

func _on_options_pressed() -> void:
	if _submenu_is_open():
		return
	overlay.hide()
	_options_menu = OPTIONS_MENU.instantiate()
	add_child(_options_menu)
	_options_menu.closed.connect(_on_options_closed)


func _on_options_closed() -> void:
	_options_menu = null
	if is_paused:
		_setup_layout()
		overlay.show()


# ==========================================
# TUTORIALS
# ==========================================

func _on_tutorials_pressed() -> void:
	if _submenu_is_open():
		return
	overlay.hide()
	_tutorials_menu = TUTORIALS_MENU.instantiate()
	add_child(_tutorials_menu)
	_tutorials_menu.closed.connect(_on_tutorials_closed)

func _on_tutorials_closed() -> void:
	_tutorials_menu = null
	if is_paused:
		_setup_layout()
		overlay.show()


# ==========================================
# MAIN MENU
# ==========================================

func _on_main_menu_pressed() -> void:
	if main_menu_scene.is_empty() or not ResourceLoader.exists(main_menu_scene):
		push_warning(
			"Configura Main Menu Scene no Inspector."
		)
		return

	is_paused = false
	get_tree().paused = false

	get_tree().change_scene_to_file(
		main_menu_scene
	)


# ==========================================
# DESKTOP
# ==========================================

func _on_desktop_pressed() -> void:
	get_tree().quit()
